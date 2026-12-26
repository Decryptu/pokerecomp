class_name Gen4NamingPage
extends Gen4Page

## The naming screen (`naming_screen.c`): the keyboard on the bottom screen, by buttons or pen, and
## what is asked on the top one. [member result] is `{"name": String}`, empty where nothing was
## typed or changed; the player and the rival get one of the cartridge's own names instead.

enum Kind { PLAYER, MON, BOX, RIVAL, GROUP, THANKS, FRIEND, CODE } ## The last only in Diamond and Pearl.
enum State { OPEN, TYPE, SWITCH, MESSAGE, LEAVE }
enum { UPPER_TAB, LOWER_TAB, OTHERS_TAB, BACK_BUTTON, OK_BUTTON }

const ARCHIVE: StringName = &"namein"
const BANKS: Dictionary = {&"diamond": 371, &"platinum": 422, &"heartgold": 249}
const NAME_BANKS: Dictionary = {&"diamond": 376, &"platinum": 427, &"heartgold": 254}
const NAMES: Dictionary = { ## `UseDefaultName`: the first of the boys' eighteen, of the girls', and of the rival's, with how many he has.
	RomRegistry.DIAMOND: [0, 18, 88, 1], RomRegistry.PEARL: [44, 62, 89, 1], RomRegistry.PLATINUM: [0, 18, 88, 2],
	RomRegistry.HEARTGOLD: [0, 18, 84, 1], RomRegistry.SOULSILVER: [42, 60, 85, 1],
}
const PLAYER_NAMES: int = 18
const PROMPTS: Array[int] = [0, 1, 2, 3, 5, 6, 3, 4]
const FRIEND_PROMPT: Dictionary = {&"heartgold": 8} ## Where entry 3 speaks of the rival.
const GROUP_TEXT: int = 7
const LENGTHS: Array[int] = [7, 10, 8, 7, 7, 7, 7, 12]
const ICONS: Array[int] = [48, 50, 47, 51, 54, 55, 53, 53]
const ICON_AT := Vector2i(24, 8)
const MON_ICON_TILE: int = 703 ## Where a Pokémon's icon goes among the sprites' tiles, and its colours.
const MON_ICON_ROW: int = 6
const GENDER_SIGNS: int = 45
const BOARD_SPLIT: int = 64 ## `G2_SetWnd0Position`: no keyboard shows above it.
const BOARD_MAP: int = 6
const LAST_BOARD: int = 3
const BOARD_AREA := Rect2i(2, 1, 26, 12)
const BOARD_TILES: int = 256
const BOARD_ROW: int = 1
const BOARD_AT := Vector2i(-11, -80)
const BOARD_FROM := Vector2i(238, -80)
const BOARD_GONE: int = -196
const SPACING: int = 12
const TEXT := Vector2i(14, 15)
const TEXT_PAPER: int = 1
const PROMPT_ROW: int = 12
const LINE_AT := Vector2i(80, 39)
const LINE: int = 43
const CURSOR: int = 39
const CURSOR_TYPED: int = 60
const CURSOR_BUTTONS: Array = [[25, 40], [57, 40], [89, 40], [97, 40], [122, 41], [158, 41], [198, 41]] ## `sHomeRowCursorXCoords` and the sequence, from [constant Gen4NamingKeys.UPPER] on.
const BUTTONS: Array = [[4, 3], [36, 8], [68, 13], [136, 23], [176, 25]] ## Where each stands on the plate, and its sequence at rest.
const BUTTONS_Y: int = 68
const PLATE_AT := Vector2i(22, 56)
const PLATE: int = 37
const PLATE_SHAKE: Dictionary = {0: 4, 2: -3, 4: 2, 6: 0}
const GLOW_COLOUR: int = 29
const GLOW_START: int = 180
const FADE_STEPS: int = 16
const FIRST_WAIT: int = 5
const MESSAGE_WAIT: int = 30
const WAYS: Dictionary = {PokeButton.UP: Vector2i.UP, PokeButton.DOWN: Vector2i.DOWN, PokeButton.LEFT: Vector2i.LEFT, PokeButton.RIGHT: Vector2i.RIGHT}

