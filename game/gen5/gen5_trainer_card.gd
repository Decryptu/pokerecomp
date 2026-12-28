class_name Gen5TrainerCard
extends RefCounted
## What the trainer card says and counts.

enum Row {
	ID, TIME, STARTED, START_DATE, DEBUT, DEBUT_DATE, LINKED, BATTLES, WINS, LOSSES, TRADES, WILD, TRAINERS, PASSERSBY, FEELINGS, POWERS, MISSIONS, FILMS,
	MUSICALS, TOURNAMENT, AVENUE, CUSTOMERS, TRANSFER, BATTLE_TEST,
}
const TEXTS: Array[int] = [187, 379]
const LATER_LABELS: int = 4 ## More of them in the sequels, before all the other texts.
const COLON: int = 23
const NEVER: int = 24
const NATURES: int = 31
const MONEY: int = 57
const MONEY_DIGITS: int = 7
const DAY: int = 58
const MOMENT: int = 59
const LEADERS: int = 61
const BADGES: int = 88
const LABELS: Dictionary[Row, int] = {
	Row.ID: 5, Row.TIME: 6, Row.STARTED: 7, Row.DEBUT: 8, Row.LINKED: 9, Row.BATTLES: 10, Row.WINS: 11, Row.LOSSES: 12, Row.TRADES: 13, Row.WILD: 14,
	Row.TRAINERS: 15, Row.PASSERSBY: 16, Row.FEELINGS: 17, Row.POWERS: 18, Row.MISSIONS: 22, Row.FILMS: 23, Row.MUSICALS: 19, Row.TOURNAMENT: 24,
	Row.AVENUE: 25, Row.CUSTOMERS: 26, Row.TRANSFER: 20, Row.BATTLE_TEST: 21,
}
const SUMS: Dictionary[Row, Array] = { ## Of [Gen5Counts].
	Row.LINKED: [12, 13, 16, 17, 36, 37, 90], Row.BATTLES: [13, 17, 37], Row.WINS: [14, 18, 38], Row.LOSSES: [15, 19, 39], Row.TRADES: [12, 16, 36, 90],
	Row.WILD: [5], Row.TRAINERS: [6], Row.FEELINGS: [113], Row.MUSICALS: [114, 116], Row.TRANSFER: [120], Row.BATTLE_TEST: [121], Row.FILMS: [131],
	Row.CUSTOMERS: [127],
}
const FUNFEST: int = 0x986 ## The flag of the first.
const RIGHT: int = 216
const EDGE: int = 208
const ID_RIGHT: int = 96
const HOURS_RIGHT: int = 197
const COLON_AT: int = 198
const MOST_HOURS: int = 999
const GREETING: String = "gear_phrases" ## In [member Gen4State.extra], the first of them,
const GREETING_LINE: int = 1 ## which is this one until the player makes another.
const GREETING_WORD := Vector2i(4, 29)
const LOOK_ROW: int = 4
const LOOK_NAME: int = 2 ## Where the name of the class of trainers is.
const LOOKS_EACH: int = 8
const FULL_POWER: int = 30
const KEPT: String = "trainer_case" ## In [member Gen4State.extra]: `signature`, `blinks`, `nature`.

var kept: Dictionary
var _data: GameData
var _state: Gen4State
var _texts: PackedStringArray
var _shift: int


func _init(data: GameData, state: Gen4State) -> void:
	_data = data
	_state = state
	kept = state.extra.get_or_add(KEPT, {})
	var second: bool = Gen5Layout.family(data.id) == Gen5Layout.SECOND
	_texts = data.gen4_text(TEXTS[int(second)])
	_shift = LATER_LABELS * int(second)


static func stars(dex: Gen5Dex, state: Gen4State) -> int: ## The League, the Pokédex, then what each pair of games asks for.
	var feats: Dictionary = state.extra.get("feats", {})
	return int(state.flag(Gen5ScriptProgress.HALL_OF_FAME)) + int(Gen5Rating.complete(dex, Gen5Rating.Whole.NATIONAL)) \
			+ int(int(feats.get("white_power", 0)) >= FULL_POWER and int(feats.get("black_power", 0)) >= FULL_POWER) \
			+ int(feats.get("tournament", false)) + int(feats.get("films", false))


func label(line: int) -> String:
	return _texts[line]


func said(line: int, with: Dictionary = {}) -> String: ## A text of the first pair's that comes after the labels.
	return Gen4Text.filled(_texts[line + _shift], with)


func nature() -> String:
	return said(NATURES + int(kept.get("nature", 0)))


func next_nature() -> void:
	kept["nature"] = (int(kept.get("nature", 0)) + 1) % MonRecord.NATURES


func look() -> String: ## As others see the player; nobody but a trainer before the first choice.
	var number: int = int(_state.extra.get("look", 0)) * LOOK_ROW + LOOK_NAME if _state.extra.has("look_seen") else -1
	var names: PackedStringArray = _data.gen4_text(Gen5Records.bank_number(_data.id, &"trainer_classes"))
	return names[Gen5Tables.of(_data.gen4_files(), &"union_looks")[number] if number >= 0 else 0]


func next_look() -> void:
	_state.extra["look"] = LOOKS_EACH * _state.gender + (int(_state.extra.get("look", 0)) + 1) % LOOKS_EACH
	_state.extra["look_seen"] = true


