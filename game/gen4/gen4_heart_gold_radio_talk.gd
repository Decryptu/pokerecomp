class_name Gen4HeartGoldRadioTalk
extends RefCounted

## Tells a programme line by line in the radio's window (`RadioShow_Main`, `Radio_RunTextPrinter`): two lines at once,
## the upper one scrolled away for the next, and every letter lost to static by chance away from the station.

enum Line { NONE, FIRST, NEXT, SCROLL, SCROLL_AWAY, WAIT, DONE } ## `RADIO_PRINT_STATE_*`
enum Stage { TEXT, SAID, JINGLE, REST, CLEAR, PAUSE, OVER, SILENT }
const JINGLE: StringName = &"SEQ_GS_RADIO_JINGLE"
const LINE: int = 16
const SPEED: int = 2 ## Pixels at a time.
const WAIT: int = 45
const CLEAR: int = 16
const PAUSE: int = 15
const MUSIC_ENDS: int = 30
const LOST: int = 70 ## `String_RadioAddStatic`, of a [constant CHANCES]
const CHANCES: int = 101
const DOTS: Array[int] = [431, 492, 491] ## Three, two and one, by code.

var noisy: bool = false
var over: bool = false
var in_jingle: bool = false ## The station's song is over with: leaving now brings the field's back.
var asked: Array[Dictionary] = [] ## Audio rows.
var _show: Gen4HeartGoldRadioShow
var _window: Gen4Window
var _font: Gen4Font
var _weekday: Callable
var _heard: Callable
var _stage: Stage = Stage.TEXT
var _line: Line = Line.NONE
var _lines: PackedStringArray
var _next: int = 0
var _text: int = 0
var _second: bool = false ## The upper line is written already.
var _stays: bool = false
var _wait: int = 0
var _scrolled: int = 0


## [param weekday] answers today's, and [param heard] whether the jingle still plays.
func _init(show: Gen4HeartGoldRadioShow, window: Gen4Window, font: Gen4Font, weekday: Callable, heard: Callable) -> void:
	_show = show
	_window = window
	_font = font
	_weekday = weekday
	_heard = heard
	_window.fill(0)
	if _show.song != &"":
		asked = [{"kind": "stop_music"}, {"kind": "music", "id": _show.song, "own_bank": true}]
	if _show.texts.is_empty():
		_stage = Stage.SILENT


func step() -> void: ## `RadioShow_Main`
	match _stage:
		Stage.TEXT: _step_text()
		Stage.SAID:
			if _roll():
				_after_text()
		Stage.JINGLE:
			if _line != Line.NONE:
				_print()
			elif not _heard.call():
				_clear()
		Stage.REST:
			if _waited(WAIT):
				_clear()
		Stage.CLEAR:
			_window.scroll(SPEED)
			_scrolled += 1
			if _scrolled > CLEAR:
				_stage = Stage.PAUSE
		Stage.PAUSE:
			if _waited(PAUSE):
				_stage = Stage.OVER
				over = true


func _clear() -> void:
	_stage = Stage.CLEAR
	_scrolled = 0
	_wait = 0


func _step_text() -> void:
	if _line == Line.NONE:
		if _text == _show.texts.size() - 1 and _show.told.is_valid():
			_show.told.call()
		_say(_show.texts[_text], _show.stays)
	elif _print():
		_text += 1
		if _text == _show.texts.size():
			_end_texts()


func _end_texts() -> void:
	if _show.again != Gen4HeartGoldRadioShow.END and _show.day in [Gen4HeartGoldRadioShow.END, _weekday.call()]:
		_text = _show.again
		return
	if _show.again != Gen4HeartGoldRadioShow.END:
		in_jingle = true
		asked.append({"kind": "stop_music", "frames": MUSIC_ENDS})
	_stage = Stage.REST if _show.stays else Stage.SAID


func _after_text() -> void: ## `RadioPrintAndPlayJingle`
	if _show.closing == "":
		_clear()
		return
	_stage = Stage.JINGLE
	_say(_show.closing, false)
	_stays = true
	in_jingle = true
	asked = [{"kind": "stop_music"}, {"kind": "music", "id": JINGLE, "own_bank": true}]


# --- A text ----------------------------------------------------------------------------------------------------

func _say(text: String, stays: bool) -> void: ## `RadioPrintInit`
	_stays = stays
	_lines = text.split("\n")
	_next = 0
	_write(LINE if _second else 0)
	if _next >= _lines.size():
		_line = Line.WAIT
	else:
		_line = Line.SCROLL if _second else Line.FIRST


func _write(y: int) -> void: ## `PrintRadioLine`
	_window.write(_font, lost(_lines[_next], _font, randi) if noisy else _lines[_next], 0, y)
	_next += 1


func _print() -> bool: ## `Radio_RunTextPrinter`: whether the text is over.
	match _line:
		Line.FIRST:
			if _waited(WAIT):
				_line = Line.NEXT
		Line.NEXT:
			_second = true
			_write(LINE)
			_line = Line.SCROLL if _next < _lines.size() else Line.DONE if _stays else Line.SCROLL_AWAY
		Line.SCROLL:
			if _roll():
				_line = Line.NEXT
		Line.SCROLL_AWAY:
			if _roll():
				_line = Line.DONE
		Line.WAIT:
			if _waited(WAIT):
				_line = Line.NONE
		Line.DONE:
			_line = Line.NONE
	return _line == Line.NONE


func _waited(steps: int) -> bool: ## `RadioShow_Delay`
	_wait += 1
	if _wait <= steps:
		return false
	_wait = 0
	return true


func _roll() -> bool: ## `RadioShow_DelayAndScrollLine`
	_wait += 1
	if _wait <= WAIT + 1:
		return false
	_window.scroll(SPEED)
	if _wait <= WAIT + LINE / SPEED:
		return false
	_wait = 0
	return true


static func lost(text: String, font: Gen4Font, draw: Callable) -> String: ## `String_RadioAddStatic`: letters become as many dots as fit in them; the last one never does.
	var out: String = ""
	for at: int in text.length():
		var letter: String = text[at]
		if at < text.length() - 1 and letter != " " and int(draw.call()) % CHANCES < LOST:
			for code: int in DOTS:
				if font.width(letter) >= font.width(Gen4Text.character(code)):
					letter = Gen4Text.character(code)
					break
		out += letter
	return out
