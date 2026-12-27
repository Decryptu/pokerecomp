class_name Gen5ScriptSurvey
extends Gen5ScriptCommands
## The commands of the statisticians and their surveys, see [Gen5Survey].

const RANKS: Dictionary[StringName, int] = {Gen5Layout.FIRST: 372, Gen5Layout.SECOND: 377} ## The board's first line.
const BOARD_AT := Vector2i(1, 1)
const BOARD: Array[Vector2i] = [Vector2i(30, 4), Vector2i(30, 8)] ## Without a rank and with one.
const BOARD_SLOT: int = 0


func _survey() -> Gen5Survey:
	return Gen5Survey.new(field.files, state)


func _now() -> int:
	return int(Time.get_unix_time_from_datetime_dict(today()))


func do_survey_start(values: PackedInt32Array) -> void:
	_survey().start(values[0], Array(values.slice(1, 4)), _now())


func do_survey_clear(_values: PackedInt32Array) -> void:
	_survey().clear()


func get_survey_get_rank(_values: PackedInt32Array) -> int:
	return _survey().record().rank


func do_survey_raise_rank(_values: PackedInt32Array) -> void:
	var record: Dictionary = _survey().record()
	record.rank = mini(int(record.rank) + 1, Gen5Survey.MOST_RANK)


func do_survey_write_own_answer(values: PackedInt32Array) -> void:
	_survey().record().own[str(values[0])] = values[1]


func get_survey_get_question_state(values: PackedInt32Array) -> int:
	return _survey().state(values[0], _now())


func get_survey_get_current_question_id(_values: PackedInt32Array) -> int:
	return _survey().record().question


func get_survey_get_current_answer_id(_values: PackedInt32Array) -> Array:
	return _survey().record().answers


func get_survey_get_current_remaining(_values: PackedInt32Array) -> int:
	return _survey().remaining(_now())


func get_survey_get_time(_values: PackedInt32Array) -> int:
	return _survey().hours(_now())


func get_survey_get_popular_option_message_id(values: PackedInt32Array) -> int:
	return _survey().popular(values[0])


func cmd_survey_show_rank_message(context: Gen5ScriptContext, _values: PackedInt32Array) -> bool:
	var rank: int = _survey().record().rank
	host.names[0] = state.player_name
	var words := host.helper(Gen5ScriptWords) as Gen5ScriptWords
	words.do_word_passerby_count(PackedInt32Array([1]))
	words.do_word_thanked_count(PackedInt32Array([2]))
	field.put({"kind": "note", "slot": BOARD_SLOT, "at": BOARD_AT, "size": BOARD[mini(rank, 1)], "text": host.text(context.bank, RANKS[field.family] + rank)})
	field.ask({"kind": "wait_key", "window": &"note"}, func(_answer: Variant) -> void:
		field.put({"kind": "close_note", "slot": BOARD_SLOT}))
	return hold(func() -> bool: return not field.asking)
