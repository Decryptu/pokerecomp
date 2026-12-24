class_name Gen3HelpScreen
extends Gen3MenuScreen # help_system_util.c: FireRed's HELP system over whatever was running. Options: `context` ([enum Gen3HelpTopics.Context]), `backdrop`, `greet` for its first time and `quiet` where the music is already low.

enum View { GREETING, TOPICS, QUESTIONS, ANSWER }

const OPENING: int = 4 # Frames to put the picture up: one more of the old one, then the backdrop's colour alone.
const CLOSING: int = 2
const SETTLE: int = 2 # `HelpSystem_SetInputDelay`.
const PAGE: int = 7
const LINE: int = 15
const SPACE: int = 4
const PANEL := Rect2i(16, 24, 208, 128)
const NOTE := Rect2i(0, 88, 208, 40) # What a topic is about, in the panel's last five rows.
const ANSWER_TOP: int = 24
const TOPICS_TOP: int = 4
const QUESTIONS_TOP: int = 21
const TITLE := Rect2i(8, 0, 56, 16)
const KEYS := Rect2i(104, 0, 128, 16)
const KEYS_RIGHT: int = 124
const LOW: int = 0x80
const FULL: int = 0x100
const BACK: int = 15 # Colours of the panel, of an answer's and of a note's.
const ANSWER_BACK: int = 14
const NOTE_BACK: int = 1
const TILES: Dictionary = {"top": 0, "bottom": 1, "side": 2, "dark": 3, "dark_top": 4, "dark_bottom": 5, "down": 6, "up": 7} # From 0x1F7.
const LIGHT_INK: Array[int] = [1, 2]
const NOTE_INK: Array[int] = [2, 3]

var topics: Gen3HelpTopics
var view: View = View.TOPICS
var topic: int = 0
var rows: Array[int] = [] # Topics or questions; the row past them leaves.
var list: Gen3ListMenu
var _topic_row: int = 0
var _age: int = 0
var _delay: int = 0
var _closing: int = -1
var _colors: PackedInt32Array
var _tiles: PackedByteArray
var _panel: Image
var _keys: Image
var _title: Image


func _init(game_data: GameData, event_data: Gen3EventData, screen_options: Dictionary = {}) -> void:
	super(game_data, event_data, screen_options)
	fade = 0
	var assets: Gen3Assets = data.gen3_assets(&"help")
	_colors = Gen3Canvas.colors(assets.bytes("palette"), true)
	_tiles = assets.bytes("tiles")
	font.adopt_voices(data.world_text_box().get("fonts", []))
	font.keypad = Gen3Canvas.colors(assets.bytes("palette"))
	topics = Gen3HelpTopics.new(data, events, int(options.get("context", 0)))
	_title = _paper(TITLE.size, BACK)
	font.draw(_title, Vector2i(6, 2), topics.text("help"), pair(_colors, LIGHT_INK), Gen3Font.FEMALE)
	sounds.append({"kind": "stop_sounds"})
	sound("help_open")
	_set_volume(LOW)
	if options.get("greet", false):
		_greet()
	else:
		_open_topics()


func _set_volume(volume: int) -> void:
	if not options.get("quiet", false):
		sounds.append({"kind": "music_volume", "volume": volume})


func frame(held_keys: Array[int], pressed_keys: Array[int]) -> void:
	_age += 1
	if _closing >= 0:
		_closing += 1
		if _closing == CLOSING:
			_set_volume(FULL)
		elif _closing > CLOSING:
			finish()
	elif _age > OPENING:
		super(held_keys, pressed_keys)


func _close() -> void:
	sound("help_close")
	_closing = 0


func _greet() -> void:
	view = View.GREETING
	_panel = _paper(PANEL.size, BACK)
	_write(topics.text("greetings"), Vector2i.ZERO)
	_tell_keys("keys_next")
	task(func() -> void:
		if PokeButton.A in pressed:
			sound("select")
			task(_open_topics))


func _open_topics() -> void:
	view = View.TOPICS
	rows = topics.topics()
	rows.pop_back()
	list = Gen3ListMenu.new(rows.size() + 1, rows.size() + 1, Vector2i(0, _topic_row))
	_tell_keys("keys_end")
	_draw_topics()
	task(_browse_topics)


func _draw_topics() -> void:
	_panel = _paper(PANEL.size, BACK)
	_draw_rows(rows.map(func(index: int) -> String: return "topic_%d" % index) + ["topic_%d" % Gen3HelpTopics.Topic.EXIT], TOPICS_TOP)
	_panel.blend_rect(Gen3Canvas.solid(NOTE.size, _colors[NOTE_BACK]), Rect2i(Vector2i.ZERO, NOTE.size), NOTE.position)
	_write(topics.text("about_%d" % (rows[list.at()] if list.at() < rows.size() else Gen3HelpTopics.Topic.EXIT)), NOTE.position + Vector2i(2, 6), NOTE_INK)


func _browse_topics() -> void:
	var chosen: bool = PokeButton.A in pressed
	if chosen and list.at() < rows.size():
		sound("select")
		topic = rows[list.at()]
		_topic_row = list.row
		list = null
		task(_open_questions)
	elif _leaves(chosen):
		_close()
	elif _step_cursor():
		_draw_topics()


