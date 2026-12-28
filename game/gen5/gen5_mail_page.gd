class_name Gen5MailPage
extends Gen4HeartGoldMailPage
## A letter of Unova, read or written (`mailsys.c`). Most papers have phrases of their own to fill in, and all have room for a word as a stamp.

enum Text { CONFIRM, CANCEL, UNFINISHED, STOP, YES }
enum Place { STAMP = 3, CONFIRM, CANCEL, ALL }

const TEXTS: Dictionary[StringName, int] = {Gen5Layout.FIRST: 60, Gen5Layout.SECOND: 71}
const PHRASES: Array[Array] = [[0, 1, 2], [3, 4, 5], [6, 7, 8], [9, 10, 20], [11, 12, 13], [14, 15, 16], [17, 18, 19]] ## Of the first papers.
const TOUCHED: Array[Rect2i] = [ ## By [enum Place].
	Rect2i(24, 24, 208, 32), Rect2i(24, 64, 208, 32), Rect2i(24, 104, 208, 32), Rect2i(64, 152, 88, 16), Rect2i(168, 144, 80, 24), Rect2i(168, 168, 80, 24),
]
const BUTTONS_AT := Vector2i(21, 18)
const BUTTONS_WIDE: int = 10
const QUESTION := Vector2i(23, 6)
const QUESTION_WIDE: int = 8
const BOX := Rect2i(2, 1, 28, 4)
const DIM: int = 10
const RECORD: int = 0x1D ## `RECORD_MAILS_WRITTEN`
const OPENED: StringName = &"SEQ_SE_DECIDE2"
const REFUSED: StringName = &"SEQ_SE_CANCEL1"
const SOUNDS: Dictionary[StringName, StringName] = {MOVED: &"SEQ_SE_DECIDE1", CHOSEN: OPENED, DONE: &"SEQ_SE_DECIDE3"}

var _at: int = 0
var _buttons: Gen5Buttons
var _pictures: Array[Array] = []
var _then := Callable() ## Once a button has blinked.


func _letter_of(how: Dictionary) -> Gen4Mail:
	var out: Gen5Mail = Gen5Mail.new_letter(data, state, how["item"]) if writes else Gen5Mail.open(how.get("letter", ""))
	if how.has("item"):
		out.type = int(how["item"]) - Gen4Mail.FIRST_ITEM
	for index: int in out.sentences.size() if out.type < PHRASES.size() else 0:
		if out.sentences[index].empty():
			out.sentences[index] = Gen5Sentence.of({"kind": Gen5Sentence.List.LETTER, "line": PHRASES[out.type][index], "words": [Gen5Sentence.NONE, Gen5Sentence.NONE]})
	return out


func _bank() -> int:
	return TEXTS[Gen5Layout.family(data.id)]


func _set_up() -> void:
	stage = bottom
	writing_row = TEXT_ROW
	glow_first = 33
	Gen5Sentence.load_colours(data, stage.sprite_colours, 0)
	var asks := Gen5MailTalk.new(data, stage, 0, state.options, QUESTION, texts.slice(Text.YES, Text.YES + 2))
	asks.box = BOX
	asks.wide = QUESTION_WIDE
	asks.asked.connect(_dim.bind(true))
	talk = asks


func sound(id: Variant) -> void:
	super(SOUNDS.get(StringName(id), id) if id is StringName else id)


func _areas() -> Array[Rect2i]:
	return Gen5MailboxView.LINES + ([Gen5MailboxView.STAMP] as Array[Rect2i])


func _draw_line(index: int) -> void:
	if index == _pictures.size():
		_pictures.append([])
	for picture: Gen4Sprite in _pictures[index]:
		Gen4Talk.drop(picture)
	_lines[index].fill(0)
	var said: Gen5Sentence = (letter as Gen5Mail).stamp() if index == Place.STAMP else letter.sentences[index]
	_pictures[index] = said.draw(data, stage, _lines[index], 0, 1)


