extends GutTest

const ROUTE: int = 3 # Map sections: the player's route,
const TOWN: int = 5 # another place,
const NOWHERE: int = 88 # and the one without a name.
const HEADERS: Dictionary = {0: [ROUTE, 3], 1: [TOWN, 2], 2: [ROUTE, 4]} # Map number to section and type; the last is a cave.
const ALWAYS: int = 0xFFFF
const LEADER_ROW: int = 65
const STORY: int = 0x20
const HEARD: int = 0x21

var data: Cartridge
var events: Gen3EventData
var rematches: Gen3Rematches


class Cartridge extends Gen3MenuFixture:
	func world_map_header(_group: int, number: int) -> Dictionary:
		var row: Array = HEADERS.get(number, [0, 0])
		return {"region_map_section": row[0], "map_type": row[1]}

	func trainer(number: int) -> Dictionary:
		return {"name": "T%d" % number, "class_name": "CLASS", "picture": number, "party": [{"species": number, "level": 5}]}

	func world_encounter(method: StringName, _group: int, _number: int, _variant: int = 0) -> Dictionary:
		return {"slots": [{"species": 77, "chance": 100, "min_level": 1, "max_level": 1}]} if method == &"land" else {}


func before_each() -> void:
	_cartridge(RomRegistry.EMERALD)


func _cartridge(game: StringName) -> void:
	data = Cartridge.new()
	data.id = game
	data.generation = RomRegistry.GEN3
	var layout := PackedByteArray()
	layout.resize(28 * 15)
	data.sections[&"region_map"] = Gen3Assets.from_runs({"layout": layout})
	data.sections[&"match_call"] = Gen3Assets.from_runs(_ruby_runs() if game == RomRegistry.RUBY else _emerald_runs())
	events = Gen3MenuFixture.events_for(data)
	rematches = Gen3Rematches.new(data, events)


func _team(row: int, index: int) -> int: # Three teams a row.
	return row * 10 + 1 + index


func _rows(count: int) -> PackedByteArray:
	var out: Array = []
	for row: int in count:
		out.append_array([_team(row, 0), _team(row, 1), _team(row, 2), 0, 0, 0, row % 2, 0])
	return _halves(out)


func _halves(values: Array) -> PackedByteArray:
	var out := PackedByteArray()
	for value: int in values:
		out.append_array([value & 0xFF, value >> 8])
	return out


func _page(words: String) -> PackedByteArray:
	var out := PackedByteArray()
	for part: int in 4:
		out.append_array(Gen3Text.encode("%s%d" % [words, part]))
	return out


func _said(words: String, header: Array) -> PackedByteArray:
	return _halves(header) + Gen3Text.encode(words)


