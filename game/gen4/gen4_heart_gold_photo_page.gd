class_name Gen4HeartGoldPhotoPage
extends Gen4Page
## A photo of HeartGold's album seen from close by (`FieldTask_ViewPhoto`, `view_photo.c`): its scene in a black margin on
## the upper screen, its card on the lower one with the way to the photos before and after it. Answers `{photo}`, the last
## one seen.

enum Part { EXIT, BACK, ON }
const SPOTS: Array[Vector2i] = [Vector2i(224, 176), Vector2i(88, 40), Vector2i(168, 40)] ## By [enum Part].
const SEQUENCES: Array[int] = [8, 0, 3]
const PRESSED: int = 1 ## Sequences on from those.
const NOWHERE: int = 2 ## The same, for an arrow that leads to no photo.
const SPEED: float = 2.0 ## Of their sequences.
const PRESSED_STEPS: int = 2 ## From the end of a button's to the dark.
const PRESS: Array[Rect2i] = [Rect2i(194, 162, 60, 26), Rect2i(80, 24, 16, 32), Rect2i(160, 24, 16, 32)]
const DECIDED: StringName = &"SEQ_SE_DP_DECIDE"
const MOVED: StringName = &"SEQ_SE_DP_SELECT"
const MARGIN_LAYER: int = 3

var state: Gen4State
var photos: Array
var photo: int
var scene: Gen4PhotoScene
var _note: Gen4HeartGoldPhotoNote
var _parts: Array[Gen4Sprite] = []
var _pressed: int = -1 ## A [enum Part].
var _wait: int = 0


func _init(game_data: GameData, game_state: Gen4State, first: int) -> void:
	super(game_data)
	state = game_state
	photos = Gen4Photos.all(state)
	_note = Gen4HeartGoldPhotoNote.new(data, state, bottom, true)
	Gen4HeartGoldPhotoNote.name_exit(data, bottom)
	var cells: Gen4Cells = Gen4HeartGoldPhotoNote.cells(files, bottom)
	for part: int in SPOTS.size():
		var sprite: Gen4Sprite = bottom.sprite(cells, SEQUENCES[part], SPOTS[part], 2 if part == Part.EXIT else 0)
		sprite.speed = SPEED
		_parts.append(sprite)
	top.backdrop = false
	_draw_margin()
	scene = Gen4PhotoScene.new(data, top)
	scene.inset = true
	scenes[0] = scene.view
	_show(first)


func _draw_margin() -> void:
	var window: Gen4Window = top.window(MARGIN_LAYER, Rect2i(Vector2i.ZERO, Gen4Surface.SIZE / Nds2d.TILE))
	window.palette.put(PackedByteArray([0, 0, 0, 255, 0, 0, 0, 255]))
	window.fill(1)
	window.fill_rect(Gen4PhotoScene.INSET, 0)


func _show(which: int) -> void:
	photo = which
	_pressed = -1
	scene.open(state, photos[photo])
	_note.tell(photos[photo])
	_parts[Part.EXIT].play(SEQUENCES[Part.EXIT])
	for part: Part in [Part.BACK, Part.ON]:
		_parts[part].play(SEQUENCES[part] + (0 if _leads(part) else NOWHERE))
	fade(DARK, 0)


func _leads(part: Part) -> bool:
	return photo > 0 if part == Part.BACK else photo < photos.size() - 1


func step(pad: Gen4Pad) -> void:
	scene.step()
	bottom.step_sprites()
	if fading() or finished:
		return
	if _pressed >= 0:
		_wait += int(_parts[_pressed].finished())
		if _wait > PRESSED_STEPS:
			fade(0, DARK, 6, 1, _go)
	elif pad.touched_in(PRESS[Part.EXIT]) or pad.hit(PokeButton.A) or pad.hit(PokeButton.B):
		_press(Part.EXIT, DECIDED)
	elif (pad.touched_in(PRESS[Part.BACK]) or pad.hit(PokeButton.LEFT)) and _leads(Part.BACK):
		_press(Part.BACK, MOVED)
	elif (pad.touched_in(PRESS[Part.ON]) or pad.hit(PokeButton.RIGHT)) and _leads(Part.ON):
		_press(Part.ON, MOVED)


func _press(part: Part, heard: StringName) -> void:
	_pressed = part
	_wait = 0
	_parts[part].play(SEQUENCES[part] + PRESSED, true)
	sound(heard)


func _go() -> void:
	if _pressed == Part.EXIT:
		finish({"photo": photo})
	else:
		_show(photo + (1 if _pressed == Part.ON else -1))


func close() -> void:
	scene.close()
	super()
