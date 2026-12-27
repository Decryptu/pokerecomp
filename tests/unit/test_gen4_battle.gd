extends Gen4BattleTest

const HIT: int = 27 # 22 * 40 * 100 / 100 / 50 + 2 = 19, 99 per cent of it, and half more for a move of its user's own type.


func test_a_battle_opens_on_the_foe_and_asks_for_an_action() -> void:
	var opened: Gen4Battle = battle([fighter()], [foe()])
	var rows: Array[Dictionary] = opened.run()
	assert_eq(kinds(rows), ["encounter", "intro", "sync", "send_out", "sync", "healthbox", "healthbox", "sync"])
	assert_eq([opened.request["kind"], opened.request["battler"]], ["action", 0])
	assert_eq(opened.results["seen"].map(func(mon: Dictionary) -> int: return mon["species"]), [1])
	assert_eq(opened.run(), [] as Array[Dictionary], "it waits for the answer")


func test_what_shows_nothing_takes_its_time_too() -> void:
	var silent: Callable = func(id: StringName) -> Array:
		var rows: Array[Dictionary] = battle([fighter()], [foe()], {}, cartridge(id)).run()
		return rows.filter(func(row: Dictionary) -> bool: return row.has("silent")).map(func(row: Dictionary) -> int: return row["frames"] + 1)
	assert_eq(silent.call(&"platinum"), [2, 4], "the course of the battle, before the script and after it")
	assert_eq(silent.call(&"diamond"), [2, 1, 1, 1, 1, 4], "and each command that shows something, but the two boxes are one")


func test_rows_between_two_syncs_play_together() -> void:
	var rows: Array = kinds(turn(started([fighter()], [foe({"stats": [100, 100, 100, 90, 100, 100]})])))
	var at: int = rows.find("animation")
	assert_eq(rows.slice(at - 2, at + 8), ["message", "sync", "animation", "sync", "hit_sound", "flicker", "sync", "hp", "sync", "clear_message"])
	for place: int in rows.size() - 1:
		assert_false(rows[place] == "sync" and rows[place + 1] == "sync", "nothing to wait for between two")


func test_each_side_loses_what_the_formula_says_and_the_party_follows() -> void:
	var own: Dictionary = fighter({"stats": [100, 100, 100, 110, 100, 100]})
	var given: Gen4Battle = started([own], [foe()])
	assert_eq(losses(turn(given)), [[1, HIT], [0, HIT]])
	assert_eq([own["hp"], own["pp"][0], given.request["kind"]], [100 - HIT, 9, "action"])


func test_priority_goes_before_speed() -> void:
	var slow: Dictionary = {"stats": [100, 100, 100, 10, 100, 100]}
	assert_eq(losses(turn(started([fighter(slow)], [foe()])))[0], [0, HIT])
	assert_eq(losses(turn(started([fighter(slow)], [foe()]), 1))[0], [1, HIT])


func test_the_one_who_moves_after_a_sleeper_is_stopped_by_its_own_sleep_too() -> void:
	assert_eq(losses(turn(started([fighter({"status": 3})], [foe({"status": 3})]))), [])


func test_a_move_brings_the_script_of_its_side_effect() -> void:
	var other: Dictionary = foe({"species": 2, "nickname": "WET"})
	var given: Gen4Battle = started([fighter()], [other])
	var rows: Array[Dictionary] = turn(given, 2)
	assert_eq(losses(rows).filter(func(loss: Array) -> bool: return loss[0] == 1), [[1, 9]], "fire on water, half of 18")
	assert_true(rows.any(func(row: Dictionary) -> bool: return row.get("text", "") == "%d WET " % (BURN_NOTE + 1)), "a wild one has the entry after the player's")
	assert_eq(other["status"], Gen4BattleIds.MON_CONDITION_BURN)


