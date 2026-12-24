extends GutTest # Trainer n is of class n & 1; Pokémon n is species n + 1 with item n / 2 % 4 and every spread bit.

const CLASSES: int = 2


class TowerCartridge extends Gen3FieldFixture:
	func _runs_of(section: StringName) -> Dictionary:
		if section == &"field":
			var joints := PackedByteArray()
			for joint: String in [" and ", ", ", " ", "+", "/", "is", "are"]:
				joints.append_array(Gen3Text.encode(joint))
			return {"tower_joints": joints}
		if section != &"battle_tower":
			return super(section)
		var trainers: PackedByteArray = _blank(100 * Gen3BattleTowerAssets.TRAINER_BYTES)
		var mons: PackedByteArray = _blank(300 * Gen3BattleTowerAssets.MON_BYTES)
		var items: PackedByteArray = _blank(63 * 2)
		for number: int in 100:
			trainers[number * Gen3BattleTowerAssets.TRAINER_BYTES] = number & 1
			trainers[number * Gen3BattleTowerAssets.TRAINER_BYTES + 1] = Gen3Text.EOS
			trainers[number * Gen3BattleTowerAssets.TRAINER_BYTES + 9] = 1
		for number: int in 300:
			var at: int = number * Gen3BattleTowerAssets.MON_BYTES
			mons.encode_u16(at, number + 1)
			mons[at + 2] = number / 2 % 4
			mons[at + 3] = number & 1
			mons.encode_u16(at + 4, Gen3BattleTower.FRUSTRATION)
			mons[at + 12] = 0b000011
		for number: int in 4:
			items.encode_u16(number * 2, [0, 13, 24, 68][number])
		return {"trainers": trainers, "mons_50": mons, "mons_100": mons, "items": items, "male_classes": PackedByteArray([0]), "male_people": PackedByteArray([40]),
			"female_classes": PackedByteArray([1]), "female_people": PackedByteArray([41]), "banned": PackedByteArray([150, 0]), "short_prizes": PackedByteArray([13, 0]),
			"long_prizes": PackedByteArray([24, 0]), "class_pictures": PackedByteArray([5, 6]), "class_numbers": PackedByteArray([7, 8]),
			"class_names": Gen3Text.encode("BOY").duplicate() + _blank(Gen3Layout.TRAINER_CLASS_NAME_SIZE * CLASSES)}


var events: Gen3EventData
var tower: Gen3BattleTower
var state: Dictionary


func before_each() -> void:
	var field: Gen3FieldScreen = Gen3FieldFixture.stand(RomRegistry.RUBY)
	var data := TowerCartridge.new()
	data.id = RomRegistry.RUBY
	events = field.host.battle_specials.events
	events.bag = Gen3Bag.new(data, events)
	tower = field.host.battle_specials.tower
	tower.data = data
	tower._assets = data.gen3_assets(&"battle_tower")
	state = Gen3BattleTower.of(events)
	tower.run("BattleTowerMapScript2")


func _ask(special: String, asked: int, value: int = 0) -> int:
	events.var_set(0x8004, asked)
	events.var_set(0x8005, value)
	tower.run(special)
	return events.var_get(Gen3ScriptServices.VAR_RESULT)


func test_a_challenge_never_meets_a_trainer_twice_and_ends_on_a_harder_one() -> void:
	for battle: int in range(1, 8):
		tower.run("ChooseNextBattleTowerTrainer")
		assert_between(int(state["trainer"]), 0 if battle < 7 else 20, 19 if battle < 7 else 29)
		assert_eq(events.var_get(Gen3BattleTower.VAR_PERSON), 40 + (int(state["trainer"]) & 1))
		assert_eq(_ask("SetBattleTowerProperty", 6), battle + 1)
	var fought: Array = state["fought"]
	assert_eq(fought.size(), 6)
	for number: int in fought:
		assert_eq(fought.count(number), 1)
	state["challenges"] = [8, 1]
	state["battles"] = [1, 1]
	tower.run("ChooseNextBattleTowerTrainer")
	assert_between(int(state["trainer"]), 70, 99, "Past the seventh challenge everyone is of the last thirty.")


func test_a_trainer_brings_three_who_share_neither_species_nor_item() -> void:
	for row: Array in [[0, 6, 1, 60], [35, 12, 61, 120], [99, 31, 201, 300]]:
		state["trainer"] = row[0]
		var foe: Dictionary = tower.opponent()
		var team: Array = foe["party"]
		assert_eq([foe["picture"], foe["class"]], [5 + (int(row[0]) & 1), 7 + (int(row[0]) & 1)])
		assert_eq(team.size(), 3)
		for mon: Dictionary in team:
			assert_between(int(mon["species"]), int(row[2]), int(row[3]))
			assert_eq(int(mon["species"]) & 1, 0, "Only those of the kind the trainer asks for.")
			assert_eq([mon["level"], mon["ivs"][0], mon["friendship"]], [50, row[1], 0])
			assert_eq(mon["evs"], [255, 255, 0, 0, 0, 0])
			assert_eq(team.filter(func(other: Dictionary) -> bool: return other["species"] == mon["species"]).size(), 1)
		var held: Array = team.map(func(mon: Dictionary) -> int: return mon["item"]).filter(func(item: int) -> bool: return item != 0)
		assert_true(held.all(func(item: int) -> bool: return held.count(item) == 1))


