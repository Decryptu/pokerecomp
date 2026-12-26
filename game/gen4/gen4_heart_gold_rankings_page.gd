class_name Gen4HeartGoldRankingsPage
extends Gen4Page
## The boards of friends' records in the Pokémon Center of Indigo Plateau (`view_rankings.c`), a kind of records each.

enum Text { DELETE = 40, RETURN, RANK, NAME, SELECT = 48, SURE, OWN = 52, TOWER_TITLES, POKEMON_TITLES = 65 } ## A title has two lines.
enum Look { RETURN = 0, ON_RETURN = 2, LEFT, RIGHT = 5, ON_ENTRY = 7, DELETE } ## Sequences; the next of a button's is it pressed.
enum Layer { TALK, ENTRIES, WORDS, BACK }

const ARCHIVE: StringName = &"guinness"
const BANK: int = 421
const VALUES: Array[int] = [44, 44, 44, 44, 44, 45, 47, 47, 46, 47] ## The text of each record's.
const ROW: int = 15 ## The text's colours,
const BUTTON_ROW: int = 1 ## those on the buttons
const PROMPT_ROW: int = 13
const PROMPT_TILE: int = 0x8F
const PROMPT_AT := Vector2i(25, 6)
const RANKS := Rect2i(5, 7, 2, 12)
const ENTRIES := Rect2i(7, 7, 20, 12)
const TITLE := Rect2i(2, 1, 28, 4)
const RETURN := Rect2i(25, 21, 6, 2)
const DELETE := Rect2i(4, 21, 12, 2)
const RETURN_AT := Vector2i(224, 176)
const DELETE_AT := Vector2i(64, 176)
const ARROWS_AT: Array[Vector2i] = [Vector2i(16, 96), Vector2i(240, 96)]
const ARROW_REACH: int = 16
const ENTRY_AT := Vector2i(128, 64)
const LINE: int = 16
const ENTRY_BOX := Rect2i(40, 56, 176, 16)
const RETURN_BOX := Rect2i(192, 168, 64, 16)
const DELETE_BOX := Rect2i(8, 168, 128, 16)
const DIM: int = -7 ## Of all but the message while it is asked.
const BACK: int = -1 ## The cursor on the button that goes back.
const DECIDE: StringName = &"SEQ_SE_DP_DECIDE"
const MOVE: StringName = &"SEQ_SE_DP_SELECT"
const TURN: StringName = &"SEQ_SE_DP_SELECT78"
const REFUSED: StringName = &"SEQ_SE_DP_CUSTOM06"

var state: Gen4State
var at: int = BACK
var deleting: bool = false
var _kind: Vector2i
var _group: bool
var _record: int
var _rows: Array[Dictionary] = []
var _texts: PackedStringArray
var _font: Gen4Font
var _title: Gen4Window
var _ranks: Gen4Window
var _entries: Gen4Window
var _labels: Array[Gen4Window] = []
var _talk: Gen4Window
var _cursor: Gen4Sprite
var _return: Gen4Sprite
var _delete: Gen4Sprite
var _arrows: Array[Gen4Sprite] = []
var _prompt: Gen4YesNoPrompt
var _refused: bool = false


func _init(game_data: GameData, game_state: Gen4State, board: int, record: int) -> void: ## [param record] counts from the first of the board's.
	super(game_data)
	state = game_state
	_kind = Gen4Rankings.KINDS[board % Gen4Rankings.KINDS.size()]
	_group = board >= Gen4Rankings.KINDS.size()
	_record = record if record < _kind.y else 0
	_texts = data.gen4_text(BANK)
	_font = Gen4Font.of(data)
	_paint()
	_write_title()
	_write_entries()
	_choose_to_delete(false)
	fade(DARK, 0)


