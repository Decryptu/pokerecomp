class_name Gen5NamingPage
extends Gen4Page

## Generation 5's naming screen (`name_input.c`): the question above, below it the name and one of the four
## boards of [Gen5NamingKeys]. [member result] is `{"name": String, "changed": bool}`. The player and the rival have
## to be named; for the others the name is empty where nothing was typed or changed.

enum Kind {
	PLAYER, MON, BOX, RIVAL, FRIEND, GREETING, THANKS, MESSAGE, AVENUE, AVENUE_TITLE, PHRASE, PASSWORD, SYNC_ID, IMPRESSED, TRAINER_MESSAGE,
	HAPPY_MESSAGE, RENAMED_MON,
} ## In the order of the questions; those from [constant Kind.AVENUE] on are the sequels'.
enum State { TYPE, SLIDE, MESSAGE, LEAVE }
enum Text { NO_NAME, DIGITS, MALE, FEMALE, NOTHING }
enum Light { OFF, WAITS, PRESSED }

const ARCHIVE: StringName = &"namein"
const BANKS: Dictionary[StringName, int] = {Gen5Layout.FIRST: 81, Gen5Layout.SECOND: 101}
const TEXTS: Dictionary[StringName, Array] = {Gen5Layout.FIRST: [8, 9, 16, 17, 8], Gen5Layout.SECOND: [17, 18, 26, 27, 28]} ## By [enum Text].
const LENGTHS: Dictionary[Kind, int] = {Kind.PLAYER: 7, Kind.MON: 10, Kind.RIVAL: 7, Kind.FRIEND: 7, Kind.PASSWORD: 10, Kind.SYNC_ID: 10, Kind.RENAMED_MON: 10}
const LENGTH: int = 8 ## Of the others.
const MUST_HAVE: Array[Kind] = [Kind.PLAYER, Kind.RIVAL, Kind.AVENUE_TITLE, Kind.PHRASE, Kind.IMPRESSED]
const SAME_BOARD: Dictionary[Kind, Kind] = { ## Which share the board that was used last.
	Kind.IMPRESSED: Kind.PHRASE, Kind.TRAINER_MESSAGE: Kind.MESSAGE, Kind.HAPPY_MESSAGE: Kind.THANKS, Kind.RENAMED_MON: Kind.MON,
}
const HEROES: Dictionary[StringName, Array] = {Gen5Layout.FIRST: [6, 9, 6], Gen5Layout.SECOND: [209, 218, 269]} ## The boy, the girl and the rival among `mmodel`,
const HERO_PICTURE: int = 3 ## and the one that looks at us.
const HERO_SIZE: int = 32
const ICON_AT := Vector2i(34, 20)
const MON_AT := Vector2i(30, 20)
const SIGN_AT := Vector2i(54, 28) ## Its middle.
const AVENUE_AT := Vector2i(34, 28)
const AVENUE_ICON: Array[int] = [14, 13, 12, 11] ## Of `place_name`: colours, picture, cells and animations.
const ICON_ROW: int = 4
const SIGN_ROW: int = 8
const SIGN_INKS: Array[Vector2i] = [Vector2i(5, 6), Vector2i(3, 4)]
const HOP_TICKS: int = 8
const HOP: int = 12
const NAME_AREA := Rect2i(8, 2, 24, 2)
const LINE_Y: int = 37
const SPACING: int = 14
const CENTRED: int = 8 ## Names of so many characters at most stand in the middle.
const TEXT_ROW: int = 15
const QUESTION := Rect2i(1, 19, 30, 4)
const QUESTION_PAPER: int = 15
enum Sequence { LINE_NEXT, LINE, BOX, LEFT, RIGHT, KEY, FIRST_PRESET }
const PRESETS_AT := Vector2i(200, 20)
const PRESET_WIDE: int = 17
const PRESET_AREA := Rect2i(-8, -12, 17, 25)
const BOARD_LAYER: int = 1
const BAR_LAYER: int = 2
const KEY_LAYER: int = 3
const BOARD_MAPS: Array[int] = [5, 10] ## The last the QWERTY's.
const BAR_ROW: int = 1
const TAB_ROW: int = 4
const PRESSED_ROW: int = 3
const PRESSED_TICKS: int = 10
const PRESSED_PACE: int = 0x1999
const SLIDE_TICKS: int = 7
const SLIDE_FAR: int = 48
const SWITCHED: int = 9 ## The ticks of a slide on which the next board is there, and it is over.
const SLIDE_END: int = 19
const FADE_STEPS: int = 8
const MESSAGE_WAIT: int = 60
const MOST_DIGITS: int = 4
const WAYS: Dictionary[int, Vector2i] = {PokeButton.UP: Vector2i.UP, PokeButton.DOWN: Vector2i.DOWN, PokeButton.LEFT: Vector2i.LEFT, PokeButton.RIGHT: Vector2i.RIGHT}
const MOVED: StringName = &"SEQ_SE_SELECT1"
const TYPED: StringName = &"SEQ_SE_DECIDE1"
const ERASED: StringName = &"SEQ_SE_CANCEL3"
const TURNED: StringName = &"SEQ_SE_SYS_12"
const DONE: StringName = &"SEQ_SE_DECIDE2"
const REFUSED: StringName = &"SEQ_SE_BEEP"

