class_name Gen5EntreeMissionsPage
extends Gen5EntreeListPage
## The Funfest Missions that the Entree offers (`monolith_mission_select.c`, `monolith_mission_info.c`). It answers `{mission, level}`.

const SECRET: Array[int] = [
	PokeButton.SELECT, PokeButton.DOWN, PokeButton.DOWN, PokeButton.DOWN, PokeButton.UP, PokeButton.UP, PokeButton.UP, PokeButton.UP, PokeButton.SELECT,
]
const SECRET_ROW: int = 5 ## The rows' colours once it was typed.
const GRADES: int = 3
const LEVEL_AT := Vector2i(140, 181)
const LEVEL_WORDS := Vector2i(130, 177)
const LEVEL_APART: int = 36
const LEVEL_AREA := Rect2i(128, 172, 29, 17)
const LEVEL_ROW: int = 4 ## The chosen one's colours.
const NEW_X: int = 16
const CLEARED_X: int = 230
const GOALS: Array[int] = [68, 66, 61, 31, 67] ## Its lines by what the mission counts.
const RIGHT: int = 120
const STARTS: int = 60 ## Vertical blanks, unless a button is pressed.

var _missions: Array
var _level: int = 0
var _typed: int = 0 ## Of [constant SECRET]; -1 once it has been.
var _marks: Array[Array] = [] ## Of each row, what it wears.
var _levels: Array[Array] = []
var _sheet: Array[Gen5Window] = []


func _init(game_data: GameData, game_state: Gen5State, missions: Array, with_pen: bool) -> void:
	super(game_data, game_state, Line.MISSIONS_TITLE, Line.BEGIN, with_pen)
	_missions = missions
	_over_back(top, Member.UPPER_TILES, Member.MISSION)
	_write(Rect2i(2, 0, 28, 3), texts[Line.MISSION], Vector2i(0, 4))
	for row: Dictionary in missions:
		_marks.append(_marks_of(row))
	for level: int in GRADES:
		var words: String = _filled(Line.LEVEL_NUMBER, {0: str(level + 1)})
		var right := Vector2i(level * LEVEL_APART, 0)
		_levels.append([_object(Look.LEVEL, LEVEL_AT + right, 1, 64), _caption(words, 6, LEVEL_WORDS + right, INKS, 1, 0, Gen5Font.NUMBERS)])
	_list(missions.map(func(row: Dictionary) -> String: return row["title"]), missions.map(func(_row: Dictionary) -> Vector2i: return INKS))


func _marks_of(row: Dictionary) -> Array[Gen4Sprite]:
	var out: Array[Gen4Sprite] = []
	if row["new"]:
		out.append(_object(Look.NEW, Vector2i(NEW_X, 0), 3, 64))
	if int(row["cleared"]) > 0:
		out.append(_object(Look.CLEARED + mini(int(row["cleared"]), GRADES) - 1 as Look, Vector2i(CLEARED_X, 0), 3, 64))
	return out


func _place() -> void:
	super()
	for index: int in _marks.size():
		for mark: Gen4Sprite in _marks[index]:
			mark.position.y = _names[index].position.y
			mark.visible = _names[index].visible


func _help() -> String:
	return texts[Line.MISSIONS_HELP]


func _mission() -> Dictionary:
	return _missions[cursor - 1]


func _is_secret() -> bool:
	return _typed < 0


func _chosen_level() -> int:
	return Gen5Funfest.SECRET_LEVEL if _is_secret() else _level


func _show(row: int) -> void:
	if row != NOBODY:
		_level = _level if _level <= int(_mission()["open"]) else 0
		Gen5Funfest.mission_in(state, _mission()["number"])["seen"] = true
	for level: int in _levels.size():
		for part: Gen4Sprite in _levels[level]:
			part.visible = row != NOBODY and not _is_secret() and level <= int(_mission()["open"])
		_levels[level][0].row = LEVEL_ROW if level == _level else 0
	_describe()


func _describe() -> void:
	for window: Gen5Window in _sheet:
		Gen4Talk.drop(window)
	_sheet.clear()
	if cursor == NOBODY:
		return
	var row: Dictionary = _mission()
	var known: Dictionary = Gen5Funfest.mission_in(state, row["number"])
	var time: int = row["seconds"][_chosen_level()]
	var clock: Line = Line.MINUTES if time % 60 == 0 else Line.SECONDS
	_sheet.append(_write(Rect2i(2, 4, 28, 8), row["texts"][_chosen_level()]))
	_tell_of(15, Line.TIME, _filled(clock, {0: str(time / 60), 1: str(time % 60)}))
	_tell_of(17, Line.GOAL, Gen4Text.filled(texts[GOALS[row["unit"]]], {0: str(row["goals"][_chosen_level()])}))
	if int(known["best"]) != 0:
		_sheet.append(_write(Rect2i(2, 19, 12, 2), texts[Line.BEST]))
		_tell_of(19, Line.BEST_COUNT, Gen4Text.filled(texts[GOALS[row["unit"]]], {0: str(known["count"])}), 14)
		_tell_of(21, Line.BEST_SCORE, Gen4Text.filled(texts[GOALS[row["unit"]]], {0: str(known["best"])}), 14)


func _tell_of(y: int, line: Line, value: String, x: int = 2) -> void:
	_sheet.append(_write(Rect2i(x, y, 12, 2), texts[line]))
	var right: Gen5Window = _window(top, Rect2i(14, y, 15, 2))
	right.write_right(Gen5Font.of(data), value, RIGHT)
	_sheet.append(right)


func _heed() -> bool:
	var chosen: bool = super()
	_hear_secret()
	return chosen


func _hear_secret() -> void: ## A last level, for whoever knows how.
	if _is_secret() or not state.flag(Gen5Funfest.VISITED) or pad.pressed.is_empty() and not pad.touched:
		return
	if not pad.hit(SECRET[_typed]):
		_typed = 0
	if pad.hit(SECRET[_typed]):
		_typed += 1
	if _typed == SECRET.size():
		_typed = -1
		_plain = SECRET_ROW
		sound(&"SEQ_SE_FLD_133")
		_point(cursor)


func _sideways(by: int) -> void:
	_set_level(clampi(_level + by, 0, int(_mission()["open"])))


func _touch() -> void:
	for level: int in int(_mission()["open"]) + 1 if cursor != NOBODY else 0:
		if pad.touched_in(Rect2i(LEVEL_AREA.position + Vector2i(level * LEVEL_APART, 0), LEVEL_AREA.size)):
			_set_level(level, true)


func _set_level(level: int, loud: bool = false) -> void:
	if _is_secret():
		return
	if loud or level != _level:
		sound(&"SEQ_SE_SELECT1")
	_level = level
	_show(cursor)


func _choose() -> Dictionary:
	await _flashed()
	var asked: Gen5Window = await _said(_filled(Line.BEGIN_ASKED, {0: _mission()["title"], 1: str(_chosen_level() + 1)}))
	var agreed: bool = await _agrees()
	Gen4Talk.drop(asked)
	if not agreed:
		_point(cursor)
		return {}
	var told: Gen5Window = await _said(texts[Line.BEGINS])
	for turn: int in STARTS / FRAMES:
		if pad.confirmed():
			break
		await stepped
	sound(&"SEQ_SE_MESSAGE")
	Gen4Talk.drop(told)
	return {"mission": _mission()["number"], "level": _chosen_level()}
