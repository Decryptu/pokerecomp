class_name Gen4SignatureQuestion
extends RefCounted

## A question at the top of the pen's screen with YES and NO under it, as the Trainer Card and the page it is
## signed on ask theirs: HeartGold's buttons for the pad as well, Sinnoh's for the pen.

const LAYER: int = 0
const BOX := Rect2i(2, 1, 27, 4)
const PEN_SOUND: StringName = &"SEQ_SE_DP_BUTTON9"

var heard: StringName = &"" ## Of the last [method step].
var asking: bool = false ## The question is written out and its answers are there.
var _data: GameData
var _surface: Gen4Surface
var _place: Vector4i
var _box: Gen4Window
var _printer: Gen4Printer
var _prompt: Gen4YesNoPrompt
var _buttons: Gen4TouchYesNo


func _init(surface: Gen4Surface, data: GameData, options: Dictionary, text: String, text_row: int, place: Vector4i) -> void: ## [param place]: the answers' corner in tiles, their first tile and their first row of colours.
	_surface = surface
	_data = data
	_place = place
	_box = surface.window(LAYER, BOX, text_row)
	_box.frame(data, Gen4Window.Frame.MESSAGE, int(options.get("frame", 0)))
	_box.fill(Gen4Font.PAPER)
	_printer = Gen4Printer.new(_box, Gen4Font.of(data, Gen4Font.MESSAGE), text)
	_printer.speed = Gen4Printer.SPEEDS[clampi(int(options.get("text_speed", 1)), 0, 2)]


func tell_at_once() -> void:
	_printer.finish()


func step(pad: Gen4Pad) -> int: ## 1 for YES and 0 for NO, once the box is gone again, or [constant Gen4List.NOTHING].
	heard = &""
	if not _printer.done:
		_printer.step(pad)
		return Gen4List.NOTHING
	if not asking:
		_show_answers()
		return Gen4List.NOTHING
	var answer: int = _prompt.step(pad) if _prompt != null else _step_buttons(pad)
	if _prompt != null:
		heard = _prompt.heard
	if answer != Gen4List.NOTHING:
		_surface.layer(LAYER).clear()
		_box.queue_free()
	return answer


func _show_answers() -> void:
	asking = true
	var corner := Vector2i(_place.x, _place.y)
	if Gen4Layout.family(_data.id) == &"heartgold":
		_prompt = Gen4YesNoPrompt.new(_surface, _data, LAYER, corner, _place.z, _place.w)
	else:
		_buttons = Gen4TouchYesNo.new(_surface, _data, LAYER, corner, _place.z, _place.w)


func _step_buttons(pad: Gen4Pad) -> int: ## A and B are for whoever has no pen.
	if pad.hit(PokeButton.A) or pad.hit(PokeButton.B):
		heard = PEN_SOUND
		return int(pad.hit(PokeButton.A))
	var answer: int = _buttons.step(pad)
	if _buttons.pressed:
		heard = PEN_SOUND
	return answer