var state: Gen4State
var kind: Kind
var _named: Dictionary
var _texts: PackedStringArray
var _keys: Gen5NamingKeys
var _limit: int
var _before: String = ""
var _name: String = ""
var _doing: State = State.TYPE
var _by_pen: bool = false
var _board: Gen5NamingKeys.Board ## The one that is asked for, [member _keys] having it once the last is gone.
var _slide: int = 0
var _all_slides: bool = false ## The bar of buttons with the rest, to the QWERTY or from it.
var _light: Light = Light.OFF
var _lit: Rect2i
var _lit_for: int = 0
var _blink: Gen5Blink
var _scolded: bool = false ## The question is to be put again.
var _waited: int = 0
var _hop: int = -1
var _printer: Gen5Printer
var _question: Gen5Window
var _entry: Gen4Window
var _icon: Gen4Sprite
var _icon_at: Vector2i
var _lines: Array[Gen4Sprite] = []
var _corners: Array[Gen4Sprite] = []
var _presets: Array[Gen4Sprite] = []


## [param named] may hold `mon`, the record a nickname is for; `gender` where the player's is not yet the state's; `text`, what is there
## at first; `length`; `presets`, three texts a message can be taken from; `by_pen` where the pen led here; and `message`, given the
## name and answering what is said before the screen closes, as for a Pokémon that goes to a box.
func _init(game_data: GameData, game_state: Gen4State, of_kind: Kind, named: Dictionary = {}) -> void:
	super(game_data)
	state = game_state
	kind = of_kind
	_named = named
	_by_pen = bool(named.get("by_pen", false))
	_texts = data.gen4_text(BANKS[Gen5Layout.family(data.id)])
	_limit = int(named.get("length", LENGTHS.get(kind, LENGTH)))
	_before = String(named.get("text", "")).left(_limit)
	_name = _before
	_keys = Gen5NamingKeys.new(files)
	_board = clampi(int(_boards().get(str(SAME_BOARD.get(kind, kind)), 0)), 0, Gen5NamingKeys.Board.QWERTY) as Gen5NamingKeys.Board
	_keys.turn_to(_board)
	_keys.at = Vector2i.ZERO
	_open_screens()
	_open_sprites()
	_show_board()
	_mark(Light.OFF if _by_pen else Light.WAITS, _keys.at)
	_show_name()
	_ask()
	fade(DARK, 0, FADE_STEPS)


func _boards() -> Dictionary: ## A new game's names always begin with the first.
	return {} if kind in [Kind.PLAYER, Kind.SYNC_ID] or kind == Kind.RIVAL and _named.has("text") else state.extra.get_or_add("keyboards", {})


func _open_screens() -> void:
	for screen: Gen4Surface in [top, bottom]:
		screen.colours.load(files, ARCHIVE, 2, 0, Gen4Palette.ROW)
	bottom.colours.load(files, ARCHIVE, 2, PRESSED_ROW, 2, 1)
	bottom.colours.load(files, ARCHIVE, 2, TAB_ROW, 1, 2)
	var both: PackedByteArray = Nds2d.palette(files.unpacked(ARCHIVE, 2))
	var row: int = Gen4Palette.ROW * 4
	_blink = Gen5Blink.new(bottom.colours, PRESSED_ROW * Gen4Palette.ROW, both.slice(row, row * 2), both.slice(row * 2, row * 3))
	_blink.pace = PRESSED_PACE
	for part: Array in [[top, 1, 3, 1], [bottom, 0, 0, 3], [bottom, BAR_LAYER, 4, 0], [bottom, BOARD_LAYER, BOARD_MAPS[0], 2]]:
		var layer: Gen4Layer = (part[0] as Gen4Surface).layer(part[1])
		layer.load_tiles(files, ARCHIVE, 1)
		layer.load_map(files, ARCHIVE, part[2])
		(part[0] as Gen4Surface).set_priority(part[1], part[3])
	bottom.layer(KEY_LAYER)
	bottom.set_priority(KEY_LAYER, 1)
	_entry = bottom.window(0, NAME_AREA, TEXT_ROW)
	_question = Gen5Window.open(top, data, 0, QUESTION, Gen5Font.Colours.SYSTEM)
	_question.dress_up(data, Gen5Window.Edge.SYSTEM)


