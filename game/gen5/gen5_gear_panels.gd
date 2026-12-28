class_name Gen5GearPanels
extends Gen5GearView
## The C-Gear of Black 2 and White 2: five panels, one within another, whose colours can be changed, and three marks that can be moved over them.

enum Look { REST, MOVABLE, HELD }
const PANELS: int = 0 ## Backgrounds.
const BUTTONS: int = 2
const GROUND: int = 3
const PRIORITIES: Dictionary[int, int] = {PANELS: 0, BUTTONS: 2, GROUND: 3}
const TILES: int = 8
const MAPS: Dictionary[int, int] = {PANELS: 9, BUTTONS: 11, GROUND: 12}
const BUTTONS_OFF: int = 10
const COLOURS: int = 4
const PANEL_COLOURS: int = 6
const GROUND_COLOURS: int = 7
const BRIGHT_COLOURS: int = 13
const SPRITE_COLOURS: int = 14
const SPRITES: Array[int] = [16, 17, 18]
const SKINS: Array[int] = [19, 29, 30]
const SPRITE_PLANE: int = 1
const ALL_ROWS: int = 0x3FFF
const LIT: int = 0x3E
const PANEL_AT: int = 0x11 ## The first of its three colours in the background,
const MARK_AT: int = 0x21 ## and of a mark on it, a row for each.
const NAME_AT: Array[int] = [4, 0x14] ## Three here and three there, as the name's and the buttons'.
const BUTTONS_AT: Array[int] = [1, 0x11]
const NAME_PANEL: int = 2
const BUTTONS_PANEL: int = 4
const PASSERS := Vector2i(0x51, 10) ## The colours of who came by last: of nobody.
const NOBODY: int = 9 * 16 + 16
const LAMP_AT := Vector2i(2 * 16 + 13, 16)
const DIGITS: Array[int] = [33, 39, 48, 54]
const DIGITS_TOP: int = 18
const PLACES: Dictionary[StringName, Array] = { ## Motion, place, order.
	&"clock": [1, Vector2i(48, 22), 2], &"battery": [5, Vector2i(208, 22), 2], &"name": [21, Vector2i(128, 10), 1], POWER: [6, Vector2i(200, 180), 1],
	&"help": [8, Vector2i(215, 163), 1], &"edit": [10, Vector2i(228, 144), 1], &"radar": [12, Vector2i(35, 160), 1], &"logo": [3, Vector2i(128, 96), 7],
}
const ALWAYS: Array[StringName] = [&"clock", &"battery", &"name", POWER]
const PRESSED: Dictionary[StringName, int] = {&"radar": 13, &"help": 9, POWER: 7}
const EDITS: int = 11
const LAMPS_AT: int = 22 ## Motions of the marks, by what is done with them.
const MOVES_AT: int = 25
const RIPPLE: int = 28
const WISHES: Array[StringName] = [&"infrared", &"wireless", &"online"]
const LAMPS: Array[Lamp] = [Lamp.INFRARED, Lamp.WIRELESS, Lamp.ONLINE] ## Of the marks.
const CIRCLES: Dictionary[StringName, Vector3i] = {
	POWER: Vector3i(200, 180, 10), &"help": Vector3i(215, 163, 10), &"edit": Vector3i(228, 144, 10), &"radar": Vector3i(35, 160, 15),
}
const LOG := Rect2i(84, 84, 88, 24)
const SKIN := Rect2i(102, 10, 52, 16)
const NEAR: int = 20 ## Of a mark.
const MIDDLE := Vector2i(128, 96)
const RINGS: Array[Vector2i] = [Vector2i(28, 36), Vector2i(44, 52), Vector2i(64, 72), Vector2i(84, 92), Vector2i(108, 116), Vector2i(136, 160)]
const APART: int = 40
const REACH: int = 32
const PLACE: int = 3 ## Bytes of one.
const FLASH := Vector2i(12, 9)
const FLASH_ROW: int = 5
const DELAY: int = 3
const FULL_SHADE: int = 16

var _own := Gen4Palette.new() ## The colours without any shade.
var _sprites_own := Gen4Palette.new()
var _panel_colours: PackedByteArray
var _ground_colours: PackedByteArray
var _places: PackedByteArray
var _cells: Gen4Cells
var _digits: Array[Gen4Sprite] = []
var _sprites: Dictionary[StringName, Gen4Sprite] = {}
var _marks: Array[Array] = [] ## Each its button and its lamp.
var _editing: bool = false
var _held: int = -1
var _pen := Vector2i.ZERO
var _from := Vector2i.ZERO


