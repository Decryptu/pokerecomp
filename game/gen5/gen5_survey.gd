class_name Gen5Survey
extends RefCounted
## The surveys of Castelia City's statisticians (`event_survey.c`): one runs for some hours or until enough passers-by have
## answered it, and nobody passes by a console that is alone.

enum State { DONE = 1, WANTS_ANSWERS, RUNS, WITHOUT_ANSWERS }

const RECORD: String = "survey"
const QUESTION_ROW: int = 7 ## `{by the hour, answers, three of them, enough, hours}`
const ANSWER_ROW: int = 17
const HOUR: int = 3600
const DAY: int = 24
const MOST_RANK: int = 5
const NOTHING: int = 255

var _files: Gen4Files
var _state: Gen4State


func _init(files: Gen4Files, state: Gen4State) -> void:
	_files = files
	_state = state


func record() -> Dictionary:
	return _state.extra.get_or_add(RECORD, {"question": 0, "answers": [NOTHING, NOTHING, NOTHING], "rank": 0, "own": {}, "since": 0})


func start(question: int, answers: Array, now: int) -> void:
	record().merge({"question": question, "answers": answers, "since": now}, true)


func clear() -> void:
	start(0, [NOTHING, NOTHING, NOTHING], 0)


func hours(now: int) -> int: ## Since it began, a day at most.
	return clampi((now - int(record().get("since", 0))) / HOUR, 0, DAY) if int(record().question) != 0 else 0


func state(question: int, now: int) -> State:
	if _of(question)[0] == 0:
		return State.WANTS_ANSWERS
	return State.WITHOUT_ANSWERS if question == int(record().question) and hours(now) >= _of(question)[6] else State.RUNS


func remaining(now: int) -> int: ## Hours, or answers.
	var row: PackedByteArray = _of(int(record().question))
	return maxi(row[6] - hours(now), 0) if row[0] != 0 else int(row[5])


func popular(question: int) -> int: ## The answer given most, which is the first of them as long as there is none.
	return Gen5Tables.of(_files, &"survey_answers")[question * ANSWER_ROW]


func _of(question: int) -> PackedByteArray:
	return Gen5Tables.of(_files, &"survey_questions").slice(question * QUESTION_ROW, (question + 1) * QUESTION_ROW)
