class_name Gen5EvolutionView
extends RefCounted

## What evolving looks like on the upper screen (`evolution_view.c`, `evolution_effect.c`): both forms' sprites, the pieces between them, the particles
## and the light that hides the change. Everything goes by sixtieths of a second.

signal ticked
signal came_apart ## The pieces are about to move,
signal came_together ## and are back.
signal darkens ## The light goes away again.

const ARCHIVE: StringName = &"evolution_demo"
enum { ACTORS = 0, PALETTE = 3, MAP = 4, TILES = 5, MOVES = 6, SHINES = 7, MODEL = 8, FLOWS = 9, SPARKS = 10 }
const FRAME: int = 2 ## The background around it all.
const SCENE: int = 2 ## Priorities.
const HALF_VIEW: float = 20.0
const EYE := Vector3(0.0, 10.0, 100.0)
const PIECES_EYE := Vector3(0.0, 0.5, 100.0) ## Which sees them half a unit lower.
const SPARKS_EYE := Vector3(0.0, 0.0, 13.0)
const SPARKS_FIRST: int = 60 ## Of what is drawn last.
const LEVEL: float = -18.0
const LEVELS: Dictionary[int, float] = {608: -27.0, 609: -39.0, 64: -17.9} ## Lampent, Chandelure and Kadabra.
const DOT: float = 0.33 ## Units.
const TALLEST: int = 96
const EVENTS: Dictionary[int, Array] = {0: [1, 0, 2, 3, 4], 500: [5, 6], 755: [7], 783: [8]} ## Emitters, by frame.
const WHITE: int = 16
const STILL: int = 9
const HOME_FOR: int = 31
const STOPPED_FOR: int = 30 ## The particles go on.
const RUSH: int = 5
const BACK: int = 2
const HOLD: int = 2
const REST: int = 30 ## Before the new form cries.

var stopped: bool = false
var actors: Array[Gen4Sprite] = []
var _page: Gen5StoryPage
var _mons: Array[Dictionary]
var _view: Gen5View
var _body: Gen4ModelBody
var _sprites: Array[Gen5Sprite] = []
var _pieces := Gen5EvolutionPieces.new()
var _picture: Gen5EvolutionPicture
var _particles: NdsParticles
var _sparks: NdsParticleView
var _spark_frame: int = -1
var _quiet_in: int = -1
var _fade := Vector3i.ZERO ## How white the sprite shown is, where that goes, and the frames until the next step of it.
var _shown: int = 0
var _pace: int = 0 ## The light's, in frames of its files,
var _at: int = 0 ## of which this is the one shown,
var _held: int = -1 ## since when it is at its brightest,
var _flow: int = 0


func _init(page: Gen5StoryPage, mon: Dictionary, into: int) -> void:
	_page = page
	_mons = [mon, mon.merged({"species": into}, true)]
	var top: Gen4Surface = page.top
	top.colours.load(page.files, ARCHIVE, PALETTE, 0, 1)
	page.paint(top, FRAME, ARCHIVE, TILES, MAP, 1)
	_view = Gen5View.over(top, SCENE, HALF_VIEW)
	_view.camera.set_clip(Vector2(1.0, 1024.0))
	_view.light(Gen5StarterPage.LIGHTS, [Gen5StarterPage.LIGHT, Gen5StarterPage.LIGHT, Gen5StarterPage.LIGHT, Gen5StarterPage.LIGHT])
	_view.look(EYE, Vector3.ZERO)
	_view.still = true
	_view.pace = 0
	_body = _view.add(page.files, ARCHIVE, MODEL, [FLOWS, MOVES, SHINES])
	for number: int in 2:
		_add_sprite(number)
	_sprites[1].visible = false
	_sprites[1].puppet.held = true
	_picture = Gen5EvolutionPicture.new(page.data, _mons[0], _mons[1])
	_picture.transform = Transform3D(Basis.IDENTITY, EYE).looking_at(Vector3.ZERO) * Transform3D(Basis.IDENTITY, PIECES_EYE).affine_inverse()
	_picture.visible = false
	_view.place(_picture)
	_particles = NdsParticles.new(NdsParticleFile.open(page.files.unpacked(ARCHIVE, SPARKS)))
	_sparks = NdsParticleView.new(_particles)
	_sparks.look_through(NdsParticleView.deep(HALF_VIEW), SPARKS_FIRST)
	_view.place(_sparks)


