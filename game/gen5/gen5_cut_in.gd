class_name Gen5CutIn
extends RefCounted

## A scene over a still picture of the top screen (`fld3d_ci.c`): up to two models, what comes out of a file of particles, and the lists of what is heard
## and of when the screens fade. A [method step] is a frame of the field.

const FILES: StringName = &"cutin_files"
const THINGS: StringName = &"fld3d_ci_resources"
const LISTS: StringName = &"cutin_lists"
const NONE: int = 0xFFFF
const END: int = 0xFFFFFFFF
const HEARD: Dictionary[StringName, int] = {&"black": 0x5E0, &"black2": 0x6FC} ## Where the pointers to the lists of sounds are.
const FADES: int = 0x66C ## Black 2's alone.
const FADE: int = 12
const CLIP := Vector2(1.0, 1024.0)
const HALF_VIEW: float = 20.0
const FAR_OFF: float = 128.0
const FLAT_TALL: float = 48.0 ## Half of what the flat camera sees.
const FLAT_HIGH: float = 0.1 ## Edges on the border of two rows go to the lower one.
const BEHIND: float = -700.0
const NUDGE := Vector3(0.0, 0.0, 64.0 / 4096.0)
const LAST_DRAWN: int = 100
const BLANKS: int = 2 ## Of the screen, to a frame of the field.

var done: bool = false
var frame: int = 0
var _page: Gen4Page
var _row: PackedByteArray
var _view: Gen5View
var _ground := TextureRect.new()
var _actors: Array[Actor] = []
var _particles: NdsParticles
var _specks: NdsParticleView
var _let_out: Array[int] = [] ## Frames until each emitter begins, -1 once it has.
var _sounds: Array[Vector2i] = [] ## A frame and what is heard on it.
var _fades: Array[Fade] = []
var _fade: Fade


class Actor:
	extends RefCounted
	var body: Gen4ModelBody
	var wait: int
	var frames: int = 0 ## Of the last of its animations, which tells when it is over.
	var frame: int = 0


class Fade:
	extends RefCounted
	var frame: int
	var screens: int
	var from: int
	var to: int
	var length: int
	var gone: int = 0


## [param flat]: for a battle, looked at without depth; [param dress] is given each model's number and textures before it is made.
func _init(page: Gen4Page, still: Gen5Still, number: int, flat: bool = false, dress: Callable = Callable()) -> void:
	_page = page
	_row = page.files.unpacked(FILES, number)
	_ground.texture = still.get_texture()
	_ground.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_ground.size = Gen4Surface.SIZE
	_ground.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ground.z_index = Gen5Transition.OVER_ALL
	page.top.add_child(_ground)
	_view = Gen5View.over(page.top, 0, HALF_VIEW)
	_view.z_index = Gen5Transition.OVER_ALL + 1
	_look(flat)
	_place_actors(flat, dress)
	_place_particles()
	_read_lists(number)


static func dims(files: Gen4Files, number: int) -> bool: ## Whether the picture behind it is darkened.
	return files.unpacked(FILES, number).decode_u16(32) != 0


func close() -> void:
	_ground.queue_free()
	_view.queue_free()


func _look(flat: bool) -> void:
	_view.camera.set_clip(CLIP)
	if flat:
		_view.camera.set_half_view(PI / 4.0)
		_view.camera.set_distance(FLAT_TALL)
		_view.camera.set_flat(true)
	_view.camera.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, FLAT_HIGH if flat else 0.0, FAR_OFF))


func _place_actors(flat: bool, dress: Callable) -> void:
	for index: int in 2:
		var model: int = _row.decode_u16(8 + index * 2)
		if model == NONE:
			continue
		var movements: Array[int] = []
		for slot: int in 4:
			var movement: int = _row.decode_u16(16 + index * 8 + slot * 2)
			if movement != NONE:
				movements.append(movement)
		var sheet := NdsTexture.open(_page.files.unpacked(THINGS, model))
		if dress.is_valid():
			dress.call(index, sheet)
		var actor := Actor.new()
		actor.body = _view.add(_page.files, THINGS, model, movements, Vector3.ZERO, false, sheet)
		actor.body.place.position.z = BEHIND if flat else 0.0
		actor.wait = _row.decode_u16(12 + index * 2)
		if not movements.is_empty():
			actor.frames = _length(_page.files.unpacked(THINGS, movements[-1]))
		_actors.append(actor)
		_pose(actor)