func test_a_line_that_names_nobody_shows_who_the_line_before_named() -> void:
	var given: Gen4Battle = battle([fighter()], [foe({"nickname": "WET"})])
	assert_eq(given._battle_text(BURN_NOTE, Gen4BattleIds.TAG_NICKNAME, [1]), "%d WET " % BURN_NOTE)
	assert_eq(given._battle_text(BURN_NOTE, Gen4BattleIds.TAG_NONE), "%d WET " % BURN_NOTE, "as when the player blacks out")


func test_a_victory_gives_experience_a_level_a_move_and_an_evolution() -> void:
	var own: Dictionary = fighter({"exp": 132500, "moves": [TACKLE], "pp": [10], "pp_ups": [0], "stats": [100, 100, 100, 110, 100, 100]})
	var given: Gen4Battle = started([own], [foe({"hp": 1})])
	var rows: Array[Dictionary] = turn(given)
	assert_eq([own["exp"], own["level"], own["evs"], own["moves"]], [133000, 51, [0, 0, 0, 1, 0, 0], [TACKLE, EMBER]])
	assert_eq(rows.filter(func(row: Dictionary) -> bool: return row["kind"] == "exp").map(func(row: Dictionary) -> Array: return [row["from"], row["to"], row["next"]]),
		[[7500, 7651, 7651], [0, 349, 7957]])
	assert_true(given.finished)
	assert_eq(rows[-1], {"kind": "end", "outcome": 1})
	assert_eq([given.results["outcome"], given.results["evolutions"]], [1, [{"slot": 0, "species": 2, "method": Gen4Mon.Evolve.LEVEL}]])


func test_a_fifth_move_asks_which_to_forget() -> void:
	var own: Dictionary = fighter({"exp": 132500, "moves": [TACKLE, 5, 6, 7], "pp": [10, 10, 10, 10], "pp_ups": [0, 0, 0, 0], "stats": [100, 100, 100, 110, 100, 100]})
	var given: Gen4Battle = started([own], [foe({"hp": 1})])
	turn(given)
	assert_eq(given.request["kind"], "yes_no")
	given.answer({"yes": true})
	given.run()
	assert_eq([given.request["kind"], given.request["move"]], ["forget_move", EMBER])
	given.answer({"slot": 2})
	given.run()
	assert_eq([own["moves"], given.finished], [[TACKLE, 5, EMBER, 7], true])


func test_a_switch_takes_the_blow_with_the_newcomer() -> void:
	var party: Array = [fighter(), fighter({"nickname": "NEXT"})]
	var given: Gen4Battle = started(party, [foe()])
	given.answer({"action": "pokemon"})
	given.run()
	assert_eq([given.request["kind"], given.request["can_cancel"], given.request["trapped"]], ["switch", true, false])
	given.answer({"party": 1})
	var rows: Array[Dictionary] = given.run()
	assert_eq(kinds(rows).filter(func(kind: String) -> bool: return kind in ["recall", "send_out", "hp"]), ["recall", "send_out", "hp"])
	assert_eq([party[0]["hp"], party[1]["hp"]], [100, 100 - HIT])


func test_a_fallen_one_is_replaced_and_the_last_one_loses() -> void:
	var party: Array = [fighter({"hp": 1, "stats": [100, 100, 100, 90, 100, 100]}), fighter({"hp": 1})]
	var given: Gen4Battle = started(party, [foe()])
	var rows: Array = kinds(turn(given))
	assert_eq(rows.count("faint"), 1)
	assert_eq([given.request["kind"], given.request["can_cancel"]], ["switch", false])
	given.answer({"party": 1})
	given.run()
	assert_eq(given.request["kind"], "action")
	turn(given)
	assert_eq([given.finished, given.results["outcome"]], [true, 2])


func test_running_from_a_slower_foe_always_works() -> void:
	var given: Gen4Battle = started([fighter()], [foe({"stats": [100, 100, 100, 90, 100, 100]})])
	given.answer({"action": "run"})
	given.run()
	assert_eq([given.finished, given.results["outcome"], given.results["turns"]], [true, 5, 0])