func _add_sprite(number: int) -> void:
	var rig: Gen5Rig = Gen5Pics.rig(_page.data, _mons[number])
	var away := Vector2(-rig.middle.x, (TALLEST - mini(rig.size.y, TALLEST)) / 2.0 + rig.middle.y) * DOT
	var from: Transform3D = Transform3D(Basis.IDENTITY, EYE).looking_at(Vector3.ZERO)
	var there: Vector3 = from.affine_inverse() * Vector3(away.x, float(LEVELS.get(int(_mons[number]["species"]), LEVEL)) + away.y, 0.0)
	var dots: float = Gen4Surface.SIZE.y / 2.0 / tan(deg_to_rad(HALF_VIEW)) / -there.z
	_sprites.append(Gen5Sprite.on(_page.top, rig, Gen4Surface.SIZE / 2 + Vector2i(roundi(there.x * dots), roundi(-there.y * dots)), SCENE))


func enter() -> void: ## The curtain opens on the Pokémon.
	var cells: Gen4Cells = Gen4Cells.open(_page.files, ARCHIVE, 2, 1, 0)
	_page.top.sprite_colours.load(_page.files, ARCHIVE, PALETTE, 0, 1)
	for sequence: int in 6:
		var actor: Gen4Sprite = _page.top.sprite(cells, sequence, Gen4Surface.SIZE / 2, 1)
		actor.speed = 0
		actors.append(actor)


func wait(frames: int) -> void:
	for frame: int in frames:
		await ticked


func step() -> void:
	for frame: int in Gen5View.FRAMES:
		_tick()
		ticked.emit()
	if _picture.visible:
		_picture.show_pieces(_pieces)
	_pose()
	_sparks.draw(Transform3D(Basis.IDENTITY, SPARKS_EYE))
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
	if _picture.visible:
		_pieces.step(stopped)
	_step_fade()
	if _spark_frame >= 0:
		for kind: int in EVENTS.get(_spark_frame, []):
			_particles.emit(kind)
		_spark_frame += 1
	if _quiet_in >= 0:
		if _quiet_in == 0:
			_particles.clear()
		_quiet_in -= 1
	_particles.step()
	_at = clampi(_at + _pace, 0, _last())
	if _held >= 0:
		_held += 1
		_pace = -BACK if _held > HOLD + 1 else 0
	elif _pace > 0 and _at == _last():
		_held = 0
		_quiet_in = 0


func _step_fade() -> void: ## As `MultiCellSprite_StartFade`, a sixteenth every frame or every other one.
	if _fade.x == _fade.y:
		return
	if _fade.z > 0:
		_fade.z -= 1
		return
	_whiten(_shown, _fade.x + signi(_fade.y - _fade.x))
	_fade.z = int(_fade.y == 0)


func _whiten(which: int, level: int) -> void:
	_fade.x = level
	_sprites[which].palette.blend(1, Gen4Palette.ROW - 1, Color.WHITE, level, _sprites[which].puppet.rig.colours)


func cry(which: int) -> void:
	_page.sounds.append({"kind": "cry", "species": int(_mons[which]["species"]), "form": int(_mons[which].get("form", 0))})
	await wait(Gen5View.FRAMES)
	while _page.playing(&"cry"):
		await ticked


func evolve() -> void: ## Until the new form has cried, or the old one after [method stop].
	_spark_frame = 0
	_sprites[0].puppet.held = true
	_fade = Vector3i(0, WHITE, 0)
	await _faded()
	await wait(STILL)
	_sprites[0].visible = false
	_picture.visible = true
	_pieces.clear()
	while _pieces.look != Gen5EvolutionPieces.Look.IDLE:
		await ticked
	came_apart.emit()
	_pieces.moving = true
	while _pieces.look != Gen5EvolutionPieces.Look.RETURNED:
		await ticked
	if not stopped:
		await wait(HOME_FOR)
		_rush()
	came_together.emit()
	while _held < 0:
		await ticked
	await _reveal()
	await cry(_shown)


func _rush() -> void:
	if _held < 0:
		_pace = RUSH


func _reveal() -> void:
	_picture.visible = false
	_shown = int(not stopped)
	_sprites[_shown].visible = true
	_whiten(_shown, WHITE)
	while _held < HOLD:
		await ticked
	darkens.emit()
	_fade = Vector3i(WHITE, 0, 0)
	await _faded()
	_sprites[_shown].puppet.held = false
	await wait(0 if stopped else REST)


func _faded() -> void:
	while _fade.x != _fade.y:
		await ticked


func stop() -> void:
	stopped = true
	_pieces.stop()
	_spark_frame = -1
	_quiet_in = STOPPED_FOR
	_rush()
