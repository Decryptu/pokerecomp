class_name Gen5TagLog
extends Gen5LogView
## The sequels' Tag Log (`beacon_view.c`), which nobody who passes by ever fills here: it leads to the Pass Powers.

const ARCHIVE: StringName = &"beacon"
const TEXTS: int = 11
enum Line { LISTED, TOTAL }
const BUTTONS: Dictionary[StringName, Vector2i] = { ## In the order of their motions, three each after the first.
	&"powers": Vector2i(132, 172), &"greeting": Vector2i(164, 172), &"thanks": Vector2i(196, 172), &"back": Vector2i(228, 172),
}
const SCROLL: Dictionary[int, Vector2i] = {16: Vector2i(232, 24), 20: Vector2i(232, 144), 27: Vector2i(232, 44)} ## With nothing to scroll to.
const COUNT_PLATE: int = 26
const COUNT_AT := Rect2i(8, 152, 6, 2)
const COUNT_INKS := Vector2i(4, 5)
const TOTAL := Rect2i(1, 21, 15, 3)
const TOTAL_INKS := Vector2i(15, 2)


func _draw() -> void:
	var texts: PackedStringArray = _page.data.gen4_text(TEXTS)
	_load(ARCHIVE, 19)
	for name: StringName in BUTTONS:
		_add_button(name, BUTTONS[name], 1 + _buttons.size() * Look.size())
	for motion: int in SCROLL:
		_page.bottom.sprite(_cells, motion, SCROLL[motion], Layer.BACK, 2)
	_page.bottom.sprite(_cells, COUNT_PLATE, Vector2i(0, COUNT_AT.position.y), Layer.BACK, 2)
	var listed: Array = [[Gen4Text.filled(texts[Line.LISTED], {0: "0".lpad(2)}), 0, 0]]
	var count: Gen4Cells = Gen5Common.text_cells(Gen5Font.of(_page.data), COUNT_AT.size, listed, COUNT_INKS)
	_page.bottom.sprite(count, 0, COUNT_AT.position + COUNT_AT.size * Nds2d.TILE / 2, Layer.BACK, 0).row = WORDS_ROW
	var total: Gen4Window = _page.bottom.window(Layer.MENU, TOTAL, FONT_ROW)
	total.colours(TOTAL_INKS.x, TOTAL_INKS.y, 0)
	total.fill(0)
	total.write(Gen5Font.of(_page.data), Gen4Text.filled(texts[Line.TOTAL], {0: "0"}), 0, 4)


func _can(name: StringName) -> bool:
	return name == &"back" or name == &"powers" and not Gen5PassPowers.held(_field.state).is_empty()


func _go_on(pad: Gen4Pad) -> void:
	var name: StringName = _touched_by(pad)
	if name != &"":
		_press(name, &"SEQ_SE_CANCEL1" if name == &"back" else PRESSED)
