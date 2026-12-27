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
	assert_eq(battle.results["seen"], {}, "nor does the Pokédex know it")


func test_the_silph_scope_names_the_ghost_before_the_player_sends_one() -> void:
	var battle: Gen3Battle = _haunted(Gen3Battle.Type.GHOST | Gen3Battle.Type.GHOST_UNVEILED)
	var events: Array[Dictionary] = battle.advance()
	assert_eq([events[0]["mons"][1]["nickname"], events[0]["mons"][1]["veiled"]], ["GHOST", true], "it slides in as a ghost")
	var kinds: Array = events.map(func(event: Dictionary) -> String: return event["kind"])
	assert_between(kinds.find("animation"), kinds.find("wild_appear"), kinds.find("send_out"))
	assert_eq([battle.mon(1)["nickname"], battle.mon(1)["veiled"]], ["MON1", false])
	assert_eq(battle.results["seen"].keys(), [1])


func test_a_mods_type_matchups_take_the_cartridges_place() -> void:
	var overlay := Gen2ContentOverlay.new()
	overlay.game = RomRegistry.EMERALD
	for pair: Array in [[10, 12, {"multiplier": 5}], [10, 4, {"multiplier": 0, "negated_by_foresight": true}], [0, 12, {"multiplier": 10}]]:
		overlay.patch(Gen2ContentOverlay.KIND_MATCHUP, &"mod", Gen2ContentOverlay.matchup_number(pair[0], pair[1]), pair[2])
	var battle: Gen3Battle = _battle([_mon()], [_foe()])
	battle.data.set_content_overlay(overlay)
	assert_eq(battle.data.gen3_type_chart(), PackedInt32Array([10, 12, 5, 0xFE, 0xFE, 0, 10, 4, 0, 0xFF, 0xFF, 0]))
	assert_eq([battle._chart(10, [12, 4], false, true), battle._chart(10, [12, 4], true, true)], [[5, 0], [5]])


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


func test_a_mods_move_effect_runs_its_steps_and_the_cartridges() -> void:
	var host: Gen2ModHost = Gen2ModHost.instance()
	host.set_target_game(RomRegistry.EMERALD)
	assert_true(host.register_effect_command(&"mod", &"boast", func(battle: Gen3Battle) -> void: battle.say("MOVE%d!" % battle.current_move))["ok"])
	assert_eq(host.register_effect_command(&"mod", &"attackstring", func(_battle: Gen3Battle) -> void: pass)["reason"], &"reserved_effect_command")
	assert_eq(host.register_move_effect(&"mod", 0, [["goto", "NoSuchScript"], "ppreduce"])["detail"], "0: goto NoSuchScript")
	assert_true(host.register_move_effect(&"mod", 0, ["attackcanceler", "boast", ["goto", "hit"], "boast", "hit:", ["goto", "effect:0"]])["ok"])
	assert_eq(host.register_move_effect(&"other", 0, ["ppreduce"])["reason"], &"duplicate_move_effect")
	var events: Array[Dictionary] = _fight(_started([_mon()], [_foe()]), 0)
	Gen2ModHost.reset()
	assert_eq(events.filter(func(event: Dictionary) -> bool: return event["kind"] == "message").map(func(event: Dictionary) -> String: return event["text"]).filter(func(text: String) -> bool: return text.begins_with("MOVE")), ["MOVE1!", "MOVE1!"])
	assert_eq(_losses(events).size(), 2)


class Duels:
	extends RefCounted

	func takes_battle(told: Dictionary) -> bool:
		return told["battle_kind"] == &"trainer"

	func create_battle() -> Node:
		return Duel.new()


class Duel:
	extends Node
	signal finished(answer: Dictionary)
	var context: Dictionary

	func start(given: Dictionary) -> void:
		context = given

	func advance_frame() -> void:
		context["player_party"][0]["hp"] = 7
		context["player_party"][0]["level"] += 1

	func handle_button(_button: int) -> void:
		finished.emit({"outcome": &"won", "seen": [1]})