func _open_sprites() -> void:
	bottom.sprite_colours.load(files, ARCHIVE, 9, 0, 2)
	var cells: Gen4Cells = Gen4Cells.open(files, ARCHIVE, 8, 7, 6)
	var left: int = NAME_AREA.position.x * Nds2d.TILE + _indent()
	for index: int in _limit:
		_lines.append(_sprite(cells, Sequence.LINE, Vector2i(left + index * SPACING, LINE_Y), 1))
	for index: int in 2:
		_corners.append(_sprite(cells, Sequence.LEFT + index, Vector2i.ZERO, 0))
	for index: int in (_named.get("presets", []) as Array).size():
		_presets.append(_sprite(cells, Sequence.FIRST_PRESET + index, PRESETS_AT + Vector2i(index * PRESET_WIDE, 0), 0))
		_presets[index].speed = 0.0
	_open_icon(cells)


func _sprite(cells: Gen4Cells, sequence: int, at: Vector2i, order: int) -> Gen4Sprite:
	var out: Gen4Sprite = bottom.sprite(cells, sequence, at, 0, order)
	out.speed = Gen4Sprite.SPEED
	return out


func _open_icon(own: Gen4Cells) -> void: ## `NameEntryIcon_Init`
	var colours: PackedByteArray = Nds2d.palette(files.unpacked(ARCHIVE, 9)).slice(Gen4Palette.ROW * 4)
	match kind:
		Kind.MON, Kind.RENAMED_MON:
			_open_mon_icon()
		Kind.BOX:
			_put_icon(own, colours, ICON_AT, Sequence.BOX, ICON_ROW - 1)
		Kind.FRIEND, Kind.PASSWORD, Kind.SYNC_ID:
			_put_icon(own, colours, ICON_AT, Sequence.KEY, ICON_ROW - 1)
		Kind.AVENUE:
			var place: Gen4Cells = Gen4Cells.open(files, &"place_name", AVENUE_ICON[1], AVENUE_ICON[2], AVENUE_ICON[3])
			_put_icon(place, Nds2d.palette(files.unpacked(&"place_name", AVENUE_ICON[0])), AVENUE_AT)
		_:
			var who: int = 2 if kind == Kind.RIVAL else int(_named.get("gender", state.gender))
			var look: NdsTexture = NdsTexture.open(files.member(&"mmodel", HEROES[Gen5Layout.family(data.id)][who]))
			var shown: Gen4Cells = Gen4Cells.picture(look.indices(HERO_PICTURE), HERO_SIZE, HERO_SIZE)
			_put_icon(shown, look.colours(0, look.format(HERO_PICTURE), true), ICON_AT)


func _put_icon(cells: Gen4Cells, colours: PackedByteArray, at: Vector2i, sequence: int = 0, row: int = ICON_ROW) -> void:
	bottom.sprite_colours.put(colours.slice(0, Gen4Palette.ROW * 4), ICON_ROW * Gen4Palette.ROW)
	_icon_at = at
	_icon = _sprite(cells, sequence, at, 2)
	_icon.row = row


