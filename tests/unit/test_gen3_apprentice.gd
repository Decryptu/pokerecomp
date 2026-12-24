extends Gen3FrontierTest # Apprentice n is of class n % 10, answers to "Tn" and may bring species n * 10 + 1 to n * 10 + 10; everybody learns move n at level n * 10 and machine n teaches move 100 + n.

const Question := Gen3Apprentice.Question
const Told := Gen3Apprentice.Told

var pupil: Gen3Apprentice


class TaughtCartridge extends FrontierCartridge:
	func learnset(_number: int) -> Array:
		return range(1, 8).map(func(row: int) -> Dictionary: return {"level": row * 10, "move": row})

	func tmhm_move(number: int) -> int:
		return 100 + number

	func _field() -> Dictionary:
		return super().merged({"apprentice_texts": _texts("TEXT", 288), "apprentice_partners": _texts("SIDE", 80), "level_modes": _texts("LEVEL", 2), "apprentice_gift": _texts("GIFT", 2)})

	func _tower() -> Dictionary:
		var rows: PackedByteArray = _blank(Gen3Apprentice.COUNT * Gen3Apprentice.ROW_BYTES)
		for id: int in Gen3Apprentice.COUNT:
			var at: int = id * Gen3Apprentice.ROW_BYTES
			var name: PackedByteArray = Gen3Text.encode("T%d" % id)
			for letter: int in name.size():
				rows[at + Gen3Apprentice.NAME_AT + letter] = name[letter]
			rows.encode_u16(at + Gen3Apprentice.OT_ID_AT, 0x1200 + id)
			rows[at + Gen3Apprentice.CLASS_AT] = id % CLASSES
			for place: int in Gen3Apprentice.SPECIES:
				rows.encode_u16(at + Gen3Apprentice.SPECIES_AT + place * 2, id * 10 + place + 1)
		var sound: PackedByteArray = _blank(355)
		sound.fill(1)
		return super().merged({"apprentices": rows, "apprentice_moves": sound, "apprentice_questions": PackedByteArray([1, 1, 1, 2, 2, 2, 2, 2, 3, 0]), "first_apprentices": PackedByteArray([0, 1, 2, 3, 6, 7, 8, 9]),
			"apprentice_streaks": PackedByteArray([1, 2, 3, 4, 5, 8, 9, 10, 11, 12])})


func before_each() -> void:
	super()
	var data := TaughtCartridge.new()
	data.id = RomRegistry.EMERALD
	tower.data = data
	tower._assets = data.gen3_assets(&"battle_tower")
	pupil = Gen3Apprentice.new(tower.services, tower.avatar)
	pupil.data = data
	pupil._assets = tower._assets
	events.player_name = "ASH"


func _ask(function: int, field: int = 0, value: int = 0) -> int:
	events.var_set(0x8004, function)
	events.var_set(0x8005, field)
	events.var_set(0x8006, value)
	pupil.run("CallApprenticeFunction")
	return events.var_get(Gen3ScriptServices.VAR_RESULT)


func _meet(level: int = 1) -> void: # Up to the first question past whom to bring.
	_ask(1, level)
	_ask(3)
	for place: int in Gen3Apprentice.TEAM:
		_ask(13, place % 2, place)
		_ask(5)
	_ask(4)


func _teach(questions: Array) -> void:
	pupil.taught()["questions"] = questions.map(func(more: Dictionary) -> Dictionary: return {"kind": Question.ITEM, "mon": 0, "slot": 0, "changed": 0, "data": 0}.merged(more, true))
	pupil.taught()["answered"] = Gen3Apprentice.TEAM


func _leave(id: int, asked: int, level: int = 1) -> void:
	pupil.taught()["id"] = id
	_meet(level)
	_teach(range(asked).map(func(_day: int) -> Dictionary: return {}))
	pupil.taught()["answered"] = Gen3Apprentice.TEAM + asked
	pupil.taught()["speech"] = [0xFFFF, 0xFFFF, 0xFFFF, 0xFFFF, 0xFFFF, 0xFFFF]
	_ask(25)
	_ask(21)
	_ask(9)


