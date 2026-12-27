class_name Gen4SequencePage
extends Gen4Page

## A page that happens in one long sequence, [method _live], which waits for the pen, the buttons and
## all that moves by awaiting [member clock]. It begins on the first step.

var pad := Gen4Pad.new() ## This step's.
var clock := Gen4StorageClock.new()
var _begun: bool = false
var _answer: Variant = null


func step(buttons: Gen4Pad) -> void:
	pad = buttons
	if not _begun:
		_begun = true
		_live()
	clock.step()


func close() -> void:
	clock.stop()
	super()


func _live() -> void:
	pass


func _still() -> bool:
	return not fading()


func visit(page: Gen4Page) -> Dictionary: ## Its answer, once it closed; the screens are dark still.
	_answer = null
	open(page, func(told: Dictionary) -> void: _answer = told)
	await clock.until(func() -> bool: return _answer != null)
	return _answer