func test_a_mods_battle_stands_in_and_the_engine_settles_its_answer() -> void:
	Gen2ModHost.instance().register_battle_takeover(&"mod", Duels.new())
	var own: Dictionary = _mon()
	var setup: Dictionary = {"kind": "wild", "flags": 0, "player": [own], "enemy": [_foe({"species": 1}), _foe({"species": 2})], "random": Dice.new(), "map": Vector2i.ZERO, "trainer_a": 0, "badges": 0}
	assert_null(Gen3TakeoverPage.of(_cartridge(), setup), "The mod left this one.")
	setup["kind"] = "trainer"
	assert_null(Gen3TakeoverPage.of(_cartridge(), setup.merged({"flags": Gen3Battle.Type.TRAINER | Gen3Battle.Type.ARENA}, true)))
	setup["flags"] = Gen3Battle.Type.TRAINER
	var page: Gen3TakeoverPage = Gen3TakeoverPage.of(_cartridge(), setup)
	var none: Array[int] = []
	page.mount(self)
	page.frame(none, none)
	page.frame(none, [PokeButton.A] as Array[int])
	Gen2ModHost.reset()
	assert_true(page.finished)
	assert_eq([page.result["outcome"], page.result["results"]["evolutions"], page.result["results"]["seen"].keys()], [Gen3TrainerBattle.Outcome.WON, [0], [1, 2]])
	assert_eq([own["hp"], own["level"]], [7, 51])


func test_a_scripts_own_waits_are_told_and_only_after_something_was_said() -> void:
	var said: int = int(Gen3BattleAssets.RAM["communication"][4]) + Gen3BattleState.DISPLAY
	var battle: Gen3Battle = _started([_mon()], [_foe()], [["waitmessage", 64], ["setbyte", said, 1], ["waitmessage", 48], ["pause", 32], ["end"]])
	battle.script_at = Gen3BattleState.ROM_BASE + FREE + 0x100
	battle.action = Gen3Battle.B_ACTION_EXEC_SCRIPT
	battle.events.clear()
	for step: int in 5:
		battle._run_script()
	assert_eq(battle.events.map(func(event: Dictionary) -> Array: return [event["kind"], event.get("frames", 0)]), [["pause", 48], ["pause", 32]])


func test_badges_strengthen_by_each_engines_own_rule() -> void: # Wild, trainer, Frontier and secret base.
	var kinds: Array = [[0, 5], [Gen3Battle.Type.TRAINER, 5], [Gen3Battle.Type.TRAINER | Gen3Battle.Type.BATTLE_TOWER, 5], [Gen3Battle.Type.TRAINER, Gen3TrainerBattle.TRAINER_SECRET_BASE]]
	for row: Array in [[&"ruby", [false, true, false, false]], [&"firered", [true, true, true, true]], [&"emerald", [true, true, false, false]]]:
		var battle: Gen3Battle = _battle([_mon()], [_foe()], [], {"badges": 1})
		battle.engine = row[0]
		assert_eq(kinds.map(func(kind: Array) -> bool:
			battle.type_flags = kind[0]
			battle.trainer_a = kind[1]
			return battle._badge_boosts(1, 0)), row[1], row[0])


func test_ruby_and_firered_list_a_new_best_move_twice() -> void:
	for row: Array in [[&"ruby", 1], [&"firered", 1], [&"emerald", 2]]: # The dice's 1 takes the list's second.
		var battle: Gen3Battle = _started([_mon()], [_foe()])
		battle.engine = row[0]
		battle.ai_user = 1
		battle.ai_scores.assign([90, 100, 100, 80])
		assert_eq(battle._ai_best_slot(), row[1], row[0])


func test_a_mew_nobody_was_given_never_obeys_past_ruby() -> void:
	for row: Array in [[&"ruby", {}, -1], [&"firered", {}, 0], [&"emerald", {}, 0], [&"emerald", {"fateful": true}, -1]]:
		var battle: Gen3Battle = _battle([_mon({"species": 151}.merged(row[1]))], [_foe()], [], {"badges": 0xFF})
		battle.engine = row[0]
		battle.attacker = 0
		assert_eq(battle._obedience_limit(battle.mons[0]), row[2], str(row))


func test_thrash_runs_its_command_again_before_the_script_goes_on() -> void:
	var battle: Gen3Battle = _started([_mon()], [_foe()])
	var before: int = battle.script_at
	battle._start_thrash(battle.mons[0], false)
	assert_eq(battle.script_at, before)


class League extends Cartridge:
	func trainer_party(_number: int, _index: int = 0) -> Dictionary:
		return {"name": "ROXANNE", "class": 32, "class_name": "LEADER", "picture": 0, "party": []}


func test_facing_a_leader_draws_the_party_closer() -> void:
	var gym := League.new()
	gym.id = &"emerald"
	gym.generation = RomRegistry.GEN3
	gym.runs = _cartridge().runs
	var party: Array = [_mon({"friendship": 70}), _mon({"friendship": 70, "egg": true})]
	for flags: int in [0, Gen3Battle.Type.TRAINER]:
		Gen3Battle.new(gym, {"kind": "trainer", "flags": flags, "trainer_a": 9, "player": party, "enemy": [_foe()], "random": Dice.new(), "player_name": "ASH", "ot_id": 0, "badges": 0, "map_section": 90})
		assert_eq(party.map(func(mon: Dictionary) -> int: return mon["friendship"]), [70 + (3 if flags != 0 else 0), 70])


