class_name Gen4HeartGoldMailPage
extends Gen4MailPage
## HeartGold's letters, which are on the bottom screen and take the pen as well as the pad.

const AREAS: Array[Rect2i] = [ ## The sentences', and those of [enum Gen4MailPage.Side].
	Rect2i(24, 24, 208, 32), Rect2i(24, 64, 208, 32), Rect2i(24, 104, 208, 32), Rect2i(24, 148, 64, 24), Rect2i(160, 148, 64, 24),
]

static var _pen: bool = false ## The last of the two that was used (`MenuInputStateMgr`): nothing glows for the pen.


func _set_up() -> void:
	stage = bottom
	talk = Gen4MailTalk.new(data, stage, 0, state.options, Vector2i(24, 10))


func _button_area(button: int) -> Rect2i:
	return Rect2i(3 if button == Side.CONFIRM else 21, 20, 8, 2)


func _name_top() -> int:
	return 1


func step(pad: Gen4Pad) -> void:
	if talk.busy() and (pad.touched or not pad.pressed.is_empty()):
		_pen = pad.touched
	super(pad)


func _step_glow() -> void:
	if not _pen:
		super()


func _read(pad: Gen4Pad) -> void:
	if not pad.pressed.is_empty() or pad.touched:
		_pen = pad.pressed.is_empty()
		sound(DONE)
		_disappear(finish)


func _write(pad: Gen4Pad) -> void:
	if _pen and not pad.pressed.is_empty() and pad.touch == Gen4Pad.NO_TOUCH:
		_pen = false
	elif not _pen and pad.pressed.is_empty() and pad.touch != Gen4Pad.NO_TOUCH:
		_pen = true
		_put_out()
		_press(pad)
	elif _pen:
		_press(pad)
	else:
		_by_keys(pad)


func _press(pad: Gen4Pad) -> void:
	for area: int in AREAS.size():
		if pad.touched_in(AREAS[area]) and stage.layer(2).pixel(pad.touch) != 0:
			if area < BUTTONS_ROW:
				_choose_line(area)
			elif area == BUTTONS_ROW:
				_confirm()
			else:
				_ask_stop()
			return
