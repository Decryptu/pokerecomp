extends Gen3FrontierTest

const PIKE: String = "CallBattlePikeFunction"
const Room = Gen3FrontierPike.Room


class PikeCartridge extends FrontierCartridge: # Species 7 is of Steel and Ice, and 8 has Limber.
	const WARDING: Array = [Gen3BattleIds.ABILITY_LIMBER, 0]

	func species(number: int) -> Dictionary:
		return super(number).merged({"types": [Gen3BattleIds.TYPE_STEEL, Gen3BattleIds.TYPE_ICE] if number == 7 else [0, 0], "abilities": WARDING if number == 8 else [0, 0]}, true)


func _pike() -> Gen3FrontierPike:
	return tower as Gen3FrontierPike


func _open(room: int = 1, streak: int = 0) -> void:
	events.party.assign(["ONE", "TWO", "THREE"].map(Gen3MenuFixture.mon))
	state["hinted"] = [0, Room.SINGLE]
	_enter(0, 0, Gen3Frontier.Site.PIKE, PIKE)
	_call(PIKE, 28)
	state["streaks_won"]["5_0_0"] = streak
	state["battle"] = room


func _behind(door: int) -> int:
	events.var_set(0x8007, door)
	_call(PIKE, 0)
	return _call(PIKE, 5)


func _ailments() -> Array:
	return events.party.map(func(mon: Dictionary) -> int: return mon["status"])


func test_the_hinted_door_keeps_its_word_and_the_others_differ() -> void:
	_open()
	for kind: int in [Room.SINGLE, Room.NPC, Room.STATUS, Room.WILD, Room.HARD]:
		state["hinted"] = [1, kind]
		assert_eq(_behind(1), kind)
		for time: int in 12:
			var hints: PackedByteArray = tower._assets.bytes("pike_hints")
			assert_ne(hints[_behind(time % 2 * 2)], hints[kind])


func test_rooms_that_would_do_nothing_are_not_drawn() -> void:
	_open()
	_call(PIKE, 24, 1)
	events.party.map(func(mon: Dictionary) -> void: mon["status"] = Gen3BattleIds.STATUS1_BURN)
	events.party[1]["hp"] = 0
	events.party[2]["hp"] = 0
	state["hinted"] = [1, Room.SINGLE]
	var met: Array = range(60).map(func(_time: int) -> int: return _behind(0))
	assert_eq([Room.STATUS, Room.DOUBLE, Room.FULL_HEAL, Room.PART_HEAL].filter(func(kind: int) -> bool: return kind in met), [])
	for time: int in 60:
		_call(PIKE, 17)
		assert_does_not_have([Room.STATUS, Room.DOUBLE, Room.FULL_HEAL, Room.PART_HEAL], state["hinted"][1])


func test_the_queen_waits_behind_every_door_when_she_is_due() -> void:
	_open(14, 26)
	assert_eq(_call(PIKE, 17), 1)
	assert_eq([state["hinted"][1], _behind(0), _behind(2)], [Room.BRAIN, Room.BRAIN, Room.BRAIN])
	events.party[0]["hp"] = 1
	events.party[1]["hp"] = 1
	state["hinted"] = [0, Room.BRAIN]
	events.var_set(0x8007, 1)
	assert_eq([_call(PIKE, 23), events.party.filter(func(mon: Dictionary) -> bool: return mon["hp"] == 1).size()], [1, 1])


func test_an_ailment_takes_one_then_two_then_all() -> void:
	for row: Array in [[4, 1], [5, 2], [9, 2], [10, 3]]:
		_open(row[0])
		state["hinted"] = [0, Room.STATUS]
		_behind(0)
		assert_eq(_ailments().filter(func(status: int) -> bool: return status != 0).size(), row[1])


func test_an_ailment_spares_a_type_and_an_ability() -> void:
	var data := PikeCartridge.new()
	data.id = RomRegistry.EMERALD
	tower.data = data
	var seen: Dictionary = {}
	for time: int in 60:
		_open(14)
		events.party[0]["species"] = 7
		events.party[1]["species"] = 8
		state["hinted"] = [0, Room.STATUS]
		_behind(0)
		var struck: int = events.party[2]["status"]
		seen[struck] = _ailments()
		assert_eq(_call(PIKE, 12), 1 if struck == Gen3BattleIds.STATUS1_FREEZE else events.pike_room["by"])
	assert_eq(seen[Gen3BattleIds.STATUS1_TOXIC_POISON], [0, 128, 128], "Steel")
	assert_eq(seen[Gen3BattleIds.STATUS1_FREEZE], [0, 32, 32], "Ice")
	assert_eq(seen[Gen3BattleIds.STATUS1_PARALYSIS], [64, 0, 64], "Limber")


