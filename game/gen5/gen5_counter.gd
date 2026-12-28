class_name Gen5Counter
extends Gen4MartFlow

## Choosing from a [Gen5CounterView] over the field and talking about what was chosen: for [Gen5Mart] and [Gen5AvenueCounter].

var answer: Variant = null ## For the script that waits.
var _field: Gen5Field
var _shown: Gen5CounterView
var _printer: Gen5Printer
var _answers: Gen5List


func _browse(pad: Gen4Pad) -> void:
	var chosen: int = _shown.list.step(pad)
	if _shown.list.moved:
		page.sound(&"SEQ_SE_SELECT1")
		_shown.point()
	if chosen == Gen4List.NOTHING:
		return
	page.sound(&"SEQ_SE_CANCEL1" if pad.hit(PokeButton.B) else &"SEQ_SE_DECIDE1")
	if chosen == Gen4List.CANCEL:
		_leave()
	else:
		_ask_for(chosen)


func _leave() -> void:
	pass


func _ask_for(_row: int) -> void:
	pass


func _tell(text: String, then: Callable) -> void:
	_printer = _shown.tell(text, _field.state.options)
	_doing = _print.bind(then)


func _print(pad: Gen4Pad, then: Callable) -> void:
	_printer.step(pad)
	if _printer.pressed:
		page.sound(&"SEQ_SE_MESSAGE")
	if _printer.done:
		then.call()


func _back_to_goods() -> void:
	_shown.close_message()
	_shown.close_amount()
	_shown.refresh()
	_doing = _browse


func _await_answer(yes: Callable) -> void: ## Otherwise the list comes back.
	_answers = _shown.answers()
	_doing = _decide.bind(yes)


func _decide(pad: Gen4Pad, yes: Callable) -> void:
	var chosen: int = _answers.step(pad)
	if _answers.moved:
		page.sound(&"SEQ_SE_SELECT1")
	if chosen == Gen4List.NOTHING:
		return
	page.sound(&"SEQ_SE_CANCEL1" if pad.hit(PokeButton.B) else &"SEQ_SE_DECIDE1")
	drop(_answers.window)
	_answers = null
	if chosen != 0:
		_back_to_goods()
		return
	_shown.close_amount()
	yes.call()


func close() -> void:
	if _shown != null:
		_shown.close()
	_shown = null
	_field = null