static func _length(file: PackedByteArray) -> int:
	var joints := NdsModelJoints.parse(file)
	return joints.frames if joints != null else NdsModelAnimation.parse(file).frames


func _place_particles() -> void:
	var file: int = _row.decode_u32(0)
	if file == NONE:
		return
	_particles = NdsParticles.new(NdsParticleFile.open(_page.files.unpacked(THINGS, file)), file)
	_specks = NdsParticleView.new(_particles)
	_specks.look_through(NdsParticleView.deep(), LAST_DRAWN)
	_view.place(_specks)
	for index: int in mini(_particles.file.kinds.size(), 2):
		_let_out.append(_row.decode_u16(4 + index * 2))


func _read_lists(number: int) -> void:
	var family: StringName = Gen5Layout.family(_page.data.id)
	var bytes: PackedByteArray = Gen5Tables.of(_page.files, LISTS)
	var base: int = Gen5Tables.ROWS[LISTS][_page.data.id][1]
	var which: int = number if family == Gen5Layout.FIRST else _row.decode_u16(34)
	var at: int = bytes.decode_u32(HEARD[family] + which * 4) - base
	while bytes.decode_u32(at) != END:
		_sounds.append(Vector2i(bytes.decode_u32(at + 4), bytes.decode_u32(at)))
		at += 8
	at = bytes.decode_u32(FADES + which * 4) - base if family == Gen5Layout.SECOND else -1
	while at >= 0 and bytes.decode_u32(at) != END:
		var fade := Fade.new()
		fade.frame = bytes.decode_u32(at)
		fade.screens = bytes.decode_u16(at + 4)
		fade.from = bytes.decode_s16(at + 6)
		fade.to = bytes.decode_s16(at + 8)
		fade.length = bytes[at + 10]
		_fades.append(fade)
		at += FADE


# --- As time goes by ----------------------------------------------------------------------------------------------

func step() -> void: ## [member done] once nothing in it moves any more; its fades may still be on their way.
	frame += 1
	var over: bool = _step_particles()
	for actor: Actor in _actors:
		over = _step_actor(actor) and over
	if not _sounds.is_empty() and _sounds[0].x == frame:
		_page.sound(_sounds.pop_front().y)
	step_fade()
	done = over


func _step_particles() -> bool:
	var begun: bool = _let_out.all(func(wait: int) -> bool: return wait < 0)
	for index: int in _let_out.size():
		if _let_out[index] == 0:
			_particles.emit(index).at += NUDGE
		_let_out[index] = maxi(_let_out[index] - 1, -1)
	if _particles == null:
		return frame > 1
	_specks.draw(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, NdsParticleView.DISTANCE)))
	_particles.step()
	return begun and _particles.emitters.is_empty()


func _step_actor(actor: Actor) -> bool:
	if actor.wait > 0:
		actor.wait -= 1
		return false
	actor.frame += 1
	_pose(actor)
	return actor.frame >= actor.frames


func _pose(actor: Actor) -> void:
	Gen5View.hold(actor.body, actor.frame)
	actor.body.pose(_view.camera.basis)


func fading() -> bool:
	return _fade != null


func step_fade() -> void: ## `Field3DCutin_AllFadeTCB`
	if not _fades.is_empty() and _fades[0].frame == frame:
		_fade = _fades.pop_front()
	if _fade == null:
		return
	_fade.gone = mini(_fade.gone + BLANKS, _fade.length)
	var level: int = _fade.from + (_fade.to - _fade.from) * _fade.gone / _fade.length
	for index: int in 2:
		var screen: Gen4Surface = [_page.top, _page.bottom][index]
		if _fade.screens & 1 << index != 0:
			screen.brightness = -level
		if _fade.screens & 4 << index != 0:
			screen.brightness = level
	if _fade.gone == _fade.length:
		_fade = null
