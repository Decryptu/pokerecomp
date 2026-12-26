class_name Gen4FieldFlow
extends RefCounted
## Something a script opens over the field with windows of its own, which has the pad until it is [member done].
## The page calls [method step] and then [method close].

const LAYER: int = 3
const HEARD: StringName = &"SEQ_SE_DP_SELECT"

var page: Gen4Page
var state: Gen4State
var done: bool = false
var _doing := Callable() ## Given the pad on every step.
var _talk: Gen4Talk ## Its own: the page's hears no button meanwhile.
var _texts: PackedStringArray
var _font: Gen4Font


func _init(over: Gen4Page, game_state: Gen4State, texts: PackedStringArray) -> void:
	page = over
	state = game_state
	_texts = texts
	_font = Gen4Font.of(page.data)
	_talk = Gen4Talk.new(page, state.options)


func step(pad: Gen4Pad) -> void:
	if _talk.printing():
		_talk.step(pad)
	elif not done and not page.fading() and _doing.is_valid():
		_doing.call(pad)


func close() -> void:
	_talk.close()


func _say(text: String, then: Callable) -> void: ## [param then] goes on without a press.
	_talk.say(text)
	_doing = func(_pad: Gen4Pad) -> void: then.call()


func _tell(text: String, then: Callable) -> void: ## Until A or B.
	_talk.say(text)
	_doing = func(pad: Gen4Pad) -> void:
		if Gen4MartFlow.pressed(pad):
			then.call()


func _ask(corner: Vector2i, wide: int, then: Callable) -> void: ## [param then] is told whether it was YES.
	_talk.yes_no(corner, wide)
	_doing = func(pad: Gen4Pad) -> void:
		_talk.step(pad)
		if _talk.answer != Gen4List.NOTHING:
			then.call(_talk.answer == 1)


func _box(area: Rect2i) -> Gen4Window: ## In the system frame.
	var out: Gen4Window = page.text_window(page.top, LAYER, area)
	out.frame(page.data, Gen4Window.Frame.SYSTEM)
	out.fill(Gen4Font.PAPER)
	return out
