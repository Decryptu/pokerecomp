class_name Gen5LinkPage
extends Gen5StoryPage
## What the pages of the sequels' Unova Link share (`key_system_util.c`): the backdrop, rows, boxes and a key that opens its lock.

const ARCHIVE: StringName = &"key_system"
const BANK: int = 67
const SONG: StringName = &"SEQ_BGM_DATA_CONV"
enum Member { BACK_COLOURS = 0, SPRITE_COLOURS = 2, BACK_TILES, SPRITES = 5, BACK_MAP, MAP, HELD_MAP, SENT_MAP, CELLS = 13, MOTIONS }
enum Layer { TALK = 0, LIST, PICTURE, BACK }
enum Text {
	KEY_SYSTEM = 1, SEND, SETTINGS, DIFFICULTY = 5, CITY, BACK, EASY, NORMAL, CHALLENGE, BLACK_CITY, WHITE_FOREST, HELD, EASY_KEY, CHALLENGE_KEY, TOWER_KEY,
	TREEHOLLOW_KEY, SEND_HELP, LAUNCHING = 21, DIFFICULTY_HELP, CITY_HELP = 25, BACK_HELP = 27, SENDING = 30, SENT, RECEIVING = 43, RECEIVED, EXCHANGED = 57,
	NONE_TO_SEND, NONE_TO_RECEIVE, ANSWERED, LOCKED, YES = 65, NO, LAUNCH = 67, THERE, MENU_KEYS, MENU_MEMORIES, MENU_BACK, KEYS_HELP, MEMORIES_HELP,
	MENU_BACK_HELP = 75, LINK, WIRELESS, WIFI, LINK_BACK, LINK_HELP, MENU = 84, LIST = 93, CHAMBER_HELP = 94, LOCKED_CHAMBER = 97, CHAMBER = 99, ROCK_PEAK, IRON,
	ICEBERG, IRON_KEY = 105, ICEBERG_KEY, DIFFICULTY_SET = 112, CITY_SET = 115, CHAMBER_SET = 117, INSERT = 124, LINKING = 126, LAUNCH_WIRELESS = 128,
	LINKED = 131, NOT_THE_SAME, NOT_LINKED, SOMETHING_NEW = 138, LIST_TITLE, NO_WIFI, MEMORY = 144, LIST_BACK = 152, MEMORY_HELP,
}
enum Motion { SIGNAL_LOW = 0, SIGNAL_HIGH, CONSOLE_LOW, CONSOLE_HIGH, LOW_ANSWERS, HIGH_ANSWERS, CHECK, LOCK, KEY, TURN, PLATE, GLOW, OPEN, MORE_ABOVE, MORE_BELOW }
enum Tone { MENU, KEYS, MEMORIES } ## Of the backdrop.
const TITLE := Rect2i(0, 1, 14, 2)
const ABOUT := Rect2i(2, 2, 28, 20)
const TALK := Rect2i(1, 19, 30, 4)
const CHOICE := Rect2i(21, 13, 10, 4)
const INKS := Vector3i(1, 2, 15)
const DRIFT: float = 0.4 ## Dots a step.
const TONES: int = 30 ## Vertical blanks from one tone to another.
const KEY_ROWS: Array[int] = [2, 1, 1, 1, 2] ## Colours by [enum Gen5Keys.Kind],
const CITY_KEY_ROWS: Dictionary[StringName, int] = {RomRegistry.BLACK2: 1, RomRegistry.WHITE2: 2} ## and of the key that a game gives.
const PLATE := Rect2i(128, 208, 0, -94) ## Where each comes from, and by how much.
const DROP := Rect2i(184, -32, 0, 136)
const PUSH := Rect2i(184, 104, 0, 18)
const LOCK_FROM := Vector2i(56, 0) ## The plate.
const GLOW_AT := Vector2i(184, 114)
const NAME := Vector2i(16, 2)
const NAME_ROW: int = 3
const RISES: int = 70 ## Vertical blanks.
const DIP: float = -3.0 ## Dots a blank that the plate rises at first.
const HOLDS: int = 61
const AFTER: int = 121

