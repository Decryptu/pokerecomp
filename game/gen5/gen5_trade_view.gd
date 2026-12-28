class_name Gen5TradeView
extends RefCounted
## `pokemontrade_ircdemo.c`: one Pokémon hops off into its ball, the balls pass each other in a red beam, and the other one comes out.

signal ticked ## Sixty times a second.

const ARCHIVE: StringName = &"pokemontrade_2d"
enum Member { MODEL = 6, MOVES = 5, FLOWS = 7, SPARKS = 10, EYE = 11, TARGET = 12 }
const FLASH: StringName = &"pokemontrade_demo"
const FLASH_AT := Vector2i(128, 99)
const SCENE: int = 2 ## The priority of the model, the others' being over it.
const HALF_VIEW: float = 20.0
const NEAR_FAR := Vector2(1.0, 8000.0)
const UP := Vector3(0.0, 16.0, 1.0)
const WHITE: int = 16
const DOTS: float = 1.266 ## To one of the places' units, which count from the middle of the screen and upwards.
const STAND := Vector2(0.0, -23.0)
const ASIDE: float = 0.33 ## Of the way to its picture's middle.
const LEAVES := Vector4i(250, -50, -500, 300) ## From when, across, from and to how high above the middle.
const ARRIVES := Vector4i(251, 60, 300, -370)
const PASSES_FOR: int = 150
const NEARER: int = 2
const HOP: int = 12 ## Sixtieths of a second,
const HOPS_EVERY: int = 13 ## the next one after so many.
const LEAP: int = 15 ## How high the one that leaves hops,
const TURNS: int = 6 ## and when it turns its back in the air.
const JUMP: int = 10
const LANDS: int = 39
const HOP_SOUNDS: Dictionary[int, StringName] = {1: &"SEQ_SE_DANSA", 13: &"SEQ_SE_SYS_83"}
const WIPES: Dictionary[int, Vector3i] = { ## From when, how white the screens are at first and last, and for how long.
	130: Vector3i(0, WHITE, 20), 180: Vector3i(WHITE, 0, 25), 409: Vector3i(0, WHITE, 10), 420: Vector3i(WHITE, 0, 25),
}
const EMITTERS: Dictionary[int, int] = {20: 2, 200: 1, 350: 0, 600: 2}
const FLASHES: Array[int] = [3, 598]
const SHOWS: int = 4
const COMES: int = 615
const WAKES: int = 633
const LASTS: int = 659
const SOUNDS: Dictionary[StringName, Array] = {
	&"SEQ_SE_W554_PAKIN": [32], &"SEQ_SE_BOWA2": [33], &"SEQ_SE_KON": [38, 45, 56, 64, 494, 514, 528, 538, 547], &"SEQ_SE_TDEMO_001": [30, 605],
	&"SEQ_SE_W028_02": [110], &"SEQ_SE_TDEMO_009": [130], &"SEQ_SE_TDEMO_002": [241], &"SEQ_SE_TDEMO_003": [320], &"SEQ_SE_W054_01": [364],
	&"SEQ_SE_W179_02": [409], &"SEQ_SE_W307_03": [484], &"SEQ_SE_TDEMO_004": [569], &"SEQ_SE_TDEMO_005": [615],
}

var _page: Gen5StoryPage
var _view: Gen5View
var _eye: NdsCurve
var _target: NdsCurve
var _particles: NdsParticles
var _given: Gen5Sprite
var _back: Gen5Sprite
var _got: Gen5Sprite
var _flash: Gen4Sprite
var _sparks: NdsParticleView
var _asides: Dictionary[Gen5Sprite, float] = {}
var _still: Dictionary[Gen5Sprite, bool] = {} ## Whether it never leaves the ground.
var _running: bool = false
var _hopper: Gen5Sprite ## Who hops now,
var _hop := Vector3i.ZERO ## how high, for how long it has, and how long it does.
var _wipe := Vector4i.ZERO ## As in [constant WIPES], and since when.


func _init(page: Gen5StoryPage, given: Dictionary, got: Dictionary) -> void:
	_page = page
	_given = _stand(given)
	_back = _stand(given, true)
	_got = _stand(got)
	_given.visible = true
	_eye = NdsCurve.new(page.files.unpacked(ARCHIVE, Member.EYE))
	_target = NdsCurve.new(page.files.unpacked(ARCHIVE, Member.TARGET))
	_view = Gen5View.over(page.top, SCENE, HALF_VIEW)
	_view.camera.set_clip(NEAR_FAR)
	_view.add(page.files, ARCHIVE, Member.MODEL, [Member.MOVES, Member.FLOWS])
	_particles = NdsParticles.new(NdsParticleFile.open(page.files.unpacked(ARCHIVE, Member.SPARKS)))
	_sparks = NdsParticleView.new(_particles)
	_view.place(_sparks)
	_view.visible = false
	page.top.sprite_colours.load(page.files, FLASH, 3, 0, 1)
	_flash = page.top.sprite(Gen4Cells.open(page.files, FLASH, 2, 1, 0), 0, FLASH_AT)
	_flash.speed = Gen5View.FRAMES
	_flash.visible = false


