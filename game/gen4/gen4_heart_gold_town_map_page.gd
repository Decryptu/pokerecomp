class_name Gen4HeartGoldTownMapPage
extends Gen4Page

## The map of Johto and Kanto outside the Pokégear (`fly_map.c`): on a wall, or where a town to fly
## to is picked, which answers with `{map, block}`. The other screen names the place under the cursor
## and, for a flight, tells of it.

const ARCHIVE: StringName = Gen4HeartGoldTownMapBoard.ARCHIVE
enum Member { TOP_COLOURS = 62, COLOURS, BACK_TILES, BACK, FRAME_TILES, FRAME }
enum Line { CHOOSE = 4, FLY_TO, CLOSE, FLY, QUIT }
const COLUMN: int = 32 ## Where the map's first column is seen.
const MESSAGE_ROW: int = 10
const LIST_ROW: int = 14
const BUTTON_FONT: int = 4
const MAP_TOUCH := Rect2i(40, 16, 185, 129)
const CLOSE_TOUCH := Rect2i(194, 152, 61, 33)
const CLOSE_PRESSED := Rect2i(0, 24, 8, 4) ## Of the frame's map.
const CLOSE_AT := Vector2i(24, 20)
const CLOSE_WIDTH: int = 48
const LIST_AT: Array[Vector2i] = [Vector2i(11, 4), Vector2i(3, 4)]
const LIST_ASIDE: Array[int] = [8, 15] ## Columns the list would hide.

var mode: Gen4TownMapPage.Mode
var board: Gen4HeartGoldTownMapBoard
var _state: Gen4State
var _texts: PackedStringArray
var _from: Gen4HeartGoldTownMapRules.Region
var _frame: PackedInt32Array
var _notes: Gen4HeartGoldTownMapNotes
var _message: Gen4Window
var _list: Gen4HeartGoldTouchList
var _pulling: bool = false


## [param where] is [method Gen4FieldPlaces.whereabouts], and `inside`: the block of the region a map without one of its own stands for.
func _init(game_data: GameData, state: Gen4State, how: Gen4TownMapPage.Mode, where: Dictionary) -> void:
	super(game_data)
	_state = state
	mode = how
	_texts = data.gen4_text(Gen4HeartGoldTownMapNotes.BANK)
	var outside: Vector2i = where.get("block", Vector2i.ZERO)
	var inside: Vector2i = where.get("inside", Vector2i.ZERO)
	_from = Gen4HeartGoldTownMapRules.region_of(outside)
	_open_top()
	_open_bottom()
	var at: Vector2i = (inside if inside != Vector2i.ZERO else outside) + Gen4HeartGoldTownMapRules.LOWER
	board = Gen4HeartGoldTownMapBoard.new(bottom, data, state, Gen4HeartGoldTownMapRules.of(data, state), at, Vector2i(COLUMN, 0))
	if _flies():
		board.show_towns(_from)
	_say(-1)
	_look()
	fade(DARK, 0)


func _flies() -> bool:
	return mode == Gen4TownMapPage.Mode.FLY


func _open_top() -> void:
	top.colours.load(files, ARCHIVE, Member.TOP_COLOURS)
	top.layer(0).load_tiles(files, ARCHIVE, Member.BACK_TILES)
	top.layer(0).load_map(files, ARCHIVE, Member.BACK)
	top.set_priority(0, 3)
	_notes = Gen4HeartGoldTownMapNotes.new(top, data, _state, &"fly" if _flies() else &"wall")


func _open_bottom() -> void:
	bottom.colours.load(files, ARCHIVE, Member.COLOURS)
	bottom.layer(1).load_tiles(files, ARCHIVE, Member.FRAME_TILES)
	_frame = Nds2d.screen(files.unpacked(ARCHIVE, Member.FRAME))["entries"]
	bottom.layer(1).copy_map(_frame, 32, Rect2i(0, 0, 32, 24), Vector2i.ZERO)
	_message = bottom.window(0, Rect2i(0, 21, 25, 2), MESSAGE_ROW)
	_message.colours(3, 2, 0)
	var label: Gen4Window = bottom.window(0, Rect2i(25, 21, 6, 2), MESSAGE_ROW)
	label.colours(3, 1, 0)
	var font: Gen4Font = Gen4Font.of(data, BUTTON_FONT)
	label.write(font, _texts[Line.CLOSE], (CLOSE_WIDTH - font.text_width(_texts[Line.CLOSE])) / 2)


func _say(map: int) -> void: ## `PokegearMap_PrintLandmarkNameAndFlavorText`: -1 asks for a destination.
	if _flies():
		_message.fill(0)
		_message.write(Gen4Font.of(data), _texts[Line.CHOOSE] if map < 0 else Gen4Text.filled(_texts[Line.FLY_TO], {0: Gen4HeartGoldTownMapNotes.named(data, map)}), 8)


func _look() -> void: ## What is under the cursor, on both screens.
	var town: int = board.aim(_from) if _flies() else -1
	var place: Dictionary = board.rules.place_at(board.square) if town < 0 else board.rules.place_of(int(board.rules.flights[town]["name"]))
	_notes.show_place(place, board.square)
	if not _flies():
		board.light(int(place.get("map", -1)))


func step(pad: Gen4Pad) -> void:
	bottom.step_sprites()
	if fading() or finished:
		return
	if _list != null:
		_ask(pad)
		return
	if not board.moving():
		if pad.touch == Gen4Pad.NO_TOUCH:
			_pulling = false
			_listen(pad)
		elif _pulling:
			board.pull(pad.touch)
		elif pad.touched:
			_touch(pad)
	board.step()


func _listen(pad: Gen4Pad) -> void:
	if pad.hit(PokeButton.A) and _flies():
		if board.aimed >= 0:
			_choose(board.cursor.position.x)
	elif pad.hit(PokeButton.B):
		_close()
	elif board.go(Gen4HeartGoldTownMapBoard.way_of(pad)):
		_look()


func _touch(pad: Gen4Pad) -> void:
	if pad.touched_in(CLOSE_TOUCH):
		bottom.layer(1).copy_map(_frame, 32, CLOSE_PRESSED, CLOSE_AT)
		_close()
	elif pad.touched_in(MAP_TOUCH) and bottom.layer(1).pixel(pad.touch) == 0:
		sound(&"SEQ_SE_GS_GEARMAPTOUCH")
		board.touch(pad.touch)
		_look()
		if board.aimed >= 0:
			_choose(pad.touch.x)
		else:
			_pulling = true


func _close() -> void:
	sound(&"SEQ_SE_GS_GEARCANCEL")
	leave()


func _choose(from: float) -> void: ## `ov101_021EB784`: asks whether to fly there, beside the cursor.
	sound(&"SEQ_SE_GS_GEARDECIDE")
	_say(int(board.rules.flights[board.aimed]["name"]))
	var column: int = (int(from) - COLUMN) / Nds2d.TILE
	_list = Gen4HeartGoldTouchList.new(bottom, data, 0, LIST_AT[int(column >= LIST_ASIDE[0] and column <= LIST_ASIDE[1])], LIST_ROW, _texts.slice(Line.FLY, Line.QUIT + 1))
	sound(_list.heard)


func _ask(pad: Gen4Pad) -> void:
	var answer: int = _list.step(pad)
	if _list.heard != &"":
		sound(_list.heard)
	if answer == Gen4List.NOTHING:
		return
	_list.close()
	_list = null
	if answer == 0:
		leave({"map": int(board.rules.flights[board.aimed]["map"]), "block": board.square - Gen4HeartGoldTownMapRules.LOWER})
	else:
		_say(-1)
