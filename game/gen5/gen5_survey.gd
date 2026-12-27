class_name Gen5Survey
extends RefCounted
## The surveys of Castelia City's statisticians (`event_survey.c`). Nobody passes by a console that is alone, so the counts
## of [method record] only come from a cartridge's save.

enum State { DONE = 1, WANTS_ANSWERS, RUNS, WITHOUT_ANSWERS }

const RECORD: String = "survey"
const QUESTION_ROW: int = 7 ## `{by the hour, answers, three of them, enough, hours}`
const ANSWER_ROW: int = 17
const HOUR: int = 3600
const DAY: int = 24
const MOST_RANK: int = 5
const NOTHING: int = 255
const EVERYONE: int = 999999

var _files: Gen4Files
var _state: Gen4State


func _init(files: Gen4Files, state: Gen4State) -> void:
	_files = files
	_state = state


func record() -> Dictionary: ## `counts`: who answered the one that runs; `asked` and `replies`: each question's of all time.
	var out: Dictionary = _state.extra.get_or_add(RECORD, {"question": 0, "answers": [NOTHING, NOTHING, NOTHING], "rank": 0, "own": {}, "since": 0})
	out.merge({"counts": [0, 0, 0], "asked": {}, "replies": {}})
	return out


func start(question: int, answers: Array, now: int) -> void:
	record().merge({"question": question, "answers": answers, "since": now, "counts": [0, 0, 0]}, true)


func clear() -> void:
	start(0, [NOTHING, NOTHING, NOTHING], 0)


func hours(now: int) -> int: ## Since it began, a day at most.
	return clampi((now - int(record().get("since", 0))) / HOUR, 0, DAY) if int(record().question) != 0 else 0


func state(question: int, now: int) -> State:
	var row: PackedByteArray = _of(question)
	if row[0] == 0:
		return State.DONE if _fewest(question) >= row[5] else State.WANTS_ANSWERS
	if question != int(record().question):
		return State.DONE if _fewest(question) >= EVERYONE else State.RUNS
	if hours(now) < row[6]:
		return State.RUNS
	return State.WITHOUT_ANSWERS if (record().counts as Array).slice(0, row[1]).any(func(count: int) -> bool: return count == 0) else State.DONE


func remaining(now: int) -> int: ## Hours, or answers.
	var question: int = record().question
	var row: PackedByteArray = _of(question)
	return maxi(row[6] - hours(now), 0) if row[0] != 0 else row[5] - _fewest(question)


func popular(question: int) -> int: ## The line of the answer given most, the first of them at a tie.
	var replies: Array = record().replies.get(str(question), [])
	return Gen5Tables.of(_files, &"survey_answers")[question * ANSWER_ROW + maxi(replies.find(replies.max()), 0)]


func _fewest(question: int) -> int:
	var row: PackedByteArray = _of(question)
	var counts: Array = range(row[1]).map(func(at: int) -> int: return int(record().asked.get(str(row[2 + at]), 0)))
	return mini(counts.min(), EVERYONE) if not counts.is_empty() else EVERYONE


func _of(question: int) -> PackedByteArray:
	return Gen5Tables.of(_files, &"survey_questions").slice(question * QUESTION_ROW, (question + 1) * QUESTION_ROW)