func _draw_foot() -> void:
	if writes:
		var rows: Array = [[texts[Text.CONFIRM], Place.CONFIRM], [texts[Text.CANCEL], Place.CANCEL, Gen5Buttons.INK, true]]
		_buttons = Gen5Buttons.new(stage, data, 0, rows, BUTTONS_AT, BUTTONS_WIDE, true)
		_buttons.lit = false
	else:
		_text(Gen5MailboxView.AUTHOR).write(Gen5Font.of(data), letter.writer, 0, 2)


func _place() -> int:
	return _at


func _dim(on: bool) -> void: ## Under the question.
	stage.colours.blend(0, ROWS * Gen4Palette.ROW, Color.BLACK, DIM if on else 0, _colours)
	_buttons.shown = not on


func step(pad: Gen4Pad) -> void:
	stage.step_sprites()
	if _buttons != null and not _then.is_valid():
		_buttons.pulse()
	elif _then.is_valid() and _buttons.step(pad) != Gen5Buttons.NOTHING:
		_buttons.settle()
		var then: Callable = _then
		_then = Callable()
		then.call()
	if not _then.is_valid():
		super(pad)


func _light(button: Place) -> void:
	_buttons.at = maxi(button - Place.CONFIRM, 0)
	_buttons.lit = button >= Place.CONFIRM


func _blink(button: Place, then: Callable) -> void:
	sound(REFUSED)
	_buttons.choose(button - Place.CONFIRM)
	_then = then


func _by_keys(pad: Gen4Pad) -> void:
	if pad.hit(PokeButton.A):
		_choose(_at)
	elif pad.hit(PokeButton.B):
		_at = Place.CANCEL
		_choose(_at)
	elif pad.hit(PokeButton.START):
		_go(Place.CONFIRM)
	elif pad.hit(PokeButton.DOWN) or pad.hit(PokeButton.UP):
		_go(posmod(_at + (1 if pad.hit(PokeButton.DOWN) else -1), Place.ALL))


func _go(to: Place) -> void:
	_at = to
	sound(MOVED)
	_light(to)


func _press(pad: Gen4Pad) -> void:
	for place: int in TOUCHED.size():
		if pad.touched_in(TOUCHED[place]):
			_choose(place)


func _choose(place: int) -> void:
	match place:
		Place.CONFIRM: _confirm()
		Place.CANCEL: _blink(Place.CANCEL, _ask_stop)
		_: _choose_line(place)


func _confirm() -> void:
	if _unfinished():
		_blink(Place.CONFIRM, func() -> void: talk.tell(texts[Text.UNFINISHED], talk.close))
	else:
		super()


func _ask_stop() -> void:
	_put_out()
	talk.ask(texts[Text.STOP], func(stops: bool) -> void:
		talk.close()
		if stops:
			_disappear(finish)
		else:
			_dim(false))


func _unfinished() -> bool: ## Every blank of the paper's own phrases, or one phrase.
	if letter.type < PHRASES.size():
		return not letter.sentences.all(func(phrase: Gen5Sentence) -> bool: return phrase.complete(data))
	return super()


func _count() -> void:
	Gen4FieldRecords.add(state, RECORD)


func _choose_line(index: int) -> void:
	_at = index
	_light(index)
	super(index)


func _words_page(index: int) -> Gen4Page:
	var how: Dictionary = {"pictures": true, "by_pen": _pen}
	if index == Place.STAMP:
		return Gen5WordsPage.new(data, state, how.merged({"many": 1, "words": [letter.forms]}))
	var phrase := letter.sentences[index] as Gen5Sentence
	how["sentence"] = Gen5Sentence.unsaid() if phrase.empty() else Gen5Sentence.of(phrase.row())
	how["fixed"] = letter.type < PHRASES.size()
	return Gen5WordsPage.new(data, state, how)


func _take_words(index: int, answer: Dictionary) -> void:
	if answer.has("words"):
		letter.forms = answer["words"][0]
	super(index, answer)
