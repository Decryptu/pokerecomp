extends Gen3BattleTest


func test_a_battle_opens_with_the_intro_and_asks_for_an_action() -> void:
	var battle: Gen3Battle = _battle([_mon()], [_foe()])
	var kinds: Array = battle.advance().map(func(event: Dictionary) -> String: return event["kind"])
	assert_eq(kinds[0], "intro")
	assert_true(kinds.find("wild_appear") < kinds.find("send_out"), "the wild Pokémon stands before the player sends one")
	assert_eq([battle.request["kind"], battle.request["battler"]], ["action", 0])
	assert_eq(battle.mon(1)["hp"], 100)


func _haunted(flags: int) -> Gen3Battle: # A battle in the Pokémon Tower.
	var data: Cartridge = _cartridge()
	data.id = &"firered"
	data.runs["text_ghost_name"] = Gen3Text.encode("GHOST")
	_place(data.runs["scripts"], Gen3BattleAssets.SCRIPTS["SilphScopeUnveiled"][1], [["playanimation", Gen3BattleIds.BS_OPPONENT1, Gen3BattleIds.B_ANIM_SILPH_SCOPED, 0], ["end2"]])
	return Gen3Battle.new(data, {"kind": "wild", "flags": flags, "player": [_mon()], "enemy": [_foe({"nickname": "MON1"})], "random": Dice.new()})


func test_a_battler_says_whether_it_goes_by_its_own_name() -> void: # A Nidoran's says its gender already.
	var battle: Gen3Battle = _started([_mon()], [_foe({"nickname": "MON1"})])
	assert_eq([battle.mon(0)["default_name"], battle.mon(1)["default_name"]], [false, true])


func test_a_ghost_nobody_can_name_stays_a_ghost() -> void:
	var battle: Gen3Battle = _haunted(Gen3Battle.Type.GHOST)
	battle.advance()
	assert_eq([battle.mon(1)["nickname"], battle.mon(1)["veiled"], battle.mon(0)["veiled"]], ["GHOST", true, false])
	assert_eq(battle.results["seen"], [], "nor does the Pokédex know it")


func test_the_silph_scope_names_the_ghost_before_the_player_sends_one() -> void:
	var battle: Gen3Battle = _haunted(Gen3Battle.Type.GHOST | Gen3Battle.Type.GHOST_UNVEILED)
	var events: Array[Dictionary] = battle.advance()
	assert_eq([events[0]["mons"][1]["nickname"], events[0]["mons"][1]["veiled"]], ["GHOST", true], "it slides in as a ghost")
	var kinds: Array = events.map(func(event: Dictionary) -> String: return event["kind"])
	assert_between(kinds.find("animation"), kinds.find("wild_appear"), kinds.find("send_out"))
	assert_eq([battle.mon(1)["nickname"], battle.mon(1)["veiled"]], ["MON1", false])
	assert_eq(battle.results["seen"], [1])


func test_base_damage_follows_the_formula() -> void:
	var battle: Gen3Battle = _started([_mon()], [_foe()])
	assert_eq(battle._base_damage(0, 1, TACKLE, 0), 100 * 40 * 22 / 100 / 50 + 2)
	battle.mons[0].stages[Gen3Battle.STAT_ATK] = 8
	assert_eq(battle._base_damage(0, 1, TACKLE, 0), 200 * 40 * 22 / 100 / 50 + 2, "two stages double")
	assert_eq(battle._base_damage(0, 1, TACKLE, Gen3Battle.SIDE_STATUS_REFLECT), 200 * 40 * 22 / 100 / 50 / 2 + 2)
	battle.mons[0].stages[Gen3Battle.STAT_ATK] = 6
	battle.mons[0].status1 = Gen3Battle.STATUS1_BURN
	assert_eq(battle._base_damage(0, 1, TACKLE, 0), 100 * 40 * 22 / 100 / 50 / 2 + 2)
	assert_eq(battle._base_damage(0, 1, EMBER, 0), 100 * 40 * 22 / 100 / 50 + 2, "a burn leaves special moves alone")


func test_a_critical_hit_ignores_what_would_weaken_it() -> void:
	var battle: Gen3Battle = _started([_mon()], [_foe()])
	battle.mons[0].stages[Gen3Battle.STAT_ATK] = 4
	battle.mons[1].stages[Gen3Battle.STAT_DEF] = 8
	battle.crit_multiplier = 2
	assert_eq(battle._base_damage(0, 1, TACKLE, Gen3Battle.SIDE_STATUS_REFLECT), 100 * 40 * 22 / 100 / 50 + 2)


