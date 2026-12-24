class_name Gen3StepScreen
extends Gen3Screen # A page run by queued steps: the first runs each frame until it answers true, and [method idle] reads the buttons once none is left.

const SOUNDS: Dictionary = { # `SE_*` numbers these pages play; an engine's own come first.
	&"ruby": {"success": 31, "failure": 32, "dex_scroll": 108, "dex_page": 109, "pokenav_on": 110, "pokenav_off": 111, "dex_search": 112, "card_flip": 54},
	&"emerald": {"success": 31, "failure": 32, "dex_scroll": 108, "dex_page": 109, "pokenav_on": 110, "pokenav_off": 111, "dex_search": 112, "card_flip": 249, "card_flipping": 250, "card_open": 251, "call": 263, "hang_up": 264},
	&"firered": {"success": 25, "failure": 26, "dex_scroll": 101, "dex_page": 102, "dex_search": 105, "ball_tray": 107, "card_flip": 242, "card_flipping": 243, "card_open": 244, "bag_cursor": 245, "gate": 42, "swift": 199, "spit_up": 225, "hyper_beam": 240},
}
const SHARED_SOUNDS: Dictionary = {"use_item": 1, "pc_login": 2, "pc_off": 3, "pc_on": 4, "select": 5, "win_open": 6, "pin": 21, "boo": 22, "ball": 23}
const FADE_FULL: int = 16

var open_screen: Callable # `func(name: StringName, options: Dictionary) -> Gen3Screen`, for the pages this one leads to; null refuses.
var engine: StringName
var box: Gen3MenuBox
var clock: int = 0
var fade: int = 0 # Sixteenths toward [member fade_color], over the whole picture.
var fade_color: int = 0
var _data: GameData
var _events: Gen3EventData
var _options: Dictionary = {}
var _held: Array[int] = []
var _pressed: Array[int] = []
var _repeated: Array[int] = []
var _keys := Gen3KeyRepeat.new()
var _steps: Array[Callable] = []
var _jumped: bool = false
var _child: Gen3Screen
var _child_done: Callable


func _init(data: GameData, events: Gen3EventData, options: Dictionary = {}) -> void:
	_data = data
	_events = events
	_options = options
	engine = Gen3FieldInput.ENGINES[data.id]
	open_screen = options.get("open_screen", Callable())
	box = Gen3MenuBox.new(data, engine, int(options.get("frame", 0)))


func frame(held: Array[int], pressed: Array[int]) -> void:
	if finished:
		return
	if _child != null:
		_run_child(held, pressed)
		return
	clock += 1
	_held = held
	_pressed = pressed
	_repeated = _keys.step(held, pressed)
	animate()
	if _steps.is_empty():
		idle()
		return
	var step: Callable = _steps[0]
	_jumped = false
	if step.call() and not _jumped:
		_steps.pop_front()


func nested() -> Gen3Screen:
	return _child


func picture() -> Image:
	if _child != null:
		return _child.picture()
	var out: Image = compose()
	if fade > 0:
		var canvas := Gen3Canvas.new(Gen3Canvas.CLEAR, Vector2i.ONE)
		canvas.image = out
		canvas.fade(fade, fade_color)
	return out


func compose() -> Image: # The page without its fade.
	return super.picture()


func animate() -> void: # What moves whatever the page is doing.
	pass


func idle() -> void:
	pass


func play(sound_name: String) -> void:
	sounds.append({"kind": "sound", "id": int((SOUNDS[engine] as Dictionary).get(sound_name, SHARED_SOUNDS.get(sound_name, 0)))})


func run(steps: Array) -> void: # Replaces whatever is queued.
	_steps.assign(steps)
	_jumped = true


func pressed_any(buttons: Array[int]) -> bool:
	return buttons.any(func(button: int) -> bool: return button in _pressed)


func dismissed() -> bool: # `JOY_NEW(A_BUTTON | B_BUTTON | DPAD_ANY)`.
	return pressed_any([PokeButton.A, PokeButton.B, PokeButton.UP, PokeButton.DOWN, PokeButton.LEFT, PokeButton.RIGHT])


func fade_out() -> bool: # Steps: one sixteenth a frame.
	fade = mini(fade + 1, FADE_FULL)
	return fade == FADE_FULL


func fade_in() -> bool:
	fade = maxi(fade - 1, 0)
	return fade == 0


func call_once(action: Callable) -> Callable: # A step that acts and is done.
	return func() -> bool:
		action.call()
		return true


func open(screen_name: StringName, options: Dictionary, done: Callable) -> bool: # Shows another page until it finishes, then [param done] gets its result; false when the host opens none.
	var child: Variant = open_screen.call(screen_name, options) if open_screen.is_valid() else null
	if child == null:
		return false
	attach(child, done)
	return true


func attach(child: Gen3Screen, done: Callable) -> void:
	_child = child
	_child_done = done


func _run_child(held: Array[int], pressed: Array[int]) -> void:
	_child.frame(held, pressed)
	sounds.append_array(_child.take_sounds())
	if _child.finished:
		var answer: Dictionary = _child.result
		var done: Callable = _child_done
		_child = null
		_child_done = Callable()
		done.call(answer)
