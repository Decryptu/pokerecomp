extends Gen4BattleTest

const POWER: int = 80
const PLAIN: int = 37 # 22 * 80 * 100 / 100 / 50 + 2.


func _damage(given: Gen4Battle, move: int = TACKLE, sides: int = 0, field: int = 0, critical: int = 1) -> int:
	return given._calc_move_damage(move, sides, field, POWER, 0, 0, 1, critical)


func _duel(own: Dictionary = {}, other: Dictionary = {}, more: Dictionary = {}, id: StringName = &"platinum") -> Gen4Battle:
	return started([fighter(own)], [foe(other)], more, cartridge(id))


func test_base_damage_follows_stages_screens_and_a_burn() -> void:
	var given: Gen4Battle = _duel()
	assert_eq([_damage(given), _damage(given, EMBER)], [PLAIN, PLAIN])
	assert_eq([_damage(given, TACKLE, Gen4BattleIds.SIDE_CONDITION_REFLECT), _damage(given, EMBER, Gen4BattleIds.SIDE_CONDITION_REFLECT)], [19, PLAIN])
	given.mons[0].stages[Gen4BattleIds.BATTLE_STAT_ATTACK] = 7
	assert_eq(_damage(given), 54, "150 of attack")
	given.mons[0].stages[Gen4BattleIds.BATTLE_STAT_ATTACK] = 6
	given.mons[0].status = Gen4BattleIds.MON_CONDITION_BURN
	assert_eq([_damage(given), _damage(given, EMBER)], [19, PLAIN], "a burn leaves special moves alone")
	given.mons[0].ability = Gen4BattleIds.ABILITY_GUTS
	assert_eq(_damage(given), 54)


func test_a_critical_hit_ignores_what_would_weaken_it() -> void:
	var given: Gen4Battle = _duel()
	given.mons[0].stages[Gen4BattleIds.BATTLE_STAT_ATTACK] = 4
	given.mons[1].stages[Gen4BattleIds.BATTLE_STAT_DEFENSE] = 8
	assert_eq(_damage(given, TACKLE, Gen4BattleIds.SIDE_CONDITION_REFLECT, 0, 2), PLAIN)


func test_weather_bends_fire_unless_somebody_clears_the_sky() -> void:
	var given: Gen4Battle = _duel()
	assert_eq([_damage(given, EMBER, 0, Gen4BattleIds.FIELD_CONDITION_RAINING_PERM), _damage(given, EMBER, 0, Gen4BattleIds.FIELD_CONDITION_SUNNY_PERM)], [19, 54])
	given.mons[1].ability = Gen4BattleIds.ABILITY_CLOUD_NINE
	assert_eq(_damage(given, EMBER, 0, Gen4BattleIds.FIELD_CONDITION_RAINING_PERM), PLAIN)


func test_types_stack_and_abilities_shut_them_out() -> void:
	var given: Gen4Battle = _duel()
	var hit: Callable = func(type: int, first: int, second: int) -> Array:
		given.mons[1].types = [first, second] as Array[int]
		var out: Vector2i = given._type_chart(EMBER if type == 10 else TACKLE, type, 0, 1, 100, 0)
		return [out.x, out.y]
	given.mons[0].types = [1, 1] as Array[int]
	assert_eq(hit.call(10, 12, 12), [200, Gen4BattleIds.MOVE_STATUS_SUPER_EFFECTIVE])
	assert_eq(hit.call(10, 12, 11), [100, 0], "one makes up for the other")
	assert_eq(hit.call(0, 7, 7)[1], Gen4BattleIds.MOVE_STATUS_INEFFECTIVE)
	given.mons[1].volatile |= Gen4BattleIds.VOLATILE_CONDITION_FORESIGHT
	assert_eq(hit.call(0, 7, 7), [100, 0], "a ghost that was identified")
	given.mons[1].ability = Gen4BattleIds.ABILITY_WONDER_GUARD
	assert_ne(hit.call(10, 11, 11)[1] & Gen4BattleIds.MOVE_STATUS_WONDER_GUARD, 0)
	assert_eq(hit.call(10, 12, 12)[1] & Gen4BattleIds.MOVE_STATUS_WONDER_GUARD, 0)
	given.mons[0].types = [10, 10] as Array[int]
	given.mons[1].ability = 1
	assert_eq(hit.call(10, 1, 1)[0], 150)
	given.mons[0].ability = Gen4BattleIds.ABILITY_ADAPTABILITY
	assert_eq(hit.call(10, 1, 1)[0], 200)


func test_speed_decides_and_trick_room_turns_it_round() -> void:
	var given: Gen4Battle = _duel({"stats": [100, 100, 100, 90, 100, 100]})
	assert_eq(given._compare_speed(0, 1, true), Gen4Battle.SLOWER)
	given.field_mask |= Gen4BattleIds.FIELD_CONDITION_TRICK_ROOM
	assert_eq(given._compare_speed(0, 1, true), Gen4Battle.FASTER)
	given.field_mask = 0
	given.mons[1].status = Gen4BattleIds.MON_CONDITION_PARALYSIS
	assert_eq(given._compare_speed(0, 1, true), Gen4Battle.FASTER)