func _paint() -> void:
	for surface: Gen4Surface in [top, bottom]:
		var lower: int = int(surface == bottom)
		surface.colours.load(files, ARCHIVE, lower)
		surface.layer(Layer.BACK).load_tiles(files, ARCHIVE, 2 + lower)
		surface.layer(Layer.BACK).load_map(files, ARCHIVE, 4 + lower)
	bottom.colours.put(Gen4Font.text_colours(data), ROW * Gen4Palette.ROW)
	bottom.sprite_colours.load(files, ARCHIVE, 6)
	var cells: Gen4Cells = Gen4Cells.open(files, ARCHIVE, 9, 8, 7)
	_cursor = bottom.sprite(cells, Look.ON_RETURN, RETURN_AT, Layer.ENTRIES)
	_arrows = [bottom.sprite(cells, Look.LEFT, ARROWS_AT[0], Layer.BACK), bottom.sprite(cells, Look.RIGHT, ARROWS_AT[1], Layer.BACK)]
	_return = bottom.sprite(cells, Look.RETURN, RETURN_AT, Layer.BACK)
	_delete = bottom.sprite(cells, Look.DELETE, DELETE_AT, Layer.BACK)
	for sprite: Gen4Sprite in _sprites():
		sprite.speed = Gen4Sprite.SPEED
	_title = _window(Layer.WORDS, TITLE)
	_ranks = _window(Layer.ENTRIES, RANKS)
	_entries = _window(Layer.ENTRIES, ENTRIES)
	for label: Array in [[RETURN, Text.RETURN], [DELETE, Text.DELETE]]:
		var button: Gen4Window = bottom.window(Layer.WORDS, label[0], BUTTON_ROW)
		button.colours(3, 1, 0)
		button.write(Gen4Font.of(data, Gen4Font.BUTTONS), _texts[label[1]])
		_labels.append(button)


func _sprites() -> Array[Gen4Sprite]:
	return [_cursor, _return, _delete] + _arrows


func _window(layer: Layer, area: Rect2i) -> Gen4Window:
	var out: Gen4Window = bottom.window(layer, area, ROW)
	out.colours(Gen4Font.INK, Gen4Font.SHADOW, 0)
	return out


func _write_title() -> void:
	_title.fill(0)
	for line: int in 2:
		_title.write(_font, _texts[(Text.TOWER_TITLES if _kind.x == 0 else Text.POKEMON_TITLES) + _record * 2 + line], 0, line * LINE)


func _write_entries() -> void:
	var record: int = _kind.x + _record
	_rows = Gen4Rankings.board(state, &"heartgold", record as Gen4Rankings.Record, _group)
	_ranks.fill(0)
	_entries.fill(0)
	for line: int in _rows.size():
		_ranks.write(_font, Gen4Text.filled(_texts[Text.RANK], {0: str(_rows[line]["rank"])}), 0, line * LINE)
		_entries.write(_font, Gen4Text.filled(_texts[Text.NAME], {1: _rows[line]["name"]}), 0, line * LINE)
		_entries.write_right(_font, Gen4Text.filled(_texts[VALUES[record]], {0: Gen4SummaryText.padded(_rows[line]["value"], Gen4Rankings.DIGITS[record])}), ENTRIES.size.x * Nds2d.TILE, line * LINE)


func _choose_to_delete(on: bool) -> void: ## `ViewRankings_ToggleDeleteMode`
	deleting = on
	for arrow: Gen4Sprite in _arrows:
		arrow.visible = not on
	_say(_texts[Text.SELECT] if on else "")
	_point(0 if on else BACK)


func _say(text: String) -> void:
	Gen4MartFlow.drop(_talk)
	_talk = null
	if text != "":
		_talk = _window(Layer.TALK, TITLE)
		_talk.frame(data, Gen4Window.Frame.MESSAGE, int(state.options.get("frame", 0)))
		_talk.fill(Gen4Font.PAPER)
		_talk.write(_font, text)


func _point(to: int) -> void:
	at = to
	_cursor.position = Vector2(RETURN_AT if at == BACK else ENTRY_AT + Vector2i(0, at * LINE))
	_cursor.play(Look.ON_RETURN if at == BACK else Look.ON_ENTRY)


