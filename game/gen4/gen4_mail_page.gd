class_name Gen4MailPage
extends Gen4Page
## A letter, read or written (`applications/mail.c`, `applications/mail_viewer.c`). It answers `{"letter": String}`
## once one was written, as a Pokémon's `mail` keeps it, and `{}` otherwise.

enum Member { COLOURS = 0, TILES = 12, MAPS = 24, BUTTONS = 36 }
enum Entry { CONFIRM, CANCEL, EMPTY, STOP }
enum Side { CONFIRM, CANCEL }

const ARCHIVE: StringName = &"mail_gra"
const BANKS: Dictionary[StringName, int] = {&"diamond": 361, &"platinum": 409, &"heartgold": 233}
const LINES: Array[Rect2i] = [Rect2i(3, 3, 26, 4), Rect2i(3, 8, 26, 4), Rect2i(3, 13, 26, 4)]
const ROWS: int = 3
const TEXT_ROW: int = 1
const BUTTONS_BLEND := Vector2i(16, 4)
const BUTTONS_ROW: int = 3 ## Under the three sentences.
const ICON_AT := Vector2i(128, 160)
const ICONS_APART: int = 40
const MOST_GLOW: int = 12
const MOVED: StringName = &"SEQ_SE_DP_SELECT"
const CHOSEN: StringName = &"SEQ_SE_DP_DECIDE"
const DONE: StringName = &"SEQ_SE_DP_PIRORIRO2"
const RECORDS: Dictionary[StringName, int] = {&"platinum": 45, &"heartgold": 46} ## `RECORD_TIMES_MAIL_WRITTEN`; Diamond keeps none.
const SCORE_EVENT: int = 2 ## `TRAINER_SCORE_EVENT_MAIL_WRITTEN`

var state: Gen4State
var letter: Gen4Mail
var writes: bool = false
var stage: Gen4Surface ## The screen the letter is on; the other stays dark.
var texts: PackedStringArray
var talk: Gen4MailTalk
var row: int = 0
var side: int = Side.CONFIRM
var writing_row: int = 3 ## The letter's own palette for its text while it is written.
var glow_first: int = 34 ## A colour for each sentence and each button.
var _lines: Array[Gen4Window] = []
var _colours := PackedByteArray() ## Of the backgrounds, without the glow.
var _glows: int = -1 ## The colour that does, from [member glow_first].
var _glow: int = 0
var _glow_way: int = 1


## [param how]: a `letter` to read, or the `item` of a new one, which with a party `slot` is written for that Pokémon and
## without one is shown as it is sold.
static func for_game(game_data: GameData, game_state: Gen4State, how: Dictionary) -> Gen4MailPage:
	if RomRegistry.generation_for(game_data.id) == RomRegistry.GEN5:
		return Gen4Code.of(&"gen5/gen5_mail_page").new(game_data, game_state, how)
	if Gen4Layout.family(game_data.id) == &"heartgold":
		return Gen4HeartGoldMailPage.new(game_data, game_state, how)
	return Gen4MailPage.new(game_data, game_state, how)


func _init(game_data: GameData, game_state: Gen4State, how: Dictionary) -> void:
	super(game_data)
	state = game_state
	writes = how.has("slot") and how.has("item")
	letter = _letter_of(how)
	texts = data.gen4_text(_bank())
	_set_up()
	for screen: Gen4Surface in [top, bottom]:
		screen.brightness = DARK
	_draw_paper()
	_draw_text()
	if writes:
		_glows = 0
	_appear()


func _letter_of(how: Dictionary) -> Gen4Mail:
	if writes:
		return Gen4Mail.create(data, state, int(how["item"]), int(how["slot"]))
	var out: Gen4Mail = Gen4Mail.read(how.get("letter", ""))
	if how.has("item"):
		out.type = int(how["item"]) - Gen4Mail.FIRST_ITEM
	return out


func _bank() -> int:
	return BANKS[Gen4Layout.family(data.id)]


func _set_up() -> void: ## What is the region's own.
	stage = top
	talk = Gen4MailTalk.new(data, stage, 0, state.options, Vector2i(25, 13))


func _appear() -> void:
	fade(DARK, 0, 6, 1, Callable(), [stage] as Array[Gen4Surface])


func _disappear(then: Callable) -> void:
	fade(0, DARK, 6, 1, then, [stage] as Array[Gen4Surface])


# What is seen.


func _draw_paper() -> void:
	var type: int = letter.type if letter.valid() else 0
	stage.colours.load(files, ARCHIVE, Member.COLOURS + type, 0, ROWS)
	if writes:
		stage.colours.load(files, ARCHIVE, Member.COLOURS + type, TEXT_ROW, 1, writing_row)
		stage.layer(2).load_tiles(files, ARCHIVE, Member.TILES + type)
		stage.layer(2).load_map(files, ARCHIVE, Member.BUTTONS)
		stage.layer(2).mix(BUTTONS_BLEND.x, BUTTONS_BLEND.y)
	_colours = stage.colours.bytes.duplicate()
	stage.layer(3).load_tiles(files, ARCHIVE, Member.TILES + type)
	stage.layer(3).load_map(files, ARCHIVE, Member.MAPS + type)


func _text(area: Rect2i) -> Gen4Window:
	var out: Gen4Window = stage.window(1, area, TEXT_ROW)
	out.colours(1, 2, 0)
	return out


