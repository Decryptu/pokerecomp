class_name Gen4ScriptTelevision
extends Gen4ScriptCommands
## The script commands of Sinnoh's television (`scrcmd_tv_broadcast.c`): the sets, the reporters, and what scripts tell
## it of; and that of the groups it talks about (`scrcmd_group_connection.c`), which Johto has too.

const Interview := Gen4TelevisionShows.Interview
const REPORTERS_BANK: Dictionary = {&"diamond": 562, &"platinum": 621}
const FIRST_QUESTION: int = 2 ## The lines of [constant REPORTERS_BANK], in the segments' order.
const INTERVIEW_GIVEN: int = 3 ## `TRAINER_SCORE_EVENT_TV_INTERVIEW_GIVEN`
const WORD_AT: Dictionary[int, int] = { ## Where the player's word goes in each.
	Interview.TOWER: 4, Interview.POKEMON: 28, Interview.POKETCH: 4, Interview.CONTEST: 10, Interview.PHOTO: 2, Interview.STREET: 0, Interview.POFFIN: 2, Interview.AMITY: 36,
	Interview.HALL: 30, Interview.FACE: 0, Interview.FACE + 1: 0, Interview.FACE + 2: 0, Interview.LAST_FACE: 0, Interview.PARTNER: 22,
}
const ASKED_AT: Dictionary[int, int] = { ## What television remembers for each until it is asked about.
	Interview.TOWER: Gen4Television.TOWER_AT, Interview.CONTEST: Gen4Television.CONTEST_AT, Interview.POFFIN: Gen4Television.POFFIN_AT, Interview.AMITY: Gen4Television.AMITY_AT,
	Interview.HALL: Gen4Television.HALL_AT, Interview.PARTNER: Gen4Television.PARTNER_AT,
}
const REPORTER_AT: Dictionary[int, Array] = {4: [37, 61, 1, 15], 5: [25, 36, 0, 14], 6: [59, 61, 1, 15], 2: [72, 36, 0, 14], 3: [72, 36, 0, 14]} ## By the Frontier's facility: x, z, facing and movement type.
const REPORTER_AT_TOWER: Array[int] = [47, 21, 0, 14]
const NO_NAME: int = 1
const NAME_KNOWN: int = 2
const MANY_GROUPS: int = 4 ## HeartGold's people ask how many others the player could join.


func _names() -> Gen4ScriptNames:
	return host.helper(Gen4ScriptNames) as Gen4ScriptNames