func greeting() -> Gen5Sentence:
	var row: Dictionary = (_state.extra.get(GREETING, {}) as Dictionary).get("0", {})
	var out := Gen5Sentence.new()
	out.kind = row.get("kind", Gen5Sentence.List.MEETING)
	out.line = row.get("line", GREETING_LINE)
	out.words.assign(row.get("words", [Gen5Words.number(_data, GREETING_WORD.x, GREETING_WORD.y), Gen5Sentence.NONE]))
	return out


func money() -> String:
	return said(MONEY, {0: str(_state.money).lpad(MONEY_DIGITS)})


func date(row: Array, line: int = DAY) -> String: ## `[year, month, day, hour, minute]`
	var hour: Array = row.slice(3).map(func(part: float) -> String: return "%02d" % part)
	return said(line, {0: str(int(row[0])), 1: str(int(row[1])), 2: str(int(row[2]))}.merged({3: hour[0], 4: hour[1]} if hour.size() == 2 else {}))


## The rows of the back, each `[label, [text, its right end], …]`.
func rows() -> Array[Array]:
	var out: Array[Array] = []
	for row: Row in _shown():
		out.append([_label_of(row)] + _figures(row))
	return out


func _shown() -> Array[Row]:
	var out: Array[Row] = []
	out.assign(range(Row.PASSERSBY))
	if _state.extra.get("c_gear", false):
		out.append_array([Row.FEELINGS, Row.PASSERSBY] as Array[Row])
	if _state.flag(FUNFEST) if _shift > 0 else _powers() > 0:
		out.append(Row.POWERS)
	out.append_array(([Row.MUSICALS, Row.TRANSFER, Row.BATTLE_TEST] as Array[Row]).filter(_any))
	if _shift > 0:
		if _state.flag(FUNFEST):
			out.append(Row.MISSIONS)
		out.append_array(([Row.FILMS, Row.TOURNAMENT] as Array[Row]).filter(_any))
		if _any(Row.CUSTOMERS):
			out.append_array([Row.AVENUE, Row.CUSTOMERS] as Array[Row])
	return out


func _any(row: Row) -> bool:
	return _count(row) > 0


func _label_of(row: Row) -> String:
	var avenue: Dictionary = _state.extra.get(Gen5Avenue.RECORD, {})
	return Gen4Text.filled(label(LABELS[row]), {7: avenue.get("name", "")}) if LABELS.has(row) else ""


func _count(row: Row) -> int:
	match row:
		Row.PASSERSBY:
			return _state.extra.get("passersby", 0)
		Row.POWERS:
			return _powers()
		Row.MISSIONS:
			return (_state.extra.get(Gen5Funfest.RECORD, {}) as Dictionary).get("completed", 0)
		Row.TOURNAMENT:
			return mini(range(Gen5Tournament.RECORDS).reduce(func(sum: int, cup: int) -> int:
				return sum + int(((_state.extra.get("tournament", {}) as Dictionary).get("wins", {}) as Dictionary).get(str(cup), 0)), 0), Gen5Tournament.MOST_WINS)
	return SUMS[row].reduce(func(sum: int, id: int) -> int: return sum + Gen5Counts.of(_state, id), 0)


func _figures(row: Row) -> Array:
	match row:
		Row.ID:
			return [["%05d" % (_state.trainer_id & 0xFFFF), ID_RIGHT]]
		Row.TIME:
			var minutes: int = _state.play_seconds / 60
			var colon: String = said(COLON)
			return [["%02d" % (minutes % 60), RIGHT], [str(mini(minutes / 60, MOST_HOURS)), HOURS_RIGHT], [colon, COLON_AT + Gen5Font.of(_data).text_width(colon)]]
		Row.START_DATE:
			return [[date(_state.extra.get("started", [0, 0, 0])), RIGHT]]
		Row.DEBUT_DATE:
			var debut: Array = _state.extra.get("completed", [])
			return [[said(NEVER) if debut.is_empty() else date(debut, MOMENT), RIGHT]]
		Row.STARTED, Row.DEBUT, Row.AVENUE:
			return []
	return [[str(_count(row)), EDGE]]


func _powers() -> int: ## Those that the levels of the Entralink open.
	var feats: Dictionary = _state.extra.get("feats", {})
	var powers := Gen5PassPowers.new(_data.gen4_files())
	return range(powers.count()).filter(func(number: int) -> bool:
		var levels: Array = powers.row(number).levels
		return levels[0] <= int(feats.get("white_power", 0)) and levels[1] <= int(feats.get("black_power", 0))).size()


func leader(number: int) -> Array[String]: ## Where they lead, who they are, and what they say.
	return _three(said.bind({}), LEADERS + number * 3)


func badge(number: int) -> Array[String]: ## Its name with the day of its award, whom it makes obey, and the rest of that.
	var day: Array = (_state.extra.get("badge_dates", {}) as Dictionary).get(str(number), [2000, 0, 0])
	return _three(said.bind({0: str(day[0]), 1: str(day[1]), 2: str(day[2])}), BADGES + (number - int(_shift > 0)) * 3)


static func _three(text: Callable, first: int) -> Array[String]:
	var out: Array[String] = []
	for line: int in 3:
		out.append(text.call(first + line))
	return out
