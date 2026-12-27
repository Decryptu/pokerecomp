class_name Gen5MailboxPage
extends Gen4HeartGoldMailboxPage
## The PC's mailbox of Generation 5. Its result has `closed` when it was left with X.

const SOUNDS: Dictionary[StringName, StringName] = {MOVED: &"SEQ_SE_SELECT1", CHOSEN: &"SEQ_SE_DECIDE1"}
const QUESTION := Vector2i(21, 8)
const CHOICES := Vector2i(20, 12)
const CHOICE_WIDTH: int = 12
const YES: int = 15
const READER_LEAVES := Rect2i(230, 160, 26, 32)
const BUTTONS: Dictionary[Gen4HeartGoldMailboxView.Part, Gen5TouchBar.Round] = {
	Gen4HeartGoldMailboxView.Part.BACK: Gen5TouchBar.Round.LEFT, Gen4HeartGoldMailboxView.Part.ON: Gen5TouchBar.Round.RIGHT,
	Gen4HeartGoldMailboxView.Part.CANCEL: Gen5TouchBar.Round.RETURN,
}

var bar: Gen5TouchBar


func _make() -> void:
	var shown := Gen5MailboxView.new(data, state, top, bottom)
	view = shown
	bar = shown.bar
	pace = 2
	_talk = Gen5MailTalk.new(data, bottom, MENU_LAYER, state.options, QUESTION, view.texts.slice(YES, YES + 2))


func sound(id: Variant) -> void:
	super(SOUNDS.get(StringName(id), id) if id is StringName else id)


func step(pad: Gen4Pad) -> void:
	top.step_sprites()
	super(pad)


func _blink_part(part: Gen4HeartGoldMailboxView.Part, then: Callable, _heard: StringName = CHOSEN) -> void:
	_push(BUTTONS[part], then)


func _push(button: Gen5TouchBar.Round, then: Callable) -> void:
	bar.push(button)
	sound(bar.heard)
	_doing = func(pad: Gen4Pad) -> void:
		if bar.step(pad) != Gen5TouchBar.Round.NONE:
			then.call()


func _hear_bar(pad: Gen4Pad) -> bool:
	if bar.touched(pad, Gen5TouchBar.Round.LEFT) or bar.touched(pad, Gen5TouchBar.Round.RIGHT):
		_turn(int(bar.touched(pad, Gen5TouchBar.Round.RIGHT)))
	elif bar.touched(pad, Gen5TouchBar.Round.CLOSE) or pad.hit(PokeButton.X):
		_push(Gen5TouchBar.Round.CLOSE, leave.bind({"closed": true}))
	elif bar.touched(pad, Gen5TouchBar.Round.RETURN):
		_choose(CANCEL)
	else:
		return false
	return true


func _move(pad: Gen4Pad) -> void:
	if not pad.hit(PokeButton.DOWN) or at + 2 < CANCEL:
		super(pad)


func _make_menu() -> RefCounted:
	var rows: Array = []
	for index: int in _choices.size():
		rows.append([view.texts[Gen4HeartGoldMailboxView.Text.READ + _choices[index]], index, Gen5Buttons.INK, _choices[index] == Choice.CANCEL])
	return Gen5Buttons.new(bottom, data, MENU_LAYER, rows, CHOICES, CHOICE_WIDTH, true)


func _leaves() -> Rect2i:
	return READER_LEAVES


func _party(how: Dictionary) -> Gen4Page:
	return Gen5PartyPage.new(data, state, party_how.merged({"mode": Gen4PartyPage.Mode.GIVE}, true).merged(how, true))


func _write(_paper: int, _mon: int, fits: bool) -> void:
	_return_unwritten(fits)
