class_name Gen4HeartGoldOptionsPage
extends Gen4Page

## The options of HeartGold and SoulSilver (`options_app.c`), over a [member Gen4State.options] row:
## buttons on the touch screen, and the message box they change on the upper one.

const ARCHIVE: StringName = &"a/0/7/2"
enum Member { SPRITE_COLOURS = 0, COLOURS = 2, TOP_COLOURS, BUTTONS, TILES = 7, TOP_TILES, CELLS, ANIMATIONS = 13, MAP = 17, BORDER_MAP, TOP_MAP }
const BANK: int = 45
const KEYS: Array[String] = ["text_speed", "battle_scene", "battle_style", "sound", "button_mode", "frame"]
const COUNTS: Array[int] = [3, 2, 2, 2, 2, 20]
const FRAME_ROW: int = 5
const LAST_ROW: int = 6 ## With CONFIRM and QUIT.
enum Entry { TITLE, FIRST_LABEL, CONFIRM = 7, QUIT, FIRST_CHOICE, FIRST_FRAME = 40 }
const LINE: int = 24
const TEXT_Y: int = 5
const BORDER: Array[int] = [-8, -32, -56, -80, -104, -128] ## `sMenuEntryBorderYCoords`
const CHOICE_X: Array = [[124, 172, 220], [124, 172], [132, 212], [132, 212], [132, 212], [172]] ## Their texts' middles.
const BUTTON_X: Array = [[112, 160, 208], [112, 160], [112, 192], [112, 192], [112, 192]]
const FIRST_BUTTON_Y: int = 24
const ARROWS: Array[Vector2i] = [Vector2i(115, 144), Vector2i(213, 144)]
const ENDS: Array[Vector2i] = [Vector2i(188, 170), Vector2i(116, 170)] ## QUIT, and CONFIRM to its left.
const TOUCH: Array = [ ## `sOptionsAppTouchscreenHitboxes`, row by row.
	[Rect2i(112, 26, 39, 20), Rect2i(160, 26, 40, 20), Rect2i(208, 26, 40, 20)], [Rect2i(112, 50, 39, 20), Rect2i(160, 50, 40, 20)],
	[Rect2i(112, 74, 55, 19), Rect2i(192, 74, 55, 19)], [Rect2i(112, 98, 55, 19), Rect2i(192, 98, 55, 19)],
	[Rect2i(112, 122, 55, 20), Rect2i(192, 122, 55, 20)], [Rect2i(110, 146, 40, 20), Rect2i(208, 146, 45, 20)],
	[Rect2i(183, 172, 72, 19), Rect2i(128, 172, 52, 19)],
]
const TEXT_ROW: int = 13
const BOX_ROW: int = 12
const LABEL_INK := Vector2i(15, 2)
const CHOICE_INK := Vector2i(1, 2)
enum Look { PLAIN, LIT, PRESSED, LIT_PRESSED } ## Of CONFIRM and QUIT.
const SELECT: StringName = &"SEQ_SE_DP_SELECT"

var _texts: PackedStringArray
var _options: Dictionary
var _chosen: Dictionary
var _at: int = 0
var _confirms: int = 0 ## Which of [constant ENDS] is chosen.
var _leaving: bool = false
var _labels: Gen4Window
var _sample: Gen4Window
var _printer: Gen4Printer
var _marks: Array[Gen4Sprite] = [] ## The chosen button of each row, then the two arrows.
var _ends: Array[Gen4Sprite] = []


func _init(game_data: GameData, options: Dictionary) -> void:
	super(game_data)
	_options = options
	_chosen = options.duplicate()
	_texts = data.gen4_text(BANK)
	for row: int in KEYS.size():
		_chosen[KEYS[row]] = clampi(int(_chosen[KEYS[row]]), 0, COUNTS[row] - 1)
	_open_layers()
	_open_windows()
	_open_sprites()
	_move_to(0)
	fade(DARK, 0)


