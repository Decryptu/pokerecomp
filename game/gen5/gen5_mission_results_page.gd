class_name Gen5MissionResultsPage
extends Gen5MissionScreen
## What came of a Funfest Mission (`fmission_app.c`): the scores one after another, then what they bring. Everything was given before.

enum Place { PLAYERS = 5, LEVEL, TOTAL, TIME, NEW, NEW_BEST = 12 }
const PACE: int = 60 ## Between two parts.
const TALK := Rect2i(1, 19, 30, 4)
const TALK_INKS := Vector3i(1, 2, 15)
const TOLD: StringName = &"SEQ_SE_SW_FES_06"
const TOLD_BEST: StringName = &"SEQ_SE_SW_FES_07"
const CLEARED: StringName = &"SEQ_ME_MISSION_CLEAR"
const FAILED: StringName = &"SEQ_ME_MISSION_FAILED"
const RECEIVED: StringName = &"SEQ_ME_ITEM"
const FADE: int = 6

var _row: Dictionary
var _talk: Gen5Window


## [param row] is what [method Gen5Funfest.settle] tells.
func _init(game_data: GameData, game_state: Gen5State, row: Dictionary) -> void:
	super(game_data, game_state, row.mission, 1)
	_row = row
	for surface: Gen4Surface in [top, bottom]:
		surface.brightness = WHITE
	Gen5Common.load_bar(bottom, data, Layer.TALK, 6)
	_show_title(row.title, Place.LEVEL)
	_object(top, Motion.PLAYERS, _place(Place.PLAYERS))
	_write(top, Rect2i(5, 5, 12, 2), Line.PLAYERS)
	_write(top, Rect2i(3, 8, 20, 2), Line.GOAL)
	_write(top, Rect2i(3, 11, 12, 2), Line.TOTAL)
	if mission.stops:
		_write(top, Rect2i(3, 14, 12, 2), Line.TIME_LEFT)


func _tell() -> void:
	shade(WHITE, 0, FADE)
	await wait(PACE)
	_write_right(top, Rect2i(23, 5, 6, 2), _filled(Line.PLAYER_COUNT, {0: "1"}))
	sound(TOLD)
	await wait(PACE)
	_write_right(top, Rect2i(23, 8, 6, 2), _counted(_row.goal))
	sound(TOLD)
	await wait(PACE)
	_tell_total()
	await wait(PACE)
	_tell_reward()
	await stepped
	await _comment()
	shade(0, WHITE, FADE)
	await shaded()
	finish()


func _tell_total() -> void:
	_show_total(Place.TOTAL, _row.score)
	if mission.stops:
		_show_time(_place(Place.TIME), _row.seconds)
	if _row.new_count:
		_object(top, Motion.NEW, _place(Place.NEW))
	sound(TOLD_BEST if _row.new_count else TOLD)


func _tell_reward() -> void:
	_tell_of(1, Line.SCORE, _counted(_row.score))
	_tell_of(4, Line.RANK, _filled(Line.RANKED, {0: "1", 1: "1"}))
	if _row.new_best:
		_object(bottom, Motion.NEW, _place(Place.NEW_BEST))
	if not _row.cleared:
		return
	_tell_of(12, Line.REWARD, _some(mission.item, mission.item_count))
	var bonus: int = Gen5Funfest.bonus(mission, _row.seconds)
	if bonus != 0:
		_tell_of(15, Line.BONUS, _filled(Line.MORE, {0: str(bonus)}))
	if _row.extra_item != 0:
		_tell_of(18, Line.DOUBLE, _some(_row.extra_item, mission.extra_item_count))


func _tell_of(y: int, line: Line, text: String) -> void:
	_write(bottom, Rect2i(3, y, 12, 2), line)
	_write_right(bottom, Rect2i(10, y, 19, 2), text)


func _some(item: int, amount: int) -> String:
	return _filled(Line.ITEM, {0: _name(item, amount), 1: str(amount)})


func _name(item: int, amount: int) -> String:
	return data.gen4_names(&"item_names" if amount == 1 else &"item_names_plural")[item]


func _comment() -> void: ## All that is to be read.
	_talk = Gen5Window.open(top, data, Layer.TALK, TALK)
	_talk.dress_up(data, Gen5Window.Edge.SYSTEM)
	_talk.colours(TALK_INKS.x, TALK_INKS.y, TALK_INKS.z)
	_talk.fill(TALK_INKS.z)
	var came: String = texts[Line.CLEARED if _row.cleared else Line.FAILED]
	_talk.write(Gen5Font.of(data), came, TALK.size.x * Nds2d.TILE / 2 - Gen5Font.of(data).text_width(came) / 2)
	await jingle(CLEARED if _row.cleared else FAILED)
	await answered(_talk, false)
	if not _row.cleared:
		return
	await _hand_over(_row.item, _row.item_count)
	if _row.extra_item != 0:
		await _say(texts[Line.DOUBLED])
		await answered(_talk, false)
		await _hand_over(_row.extra_item, _row.extra_item_count)
	if _row.levels != 0:
		await _say(_filled(Line.LEVELS, {0: state.player_name, 1: texts[Line.SIDE + int(_row.side)], 2: str(_row.levels)}))
		await answered(_talk, false)


func _hand_over(item: int, amount: int) -> void: ## `amount` is 0 where the Bag is full.
	if amount == 0:
		await _say(_filled(Line.NO_ROOM, {0: _name(item, 2)}))
	else:
		await _say(_filled(Line.OBTAINED, {0: state.player_name, 1: _name(item, amount), 2: str(amount)}), RECEIVED)
	await answered(_talk, false)


func _say(text: String, id: StringName = &"") -> void: ## With what is heard meanwhile.
	_talk.fill(TALK_INKS.z)
	if id != &"":
		sounds.append({"kind": "fanfare", "id": id})
	await read_out(_talk, text, int(state.options.get("text_speed", 1)))
	while playing(&"fanfare"):
		await stepped