func _open_questions() -> void:
	view = View.QUESTIONS
	rows = topics.questions(topic)
	list = Gen3ListMenu.new(rows.size() + 1, PAGE, list.place() if list != null else Vector2i.ZERO)
	_tell_keys("keys_cancel")
	_draw_questions()
	_delay = SETTLE
	task(_browse_questions)


func _draw_questions() -> void:
	_panel = _paper(PANEL.size, BACK)
	_write(topics.text("topic_%d" % topic), Vector2i.ZERO)
	_draw_rows(rows.map(func(index: int) -> String: return "ask_%d_%d" % [topic, index]) + ["cancel"], QUESTIONS_TOP)


func _browse_questions() -> void:
	if not _ready_for_keys():
		return
	var chosen: bool = PokeButton.A in pressed
	if chosen and list.at() < rows.size():
		sound("select")
		task(_open_answer)
	elif chosen or PokeButton.B in pressed:
		sound("select")
		task(_open_topics)
	elif _leaves(false):
		_close()
	else:
		var scrolled: int = list.scroll
		if _step_cursor():
			_draw_questions()
			_delay = SETTLE if list.scroll != scrolled else 0


func _open_answer() -> void:
	view = View.ANSWER
	_panel = _paper(PANEL.size, ANSWER_BACK)
	_write(topics.text("ask_%d_%d" % [topic, rows[list.at()]]), Vector2i.ZERO)
	_write(topics.text("tell_%d_%d" % [topic, rows[list.at()]]), Vector2i(0, ANSWER_TOP))
	_tell_keys("keys_back")
	task(_read_answer)


func _read_answer() -> void:
	if PokeButton.A in pressed or PokeButton.B in pressed:
		sound("select")
		task(_open_questions)
	elif _leaves(false):
		_close()


func _ready_for_keys() -> bool:
	_delay -= 1
	return _delay < 0


func _leaves(chosen: bool) -> bool: # L and R leave from anywhere without a click of their own.
	if chosen or view == View.TOPICS and PokeButton.B in pressed:
		sound("select")
		return true
	return PokeButton.L in pressed or PokeButton.R in pressed


func _step_cursor() -> bool: # `MoveCursor`: one row, or seven for LEFT and RIGHT.
	for row: Array in [[PokeButton.UP, -1], [PokeButton.DOWN, 1], [PokeButton.LEFT, -PAGE], [PokeButton.RIGHT, PAGE]]:
		if row[0] in repeated:
			var from: int = list.at()
			for step: int in absi(row[1]):
				list.move(signi(row[1]))
			if list.at() != from:
				sound("select")
			return list.at() != from
	return false


func _draw_rows(names: Array, top: int) -> void:
	for line: int in list.shown:
		_write(topics.text(names[list.scroll + line]), Vector2i(8, top + line * LINE))
	_write(PackedByteArray([CURSOR]), Vector2i(0, top + list.row * LINE))


func _tell_keys(name: String) -> void:
	_keys = _paper(KEYS.size, BACK)
	font.draw_right(_keys, Vector2i(KEYS_RIGHT, 2), topics.text(name), pair(_colors, LIGHT_INK), Gen3Font.SMALL)


func _write(text: PackedByteArray, at: Vector2i, ink: Array[int] = LIGHT_INK) -> void:
	font.draw(_panel, at, text, pair(_colors, ink), Gen3Font.NORMAL, {"line": LINE, "space": SPACE})


func _paper(size: Vector2i, index: int) -> Image:
	return Gen3Canvas.solid(size, _colors[index]).duplicate()


func draw(canvas: Gen3Canvas) -> void:
	canvas.fill(Rect2i(Vector2i.ZERO, Gen3Canvas.SIZE), _colors[BACK])
	if _age == 0 and options.get("backdrop") != null:
		canvas.draw(options["backdrop"], Vector2i.ZERO)
	if _age < OPENING or _closing > 0:
		return
	var dark: bool = view == View.ANSWER
	if dark:
		_lay(canvas, "dark", Rect2i(1, 3, 28, 17))
	_lay(canvas, "dark_top" if dark else "top", Rect2i(1, 2, 28, 1))
	_lay(canvas, "dark_bottom" if dark else "bottom", Rect2i(1, 19, 28, 1))
	for column: int in [0, 29]:
		_lay(canvas, "side", Rect2i(column, 0, 1, 20))
	canvas.draw(_title, TITLE.position)
	canvas.draw(_keys, KEYS.position)
	canvas.draw(_panel, PANEL.position)
	if view == View.QUESTIONS and list.above():
		_lay(canvas, "up", Rect2i(28, 3, 1, 1))
	if view == View.QUESTIONS and list.below():
		_lay(canvas, "down", Rect2i(28, 18, 1, 1))


func _lay(canvas: Gen3Canvas, name: String, cells: Rect2i) -> void:
	var tile: Image = Gen3Canvas.tiles(_tiles, _colors, 1, TILES[name], 1)
	for at: int in cells.size.x * cells.size.y:
		canvas.draw(tile, (cells.position + Vector2i(at % cells.size.x, at / cells.size.x)) * 8)
