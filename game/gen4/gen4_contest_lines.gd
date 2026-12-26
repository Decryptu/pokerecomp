class_name Gen4ContestLines
extends RefCounted
## What is said during the acting round: the contest's own lines and those of the moves' effects, with the names, the
## numbers and the judges each wants (`ov17_0224290C`, `sActingCompetitionMessages`).

enum Line {
	CHOOSE_JUDGE = 0, CHOOSE_MOVE = 1, LAST_MOVE = 2, PERFORMED = 3, CROWDED = 4, SUITS = 11, JARS = 17, EXCITED = 24, WILD = 25, NOTICED = 30,
	LOWEST_FIRST = 68, OVER = 69, PRACTICE_BEGINS = 71,
}

const IMPRESSED: Array[int] = [9, 6, 7, 8] ## By how many performed for the judge.
const BEGINS: Array[int] = [40, 39, 35, 37, 38] ## By the kind of contest.
const NOTICE: Array[int] = [0, 20, 50, 90] ## The most a turn may bring for each of the first four lines about the player's.
const EFFECT_TEXTS: Dictionary[StringName, int] = {&"diamond": 198, &"platinum": 211}
const LINES_AT: int = 6 ## In a row of `sContestEffects`, five times a text and how to fill it in.
const NO_LINE: int = 0xFFFF
const FORMATS: Dictionary[int, int] = {Line.CHOOSE_JUDGE: 5, Line.CHOOSE_MOVE: 5, Line.LAST_MOVE: 5, Line.PERFORMED: 27, Line.WILD: 5}
const JUDGE_FORMAT: int = 6
const WHO_FORMAT: int = 2
const SLOTS: Dictionary[int, Array] = { ## What goes into each slot, by format.
	2: [&"who"], 3: [&"other"], 4: [&"move"], 5: [&"number"], 6: [&"judge"], 7: [&"who", &"other"], 8: [&"who", &"move"], 9: [&"who", &"number"],
	10: [&"who", &"judge"], 11: [&"other", &"who"], 12: [&"other", &"move"], 13: [&"other", &"number"], 14: [&"other", &"who"], 15: [&"move", &"who"],
	16: [&"move", &"other"], 17: [&"move", &"number"], 18: [&"move", &"who"], 19: [&"number", &"who"], 20: [&"number", &"other"], 21: [&"number", &"move"],
	22: [&"number", &"who"], 23: [&"judge", &"who"], 24: [&"judge", &"other"], 25: [&"judge", &"move"], 26: [&"judge", &"number"],
	27: [&"who", &"judge", &"move"],
}

var _contest: Gen4SuperContest
var _lines: PackedStringArray
var _effects: PackedStringArray
var _table: PackedByteArray


func _init(contest: Gen4SuperContest) -> void:
	_contest = contest
	_lines = contest.lines
	_effects = contest.data.gen4_text(EFFECT_TEXTS[contest.family])
	_table = Gen4Tables.of(contest.files, &"contest_effects")


func line(number: int, words: Dictionary = {}, group: Array = []) -> String:
	if number in IMPRESSED:
		var slots: Dictionary = {0: _contest.judge_name(words[&"judge"])}
		for member: Dictionary in group:
			slots[slots.size()] = _contest.nickname(member["who"])
		return Gen4Text.filled(_lines[number], slots)
	var format: int = FORMATS.get(number, 0)
	if number >= Line.SUITS and number < Line.EXCITED:
		format = JUDGE_FORMAT
	elif number >= Line.NOTICED and number <= Line.NOTICED + NOTICE.size():
		format = WHO_FORMAT
	return _fill(_lines[number], format, words)


func effect(of: int, variant: int, words: Dictionary) -> String: ## `Contest_GetEffectActingMessage`, "" when it says nothing.
	var at: int = of * Gen4ContestActing.EFFECT_ROW + LINES_AT + variant * 4
	var number: int = _table.decode_u16(at)
	return "" if number == NO_LINE else _fill(_effects[number], _table[at + 2], words)


func begins() -> String:
	return line(Line.PRACTICE_BEGINS if _contest.practice() else BEGINS[_contest.kind])


func noticed(who: int, score: int) -> String: ## `ov17_0224314C`: how the player's turn was received.
	return line(Line.NOTICED + NOTICE.filter(func(most: int) -> bool: return score > most).size(), {&"who": who})


func _fill(text: String, format: int, words: Dictionary) -> String:
	var slots: Dictionary = {}
	for word: StringName in SLOTS.get(format, []):
		slots[slots.size()] = _word(word, int(words[word]))
	return Gen4Text.filled(text, slots)


func _word(word: StringName, value: int) -> String:
	match word:
		&"who", &"other":
			return _contest.nickname(value)
		&"move":
			return _contest.data.gen4_names(&"move_names")[value]
		&"judge":
			return _contest.judge_name(value)
	return str(value)
