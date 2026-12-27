class_name Gen5SaveQuestion
extends RefCounted

## What is asked and told over the report while the journey is saved (`report_event.c`), with the player
## writing in the field. [member told] is null until it is over.

const TEXTS: Dictionary[StringName, int] = {Gen5Layout.FIRST: 158, Gen5Layout.SECOND: 208} ## Of the scripts.
enum Words { ASK = 2, SAVING = 4, SAVED = 5, ERROR = 7, OTHER_JOURNEY = 9, SAVING_MUCH = 10 }
enum State { ASK, CHOOSE, WAIT_WRITER, WRITE, FILL, TOLD, LISTEN, LINGER, OVER }
enum Told { SAVED, FAILED, BACK } ## BACK: they said no.
const BOX := Rect2i(1, 1, 30, 4)
const ANSWERS := Vector2i(32, 12)
const ANSWERS_WIDE: int = 8
const LINGER: int = 150
const WRITES: int = 0x20 ## The player's looks.
const RISES: int = 8
const DONE: StringName = &"SEQ_SE_SAVE"

var told: Variant = null ## One of [enum Told].
var _page: Gen4Page
var _field: Gen5Field
var _report: Gen5SaveReport
var _keep: Callable
var _taken: bool
var _state: State = State.ASK
var _box: Gen5Window
var _printer: Gen5Printer
var _menu: Gen5Buttons
var _book: Gen5SaveBook
var _head: Callable
var _steps: int = 0
var _saved: bool = false


## [param keep] writes the journey and answers whether it could, [param taken] when another's is in its place, and
## [param head] is where on the screen the book appears over the player.
func _init(page: Gen4Page, field: Gen5Field, report: Gen5SaveReport, keep: Callable, taken: bool, head: Callable) -> void:
	_page = page
	_field = field
	_report = report
	_keep = keep
	_taken = taken
	_head = head
	_box = Gen5Window.open(page.bottom, page.data, Gen5SaveReport.Layer.WORDS, BOX, Gen5Font.Colours.SYSTEM)
	_box.dress_up(page.data, Gen5Window.Edge.SYSTEM)
	_say(Words.ASK)


func _say(words: Words) -> void:
	_box.visible = true
	_box.dial(-1)
	_box.fill(Gen4Font.PAPER)
	var text: String = _page.data.gen4_text(GameData.GEN5_SCRIPT_TEXTS + TEXTS[_field.family])[words]
	_printer = Gen5Printer.new(_box, Gen5Font.of(_page.data), Gen4Text.filled(text, {0: _field.state.player_name}))
	_printer.ticks = 2
	_printer.speed = clampi(int(_field.state.options.get("text_speed", 1)), 0, 2)


func step(pad: Gen4Pad) -> void:
	if not _printer.done:
		_printer.step(pad)
		if _printer.pressed:
			_page.sound(&"SEQ_SE_MESSAGE")
		return
	match _state:
		State.ASK:
			_menu = Gen5Buttons.new(_page.bottom, _page.data, Gen5SaveReport.Layer.WORDS, _report.answers(), ANSWERS, ANSWERS_WIDE)
			_menu.by_pen = pad.touch != Gen4Pad.NO_TOUCH
			_state = State.CHOOSE
		State.CHOOSE: _choose(pad)
		State.WAIT_WRITER:
			if _field.player.form_ready():
				_state = State.WRITE
		State.WRITE: _write()
		State.FILL: _fill()
		State.TOLD:
			_steps = 0 if _saved else -1
			_state = State.LISTEN if _saved else State.LINGER
		State.LISTEN:
			if not _page.playing(&"effect"):
				_state = State.LINGER
		State.LINGER: _linger(pad)


func _choose(pad: Gen4Pad) -> void:
	var chosen: int = _menu.step(pad)
	if _menu.heard != &"":
		_page.sound(_menu.heard)
	if chosen == Gen5Buttons.NOTHING:
		return
	_menu.close()
	_menu = null
	if chosen == 0:
		told = Told.BACK
		_state = State.OVER
	elif _taken:
		_say(Words.OTHER_JOURNEY)
		_state = State.LINGER
		_steps = -1
	else:
		begin()


func begin() -> void: ## Without asking, as scripts want it.
	_say(Words.SAVING)
	_printer.finish()
	_field.player.special(WRITES)
	_state = State.WAIT_WRITER


func _write() -> void:
	_report.begin()
	_book = Gen5SaveBook.new(_page, _field.state.gender, _head.call() if _head.is_valid() else Vector2(Gen4Surface.SIZE) / 2.0)
	_box.dial(0)
	Gen5Counts.tally(_field, Gen5Counts.Id.SAVES)
	Gen5SaveReport.stamp(_field.state, _field.clock.now.call())
	_steps = 0
	_state = State.FILL


func _fill() -> void: ## The file is written once the first lamp is on.
	_steps += 1
	_book.step()
	_box.dial(_steps)
	if _steps == 1:
		_saved = bool(_keep.call()) if _keep.is_valid() else false
	if _saved and not _report.full():
		return
	_book.close()
	_field.player.special(RISES)
	_box.dial(-1)
	if _saved:
		_page.sound(DONE)
	_say(Words.SAVED if _saved else Words.ERROR)
	_state = State.TOLD


func _linger(pad: Gen4Pad) -> void: ## What failed stays until it is read.
	if _steps >= 0:
		_steps += 2
	if pad.hit(PokeButton.A) or pad.hit(PokeButton.B) or _steps >= LINGER:
		told = Told.SAVED if _saved else Told.FAILED
		_state = State.OVER


func close() -> void:
	if _menu != null:
		_menu.close()
	if _book != null:
		_book.close()
	Gen4Talk.drop(_box)
