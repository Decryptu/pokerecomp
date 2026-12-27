class_name Gen4MailTalk
extends RefCounted
## The player's message box over a screen of its own, such as those of letters, and the YES or NO asked for beside it.

const BOX := Rect2i(2, 19, 27, 4)
const PROMPT_TILE: int = 0x200 ## Of HeartGold's buttons, and the first of their two palettes.
const PROMPT_ROW: int = 13
const MOVED: StringName = &"SEQ_SE_DP_SELECT"

var wide: int = 6 ## The menu of answers, in tiles.
var home := Vector2i.ZERO ## Where the text begins in its box.
var heard: StringName ## Of the last [method step].
var _data: GameData
var _surface: Gen4Surface
var _layer: int
var _options: Dictionary
var _question: Vector2i
var _box: Gen4Window
var _printer: Gen4Printer
var _menu: Gen4Menu
var _prompt: Gen4YesNoPrompt
var _then := Callable()
var _asks: bool = false
var _pen: bool = false ## A press of the pen will do as well.


func _init(data: GameData, surface: Gen4Surface, layer: int, options: Dictionary, question: Vector2i) -> void: ## [param question] is where the answers are, in tiles.
	_data = data
	_surface = surface
	_layer = layer
	_options = options
	_question = question
	_pen = Gen4Layout.family(data.id) == &"heartgold"


func busy() -> bool:
	return _then.is_valid()


func printing() -> bool:
	return _printer != null and not _printer.done


func say(text: String, instant: bool = false) -> void: ## Stays until [method close].
	if _box == null:
		_box = _open_box()
	_box.fill(Gen4Font.PAPER)
	_printer = _print(text)
	if instant:
		_printer.finish()


func _open_box() -> Gen4Window:
	var out: Gen4Window = _surface.window(_layer, BOX)
	out.palette.put(Gen4Font.battle_colours(_data))
	out.frame(_data, Gen4Window.Frame.MESSAGE, int(_options.get("frame", 0)))
	return out


func _print(text: String) -> Gen4Printer:
	var out := Gen4Printer.new(_box, Gen4Font.of(_data, Gen4Font.MESSAGE), text, home)
	out.speed = Gen4Printer.SPEEDS[clampi(int(_options.get("text_speed", 1)), 0, 2)]
	return out


func tell(text: String, then: Callable, instant: bool = false) -> void: ## [param then] follows a press.
	say(text, instant)
	_asks = false
	_then = then


func ask(text: String, told: Callable, instant: bool = false) -> void: ## [param told] is given whether it was YES.
	say(text, instant)
	_asks = true
	_then = told


func step(pad: Gen4Pad) -> void:
	heard = &""
	if printing():
		_printer.step(pad)
	elif not busy():
		return
	elif _asks:
		_hear(pad)
	elif pad.hit(PokeButton.A) or pad.hit(PokeButton.B) or _pen and pad.touched:
		_finish([])


func _hear(pad: Gen4Pad) -> void:
	var answer: int = Gen4List.NOTHING
	if _menu == null and _prompt == null:
		if _pen:
			_prompt = Gen4YesNoPrompt.new(_surface, _data, _layer, _question, PROMPT_TILE, PROMPT_ROW)
		else:
			_menu = Gen4Menu.yes_no(_surface, _data, _layer, _question, wide)
	elif _pen:
		answer = _prompt.step(pad)
		heard = _prompt.heard
	else:
		answer = _menu.step(pad)
		if _menu.heard:
			heard = MOVED
	if answer != Gen4List.NOTHING:
		_finish([answer == 1])


func _finish(answer: Array) -> void:
	var then: Callable = _then
	_then = Callable()
	_close_question()
	then.callv(answer)


func _close_question() -> void:
	if _menu != null:
		_menu.close()
	if _prompt != null:
		_prompt.close()
	_menu = null
	_prompt = null


func close() -> void:
	_close_question()
	_then = Callable()
	_printer = null
	if _box != null:
		_box.get_parent().remove_child(_box)
		_box.free()
		_box = null
