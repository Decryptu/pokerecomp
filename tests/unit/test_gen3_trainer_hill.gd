extends Gen3FrontierTest

const HILL: String = "CallTrainerHillFunction"
const PRIZE_AT: int = 600 # Prize n of the cartridge below is item 600 + n.


class HillCartridge extends FrontierCartridge: # The race n, storey s, place p trainer is of class p, brings species n * 8 + s * 2 + p + 1 on, and stands at (4 + p, 8).
	func _runs_of(section: StringName) -> Dictionary:
		if section != &"trainer_tower":
			return super(section)
		var hill: PackedByteArray = _blank(4 * Gen3TrainerHill.RACE_BYTES)
		for number: int in 32:
			var storey: int = number / 8 * Gen3TrainerHill.RACE_BYTES + 8 + number / 2 % 4 * Gen3TrainerHill.STOREY_BYTES
			hill[storey + number % 2] = 1 + number / 8 * 5
			_put_trainer(hill, storey + 4 + number % 2 * Gen3TrainerHill.HILL_TRAINER_BYTES, number)
			hill[storey + Gen3TrainerHill.STANDS_AT + number % 2] = 0x30 | 4 + number % 2
			hill[storey + Gen3TrainerHill.STANDS_AT + 2] = 0x21
			hill[storey + Gen3TrainerHill.STANDS_AT + 3] = 0x35
			hill[storey + Gen3TrainerHill.GROUND_AT + 17] = 9
			hill.encode_u16(storey + Gen3TrainerHill.WALLS_AT + 2, 1 << 15)
		var prizes: PackedByteArray = _blank(2 * 10 * 6 * 2)
		for row: int in 120:
			prizes.encode_u16(row * 2, PRIZE_AT + row)
		return {"hill": hill, "hill_prizes": prizes, "board_tiles": _blank(0xC0), "board_palette": _blank(32), "board_map": _blank(0x800)}

	static func _put_trainer(hill: PackedByteArray, at: int, number: int) -> void:
		var name: PackedByteArray = Gen3Text.encode("FOE%d" % number)
		for letter: int in name.size():
			hill[at + letter] = name[letter]
		hill[at + Gen3TrainerHill.FACILITY_CLASS_AT] = number % 2
		for speech: int in 4:
			for word: int in 6:
				hill.encode_u16(at + 0x10 + speech * 12 + word * 2, (speech + 1) << 9)
		for slot: int in 6:
			var mon: int = at + Gen3TrainerHill.TEAM_AT + slot * Gen3TimeAttack.MON_BYTES
			hill.encode_u16(mon, number * 6 + slot + 1)
			hill.encode_u16(mon + 4, 33)
			hill[mon + 32] = Gen3Text.EOS

	func world_native_script_offset(name: String) -> int:
		return 77 if name == "trainer_hill_trainer" else -1


func before_each() -> void:
	super()
	tower.data = HillCartridge.new()
	tower.data.id = RomRegistry.EMERALD
	tower._assets = tower.data.gen3_assets(&"battle_tower")
	events.party.assign([Gen3MenuFixture.mon("LOW", {"level": 30}), Gen3MenuFixture.mon("HIGH", {"level": 55}), Gen3MenuFixture.mon("EGG", {"level": 90, "egg": true})])


func _stand_on(storey: int) -> void: # 0 is the entrance and 5 the roof.
	tower.avatar.objects.camera.header["layout_id"] = Gen3TrainerHill.ENTRANCE_LAYOUT + storey


func _race(mode: int, storey: int = 1) -> void:
	_stand_on(0)
	_call(HILL, 17, mode)
	events.var_set(Gen3TrainerHill.VAR_RACING, 1)
	_call(HILL, 0)
	_stand_on(storey)