func _build() -> void:
	var files: Gen4Files = page.files
	_panel_colours = _of_gender(PANEL_COLOURS)
	_ground_colours = _of_gender(GROUND_COLOURS)
	_bright = Nds2d.palette(files.unpacked(ARCHIVE, BRIGHT_COLOURS))
	_places = Gen5Tables.of(files, &"gear_places")
	_own.load(files, ARCHIVE, COLOURS + _girl)
	_sprites_own.load(files, ARCHIVE, SPRITE_COLOURS + _girl)
	for index: int in PASSERS.y:
		_sprites_own.put(_bright, PASSERS.x + index, 1, NOBODY)
	for number: int in PRIORITIES:
		page.bottom.set_priority(number, PRIORITIES[number])
		page.bottom.layer(number).load_tiles(files, ARCHIVE, TILES)
		page.bottom.layer(number).load_map(files, ARCHIVE, BUTTONS_OFF if number == BUTTONS and not gear.on else MAPS[number])
	_cells = Gen4Cells.open(files, ARCHIVE, SPRITES[0], SPRITES[1], SPRITES[2])
	_place_sprites()
	for panel: int in Gen5Gear.PANELS:
		_paint_panel(panel)


func _of_gender(member: int) -> PackedByteArray:
	return Nds2d.palette(page.files.unpacked(ARCHIVE, member)).slice(_girl * Gen5Gear.PANEL_LOOKS * Gen4Palette.ROW * 4)


func _colours_of(panel: int) -> int: ## Where they begin.
	return int(gear.numbers("panels", [0, 0, 0, 0, 0, 0])[panel]) * Gen4Palette.ROW


func _paint_panel(panel: int) -> void:
	var from: int = _colours_of(panel)
	if panel == Gen5Gear.PANELS - 1:
		_own.put(_ground_colours, 0, Gen4Palette.ROW, from)
		return
	_own.put(_panel_colours, PANEL_AT + panel * 3, 3, from)
	for mark: int in _marks.size():
		if _panel_under(mark) == panel:
			_sprites_own.put(_panel_colours, MARK_AT + mark * Gen4Palette.ROW, 3, from + 3)
	for part: int in 2 if panel in [NAME_PANEL, BUTTONS_PANEL] else 0:
		_sprites_own.put(_panel_colours, (NAME_AT if panel == NAME_PANEL else BUTTONS_AT)[part], 3, from + 3 + part * 3)


func _place_of(number: int) -> Vector2i:
	return Vector2i(_places[number * PLACE], _places[number * PLACE + 1])


func _marks_kept() -> Array:
	return gear.numbers("marks", Gen5Gear.MARKS)


func _panel_under(mark: int) -> int:
	return _places[int(_marks_kept()[mark]) * PLACE + 2]


func _place_sprites() -> void:
	for x: int in DIGITS:
		_digits.append(page.bottom.sprite(_cells, 0, Vector2i(x, DIGITS_TOP), SPRITE_PLANE, 1))
	for name: StringName in PLACES:
		_sprites[name] = page.bottom.sprite(_cells, PLACES[name][0], PLACES[name][1], SPRITE_PLANE, PLACES[name][2])
		_sprites[name].visible = gear.on or name in ALWAYS
		_sprites[name].speed = Gen4Sprite.SPEED if name not in [&"clock", &"battery"] else 0.0
	_sprites[&"battery"].set_frame(1)
	for mark: int in WISHES.size() if gear.on else 0:
		var at: Vector2i = _place_of(int(_marks_kept()[mark]))
		_marks.append([page.bottom.sprite(_skin_cells(), mark, at, SPRITE_PLANE, 5), page.bottom.sprite(_cells, LAMPS_AT + mark, at, SPRITE_PLANE, 6)])


func _skin_cells() -> Gen4Cells:
	return Gen4Cells.open(page.files, ARCHIVE, SKINS[0] + _girl * Gen5Gear.SKINS + gear.skin, SKINS[1], SKINS[2])