func step(pad: Gen4Pad) -> void:
	bottom.step_sprites()
	if fading():
		return
	if _prompt != null:
		_hear(pad)
	elif _refused:
		if not pad.pressed.is_empty() or pad.touched:
			_refused = false
			_say(_texts[Text.SELECT])
	elif deleting:
		_aim(pad)
	else:
		_browse(pad)


func _browse(pad: Gen4Pad) -> void:
	for way: int in ARROWS_AT.size():
		if pad.hit([PokeButton.LEFT, PokeButton.RIGHT][way]) or _touches(pad, ARROWS_AT[way]):
			_record = posmod(_record + way * 2 - 1, _kind.y)
			sound(TURN)
			_arrows[way].play([Look.LEFT, Look.RIGHT][way] + 1, true)
			_write_title()
			_write_entries()
			return
	if pad.hit(PokeButton.X) or pad.touched_in(DELETE_BOX):
		sound(DECIDE)
		_delete.play(Look.DELETE + 1, true)
		_choose_to_delete(true)
	elif Gen4MartFlow.pressed(pad) or pad.touched_in(RETURN_BOX):
		sound(DECIDE)
		_return.play(Look.RETURN + 1, true)
		leave()


func _touches(pad: Gen4Pad, middle: Vector2i) -> bool:
	return pad.touched and Vector2(middle).distance_to(pad.touch) < ARROW_REACH


func _aim(pad: Gen4Pad) -> void:
	var by: int = int(pad.hit(PokeButton.DOWN)) - int(pad.hit(PokeButton.UP))
	if by != 0:
		sound(MOVE)
		_point(posmod(at + 1 + by, _rows.size() + 1) - 1)
		return
	for line: int in _rows.size():
		if pad.touched_in(Rect2i(ENTRY_BOX.position + Vector2i(0, line * LINE), ENTRY_BOX.size)):
			sound(MOVE)
			_point(line)
			return
	var agreed: bool = pad.hit(PokeButton.A) or pad.hit(PokeButton.X) or pad.touched_in(DELETE_BOX)
	if agreed and at != BACK:
		sound(DECIDE)
		_ask_to_delete()
	elif agreed or pad.hit(PokeButton.B) or pad.touched_in(RETURN_BOX):
		sound(DECIDE)
		_return.play(Look.RETURN + 1, true)
		_choose_to_delete(false)


func _ask_to_delete() -> void:
	if _rows[at]["place"] == Gen4Rankings.OWN:
		sound(REFUSED)
		_say(_texts[Text.OWN])
		_refused = true
		return
	_say(Gen4Text.filled(_texts[Text.SURE], {0: _rows[at]["name"]}))
	_prompt = Gen4YesNoPrompt.new(bottom, data, Layer.TALK, PROMPT_AT, PROMPT_TILE, PROMPT_ROW)
	_dim(DIM)


func _dim(sixteenths: int) -> void:
	for number: int in [Layer.ENTRIES, Layer.WORDS, Layer.BACK]:
		bottom.layer(number).light = sixteenths
	for shown: CanvasItem in _sprites() + _labels + [_title, _ranks, _entries]:
		shown.modulate = Color.WHITE.lerp(Color.BLACK, -sixteenths / 16.0)


func _hear(pad: Gen4Pad) -> void:
	var said: int = _prompt.step(pad)
	if _prompt.heard != &"":
		sound(_prompt.heard)
	if said == Gen4List.NOTHING:
		return
	_prompt.close()
	_prompt = null
	_dim(0)
	_say(_texts[Text.SELECT])
	if said == Gen4YesNoPrompt.YES:
		Gen4Rankings.remove(state, (_kind.x + _record) as Gen4Rankings.Record, _group, _rows[at]["place"])
		_write_entries()
		_point(mini(at, _rows.size() - 1))