func _emerald_runs() -> Dictionary:
	var callers: Array = []
	for row: int in Gen3Rematches.SPECIAL_ROW:
		callers.append_array([row, 0, 0x101, 0x101, 0x101, 0x101, 7, 0x101, 0x201, 0])
	return {
		"rematches": _rows(78), "callers": _halves(callers), "check_0": _page("ROW"), "check_%d" % LEADER_ROW: _page("LEADER"),
		"contact_0": PackedByteArray([Gen3MatchCall.Kind.NPC, TOWN]) + _halves([STORY]), "contact_0_about": Gen3Text.encode("PRES"), "contact_0_name": Gen3Text.encode("STONE"),
		"contact_0_call_0": _said("HELLO", [ALWAYS, ALWAYS]), "contact_0_call_1": _said("NEWS", [STORY + 5, HEARD]),
		"contact_1": PackedByteArray([Gen3MatchCall.Kind.RIVAL, 1]) + _halves([ALWAYS]), "contact_1_about": Gen3Text.encode("RIVAL"), "contact_1_name": Gen3Text.encode("MAX"),
		"contact_2": PackedByteArray([Gen3MatchCall.Kind.LEADER, TOWN]) + _halves([ALWAYS, LEADER_ROW]), "contact_2_about": Gen3Text.encode("ROCK"),
		"contact_2_call_0": _said("FIRST", [ALWAYS, ALWAYS]), "contact_2_call_1": _said("LATER", [STORY, ALWAYS]), "contact_2_call_2": _said("LEAGUE", [0xFFFE, ALWAYS]),
		"contact_2_call_3": _said("AGAIN", [ALWAYS, ALWAYS]), "contact_2_call_4": _said("COME", [ALWAYS, ALWAYS]), "contact_2_call_5": _said("STRONG", [ALWAYS, ALWAYS]),
		"special_0": _halves([0, 40, ALWAYS]) + _page("OLD"), "special_1": _halves([0, 41, HEARD]) + _page("NEW"),
		"say_request_1_1": PackedByteArray([0, 1, 0xFF]) + Gen3Text.encode("HERE"), "say_request_2_1": PackedByteArray([0, 1, 0xFF]) + Gen3Text.encode("THERE"),
		"say_battle_1_1": PackedByteArray([0, 2, 3]) + Gen3Text.encode("CHAT"), "say_general_1_1": PackedByteArray([0, 0xFF, 0xFF]) + Gen3Text.encode("CHAT"),
		"say_general_3_7": PackedByteArray([0, 4, 5, 0xFD, 3, 0, 0xFD, 4, 0xFF]), "facility_0": Gen3Text.encode("TOWER"),
		"text_no_signal": Gen3Text.encode("NO SIGNAL"), "text_unknown": Gen3Text.encode("UNKNOWN"), "text_close_by": Gen3Text.encode("CLOSE BY"),
		"text_strategy": Gen3Text.encode("S"), "text_pokemon": Gen3Text.encode("P"), "text_introduction": Gen3Text.encode("I"), "call_palette": Gen3MenuFixture._blank(0x20),
	}


func _ruby_runs() -> Dictionary:
	return {"rematches": _rows(56), "leaders": _halves([700, TOWN, 701, TOWN]), "check_0": _page("ROW"), "check_57": _page("LEADER")}


func _beat(trainer: int) -> void:
	events.flag_set(Gen3TrainerBattle.TRAINER_FLAGS_START + trainer)


func _badges(count: int) -> void:
	for index: int in count:
		events.flag_set(Gen3MapSpecials.FIRST_BADGE[rematches.engine] + index)


func _names(model: Gen3MatchCall) -> Array:
	return model.contacts().map(func(contact: Dictionary) -> String: return contact["name"])


func _named(model: Gen3MatchCall, name: String) -> Dictionary:
	return model.contacts().filter(func(contact: Dictionary) -> bool: return contact["name"] == name)[0]


func test_a_won_battle_registers_whoever_has_a_rematch_row() -> void:
	rematches.register(_team(2, 0))
	assert_false(rematches.registered(2), "Not before the PokéNav can call.")
	events.flag_set(Gen3Rematches.HAS_MATCH_CALL)
	rematches.register(_team(2, 0))
	rematches.register(9999)
	assert_true(rematches.registered(2))
	assert_eq(events.registered_trainers.size(), 1, "A stranger is not registered.")


func test_a_rematch_brings_the_first_team_not_beaten_yet() -> void:
	rematches.ask(4)
	assert_eq(rematches.wants(4), 0, "Nobody asks before the first battle.")
	_beat(_team(4, 0))
	rematches.ask(4)
	assert_true(rematches.should_try(_team(4, 0)))
	assert_eq(rematches.opponent(_team(4, 0)), _team(4, 1))
	_beat(_team(4, 1))
	rematches.finished(_team(4, 1))
	assert_false(rematches.is_ready(_team(4, 1)))
	assert_eq(rematches.opponent(_team(4, 0)), _team(4, 2))
	_beat(_team(4, 2))
	assert_eq(rematches.opponent(_team(4, 0)), _team(4, 2), "The last team comes back for ever.")


