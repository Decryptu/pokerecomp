class_name Gen4BattlePanelMenu
extends RefCounted

## One of [constant Gen4BattlePanelScreens.SCREENS] on the battle's bottom screen: its pictures and
## texts, the pen and the cursor over its buttons, and how one goes down. [Gen4BattlePanel] opens
## them and knows what the buttons mean.

enum Row { TEXT, CURSOR = 7, ICONS, TYPES = 11 } ## Of the sprites' colours.

const NOTHING: int = -1
const SPRITES: StringName = &"batt_obj"
const TEXT_COLOURS: Dictionary = {&"diamond": 36}
const TEXT_COLOURS_ELSEWHERE: int = 72
const TEXT_ROWS: int = 7
const SHADES: int = 1 ## The background seen through, and how much of it and of the rest, by sixteenths.
const SHADES_MIX: Dictionary = {&"diamond": Vector2i(16, 4), &"platinum": Vector2i(8, 12), &"heartgold": Vector2i(8, 12)}
const NO_SHADE: int = 0x2FF
const LOGO: int = 2
const TEXTS: int = 3 ## The background no screen uses. While the buttons slide in it holds those of the lower rows.
const TEXT_ORDER: int = 100
const HOPS: Array[int] = [-2, 1] ## How a pressed button's texts move with it.
const SLIDE_SPLIT: int = 144 ## Above it the buttons come from the side, under it from below.
const SLIDE_SIDE: Array[int] = [191, 127, 63, 0]
const SLIDE_UP: Array[int] = [30, 20, 10, 0]
const SLIDE_REST: int = 2 ## Steps after it before a press is heard.
const PULSE_COLOUR: int = 0x7E37
const PULSE_STEP: int = 0x200
const PULSE_MOST: int = 17 << 8
const TOUCHED_FROM: int = 8 ## Colours of the first row the pen changes.
const FRONTIER_ROW: int = 7

var page: Gen4Page
var surface: Gen4Surface
var screens: Gen4BattlePanelScreens
var cursor: Gen4BattleCursor
var name: StringName = &""
var at := Vector2i.ZERO ## The cursor's place in the grid.
var back: int = NOTHING ## The button B presses.
var absent: Array[int] = [] ## Buttons that are not there, which the cursor passes over.
var mute: Array[int] = [] ## Buttons that are there and answer nothing.
var _together: Array[int] = [] ## Buttons that go down with any other of them.
var _group: Array = [] ## Those the cursor stands around, whether somebody is there or not.
var _grid: Array = []
var _screen: Dictionary = {}
var _hearts: int ## The column of the texts' places.
var _parts: Array[Array] = [] ## What moves with each button.
var _down: Array[int] = [] ## The buttons going down, the pressed one first.
var _stage: int = 0
var _slide: int = NOTHING
var _from_right: bool = false
var _colours: PackedByteArray
var _touched: PackedByteArray
var _pulse := Vector2i(0, PULSE_STEP)


func _init(over: Gen4Page, frontier: bool, ground: int) -> void:
	page = over
	surface = page.bottom
	var family: StringName = Gen4Layout.family(page.data.id)
	_hearts = Gen4BattlePanelScreens.Part.TEXT_HEARTGOLD if family == &"heartgold" else Gen4BattlePanelScreens.Part.TEXT
	screens = Gen4BattlePanelScreens.new(page.files, family, frontier)
	_colours = screens.colours(ground)
	_touched = screens.touched_colours(ground)
	enter(false)


func enter(keys: bool) -> void: ## The whole screen, as for the first time or after another page had it; [param keys]: whether it was left with the buttons.
	surface.clear()
	for number: int in LOGO + 1:
		surface.layer(number).load_tiles(page.files, Gen4BattlePanelScreens.ARCHIVE, screens.tiles)
	var mix: Vector2i = SHADES_MIX[Gen4Layout.family(page.data.id)]
	surface.layer(SHADES).add_up(mix.x, mix.y)
	surface.set_priority(TEXTS, 0)
	surface.sprite_colours.load(page.files, SPRITES, TEXT_COLOURS.get(Gen4Layout.family(page.data.id), TEXT_COLOURS_ELSEWHERE), Row.TEXT, TEXT_ROWS)
	surface.sprite_colours.put(Gen4Pics.icon_colours(page.data), Row.ICONS * Gen4Palette.ROW, Gen4Palette.ROW * 3)
	Gen4TypeIcons.load_colours(surface.sprite_colours, page.data, Row.TYPES)
	cursor = Gen4BattleCursor.new(page, Row.CURSOR, 0, 5)
	cursor.shown = keys
	name = &""
	open(&"blank", [])