func _open_layers() -> void:
	top.colours.load(files, ARCHIVE, Member.TOP_COLOURS, 0, 2)
	top.layer(1).load_tiles(files, ARCHIVE, Member.TOP_TILES)
	top.layer(1).load_map(files, ARCHIVE, Member.TOP_MAP)
	bottom.colours.load(files, ARCHIVE, Member.COLOURS, 0, 2)
	bottom.layer(0).load_tiles(files, ARCHIVE, Member.TILES)
	bottom.layer(0).load_map(files, ARCHIVE, Member.BORDER_MAP)
	bottom.layer(2).load_tiles(files, ARCHIVE, Member.TILES)
	bottom.layer(2).load_map(files, ARCHIVE, Member.MAP)
	bottom.colours.put(Gen4Font.text_colours(data), TEXT_ROW * Gen4Palette.ROW)
	top.colours.put(Gen4Font.battle_colours(data), BOX_ROW * Gen4Palette.ROW)


func _open_windows() -> void:
	var font: Gen4Font = Gen4Font.of(data)
	_white_window(Rect2i(1, 0, 12, 3)).write(font, _texts[Entry.TITLE], 2, TEXT_Y)
	_white_window(Rect2i(24, 21, 7, 3)).write(font, _texts[Entry.QUIT], 0, 6)
	_white_window(Rect2i(15, 21, 7, 3)).write(font, _texts[Entry.CONFIRM], 0, 6)
	_labels = _white_window(Rect2i(1, 3, 30, 18))
	for row: int in KEYS.size():
		_labels.write(font, _texts[Entry.FIRST_LABEL + row], 4, row * LINE + TEXT_Y)
		_draw_choices(row)
	_sample = top.window(0, Rect2i(2, 19, 27, 4), BOX_ROW)
	_show_sample(false)


func _white_window(area: Rect2i) -> Gen4Window:
	var out: Gen4Window = bottom.window(1, area, TEXT_ROW)
	out.colours(LABEL_INK.x, LABEL_INK.y, 0)
	return out


func _open_sprites() -> void:
	bottom.sprite_colours.load(files, ARCHIVE, Member.SPRITE_COLOURS, 0, 1)
	bottom.sprite_colours.load(files, ARCHIVE, Member.SPRITE_COLOURS + 1, 1, 1)
	for row: int in BUTTON_X.size():
		_marks.append(_sprite(0, 0, 0 if BUTTON_X[row][1] == BUTTON_X[0][1] else 1, Vector2i(BUTTON_X[row][_chosen[KEYS[row]]], FIRST_BUTTON_Y + row * LINE)))
	for arrow: int in ARROWS.size():
		_marks.append(_sprite(1, 1 + arrow, 0, ARROWS[arrow]))
	for end: Vector2i in ENDS:
		var button: Gen4Sprite = _sprite(2, 3, Look.PLAIN, end)
		button.row = 1
		_ends.append(button)


func _sprite(characters: int, cells: int, sequence: int, at: Vector2i) -> Gen4Sprite:
	var out: Gen4Sprite = bottom.sprite(Gen4Cells.open(files, ARCHIVE, Member.BUTTONS + characters, Member.CELLS + cells, Member.ANIMATIONS + cells), sequence, at, 2)
	out.speed = Gen4Sprite.SPEED
	return out


func step(pad: Gen4Pad) -> void:
	bottom.step_sprites()
	if _printer != null:
		_printer.step(pad)
	if _leaving:
		if not fading() and _ends.all(func(button: Gen4Sprite) -> bool: return button.finished()):
			leave()
	elif not fading() and not _touch(pad):
		_listen(pad)


func _touch(pad: Gen4Pad) -> bool:
	if not pad.touched:
		return false
	for row: int in TOUCH.size():
		var choice: int = (TOUCH[row] as Array).find_custom(pad.touched_in)
		if choice < 0:
			continue
		if row == LAST_ROW:
			_confirms = choice
		_move_to(row)
		if row == LAST_ROW:
			_end()
		else:
			_choose(row, posmod(int(_chosen[KEYS[row]]) + (2 * choice - 1), COUNTS[row]) if row == FRAME_ROW else choice, 2 * choice - 1)
	return true