func test_the_field_tells_the_rematches_how_battles_ended() -> void:
	var host: Gen3ScriptHost = Gen3FieldFixture.stand(RomRegistry.EMERALD, events).host
	host.rematches = rematches
	events.flag_set(Gen3Rematches.HAS_MATCH_CALL)
	host.battle.opponent_a = _team(2, 0)
	host.finish_battle(Gen3TrainerBattle.Outcome.WON)
	assert_true(rematches.registered(2))
	rematches.ask(2)
	host.battle.mode = Gen3TrainerBattle.Mode.REMATCH
	host.battle.opponent_a = rematches.opponent(_team(2, 0))
	host.finish_battle(Gen3TrainerBattle.Outcome.WON)
	assert_eq([rematches.wants(2), rematches.won(2)], [0, 2])


func test_steps_and_badges_make_trainers_ask() -> void:
	for row: int in Gen3Rematches.SPECIAL_ROW:
		_beat(_team(row, 0))
		events.registered_trainers[_team(row, 0)] = true
	rematches.step()
	assert_false(events.registered_trainers.has(Gen3Rematches.WALKED), "Four badges are too few.")
	_badges(5)
	for at: int in 254:
		rematches.step()
	rematches.entered([0, 0])
	assert_false(rematches.anybody_waiting([0, 0]))
	rematches.step()
	rematches.entered([0, 0])
	assert_true(rematches.anybody_waiting([0, 0]))
	assert_false(rematches.anybody_waiting([0, 1]), "Only the map that was entered.")
	assert_eq(events.registered_trainers[Gen3Rematches.WALKED], 0)


func test_what_trainers_want_survives_a_save() -> void:
	_beat(_team(4, 0))
	events.registered_trainers[_team(4, 0)] = true
	rematches.ask(4)
	events.registered_trainers = Gen3Mon.integers(JSON.parse_string(JSON.stringify(events.registered_trainers)))
	assert_true(rematches.registered(4))
	assert_eq(rematches.wants(4), 1)


func test_the_list_has_the_storys_people_first() -> void:
	events.gender = 1
	events.registered_trainers[_team(3, 0)] = true
	events.registered_trainers[_team(LEADER_ROW, 0)] = true
	var model := Gen3MatchCall.new(data, events)
	assert_eq(_names(model), ["MAX", "T651", "T31"], "A leader is listed once, by the contact.")
	events.flag_set(STORY)
	events.gender = 0
	assert_eq(_names(model), ["STONE", "T651", "T31"])
	assert_eq(_named(model, "T31")["section"], TOWN)


func test_ruby_lists_who_was_beaten() -> void:
	_cartridge(RomRegistry.RUBY)
	_beat(_team(0, 0))
	_beat(701)
	var model := Gen3MatchCall.new(data, events)
	assert_eq(_names(model), ["T1", "T701"])
	rematches.ask(0)
	assert_eq(model.contacts().map(model.ready), [true, false])
	assert_eq(model.check(_named(model, "T701")), {"lines": _lines("LEADER"), "picture": 701})


func _lines(words: String) -> Array[PackedByteArray]:
	var out: Array[PackedByteArray] = []
	for part: int in 4:
		out.append(Gen3Text.encode("%s%d" % [words, part]))
	return out


func test_a_special_page_follows_the_story() -> void:
	events.flag_set(STORY)
	var model := Gen3MatchCall.new(data, events)
	assert_eq(model.check(_named(model, "STONE")), {"lines": _lines("OLD"), "picture": 40})
	events.flag_set(HEARD)
	assert_eq(model.check(_named(model, "STONE")), {"lines": _lines("NEW"), "picture": 41})
	events.gender = 1
	assert_eq(model.check(_named(model, "MAX")), {}, "Not everybody has one.")