func _stand(mon: Dictionary, back: bool = false) -> Gen5Sprite:
	var rig: Gen5Rig = Gen5Pics.rig(_page.data, mon, back)
	var out := Gen5Sprite.on(_page.top, rig, Vector2i.ZERO, 1)
	var record: Dictionary = Gen4Mon.record(_page.data, int(mon["species"]), int(mon.get("form", 0)))
	out.flip_x = not bool(record.get("no_flip", false))
	_still[out] = bool(mon.get("egg", false)) or bool(record.get("no_bounce", false))
	_asides[out] = rig.middle.x * (ASIDE if out.flip_x else -ASIDE)
	_put(out, STAND)
	out.puppet.held = true
	out.visible = false
	return out


func _put(sprite: Gen5Sprite, at: Vector2) -> void:
	sprite.position = Vector2(Gen4Surface.SIZE / 2) + (Vector2(at.x + _asides[sprite], -at.y) * DOTS + Vector2(0.0, Gen5Rig.STANDS_BELOW) * sprite.enlarged).round()


func wait(frames: int) -> void:
	for frame: int in frames:
		await ticked


func step() -> void:
	for frame: int in Gen5View.FRAMES:
		_step_hop()
		_step_wipe()
		if _running:
			_particles.step()
			_eye.frame = mini(_eye.frame + 1, _eye.frames - 1)
			_target.frame = mini(_target.frame + 1, _target.frames - 1)
		ticked.emit()
	if _running:
		var from := Transform3D(Basis.IDENTITY, _eye.place()).looking_at(_target.place(), UP)
		_view.see_from(from)
		_sparks.draw(from)
		_view.step()


func _step_hop() -> void:
	if _hopper == null:
		return
	_hop.z += 1
	var into: int = _hop.z % HOPS_EVERY
	_put(_hopper, STAND + Vector2(0.0, _hop.x * sin(PI * mini(into, HOP) / HOP)))
	if HOP_SOUNDS.has(_hop.z):
		_page.sound(HOP_SOUNDS[_hop.z])
	if _hop.z >= _hop.y:
		_put(_hopper, STAND)
		_hopper = null


func _step_wipe() -> void:
	if _wipe.z == 0:
		return
	_wipe.w += 1
	for surface: Gen4Surface in [_page.top, _page.bottom]:
		surface.brightness = _wipe.x + (_wipe.y - _wipe.x) * _wipe.w / _wipe.z
	if _wipe.w == _wipe.z:
		_wipe = Vector4i.ZERO


func _starts_hopping(sprite: Gen5Sprite, high: int, lasts: int) -> void:
	_hopper = null if _still[sprite] else sprite
	_hop = Vector3i(high, lasts, 0)


func turn_away() -> void: ## The one that leaves.
	_starts_hopping(_given, LEAP, HOPS_EVERY)
	await wait(TURNS)
	_given.visible = false
	_back.position = _given.position
	_back.visible = true
	_back.puppet.held = false
	if _hopper != null:
		_hopper = _back


func pass_over() -> void: ## From where it vanishes to where the other one stands there.
	_running = true
	for frame: int in range(1, LASTS):
		if EMITTERS.has(frame):
			_particles.emit(EMITTERS[frame])
		if WIPES.has(frame):
			var wipe: Vector3i = WIPES[frame]
			_wipe = Vector4i(wipe.x, wipe.y, wipe.z, 0)
		if frame in FLASHES:
			_flash.play(0, true)
		_flash.visible = frame >= FLASHES[0] and not _flash.finished()
		for name: StringName in SOUNDS:
			if frame in SOUNDS[name]:
				_page.sound(name)
		_vanish(frame)
		_pass_by(_back, LEAVES, frame)
		_pass_by(_got, ARRIVES, frame)
		_come_out(frame)
		await ticked
	_running = false
	_view.visible = false
	_particles.clear()


func _vanish(frame: int) -> void:
	if frame < SHOWS:
		_whiten(_back, mini(frame * WHITE / 2, WHITE))
	elif frame == SHOWS:
		_back.visible = false
		_back.enlarged = Vector2.ONE * NEARER
		_whiten(_back, 0)


func _pass_by(sprite: Gen5Sprite, way: Vector4i, frame: int) -> void:
	var since: int = frame - way.x
	if since < 0 or since > PASSES_FOR:
		return
	sprite.visible = since < PASSES_FOR
	_put(sprite, Vector2(way.y, lerpf(way.z, way.w, float(since) / PASSES_FOR)))


func _come_out(frame: int) -> void:
	if frame == COMES:
		_got.visible = true
		_put(_got, STAND)
		_starts_hopping(_got, JUMP, LANDS)
	if frame in range(COMES, COMES + 3):
		_whiten(_got, WHITE - (frame - COMES) * WHITE / 2)
	if frame == WAKES:
		_got.puppet.held = false


func _whiten(sprite: Gen5Sprite, level: int) -> void:
	sprite.palette.blend(1, Gen4Palette.ROW - 1, Color.WHITE, level, sprite.puppet.rig.colours)