func _shade() -> void:
	page.bottom.colours.put(_own.bytes)
	page.bottom.sprite_colours.put(_sprites_own.bytes)
	for row: int in Gen4Palette.ROW if shaded() > 0 else 0:
		if LIT >> row & 1:
			page.bottom.colours.blend(row * Gen4Palette.ROW, Gen4Palette.ROW, dark_colour(), shaded(), _own.bytes)
		if ALL_ROWS >> row & 1:
			page.bottom.sprite_colours.blend(row * Gen4Palette.ROW, Gen4Palette.ROW, dark_colour(), shaded(), _sprites_own.bytes)
	for name: StringName in [&"edit", &"radar"]:
		_sprites[name].playing = not _dark


func _lights_at() -> int:
	return 0x20


func _light(lamp: int, part: int) -> void:
	var mark: int = LAMPS.find(lamp as Lamp)
	var bright := Gen4Palette.new()
	bright.put(_bright)
	var at: int = LAMP_AT.x + mark * LAMP_AT.y
	page.bottom.sprite_colours.set_colour(at, between(_sprites_own.colour(at), bright.colour((LAMP_COLOURS + lamp) * Gen4Palette.ROW), part))


func _tick(time: Dictionary) -> void:
	var parts: Array[int] = [int(time["hour"]) / 10, int(time["hour"]) % 10, int(time["minute"]) / 10, int(time["minute"]) % 10]
	for digit: int in _digits.size():
		_digits[digit].set_frame(parts[digit])
	_sprites[&"clock"].play(int(time["hour"]) / 12 + 1)
	_sprites[&"clock"].set_frame(int(time["second"]) & 1)


# Touches.


func _touch(pad: Gen4Pad) -> void:
	if _held >= 0:
		_drag(pad)
	elif pad.touched:
		_press(_touched_at(pad.touch), pad.touch)


func _touched_at(at: Vector2i) -> StringName:
	for mark: int in _marks.size():
		if _within(at, Vector2i(_marks[mark][0].position), NEAR):
			return WISHES[mark]
	for name: StringName in CIRCLES:
		if _within(at, Vector2i(CIRCLES[name].x, CIRCLES[name].y), CIRCLES[name].z) and (gear.on or name == POWER):
			return name
	if not gear.on:
		return &""
	return &"log" if LOG.has_point(at) else &"skin" if SKIN.has_point(at) else &"ring" if _editing else &""


static func _within(at: Vector2i, middle: Vector2i, reach: int) -> bool:
	return (at - middle).length_squared() < reach * reach


func _press(name: StringName, at: Vector2i) -> void:
	match name:
		&"":
			pass
		&"edit":
			page.sound(TOUCHED)
			_editing = not _editing
			_sprites[&"edit"].play(EDITS if _editing else int(PLACES[&"edit"][0]))
			_look(Look.MOVABLE if _editing else Look.REST)
		&"skin":
			page.sound(TOUCHED)
			gear.skin += 1
			for mark: Array in _marks:
				mark[0].change_cells(_skin_cells())
		&"ring":
			_press_ring(at)
		_:
			_press_wish(name)


func _press_ring(at: Vector2i) -> void: ## Its panel takes the next colours.
	for ring: int in RINGS.size():
		if not _within(at, MIDDLE, RINGS[ring].y) or _within(at, MIDDLE, RINGS[ring].x):
			continue
		page.sound(TOUCHED)
		var panels: Array = gear.numbers("panels", [0, 0, 0, 0, 0, 0])
		panels[ring] = (int(panels[ring]) + 1) % Gen5Gear.PANEL_LOOKS
		_paint_panel(ring)
		_shade()
		return


func _press_wish(name: StringName) -> void:
	var mark: int = WISHES.find(name)
	if mark < 0:
		answer(name)
		return
	_from = Vector2i(_marks[mark][0].position)
	if _editing:
		_pen = _from
		_held = mark
		_look(Look.REST)
		_look(Look.HELD, mark)
	else:
		answer(name, OPENS)


func _look(how: Look, only: int = -1) -> void:
	for mark: int in _marks.size():
		if only in [-1, mark]:
			var lamp: Gen4Sprite = _marks[mark][1]
			_marks[mark][0].visible = how != Look.HELD
			lamp.play((LAMPS_AT if how == Look.REST else MOVES_AT) + mark, true)
			lamp.speed = 0.0 if how == Look.REST else Gen4Sprite.SPEED
			lamp.z_index = Gen4Surface.depth(SPRITE_PLANE, 0 if how == Look.HELD else 6)