var state: Gen4State
var kind: Kind
var _named: Dictionary
var _family: StringName
var _texts: PackedStringArray
var _keys: Gen4NamingKeys
var _limit: int
var _before: String = ""
var _name: String = ""
var _state: State = State.OPEN
var _waited: int = 0
var _switching: int = 0
var _free: int = 0 ## The background the next page of keys slides in on.
var _shake: int = -1
var _glow: int = GLOW_START
var _blink: Gen4IndicatorBlink
var _obeys: bool = false ## Diamond and Pearl obey a button while the cursor is hidden; elsewhere the first one only brings it back.
var _shown_after: bool = false ## Whether the cursor comes back once a key's flash is over.
var _held_back: bool = false ## HeartGold hears nothing while the flash of the last character that fits goes on.
var _entry: Gen4Window
var _prompt: Gen4Window
var _printer: Gen4Printer
var _cursor: Gen4Sprite
var _plate: Gen4Sprite
var _buttons: Array[Gen4Sprite] = []
var _lines: Array[Gen4Sprite] = []


## [param named] may hold `mon`, the record a nickname is for; `gender` where the player's is not yet
## the state's; `text`, what the name was before; and `message`, given the name and answering what is
## said before the screen closes, as for a Pokémon that goes to a box.
func _init(game_data: GameData, game_state: Gen4State, of_kind: Kind, named: Dictionary = {}) -> void:
	super(game_data)
	state = game_state
	kind = of_kind
	_named = named
	_family = Gen4Layout.family(data.id)
	_texts = data.gen4_text(BANKS[_family])
	_keys = Gen4NamingKeys.new(files.member(Gen4NamingKeys.TABLE))
	if kind == Kind.CODE:
		_keys.page = Gen4NamingKeys.NUMBERS
	_limit = LENGTHS[kind]
	_before = String(named.get("text", "")).left(_limit)
	_name = _before
	_shown_after = _family == &"heartgold"
	_obeys = _family == &"diamond"
	_open_boards()
	_open_windows()
	_open_sprites()
	fade(DARK, 0, FADE_STEPS)


func _open_boards() -> void:
	bottom.colours.load(files, ARCHIVE, 0, 0, 3)
	bottom.layer(2).load_tiles(files, ARCHIVE, 2)
	bottom.layer(2).load_map(files, ARCHIVE, 4)
	for board: int in 2:
		var layer: Gen4Layer = bottom.layer(board)
		layer.resize(64, 32)
		layer.load_tiles(files, ARCHIVE, 2)
		layer.shown = Rect2i(0, BOARD_SPLIT, Gen4Surface.SIZE.x, Gen4Surface.SIZE.y - BOARD_SPLIT)
	bottom.set_priority(2, 3)
	_draw_board(1)
	bottom.layer(1).scroll = BOARD_AT
	bottom.layer(0).scroll = BOARD_FROM
	_order_boards()


func _order_boards() -> void:
	bottom.set_priority(_free, 1)
	bottom.set_priority(_free ^ 1, 2)


func _draw_board(board: int) -> void:
	var layer: Gen4Layer = bottom.layer(board)
	var page := Gen4Window.new(BOARD_AREA.size)
	_keys.draw(page, Gen4Font.of(data))
	layer.load_map(files, ARCHIVE, BOARD_MAP + mini(_keys.page, LAST_BOARD))
	layer.put_tiles(Nds2d.image_to_tiles(page.pixels), BOARD_TILES)
	layer.fill(BOARD_AREA, BOARD_TILES | BOARD_ROW << 12, BOARD_AREA.size.x)
	page.free()


func _open_windows() -> void:
	var font: Gen4Font = Gen4Font.of(data)
	var wide: int = _limit * SPACING / 8 + 1
	_entry = bottom.window(2, Rect2i(10, 3, wide, 2), 0)
	if kind == Kind.GROUP:
		var group: Gen4Window = bottom.window(2, Rect2i(9 + wide, 3, 7, 2), 0)
		var right: int = group.tiles.x * Nds2d.TILE - font.text_width(_texts[GROUP_TEXT])
		group.fill(TEXT_PAPER)
		group.colours(TEXT.x, TEXT.y, TEXT_PAPER)
		group.write(font, _texts[GROUP_TEXT], mini(16, right) if _family == &"heartgold" else 16)
	_show_name()
	top.colours.set_colour(0, Color.BLACK)
	top.colours.load(files, &"font", int(Gen4Font.TEXT_COLOURS.get(_family, Gen4Font.TEXT_COLOURS_ELSEWHERE)) + 1, PROMPT_ROW, 1)
	_blink = Gen4IndicatorBlink.new(top.colours, PROMPT_ROW, 1)
	_prompt = top.window(0, Rect2i(2, 19, 27, 4), PROMPT_ROW)
	_prompt.frame(data, Gen4Window.Frame.MESSAGE, state.options["frame"])
	_prompt.fill(Gen4Font.PAPER)
	var asked: int = FRIEND_PROMPT.get(_family, PROMPTS[kind]) if kind == Kind.FRIEND else PROMPTS[kind]
	var who: String = String(data.species(int(_named["mon"]["species"]))["name"]) if kind == Kind.MON else ""
	_prompt.write(Gen4Font.of(data, Gen4Font.MESSAGE), Gen4Text.filled(_texts[asked], {0: who}))