var state: Gen4State
var _texts: PackedStringArray
var _cells: Gen4Cells
var _title: Gen5Window
var _drift: float = 0.0
var _tones := PackedByteArray()
var _from: Tone = Tone.KEYS
var _tone: Tone = Tone.KEYS
var _turned: int = TONES


func _init(game_data: GameData, game_state: Gen4State) -> void:
	super(game_data)
	state = game_state
	_texts = data.gen4_text(BANK)
	_tones = Nds2d.palette(files.unpacked(ARCHIVE, Member.BACK_COLOURS))
	for surface: Gen4Surface in [top, bottom]:
		surface.set_priority(Layer.PICTURE, 1)
		surface.set_priority(Layer.LIST, 2)
		paint(surface, Layer.BACK, ARCHIVE, Member.BACK_TILES, Member.BACK_MAP)
	_show_tone()
	paint(top, Layer.PICTURE, ARCHIVE, Member.BACK_TILES, Member.MAP, 1)
	top.sprite_colours.load(files, ARCHIVE, Member.SPRITE_COLOURS)
	_cells = _open_cells()
	_title = Gen5Window.open(top, data, Layer.TALK, TITLE)
	_entitle(Text.KEY_SYSTEM)


func _open_cells() -> Gen4Cells:
	return Gen4Cells.open(files, ARCHIVE, Member.SPRITES, Member.CELLS, Member.MOTIONS)


func step(now: Gen4Pad) -> void:
	super(now)
	_drift -= DRIFT
	for surface: Gen4Surface in [top, bottom]:
		surface.layer(Layer.BACK).scroll.y = floori(_drift)
	if _turned < TONES:
		_turned += FRAMES
		_show_tone()


func _turn_to(tone: Tone) -> void:
	_from = _tone
	_tone = tone
	_turned = 0


func _show_tone() -> void:
	var part: float = (1.0 - cos(PI * _turned / TONES)) / 2.0
	var wide: int = Gen4Palette.ROW * 4
	var mixed := PackedByteArray()
	for index: int in wide:
		mixed.append(roundi(lerpf(_tones[_from * wide + index], _tones[_tone * wide + index], part)))
	for surface: Gen4Surface in [top, bottom]:
		surface.colours.put(mixed)


func _entitle(text: Text) -> void:
	_title.colours(INKS.x, INKS.y, 0)
	_title.fill(0)
	_title.write_centred(Gen5Font.of(data), _texts[text])


func _tell() -> void:
	music(SONG)
	shade(DARK, 0, 0)
	await _menu()
	shade(0, DARK, 0)
	await shaded()
	finish({})


func _menu() -> void:
	pass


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


func _told(text: String) -> void:
	var box: Gen5Window = _box(top, TALK)
	await read_out(box, text, int(state.options.get("text_speed", 1)))
	Gen4Talk.drop(box)


func _wants(box: Gen5Window, question: Text, choice: Rect2i = CHOICE) -> bool:
	await read_out(box, _texts[question], int(state.options.get("text_speed", 1)))
	var window: Gen5Window = _box(top, choice)
	var list := Gen5List.new(window, Gen5Font.of(data), [[_texts[Text.YES], 0], [_texts[Text.NO], 1]], 2)
	list.first_y = Gen5List.YES_NO_FIRST
	list.draw()
	var answer: int = Gen4List.NOTHING
	while answer == Gen4List.NOTHING:
		await stepped
		answer = list.step(pad)
	sound(&"SEQ_SE_DECIDE1" if answer == 0 else &"SEQ_SE_CANCEL1")
	Gen4Talk.drop(window)
	return answer == 0


