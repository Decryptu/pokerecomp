class_name Gen5LinkPage
extends Gen5StoryPage
## The sequels' Unova Link (`key_system.c`), but for what needs a second console: the Key System's menu and its settings.

const ARCHIVE: StringName = &"key_system"
const BANK: int = 67
const SONG: StringName = &"SEQ_BGM_DATA_CONV"
enum Member { BACK_COLOURS = 0, SPRITE_COLOURS = 2, BACK_TILES, SPRITES = 5, BACK_MAP, MAP, HELD_MAP, CELLS = 13, MOTIONS }
enum Layer { TALK = 0, LIST, PICTURE, BACK }
enum Text {
	KEY_SYSTEM = 1, SEND, SETTINGS, DIFFICULTY = 5, CITY, BACK, EASY, NORMAL, CHALLENGE, BLACK_CITY, WHITE_FOREST, HELD, EASY_KEY, CHALLENGE_KEY, TOWER_KEY,
	TREEHOLLOW_KEY, SEND_HELP, LAUNCHING = 21, DIFFICULTY_HELP, CITY_HELP = 25, BACK_HELP = 27, LOCKED = 61, YES = 65, NO, LAUNCH = 67, THERE,
	CHAMBER_HELP = 94, LOCKED_CHAMBER = 97, CHAMBER = 99, ROCK_PEAK, IRON, ICEBERG, IRON_KEY = 105, ICEBERG_KEY, NOBODY = 111, DIFFICULTY_SET, CITY_SET = 115,
	CHAMBER_SET = 117,
}
enum Motion { SIGNAL_LOW = 0, SIGNAL_HIGH, CONSOLE_LOW, CONSOLE_HIGH, CHECK = 6, LOCK, KEY, TURN, PLATE, GLOW, OPEN }
const TITLE := Rect2i(0, 1, 14, 2)
const ABOUT := Rect2i(2, 2, 28, 20)
const TALK := Rect2i(1, 19, 30, 4)
const CHOICE := Rect2i(21, 13, 10, 4)
const HELD := Rect2i(1, 1, 18, 2)
const HELD_LINE: int = 3
const INKS := Vector3i(1, 2, 15)
const BROWN: int = 1 ## The Key System's of the backdrop's colours.
const DRIFT: float = 0.4 ## Dots a step.
const LEAST: int = 90 ## Steps looked for another console.
const CONSOLES: Dictionary[Motion, Vector2i] = {
	Motion.SIGNAL_LOW: Vector2i(128, 113), Motion.SIGNAL_HIGH: Vector2i(128, 77), Motion.CONSOLE_LOW: Vector2i(57, 154), Motion.CONSOLE_HIGH: Vector2i(200, 38),
}
const KEYS: Dictionary[StringName, Array] = { ## By [enum Gen5Keys.Kind].
	RomRegistry.BLACK2: [Text.EASY_KEY, Text.CHALLENGE_KEY, Text.TREEHOLLOW_KEY, Text.IRON_KEY, Text.ICEBERG_KEY],
	RomRegistry.WHITE2: [Text.EASY_KEY, Text.CHALLENGE_KEY, Text.TOWER_KEY, Text.IRON_KEY, Text.ICEBERG_KEY],
}

var state: Gen4State
var _texts: PackedStringArray
var _cells: Gen4Cells
var _title: Gen5Window
var _drift: float = 0.0
var _zone: int
var _parent: int


## The [param zone] that the player is in and its header's [param parent]: from the city, it stays as it is.
func _init(game_data: GameData, game_state: Gen4State, zone: int = 0, parent: int = 0) -> void:
	super(game_data)
	state = game_state
	_zone = zone
	_parent = parent
	_texts = data.gen4_text(BANK)
	for surface: Gen4Surface in [top, bottom]:
		surface.colours.load(files, ARCHIVE, Member.BACK_COLOURS, 0, 1, BROWN)
		surface.set_priority(Layer.PICTURE, 1)
		surface.set_priority(Layer.LIST, 2)
		paint(surface, Layer.BACK, ARCHIVE, Member.BACK_TILES, Member.BACK_MAP)
	paint(top, Layer.PICTURE, ARCHIVE, Member.BACK_TILES, Member.MAP, 1)
	top.sprite_colours.load(files, ARCHIVE, Member.SPRITE_COLOURS)
	_cells = _open_cells()
	_title = Gen5Window.open(top, data, Layer.TALK, TITLE)
	_title.colours(INKS.x, INKS.y, 0)
	_title.write_centred(Gen5Font.of(data), _texts[Text.KEY_SYSTEM])


func _open_cells() -> Gen4Cells:
	return Gen4Cells.open(files, ARCHIVE, Member.SPRITES, Member.CELLS, Member.MOTIONS)


func step(now: Gen4Pad) -> void:
	super(now)
	_drift -= DRIFT
	for surface: Gen4Surface in [top, bottom]:
		surface.layer(Layer.BACK).scroll.y = floori(_drift)


