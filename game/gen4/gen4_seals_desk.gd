class_name Gen4SealsDesk
extends RefCounted

## Where a capsule is decorated: a page of the case's seals beside it, and the buttons under them
## (`CapsuleManager_HandleSpritePress`). The page over it plays what [method step] answers.

enum { NOTHING, THROW, CONFIRM, CANCEL }
enum Knob { UP, DOWN, THROW, CONFIRM, CANCEL }
const SLOTS: int = 8 ## Of a page, two in each row.
const MOST_PAGES: int = 10
const SLOT_AT := Vector2i(19, 22)
const SLOT_AREA := Rect2i(8, 16, 16, 16)
const SLOTS_APART := Vector2i(56, 24)
const COUNT_AREA := Rect2i(3, 2, 4, 2)
const COUNTS_APART := Vector2i(7, 3)
const COUNT_X: int = 7
const DIGITS: int = 3
const NO_COUNT: int = 14
const BUTTONS: Array[Vector2i] = [Vector2i(27, 124), Vector2i(67, 124), Vector2i(32, 171), Vector2i(104, 171), Vector2i(192, 171)]
const HALVES: Array[Vector2i] = [Vector2i(13, 10), Vector2i(13, 10), Vector2i(16, 12), Vector2i(28, 12), Vector2i(28, 12)]
const BUTTON_ROWS: Array[int] = [1, 1, 1, 0, 0]
const FURTHEST: int = 50
const LABELS: Dictionary[int, int] = {Knob.CONFIRM: 5, Knob.CANCEL: 6} ## Entries.
const LABEL_SIZE := Vector2i(10, 2)
const LABEL_Y: int = 165
const DIAMOND_LABELS: Dictionary[int, int] = {Knob.CONFIRM: 78, Knob.CANCEL: 172} ## Not centred there.
const LABEL_INK := Vector3i(15, 13, 2)
const ARROWS: Array = [[Vector2i(136, 16), true, false], [Vector2i(136, 128), true, true], [Vector2i(240, 16), false, false], [Vector2i(240, 128), false, true]]
const ARROW_ROW: int = 2
const ARROW_ORDER: int = 40
const SINK: Dictionary[int, int] = {3: -1, 6: 2} ## How a label moves so many steps into a press.
const REFUSED: StringName = &"SEQ_SE_DP_CUSTOM06"
const PICKED: StringName = &"SEQ_SE_DP_BOX02"
const PUT: StringName = &"SEQ_SE_DP_BOX01"

var told := Callable() ## Given the text to show, or "".
var held: int = -1 ## The place of the seal under the pen.
var _page: Gen4Page
var _state: Gen4State
var _view: Gen4SealsView
var _number: int = 0
var _pages: int = 1
var _kinds: Array = [] ## Of the pages.
var _listed: Array[Gen4Sprite] = []
var _counts: Array[Gen4Window] = []
var _buttons: Array[Gen4Sprite] = []
var _labels: Dictionary[int, Gen4Window] = {}
var _arrows: Array[Gen4Sprite] = []
var _under_pen: int = -1 ## A button.
var _sinking: Dictionary[int, int] = {}


func _init(page: Gen4Page, state: Gen4State, view: Gen4SealsView, texts: PackedStringArray) -> void:
	_page = page
	_state = state
	_view = view
	begin()
	for button: int in BUTTONS.size():
		_buttons.append(page.bottom.sprite(view.open_cells(view.members["buttons"][button]), 0, BUTTONS[button], 1, FURTHEST))
		_buttons[button].row = BUTTON_ROWS[button]
	for button: int in LABELS:
		_labels[button] = _label(texts[LABELS[button]], BUTTONS[button].x)
		if _is_diamond():
			_labels[button].position.x = DIAMOND_LABELS[button]
	for arrow: Array in ARROWS:
		_arrows.append(page.bottom.sprite(view.open_cells(view.members["arrows"]), 0, arrow[0], 1, ARROW_ORDER))
		_arrows[-1].row = ARROW_ROW
		_arrows[-1].flip_x = arrow[1]
		_arrows[-1].flip_y = arrow[2]
		_arrows[-1].speed = Gen4SealsView.PACE
	show(false)


func begin() -> void: ## As the menu opens.
	_number = 0
	_pages = clampi(ceili(Gen4Seals.kinds(_state).size() / float(SLOTS)), 1, MOST_PAGES)


func _is_diamond() -> bool:
	return Gen4Layout.family(_page.data.id) == &"diamond"


func _label(text: String, middle: int) -> Gen4Window:
	var font: Gen4Font = Gen4Font.of(_page.data, Gen4Font.SUBSCREEN)
	var out: Gen4Window = _page.bottom.window(0, Rect2i(Vector2i.ZERO, LABEL_SIZE), Gen4SealsView.TEXT_ROW)
	out.position = Vector2(middle - font.text_width(text) / 2, LABEL_Y)
	out.colours(LABEL_INK.x, LABEL_INK.y, LABEL_INK.z)
	out.fill(0)
	out.write(font, text)
	return out