func test_who_may_enter_depends_on_level_species_and_held_items() -> void:
	var mons: Array = [1, 2, 3].map(func(species: int) -> Dictionary: return Gen3MenuFixture.mon("P%d" % species, {"species": species, "level": 50}))
	var refused := func(level: int, change: Dictionary) -> int:
		events.party.assign(mons.map(func(mon: Dictionary) -> Dictionary: return mon.duplicate(true)))
		events.party[2].merge(change, true)
		events.party[1]["item"] = 13
		events.var_set(Gen3ScriptServices.VAR_RESULT, level)
		tower.run("CheckPartyBattleTowerBanlist")
		return events.var_get(0x8004)
	assert_eq(refused.call(0, {}), 0)
	assert_eq([refused.call(0, {"level": 51}), refused.call(1, {"level": 51})], [1, 0])
	for change: Dictionary in [{"egg": true}, {"species": 150}, {"species": 1}, {"item": 13}]:
		assert_eq(refused.call(1, change), 1, str(change))
	assert_eq(tower.services.strings[0], " is", "Only those already caught are named.")
	events.set_caught(150)
	assert_eq(refused.call(1, {"egg": true}), 1)
	assert_eq(tower.services.strings[0], " and MON150+are")


func test_a_streak_is_kept_by_level_and_a_loss_ends_it() -> void:
	_ask("SetBattleTowerProperty", 1, 1)
	for win: int in 3:
		_ask("SetBattleTowerProperty", 6)
	assert_eq(_ask("BattleTowerUtil", 9), 3)
	_ask("BattleTowerUtil", 13)
	assert_eq([state["records"], state["streaks"], state["best"], state["wins"]], [[0, 3], [0, 3], 3, 3])
	_ask("SaveBattleTowerProgress", Gen3BattleTower.State.LOST)
	tower.run("BattleTowerMapScript2")
	assert_eq(events.var_get(Gen3BattleTower.VAR_TEMP_0), 3)
	_ask("SetBattleTowerProperty", 11)
	assert_eq([_ask("BattleTowerUtil", 9), state["records"]], [0, [0, 3]])


func test_a_full_bag_leaves_the_prize_for_later() -> void:
	tower.run("DetermineBattleTowerPrize")
	assert_eq(state["prize"], 13)
	state["challenges"] = [7, 1]
	tower.run("DetermineBattleTowerPrize")
	assert_eq(state["prize"], 24, "Better ones after the fifth challenge.")
	tower.run("GiveBattleTowerPrize")
	assert_eq(events.var_get(Gen3ScriptServices.VAR_RESULT), 1)
	assert_true(events.bag.has(24, 1))
	for item: int in range(30, 60):
		events.bag.add(item, 1)
	state["prize"] = 13
	tower.run("GiveBattleTowerPrize")
	assert_eq([events.var_get(Gen3ScriptServices.VAR_RESULT), state["states"][0]], [0, Gen3BattleTower.State.PRIZE_LEFT])


func test_fifty_six_in_a_row_ribbon_those_who_fought() -> void:
	events.party.assign([Gen3MenuFixture.mon("A"), Gen3MenuFixture.mon("B")])
	state["chosen"] = [1]
	state["challenges"] = [9, 1]
	tower.run("AwardBattleTowerRibbons")
	assert_eq(events.party.map(func(mon: Dictionary) -> Dictionary: return mon["ribbons"]), [{}, {"winning": 1}])
	assert_eq(events.var_get(Gen3ScriptServices.VAR_RESULT), 1)
	tower.run("AwardBattleTowerRibbons")
	assert_eq(events.var_get(Gen3ScriptServices.VAR_RESULT), 0)


func test_resting_saves_the_tower_and_leaves_the_rest_as_last_saved() -> void:
	var game := Gen3Game.new(Gen3FieldFixture.stand(RomRegistry.RUBY))
	var rows: Array = []
	game.save = func(row: Dictionary) -> bool:
		rows.append(row)
		return true
	game.events.party.assign([Gen3MenuFixture.mon("A"), Gen3MenuFixture.mon("B")])
	game.store()
	game.events.party.pop_back()
	Gen3BattleTower.of(game.events)["wins"] = 4
	game.take({"kind": "save_progress"})
	assert_eq(rows.size(), 2)
	assert_eq([rows[1]["events"]["party"].size(), int(rows[1]["events"]["frontier"]["wins"])], [2, 4])
