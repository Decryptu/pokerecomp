class_name Gen4ContestPage
extends Gen4Page
## One round of a Super Contest (`overlay017`), told as a coroutine that goes on by one step of the screens at a time.

signal ticked ## At the end of each step.

const SCENE: int = 6 ## `SOUND_SCENE_CONTEST`.
const SONG: String = "SEQ_CONTEST_DRESSING_ROOM"
const IRIS := Vector2i(31, 32) ## How a round opens and closes, of [constant Gen4Wipe.ROWS].
const PRESSED: StringName = &"SEQ_SE_DP_SELECT"
const TEXT_AT := Vector2i.ZERO

var contest: Gen4SuperContest
var state: Gen4State
var art: Gen4ContestArt
var pad := Gen4Pad.new() ## This step's.
var box: Gen4Window ## Where the round is commented on.
var _printer: Gen4Printer


func _init(of: Gen4SuperContest) -> void:
	super(of.data)
	contest = of
	state = of.state
	art = Gen4ContestArt.new(data)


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


func begin(song: bool = true) -> void:
	if song:
		sounds.append({"kind": "scene", "scene": SCENE, "id": SONG})
	wipe_in_turn(false, top, bottom, Vector2i(IRIS.x, IRIS.x))


func end(answer: Dictionary = {}) -> void:
	wipe_in_turn(true, bottom, top, Vector2i(IRIS.y, IRIS.y), finish.bind(answer))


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
	_printer.auto = true
	_printer.hasty = true
	_printer.speed = Gen4Printer.SPEEDS[clampi(int(state.options.get("text_speed", 1)), 0, 2)]
	while _printer != null:
		await ticked


func say_nothing() -> void:
	_printer = null
	box.fill(Gen4Font.PAPER)


func loud(id: StringName, volume: int) -> void:
	sounds.append({"kind": "sound", "id": id, "volume": volume})