func _draw_text() -> void:
	for area: Rect2i in _areas():
		_lines.append(_text(area))
		_draw_line(_lines.size() - 1)
	_draw_foot()


func _areas() -> Array[Rect2i]:
	return LINES


func _draw_foot() -> void:
	var font: Gen4Font = Gen4Font.of(data, Gen4Font.MESSAGE)
	if writes:
		for button: int in 2:
			_text(_button_area(button)).write_centred(font, texts[Entry.CONFIRM + button], 2)
	else:
		_text(Rect2i(21, 20, 8, 2)).write(font, letter.writer, 0, _name_top())
		draw_icons(data, stage, letter)


func _button_area(button: int) -> Rect2i:
	return Rect2i(21 if button == Side.CONFIRM else 3, 20, 8, 2)


func _name_top() -> int:
	return 2


func _draw_line(index: int) -> void:
	_lines[index].fill(0)
	_lines[index].write(Gen4Font.of(data, Gen4Font.MESSAGE), letter.sentences[index].text(data))


static func draw_icons(game_data: GameData, surface: Gen4Surface, shown: Gen4Mail, priority: int = 2) -> Array[Gen4Sprite]: ## The Pokémon a letter was written among, along its foot.
	var out: Array[Gen4Sprite] = []
	surface.sprite_colours.put(Gen4Pics.icon_colours(game_data))
	for index: int in Gen4Mail.ICONS:
		var icon: Vector2i = shown.icon_of(game_data, index)
		if icon.x < 0:
			break
		if icon.x != Gen4Pics.ICON_FIRST:
			var sprite: Gen4Sprite = surface.sprite(Gen4Cells.open(game_data.gen4_files(), &"poke_icon", icon.x, 6, 5), 0, ICON_AT - Vector2i(ICONS_APART * index, 0), priority)
			sprite.row = icon.y
			out.append(sprite)
	return out


func _step_glow() -> void: ## `MailViewer_SelectedGlowEffectTask`
	if _glows < 0 or talk.busy():
		return
	var place: int = _place()
	if place != _glows:
		_put_out()
		_glows = place
	stage.colours.blend(glow_first + _glows, 1, Color.WHITE, _glow, _colours)
	if _glow_way > 0 and _glow == MOST_GLOW or _glow_way < 0 and _glow == 1:
		_glow += _glow_way
		_glow_way = -_glow_way
	else:
		_glow += _glow_way


func _place() -> int:
	return row if row < BUTTONS_ROW else BUTTONS_ROW + side


func _put_out() -> void:
	stage.colours.blend(glow_first + _glows, 1, Color.WHITE, 0, _colours)
	_glow = 0
	_glow_way = 1


# What is done.


func step(pad: Gen4Pad) -> void:
	_step_glow()
	if finished or fading():
		return
	if talk.busy():
		talk.step(pad)
		if talk.heard != &"":
			sound(talk.heard)
	elif writes:
		_write(pad)
	else:
		_read(pad)


func _read(pad: Gen4Pad) -> void:
	if pad.hit(PokeButton.A) or pad.hit(PokeButton.B):
		sound(DONE)
		_disappear(finish)


func _write(pad: Gen4Pad) -> void:
	_by_keys(pad)


func _by_keys(pad: Gen4Pad) -> void:
	if pad.hit(PokeButton.A):
		if row < BUTTONS_ROW:
			_choose_line(row)
		elif side == Side.CONFIRM:
			_confirm()
		else:
			_ask_stop()
	elif pad.hit(PokeButton.B):
		_ask_stop()
	elif pad.hit(PokeButton.START):
		_move(BUTTONS_ROW, Side.CONFIRM)
	elif pad.hit(PokeButton.DOWN):
		_move((row + 1) % (BUTTONS_ROW + 1), side)
	elif pad.hit(PokeButton.UP):
		_move((row + BUTTONS_ROW) % (BUTTONS_ROW + 1), side)
	elif row == BUTTONS_ROW and (pad.hit(PokeButton.LEFT) or pad.hit(PokeButton.RIGHT)):
		_move(row, 1 - side)


func _move(to: int, beside: int) -> void:
	row = to
	side = beside
	sound(MOVED)


func _confirm() -> void:
	if _unfinished():
		sound(CHOSEN)
		talk.tell(texts[Entry.EMPTY], talk.close, true)
		return
	sound(DONE)
	_count()
	_disappear(finish.bind({"letter": letter.kept()}))


func _unfinished() -> bool:
	return letter.empty()


func _count() -> void:
	var family: StringName = Gen4Layout.family(data.id)
	Gen4FieldRecords.score(state, family, SCORE_EVENT)
	if RECORDS.has(family):
		Gen4FieldRecords.add(state, RECORDS[family])


func _ask_stop() -> void:
	sound(CHOSEN)
	_put_out()
	talk.ask(texts[Entry.STOP], func(stops: bool) -> void:
		talk.close()
		if stops:
			_disappear(finish))


func _choose_line(index: int) -> void:
	sound(CHOSEN)
	row = index
	_disappear(func() -> void:
		open(_words_page(index), func(answer: Dictionary) -> void:
			_take_words(index, answer)
			_draw_line(index)
			_appear()))


func _words_page(index: int) -> Gen4Page:
	return Gen4WordsPage.for_game(data, state, {"sentence": letter.sentences[index]})


func _take_words(index: int, answer: Dictionary) -> void:
	if answer.has("sentence"):
		letter.sentences[index] = answer["sentence"]