func _put(motion: Motion, at: Vector2i, order: int = 0) -> Gen4Sprite:
	var out: Gen4Sprite = top.sprite(_cells, motion, at, 1, order)
	out.speed = Gen5View.FRAMES
	out.visible = false
	return out


func _move(sprites: Array[Gen4Sprite], way: Rect2i, frames: int, still_turning: Gen4Sprite = null) -> void: ## And until [param still_turning] is over.
	var from: Array[Vector2i] = []
	for sprite: Gen4Sprite in sprites:
		from.append(Vector2i(sprite.position) - Vector2i(sprites[0].position))
	var blank: int = 0
	while blank < frames or (still_turning != null and not still_turning.finished()):
		blank = mini(blank + 2, frames)
		for index: int in sprites.size():
			sprites[index].position = way.position + from[index] + way.size * blank / frames
		await stepped


func _fall(key: Gen4Sprite, way: Rect2i) -> void: ## Turning about itself until it shows its face.
	key.position = way.position
	key.play(Motion.KEY, true)
	key.visible = true
	sound(&"SEQ_SE_SW_KEYSYS_02")
	await _move([key], way, 150)
	while key.frame != 0:
		await stepped
	key.speed = 0.0
	await wait(HOLDS)


func _unlock(name: String, key_row: int, told: String, box: Gen5Window) -> void: ## The plate with a [param name] rises, and a key opens its lock.
	var letters: Gen4Cells = Gen5Common.text_cells(Gen5Font.of(data), NAME, [[name, 0, 0]], Vector2i(INKS.x, INKS.y))
	var plate: Array[Gen4Sprite] = [_put(Motion.PLATE, PLATE.position, 2), _put(Motion.OPEN, PLATE.position + LOCK_FROM, 1)]
	plate.append(top.sprite(letters, 0, PLATE.position, 1, 1))
	plate[1].speed = 0.0
	plate[2].row = NAME_ROW
	await _rise(plate)
	await wait(HOLDS)
	var key: Gen4Sprite = _new_key(key_row)
	await _fall(key, DROP)
	key.play(Motion.TURN)
	key.speed = Gen5View.FRAMES
	await _move([key], PUSH, 80, key)
	sound(&"SEQ_SE_SW_KEYSYS_03")
	key.visible = false
	plate[1].speed = Gen5View.FRAMES
	await _over(plate[1])
	var glow: Gen4Sprite = _put(Motion.GLOW, GLOW_AT)
	glow.z_index = Gen4Surface.depth(0, 0)
	glow.visible = true
	sound(&"SEQ_SE_SW_KEYSYS_04")
	await _over(glow)
	await wait(AFTER)
	await _say(box if box != null else _box(top, TALK), told)
	await _move(plate, Rect2i(PLATE.position + PLATE.size, -PLATE.size), 40)
	for sprite: Gen4Sprite in plate + ([key, glow] as Array[Gen4Sprite]):
		Gen4Talk.drop(sprite)


func _new_key(row: int) -> Gen4Sprite:
	var out: Gen4Sprite = _put(Motion.KEY, DROP.position)
	out.show_cells(_open_cells().one_row(), Motion.KEY)
	out.row = row
	return out


func _say(box: Gen5Window, text: String) -> void:
	_fill(box, "")
	await read_out(box, text, Gen5Printer.FAST)


func _rise(plate: Array[Gen4Sprite]) -> void:
	for sprite: Gen4Sprite in plate:
		sprite.visible = true
	var length: float = absf(PLATE.size.y)
	var gains: float = (length - DIP * RISES) * 2.0 / (RISES * RISES)
	for blank: int in range(2, RISES + 1, 2):
		var up: float = DIP * blank + gains * blank * blank / 2.0
		for index: int in plate.size():
			plate[index].position = PLATE.position + Vector2i(LOCK_FROM.x if index == 1 else 0, floori(-up))
		await stepped


func _over(sprite: Gen4Sprite) -> void: ## Once its motion is.
	while not sprite.finished():
		await stepped
	sprite.visible = false