func test_speed_and_priority_decide_who_strikes_first() -> void:
	var battle: Gen3Battle = _started([_mon({"stats": [100, 100, 100, 90, 100, 100]})], [_foe()])
	assert_eq(battle._strikes_first(0, 1, false), 1)
	battle.mons[0].stages[Gen3Battle.STAT_SPEED] = 7
	assert_eq(battle._strikes_first(0, 1, false), 0)
	battle.mons[0].status1 = Gen3Battle.STATUS1_PARALYSIS
	assert_eq(battle._strikes_first(0, 1, false), 1)
	battle.mons[0].chosen_action = Gen3Battle.B_ACTION_USE_MOVE
	battle.mons[0].chosen_move = QUICK_ATTACK
	battle.mons[0].chosen_slot = 1
	assert_eq(battle._strikes_first(0, 1, false), 0)
	assert_eq(battle._strikes_first(0, 1, true), 1, "without the moves only the speeds count")


func test_a_turn_strikes_both_ways_and_spends_pp() -> void:
	var player: Dictionary = _mon({"stats": [100, 100, 100, 110, 100, 100]})
	var battle: Gen3Battle = _started([player], [_foe({"species": 2})])
	var losses: Array = _losses(_fight(battle, 2))
	var burning: int = (100 * 40 * 22 / 100 / 50 + 2) * 20 / 10 * 99 / 100
	assert_eq(losses[0], [1, burning], "fire on grass doubles")
	assert_eq(losses[1][0], 0)
	assert_eq(player["pp"], [10, 10, 9, 10])
	assert_eq(battle.request["kind"], "action")


func test_beating_the_wild_pokemon_ends_the_battle() -> void:
	var enemy: Dictionary = _foe({"hp": 5, "stats": [100, 100, 100, 10, 100, 100]})
	var battle: Gen3Battle = _started([_mon()], [enemy])
	var events: Array[Dictionary] = _fight(battle, 0)
	assert_eq(_losses(events), [[1, 5]])
	assert_true(battle.finished)
	assert_eq(battle.outcome, Gen3TrainerBattle.Outcome.WON)
	assert_eq(events[-1], {"kind": "end", "outcome": Gen3TrainerBattle.Outcome.WON})
	assert_true(battle.advance().is_empty(), "a finished battle has nothing more to say")


func test_a_refused_switch_is_asked_again_and_a_good_one_comes_in() -> void:
	var battle: Gen3Battle = _started([_mon(), _mon({"hp": 0}), _mon({"nickname": "C"})], [_foe()])
	battle.answer({"action": "pokemon"})
	battle.advance()
	assert_eq((battle.request["blocked"] as Dictionary).keys(), [0, 1])
	battle.answer({"party": 1})
	assert_eq(battle.advance()[0]["kind"], "message")
	assert_eq(battle.request["kind"], "switch")
	battle.answer({"party": 5})
	battle.advance()
	assert_eq(battle.request["kind"], "switch", "an empty place is no answer")
	battle.answer({"cancel": true})
	battle.advance()
	assert_eq(battle.request["kind"], "action")


func test_two_opponents_bring_three_each_even_when_one_is_short() -> void:
	var foes: Array = [_foe({"nickname": "A1"}), {}, {}, _foe({"nickname": "B1"})]
	var battle: Gen3Battle = _battle([_mon(), _mon()], foes, [], {"kind": "trainer", "flags": Gen3Battle.Type.TRAINER | Gen3Battle.Type.DOUBLE | Gen3Battle.Type.TWO_OPPONENTS})
	assert_eq(battle.parties[1].map(func(row: Dictionary) -> String: return row.get("nickname", "")), ["A1", "", "", "B1", "", ""])


func test_a_capture_past_a_full_party_goes_to_the_pc() -> void:
	var team: Array = [_mon(), _mon(), _mon(), _mon(), _mon(), _mon()]
	var kept: Array = []
	var store: Callable = func(row: Dictionary) -> Dictionary:
		kept.append(row)
		return {"name": "BOX2", "next": "BOX1"}
	var battle: Gen3Battle = _battle(team, [_foe({"nickname": "NEW"})], [], {"store": store})
	battle.advance()
	battle.attacker = 0
	battle._c_givecaughtmon([])
	assert_eq([team.size(), kept.size(), kept[0]["nickname"], kept[0]["ot_name"]], [6, 1, "NEW", "ASH"])
	assert_true(battle.results["to_box"])
	assert_eq(battle.string_vars, ["BOX2", "NEW", "BOX1"])


