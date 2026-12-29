class_name Gen5FieldMenu
extends RefCounted
## The menu of the X button on the lower screen (`fieldmenu.c`). [method step] tells the entry chosen, or [constant CLOSE].

const CLOSE: StringName = &"close"
const NONE: StringName = &""
const MORE: StringName = &"more" ## Not the cartridge's: what mods add, and the way HOME.
const MORE_LABEL: String = "START: MORE"
const MORE_AREA := Rect2i(1, 21, 10, 3)
const HOME_LABEL: String = "SELECT: " + Gen4StartMenu.LAUNCHER_LABEL
const HOME_AREA := Rect2i(12, 21, 13, 3)
const ARCHIVE: StringName = &"field_menu"
const NAMES: Dictionary[StringName, int] = {&"pokedex": 1, &"pokemon": 2, &"bag": 3, &"save": 5, &"options": 6, &"retire": 10}
const TEXTS: Dictionary[StringName, int] = {Gen5Layout.FIRST: 34, Gen5Layout.SECOND: 38}
const ICONS: Dictionary[StringName, Dictionary] = { ## Tiles; the bag and the Pokédex of a girl are the next.
	Gen5Layout.FIRST: {&"options": 5, &"bag": 6, &"pokemon": 8, &"save": 9, &"card": 10, &"pokedex": 11, &"cursor": 13},
	Gen5Layout.SECOND: {
		&"options": 6, &"bag": 7, &"pokemon": 9, &"save": 10, &"retire": 11, &"card": 12, &"pokedex": 13, &"cursor": 15,
	},
}
const TO_CELLS: Dictionary[StringName, Vector2i] = {Gen5Layout.FIRST: Vector2i(15, 25), Gen5Layout.SECOND: Vector2i(16, 27)} ## And to the sequences.
const PICTURES: Dictionary[StringName, Array] = {Gen5Layout.FIRST: [0, 1, 2, 3, 14], Gen5Layout.SECOND: [0, 2, 3, 4, 16]} ## In the order of [enum Picture].
enum Picture { COLOURS, SPRITE_COLOURS, PANELS, STRIP, BACK } ## The map of the strip and those of six, four and five panels follow the back's.
const MAPS: Array[int] = [4, 5, 3] ## By the panels there are, from four, after the back's.
const BLACK_2_COLOURS: int = 1
enum Layer { BAR, PANELS, NAMES, BACK }
enum Row { BAR = 3, TOUCH = 11, NAMES = 13, INFO = 14 }
const STRIP_LAYER: int = 1
const STRIP_ROW: int = 10
const FIELD_LIGHT: int = -6
const NAME_SPOTS: Array[Vector2i] = [Vector2i(6, 4), Vector2i(22, 4), Vector2i(6, 10), Vector2i(22, 10), Vector2i(6, 16), Vector2i(22, 16)]
const NAME_SIZE := Vector2i(8, 2)
const NAME_AT := Vector2i(2, 1)
const NAMES_DOWN: int = 5
const NO_NAME: String = "NoName"
const FIRST_SPOT := Vector2i(64, 44)
const PITCH := Vector2i(128, 48)
const ICON_LEFT: int = 32
const AREA := Rect2i(-56, -20, 112, 40) ## About a panel's middle.
const MOVES: Array[Array] = [ ## Up, down, left and right of each, by the panels there are, from four.
	[[0, 2, 0, 1], [1, 3, 0, 1], [0, 2, 2, 3], [1, 3, 2, 3]],
	[[0, 2, 0, 1], [1, 3, 0, 1], [0, 4, 2, 3], [1, 3, 2, 3], [2, 4, 4, 4]],
	[[0, 2, 0, 1], [1, 3, 0, 1], [0, 4, 2, 3], [1, 5, 2, 3], [2, 4, 4, 5], [3, 5, 4, 5]],
]
const WAYS: Array[int] = [PokeButton.UP, PokeButton.DOWN, PokeButton.LEFT, PokeButton.RIGHT]
const HIDDEN: int = 192
const PACE: int = 64
const PULSE: Array[Array] = [[1, Vector3i(9, 18, 31), Vector3i(17, 23, 31)], [15, Vector3i(0, 18, 25), Vector3i(31, 31, 31)]] ## Colours of the cursor's row.
const CURSOR_ROW: int = 10
const PULSE_DEGREES: int = 6 ## At each vertical blank.
const MOVED: StringName = &"SEQ_SE_SELECT1"
enum Flag { POKEMON = 2401, POKEDEX = 2402 }
enum State { ENTERING, READY, CHOSEN, LEAVING, DONE }

var at: int = 0
var by_pen: bool = true: ## No cursor is shown until the pad is used.
	set(value):
		by_pen = value
		if _cursor != null:
			_light()
var info: Gen5InfoBar
var _page: Gen4Page
var _actions: Array[StringName]
var _state: State = State.READY
var _roll: int = 0
var _bar: Gen5TouchBar
var _cursor: Gen4Sprite
var _icons: Array[Gen4Sprite] = []
var _windows: Array[Gen4Window] = []
var _footer: Array[Gen4Window] = []
var _shortcut: StringName = NONE
var _turn: int = 0