func test_each_race_lays_and_peoples_its_own_floors() -> void:
	_race(2, 3)
	var templates: Array = tower.avatar.objects.templates
	tower.people(templates)
	assert_eq(templates.map(func(row: Dictionary) -> Array: return [row["local_id"], row["x"], row["y"], row["movement_type"], row["trainer_sight_or_berry_tree_id"], row["script_offset"], row["graphics_id"]]),
		[[1, 4, 8, 8, 5, 77, 20], [2, 5, 8, 9, 3, 77, 21]])
	var grid: Gen3MapGrid = tower.avatar.objects.camera.grid
	grid.width = 32
	grid.blocks.resize(32 * 40)
	tower.lay(grid)
	var block := func(x: int, y: int) -> int: return grid.blocks[(y + Gen3MapGrid.MAP_OFFSET) * grid.width + x + Gen3MapGrid.MAP_OFFSET]
	assert_eq([block.call(1, 6), block.call(0, 6), block.call(1, 5)], [0x3209, 0x3600, 0x3200], "The race's own ground lies below the landing.")


func test_a_pair_fights_at_the_partys_best_level_and_is_met_once() -> void:
	_race(1, 2)
	tower.battle.opponent_a = tower.trainer_of(1)
	tower.battle.opponent_b = tower.trainer_of(2)
	var foe: Dictionary = tower.fight(true)
	assert_eq([foe["name"], foe["second"]["name"], foe["flags"]], ["FOE10", "FOE11", Gen3BattleState.Type.TRAINER_TOWER])
	assert_eq(foe["party"].map(func(mon: Dictionary) -> Array: return [mon["species"], mon["level"]]), [[61, 55], [62, 55], [63, 55]])
	assert_eq(foe["second"]["party"].map(func(mon: Dictionary) -> int: return mon["species"]), [70, 71, 72], "The second brings the other half of their team.")
	tower.beaten(1, Gen3ObjectEvents.ObjectEvent.new())
	assert_eq([1, 2].map(tower.has_fought), [true, false])
	_stand_on(3)
	assert_eq([1, 2].map(tower.has_fought), [false, false], "Each floor has its own.")
	_call(HILL, 12)
	assert_eq([1, 2].map(tower.has_fought), [true, true])
	assert_eq(tower.trainer_of(3), -1)


func test_only_a_race_under_way_is_a_challenge() -> void:
	_stand_on(0)
	assert_eq([tower.hall(), _call(HILL, 10)], [&"", 0])
	_race(0, 4)
	assert_eq([tower.hall(), _call(HILL, 10)], [&"hill", 1])
	_stand_on(6)
	assert_eq(tower.hall(), &"", "Nor is anywhere else.")
	_stand_on(5)
	assert_eq([_call(HILL, 1), tower.hall(), _call(HILL, 1)], [0, &"", 1])


func test_the_owners_prize_goes_by_the_time_and_the_race() -> void:
	for row: Array in [[0, 0, 0], [0, 12, 1], [0, 17, 4], [0, 60, 5], [3, 0, 6]]: # The eight trainers' numbers cancel each other out; only Expert takes the next list.
		_race(row[0], 5)
		Gen3TimeAttack.record(events)["timer"] = row[1] * 3600
		assert_eq(_call(HILL, 2), 0)
		assert_true(events.bag.has(PRIZE_AT + row[2], 1), str(row))
		assert_eq([tower.services.strings[1], _call(HILL, 2)], ["ITEM%d" % (PRIZE_AT + row[2]), 2])


func test_a_full_bag_leaves_the_prize_with_the_owner() -> void:
	_race(0, 5)
	var other: int = 900
	while events.bag.add(other, 1):
		other += 1
	assert_eq([_call(HILL, 2), Gen3TimeAttack.record(events)["prize"]], [1, false])


func test_a_lost_race_is_told_once_at_the_counter() -> void:
	_race(1, 2)
	_call(HILL, 5)
	assert_eq(_call(HILL, 16), 0)
	_stand_on(0)
	assert_eq([_call(HILL, 6), _call(HILL, 6), _call(HILL, 16)], [0, 2, 1])


func test_the_first_visit_asks_for_a_save() -> void:
	assert_eq(_call(HILL, 13), 0)
	_call(HILL, 14)
	assert_eq(_call(HILL, 13), 1)
	_call(HILL, 15)
	assert_eq(_call(HILL, 13), 0)


func test_the_time_board_comes_up_from_the_script() -> void:
	tower.run("ShowTrainerHillRecords")
	assert_eq(_requested("field_special").map(func(row: Dictionary) -> String: return row["name"]), ["ShowTrainerHillRecords"])
