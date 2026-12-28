class_name Gen5KeySystemPage
extends Gen5LinkPage
## The sequels' Key System (`key_system_flow.c`): its settings, and the keys that go to and from another save of this device.

const HELD := Rect2i(1, 1, 18, 2)
const HELD_LINE: int = 3
const SHINE := Vector2i(16, 6) ## Of a console and of what is behind it, in sixteenths.
const CONSOLES: Dictionary[Motion, Vector2i] = {
	Motion.SIGNAL_LOW: Vector2i(128, 113), Motion.SIGNAL_HIGH: Vector2i(128, 77), Motion.CONSOLE_LOW: Vector2i(57, 154), Motion.CONSOLE_HIGH: Vector2i(200, 38),
}
const ANSWERING: Dictionary[Motion, Motion] = {Motion.CONSOLE_LOW: Motion.LOW_ANSWERS, Motion.CONSOLE_HIGH: Motion.HIGH_ANSWERS}
const SEARCHES: int = 120 ## Vertical blanks until another console answers,
const ANSWERS: int = 120 ## and until it has told what it has.
const KEYS: Dictionary[StringName, Array] = { ## By [enum Gen5Keys.Kind].
	RomRegistry.BLACK2: [Text.EASY_KEY, Text.CHALLENGE_KEY, Text.TOWER_KEY, Text.IRON_KEY, Text.ICEBERG_KEY],
	RomRegistry.WHITE2: [Text.EASY_KEY, Text.CHALLENGE_KEY, Text.TREEHOLLOW_KEY, Text.IRON_KEY, Text.ICEBERG_KEY],
}
const OPENS: Dictionary[StringName, Array] = { ## What the same from another game do in this one.
	RomRegistry.BLACK2: [Text.EASY, Text.CHALLENGE, Text.WHITE_FOREST, Text.IRON, Text.ICEBERG],
	RomRegistry.WHITE2: [Text.EASY, Text.CHALLENGE, Text.BLACK_CITY, Text.IRON, Text.ICEBERG],
}
const TOLD: Array[int] = [0, 1, 2, 4, 5] ## Places among what is said of keys, where White 2's of the city comes before Black 2's.

var around := Callable() ## As [member Gen4Game.around].
var _zone: int
var _parent: int


## The [param zone] that the player is in and its header's [param parent]: from the city, it stays as it is.
func _init(game_data: GameData, game_state: Gen4State, zone: int = -1, parent: int = -1) -> void:
	super(game_data, game_state)
	_zone = zone
	_parent = parent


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
		Gen4Talk.drop(mark)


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


func _neighbours(games: Array[StringName]) -> Array[Gen4Peer]: ## Whoever answers: with several, the one chosen, and with nobody a null one. None when the player goes back.
	var near: Array[Gen4Peer] = around.call(games) if around.is_valid() else ([] as Array[Gen4Peer])
	if near.is_empty():
		return [null]
	if near.size() == 1:
		return near
	var rows: Array[String] = []
	for peer: Gen4Peer in near:
		rows.append("%s: %s" % [RomRegistry.title_for(peer.data.id), peer.state.player_name])
	var chosen: int = await _choose(rows + ([_texts[Text.BACK]] as Array[String]))
	return near.slice(chosen, chosen + 1)


func _choose(rows: Array[String], first: int = 0, marked: Array[int] = []) -> int: ## Of any number of rows, the last of which leads back.
	var list := Gen5LinkScroll.new(self, ARCHIVE, Layer.LIST, rows, first)
	list.mark(_cells, marked)
	while list.chosen == Gen5LinkList.NOTHING:
		await stepped
		list.step(pad)
	list.close()
	return list.chosen


func _exchange() -> void:
	var held: Array[Gen5Window] = _show_keys(bottom, Member.HELD_MAP, HELD)
	var box: Gen5Window = _box(top, TALK)
	var wished: bool = await _wants(box, Text.LAUNCH)
	Gen4Talk.drop(box)
	var others: Array[Gen4Peer] = await _neighbours([RomRegistry.BLACK2, RomRegistry.WHITE2]) if wished else ([] as Array[Gen4Peer])
	if not others.is_empty():
		box = _box(top, TALK)
		if await _look(box, others[0]):
			await _swap(box, others[0])
		Gen4Talk.drop(box)
	_hide_keys(bottom, held)


