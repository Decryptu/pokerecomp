class_name Gen4ToldPage
extends Gen4Page
## A page that is told as a coroutine, one step of the screens at a time, with a box to write in.

signal ticked ## At the end of each step.

const PRESSED: StringName = &"SEQ_SE_DP_SELECT"
const TEXT_AT := Vector2i.ZERO

var state: Gen4State
var pad := Gen4Pad.new() ## This step's.
var box: Gen4Window
var goes_on: bool = true ## A text with several parts does not wait for a button between them (`AUTO_SCROLL_NO_WAIT`).
var _printer: Gen4Printer


func _init(game_data: GameData, game_state: Gen4State) -> void:
	super(game_data)
	state = game_state


func step(buttons: Gen4Pad) -> void:
	pad = buttons
	_animate()
	if _printer != null:
		_printer.step(pad)
		if _printer.pressed:
			sound(PRESSED)
		if _printer.done:
			_printer = null
	ticked.emit()


func _animate() -> void: ## What moves by itself.
	pass


func wait(steps: int = 1) -> void:
	for index: int in steps:
		await ticked


func until(check: Callable) -> void:
	while not check.call():
		await ticked


func say(text: String, at_once: bool = false) -> void: ## Until all of it is written; what says nothing leaves the box as it is.
	if text.is_empty():
		return
	box.fill(Gen4Font.PAPER)
	_printer = Gen4Printer.new(box, Gen4Font.of(data, Gen4Font.MESSAGE), text, TEXT_AT)
	if at_once:
		_printer.finish()
		_printer = null
		return
	_printer.auto = goes_on
	_printer.hasty = true
	_printer.speed = Gen4Printer.SPEEDS[clampi(int(state.options.get("text_speed", 1)), 0, 2)]
	while _printer != null:
		await ticked


func say_nothing() -> void:
	_printer = null
	box.fill(Gen4Font.PAPER)


func loud(id: StringName, volume: int) -> void:
	sounds.append({"kind": "sound", "id": id, "volume": volume})