func test_a_call_tells_the_latest_news_and_remembers_it() -> void:
	events.flag_set(STORY)
	var model := Gen3MatchCall.new(data, events)
	var stone: Dictionary = _named(model, "STONE")
	assert_eq(model.answer(stone, [0, 2])["text"], "NO SIGNAL")
	assert_eq(model.answer(stone, [0, 0])["text"], "HELLO")
	assert_false(events.flag_get(HEARD))
	events.flag_set(STORY + 5)
	assert_eq(model.answer(stone, [0, 0])["text"], "NEWS")
	assert_true(events.flag_get(HEARD))


func test_a_leader_speaks_of_the_next_battle() -> void:
	var model := Gen3MatchCall.new(data, events)
	var leader: Dictionary = _named(model, "T651")
	assert_eq(model.answer(leader, [0, 0])["text"], "FIRST")
	events.flag_set(STORY)
	assert_eq(model.answer(leader, [0, 0])["text"], "LEAGUE")
	events.flag_set(Gen3Rematches.GAME_CLEAR)
	assert_eq(model.answer(leader, [0, 0])["text"], "AGAIN")
	_beat(_team(LEADER_ROW, 0))
	rematches.ask(LEADER_ROW)
	assert_true(model.ready(leader))
	assert_eq(model.answer(leader, [0, 0])["text"], "COME")
	_beat(_team(LEADER_ROW, 1))
	rematches.finished(_team(LEADER_ROW, 1))
	assert_eq(model.answer(leader, [0, 0])["text"], "STRONG")


func test_a_trainer_may_ask_for_a_battle_on_the_phone() -> void:
	_beat(_team(0, 0))
	events.registered_trainers[_team(0, 0)] = true
	var model := Gen3MatchCall.new(data, events)
	var trainer: Dictionary = _named(model, "T1")
	assert_eq(model.answer(trainer, [0, 1]), {"text": "CHAT", "asked": false}, "Not without five badges.")
	_badges(5)
	assert_eq(model.answer(trainer, [0, 1]), {"text": "THERE", "asked": true})
	assert_true(model.ready(trainer))
	assert_eq(model.answer(trainer, [0, 0]), {"text": "HERE", "asked": false})
	assert_false(model.close_by(trainer, [0, 0]), "Waiting for a battle, the trainer still answers.")
	rematches.finished(_team(0, 0))
	assert_true(model.close_by(trainer, [0, 0]))
	assert_false(model.close_by(trainer, [0, 1]))


func test_a_streak_at_the_tower_gets_talked_about() -> void:
	_beat(_team(0, 0))
	events.registered_trainers[_team(0, 0)] = true
	var model := Gen3MatchCall.new(data, events)
	var said := func() -> Array: return range(60).map(func(_call: int) -> String: return model.answer(_named(model, "T1"), [0, 1])["text"])
	Gen3Frontier.of(events)["streaks_best"][Gen3Frontier.key(Gen3Frontier.Site.TOWER, Gen3Frontier.Mode.DOUBLES, 1)] = 1
	assert_does_not_have(said.call(), "TOWER 1", "One win is no streak.")
	Gen3Frontier.of(events)["streaks_best"][Gen3Frontier.key(Gen3Frontier.Site.TOWER, Gen3Frontier.Mode.DOUBLES, 1)] = 21
	assert_has(said.call(), "TOWER 21")
	assert_has(said.call(), "CHAT", "Nobody talks of it every time.")


func _screen(options: Dictionary = {"map": [0, 1]}) -> Gen3MatchCallScreen:
	var screen := Gen3MatchCallScreen.new(data, events, options)
	Gen3MenuFixture.settle(screen, 40)
	screen.take_sounds()
	return screen


