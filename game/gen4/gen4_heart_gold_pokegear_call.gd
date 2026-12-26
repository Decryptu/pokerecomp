class_name Gen4HeartGoldPokegearCall
extends RefCounted

## A call on the Pokégear, from its first tone to its last (`PhoneCall_*`, `overlay_101_021F1D74.c`): the text on
## the upper screen, and the phone's menus on the lower one through [Gen4HeartGoldPokegearPhone].

enum Stage { RING, SILENCE, TALK, WAIT, HANG_UP, OVER }
const RINGING: StringName = &"SEQ_SE_GS_PHONE0"
const HUNG_UP: StringName = &"SEQ_SE_GS_PHONE_OFF"
const PRESS: StringName = &"SEQ_SE_DP_SELECT"
const DOTS: int = 30 ## The first of three texts, as of the next.
const CLICK: int = 33
const TEXTS: int = 3
const OUT_OF_AREA: int = 37
const APART: int = 11 ## Steps from one of those texts to the next where nothing is waited for.
const INK := Vector3i(1, 2, 0)
const PEN := Rect2i(8, 136, 240, 48) ## Hurries the text.

var heard: Array[StringName] = []
var fanfare: String = "" ## One to be played.
var menu: int = -1 ## One of the phone's menus to be opened.
var over: bool = false
var _window: Gen4Window
var _font: Gen4Font
var _texts: PackedStringArray
var _speed: int
var _sounds: Callable
var _steps: Array[Dictionary] = []
var _say: Callable
var _stage: Stage
var _signal: bool
var _count: int = 0 ## Of the texts a stage has shown.
var _wait: int = 0
var _printer: Gen4Printer
var _song: bool = false ## A fanfare is waited for, once its text is there.
var _told: Callable


## [param say] answers what there is to say as [Gen4HeartGoldPhoneTalk]'s steps, once somebody has picked up;
## [param sounds] whether a `&"effect"` or a `&"fanfare"` is still heard.
func _init(window: Gen4Window, data: GameData, text_speed: int, incoming: bool, in_reach: bool, say: Callable, sounds: Callable) -> void:
	_window = window
	_window.colours(INK.x, INK.y, INK.z)
	_font = Gen4Font.of(data, 0)
	_texts = data.gen4_text(Gen4HeartGoldPokegearPhone.BANK)
	_speed = Gen4Printer.SPEEDS[clampi(text_speed, 0, 2)]
	_say = say
	_sounds = sounds
	_signal = in_reach
	_enter(Stage.SILENCE if not in_reach else Stage.TALK if incoming else Stage.RING)


func _enter(stage: Stage) -> void:
	_stage = stage
	_count = 0
	_wait = 0
	if stage == Stage.TALK:
		_window.empty()
		_steps = _say.call()
		_next()
	elif stage == Stage.OVER:
		over = true


func step(pad: Gen4Pad) -> void:
	match _stage:
		Stage.RING: _ring()
		Stage.SILENCE: _count_dots(DOTS, Stage.HANG_UP)
		Stage.HANG_UP: _hang_up()
		Stage.TALK: _talk(pad)
		Stage.WAIT:
			if pad.hit(PokeButton.A) or pad.hit(PokeButton.B) or pad.touched_in(PEN):
				heard.append(PRESS)
				_enter(Stage.HANG_UP if _signal else Stage.OVER)


func _show(line: int) -> void:
	if _count == 0:
		_window.empty()
	_window.write(_font, _texts[line + _count], 0, 0)
	_count += 1


func _ring() -> void: ## `PhoneCall_InitialRing`
	if _count > 0 and _sounds.call(&"effect"):
		return
	if _count == 2:
		_enter(Stage.TALK)
		return
	heard.append(RINGING)
	_show(DOTS)


func _count_dots(first: int, then: Stage) -> bool: ## `PhoneCall_HangupNoTone`. Whether it went on to [param then].
	if _count > 0:
		_wait += 1
		if _wait < APART:
			return false
		_wait = 0
	if _count == TEXTS:
		_enter(then)
		return true
	_show(first)
	return false


func _hang_up() -> void: ## `PhoneCall_HangupTone`, after which somebody out of reach is told so.
	if _count == 0:
		heard.append(HUNG_UP)
	if _count_dots(CLICK, Stage.OVER if _signal else Stage.WAIT) and not _signal:
		_stage = Stage.TALK
		_steps = []
		_print(_texts[OUT_OF_AREA])


func _next() -> void:
	if _steps.is_empty():
		_enter(Stage.WAIT)
		return
	var now: Dictionary = _steps.pop_front()
	if now.has("ask"):
		menu = now["ask"]
		_told = now["told"]
		return
	fanfare = now.get("song", "")
	_song = fanfare != ""
	_print(now["say"])


func _print(text: String) -> void:
	_window.empty()
	_printer = Gen4Printer.new(_window, _font, text)
	_printer.speed = _speed


func _talk(pad: Gen4Pad) -> void: ## `PhoneCall_IsMessageDonePrinting`
	if _printer == null:
		return
	if not _printer.done:
		_printer.by_touch = PEN.has_point(pad.touch)
		_printer.step(pad)
		if _printer.pressed:
			heard.append(PRESS)
	elif not _song or not _sounds.call(&"fanfare"):
		_printer = null
		_next()


func answer(row: int) -> void: ## What was chosen in the menu, the last one for having gone back.
	menu = -1
	_steps.append_array(_told.call(row))
	_next()


func asking() -> bool:
	return menu >= 0