func open(which: StringName, texts: Array, from: Vector2i = Vector2i.ZERO) -> void: ## [param texts] by button, "" for one without; the cursor starts at [param from].
	name = which
	at = from
	_screen = Gen4BattlePanelScreens.SCREENS[which]
	_down.clear()
	_slide = NOTHING
	absent.clear()
	mute.clear()
	_together.clear()
	_grid = _screen["grid"]
	back = NOTHING if which in [&"action", &"park", &"stop"] else (_screen["buttons"] as Array).size() - 1
	_clear_parts()
	surface.colours.put(_colours)
	for number: int in LOGO + 1:
		var map: int = Gen4BattlePanelScreens.Map.LOGO if number == LOGO else int(_screen["maps"][number])
		surface.set_priority(number, _screen["priorities"][number])
		_put_map(number, map)
	for button: int in (_screen["buttons"] as Array).size():
		var row: Array = _screen["buttons"][button]
		if button < texts.size() and String(texts[button]) != "":
			write(button, texts[button], row[_hearts], row[Gen4BattlePanelScreens.Part.INKS], row[Gen4BattlePanelScreens.Part.ROW])
	_show_cursor()


func _put_map(number: int, map: int) -> void:
	var layer: Gen4Layer = surface.layer(number)
	layer.visible = map != Gen4BattlePanelScreens.Map.NONE
	if layer.visible:
		layer.put_map(screens.map(map)["entries"], int(screens.map(map)["width"]))


func _clear_parts() -> void:
	for group: Array in _parts:
		for part: Node2D in group:
			part.queue_free()
			part.get_parent().remove_child(part)
	_parts.clear()
	for button: int in (_screen["buttons"] as Array).size() + 1:
		_parts.append([])


func loose() -> int: ## The group of what belongs to no button.
	return _parts.size() - 1


func place_of(button: int) -> Vector2i: ## The middle of its text.
	return _screen["buttons"][button][_hearts]


func write(button: int, text: String, where: Vector2i, inks: Vector3i, row: int, font: int = Gen4Font.BUTTONS, centred: bool = true) -> void: ## [param where] is the middle of its left edge, or of the text itself.
	var letters: Gen4Font = Gen4Font.of(page.data, font)
	var wide: int = letters.text_width(text)
	var out: Gen4Window = surface.window(TEXTS, Rect2i(0, 0, maxi(ceili(wide / float(Nds2d.TILE)), 1), 2))
	out.palette = surface.sprite_colours
	out.row = row
	out.position = where - Vector2i(wide / 2 if centred else 0, Nds2d.TILE)
	out.fill(0)
	out.colours(inks.x, inks.y, inks.z)
	out.write(letters, text)
	_add(button, out)


func sprite(button: int, cells: Gen4Cells, sequence: int, where: Vector2i, row: int, order: int = TEXT_ORDER, priority: int = 0) -> Gen4Sprite:
	var out: Gen4Sprite = surface.sprite(cells, sequence, where, priority, order)
	out.row = row
	_add(button, out)
	return out


func _add(button: int, part: Node2D) -> void:
	_parts[button].append(part)
	part.visible = _slide == NOTHING


func spot_of(button: int) -> Vector2i: ## Its place in the grid.
	for y: int in _grid.size():
		if button in (_grid[y] as Array):
			return Vector2i((_grid[y] as Array).find(button), y)
	return Vector2i.ZERO


func pointed() -> int: ## The button the cursor stands on.
	return _grid[at.y][at.x] if not _grid.is_empty() else 0


func go_to(button: int) -> void: ## The cursor.
	at = spot_of(button)
	_show_cursor()


func hide_tiles(area: Rect2i) -> void: ## Of the buttons.
	surface.layer(0).fill(area, 0)


func hide_shades(area: Rect2i) -> void: ## Of the background seen through.
	surface.layer(SHADES).fill(area, NO_SHADE)


func join(area: Rect2i, tile: int) -> void: ## Draws a line of [param tile] between buttons.
	surface.layer(SHADES).fill(area, tile)


