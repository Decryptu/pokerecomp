class_name Gen4BattleSubScreen
extends RefCounted

## What the party and the bag share while they have the battle's bottom screen (`battle_sub_menus`): buttons cut out of
## one map by how far down they are, the pen and the cursor over them, and a message box that waits to be read.

signal stepped

enum Layer { MESSAGES, TEXTS, BUTTONS, BACK }
enum Look { UP, DOWN, LOW, OFF } ## How a button is drawn.
enum Part { TOUCH, CORNER, KIND, CURSOR } ## Pixels, tiles, one of [member kinds], and the cursor's box where it is not [constant Gen4BattleCursor.INSET] inside.
enum Kind { SIZE, SHEET, LOOKS, HOPS } ## Tiles, which of [member sheets], where in it each [enum Look] is, and how what lies on the button moves.

const NOTHING: int = -1
const HOPS: Array[int] = [-4, 2, 2]
const TEXT_ROW: int = 13
const MESSAGE_ROW: int = 15
const MESSAGE_AREA := Rect2i(2, 19, 27, 4)
const NAME_INKS := Vector3i(7, 8, 9)
const PLAIN_INKS := Vector3i(1, 2, 0)
const WHITE_INKS := Vector3i(15, 14, 0)
const DECIDE: StringName = &"SEQ_SE_DP_DECIDE"
const DARK: int = -16
const FADE: int = 10

var page: Gen4Page
var data: GameData
var files: Gen4Files
var surface: Gen4Surface
var cursor: Gen4BattleCursor
var pad := Gen4Pad.new()
var kinds: Dictionary = {}
var sheets: Array[Dictionary] = []
var origin := Vector2i.ZERO ## In tiles, what the screen's corner shows of the buttons' background.
var off: Array = [] ## Buttons that show and do not answer.
var absent: Array = [] ## Buttons that are not there.
var state: Gen4State
var rise: int = 0 ## HeartGold writes on its buttons a pixel higher.
var _speed: int
var _frame: int
var _buttons: Array = []
var _neighbours: Array = []
var _parts: Array[Array] = [] ## What moves with each button, and last what moves with none.
var _down: int = NOTHING
var _stage: int = 0
var _bounces: Array[Gen4Sprite] = []
var _message: Gen4Window = null


func _init(over: Gen4Page, with: Gen4State, keys: bool) -> void: ## [param keys]: whether the buttons are what is played with.
	page = over
	state = with
	data = page.data
	files = page.files
	rise = 1 if Gen4Layout.family(data.id) == &"heartgold" else 0
	surface = page.bottom
	surface.clear()
	surface.brightness = DARK
	_speed = Gen4Printer.SPEEDS[clampi(int(state.options.get("text_speed", 1)), 0, 2)]
	_frame = int(state.options.get("frame", 0))
	surface.colours.load(files, &"font", _font_member() + 1, MESSAGE_ROW, 1)
	cursor = Gen4BattleCursor.new(page, _cursor_row(), 1, 0)
	cursor.shown = keys


func _font_member() -> int:
	return Gen4Font.TEXT_COLOURS.get(Gen4Layout.family(data.id), Gen4Font.TEXT_COLOURS_ELSEWHERE)


func _cursor_row() -> int:
	return 0


func step(given: Gen4Pad) -> void:
	pad = given
	if _down != NOTHING:
		_step_press()
	cursor.step()
	for sprite: Gen4Sprite in _bounces:
		sprite.step()
	stepped.emit()


func close() -> void:
	surface.clear()
	surface.brightness = 0


func shut() -> void: ## Dark again, and nothing more to press.
	await fade(false)
	close()


func fade(shown: bool) -> void: ## `PaletteData_StartFade` with a wait of -8.
	var goal: int = 0 if shown else DARK
	while surface.brightness != goal:
		surface.brightness = move_toward(surface.brightness, goal, FADE)
		await stepped


func show_buttons(buttons: Array, neighbours: Array, at: int) -> void: ## In place of all that was there, but for [member absent] ones; the cursor is on [param at].
	for group: Array in _parts:
		for part: Node2D in group:
			part.get_parent().remove_child(part)
			part.queue_free()
	_bounces.clear()
	_parts.clear()
	_message = null
	for button: int in buttons.size() + 1:
		_parts.append([])
	_buttons = buttons
	_neighbours = neighbours
	for button: int in buttons.size():
		if not button in absent:
			paint(button, look_of(button))
	cursor.start(at)
	_show_cursor()


func look_of(button: int) -> Look: ## While it is left alone.
	return Look.OFF if button in off else Look.UP


func row_of(_button: int) -> int: ## Its row of colours, or [constant NOTHING] for the sheet's own.
	return NOTHING


func paint(button: int, look: Look) -> void: ## `DrawButton`.
	var row: Array = _buttons[button]
	var kind: Array = kinds[row[Part.KIND]]
	var from: Vector2i = kind[Kind.LOOKS][look]
	var corner: Vector2i = origin + row[Part.CORNER]
	var sheet: Dictionary = sheets[kind[Kind.SHEET]]
	var colours: int = row_of(button)
	for y: int in kind[Kind.SIZE].y:
		for x: int in kind[Kind.SIZE].x:
			var spot: Vector2i = from + retouch(button, Vector2i(x, y))
			var entry: int = sheet["entries"][spot.y * int(sheet["width"]) + spot.x]
			surface.layer(Layer.BUTTONS).put_entry(corner.x + x, corner.y + y, entry if colours == NOTHING else entry & 0xFFF | colours << 12)


