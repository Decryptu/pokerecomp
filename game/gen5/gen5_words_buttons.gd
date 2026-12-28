class_name Gen5WordsButtons
extends RefCounted
## What is below the words of a phrase being made: the phrases' five lists, OK and QUIT, or the search's buttons (`easy_chat_input_view_menu.c`).

enum Text { OK = 14, QUIT, SUBMIT = 18, ERASE, BACK }
enum Member { COLOURS = 7, DEAD_COLOURS = 9, CHARS = 13, CELLS = 35, ANIMS = 41 }
enum Type { BEFORE = 0, AFTER = 6, SWITCH = 7 } ## The lists are between the first two.

const TEXTS: Dictionary[StringName, int] = {Gen5Layout.FIRST: 146, Gen5Layout.SECOND: 159}
const LAYER: int = 0
const TYPES: int = 8
const TYPE: int = 24 ## Dots across.
const TYPES_Y: int = 168
const CHOSEN_ROW: int = 2
const PULSE := Vector3i(43, 75, 59) ## The colours of that row that come and go, and those they go between.
const PULSES: int = 5
const ARROWS: Array[Vector3i] = [Vector3i(8, 20, 17), Vector3i(240, 20, 18)] ## Places and motions.
const RETURN_ROW: int = 12
const RETURN_AT := Vector2i(232, 168)
const RETURN: int = 1
const RETURN_PUSHED: int = 9
const EDIT_AT: Array[Vector2i] = [Vector2i(23, 18), Vector2i(23, 21)]
const SEARCH_AT: Array[Vector2i] = [Vector2i(5, 21), Vector2i(14, 21), Vector2i(23, 21)]
const WIDE: int = 9

var _data: GameData
var _surface: Gen4Surface
var _buttons: Array[Gen5Buttons] = []
var _types: Array[Gen4Sprite] = []
var _arrows: Array[Gen4Sprite] = []
var _return: Gen4Sprite
var _plain: Gen4Cells
var _chosen: Gen4Cells
var _blink: Gen5Blink
var _flashing: int = -1
var _dead := Gen4Palette.new(Gen4Palette.ROW * 2)


func _init(data: GameData, surface: Gen4Surface) -> void:
	_data = data
	_surface = surface
	var files: Gen4Files = data.gen4_files()
	_plain = Gen4Cells.open(files, Gen5Sentence.ARCHIVE, Member.CHARS, Member.CELLS, Member.ANIMS)
	_chosen = Gen4Cells.open(files, Gen5Sentence.ARCHIVE, Member.CHARS, Member.CELLS, Member.ANIMS).one_row()
	for type: int in TYPES:
		_types.append(_sprite(_plain, type * 2, Vector2i(type * TYPE if type != Type.SWITCH else 0, TYPES_Y)))
	for arrow: Vector3i in ARROWS:
		_arrows.append(_sprite(_plain, arrow.z, Vector2i(arrow.x, arrow.y)))
	Gen5Common.load_colours(data, surface.sprite_colours, Gen5Common.Icons.TOUCH, RETURN_ROW)
	_return = _sprite(Gen5Common.cells(data, Gen5Common.Icons.TOUCH), RETURN, RETURN_AT, 3)
	_return.row = RETURN_ROW
	_dead.put(Nds2d.palette(files.unpacked(Gen5Sentence.ARCHIVE, Member.DEAD_COLOURS)), 0, Gen4Palette.ROW * 2)
	var colours: PackedByteArray = Nds2d.palette(files.unpacked(Gen5Sentence.ARCHIVE, Member.COLOURS))
	_blink = Gen5Blink.new(
			surface.sprite_colours, PULSE.x, colours.slice(PULSE.y * 4, (PULSE.y + PULSES) * 4), colours.slice(PULSE.z * 4, (PULSE.z + PULSES) * 4))
	clear()


func _sprite(cells: Gen4Cells, sequence: int, at: Vector2i, priority: int = 0) -> Gen4Sprite:
	var out: Gen4Sprite = _surface.sprite(cells, sequence, at, priority, 0)
	out.speed = Gen5View.FRAMES
	return out


func clear() -> void:
	for buttons: Gen5Buttons in _buttons:
		buttons.close()
	_buttons.clear()
	for sprite: Gen4Sprite in _types + _arrows + ([_return] as Array[Gen4Sprite]):
		sprite.visible = false


func _open(texts: Array[Text], places: Array[Vector2i]) -> void:
	for index: int in texts.size():
		var row: Array = [_data.gen4_text(TEXTS[Gen5Layout.family(_data.id)])[texts[index]], index, Gen5Buttons.INK, index == texts.size() - 1]
		_buttons.append(Gen5Buttons.new(_surface, _data, LAYER, [row], places[index], WIDE, true))
	light(-1)


func show_edit(with_types: bool) -> void:
	clear()
	_open([Text.OK, Text.QUIT], EDIT_AT)
	for sprite: Gen4Sprite in _types.slice(0, Type.SWITCH) + _arrows:
		sprite.visible = with_types


func show_groups(mode: Gen5WordsGroups.Mode) -> void:
	clear()
	_types[Type.SWITCH].visible = true
	_types[Type.SWITCH].play(Type.SWITCH * 2, true)
	if mode == Gen5WordsGroups.Mode.LETTERS:
		_open([Text.SUBMIT, Text.ERASE, Text.BACK], SEARCH_AT)
	else:
		show_return()


func show_return() -> void:
	_return.visible = true
	_return.play(RETURN, true)


func enable(index: int, on: bool) -> void:
	_buttons[index].wear(null if on else _dead)


func light(index: int) -> void: ## The one the cursor is on, if any.
	for button: int in _buttons.size():
		_buttons[button].lit = button == index


func step() -> void:
	_blink.step()
	for index: int in _buttons.size():
		if index != _flashing:
			_buttons[index].pulse()
		elif _buttons[index].step(Gen4Pad.new()) != Gen5Buttons.NOTHING:
			_buttons[index].settle()
			_flashing = -1


# The lists of phrases.


func choose_list(list: int) -> void:
	for type: int in range(Type.BEFORE + 1, Type.AFTER):
		var chosen: bool = type - 1 == list
		if _types[type].sequence != type * 2 + int(chosen):
			if chosen:
				_blink.turn = 0
			_types[type].show_cells(_chosen if chosen else _plain, type * 2 + int(chosen))
			_types[type].row = CHOSEN_ROW if chosen else 0
			_types[type].play(type * 2 + int(chosen), true)


func push(type: Type) -> void:
	_types[type].play(type * 2 + 1, true)


func pushed(type: Type) -> bool: ## Its motion is over.
	return _types[type].finished()


# Those that answer.


func flash(index: int) -> void:
	light(index)
	_buttons[index].choose(0)
	_flashing = index


func flashed() -> bool: ## It is over.
	return _flashing < 0


func go_back() -> void:
	if _return.visible:
		_return.play(RETURN_PUSHED, true)
	else:
		flash(_buttons.size() - 1)


func gone_back() -> bool:
	return _return.finished() if _return.visible else flashed()


func touched_return(pen: Vector2i) -> bool:
	return _return.visible and Rect2i(RETURN_AT, Vector2i(TYPE, TYPE)).has_point(pen)
