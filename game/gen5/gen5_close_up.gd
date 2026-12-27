class_name Gen5CloseUp
extends RefCounted
## N before one of three places, over the whole screen (`fld_faceup.c`): he blinks now and then, and his mouth moves while he speaks.

const FILES: StringName = &"fld_faceup"
const KINDS: int = 3
const PLACES := Vector3i(0, 4, 8) ## The first colours, tiles and map; one of each a kind.
const FACE := Vector2i(7, 11) ## The tiles and the map.
const BEHIND_TEXT: int = 3
const EYES := Rect2i(13, 8, 6, 2)
const MOUTH := Rect2i(14, 11, 4, 2)
const EYE_TILES: int = 0x160
const MOUTH_TILES: int = 0x184
const BLINK: Array[int] = [0, 1, 2, 1, 0]
const SPEECH: Array[int] = [1, 2, 1, 0]
const BLINK_STEPS: int = 2
const SPEECH_STEPS: Array[int] = [3, 2, 1] ## By the speed of the text.
const REST := Vector2i(80, 20) ## Steps from one blink to the next, and up to so many more.


class Motion:
	var area: Rect2i
	var tiles: int
	var pictures: Array[int]
	var every: int
	var going: bool = false
	var _at: int = 0
	var _wait: int = 0


	func _init(where: Rect2i, first: int, order: Array[int], steps: int) -> void:
		area = where
		tiles = first
		pictures = order
		every = steps


	func step(on: Gen4Layer) -> void: ## `FaceUpAnim_Update`: it stops only after its last picture.
		if _wait > 0:
			_wait -= 1
		elif going:
			on.fill(area, tiles + pictures[_at] * area.get_area(), area.size.x)
			_wait = every
			_at = (_at + 1) % pictures.size()
			going = _at != 0


var _page: Gen5FieldPage
var _place: Gen4Layer
var _face: Gen4Layer
var _eyes := Motion.new(EYES, EYE_TILES, BLINK, BLINK_STEPS)
var _mouth: Motion
var _rest: int = 0
var _heard: bool = false


func _init(page: Gen5FieldPage, kind: int) -> void:
	_page = page
	var which: int = mini(kind, KINDS - 1)
	var colours := Gen4Palette.new()
	colours.load(page.files, FILES, PLACES.x + which)
	colours.flush()
	_place = _lay(1, PLACES.y + which, PLACES.z + which, colours)
	_face = _lay(2, FACE.x, FACE.y, colours)
	_mouth = Motion.new(MOUTH, MOUTH_TILES, SPEECH, SPEECH_STEPS[clampi(int(page.state.options.get("text_speed", 1)), 0, SPEECH_STEPS.size() - 1)])


func _lay(order: int, tiles: int, map: int, colours: Gen4Palette) -> Gen4Layer:
	var out := Gen4Layer.new()
	out.palette = colours
	out.z_index = Gen4Surface.plane(BEHIND_TEXT, order)
	out.load_tiles(_page.files, FILES, tiles)
	out.load_map(_page.files, FILES, map)
	_page.top.add_child(out)
	return out


func step() -> void: ## `FaceUp_Task`
	var scenes: Gen5FieldScenes = _page.field.scenes
	var talk: Gen5Talk = _page.words.talk
	if scenes.speaks and talk.printing() and not talk.waiting():
		_heard = true
		_mouth.going = true
	elif scenes.speaks and _heard and not talk.printing():
		scenes.speaks = false
		_heard = false
	_mouth.step(_face)
	if _rest == 0:
		_eyes.going = true
		_rest = REST.x + _page.field.below(REST.y)
	else:
		_rest -= 1
	_eyes.step(_face)
	_face.add_up(scenes.face_seen, Gen4Layer.WHOLE - scenes.face_seen)
	_place.flush()
	_face.flush()


func close() -> void:
	_place.queue_free()
	_face.queue_free()