func cmd_call_tv_broadcast(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var guide := Gen4TelevisionGuide.new(_names())
	match values[0]:
		0:
			set_result(values[1], guide.television.status())
		1:
			_tell(values[2], values[3], Vector2i(Gen4TelevisionGuide.FRAMING_BANK[field.family], guide.framing(values[1])))
		2:
			guide.television.finish()
		3:
			_tell(values[2], values[3], guide.show(values[1]))
		4:
			_tell(values[1], values[2], Vector2i(Gen4TelevisionGuide.COMMERCIAL_BANK[field.family], guide.commercial()))
		5:
			set_result(values[3], guide.pending(values[1] != 0, values[2] != 0))
		6:
			set_result(values[1], guide.next())
	return false


func _tell(bank: int, line: int, what: Vector2i) -> void:
	set_result(bank, what.x)
	set_result(line, what.y)


# --- The reporters -----------------------------------------------------------------------------------------------

func cmd_check_tv_interview_eligible(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var television := Gen4Television.new(state)
	set_result(values[1], television.welcomes(values[0]) and _has_news(values[0], television))
	return false


func _has_news(segment: int, television: Gen4Television) -> bool:
	if ASKED_AT.has(segment):
		return television.bytes[ASKED_AT[segment]] != 0
	match segment:
		Interview.POKETCH:
			return Gen4PoketchRecord.of(state)["on"]
		Interview.PHOTO:
			return not _own_photo().is_empty()
	return true


func _own_photo() -> Dictionary:
	var photos: Array = state.extra.get("dress_up_photos", [])
	return photos[0] if not photos.is_empty() else {}


func _lead() -> Dictionary: ## `Party_FindFirstNonEggMon`
	var hatched: Array = state.party.filter(func(mon: Dictionary) -> bool: return not mon["egg"])
	return hatched[0] if not hatched.is_empty() else {}


func cmd_call_tv_interview(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	if values[0] == 0:
		_ask(values[1])
		_tell(values[2], values[3], Vector2i(REPORTERS_BANK[field.family], values[1] + FIRST_QUESTION))
	else:
		_answer(values[1], values[2])
		Gen4FieldRecords.score(state, field.family, INTERVIEW_GIVEN)
	return false


func _ask(segment: int) -> void: ## `TVInterview_LoadMessage`
	var bytes: PackedByteArray = Gen4Television.new(state).bytes
	match segment:
		Interview.POKEMON:
			_names().write(0, _names().species_name(int(_lead().get("species", 0))))
		Interview.POKETCH:
			_names().write(0, _names().of(&"poketch", _poketch_app()))
		Interview.AMITY, Interview.HALL:
			_names().write(0, _names().species_name(bytes.decode_u16(int(ASKED_AT[segment]) + 2)))
		Interview.PARTNER:
			_names().write(0, Gen4Television.name_in(bytes, Gen4Television.PARTNER_AT + 6, 8))


func _poketch_app() -> int:
	return int(Gen4PoketchRecord.of(state)["app"])


func _answer(segment: int, word: int) -> void: ## `TVInterview_SaveResponse`; the street's asks for a type instead of a word.
	if not WORD_AT.has(segment):
		return
	var television := Gen4Television.new(state)
	var body := PackedByteArray()
	if ASKED_AT.has(segment):
		body = television.take(ASKED_AT[segment], WORD_AT[segment])
	body.resize(Gen4Television.BODY)
	match segment:
		Interview.POKEMON:
			Gen4TelevisionNews.write_mon(body, 0, field.data, _lead())
			Gen4TelevisionNews.write_nickname(body, 5, 6, field.data, _lead())
		Interview.POKETCH:
			body.encode_s32(0, _poketch_app())
		Interview.PHOTO:
			body.encode_u16(0, int(_own_photo()["mon"]["species"]))
	body.encode_u16(WORD_AT[segment], word)
	television.tell(Gen4Television.Kind.INTERVIEWS, segment, body)


func cmd_get_battle_frontier_reporter_position(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var place: Array = REPORTER_AT.get(Gen4Television.new(state).bytes[Gen4Television.PARTNER_AT + 1], REPORTER_AT_TOWER)
	for index: int in place.size():
		set_result(values[index], place[index])
	return false


# --- What scripts tell -------------------------------------------------------------------------------------------

func cmd_save_tv_segment_hidden_item(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	Gen4TelevisionNews.found(state, values[0], int(field.header.label))
	return false


func cmd_2b8(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## Told by the Name Rater.
	Gen4TelevisionNews.renamed(state, field.data, state.party[values[0]])
	return false


func cmd_save_tv_segment_pokemon_storage_bulletin(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	Gen4TelevisionNews.stored(state, field.data)
	return false


func cmd_save_tv_segment_home_and_manor_no_furniture(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	Gen4TelevisionNews.furnished(state)
	return false


func cmd_save_tv_segment_home_and_manor(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	Gen4TelevisionNews.furnished(state, values[0])
	return false


func cmd_27c(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## Of a stroll in Amity Square.
	if values[0] == 0:
		Gen4TelevisionNews.strolled(state, field.data, state.party[values[1]])
	else:
		Gen4TelevisionNews.picked_up(state, values[1], values[0] == 2)
	return false


# --- Groups ------------------------------------------------------------------------------------------------------

func cmd_do_group_connection_action(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var groups := Gen4RecordGroups.new(state)
	match values[0]:
		0:
			set_result(values[2], groups.exists(values[1]))
		1:
			set_result(values[2], groups.is_current(values[1]))
		2:
			_names().write(values[2], groups.name_of(values[1]))
		3:
			_names().write(values[2], groups.leader_of(values[1]))
		4:
			field.run_task(_name_group.bind(values[1]))
			return true
		5:
			var switched: bool = groups.exists(Gen4RecordGroups.Entry.CURRENT)
			groups.join(values[1])
			if switched:
				Gen4TelevisionNews.grouped(state, false, groups.name_of(Gen4RecordGroups.Entry.CURRENT))
		6:
			groups.found()
			Gen4TelevisionNews.grouped(state, true, groups.name_of(Gen4RecordGroups.Entry.CURRENT))
		7:
			set_result(values[1], groups.others() >= MANY_GROUPS)
	return false


func _name_group(into: int) -> void:
	var told: Variant = await field.ask({"kind": "naming", "what": "group"})
	var name: String = told if told is String else ""
	var groups := Gen4RecordGroups.new(state)
	if name == "" or groups.knows(name):
		set_result(into, NO_NAME if name == "" else NAME_KNOWN)
		return
	groups.rename(name)
	set_result(into, 0)