func test_the_cursor_stays_on_the_page_and_the_rows_scroll() -> void:
	var list := Gen3PokenavList.new(&"emerald", 12)
	assert_eq(list.step([PokeButton.UP]), Gen3PokenavList.Moved.NO)
	for at: int in 7:
		assert_eq(list.step([PokeButton.DOWN]), Gen3PokenavList.Moved.CURSOR)
	assert_eq(list.step([PokeButton.DOWN]), Gen3PokenavList.Moved.ROWS)
	assert_eq([list.top, list.cursor], [1, 7])
	assert_eq(list.step([PokeButton.RIGHT]), Gen3PokenavList.Moved.ROWS)
	assert_eq(list.selected(), 11)
	list.step([PokeButton.LEFT])
	assert_eq([list.top, list.cursor], [0, 7])
	list.step([PokeButton.LEFT])
	assert_eq(list.selected(), 0, "Emerald's cursor goes on to the first row.")


func test_ruby_opens_the_page_at_once_and_turns_it() -> void:
	_cartridge(RomRegistry.RUBY)
	for trainer: int in [_team(0, 0), 700, 701]:
		_beat(trainer)
	var screen: Gen3MatchCallScreen = _screen()
	Gen3MenuFixture.step(screen, PokeButton.A, 80)
	assert_eq(screen.mode, Gen3MatchCallScreen.Mode.CHECK)
	Gen3MenuFixture.step(screen, PokeButton.DOWN, 80)
	assert_eq(screen.chosen()["name"], "T701", "Whoever has no page is passed over.")
	Gen3MenuFixture.step(screen, PokeButton.B, 80)
	assert_eq([screen.mode, screen.list.selected()], [Gen3MatchCallScreen.Mode.LIST, 2])
	Gen3MenuFixture.step(screen, PokeButton.B)
	assert_eq(screen.result, {"action": "close"})


func test_emerald_asks_what_to_do_and_rings() -> void:
	events.flag_set(STORY)
	var screen: Gen3MatchCallScreen = _screen()
	Gen3MenuFixture.step(screen, PokeButton.A, 5)
	assert_eq(screen.choices, ["call", "check", "cancel"] as Array[String])
	screen.take_sounds()
	Gen3MenuFixture.step(screen, PokeButton.A, 60)
	Gen3MenuFixture.step(screen, PokeButton.A, 120)
	assert_eq(screen.said, "HELLO")
	Gen3MenuFixture.step(screen, PokeButton.B, 5)
	assert_eq(screen.mode, Gen3MatchCallScreen.Mode.LIST)
	var heard: Array = screen.take_sounds().map(func(sound: Dictionary) -> int: return sound["id"])
	assert_eq(heard, [263, 5, 264, 5])


func test_the_lesson_keeps_the_list_open_until_somebody_is_called() -> void:
	events.flag_set(STORY)
	var lesson: Dictionary = {"called": false}
	var screen: Gen3MatchCallScreen = _screen({"map": [0, 1], "lesson": lesson})
	Gen3MenuFixture.step(screen, PokeButton.B, 60)
	assert_false(screen.finished)
	for button: int in [PokeButton.A, PokeButton.A, PokeButton.A, PokeButton.B]:
		Gen3MenuFixture.step(screen, button, 120)
	assert_eq([lesson, screen.mode], [{"called": true}, Gen3MatchCallScreen.Mode.LIST])
	Gen3MenuFixture.step(screen, PokeButton.B, 60)
	assert_true(screen.finished)


func test_somebody_near_is_not_called() -> void:
	events.registered_trainers[_team(0, 0)] = true
	var screen: Gen3MatchCallScreen = _screen({"map": [0, 0]})
	for button: int in [PokeButton.DOWN, PokeButton.A, PokeButton.A]:
		Gen3MenuFixture.step(screen, button, 30)
	assert_eq(screen.mode, Gen3MatchCallScreen.Mode.CALL)
	assert_eq(screen.said, "")
	Gen3MenuFixture.step(screen, PokeButton.A, 5)
	assert_eq(screen.mode, Gen3MatchCallScreen.Mode.LIST)