func swap_tiles(further: int, area: Rect2i) -> void: ## The tiles of [param area] as the screen's map has them, [param further] ones on.
	var map: Dictionary = screens.map(_screen["maps"][0])
	for y: int in range(area.position.y, area.end.y):
		for x: int in range(area.position.x, area.end.x):
			surface.layer(0).put_entry(x, y, int(map["entries"][y * int(map["width"]) + x]) + further)


func colour_row(row: int, bytes: PackedByteArray) -> void:
	surface.colours.put(bytes, row * Gen4Palette.ROW, Gen4Palette.ROW)


func own_row(row: int) -> PackedByteArray: ## The screen's colours as loaded.
	return _colours.slice(row * Gen4Palette.ROW * 4, (row + 1) * Gen4Palette.ROW * 4)


func slide_in(from_right: bool) -> void: ## `BattleSubscreen_SlideInPanel`.
	_slide = 0
	_from_right = from_right
	_show_parts(false)
	page.sound(&"SEQ_SE_DP_SLIDEIN")
	var upper: Gen4Layer = surface.layer(0)
	var lower: Gen4Layer = surface.layer(TEXTS)
	lower.put_tiles(upper.tiles)
	lower.put_map(upper.entries, upper.size.x)
	upper.shown = Rect2i(0, 0, 0, 0)
	lower.shown = Rect2i(0, 0, 0, 0)
	surface.layer(SHADES).shown = Rect2i(0, 0, 0, 0)


func _step_slide() -> void:
	if _slide < SLIDE_SIDE.size():
		var aside: int = SLIDE_SIDE[_slide] * (-1 if _from_right else 1)
		var across := Rect2i(Vector2i(maxi(-aside, 0), 0), Vector2i(Gen4Surface.SIZE.x - absi(aside), SLIDE_SPLIT))
		for number: int in [0, SHADES]:
			surface.layer(number).scroll = Vector2i(aside, 0)
			surface.layer(number).shown = across
		var lower: int = SLIDE_UP[_slide]
		surface.layer(TEXTS).scroll = Vector2i(0, -lower)
		surface.layer(TEXTS).shown = Rect2i(0, SLIDE_SPLIT + lower, Gen4Surface.SIZE.x, Gen4Surface.SIZE.y - SLIDE_SPLIT - lower)
	elif _slide == SLIDE_SIDE.size():
		_end_slide()
	_slide += 1
	if _slide > SLIDE_SIDE.size() + SLIDE_REST:
		_slide = NOTHING


func _end_slide() -> void:
	for number: int in [0, SHADES]:
		surface.layer(number).shown = Rect2i(Vector2i.ZERO, Gen4Surface.SIZE)
	surface.layer(TEXTS).clear()
	surface.layer(TEXTS).shown = Rect2i(Vector2i.ZERO, Gen4Surface.SIZE)
	surface.layer(TEXTS).scroll = Vector2i.ZERO
	_show_parts(true)


func _show_parts(shown: bool) -> void:
	for group: Array in _parts:
		for part: Node2D in group:
			part.visible = shown


func animate(hurried: bool = false) -> void: ## Each step, whatever is shown; [param hurried] while the pen speeds a text up.
	cursor.step()
	for group: Array in _parts:
		for part: Node2D in group:
			if part is Gen4Sprite:
				(part as Gen4Sprite).step()
	surface.colours.blend(1, 1, Gen4Palette.colour_of(PULSE_COLOUR), _pulse.x >> 8, _colours)
	_pulse.x += _pulse.y
	if _pulse.x >= PULSE_MOST:
		_pulse = Vector2i(PULSE_MOST - 0x200, -PULSE_STEP)
	elif _pulse.x <= 0:
		_pulse = Vector2i(0x100, PULSE_STEP)
	if _touched.is_empty():
		return
	var bytes: PackedByteArray = _touched if hurried else _colours
	surface.colours.put(bytes, TOUCHED_FROM, Gen4Palette.ROW - TOUCHED_FROM, TOUCHED_FROM)
	if _touched.size() == Gen4Palette.ROW * 4 * 2:
		surface.colours.put(bytes, FRONTIER_ROW * Gen4Palette.ROW, Gen4Palette.ROW, Gen4Palette.ROW if hurried else FRONTIER_ROW * Gen4Palette.ROW)


