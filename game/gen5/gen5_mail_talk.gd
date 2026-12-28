class_name Gen5MailTalk
extends Gen4MailTalk
## The same box and question in the looks of Generation 5.

signal asked ## The text is out, and the answers come.

var box := Rect2i(2, 1, 27, 4)
var answers: PackedStringArray ## YES and NO.
var _buttons: Gen5Buttons


func _init(data: GameData, surface: Gen4Surface, layer: int, options: Dictionary, question: Vector2i, names: PackedStringArray) -> void:
	super(data, surface, layer, options, question)
	answers = names
	_pen = true
	wide = 10


func _open_box() -> Gen4Window:
	var out: Gen5Window = Gen5Window.open(_surface, _data, _layer, box)
	out.dress_up(_data, Gen5Window.Edge.SYSTEM)
	return out


func _print(text: String) -> Gen4Printer:
	var out := Gen5Printer.new(_box, Gen5Font.of(_data), text, home)
	out.speed = clampi(int(_options.get("text_speed", 1)), 0, Gen5Printer.FAST)
	out.ticks = 2
	return out


func _hear(pad: Gen4Pad) -> void:
	if _buttons == null:
		_buttons = Gen5Buttons.new(_surface, _data, _layer, [[answers[0], 1], [answers[1], 0]], _question, wide, true)
		asked.emit()
		return
	var answer: int = _buttons.step(pad)
	heard = _buttons.heard
	if answer != Gen4List.NOTHING:
		_finish([answer == 1])


func _close_question() -> void:
	if _buttons != null:
		_buttons.close()
	_buttons = null
