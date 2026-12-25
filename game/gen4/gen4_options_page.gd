class_name Gen4OptionsPage
extends Gen4Page

## The OPTIONS screen of Diamond, Pearl and Platinum (`options_menu.c`), over a [member Gen4State.options] row.

enum State { CHOOSE, ASK, ANSWER }
const BANKS: Dictionary = {&"diamond": 206, &"platinum": 220}
const ROWS: Array = [ ## The option, its label, its first choice, how many there are, and its description.
	["text_speed", 3, 10, 3, 43], ["sound", 6, 17, 2, 46], ["battle_scene", 4, 13, 2, 44], ["battle_style", 5, 15, 2, 45], ["button_mode", 7, 19, 3, 47],
	["frame", 8, 22, 20, 48], ["", 42, 0, 0, 52],
]
const FRAME_ROW: int = 5
const TITLE: int = 0
const CONFIRM: int = 49
const CHOICES_X: int = 100
const CHOICE_WIDTH: int = 48
const FIRST_Y: int = 24
const LINE: int = 16
const RED := Vector2i(3, 4)
const GREY := Vector2i(1, 2)
const DESCRIPTION_ROW: int = 12

var _texts: PackedStringArray
var _chosen: Dictionary
var _options: Dictionary
var _at: int = 0
var _state: State = State.CHOOSE
var _entries: Gen4Window
var _description: Gen4Window
var _printer: Gen4Printer
var _question: Gen4Menu


static func for_game(game_data: GameData, options: Dictionary) -> Gen4Page:
	return Gen4HeartGoldOptionsPage.new(game_data, options) if Gen4Layout.family(game_data.id) == &"heartgold" else Gen4OptionsPage.new(game_data, options)


func _init(game_data: GameData, options: Dictionary) -> void:
	super(game_data)
	_options = options
	_chosen = options.duplicate()
	_texts = data.gen4_text(BANKS[Gen4Layout.family(data.id)])
	for screen: Gen4Surface in [top, bottom]:
		screen.colours.load(files, &"config_gra", 0)
		screen.layer(0).load_tiles(files, &"config_gra", 1)
	for screen: Array in [[top, 2], [bottom, 0]]:
		(screen[0] as Gen4Surface).layer(screen[1]).load_tiles(files, &"config_gra", 1)
		(screen[0] as Gen4Surface).layer(screen[1]).fill(Rect2i(0, 0, 32, 32), 1)
	var map: Dictionary = Nds2d.screen(files.unpacked(&"config_gra", 2))
	top.layer(0).copy_map(map["entries"], map["width"], Rect2i(0, 0, 32, 2), Vector2i.ZERO)
	for order: Vector2i in [Vector2i(0, 1), Vector2i(1, 2), Vector2i(2, 3), Vector2i(3, 0)]:
		top.set_priority(order.x, order.y)
	_open_windows()
	_move_to(0)
	fade(DARK, 0)


func _open_windows() -> void:
	top.colours.load(files, &"font", Gen4Font.TEXT_COLOURS_ELSEWHERE + 1, DESCRIPTION_ROW, 1)
	var title: Gen4Window = text_window(top, 1, Rect2i(1, 0, 12, 2))
	title.colours(GREY.x, GREY.y, 0)
	title.fill(0)
	title.write(Gen4Font.of(data), _texts[TITLE], 2, 2)
	_entries = text_window(top, 1, Rect2i(1, 3, 30, 14))
	_entries.fill(Gen4Font.PAPER)
	_entries.frame(data, Gen4Window.Frame.SYSTEM)
	for row: int in ROWS.size():
		_entries.write(Gen4Font.of(data), _texts[ROWS[row][1]], 4, LINE * row)
		_draw_choices(row)
	_description = top.window(1, Rect2i(2, 19, 27, 4), DESCRIPTION_ROW)
	_description.frame(data, Gen4Window.Frame.MESSAGE, _chosen["frame"])


func step(pad: Gen4Pad) -> void:
	if _printer != null:
		_printer.step(pad)
	if fading():
		return
	match _state:
		State.CHOOSE:
			if pad.hit(PokeButton.B) or pad.hit(PokeButton.A) and _at == ROWS.size() - 1:
				_close()
			else:
				_choose(pad)
		State.ASK:
			if _printer.done:
				_question = Gen4Menu.yes_no(top, data, 3)
				_state = State.ANSWER
		State.ANSWER:
			_answer(pad)


func _choose(pad: Gen4Pad) -> void:
	var count: int = ROWS[_at][3]
	var turn: int = int(pad.hit(PokeButton.RIGHT)) - int(pad.hit(PokeButton.LEFT))
	if count > 0 and turn != 0:
		_chosen[ROWS[_at][0]] = posmod(int(_chosen[ROWS[_at][0]]) + turn, count)
		_draw_choices(_at)
		_turned()
		sound(&"SEQ_SE_DP_SELECT")
	var move: int = int(pad.hit(PokeButton.DOWN)) - int(pad.hit(PokeButton.UP))
	if move != 0:
		_move_to(posmod(_at + move, ROWS.size()))
		sound(&"SEQ_SE_DP_SELECT")


func _turned() -> void: ## What a choice shows of itself at once.
	if _at == 0:
		_describe(ROWS[0][4], true)
	elif _at == FRAME_ROW:
		_description.frame(data, Gen4Window.Frame.MESSAGE, _chosen["frame"])


func _move_to(row: int) -> void:
	_at = row
	top.layer(0).scroll = Vector2i(0, -(row * LINE + FIRST_Y))
	_describe(ROWS[row][4], false)


func _describe(entry: int, slowly: bool) -> void:
	_description.fill(Gen4Font.PAPER)
	_printer = Gen4Printer.new(_description, Gen4Font.of(data, Gen4Font.MESSAGE), _texts[entry], Vector2i(4, 0))
	_printer.hurry = entry == CONFIRM
	_printer.speed = Gen4Printer.SPEEDS[_chosen["text_speed"]]
	if not slowly:
		_printer.finish()


func _draw_choices(row: int) -> void:
	var entry: Array = ROWS[row]
	if int(entry[3]) == 0:
		return
	var font: Gen4Font = Gen4Font.of(data)
	var selected: int = _chosen[entry[0]]
	_entries.fill_rect(Rect2i(CHOICES_X, row * LINE, _entries.tiles.x * Nds2d.TILE - CHOICES_X, LINE), Gen4Font.PAPER)
	var x: int = CHOICES_X
	for choice: int in ([selected] if row == FRAME_ROW else range(entry[3])):
		var colour: Vector2i = RED if choice == selected else GREY
		var text: String = _texts[int(entry[2]) + choice]
		_entries.colours(colour.x, colour.y, Gen4Font.PAPER)
		_entries.write(font, text, x + (CHOICE_WIDTH if row == FRAME_ROW else 0), row * LINE)
		x += font.text_width(text) + 12 if entry[0] == "button_mode" else CHOICE_WIDTH
	_entries.colours(GREY.x, GREY.y, Gen4Font.PAPER)


func _close() -> void:
	if _chosen == _options:
		sound(&"SEQ_SE_DP_SELECT")
		leave()
		return
	_state = State.ASK
	_describe(CONFIRM, true)


func _answer(pad: Gen4Pad) -> void:
	var answer: int = _question.step(pad)
	if _question.heard:
		sound(&"SEQ_SE_DP_SELECT")
	if answer == Gen4Menu.NOTHING:
		return
	_question.close()
	if answer == 1:
		sound(&"SEQ_SE_DP_SAVE")
		_options.merge(_chosen, true)
	leave()