func _open_sprites() -> void:
	bottom.sprite_colours.load(files, ARCHIVE, 1)
	var cells: Gen4Cells = Gen4Cells.open(files, ARCHIVE, 10, 12, 14)
	if kind == Kind.MON:
		_load_mon_icon(cells)
	for row: Array in BUTTONS:
		_buttons.append(_sprite(cells, row[1], Vector2i(PLATE_AT.x + int(row[0]), BUTTONS_Y), 1))
	if kind != Kind.CODE:
		_buttons[UPPER_TAB].play(BUTTONS[UPPER_TAB][1] - 3)
	_plate = _sprite(cells, PLATE, PLATE_AT, 2)
	_cursor = _sprite(cells, CURSOR, Vector2i.ZERO, 0)
	_cursor.visible = _shown_after
	for index: int in _limit:
		_lines.append(_sprite(cells, LINE, LINE_AT + Vector2i(index * SPACING, 0), 0))
	_place_cursor()
	_mark_line()
	var icon: int = ICONS[kind]
	if kind == Kind.PLAYER:
		icon += int(_named.get("gender", state.gender))
	_sprite(cells, icon, ICON_AT, 0)
	if kind == Kind.MON:
		var gender: int = Gen4Mon.gender(data, _named["mon"])
		if gender != Gen4Mon.GENDERLESS:
			_sprite(cells, GENDER_SIGNS + int(gender == Gen4Mon.GENDER_FEMALE), Vector2i(LINE_AT.x + _limit * 13, 27), 0)


func _sprite(cells: Gen4Cells, sequence: int, at: Vector2i, order: int) -> Gen4Sprite:
	var out: Gen4Sprite = bottom.sprite(cells, sequence, at, 1, order)
	out.speed = 2.0
	return out


func _load_mon_icon(cells: Gen4Cells) -> void: ## `NamingScreen_LoadMonIcon`: the first of the icon's two pictures.
	var mon: Dictionary = _named["mon"]
	var form: int = int(mon.get("form", 0))
	var from: PackedByteArray = Gen4Pics.icon(data, int(mon["species"]), form).pixels
	for index: int in 16 * Nds2d.TILE_PIXELS:
		cells.pixels[MON_ICON_TILE * Nds2d.TILE_PIXELS + index] = from[index]
	bottom.sprite_colours.put(Gen4Pics.icon_colours(data), MON_ICON_ROW * Gen4Palette.ROW, Gen4Palette.ROW,
			Gen4Pics.icon_row(data, int(mon["species"]), form) * Gen4Palette.ROW)


func step(pad: Gen4Pad) -> void:
	if not fading():
		match _state:
			State.OPEN:
				_waited += 1
				_settle_cursor()
				if _waited > FIRST_WAIT:
					_state = State.TYPE
			State.TYPE:
				if not _held_back:
					_hear(pad)
				_settle_cursor()
			State.MESSAGE:
				_step_message(pad)
		if _state != State.OPEN:
			_step_switch()
			_glow = 0 if _glow + 20 > 360 else _glow + 20
			bottom.sprite_colours.set_colour(GLOW_COLOUR, Color8(29 * 255 / 31, (int(sin(deg_to_rad(_glow)) * 10) + 15) * 255 / 31, 0))
	if _state != State.LEAVE and _printer == null:
		_blink.step()
	for screen: Gen4Surface in [top, bottom]:
		screen.step_sprites()