func test_pursuit_keeps_the_slot_last_in_use_in_ruby() -> void:
	for row: Array in [[&"ruby", 3], [&"firered", 2], [&"emerald", 2]]:
		var battle: Gen3Battle = _started([_mon()], [_foe()])
		battle.engine = row[0]
		battle.attacker = 0
		battle.multihit_counter = 1
		battle.chosen_slot = 3
		battle.action_order.assign([0, 0, 0, 0])
		var foe: Gen3Battler = battle.mons[1]
		foe.chosen_action = Gen3BattleIds.B_ACTION_USE_MOVE
		foe.chosen_move = Gen3BattleIds.MOVE_PURSUIT
		foe.chosen_slot = 2
		foe.move_target = 0
		battle._c_jumpifnopursuitswitchdmg([0])
		assert_eq([battle.current_move, battle.chosen_slot], [Gen3BattleIds.MOVE_PURSUIT, row[1]], row[0])


func test_the_party_never_hears_of_the_toxic_counter() -> void:
	var battle: Gen3Battle = _started([_mon({"status": 0x80})], [_foe()])
	battle.active = 0
	battle._bad_poison(battle.mons[0])
	assert_eq([battle.mons[0].status1, battle._row(0)["status"]], [0x180, 0x80])


func test_a_faint_past_the_last_battler_clears_the_experience_in_ruby() -> void:
	for row: Array in [[&"ruby", 0], [&"emerald", 40]]:
		var battle: Gen3Battle = _started([_mon()], [_foe()])
		battle.engine = row[0]
		battle.active = 1
		battle.given_exp = 40
		battle._note_faint(4)
		assert_eq(battle.given_exp, row[1], row[0])


func test_whoever_comes_out_is_left_as_the_target() -> void: # Which Ruby's type checks then compare a second type with.
	var battle: Gen3Battle = _started([_mon()], [_foe({"species": 2})])
	assert_eq(battle.target, 0)
	for row: Array in [[&"ruby", 1, false], [&"ruby", 0, true], [&"emerald", 0, false]]:
		battle.engine = row[0]
		battle.target = row[1]
		assert_eq(battle._second_counts([12, 12] as Array[int]), row[2], str(row))


func test_the_move_after_every_move_is_read_from_where_it_would_lie() -> void:
	var cartridge: Cartridge = _cartridge()
	cartridge.runs["no_move"] = PackedByteArray([7, 5, 9, 0, 0, 0, 0, 0, 0, 0, 0, 0])
	var battle := Gen3Battle.new(cartridge, {"kind": "wild", "flags": 0, "player": [_mon()], "enemy": [_foe()], "random": Dice.new(), "player_name": "ASH", "ot_id": 0, "badges": 0})
	var row: Dictionary = battle._move(Gen3BattleIds.MOVE_UNAVAILABLE)
	assert_eq([row["effect"], row["power"], row["type"]], [7, 5, 9])


func test_only_emerald_rolls_for_the_quick_claw_before_the_first_turn() -> void:
	for row: Array in [[&"ruby", 0], [&"firered", 0], [&"emerald", 1]]:
		var cartridge: Cartridge = _cartridge()
		cartridge.id = row[0]
		var battle := Gen3Battle.new(cartridge, {"kind": "wild", "flags": 0, "player": [_mon()], "enemy": [_foe()], "random": Dice.new(), "player_name": "ASH", "ot_id": 0, "badges": 0})
		battle._begin()
		assert_eq(battle.random_turn, row[1], row[0])


func test_an_encore_names_the_move_and_leaves_the_slot() -> void:
	var battle: Gen3Battle = _started([_mon()], [_foe()])
	var who: Gen3Battler = battle.mons[0]
	who.chosen_slot = 3
	who.disable.encored_move = QUICK_ATTACK
	who.disable.encored_slot = 1
	battle._begin_fight(who)
	assert_eq([who.chosen_move, who.chosen_slot], [QUICK_ATTACK, 3])


func test_a_lent_party_throws_the_ball_before_it_could_win() -> void: # A mod's lesson on Ruby, Sapphire and Emerald.
	var picked: Array = [{}, {"lent": true}].map(func(more: Dictionary) -> int:
		var setup: Dictionary = {"kind": "wild", "flags": Gen3Battle.Type.WALLY_TUTORIAL, "player": [_mon()], "enemy": [_foe()], "random": Dice.new()}
		return Gen3Battle.new(_cartridge(), setup.merged(more))._choose_action_alone())
	assert_eq(picked, [Gen3BattleIds.B_ACTION_USE_MOVE, Gen3BattleIds.B_ACTION_WALLY_THROW])
