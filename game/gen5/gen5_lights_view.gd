class_name Gen5LightsView
extends RefCounted

## A Pokémon before the moving lights of evolving and hatching, which know the same files: its sprite, the model and its glare, the particles.

signal ticked ## Sixty times a second.

enum { ACTORS = 0, PALETTE = 3, MAP = 4, TILES = 5, MOVES = 6, SHINES = 7, MODEL = 8, FLOWS = 9, SPARKS = 10 }
const FRAME: int = 2 ## The background around it all.
const SCENE: int = 2 ## Priorities.
const HALF_VIEW: float = 20.0
const EYE := Vector3(0.0, 10.0, 100.0)
const SPARKS_FIRST: int = 60 ## Of what is drawn last.
const TALLEST: int = 96
const WHITE: int = 16

var actors: Array[Gen4Sprite] = []
var _page: Gen5StoryPage
var _archive: StringName
var _view: Gen5View
var _body: Gen4ModelBody
var _sprites: Array[Gen5Sprite] = []
var _particles: NdsParticles
var _sparks: NdsParticleView
var _sparks_eye: Transform3D
var _sparks_at := Vector3.ZERO
var _events: Dictionary[int, Array] = {} ## Emitters, by frame.
var _spark_frame: int = -1
var _quiet_in: int = -1 ## When the particles go.
var _fade := Vector3i.ZERO ## How white the sprite shown is, where that goes, and the frames until the next step of it.
var _shown: int = 0
var _fade_wait: int = 1 ## Between two steps on the way back.
var _pace: int = 0 ## The glare's, in frames of its files,
var _at: int = 0 ## of which this is the one shown.
var _flow: int = 0


func _init(page: Gen5StoryPage, archive: StringName, eye: float, half_view: float = 45.0) -> void:
	_page = page
	_archive = archive
	_sparks_eye = Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, eye))
	var top: Gen4Surface = page.top
	top.colours.load(page.files, archive, PALETTE, 0, 1)
	page.paint(top, FRAME, archive, TILES, MAP, 1)
	_view = Gen5View.over(top, SCENE, HALF_VIEW)
	_view.camera.set_clip(Vector2(1.0, 1024.0))
	_view.light(Gen5StarterPage.LIGHTS, [Gen5StarterPage.LIGHT, Gen5StarterPage.LIGHT, Gen5StarterPage.LIGHT, Gen5StarterPage.LIGHT])
	_view.look(EYE, Vector3.ZERO)
	_view.still = true
	_view.pace = 0
	_body = _view.add(page.files, archive, MODEL, [FLOWS, MOVES, SHINES])
	_particles = NdsParticles.new(NdsParticleFile.open(page.files.unpacked(archive, SPARKS)))
	_sparks = NdsParticleView.new(_particles)
	_sparks.look_through(NdsParticleView.deep(half_view), SPARKS_FIRST)
	_view.place(_sparks)


func _add_sprite(mon: Dictionary, at: Vector3, dot: float) -> Gen5Sprite: ## [param dot] is a dot's size there.
	var rig: Gen5Rig = Gen5Pics.rig(_page.data, mon)
	var away := Vector2(-rig.middle.x, (TALLEST - mini(rig.size.y, TALLEST)) / 2.0 + rig.middle.y) * dot
	var from: Transform3D = Transform3D(Basis.IDENTITY, EYE).looking_at(Vector3.ZERO)
	var there: Vector3 = from.affine_inverse() * (at + Vector3(away.x, away.y, 0.0))
	var dots: float = Gen4Surface.SIZE.y / 2.0 / tan(deg_to_rad(HALF_VIEW)) / -there.z
	var out := Gen5Sprite.on(_page.top, rig, Gen4Surface.SIZE / 2 + Vector2i(roundi(there.x * dots), roundi(-there.y * dots)), SCENE)
	_sprites.append(out)
	return out


func draw_curtain() -> void:
	var cells: Gen4Cells = Gen4Cells.open(_page.files, _archive, 2, 1, 0)
	_page.top.sprite_colours.load(_page.files, _archive, PALETTE, 0, 1)
	for sequence: int in 6:
		var actor: Gen4Sprite = _page.top.sprite(cells, sequence, Gen4Surface.SIZE / 2, 1)
		actor.speed = 0
		actors.append(actor)


func open_curtain() -> void:
	for actor: Gen4Sprite in actors:
		actor.speed = Gen4Sprite.SPEED
	while actors.any(func(actor: Gen4Sprite) -> bool: return not actor.finished()):
		await _page.stepped
	for actor: Gen4Sprite in actors:
		actor.queue_free()
	actors.clear()


func wait(frames: int) -> void:
	for frame: int in frames:
		await ticked


func step() -> void:
	for frame: int in Gen5View.FRAMES:
		_tick()
		ticked.emit()
	_pose()
	_sparks.draw(_sparks_eye)
	_view.step()


func _pose() -> void:
	var tracks: int = _body.player.tracks.size()
	_body.frame = clampi(_at, 0, _last())
	for track: int in tracks:
		var animation: Variant = _body.player.tracks[track].animation
		_body.player.seek(track, _flow % maxi(animation.frames, 1) if track == 0 else _body.frame)
	_flow += Gen5View.FRAMES


func _last() -> int:
	return _body.joints.frames - 1


func _tick() -> void:
	_step_fade()
	if _spark_frame >= 0:
		for kind: int in _events.get(_spark_frame, []):
			_particles.emit(kind, _sparks_at)
		_spark_frame += 1
	if _quiet_in >= 0:
		if _quiet_in == 0:
			_particles.clear()
		_quiet_in -= 1
	_particles.step()
	_at = clampi(_at + _pace, 0, _last())


func _step_fade() -> void: ## `MultiCellSprite_StartFade`
	if _fade.x == _fade.y:
		return
	if _fade.z > 0:
		_fade.z -= 1
		return
	_whiten(_shown, _fade.x + signi(_fade.y - _fade.x))
	_fade.z = _fade_wait if _fade.y == 0 else 0


func _whiten(which: int, level: int) -> void:
	_fade.x = level
	_sprites[which].palette.blend(1, Gen4Palette.ROW - 1, Color.WHITE, level, _sprites[which].puppet.rig.colours)


func _faded() -> void:
	while _fade.x != _fade.y:
		await ticked


func cry_of(mon: Dictionary) -> void:
	_page.sounds.append({"kind": "cry", "species": int(mon["species"]), "form": int(mon.get("form", 0))})
	await wait(Gen5View.FRAMES)
	while _page.playing(&"cry"):
		await ticked