func _tell() -> void:
	music(SONG)
	shade(DARK, 0, 0)
	await _menu()
	shade(0, DARK, 0)
	await shaded()
	finish({})


func _menu() -> void:
	var at: int = 0
	while at != 2:
		var help: Callable = func(row: int) -> int: return Text.SEND_HELP + row
		at = await _pick([Text.SEND, Text.SETTINGS, Text.BACK], at, help)
		if at == 0:
			await _exchange()
		elif at == 1:
			await _settings()


func _settings() -> void:
	var at: int = 0
	while at < Gen5Keys.Setting.size():
		at = await _pick([Text.DIFFICULTY, Text.CITY, Text.CHAMBER, Text.BACK], at, _help)
		if at < Gen5Keys.Setting.size():
			await _set_up(at as Gen5Keys.Setting)


func _help(row: int) -> int:
	match row:
		Gen5Keys.Setting.DIFFICULTY: return Text.DIFFICULTY_HELP + Gen5Keys.chosen(state, Gen5Keys.Setting.DIFFICULTY)
		Gen5Keys.Setting.CITY: return Text.CITY_HELP + Gen5Keys.city(state, data.id)
		Gen5Keys.Setting.CHAMBER: return Text.CHAMBER_HELP + Gen5Keys.chosen(state, Gen5Keys.Setting.CHAMBER)
	return Text.BACK_HELP


func _pick(rows: Array[Text], first: int, help: Callable) -> int: ## With what the row means on the lower screen.
	var areas: Array[Rect2i] = []
	for index: int in rows.size():
		areas.append(Rect2i(3, index * 5 + 5, 26, 2))
	var list := Gen5LinkList.new(self, ARCHIVE, Layer.LIST, _lines(rows), areas, first)
	var about: Gen5Window = _box(bottom, ABOUT, _texts[help.call(first)])
	while list.chosen == Gen5LinkList.NOTHING:
		await stepped
		list.step(pad)
		if list.moved:
			_fill(about, _texts[help.call(list.at)])
	list.close()
	Gen4Talk.drop(about)
	return list.chosen


func _lines(rows: Array[Text]) -> Array[String]:
	var out: Array[String] = []
	for row: Text in rows:
		out.append(_texts[row])
	return out


func _box(surface: Gen4Surface, area: Rect2i, text: String = "") -> Gen5Window:
	var out: Gen5Window = Gen5Window.open(surface, data, Layer.TALK, area)
	out.dress_up(data, Gen5Window.Edge.SYSTEM)
	_fill(out, text)
	return out


func _fill(window: Gen5Window, text: String) -> void:
	window.colours(INKS.x, INKS.y, INKS.z)
	window.fill(INKS.z)
	window.write(Gen5Font.of(data), text)


func _rows_of(setting: Gen5Keys.Setting) -> Array[Text]:
	match setting:
		Gen5Keys.Setting.DIFFICULTY: return [Text.EASY, Text.NORMAL, Text.CHALLENGE, Text.BACK]
		Gen5Keys.Setting.CHAMBER: return [Text.ROCK_PEAK, Text.IRON, Text.ICEBERG, Text.BACK]
	if data.id == RomRegistry.BLACK2:
		return [Text.BLACK_CITY, Text.WHITE_FOREST, Text.BACK]
	return [Text.WHITE_FOREST, Text.BLACK_CITY, Text.BACK]


func _set_up(setting: Gen5Keys.Setting) -> void: ## One of the settings, with a mark on what is chosen and locks on what no key has opened.
	var rows: Array[Text] = _rows_of(setting)
	var areas: Array[Rect2i] = []
	for index: int in rows.size():
		areas.append(Rect2i(16, index * 4 + 3, 15, 2) if index < rows.size() - 1 else Rect2i(19, index * 4 + 3, 12, 2))
	var about: Gen5Window = _box(bottom, ABOUT, _texts[_help(setting)])
	var marks: Array[Gen4Sprite] = [top.sprite(_cells, Motion.CHECK, _mark_at(areas, Gen5Keys.chosen(state, setting)), 2)]
	for value: int in Gen5Keys.NEEDED[setting]:
		if not Gen5Keys.usable(state, Gen5Keys.NEEDED[setting][value]):
			marks.append(top.sprite(_cells, Motion.LOCK, Vector2i(240, areas[value].position.y * 8 + 8)))
	var list := Gen5LinkList.new(self, ARCHIVE, Layer.LIST, _lines(rows), areas)
	var refused: Array[Gen5Keys.Refusal] = [Gen5Keys.Refusal.NONE]
	list.refuses = func(row: int) -> bool:
		if row == rows.size() - 1:
			return false
		var same: bool = row == Gen5Keys.chosen(state, setting)
		refused[0] = Gen5Keys.Refusal.NONE if same else Gen5Keys.choose(state, setting, row, _zone, _parent)
		return same or refused[0] != Gen5Keys.Refusal.NONE
	while list.chosen != rows.size() - 1:
		await stepped
		list.step(pad)
		if refused[0] != Gen5Keys.Refusal.NONE:
			await _refuse(setting, list.at, refused[0])
			refused[0] = Gen5Keys.Refusal.NONE
		elif list.chosen != Gen5LinkList.NOTHING and list.chosen < rows.size() - 1:
			marks[0].position = _mark_at(areas, list.chosen)
			_fill(about, _texts[_help(setting)])
			await _told(_texts[_set_line(setting)])
			list.again()
	list.close()
	Gen4Talk.drop(about)
	for mark: Gen4Sprite in marks:
		mark.queue_free()