func _open_mon_icon() -> void:
	var mon: Dictionary = _named["mon"]
	var species: int = int(mon["species"])
	var gender: int = Gen4Mon.gender(data, mon)
	_icon_at = MON_AT
	bottom.sprite_colours.put(Gen5Pics.icon_colours(data), ICON_ROW * Gen4Palette.ROW)
	_icon = _sprite(Gen5Pics.icon(data, species, gender, int(mon.get("form", 0))), 1, _icon_at, 2)
	_icon.row = ICON_ROW + Gen5Pics.icon_row(data, species, gender, int(mon.get("form", 0)))
	if kind == Kind.MON and gender != Gen4Mon.GENDERLESS:
		var female: int = int(gender == Gen4Mon.GENDER_FEMALE)
		bottom.sprite_colours.put(Gen5Font.colours_of(data, Gen5Font.Colours.TALK), SIGN_ROW * Gen4Palette.ROW, Gen4Palette.ROW)
		var sign: Gen4Cells = Gen5Common.text_cells(Gen5Font.of(data), Vector2i(2, 2), [[_text(Text.MALE + female), 0, 0]], SIGN_INKS[female])
		bottom.sprite(sign, 0, SIGN_AT, 0, 1).row = SIGN_ROW


func _text(entry: Text) -> String:
	return _texts[TEXTS[Gen5Layout.family(data.id)][entry]]


# --- What is shown --------------------------------------------------------------------------------------------

func _ask(text: String = "") -> void:
	if text == "":
		var words: Dictionary = {0: data.species(int(_named["mon"]["species"]))["name"]} if kind == Kind.MON else {}
		text = Gen4Text.filled(_texts[kind], words)
	_question.fill(QUESTION_PAPER)
	_question.write(Gen5Font.of(data), text)


func _scold(entry: Text) -> void:
	_ask(_text(entry))
	_scolded = true


func _indent() -> int:
	return maxi((CENTRED * Nds2d.TILE) - _limit * SPACING / 2, 0) if _limit <= CENTRED else 0


func _show_name() -> void:
	var font: Gen4Font = Gen5Font.of(data)
	_entry.fill(0)
	_entry.colours(1, 2, 0)
	for index: int in _name.length():
		_entry.put_glyph(font, _name[index], Vector2i(_indent() + index * SPACING + SPACING / 2 - font.width(_name[index]) / 2, 0))
	for index: int in _limit:
		_lines[index].play(Sequence.LINE_NEXT if index == _name.length() else Sequence.LINE, true)


func _show_board() -> void:
	var wide: bool = _keys.board == Gen5NamingKeys.Board.QWERTY
	bottom.layer(BOARD_LAYER).load_map(files, ARCHIVE, BOARD_MAPS[int(wide)])
	bottom.layer(BAR_LAYER).visible = not wide
	_draw_keys()


func _draw_keys() -> void:
	var layer: Gen4Layer = bottom.layer(KEY_LAYER)
	var page: Gen4Window = _keys.draw(Gen5Font.of(data))
	layer.put_tiles(Nds2d.image_to_tiles(page.pixels), 1)
	layer.fill(Gen5NamingKeys.PICTURE, TEXT_ROW << 12 | 1, Gen5NamingKeys.PICTURE.size.x)
	page.free()


func _mark(light: Light, place: Vector2i) -> void: ## `KeyHighlight_Set`
	_light = light
	_lit_for = 0
	_lit = _keys.area(place)
	_blink.turn = 0
	for number: int in [BOARD_LAYER, BAR_LAYER]:
		var layer: Gen4Layer = bottom.layer(number)
		layer.repaint(Rect2i(0, 0, 32, 24), BAR_ROW)
		if number == BOARD_LAYER and _keys.shifted and _keys.board == Gen5NamingKeys.Board.QWERTY:
			for shift: Rect2i in Gen5NamingKeys.SHIFTS:
				layer.repaint(shift, TAB_ROW)
		layer.repaint(Gen5NamingKeys.tab(_keys.board), TAB_ROW)
		if light == Light.PRESSED:
			layer.repaint(_lit, PRESSED_ROW)
	for side: int in 2:
		_corners[side].visible = light != Light.OFF and not _by_pen
		_corners[side].position = Vector2(_lit.position.x * 8 + 7 if side == 0 else _lit.end.x * 8 - 7, _lit.position.y * 8 + _lit.size.y * 4 - 3)
		_corners[side].play(Sequence.LEFT + side, true)


func _settle_mark() -> void:
	_mark(Light.OFF if _by_pen else Light.WAITS, _keys.at)


# --- Each step ------------------------------------------------------------------------------------------------

func step(pad: Gen4Pad) -> void:
	if not fading() and _doing != State.LEAVE:
		if _doing == State.MESSAGE:
			_step_message(pad)
		else:
			_hear(pad)
			for tick: int in 2:
				_tick()
	for screen: Gen4Surface in [top, bottom]:
		screen.step_sprites()