func _drag(pad: Gen4Pad) -> void:
	if pad.touch != Gen4Pad.NO_TOUCH:
		_pen = pad.touch
		_move(_held, _pen)
		return
	var place: int = _nearest(_held, _pen)
	if place >= 0:
		_marks_kept()[_held] = place
	_move(_held, _place_of(int(_marks_kept()[_held])))
	_paint_panel(_panel_under(_held))
	_shade()
	_held = -1
	_look(Look.MOVABLE)


func _move(mark: int, to: Vector2i) -> void:
	for sprite: Gen4Sprite in _marks[mark]:
		sprite.position = to


func _nearest(mark: int, at: Vector2i) -> int: ## The place to drop it on, or -1.
	var best: int = -1
	var least: float = INF
	for place: int in _places.size() / PLACE:
		var there: Vector2i = _place_of(place)
		var free: bool = range(_marks.size()).all(func(other: int) -> bool: return other == mark or there.distance_squared_to(_marks[other][0].position) > APART * APART)
		if free and Vector2(there).distance_to(at) < least:
			least = Vector2(there).distance_to(at)
			best = place
	return best if least <= REACH else -1


func _show_touch(what: StringName) -> void:
	if what == &"log":
		for step: int in FLASH.x:
			page.bottom.sprite_colours.blend(FLASH_ROW * Gen4Palette.ROW, Gen4Palette.ROW, Color.BLACK, step / 2 % 2 * FLASH.y, _sprites_own.bytes)
			await _clock.stepped
		return
	var mark: int = WISHES.find(what)
	var shown: Gen4Sprite = page.bottom.sprite(_cells, RIPPLE + mark, _from, SPRITE_PLANE, 3) if mark >= 0 else _sprites[what]
	if mark < 0:
		shown.play(PRESSED[what], true)
	shown.speed = Gen4Sprite.SPEED
	await _clock.until(shown.finished)
	if mark >= 0:
		Gen4Talk.drop(shown)


# How it starts.


func _open() -> void:
	_show(false)
	for panel: int in BUTTONS_PANEL + 1:
		_fade_panel(panel, FULL_SHADE)
	await _clock.until(seen)
	await _run_panels(func(step: int, panel: int) -> int: return step - panel * DELAY, true)
	_tick(now.call())
	comes = true
	await _run_panels(func(step: int, panel: int) -> int: return step - (BUTTONS_PANEL - panel) * DELAY, false)
	_show(true)
	_shade()
	starts = false


func _show(on: bool) -> void:
	for sprite: Gen4Sprite in _digits + _sprites.values():
		sprite.visible = on
	for mark: Array in _marks:
		mark[0].visible = on
		mark[1].visible = on


func _run_panels(since: Callable, goes: bool) -> void: ## One after another they come out of the dark, and go back there if they are to.
	for step: int in BUTTONS_PANEL * DELAY + (2 if goes else 1) * FULL_SHADE / 2 + 1:
		for panel: int in BUTTONS_PANEL + 1:
			var gone: int = since.call(step, panel)
			if gone >= 0:
				_fade_panel(panel, clampi(absi(FULL_SHADE - gone * 2) if goes else FULL_SHADE - gone * 2, 0, FULL_SHADE))
			if not goes and gone * 2 == FULL_SHADE:
				_show_panel(panel)
		await _clock.stepped


func _show_panel(panel: int) -> void:
	for mark: int in _marks.size():
		if _panel_under(mark) == panel:
			_marks[mark][0].visible = true
			_marks[mark][1].visible = true
	if panel == 0:
		_sprites[&"logo"].visible = true
	elif panel == NAME_PANEL:
		_sprites[&"name"].visible = true
	elif panel == BUTTONS_PANEL:
		for sprite: Gen4Sprite in _digits + [_sprites[&"clock"], _sprites[&"battery"], _sprites[POWER], _sprites[&"help"], _sprites[&"edit"], _sprites[&"radar"]]:
			sprite.visible = true


func _fade_panel(panel: int, level: int) -> void:
	page.bottom.colours.blend(PANEL_AT + panel * 3, 3, dark_colour(), level, _own.bytes)
	for at: int in NAME_AT if panel == NAME_PANEL else BUTTONS_AT if panel == BUTTONS_PANEL else ([] as Array[int]):
		page.bottom.sprite_colours.blend(at, 3, dark_colour(), level, _sprites_own.bytes)
	for mark: int in _marks.size():
		if _panel_under(mark) == panel:
			page.bottom.sprite_colours.blend(MARK_AT + mark * Gen4Palette.ROW, 3, dark_colour(), level, _sprites_own.bytes)