func _hear(pad: Gen4Pad) -> void: ## `NamingScreen_ProcessInputs`.
	var hidden: bool = not _cursor.visible and not _obeys
	var way := Vector2i.ZERO
	var moved: bool = false
	for button: int in WAYS:
		if pad.again(button):
			way = WAYS[button]
			moved = true
	if pad.hit(PokeButton.START):
		_keys.at = Gen4NamingKeys.OK_PLACE
		moved = true
	if moved:
		sound(&"SEQ_SE_DP_SELECT")
		_cursor.visible = true
	var pen: Vector2i = Gen4NamingKeys.under(pad.touch) if pad.touched else Gen4NamingKeys.NOWHERE
	if kind == Kind.CODE and pen.y == 0 and pen.x < Gen4NamingKeys.BACK_COLUMN:
		pen = Gen4NamingKeys.NOWHERE
	if pen != Gen4NamingKeys.NOWHERE:
		_keys.at = pen
	elif way != Vector2i.ZERO and not hidden:
		_keys.move(way)
	if moved or hidden or pen != Gen4NamingKeys.NOWHERE:
		_place_cursor(way != Vector2i.ZERO and _family == &"heartgold")
	_press(pad, pen != Gen4NamingKeys.NOWHERE)


func _press(pad: Gen4Pad, by_pen: bool) -> void:
	var heartgold: bool = _family == &"heartgold"
	if pad.hit(PokeButton.SELECT):
		if (_cursor.visible or _obeys) and kind != Kind.CODE:
			_turn_to((_keys.page + 1) % Gen4NamingKeys.PAGES.size())
			_shown_after = true
		_cursor.visible = true
	elif pad.hit(PokeButton.A):
		_enter(_keys.current(), true)
		_shown_after = true
	elif by_pen:
		_enter(_keys.current(), false)
		_shown_after = heartgold
	elif pad.hit(PokeButton.B):
		_enter(Gen4NamingKeys.BACK, true)


func _enter(key: int, by_button: bool) -> void: ## `NamingScreen_ProcessCharacterInput`.
	if by_button and not _cursor.visible and not _obeys:
		_cursor.visible = true
		return
	match key:
		Gen4NamingKeys.UPPER, Gen4NamingKeys.LOWER, Gen4NamingKeys.OTHERS:
			if _keys.page != key - Gen4NamingKeys.UPPER:
				_turn_to(key - Gen4NamingKeys.UPPER)
				_after_button(by_button)
		Gen4NamingKeys.BACK:
			if _name != "":
				_name = _name.left(-1)
				_show_name()
				_mark_line()
				_buttons[BACK_BUTTON].play(BUTTONS[BACK_BUTTON][1] + 1)
				sound(&"SEQ_SE_DP_SELECT")
				_after_button(by_button)
		Gen4NamingKeys.OK:
			_after_button(by_button)
			_accept()
		_:
			_type(key)


func _after_button(by_button: bool) -> void: ## The pen puts the cursor away, except in HeartGold.
	_cursor.visible = by_button or _family == &"heartgold"


func _type(key: int) -> void:
	if _name.length() == _limit or kind == Kind.CODE and key == Gen4NamingKeys.BLANK:
		return
	_name += Gen4Text.character(key)
	_show_name()
	_mark_line()
	sound(&"SEQ_SE_DP_BOX02")
	_cursor.visible = true
	_cursor.modulate.a = 0.5
	_cursor.play(CURSOR_TYPED)
	_held_back = _family == &"heartgold" and _name.length() == _limit


func _show_name() -> void:
	_entry.fill(TEXT_PAPER)
	_entry.colours(TEXT.x, TEXT.y, TEXT_PAPER)
	Gen4NamingKeys.print_spaced(_entry, Gen4Font.of(data), _name, Vector2i.ZERO, SPACING)


func _mark_line() -> void: ## `NamingScreen_UpdateTextCursors`.
	for index: int in _limit:
		_lines[index].play(LINE + int(index == _name.length()))


func _settle_cursor() -> void: ## `NamingScreen_PlaceCursorSprite`: what follows the flash of a key.
	if not _cursor.finished():
		return
	if _name.length() == _limit:
		_keys.at = Gen4NamingKeys.OK_PLACE
	_held_back = false
	_cursor.play(CURSOR)
	_cursor.modulate.a = 1.0
	_cursor.visible = _shown_after
	if _shown_after:
		_place_cursor()