func test_leftovers_heal_a_sixteenth_at_the_end_of_a_turn() -> void:
	var own: Dictionary = fighter({"item": LEFTOVERS, "stats": [160, 100, 100, 110, 100, 100], "hp": 60})
	var given: Gen4Battle = started([own], [foe()])
	given.files.replace(&"sub_seq", Gen4BattleIds.SUB_RESTORE_A_LITTLE_HP, code([[&"update_health_bar", Gen4BattleIds.BTLSCR_MSG_TEMP], [&"wait"],
		[&"update_health_bar_value", Gen4BattleIds.BTLSCR_MSG_TEMP], [&"end"]]))
	turn(given)
	assert_eq(own["hp"], 60 - 27 + 10)


func test_harsh_weather_of_the_field_comes_in_by_its_own_number() -> void:
	for row: Array in [[&"platinum", 2], [&"heartgold", 1]]:
		var data: Cartridge = cartridge(row[0])
		var rain: Array = [[&"print_message", BURN_NOTE, Gen4BattleIds.TAG_NICKNAME, Gen4BattleIds.BTLSCR_PLAYER], [&"wait"], [&"end"]]
		data.members[&"sub_seq"][Gen4BattleIds.SUB_OVERWORLD_RAIN] = code(rain, row[0])
		var rows: Array[Dictionary] = battle([fighter()], [foe()], {"weather": row[1]}, data).run()
		assert_true(kinds(rows).has("message"), String(row[0]))


func test_a_traded_one_obeys_up_to_the_badges_level() -> void:
	var stranger: Dictionary = {"ot_id": 9, "ot_name": "X", "level": 40}
	var obeys: Callable = func(badges: int, id: StringName) -> bool: return _duel(stranger, {}, {"badges": badges}, id)._obeyed_level() >= 40
	assert_eq([obeys.call(0b111, &"platinum"), obeys.call(0b1111, &"platinum")], [false, true], "four of them")
	assert_eq([obeys.call(0b10111, &"heartgold"), obeys.call(0b1001, &"heartgold")], [false, true], "Johto's fourth")


func test_a_pokemon_that_walks_along_needs_no_ball_where_the_battle_allows_it() -> void:
	var place: Callable = func(type: int, battler: int) -> int: return Gen4BattleSetup.afoot({"type": type, "afoot": {0: 3, 1: 0, 2: 0}}, battler)
	assert_eq([place.call(0, 0), place.call(Gen4BattleIds.BATTLE_TYPE_TRAINER, 1)], [3, 0], "one against one")
	assert_eq([0, 1, 2, 3].map(func(battler: int) -> int: return place.call(Gen4BattleIds.BATTLE_TYPE_TRAINER_DOUBLES, battler)), [3, -1, 3, -1], "a trainer's two share a place")
	assert_eq([0, 1, 2].map(func(battler: int) -> int: return place.call(Gen4BattleIds.BATTLE_TYPE_TRAINER_WITH_AI_PARTNER, battler)), [3, -1, 0], "a partner has one of their own")
	assert_eq(place.call(Gen4BattleIds.BATTLE_TYPE_SAFARI, 0), Gen4BattleSetup.NOBODY)
	assert_eq(Gen4BattleSetup.afoot({"type": 0}, 0), Gen4BattleSetup.NOBODY, "nobody was out")


func test_a_facilitys_trainer_has_last_words_of_their_own() -> void: ## Those of `trtbl` belong to others by the same number.
	var setup: Dictionary = {"type": Gen4BattleIds.BATTLE_TYPE_TRAINER | Gen4BattleIds.BATTLE_TYPE_FRONTIER, "trainer_a": 1, "trainers": {1: {"won": "WON", "lost": "LOST"}}}
	var fight: Gen4Battle = battle([fighter()], [foe()], setup)
	for kind: int in [Gen4BattleText.TRMSG_WIN, 2]:
		fight._print_trainer_line(1, kind)
	assert_eq(fight.events.slice(-2).map(func(row: Dictionary) -> String: return row["text"]), ["WON", "LOST"])


func test_deeds_are_counted_for_the_records_by_each_familys_own_numbers() -> void: ## Machines, saves and the villa's furniture go by them.
	var given: Gen4Battle = started([fighter()], [foe()])
	given._record(1, 1, 41)
	given._record(1, Gen4BattleIds.BATTLER_TYPE_SOLO_PLAYER, 96)
	given._record(0, Gen4BattleIds.BATTLER_TYPE_SOLO_PLAYER, Gen4BattleIds.NOT_COUNTED)
	assert_eq(given.results["records"], {41: 1}, "a foe fainted, and nobody of the player's")
	var numbers: Dictionary[StringName, Array] = {&"diamond": [0, 7], &"platinum": [1, 7], &"heartgold": [2, 8]}
	for family: StringName in numbers:
		var state: Gen4State = Gen4State.new()
		Gen4FieldDeeds.begun(state, family, {"type": Gen4BattleSetup.TYPE.wild})
		Gen4FieldDeeds.begun(state, family, {"type": Gen4BattleSetup.TYPE.tutorial})
		Gen4FieldDeeds.ended(null, state, family, {"type": Gen4BattleSetup.TYPE.wild}, {"outcome": Gen4BattleIds.BATTLE_RESULT_WIN, "records": {41: 1}})
		assert_eq([Gen4FieldRecords.value(state, numbers[family][1]), Gen4FieldRecords.value(state, 41)], [1, 1], "%s: the battle, not the lesson" % family)
		assert_gt(Gen4FieldRecords.value(state, numbers[family][0]), 0, "%s: the score" % family)