func _init(page: Gen4Page, state: Gen4State, actions: Array[StringName], from: StringName = NONE, rolls: bool = true) -> void: ## The cursor is on [param from].
	_page = page
	_actions = actions
	at = maxi(actions.find(from), 0)
	var family: StringName = Gen5Layout.family(page.data.id)
	_draw_back(family)
	_draw_entries(family, state)
	cover(_page)
	if rolls:
		_state = State.ENTERING
		_place(HIDDEN)
		page.sound(&"SEQ_SE_OPEN1")
	else:
		_place(0)


static func listed(state: Gen4State, playing_together: bool = false, in_tower: bool = false) -> Array[StringName]: ## `FieldMenu_GetMenuType`
	var out: Array[StringName] = [&"pokemon", &"pokedex", &"bag", &"card", &"save", &"options"]
	if playing_together:
		out.erase(&"save")
	elif not state.flag(Flag.POKEMON):
		out.assign(out.slice(2))
	elif not state.flag(Flag.POKEDEX):
		out.erase(&"pokedex")
	elif in_tower:
		out.erase(&"bag")
		out.append(&"retire")
	return out


func _draw_back(family: StringName) -> void:
	var screen: Gen4Surface = _page.bottom
	var files: Gen4Files = _page.files
	var members: Array = PICTURES[family]
	screen.colours.load(files, ARCHIVE, BLACK_2_COLOURS if _page.data.id == &"black2" else int(members[Picture.COLOURS]))
	screen.sprite_colours.load(files, ARCHIVE, members[Picture.SPRITE_COLOURS], 0, Row.TOUCH)
	Gen5Common.load_bar(screen, _page.data, Layer.BAR, Row.BAR)
	info = Gen5InfoBar.new(screen, files, Layer.BAR, Row.INFO)
	var panels: Gen4Layer = screen.layer(Layer.PANELS)
	panels.resize(32, 64)
	panels.load_tiles(files, ARCHIVE, members[Picture.PANELS])
	panels.load_map(files, ARCHIVE, int(members[Picture.BACK]) + _map_after())
	screen.layer(Layer.BACK).load_tiles(files, ARCHIVE, members[Picture.PANELS])
	screen.layer(Layer.BACK).load_map(files, ARCHIVE, members[Picture.BACK])
	screen.set_priority(Layer.PANELS, 3)
	screen.set_priority(Layer.NAMES, 1)
	screen.set_priority(Layer.BACK, 3)


func _map_after() -> int:
	return {4: 3, 5: 4, 6: 2}[_actions.size()]


func _draw_entries(family: StringName, state: Gen4State) -> void:
	var texts: PackedStringArray = _page.data.gen4_text(TEXTS[family])
	_bar = Gen5TouchBar.new(_page.bottom, _page.data, Row.TOUCH, {Gen5TouchBar.Round.CLOSE: Gen5TouchBar.RETURN_SPOT})
	for index: int in _actions.size():
		var action: StringName = _actions[index]
		var number: int = ICONS[family][action]
		if state.gender == 1 and action in [&"bag", &"pokedex"]:
			number += 1
		_icons.append(_sprite(family, number))
		var window: Gen4Window = _page.bottom.window(Layer.NAMES, Rect2i(NAME_SPOTS[index], NAME_SIZE), Row.NAMES)
		window.fill(0)
		window.colours(1, 2, 0)
		var player: String = state.player_name if state.player_name != "" else NO_NAME
		window.write(Gen5Font.of(_page.data), player if action == &"card" else texts[NAMES[action]], NAME_AT.x, NAME_AT.y)
		_windows.append(window)
	_draw_shortcut(MORE_AREA, MORE_LABEL)
	_draw_shortcut(HOME_AREA, HOME_LABEL)
	_cursor = _sprite(family, ICONS[family][&"cursor"], 2)


func _draw_shortcut(area: Rect2i, label: String) -> void:
	var window: Gen4Window = _page.bottom.window(Layer.BAR, area, Row.NAMES)
	window.fill(0)
	window.colours(1, 2, 0)
	window.write(Gen5Font.of(_page.data), label, 0, 5)
	_footer.append(window)


func _sprite(family: StringName, tiles: int, priority: int = 0) -> Gen4Sprite:
	var cells: Gen4Cells = Gen4Cells.open(_page.files, ARCHIVE, tiles, tiles + TO_CELLS[family].x, tiles + TO_CELLS[family].y)
	var out: Gen4Sprite = _page.bottom.sprite(cells, 0, Vector2i.ZERO, priority)
	out.speed = Gen4Sprite.SPEED
	return out