func _listen(pad: Gen4Pad) -> void:
	var turn: int = int(pad.hit(PokeButton.RIGHT)) - int(pad.hit(PokeButton.LEFT))
	var move: int = int(pad.hit(PokeButton.DOWN)) - int(pad.hit(PokeButton.UP))
	if _at == LAST_ROW:
		if turn != 0 and _confirms == int(turn > 0):
			_confirms = 1 - _confirms
			_light_ends()
			sound(SELECT)
	elif turn != 0:
		_choose(_at, posmod(int(_chosen[KEYS[_at]]) + turn, COUNTS[_at]), turn)
	if move != 0:
		_move_to(posmod(_at + move, LAST_ROW + 1))
		sound(SELECT)
	elif pad.hit(PokeButton.A) and _at == LAST_ROW:
		_end()
	elif pad.hit(PokeButton.B):
		_confirms = 0
		_end()


func _choose(row: int, choice: int, turn: int) -> void:
	_chosen[KEYS[row]] = choice
	sound(SELECT)
	_draw_choices(row)
	if row == FRAME_ROW:
		_marks[BUTTON_X.size() + int(turn > 0)].play(1, true)
		_show_sample(false)
		return
	_marks[row].position.x = BUTTON_X[row][choice]
	if row == 0:
		_show_sample(true)


func _move_to(row: int) -> void:
	_at = row
	bottom.layer(0).visible = row != LAST_ROW
	if row != LAST_ROW:
		bottom.layer(0).scroll = Vector2i(0, BORDER[row])
	_light_ends()


func _light_ends() -> void:
	for button: int in _ends.size():
		_ends[button].play(Look.LIT if _at == LAST_ROW and button == _confirms else Look.PLAIN)


func _end() -> void:
	_leaving = true
	_ends[_confirms].play(Look.LIT_PRESSED if _at == LAST_ROW else Look.PRESSED, true)
	sound(&"SEQ_SE_DP_SAVE" if _confirms == 1 else &"SEQ_SE_GS_GEARCANCEL")
	if _confirms == 1:
		_options.merge(_chosen, true)


func _draw_choices(row: int) -> void:
	var font: Gen4Font = Gen4Font.of(data)
	var left: int = 92 if row == FRAME_ROW else 108
	var first: int = Entry.FIRST_CHOICE + COUNTS.slice(0, row).reduce(func(sum: int, count: int) -> int: return sum + count, 0)
	_labels.fill_rect(Rect2i(left, row * LINE + TEXT_Y, _labels.tiles.x * Nds2d.TILE - left, mini(LINE, _labels.tiles.y * Nds2d.TILE - row * LINE - TEXT_Y)), 0)
	for choice: int in CHOICE_X[row].size():
		var shown: int = int(_chosen[KEYS[row]]) if row == FRAME_ROW else choice
		var colour: Vector2i = CHOICE_INK if shown == int(_chosen[KEYS[row]]) else LABEL_INK
		_labels.colours(colour.x, colour.y, 0)
		_labels.write(font, _texts[first + shown], int(CHOICE_X[row][choice]) - font.text_width(_texts[first + shown]) / 2, row * LINE + TEXT_Y)
	_labels.colours(LABEL_INK.x, LABEL_INK.y, 0)


func _show_sample(slowly: bool) -> void:
	_sample.fill(Gen4Font.PAPER)
	_sample.frame(data, Gen4Window.Frame.MESSAGE, _chosen["frame"])
	_printer = Gen4Printer.new(_sample, Gen4Font.of(data, Gen4Font.MESSAGE), _texts[Entry.FIRST_FRAME + int(_chosen["frame"])], Vector2i(4, 0))
	_printer.hurry = false
	_printer.speed = Gen4Printer.SPEEDS[_chosen["text_speed"]]
	if not slowly:
		_printer.finish()