func _tick() -> void:
	if _doing == State.SLIDE:
		_step_slide()
	if _light == Light.PRESSED:
		_blink.step(1)
		_lit_for += 1
		if _lit_for > PRESSED_TICKS + 1:
			_settle_mark()
	if _hop >= 0:
		_icon.position.y = _icon_at.y - int(HOP * sin(_hop * PI / HOP_TICKS))
		_hop += 1
		if _hop > HOP_TICKS:
			_hop = -1
			_take(data.species(int(_named["mon"]["species"]))["name"] if kind == Kind.MON and _before == "" else _before)


func _take(text: String) -> void: ## What the icon or a preset gives.
	_name = text.left(_limit)
	_show_name()
	_settle_question()
	sound(TYPED)


func _settle_question() -> void:
	if _scolded:
		_scolded = false
		_ask()


func _hear(pad: Gen4Pad) -> void:
	var sliding: bool = _doing == State.SLIDE
	if sliding and _all_slides:
		return
	if pad.touched and _hear_pen(pad, sliding):
		return
	if pad.hit(PokeButton.START) and not sliding:
		_go(Vector2i.ZERO, _keys.find(Gen5NamingKeys.Cap.OK))
	for button: int in WAYS:
		if pad.again(button):
			_go(WAYS[button], _keys.at, sliding)
			break
	for button: int in [PokeButton.A, PokeButton.B, PokeButton.SELECT, PokeButton.R]:
		if pad.hit(button):
			_press(button, sliding)
			break


func _hear_pen(pad: Gen4Pad, sliding: bool) -> bool:
	var place: Vector2i = _keys.under(pad.touch)
	if place.x >= 0:
		if sliding and not _is_tab(_keys.key(place)):
			return false
		_keys.at = place
		_by_pen = true
		_enter(_keys.key(place), place)
		return true
	if sliding:
		return false
	if Rect2i(_icon_at - Vector2i(16, 16), Vector2i(33, 33)).has_point(pad.touch) and _hop < 0:
		_hop = 0
	for index: int in _presets.size():
		if Rect2i(Vector2i(_presets[index].position) + PRESET_AREA.position, PRESET_AREA.size).has_point(pad.touch):
			_presets[index].speed = Gen4Sprite.SPEED
			_presets[index].play(Sequence.FIRST_PRESET + index, true)
			_take(String(_named["presets"][index]))
	return false


static func _is_tab(key: Gen5NamingKeys.Cap) -> bool:
	return key >= Gen5NamingKeys.Cap.UPPER and key <= Gen5NamingKeys.Cap.QWERTY


func _go(way: Vector2i, from: Vector2i, sliding: bool = false) -> void: ## The first button after the pen only shows the cursor.
	_settle_question()
	_keys.at = from
	if _by_pen:
		_by_pen = false
	elif sliding:
		_keys.move(way)
		if not _is_tab(_keys.key(_keys.at)):
			_keys.at = from
			return
	else:
		_keys.move(way)
	sound(MOVED)
	_mark(Light.WAITS, _keys.at)


func _press(button: int, sliding: bool) -> void: ## `Keyboard_HandleButtons`
	var place: Vector2i = _keys.at
	match button:
		PokeButton.R:
			if not sliding:
				_settle_question()
				_turn_case()
			return
		PokeButton.B:
			if sliding:
				return
			place = _keys.find(Gen5NamingKeys.Cap.DELETE)
		PokeButton.SELECT:
			place = _keys.find((Gen5NamingKeys.Cap.UPPER + (_keys.board + 1) % Gen5NamingKeys.Board.size()) as Gen5NamingKeys.Cap)
			_keys.at = place
	if _by_pen:
		_by_pen = false
		sound(MOVED)
		_mark(Light.WAITS, _keys.at)
	elif not sliding or _is_tab(_keys.key(place)):
		_enter(_keys.key(place), place)


func _turn_case() -> void:
	var other: String = _keys.next_case(_name.right(1)) if _name != "" else ""
	sound(REFUSED if other == "" else TYPED)
	if other != "":
		_name = _name.left(-1) + other
		_show_name()


# --- What a key does ------------------------------------------------------------------------------------------