func _mark_at(areas: Array[Rect2i], row: int) -> Vector2i:
	return areas[row].position * 8 + Vector2i(-16, 8)


func _set_line(setting: Gen5Keys.Setting) -> int:
	match setting:
		Gen5Keys.Setting.DIFFICULTY: return Text.DIFFICULTY_SET + Gen5Keys.chosen(state, setting)
		Gen5Keys.Setting.CITY: return Text.CITY_SET + Gen5Keys.city(state, data.id)
	return Text.CHAMBER_SET + Gen5Keys.chosen(state, setting)


func _refuse(setting: Gen5Keys.Setting, row: int, why: Gen5Keys.Refusal) -> void: ## Until a button is hit.
	var line: int = Text.THERE
	if why == Gen5Keys.Refusal.LOCKED:
		match setting:
			Gen5Keys.Setting.DIFFICULTY: line = Text.LOCKED + int(row == Gen5Keys.Difficulty.CHALLENGE)
			Gen5Keys.Setting.CITY: line = Text.LOCKED + 2 + int(data.id == RomRegistry.WHITE2)
			_: line = Text.LOCKED_CHAMBER + row - 1
	var box: Gen5Window = _box(top, TALK, _texts[line])
	await stepped
	while pad.pressed.is_empty():
		await stepped
	Gen4Talk.drop(box)


func _told(text: String) -> void:
	var box: Gen5Window = _box(top, TALK)
	await read_out(box, text, int(state.options.get("text_speed", 1)))
	Gen4Talk.drop(box)


func _exchange() -> void: ## Nobody is ever found.
	var held: Array[Gen5Window] = _show_held()
	var box: Gen5Window = _box(top, TALK)
	var question: Text = Text.LAUNCH
	while await _wants(box, question):
		question = Text.NOBODY
		if not await _look(box):
			break
	Gen4Talk.drop(box)
	bottom.drop(Layer.PICTURE)
	for window: Gen5Window in held:
		Gen4Talk.drop(window)


func _show_held() -> Array[Gen5Window]:
	paint(bottom, Layer.PICTURE, ARCHIVE, Member.BACK_TILES, Member.HELD_MAP, 2)
	var lines: Array[String] = [_texts[Text.HELD]]
	for key: Gen5Keys.Kind in Gen5Keys.Kind.values():
		if Gen5Keys.won(state, key):
			lines.append(_texts[KEYS[data.id][key]])
	var out: Array[Gen5Window] = []
	for index: int in lines.size():
		var window: Gen5Window = Gen5Window.open(bottom, data, Layer.TALK, Rect2i(HELD.position + Vector2i(0, index * HELD_LINE), HELD.size))
		window.colours(INKS.x, INKS.y, 0)
		window.write(Gen5Font.of(data), lines[index])
		out.append(window)
	return out


func _wants(box: Gen5Window, question: Text) -> bool:
	await read_out(box, _texts[question], int(state.options.get("text_speed", 1)))
	var window: Gen5Window = _box(top, CHOICE)
	var list := Gen5List.new(window, Gen5Font.of(data), [[_texts[Text.YES], 0], [_texts[Text.NO], 1]], 2)
	list.line = Gen5List.CONFIRM_LINE
	list.draw()
	var answer: int = Gen4List.NOTHING
	while answer == Gen4List.NOTHING:
		await stepped
		answer = list.step(pad)
	sound(&"SEQ_SE_DECIDE1" if answer == 0 else &"SEQ_SE_CANCEL1")
	Gen4Talk.drop(window)
	return answer == 0


func _look(box: Gen5Window) -> bool: ## False when the player gives up first.
	_fill(box, _texts[Text.LAUNCHING])
	sound(&"SEQ_SE_SW_KEYSYS_01")
	var consoles: Array[Gen4Sprite] = []
	for motion: Motion in CONSOLES:
		consoles.append(top.sprite(_cells, motion, CONSOLES[motion], 1))
		consoles[-1].speed = Gen5View.FRAMES
	var patient: bool = true
	for index: int in LEAST:
		await stepped
		box.dial(index)
		if pad.hit(PokeButton.B):
			patient = false
			break
	box.arrow(-1)
	for sprite: Gen4Sprite in consoles:
		sprite.queue_free()
	return patient