func test_somebody_new_asks_for_a_level_and_then_for_a_team() -> void:
	assert_eq(_ask(0), 0)
	var id: int = pupil.taught()["id"]
	assert_true(id in [0, 1, 2, 3, 6, 7, 8, 9])
	_ask(16, 0, Gen3Apprentice.Word.NAME)
	assert_eq(tower.services.strings[0], "T%d" % id)
	_ask(1, 2)
	_ask(3)
	assert_eq([_ask(0), _ask(11)], [1, Told.SPECIES])
	_ask(14, Told.SPECIES)
	_ask(16, 0, Gen3Apprentice.Word.SPECIES)
	_ask(16, 1, Gen3Apprentice.Word.OTHER)
	_ask(16, 2, Gen3Apprentice.Word.LEVEL)
	var offered: Array = tower.services.strings.duplicate()
	assert_eq([offered[0] != offered[1], offered[2]], [true, "LEVEL1"])
	_ask(7, Gen3Apprentice.Ask.SPECIES)
	var asked: Dictionary = pupil.requests.back()
	assert_eq([asked["choices"], asked["ignore_b"]], [offered.slice(0, 2), true])
	_ask(13, 1, 0)
	assert_eq("MON%d" % pupil._species(0), offered[1])


func test_the_questions_go_round_until_the_words_to_win_with() -> void:
	for level: int in [1, 2]:
		_meet(level)
		var questions: Array = pupil.taught()["questions"]
		assert_eq(questions.size(), Gen3Apprentice.QUESTIONS)
		var gifts: Array = questions.filter(func(row: Dictionary) -> bool: return row["kind"] == Question.ITEM).map(func(row: Dictionary) -> int: return row["mon"])
		assert_true(gifts.all(func(mon: int) -> bool: return gifts.count(mon) == 1))
		var moves: Array = questions.filter(func(row: Dictionary) -> bool: return row["kind"] == Question.MOVE)
		var known: Array = range(2, 6) if level == 1 else range(3, 7)
		for row: Dictionary in moves:
			assert_false(int(row["data"]) in known)
			assert_eq(moves.filter(func(other: Dictionary) -> bool: return other["mon"] == row["mon"] and (other["slot"] == row["slot"] or other["data"] == row["data"])).size(), 1)
		_ask(9)
	_teach([])
	pupil.taught()["answered"] = Gen3Apprentice.TEAM + Gen3Apprentice.QUESTIONS
	assert_eq(_ask(11), Told.SPEECH)


func test_a_message_holds_the_script_until_it_is_read_and_if_asked_acknowledged() -> void:
	for waits_for_button: int in 2:
		_ask(8, waits_for_button, 0)
		assert_eq([pupil.waits, pupil.requests.back()["text"]], [true, "TEXT%d" % (int(pupil.taught()["id"]) * 4)])
		pupil.speaking = true
		pupil.pressed = true
		assert_eq(pupil.step(), [])
		pupil.speaking = false
		pupil.pressed = false
		assert_eq(pupil.step().size(), 1 - waits_for_button)
		pupil.pressed = true
		assert_eq(pupil.step().size(), waits_for_button)
		assert_eq(pupil.step(), [])


func test_no_two_are_told_to_hold_the_same_item() -> void:
	_meet()
	_teach([{"mon": 0}, {"mon": 1}])
	assert_eq(_ask(20, 200), 1)
	_ask(5)
	assert_eq(_ask(20, 200), 0)
	assert_eq(_ask(20, 201), 1)


func test_whoever_leaves_takes_what_they_were_told_and_makes_room_for_another() -> void:
	_meet()
	_teach([{"kind": Question.MOVE, "mon": 1, "slot": 2, "data": 150}, {"kind": Question.MOVE, "mon": 0, "slot": 0, "data": 151}, {"mon": 2}, {"kind": Question.FIRST}])
	_ask(14, Told.MOVE)
	_ask(16, 0, Gen3Apprentice.Word.MOVE)
	_ask(16, 1, Gen3Apprentice.Word.OTHER_MOVE)
	assert_eq([tower.services.strings[0], tower.services.strings[1]], ["MOVE3", "MOVE150"])
	_ask(17, 1)
	_ask(5)
	_ask(17, 0)
	_ask(5)
	_ask(20, 200)
	_ask(5)
	_ask(18, 1)
	_ask(5)
	var team: Array = range(Gen3Apprentice.TEAM).map(func(place: int) -> int: return pupil._species(place))
	var id: int = pupil.taught()["id"]
	pupil.taught()["speech"] = [1, 2, 3, 4, 5, 6]
	_ask(25)
	_ask(21)
	_ask(9)
	var left: Dictionary = Gen3Apprentice.saved(events)[0]
	assert_eq([left["id"], left["level_mode"], left["questions"], left["number"], left["player"], left["speech"]], [id, 1, 4, 1, "ASH", [1, 2, 3, 4, 5, 6]])
	assert_eq(left["party"], [{"species": team[1], "item": 0, "moves": [5, 4, 150, 2]}, {"species": team[2], "item": 200, "moves": [5, 4, 3, 2]}, {"species": team[0], "item": 0, "moves": [5, 4, 3, 2]}])
	assert_ne(pupil.taught()["id"], id)
	assert_eq(pupil.taught()["answered"], 0)