func step(pad: Gen4Pad) -> int: ## The button that has gone down, or [constant NOTHING].
	if _slide != NOTHING:
		_step_slide()
		return NOTHING
	if not _down.is_empty():
		return _step_press()
	var button: int = _touch(pad)
	if button != NOTHING:
		cursor.hide()
	else:
		button = _keys(pad)
	if button != NOTHING and not button in absent and not button in mute:
		press(button)
	return NOTHING


func press(button: int) -> void:
	page.sound(&"SEQ_SE_DP_DECIDE")
	_down.assign([button] + (_together.filter(func(other: int) -> bool: return other != button) if button in _together else []))
	_stage = 0


func going_down() -> bool:
	return not _down.is_empty()


func sliding() -> bool: ## Nothing can be pressed yet.
	return _slide != NOTHING


func _touch(pad: Gen4Pad) -> int:
	return (_screen["buttons"] as Array).find_custom(func(row: Array) -> bool: return pad.touched_in(row[Gen4BattlePanelScreens.Part.TOUCH]))


func _keys(pad: Gen4Pad) -> int:
	if _grid.is_empty():
		return NOTHING
	if cursor.wakes(pad):
		_show_cursor()
	elif cursor.shown and pad.hit(PokeButton.A):
		return _grid[at.y][at.x]
	elif cursor.shown and pad.hit(PokeButton.B):
		return back
	elif cursor.shown and Gen4BattleCursor.way(pad) >= 0:
		_move(Gen4BattleCursor.way(pad))
	return NOTHING


func _move(towards: int) -> void:
	var next: Vector2i = Gen4BattleCursor.across(_grid, at, towards, absent)
	if name == &"action":
		next = _across_actions(next, towards)
	if next != at:
		at = next
		page.sound(Gen4BattleCursor.SOUND)
		_show_cursor()


func _across_actions(next: Vector2i, towards: int) -> Vector2i: ## From the wide button the sides lead to the row under it, and nothing leads up from the middle.
	if at.y == 0 and towards >= 2 and not 1 in absent:
		return Vector2i(0 if towards == 2 else 2, 1)
	return at if at == Vector2i(1, 1) and towards == 0 else next


func _show_cursor() -> void:
	if _grid.is_empty():
		cursor.clear()
	elif _grid[at.y][at.x] in _together:
		_frame_group()
	else:
		cursor.frame(_touch_of(_grid[at.y][at.x]))


func _touch_of(button: int) -> Rect2i:
	return _screen["buttons"][button][Gen4BattlePanelScreens.Part.TOUCH]


func gather(buttons: Array, area: Array) -> void: ## [param buttons] go down as one, and are one for the cursor, which stands around [param area].
	_together.assign(buttons)
	_group = area
	_grid = [[buttons[0]], [(_screen["buttons"] as Array).size() - 1]]
	at = Vector2i.ZERO
	_show_cursor()


func _frame_group() -> void: ## Around both rows of targets, with a step where the lower one starts or ends elsewhere.
	var rows: Array[Rect2i] = []
	for two: Array in [[3, 1], [0, 2]]:
		var there: Array = two.filter(func(button: int) -> bool: return button in _group)
		if not there.is_empty():
			rows.append(_touch_of(there[0]).merge(_touch_of(there[-1])).grow(-Gen4BattleCursor.INSET))
	var upper: Rect2i = rows[0]
	var lower: Rect2i = rows[-1]
	var corners: Array = [upper.position, Vector2i(upper.end.x, upper.position.y), Vector2i(upper.position.x, lower.end.y), Vector2i(upper.end.x, lower.end.y)]
	if upper.end.x != lower.end.x:
		corners[3].y = upper.end.y
		cursor.put(corners, [lower.end, 3])
	elif upper.position.x != lower.position.x:
		corners[2].y = upper.end.y
		cursor.put(corners, [Vector2i(lower.position.x, lower.end.y), 2])
	else:
		cursor.put(corners)


func _step_press() -> int:
	if _stage == HOPS.size():
		var button: int = _down[0]
		_down.clear()
		return button
	for button: int in _down:
		var further: Array[int] = Gen4BattlePanelScreens.PRESSED_NO if name == &"yes_no" and button == 1 else Gen4BattlePanelScreens.PRESSED
		swap_tiles(further[_stage], _screen["buttons"][button][Gen4BattlePanelScreens.Part.TILES])
		for part: Node2D in _parts[button]:
			part.position.y += HOPS[_stage]
	_stage += 1
	return NOTHING