func test_a_caught_one_joins_with_who_threw_the_ball() -> void:
	var party: Array = [fighter()]
	var given: Gen4Battle = started(party, [foe({"hp": 1})], {"caught": {1: true}})
	given.answer({"action": "bag"})
	given.run()
	assert_eq(given.request["kind"], "item")
	var rows: Array[Dictionary] = answered(given, {"item": POKE_BALL})
	var thrown: Dictionary = rows.filter(func(row: Dictionary) -> bool: return row["kind"] == "ball_throw")[0]
	assert_eq([thrown["target"], thrown["shakes"], thrown["caught"]], [1, 3, true])
	assert_eq([given.results["outcome"], party.size(), party[1]["ot_name"], party[1]["ball"], given.results["caught_slot"]], [4, 2, "P", POKE_BALL, 1])


func test_a_trainer_picks_the_move_its_script_likes() -> void:
	var data: Cartridge = cartridge()
	var likes: Array = [Gen4BattleAiCommands.AI_COMMANDS.find([&"if_move", Gen4BattleAiCommands.OTHER]), QUICK_ATTACK, 2, Gen4BattleAiCommands.AI_COMMANDS.find([&"add_score"]), 5]
	data.members[&"table/trainer_ai"] = [_ai_words(likes)]
	var other: Dictionary = foe({"moves": [TACKLE, 5, QUICK_ATTACK, 6], "pp": [10, 10, 10, 10], "pp_ups": [0, 0, 0, 0]})
	var trainer: Dictionary = {"class": 5, "class_name": "Youngster", "name": "Joey", "ai_flags": 1, "items": [], "party": [other]}
	var given: Gen4Battle = started([fighter()], [other], {"type": Gen4BattleIds.BATTLE_TYPE_TRAINER, "trainer_a": 5, "trainers": {1: trainer}}, data)
	for index: int in 3:
		turn(given)
	assert_eq(other["pp"], [10, 10, 7, 10])


func test_a_move_that_reaches_everyone_weighs_three_quarters() -> void:
	var own: Array = [fighter({"moves": [EARTHQUAKE], "pp": [10], "pp_ups": [0], "stats": [100, 100, 100, 110, 100, 100]}), fighter()]
	var given: Gen4Battle = started(own, [foe(), foe()], {"type": Gen4BattleIds.BATTLE_TYPE_DOUBLES})
	given.answer({"action": "fight"})
	given.run()
	given.answer({"slot": 0})
	given.run()
	assert_eq([given.request["kind"], given.request["choices"]], ["target", [1, 2, 3]])
	given.answer({"target": 1})
	given.run()
	assert_eq([given.request["kind"], given.request["battler"]], ["action", 2])
	given.answer({"action": "fight"})
	given.run()
	given.answer({"slot": 0, "target": 1})
	assert_eq(losses(given.run()).slice(0, 3).map(func(loss: Array) -> int: return loss[1]), [19, 19, 19], "17 * 3 / 4 + 2 = 14")


func test_the_same_numbers_play_the_same_battle() -> void:
	var played: Array = []
	for index: int in 2:
		var random := Gen3Random.new()
		random.value = 1234
		var given: Gen4Battle = started([fighter()], [foe()], {"random": random})
		var rows: Array[Dictionary] = []
		for number: int in 3:
			rows.append_array(turn(given, number))
		played.append(rows)
	assert_eq(played[0], played[1])


func test_a_mods_type_matchups_take_the_cartridges_place() -> void:
	var data: Cartridge = cartridge()
	var overlay := Gen2ContentOverlay.new()
	overlay.game = RomRegistry.PLATINUM
	overlay.patch(Gen2ContentOverlay.KIND_MATCHUP, &"mod", Gen2ContentOverlay.matchup_number(10, 11), {"multiplier": 20})
	data.set_content_overlay(overlay)
	assert_eq(data.gen4_type_chart(), PackedInt32Array([10, 11, 20, 10, 12, 20, 0xFE, 0xFE, 0, 0, 7, 0, 0xFF, 0xFF, 0]))
	assert_eq(losses(turn(started([fighter()], [foe({"species": 2})], {}, data), 2)).filter(func(loss: Array) -> bool: return loss[0] == 1), [[1, 36]])