func _show_keys(screen: Gen4Surface, map: Member, first: Rect2i) -> Array[Gen5Window]:
	paint(screen, Layer.PICTURE, ARCHIVE, Member.BACK_TILES, map, 2 if screen == bottom else 1)
	var lines: Array[String] = [_texts[Text.HELD]]
	for key: Gen5Keys.Kind in Gen5Keys.Kind.values():
		if Gen5Keys.won(state, key):
			lines.append(_texts[KEYS[data.id][key]])
	var out: Array[Gen5Window] = []
	for index: int in lines.size():
		var window: Gen5Window = Gen5Window.open(screen, data, Layer.TALK, Rect2i(first.position + Vector2i(0, index * HELD_LINE), first.size))
		window.colours(INKS.x, INKS.y, 0)
		window.write(Gen5Font.of(data), lines[index])
		out.append(window)
	return out


func _hide_keys(screen: Gen4Surface, shown: Array[Gen5Window]) -> void:
	screen.drop(Layer.PICTURE)
	for window: Gen5Window in shown:
		Gen4Talk.drop(window)


func _look(box: Gen5Window, other: Gen4Peer) -> bool: ## Until [param other] answers, or the player gives up.
	_fill(box, _texts[Text.LAUNCHING])
	sound(&"SEQ_SE_SW_KEYSYS_01")
	var consoles: Dictionary[Motion, Gen4Sprite] = {}
	for motion: Motion in CONSOLES:
		consoles[motion] = top.sprite(_cells, motion, CONSOLES[motion], 1)
		consoles[motion].speed = Gen5View.FRAMES
		consoles[motion].parts = SHINE
	var found: bool = await _dial(box, SEARCHES if other != null else 0)
	if found:
		sound(&"SEQ_SE_SYS_12")
		_fill(box, _texts[Text.ANSWERED])
		for motion: Motion in consoles:
			consoles[motion].visible = ANSWERING.has(motion)
			consoles[motion].play(ANSWERING.get(motion, motion))
		await _dial(box, ANSWERS, false)
	for sprite: Gen4Sprite in consoles.values():
		Gen4Talk.drop(sprite)
	return found


func _dial(box: Gen5Window, blanks: int, may_stop: bool = true) -> bool: ## A mark turns for so many vertical blanks, or for ever. Whether the player let it.
	var blank: int = 0
	await stepped
	while (blanks == 0 or blank < blanks) and not (may_stop and pad.hit(PokeButton.B)):
		box.dial(blank)
		blank += 1
		await stepped
	box.dial(-1)
	return blanks > 0 and blank >= blanks


func _swap(box: Gen5Window, other: Gen4Peer) -> void: ## `KeySystemFlow_SequenceReceive` and `KeySystemFlow_SequenceSend`
	var ours: Array[Gen5Keys.Kind] = Gen5Keys.offered(other.state, state)
	var theirs: Array[Gen5Keys.Kind] = Gen5Keys.offered(state, other.state)
	if ours.is_empty():
		await _say(box, _texts[Text.NONE_TO_RECEIVE])
	for key: Gen5Keys.Kind in ours:
		await _say(box, _texts[Text.RECEIVING])
		var row: int = CITY_KEY_ROWS[other.data.id] if key == Gen5Keys.Kind.CITY else KEY_ROWS[key]
		await _unlock(_texts[OPENS[data.id][key]], row, _key_line(Text.RECEIVED, key, other.data.id, other.state.player_name), box)
		Gen5Keys.take(state, key)
	if theirs.is_empty():
		await _say(box, _texts[Text.NONE_TO_SEND])
	else:
		await _send(box, theirs, other)
	await _say(box, _texts[Text.EXCHANGED])


func _send(box: Gen5Window, keys: Array[Gen5Keys.Kind], other: Gen4Peer) -> void:
	var shown: Array[Gen5Window] = _show_keys(top, Member.SENT_MAP, Rect2i(HELD.position + Vector2i(0, HELD_LINE), HELD.size))
	await _say(box, _texts[Text.SENDING])
	for key: Gen5Keys.Kind in keys:
		await _say(box, _key_line(Text.SENT, key, data.id, other.state.player_name))
		Gen5Keys.take(other.state, key)
	other.keep.call(other.state)
	_hide_keys(top, shown)
	paint(top, Layer.PICTURE, ARCHIVE, Member.BACK_TILES, Member.MAP, 1)


func _key_line(first: Text, key: Gen5Keys.Kind, from: StringName, name: String) -> String: ## What is said of a key of the game [param from].
	var place: int = TOLD[key] + int(key == Gen5Keys.Kind.CITY and from == RomRegistry.BLACK2)
	return Gen4Text.filled(_texts[first + place], {0: name})
