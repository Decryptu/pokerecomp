class_name Gen5GearHelpPage
extends Gen5GearPage
## The pages that tell how the C-Gear is used (`cg_help.c`). It answers `{"action": &"back"}`.

const TEXTS: Dictionary[StringName, int] = {Gen5Layout.FIRST: 21, Gen5Layout.SECOND: 24}
const PAGES: Dictionary[StringName, int] = {Gen5Layout.FIRST: 12, Gen5Layout.SECOND: 15}
const COLOURS: int = 1
const FRAME_MAP: int = 10
const GEAR: StringName = &"c_gear"
const TITLE := Rect2i(2, 4, 28, 4)
const TITLE_AT := Vector2i(40, 8)
const TEXT := Rect2i(2, 9, 28, 12)
const PICTURE_AT := Vector2i(32, 48)
const BUTTONS: Array[Rect2i] = [Rect2i(0, 21, 11, 3), Rect2i(11, 21, 11, 3), Rect2i(22, 21, 10, 3)] ## PREVIOUS, NEXT and QUIT,
const BUTTON_TEXTS: Array[int] = [2, 0, 1] ## whose words come after the pages'.
const QUIT: int = 2
const SPRITE_COLOURS: Dictionary[StringName, Vector2i] = {Gen5Layout.FIRST: Vector2i(19, -7), Gen5Layout.SECOND: Vector2i(14, 1)} ## A boy's, and how far a girl's are from them.
const SPRITES: Dictionary[StringName, Array] = {Gen5Layout.FIRST: [[22, 21, 20]], Gen5Layout.SECOND: [[16, 17, 18], [19, 29, 30]]}
const PICTURES: Dictionary[StringName, Array] = { ## Which of these sprites is on each page, its motion, and the picture that it stays at.
	Gen5Layout.FIRST: [[0, 8], [0, 10], [0, 10], [0, 9], [0, 9], [0, 9], [0, 9], [0, 9], [0, 41], [0, 16], [0, 14, 1], [0, 38, 0]],
	Gen5Layout.SECOND: [
		[1, 0], [1, 2], [1, 2], [1, 1], [1, 1], [1, 1], [1, 1], [1, 1], [0, 31], [0, 31], [0, 12], [0, 12], [0, 10], [0, 6], [0, 6],
	],
}

const TILES: Array[int] = [0x0C, 0x14, 0x14, 0x10, 0x10, 0x10, 0x10, 0x10] ## Of the board, behind the first of these pictures.
const TILES_AT := Vector2i(2, 4)
const TILES_ROW: int = 10
const TILES_COLOURS: int = 13

var _texts: PackedStringArray
var _family: StringName
var _at: int = 0
var _title: Gen5Window
var _picture: Gen4Sprite
var _windows: Array[Gen4Window] = []
var _buttons: Array[Gen5Buttons] = []


func _live() -> void:
	_family = Gen5Layout.family(data.id)
	_texts = data.gen4_text(TEXTS[_family])
	_lay_plate(COLOURS, FRAME_MAP)
	bottom.set_priority(MESSAGE, 1)
	bottom.sprite_colours.load(files, GEAR, SPRITE_COLOURS[_family].x + SPRITE_COLOURS[_family].y * state.gender)
	if _family == Gen5Layout.FIRST:
		bottom.colours.load(files, GEAR, TILES_COLOURS, TILES_ROW, 1, 1)
		bottom.layer(WORDS).load_tiles(files, GEAR, 0)
	_title = Gen5Window.open(bottom, data, MESSAGE, TITLE, Gen5Font.Colours.SYSTEM)
	_title.dress_up(data, Gen5Window.Edge.SYSTEM, 1)
	_title.palette.set_colour(1, Color.BLACK)
	for index: int in BUTTONS.size():
		var row: Array = [_texts[PAGES[_family] * 2 + BUTTON_TEXTS[index]], index, 14, index == QUIT]
		_buttons.append(Gen5Buttons.new(bottom, data, WORDS, [row], BUTTONS[index].position, BUTTONS[index].size.x, true))
		_buttons[index].lit = false
	_turn()
	fade(DARK, 0, FADE)
	while true:
		await clock.until(_still)
		var chosen: int = await _press()
		if chosen == QUIT:
			break
		_at += 1 if chosen == 1 else -1
		_turn()
	_leave({"action": &"back"})


func _press() -> int:
	var chosen: int = -1
	while chosen < 0:
		await clock.stepped
		for index: int in _buttons.size():
			if _is_there(index) and _buttons[index].touched(pad):
				chosen = index
	while _buttons[chosen].step(pad) == Gen5Buttons.NOTHING:
		if _buttons[chosen].heard != &"":
			sound(_buttons[chosen].heard)
		await clock.stepped
	_buttons[chosen].lit = false
	return chosen


func _is_there(button: int) -> bool:
	return button == QUIT or (_at > 0 if button == 0 else _at < PAGES[_family] - 1)


func _turn() -> void:
	for window: Gen4Window in _windows:
		Gen4Talk.drop(window)
	_windows.clear()
	_title.fill(1)
	_title.colours(15, 2, 1)
	_title.write(Gen5Font.of(data), _texts[_at], TITLE_AT.x, TITLE_AT.y)
	_windows.append(_write(TEXT, _texts[PAGES[_family] + _at]))
	Gen4Talk.drop(_picture)
	var picture: Array = PICTURES[_family][_at]
	var members: Array = SPRITES[_family][picture[0]]
	_picture = _moving(bottom, Gen4Cells.open(files, GEAR, members[0], members[1], members[2]), picture[1], PICTURE_AT, 0)
	if picture.size() > 2:
		_picture.set_frame(picture[2])
		_picture.playing = false
	if _family == Gen5Layout.FIRST:
		for index: int in 16:
			var tile: int = TILES[_at] + index % 4 + index / 4 * 32 | TILES_ROW << 12 if _at < TILES.size() else 0
			bottom.layer(WORDS).put_entry(TILES_AT.x + index % 4, TILES_AT.y + index / 4, tile)
	for index: int in _buttons.size():
		_buttons[index].shown = _is_there(index)
