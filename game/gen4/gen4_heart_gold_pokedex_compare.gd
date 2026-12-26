class_name Gen4HeartGoldPokedexCompare
extends Gen4HeartGoldPokedexView

## Two looks of a species side by side (`PokedexApp_MainSeq_87`), from the front or both from behind; from
## three on either side can be given another.

enum Member { SUB_TILES = 93, MAIN_TILES = 94, SUB_MAP = 98, MAIN_MAP = 99 }
enum Line { NAME = 169, FORMS = 170, SWITCH = 171, CANCEL = 172 }
enum Shape { ARROW_UP = 64, ARROW_DOWN = 65, FRAME = 66 }
const TITLE: Array[int] = [1, 7, 5, 18, 2, 1]
const FORMS: Array[int] = [1, 13, 2, 6, 2, 1]
const LOOKS: Array[Array] = [[1, 0, 12, 16, 2, 1], [1, 16, 12, 16, 2, 1]]
const SWITCH: Array[int] = [1, 3, 20, 12, 3, 1]
const CANCEL: Array[int] = [1, 18, 20, 12, 3, 1]
const SWITCH_BUTTON := Rect2i(1, 20, 14, 3)
const CANCEL_BUTTON := Rect2i(16, 20, 15, 3)
const BUTTON_ROWS := Vector2i(11, 10)
const SWITCH_TOUCHED := Rect2i(8, 160, 112, 24)
const CANCEL_TOUCHED := Rect2i(128, 160, 128, 24)
const SIDES: Array[Rect2i] = [Rect2i(2, 67, 113, 50), Rect2i(130, 67, 124, 50)]
const ARROW_AREAS: Array[Rect2i] = [Rect2i(56, 48, 16, 16), Rect2i(56, 120, 16, 17), Rect2i(184, 48, 16, 16), Rect2i(184, 120, 16, 17)]
const ACROSS: Array[int] = [64, 192]
const ICON_Y: int = 80
const PICTURE_Y: int = 120
const ARROWS_Y := Vector2i(56, 128)
const FRAME_Y: int = 88
const CHOICE: int = 3 ## From so many looks on.
const LIGHT := Vector2i(15, 12)
const PALE := Vector2i(5, 9)

var looks: Array[Dictionary] = []
var shown: Array[int] = [0, 0]
var _behind: bool = false
var _side: int = 0
var _frame: Gen4Sprite
var _drawn: Array = [[], []] ## By side its name, its icon and its picture.


static func next_of(from: int, other: int, by: int, count: int) -> int: ## `ov18_021EDF48`: never the look on the other side.
	var out: int = posmod(from + by, count)
	return posmod(out + by, count) if out == other else out


func show_looks(all: Array[Dictionary], first: int) -> void:
	looks = all
	shown = [first, 0 if first != 0 else 1]
	top.background(3, Member.MAIN_TILES, Member.MAIN_MAP, 3)
	top.surface.set_priority(1, 1)
	bottom.background(3, Member.SUB_TILES, Member.SUB_MAP, 3)
	bottom.surface.set_priority(1, 0)
	var name: String = Gen4PokedexText.name(data, species)
	top.print_in(TITLE, Gen4Text.filled(top.say(Line.NAME), {0: name}), 72)
	bottom.print_in(FORMS, bottom.say(Line.FORMS), 24, PALE)
	bottom.print_in(SWITCH, bottom.say(Line.SWITCH), 48, LIGHT, true, 4)
	bottom.print_in(CANCEL, bottom.say(Line.CANCEL), 48, LIGHT, true, 4)
	if looks.size() >= CHOICE:
		for x: int in ACROSS:
			bottom.button(Shape.ARROW_UP, Vector2i(x, ARROWS_Y.x), 10, 0)
			bottom.button(Shape.ARROW_DOWN, Vector2i(x, ARROWS_Y.y), 10, 0)
		_frame = bottom.button(Shape.FRAME, Vector2i(ACROSS[0], FRAME_Y), 20, 0, 0)
	for side: int in 2:
		_show(side)


func _show(side: int) -> void:
	var look: Dictionary = looks[shown[side]]
	bottom.remove(_drawn[side].slice(0, 2))
	top.remove(_drawn[side].slice(2))
	var icon: Gen4Sprite = bottom.icon(species, look["form"], Vector2i(ACROSS[side], ICON_Y))
	icon.playing = false
	var face: int = Gen4Pics.Face.BACK if _behind else Gen4Pics.Face.FRONT
	_drawn[side] = [
		bottom.print_in(LOOKS[side], Gen4HeartGoldPokedexForms.named(data, species, look), 64, PALE), icon,
		Gen4HeartGoldPokedexForms.picture(top, species, look, face, Vector2i(ACROSS[side], PICTURE_Y)),
	]


func step(pad: Gen4Pad) -> void:
	if pad.hit(PokeButton.X) or pad.touched_in(SWITCH_TOUCHED):
		_behind = not _behind
		_sound.call(&"SEQ_SE_GS_ZKN04")
		_show(0)
		_show(1)
		light(3, SWITCH_BUTTON, BUTTON_ROWS)
	elif pad.hit(PokeButton.A) or pad.hit(PokeButton.B) or pad.touched_in(CANCEL_TOUCHED):
		_sound.call(&"SEQ_SE_GS_GEARCANCEL")
		light(3, CANCEL_BUTTON, BUTTON_ROWS, func() -> void: asked = &"forms")
	elif looks.size() >= CHOICE:
		_choose(pad)


func _choose(pad: Gen4Pad) -> void:
	var side: int = _side
	var by: int = int(pad.hit(PokeButton.DOWN)) - int(pad.hit(PokeButton.UP))
	for index: int in 2:
		if pad.touched_in(SIDES[index]) or pad.hit([PokeButton.LEFT, PokeButton.RIGHT][index]):
			side = index
	for index: int in ARROW_AREAS.size():
		if pad.touched_in(ARROW_AREAS[index]):
			side = index / 2
			by = 1 if index % 2 == 1 else -1
	if side == _side and by == 0:
		return
	chosen(pad.touched)
	_side = side
	_frame.position.x = ACROSS[side]
	if by != 0:
		shown[side] = next_of(shown[side], shown[1 - side], by, looks.size())
		_show(side)