func _place_cursor(fresh: bool = false) -> void: ## `NamingScreen_UpdateCursorSpritePosition`; [param fresh] cuts a key's flash short.
	var at: Vector2i = _keys.at
	if at.y > 0:
		_cursor.position = Vector2i(26 + at.x * Gen4NamingKeys.KEY.x, 91 + (at.y - 1) * Gen4NamingKeys.KEY.y)
		if fresh or _cursor.sequence != CURSOR_TYPED:
			_cursor.play(CURSOR)
	else:
		var row: Array = CURSOR_BUTTONS[_keys.current() - Gen4NamingKeys.UPPER]
		_cursor.position = Vector2i(row[0], BUTTONS_Y)
		_cursor.play(row[1])
	_cursor.set_frame(0)
	_glow = GLOW_START


func _turn_to(page: int) -> void:
	_keys.page = page
	for tab: int in Gen4NamingKeys.PAGES.size():
		_buttons[tab].play(BUTTONS[tab][1] - (3 if tab == page else 0))
	sound(&"SEQ_SE_DP_SYU03")
	_switching = 0
	_state = State.SWITCH


func _step_switch() -> void: ## `NamingScreen_AnimateChangeChars`: the new page comes from the right over the old one, which drops away.
	if _shake >= 0:
		_step_shake()
	if _state != State.SWITCH:
		return
	_switching += 1
	var coming: Gen4Layer = bottom.layer(_free)
	var going: Gen4Layer = bottom.layer(_free ^ 1)
	if _switching == 1:
		_draw_board(_free)
	elif _switching == 2:
		coming.scroll = BOARD_FROM
	else:
		going.scroll = Vector2i(BOARD_AT.x, maxi(going.scroll.y - 10, BOARD_GONE))
		if coming.scroll.x != BOARD_AT.x:
			coming.scroll.x -= 24
			if coming.scroll.x < BOARD_AT.x + 10:
				coming.scroll.x = BOARD_AT.x
				_shake = 0
		elif going.scroll.y == BOARD_GONE:
			_free ^= 1
			_order_boards()
			sound(&"SEQ_SE_DP_NAMEIN_01")
			_state = State.TYPE


func _step_shake() -> void: ## `NamingScreen_WiggleOverlayTask`: the plate, and the buttons on it.
	if PLATE_SHAKE.has(_shake):
		_plate.position.x = PLATE_AT.x + int(PLATE_SHAKE[_shake])
		for index: int in _buttons.size():
			_buttons[index].position.x = _plate.position.x + int(BUTTONS[index][0])
	_shake = _shake + 1 if _shake < 6 else -1


func _accept() -> void:
	var message: Callable = _named.get("message", Callable())
	if not message.is_valid():
		_confirm()
		_leave()
		return
	_state = State.MESSAGE
	_waited = 0
	_blink.stop()
	_prompt.fill(Gen4Font.PAPER)
	_printer = Gen4Printer.new(_prompt, Gen4Font.of(data, Gen4Font.MESSAGE), message.call(_typed()))


func _step_message(pad: Gen4Pad) -> void:
	if not _printer.done:
		_printer.step(pad)
	elif _waited == 0:
		_confirm()
		_waited = 1
	else:
		_waited += 1
		if _waited > MESSAGE_WAIT + 1:
			_leave()


func _confirm() -> void:
	sound(&"SEQ_SE_DP_PIRORIRO")
	_buttons[OK_BUTTON].play(BUTTONS[OK_BUTTON][1] + 1)


func _leave() -> void: ## `FADE_SUB_THEN_MAIN`.
	_state = State.LEAVE
	_blink.stop()
	var answer: Dictionary = {"name": _answer()}
	fade(0, DARK, FADE_STEPS, 1, func() -> void: fade(0, DARK, FADE_STEPS, 1, finish.bind(answer), [bottom]), [top])


func _typed() -> String: ## Empty for what the cartridge does not take as a name.
	return "" if _name.strip_edges() == "" else _name


func _answer() -> String: ## `NamingScreen_UseDefaultName`.
	var typed: String = _typed()
	if typed != "" and typed != _before:
		return typed
	if kind != Kind.PLAYER and kind != Kind.RIVAL:
		return ""
	var row: Array = NAMES[data.id]
	var number: int = int(row[2]) + (state.random.next() % int(row[3]) if int(row[3]) > 1 else 0)
	if kind == Kind.PLAYER:
		number = int(row[int(_named.get("gender", state.gender))]) + state.random.next() % PLAYER_NAMES
	return data.gen4_text(NAME_BANKS[_family])[number]