static func cover(page: Gen4Page) -> void: ## A strip under the field, which gets darker.
	var members: Array = PICTURES[Gen5Layout.family(page.data.id)]
	var layer: Gen4Layer = page.top.layer(STRIP_LAYER)
	page.top.colours.load(page.files, ARCHIVE, members[Picture.COLOURS], STRIP_ROW, 1, STRIP_ROW)
	layer.load_tiles(page.files, ARCHIVE, members[Picture.STRIP])
	layer.load_map(page.files, ARCHIVE, int(members[Picture.BACK]) + 1)
	page.top.scene_light = FIELD_LIGHT


static func uncover(page: Gen4Page) -> void: ## The field as it was.
	page.top.layer(STRIP_LAYER).clear()
	page.top.scene_light = 0


func _spot(index: int) -> Vector2i:
	return FIRST_SPOT + PITCH * Vector2i(index % 2, index / 2)


func _place(roll: int) -> void: ## All of it [param roll] rows down.
	_roll = roll
	_page.bottom.layer(Layer.PANELS).scroll.y = -roll
	for index: int in _windows.size():
		_windows[index].position = Vector2(NAME_SPOTS[index] * Nds2d.TILE + Vector2i(0, NAMES_DOWN + roll))
		_icons[index].position = Vector2(_spot(index) + Vector2i(-ICON_LEFT, roll))
	_bar.visible = roll == 0
	for window: Gen4Window in _footer:
		window.visible = roll == 0
	info.visible = roll == 0
	_page.bottom.layer(Layer.BAR).visible = roll == 0
	_light()


func _light() -> void:
	var on: bool = _roll == 0 and (not by_pen or _state == State.CHOSEN) and _shortcut == NONE
	_cursor.visible = on
	_cursor.position = Vector2(_spot(at))
	_cursor.play(int(_state == State.CHOSEN))
	for index: int in _icons.size():
		_icons[index].play(int(on and index == at))


func step(pad: Gen4Pad) -> StringName:
	info.step()
	_pulse()
	match _state:
		State.ENTERING:
			_place(maxi(_roll - PACE, 0))
			if _roll == 0:
				_state = State.READY
		State.READY:
			_hear(pad)
		State.CHOSEN:
			if _cursor.finished():
				_state = State.DONE
				return _actions[at] if _shortcut == NONE else _shortcut
		State.LEAVING:
			if _roll == HIDDEN:
				_state = State.DONE
				return CLOSE
			_place(_roll + PACE)
	return NONE


func _hear(pad: Gen4Pad) -> void:
	if not _bar.pushing():
		if pad.hit(PokeButton.B) or (pad.hit(PokeButton.X) and not pad.hit(PokeButton.START)):
			_bar.push(Gen5TouchBar.Round.CLOSE)
			return
		if _pen(pad):
			return
		_keys(pad)
	if _bar.step(pad, false) == Gen5TouchBar.Round.CLOSE:
		_state = State.LEAVING
		_page.sound(&"SEQ_SE_CLOSE1")
		_place(0)


func _pen(pad: Gen4Pad) -> bool:
	if pad.touched_in(Rect2i(MORE_AREA.position * Nds2d.TILE, MORE_AREA.size * Nds2d.TILE)):
		by_pen = true
		_choose(MORE)
		return true
	if pad.touched_in(Rect2i(HOME_AREA.position * Nds2d.TILE, HOME_AREA.size * Nds2d.TILE)):
		by_pen = true
		_choose(Gen4StartMenu.LAUNCHER)
		return true
	for index: int in _actions.size():
		if pad.touched_in(Rect2i(_spot(index) + AREA.position, AREA.size)):
			by_pen = true
			at = index
			_choose()
			return true
	return false


func _keys(pad: Gen4Pad) -> void:
	if pad.hit(PokeButton.SELECT) or pad.hit(PokeButton.START):
		by_pen = false
		_choose(Gen4StartMenu.LAUNCHER if pad.hit(PokeButton.SELECT) else MORE)
		return
	if by_pen:
		if (WAYS + [PokeButton.A, PokeButton.Y]).any(pad.hit):
			by_pen = false
			_page.sound(MOVED)
			_light()
		return
	for way: int in WAYS.size():
		if pad.again(WAYS[way]):
			_move(way)
			return
	if pad.hit(PokeButton.A):
		_choose()


func _move(way: int) -> void:
	var to: int = MOVES[_actions.size() - 4][at][way]
	if to != at:
		at = to
		_turn = 0
		_page.sound(MOVED)
		_light()


func _choose(shortcut: StringName = NONE) -> void:
	_shortcut = shortcut
	_state = State.CHOSEN
	_page.sound(&"SEQ_SE_DECIDE1")
	_light()


func _pulse() -> void:
	_turn = (_turn + PULSE_DEGREES * 2) % 360
	var share: float = (sin(deg_to_rad(_turn)) + 1.0) / 2.0
	for row: Array in PULSE:
		var bits: Vector3i = (row[1] as Vector3i) + Vector3i(Vector3((row[2] as Vector3i) - (row[1] as Vector3i)) * share)
		_page.bottom.sprite_colours.set_colour(CURSOR_ROW * Gen4Palette.ROW + int(row[0]), Gen4Palette.colour_of(bits.x | bits.y << 5 | bits.z << 10))