func test_the_oldest_of_four_is_forgotten() -> void:
	for id: int in 6:
		_leave(id, 1)
	assert_eq(Gen3Apprentice.saved(events).map(func(row: Dictionary) -> int: return int(row["number"])), [6, 4, 5, 3])


func test_a_former_apprentice_fights_once_the_streak_is_theirs() -> void:
	_leave(3, 1)
	for row: Array in [[0, 0, 1, false], [0, 1, 2, false], [1, 0, 2, false], [0, 0, 2, true]]: # A streak of two is theirs, alone and at level 50.
		_enter(row[0], row[1])
		state["streaks_won"][tower._here()] = row[2]
		_call("CallBattleTowerFunc", 3)
		assert_eq(tower.battle.opponent_a == Gen3Apprentice.FIRST_NUMBER, row[3], str(row))
	assert_eq(events.var_get(Gen3Facility.VAR_PERSON), 23)
	var foe: Dictionary = tower.opponent()
	assert_eq([foe["name"], foe["class"], foe["party"].size()], ["T3", 3, 3])
	var party: Array = Gen3Apprentice.saved(events)[0]["party"]
	for place: int in 3:
		var mon: Dictionary = foe["party"][place]
		assert_eq([mon["species"], mon["level"], mon["evs"], mon["personality"], mon["moves"]], [party[place]["species"], 50, [85, 85, 85, 85, 85, 85], 0x0312 + int(party[place]["species"]) + 1, party[place]["moves"]])
	assert_eq(tower._speech(400, "greet"), "TEXT%d" % (Gen3Apprentice.CHALLENGES_AT + 3))


func test_one_who_shares_none_of_the_players_pokemon_offers_to_be_their_partner() -> void:
	_leave(3, 1)
	var party: Array = Gen3Apprentice.saved(events)[0]["party"]
	for shared: bool in [true, false]:
		tower.avatar.objects.templates.assign(range(8).map(func(_place: int) -> Dictionary: return {"graphics_id": 0}))
		events.flag_set(Gen3FrontierTower.FLAG_APPRENTICE_HIDDEN)
		events.party.assign([Gen3MenuFixture.mon("A", {"species": party[1]["species"] if shared else 160}), Gen3MenuFixture.mon("B", {"species": 159})])
		_enter(2)
		_call("CallBattleTowerFunc", 10)
		assert_eq([events.flag_get(Gen3FrontierTower.FLAG_APPRENTICE_HIDDEN), tower.avatar.objects.templates[7]["graphics_id"] == 0], [shared, shared])
	var brought: Array = (state["trainers"] as Array).slice(20, 22)
	assert_ne(brought[0], brought[1])
	events.var_set(Gen3ScriptHost.VAR_LAST_TALKED, 8)
	_call("CallBattleTowerFunc", 11, 0)
	assert_eq([tower.services.strings, _requested("message").back()["text"]], [["ASH", "1", "T3"] as Array[String], "SIDE15"])
	_call("CallBattleTowerFunc", 11, 1)
	assert_eq(Array(tower.services.strings), ["MOVE%d" % party[brought[0]]["moves"][0], "MON%d" % party[brought[0]]["species"], "ASH"])
	_call("CallBattleTowerFunc", 11, 3)
	_call("CallBattleTowerFunc", 3)
	var foe: Dictionary = tower.opponent()
	assert_eq(foe["partner"]["name"], "T3")
	assert_eq(foe["partner"]["party"].map(func(mon: Dictionary) -> int: return mon["species"]), brought.map(func(place: int) -> int: return party[place]["species"]))
