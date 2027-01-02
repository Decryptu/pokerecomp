extends Gen5BattleTest


func test_a_blow_follows_the_formula_and_the_type_chart() -> void:
	for row: Array in [[TACKLE, 30, 36], [FIRE, 40, 48], [GRASS, 10, 12]]:
		for dice: int in 20:
			var battle: Gen5Battle = _battle([_mon(9, row[0])], [_mon(1, SPORE)], {"random": _dice(dice)})
			var first: Dictionary = _play(battle, 1).filter(func(shown: Dictionary) -> bool: return shown["kind"] == "hit")[0]["targets"][0]
			var lost: int = first["from"] - first["to"]
			assert_true(lost >= row[1] and lost <= row[2] or lost >= row[1] * 2 and lost <= row[2] * 2 + 1, "%d took %d" % [row[0], lost])


func test_ghosts_do_not_touch_a_normal_one() -> void:
	var shown: Array[Dictionary] = _play(_battle([_mon(9, GHOST)], [_mon(1, GHOST)]), 3)
	assert_true(shown.filter(func(row: Dictionary) -> bool: return row["kind"] == "hit").is_empty())


func test_priority_comes_before_speed() -> void:
	assert_eq(_attackers(_play(_battle([_mon(1, TACKLE)], [_mon(9, TACKLE)]), 1)), [1, 0])
	assert_eq(_attackers(_play(_battle([_mon(1, QUICK_ATTACK)], [_mon(9, TACKLE)]), 1)), [0, 1])


func test_one_that_comes_asleep_wakes_up() -> void:
	for dice: int in 20:
		var sleeper: Dictionary = _mon(9, TACKLE)
		sleeper["status"] = 1
		var battle: Gen5Battle = _battle([sleeper], [_mon(1, GHOST)], {"random": _dice(dice)})
		_play(battle, 1)
		assert_true(battle.mons[0].has(Gen5BattleIds.SLEEP))
		_play(battle, 4)
		assert_false(battle.mons[0].has(Gen5BattleIds.SLEEP))


func test_another_follows_the_one_that_falls() -> void:
	var battle: Gen5Battle = _battle([_mon(1, GHOST), _mon(9, FIRE)], [_mon(5, FIRE), _mon(5, GHOST)])
	var shown: Array[Dictionary] = _play(battle)
	assert_eq(battle.results["outcome"], "won")
	assert_eq(shown.filter(func(row: Dictionary) -> bool: return row["kind"] == "faint").map(func(row: Dictionary) -> int: return row["number"]), [0, 6, 7])


func test_a_party_of_one_can_stand_in_a_double_battle() -> void:
	var battle: Gen5Battle = _battle([_mon(9, FIRE)], [_mon(1, TACKLE)], {"style": Gen5BattleIds.DOUBLES})
	_play(battle)
	assert_eq(battle.results["outcome"], "won")


func test_the_same_dice_make_the_same_battle() -> void:
	var fights: Array = range(2).map(func(_time: int) -> Array:
		return _play(_battle([_mon(4, TACKLE), _mon(5, FIRE)], [_mon(5, TACKLE), _mon(4, GRASS)], {"style": Gen5BattleIds.DOUBLES})))
	assert_eq(str(fights[0]), str(fights[1]))


func test_black_and_white_lose_the_top_of_a_great_experience() -> void:
	var earned: Callable = func(id: StringName) -> int:
		_data.id = id
		var shown: Array[Dictionary] = _play(_battle([_mon(9, FIRE, 99)], [_mon(1, GHOST, 100)], {"no_experience": false}))
		return shown.filter(func(row: Dictionary) -> bool: return row["kind"] == "exp_gained")[0]["amount"]
	assert_between(earned.call(&"black"), 4000, 6000)
	assert_between(earned.call(&"black2"), 18000, 19000)


func test_wonder_room_swaps_defense_base_once() -> void:
	var mon := Gen5Battler.new()
	mon.stats = [100, 60, 120, 80, 90]
	mon.stages = [0, 6, 8, 6, 6, 6, 6, 6]
	mon.room = func() -> bool: return true
	assert_eq(mon.raw(Gen5BattleIds.DEFENSE), 80)
	assert_eq(mon.stat(Gen5BattleIds.DEFENSE), 160)
	assert_eq(mon.stat(Gen5BattleIds.SP_DEFENSE), 60)