func test_a_double_room_sends_two_with_one_pokemon_each() -> void:
	_open(3)
	state["hinted"] = [0, Room.DOUBLE]
	_behind(0)
	_call(PIKE, 4)
	assert_ne(tower.battle.opponent_a, tower.battle.opponent_b)
	assert_eq(state["trainers"].slice(1, 3), [tower.battle.opponent_b, tower.battle.opponent_a])
	events.var_set(0x8004, Gen3FrontierPike.PIKE_DOUBLE)
	var foe: Dictionary = tower.opponent()
	assert_eq([foe["party"].size(), foe["second"]["party"].size()], [1, 1])


func test_a_room_heals_only_who_needs_it() -> void:
	_open(5)
	events.party[1]["hp"] = 3
	assert_eq(_call(PIKE, 25), 0)
	_call(PIKE, 13)
	assert_eq([events.party[1]["hp"], _call(PIKE, 25)], [Gen3Mon.max_hp(events.party[1]), 1])
	events.party[2]["pp"] = [1]
	assert_eq(_call(PIKE, 25), 0)


func test_a_challenge_gives_back_what_was_held() -> void:
	_open()
	events.saved_party.assign(events.party.map(func(mon: Dictionary) -> Dictionary: return mon.merged({"item": 5 + int(mon["nickname"] == "TWO")}, true)))
	state["chosen"] = [1, 0, 2]
	_call(PIKE, 26)
	assert_eq(state["held"], [6, 5, 5])
	_call(PIKE, 27)
	assert_eq(events.party.map(func(mon: Dictionary) -> int: return mon["item"]), [5, 6, 5])


func test_a_challenge_is_saved_where_the_player_stands() -> void:
	_open()
	_call(PIKE, 8, Gen3Frontier.Status.SAVING)
	assert_eq([state["status"], state["paused"], _requested("save_progress")], [Gen3Frontier.Status.SAVING, 1, [{"kind": "save_progress", "here": true}]])


func test_the_wild_room_follows_the_streak_and_the_level() -> void:
	_open()
	assert_eq(_pike().wild_floor(), {}, "Only on its own floor.")
	for row: Array in [[0, 0, 0], [280, 0, 0], [281, 0, 1], [561, 1, 2], [841, 1, 3]]:
		state["streaks_won"]["5_0_%d" % row[1]] = row[0]
		state["level_mode"] = row[1]
		var tuned: Dictionary = _pike()._tune_pike_mon(40 + row[2])
		assert_eq([tuned["level"], tuned["moves"][0], tuned["flags"]], [46 if row[1] == 0 else Gen3FrontierPike.LEAST_OPEN, 60 + row[2], Gen3BattleState.Type.PIKE])
	events.party[0]["level"] = 90
	assert_eq(_pike()._tune_pike_mon(43)["level"], 85)


func test_the_light_dims_three_times_and_lets_the_script_go_on() -> void:
	_call(PIKE, 15)
	assert_true(tower.waits)
	var steps: int = 0
	while _requested("script_enable").is_empty() and steps < 200:
		tower.step()
		steps += 1
	assert_eq(steps, 48)
	assert_eq(tower.step(), [] as Array[Dictionary])


func test_the_curtain_closes_in_three_stages() -> void:
	tower.run("CloseBattlePikeCurtain")
	var redrawn: int = 0
	for frame: int in 12:
		tower.step()
		redrawn += _requested("redraw_map").size()
	assert_eq([redrawn, _requested("script_enable").size()], [3, 1])
	var corner: Vector2i = tower.avatar.object().current + Gen3FrontierPike.CURTAIN.position
	assert_eq(tower.avatar.objects.camera.grid.metatile_id_at(corner.x, corner.y), Gen3FrontierPike.CURTAIN_TILE + 64)
