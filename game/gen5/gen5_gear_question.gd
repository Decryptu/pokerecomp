class_name Gen5GearQuestion
extends RefCounted
## Whether to turn the C-Gear on or off, asked on the lower screen over what to mind about it.

enum Words { ON, NOTICE, OFF, WARNING, NO_WIRELESS, YES, NO }
const TEXTS: Dictionary[StringName, int] = {Gen5Layout.FIRST: 22, Gen5Layout.SECOND: 25}
const LAYER: int = 1
const BOX := Rect2i(1, 1, 30, 4)
const NOTICE_BOX := Rect2i(1, 1, 30, 6)
const WARNING_BOX := Rect2i(1, 13, 30, 10)
const BIG_BOX := Rect2i(1, 1, 30, 10) ## Of the warning, when a script tells it on the upper screen.
const ANSWERS := Vector2i(21, 6)

var done: bool = false
var _page: Gen4Page
var _gear: Gen5Gear
var _texts: PackedStringArray
var _windows: Array[Gen5Window] = []
var _menu: Gen5Buttons
var _marks: int = 0


func _init(page: Gen4Page, state: Gen4State) -> void:
	_page = page
	_gear = Gen5Gear.new(state)
	_texts = texts_of(page.data)
	Gen5FieldMenu.cover(page)
	page.bottom.set_priority(LAYER, 0)
	_windows = [_say(page.bottom, BOX, Words.OFF if _gear.on else Words.ON), _say(page.bottom, WARNING_BOX, Words.WARNING)]
	_menu = Gen5Buttons.new(page.bottom, page.data, LAYER, [[_texts[Words.YES], 1], [_texts[Words.NO], 0]], ANSWERS, Gen5Buttons.WIDE, true)
	_menu.by_pen = true
	_menu.point(0)


static func texts_of(data: GameData) -> PackedStringArray:
	return data.gen4_text(TEXTS[Gen5Layout.family(data.id)])


func _say(on: Gen4Surface, area: Rect2i, words: Words) -> Gen5Window:
	return open_box(on, _page.data, LAYER, area, _texts[words])


static func open_box(on: Gen4Surface, data: GameData, layer: int, area: Rect2i, text: String) -> Gen5Window:
	var out: Gen5Window = Gen5Window.open(on, data, layer, area, Gen5Font.Colours.SYSTEM)
	out.dress_up(data, Gen5Window.Edge.SYSTEM)
	out.fill(Gen4Font.PAPER)
	Gen5Printer.new(out, Gen5Font.of(data), text).finish()
	return out


func step(pad: Gen4Pad) -> void:
	if _menu == null:
		_wait(pad)
		return
	var chosen: int = _menu.step(pad)
	if _menu.heard != &"":
		_page.sound(_menu.heard)
	if chosen == Gen5Buttons.NOTHING:
		return
	_menu.close()
	_menu = null
	if chosen == 1:
		_gear.on = not _gear.on
	if chosen == 1 and _gear.on:
		Gen4Talk.drop(_windows[0])
		_windows[0] = _say(_page.bottom, NOTICE_BOX, Words.NOTICE)
	else:
		done = true


func _wait(pad: Gen4Pad) -> void:
	_marks += 1
	if Gen5Layout.family(_page.data.id) == Gen5Layout.SECOND:
		_windows[0].point_down(_marks / Gen5Printer.ARROW_PACE % Gen5Printer.ARROW_PLACES)
	if pad.hit(PokeButton.A) or pad.hit(PokeButton.B) or pad.touched:
		_page.sound(&"SEQ_SE_MESSAGE")
		done = true


func close() -> void:
	if _menu != null:
		_menu.close()
	for window: Gen5Window in _windows:
		Gen4Talk.drop(window)
	_page = null