func test_only_the_players_own_side_counts_towards_the_statistics() -> void:
	var battle: Gen3Battle = _battle([_mon()], [_foe()])
	for side: int in 2:
		battle.attacker = side
		battle._c_incrementgamestat([26 + side])
	assert_eq(battle.results["counted"], [26])


func test_the_safari_zone_shows_its_balls_and_gives_the_rest_back() -> void:
	var battle: Gen3Battle = _battle([_mon()], [_foe()], [], {"flags": Gen3Battle.Type.SAFARI, "safari_balls": 7})
	while battle.main != &"_before_first_turn":
		battle.call(battle.main)
	var boxes: Array = battle.events.filter(func(event: Dictionary) -> bool: return event["kind"] == "healthbox")
	assert_eq(boxes.map(func(event: Dictionary) -> int: return event["mon"]["safari_balls"]), [7])
	battle.safari_balls -= 1
	battle._show_status(0)
	assert_eq(battle.events[-1]["mon"]["safari_balls"], 6)
	battle._finish()
	assert_eq(battle.results["safari_balls"], 6)


func test_synchronize_hands_the_status_back_to_the_attacker() -> void:
	var battle: Gen3Battle = _started([_mon()], [_foe()])
	battle.attacker = 0
	battle.target = 1
	battle.mons[1].ability = Gen3Battle.ABILITY_SYNCHRONIZE
	battle.synchronize_effect = Gen3Battle.MOVE_EFFECT_TOXIC
	battle.hit_marker |= Gen3Battle.HITMARKER_SYNCHRONIZE_EFFECT
	battle._end_synchronize()
	assert_eq(battle.communication[Gen3Battle.EFFECT_BYTE], Gen3Battle.MOVE_EFFECT_POISON | Gen3Battle.MOVE_EFFECT_AFFECTS_USER)
	assert_eq(battle.script_battler, 1)


func test_scripts_branch_call_and_write_memory() -> void:
	var here: int = Gen3BattleState.ROM_BASE + FREE + 0x100
	var chooser: int = int(Gen3BattleAssets.RAM["communication"][4]) + Gen3BattleState.CHOOSER
	var body: Array = [["setbyte", chooser, 3], ["addbyte", chooser, 2], ["call", here + 0x40], ["jumpifbyte", 0, chooser, 9, here + 0x50], ["setbyte", chooser, 0], ["end"]]
	var battle: Gen3Battle = _started([_mon()], [_foe()], body)
	var scripts: PackedByteArray = battle._script_bytes
	_place(scripts, FREE + 0x140, [["addbyte", chooser, 4], ["return"]])
	_place(scripts, FREE + 0x150, [["orbyte", chooser, 0x40], ["end"]])
	battle._script_bytes = scripts
	battle.script_at = here
	battle.action = Gen3Battle.B_ACTION_EXEC_SCRIPT
	for step: int in 12:
		if battle.action == Gen3Battle.B_ACTION_EXEC_SCRIPT:
			battle._run_script()
	assert_eq(battle.communication[Gen3BattleState.CHOOSER], 0x49)
	assert_eq(battle.action, Gen3Battle.B_ACTION_TRY_FINISH)


func test_a_scripts_own_waits_are_told_and_only_after_something_was_said() -> void:
	var said: int = int(Gen3BattleAssets.RAM["communication"][4]) + Gen3BattleState.DISPLAY
	var battle: Gen3Battle = _started([_mon()], [_foe()], [["waitmessage", 64], ["setbyte", said, 1], ["waitmessage", 48], ["pause", 32], ["end"]])
	battle.script_at = Gen3BattleState.ROM_BASE + FREE + 0x100
	battle.action = Gen3Battle.B_ACTION_EXEC_SCRIPT
	battle.events.clear()
	for step: int in 5:
		battle._run_script()
	assert_eq(battle.events.map(func(event: Dictionary) -> Array: return [event["kind"], event.get("frames", 0)]), [["pause", 48], ["pause", 32]])