func _enter(key: Gen5NamingKeys.Cap, place: Vector2i) -> void: ## `Keyboard_Select`
	_settle_question()
	match key:
		Gen5NamingKeys.Cap.CHARACTER, Gen5NamingKeys.Cap.SPACE:
			_type(_keys.character(place))
		Gen5NamingKeys.Cap.DELETE:
			sound(REFUSED if _name == "" else ERASED)
			_name = _name.left(-1)
			_show_name()
		Gen5NamingKeys.Cap.SHIFT:
			sound(TYPED)
			_keys.shifted = not _keys.shifted
			_draw_keys()
		Gen5NamingKeys.Cap.OK:
			_accept()
		_:
			_turn_to((key - Gen5NamingKeys.Cap.UPPER) as Gen5NamingKeys.Board)
	_mark(Light.PRESSED, place)
	if _name.length() == _limit and key in [Gen5NamingKeys.Cap.CHARACTER, Gen5NamingKeys.Cap.SPACE]:
		_keys.at = _keys.find(Gen5NamingKeys.Cap.OK)


func _type(letter: String) -> void:
	if _name.length() >= _limit:
		sound(REFUSED)
		return
	sound(TYPED)
	_name += letter
	_show_name()


func _turn_to(board: Gen5NamingKeys.Board) -> void:
	if kind == Kind.SYNC_ID:
		sound(REFUSED)
	elif board != _board:
		sound(TURNED)
		_all_slides = Gen5NamingKeys.Board.QWERTY in [board, _keys.board]
		_board = board
		_slide = 0
		_doing = State.SLIDE


func _step_slide() -> void: ## The old board falls away and the new one rises, `Keyboard_UpdateSlide`.
	var layers: Array[Gen4Layer] = [bottom.layer(BOARD_LAYER), bottom.layer(KEY_LAYER)]
	if _all_slides:
		layers.append(bottom.layer(BAR_LAYER))
	if _slide == SWITCHED:
		_keys.turn_to(_board)
		_show_board()
		_settle_mark()
	var far: int = _slide if _slide < SWITCHED else SLIDE_END - 1 - _slide
	for layer: Gen4Layer in layers:
		layer.visible = far <= SLIDE_TICKS and (layer != bottom.layer(BAR_LAYER) or _keys.board != Gen5NamingKeys.Board.QWERTY)
		layer.scroll = Vector2i(0, -SLIDE_FAR * maxi(far, 0) / SLIDE_TICKS)
		layer.add_up(16 - maxi(far, 0) * 16 / SLIDE_TICKS, 16)
	for corner: Gen4Sprite in _corners:
		corner.visible = corner.visible and not _all_slides
	_slide += 1
	if _slide > SLIDE_END:
		for layer: Gen4Layer in layers:
			layer.add_up(16, 0)
		_doing = State.TYPE
		if _light != Light.PRESSED:
			_settle_mark()


func _accept() -> void:
	var missing: bool = _name.strip_edges() == ""
	if missing and kind in MUST_HAVE:
		sound(REFUSED)
		_scold(Text.NO_NAME if kind in [Kind.PLAYER, Kind.RIVAL] else Text.NOTHING)
		return
	if kind != Kind.SYNC_ID and _digits() > MOST_DIGITS:
		sound(REFUSED)
		_scold(Text.DIGITS)
		return
	sound(DONE)
	var message: Callable = _named.get("message", Callable())
	if not message.is_valid():
		_leave()
		return
	_doing = State.MESSAGE
	_waited = 0
	_question.fill(QUESTION_PAPER)
	_printer = Gen5Printer.new(_question, Gen5Font.of(data), message.call(_answer()["name"]))
	_printer.ticks = 2
	_printer.speed = clampi(int(state.options.get("text_speed", 1)), 0, 2)


func _digits() -> int:
	var count: int = 0
	for letter: String in _name:
		count += int(letter >= "0" and letter <= "9")
	return count


func _step_message(pad: Gen4Pad) -> void:
	if not _printer.done:
		_printer.step(pad)
		return
	_waited += 2
	if _waited > MESSAGE_WAIT:
		_leave()


func _answer() -> Dictionary: ## `NameEntry_CheckChanged`
	var blank: bool = _name.strip_edges() == ""
	var changed: bool = not blank and _name != _before
	return {"name": _name if changed else _before if kind in [Kind.PLAYER, Kind.RIVAL] else "", "changed": changed}


func _leave() -> void:
	_doing = State.LEAVE
	_boards()[str(SAME_BOARD.get(kind, kind))] = int(_board)
	leave(_answer(), DARK, FADE_STEPS)