func open(capsule: Array) -> void: ## The case as it is now is what the pages list from here on.
	_kinds = Gen4Seals.kinds_with(_state, capsule) if _is_diamond() else Gen4Seals.kinds(_state)
	for slot: int in SLOTS:
		var area: Rect2i = COUNT_AREA
		area.position += COUNTS_APART * Vector2i(slot % 2, slot / 2)
		_counts.append(_page.bottom.window(Gen4SealsView.COUNTS, area, Gen4SealsView.COUNT_ROW))
		_counts[slot].colours(1, 2, 0)
	_turn_to(_number)
	show(false)


func show(on: bool) -> void:
	for part: CanvasItem in _listed + _buttons + _arrows + _labels.values():
		part.visible = on
	_page.bottom.layer(Gen4SealsView.COUNTS).visible = on
	for button: Gen4Sprite in _buttons:
		button.set_frame(0)


func close() -> void:
	show(false)
	for part: Node in _listed + _counts:
		part.queue_free()
	_listed.clear()
	_counts.clear()


func _kind(slot: int) -> int:
	var at: int = _number * SLOTS + slot
	return _kinds[at] if at < _kinds.size() else 0


func _turn_to(number: int) -> void:
	_number = number
	for sprite: Gen4Sprite in _listed:
		sprite.queue_free()
	_listed.clear()
	for slot: int in SLOTS:
		_listed.append(_view.seal(_kind(slot), "listed", SLOT_AT + SLOTS_APART * Vector2i(slot % 2, slot / 2), FURTHEST))
	count_all()


func count_all() -> void:
	for slot: int in SLOTS:
		_count(slot, Gen4Font.SYSTEM)


func _count(slot: int, letters: int) -> void:
	_counts[slot].fill(0 if _kind(slot) != 0 else NO_COUNT)
	if _kind(slot) != 0:
		var font: Gen4Font = Gen4Font.of(_page.data, letters)
		_counts[slot].write_right(font, str(Gen4Seals.in_case(_state, _kind(slot))), COUNT_X + DIGITS * font.width("0"))


func step(pad: Gen4Pad) -> int:
	_sink()
	if held >= 0:
		_drag(pad)
		return NOTHING
	_light(pad)
	if not pad.touched:
		return NOTHING
	for slot: int in SLOTS:
		if Rect2i(SLOT_AREA.position + SLOTS_APART * Vector2i(slot % 2, slot / 2), SLOT_AREA.size).has_point(pad.touch):
			_take(slot, pad.touch)
			return NOTHING
	if _under_pen >= 0:
		return press(_under_pen)
	held = _view.worn.grab(pad.touch)
	if held >= 0:
		_page.sound(PICKED)
		_drag(pad)
	return NOTHING


func _light(pad: Gen4Pad) -> void: ## `CapsuleManager_SetUIAnimationFromTouch`
	if pad.touched:
		_under_pen = range(BUTTONS.size()).find_custom(func(button: int) -> bool: return _area(button).has_point(pad.touch))
	elif _under_pen >= 0:
		_buttons[_under_pen].set_frame(2 if _area(_under_pen).has_point(pad.touch) else 0)
		if pad.touch == Gen4Pad.NO_TOUCH:
			_under_pen = -1


static func _area(button: int) -> Rect2i:
	return Rect2i(BUTTONS[button] - HALVES[button], HALVES[button] * 2)


func press(button: int) -> int: ## What it asks for, which the page sounds.
	_buttons[button].set_frame(1)
	if button == Knob.UP or button == Knob.DOWN:
		_page.sound(&"SEQ_SE_DP_CUSTOM02")
		_turn_to(posmod(_number + (1 if button == Knob.DOWN else -1), _pages))
		return NOTHING
	_sinking[button] = 0
	_lower(button, -1)
	return button - Knob.THROW + THROW


func _sink() -> void:
	for button: int in _sinking.keys():
		_sinking[button] += 1
		if SINK.has(_sinking[button]):
			_lower(button, SINK[_sinking[button]])
			_buttons[button].set_frame(2 if SINK[_sinking[button]] < 0 else 0)
		if _sinking[button] == SINK.keys()[-1]:
			_sinking.erase(button)


func _lower(button: int, by: int) -> void:
	if _labels.has(button):
		_labels[button].position.y += by


func settle() -> void: ## What a step does while nothing is asked of the player.
	_sink()


func _take(slot: int, at: Vector2i) -> void:
	var kind: int = _kind(slot)
	if _view.worn.free_place() < 0:
		_page.sound(REFUSED)
		told.call(Gen4SealsPage.Entry.NO_ROOM)
	elif kind != 0 and Gen4Seals.give(_state, kind, -1):
		held = _view.worn.take(kind, at)
		_count(slot, Gen4Font.MESSAGE)
		_page.sound(PICKED)
		_name()
	elif kind != 0:
		_page.sound(REFUSED)
		told.call(Gen4SealsPage.Entry.NONE_LEFT)


func _name() -> void:
	told.call(Gen4Seals.title(_page.data, _view.worn.kinds[held]))


func _drag(pad: Gen4Pad) -> void:
	if pad.touch != Gen4Pad.NO_TOUCH:
		_name()
		_view.worn.move(held, pad.touch)
		return
	if not _view.worn.holds(held):
		Gen4Seals.put_back(_state, _view.worn.kinds[held])
		_view.worn.drop(held)
		count_all()
	_page.sound(PUT)
	held = -1
	told.call("")