func retouch(_button: int, spot: Vector2i) -> Vector2i: ## Which tile of a button to draw at [param spot] of it.
	return spot


func loose() -> int: ## The group of what lies on no button.
	return _parts.size() - 1


func box(button: int, area: Rect2i, row: int = TEXT_ROW) -> Gen4Window: ## A see-through window that moves with [param button], [param area] in tiles.
	var out: Gen4Window = surface.window(Layer.TEXTS, area, row)
	out.fill(0)
	_parts[button].append(out)
	return out


## A line in a window of its own: [param side] -1 puts it at the left, 0 in the middle and 1 at the right of [param area].
func line(button: int, text: String, area: Rect2i, inks: Vector3i, side: int = -1, at := Vector2i.ZERO, font: int = Gen4Font.SYSTEM, row: int = TEXT_ROW) -> Gen4Window:
	var out: Gen4Window = box(button, area, row)
	print_in(out, text, inks, side, at, font)
	return out


func print_in(window: Gen4Window, text: String, inks: Vector3i, side: int = -1, at := Vector2i.ZERO, font: int = Gen4Font.SYSTEM) -> void:
	var letters: Gen4Font = Gen4Font.of(data, font)
	var spare: int = window.tiles.x * Nds2d.TILE - at.x - letters.text_width(text)
	window.colours(inks.x, inks.y, inks.z)
	window.write(letters, text, at.x + (0 if side < 0 else spare / 2 if side == 0 else spare), at.y)


func sprite(button: int, cells: Gen4Cells, sequence: int, at: Vector2i, row: int, order: int) -> Gen4Sprite:
	var out: Gen4Sprite = surface.sprite(cells, sequence, at, 1, order)
	out.row = row
	keep(button, out)
	return out


func keep(button: int, part: Node2D) -> void: ## Until the next screen, moving with [param button].
	_parts[button].append(part)


func bounce(moving: Gen4Sprite) -> void: ## Steps it for as long as the screen is up.
	moving.speed = 1.0
	_bounces.append(moving)


func choose() -> int: ## Waits for a button and for it to come back up.
	var button: int = NOTHING
	while button == NOTHING or button in off:
		await stepped
		button = _picked()
	page.sound(DECIDE)
	if not (kinds[_buttons[button][Part.KIND]][Kind.HOPS] as Array).is_empty():
		_down = button
		_step_press()
		while _down != NOTHING:
			await stepped
		await stepped
	return button


func _picked() -> int:
	var button: int = _buttons.find_custom(func(row: Array) -> bool: return pad.touched_in(row[Part.TOUCH]))
	if button != NOTHING and not button in absent:
		cursor.hide()
		return button
	if cursor.wakes(pad):
		_show_cursor()
	elif not cursor.shown:
		return NOTHING
	elif pad.hit(PokeButton.A):
		return cursor.at
	elif pad.hit(PokeButton.B):
		return _buttons.size() - 1
	elif Gen4BattleCursor.way(pad) >= 0 and cursor.walk(_neighbours, Gen4BattleCursor.way(pad), absent):
		_show_cursor()
	return NOTHING


func _show_cursor() -> void:
	var row: Array = _buttons[cursor.at]
	if row.size() > Part.CURSOR:
		cursor.frame((row[Part.CURSOR] as Rect2i).grow(Gen4BattleCursor.INSET))
	else:
		cursor.frame(row[Part.TOUCH])


func _step_press() -> void:
	paint(_down, [Look.DOWN, Look.LOW, Look.UP][_stage])
	for part: Node2D in _parts[_down]:
		part.position.y += kinds[_buttons[_down][Part.KIND]][Kind.HOPS][_stage]
	_stage += 1
	if _stage == HOPS.size():
		_down = NOTHING
		_stage = 0


func tell(text: String, stays: bool = false) -> void: ## In the message box, until it is read.
	var window: Gen4Window = message_box(MESSAGE_AREA)
	var printer := Gen4Printer.new(window, Gen4Font.of(data, Gen4Font.MESSAGE), text)
	printer.speed = _speed
	while not printer.done:
		await stepped
		printer.step(pad)
	while true:
		await stepped
		if pad.hit(PokeButton.A) or pad.hit(PokeButton.B) or pad.touched:
			break
	if not stays:
		drop_message()


func message_box(area: Rect2i) -> Gen4Window: ## There is one at a time.
	drop_message()
	_message = surface.window(Layer.MESSAGES, area, MESSAGE_ROW)
	_message.fill(Gen4Font.PAPER)
	_message.frame(data, Gen4Window.Frame.MESSAGE, _frame)
	_parts[loose()].append(_message)
	return _message


func drop_message() -> void:
	if _message != null:
		_parts[loose()].erase(_message)
		_message.get_parent().remove_child(_message)
		_message.queue_free()
		_message = null
