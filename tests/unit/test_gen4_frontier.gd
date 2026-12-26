extends GutTest

const Mode = Gen4FrontierTower.Mode


class Cartridge:
	extends GameData

	func gen4_files() -> Gen4Files:
		return Gen4Files.from_members({})


func _tower(state: Gen4State) -> Gen4FrontierTower:
	var data := Cartridge.new()
	data.id = &"platinum"
	return Gen4FrontierTower.new(data, state)


func _round(tower: Gen4FrontierTower, mode: Mode, won: int) -> void:
	tower.start(mode)
	tower.run["slots"] = [0]
	for _battle: int in won:
		tower.beat_one()
	tower.finish(tower.round_won())


func test_a_streak_grows_by_rounds_and_ends_with_a_defeat() -> void:
	var state := Gen4State.new(RomRegistry.PLATINUM)
	state.party.append({"species": 25, "level": 60, "personality": 7})
	var tower: Gen4FrontierTower = _tower(state)
	for paid: int in [3, 3, 4, 4]:
		_round(tower, Mode.SINGLE, 7)
		assert_eq(tower.pay(tower.points()), paid)
	assert_eq(state.extra["battle_points"], 14)
	_round(tower, Mode.SINGLE, 2)
	assert_eq([tower.stat(0), tower.stat(1), tower.room(Mode.SINGLE)], [30, 30, 0], "the two battles before the defeat count")
	assert_false(tower.standing(Mode.SINGLE))
	var news := Gen4Television.new(state)
	assert_eq([news.segment_of(Gen4Television.Kind.RECORDS, 1), news.body_of(Gen4Television.Kind.RECORDS, 1).decode_u16(0)],
		[Gen4TelevisionNews.Record.TOWER, 30], "the television hears of the best streak")
	_round(tower, Mode.SINGLE, 7)
	assert_eq([tower.stat(0), tower.stat(1)], [30, 7], "the best streak stays")
	assert_eq([tower.stat(2), tower.stat(3)], [0, 0], "the double battles have their own")


func test_a_round_left_by_switching_off_is_lost() -> void:
	var state := Gen4State.new()
	var tower: Gen4FrontierTower = _tower(state)
	_round(tower, Mode.SINGLE, 7)
	tower.start(Mode.SINGLE)
	assert_eq(_tower(state).run["streak"], 7, "the challenge is found again in the save")
	tower.abandon()
	assert_eq([tower.stat(0), tower.stat(1)], [7, 0])
	assert_false(tower.standing(Mode.SINGLE))


func test_who_may_enter() -> void:
	var state := Gen4State.new()
	for row: Array in [[25, 0], [25, 0], [150, 0], [6, 5], [9, 5]]:
		state.party.append({"species": row[0], "item": row[1], "level": 60, "hp": 1})
	assert_true(Gen4FrontierTower.eligible(state, 2))
	assert_false(Gen4FrontierTower.eligible(state, 3), "two of a species, a banned one and two of an item")
	state.party[4]["item"] = 0
	assert_true(Gen4FrontierTower.eligible(state, 3))


func test_a_trophy_without_room_is_offered_again() -> void:
	var state := Gen4State.new()
	var tower: Gen4FrontierTower = _tower(state)
	tower.set_stat(0, 55)
	var refuses := func(_item: int) -> bool: return false
	var takes := func(_item: int) -> bool: return true
	assert_eq(tower.trophy(false), 1)
	assert_eq(tower.trophy(true, refuses), 4)
	assert_eq(tower.trophy(false), 4)
	assert_eq(tower.trophy(true, takes), 1)
	assert_eq(tower.trophy(true, takes), 2)
	assert_eq(tower.trophy(false), 0, "the third asks for a hundred")


func _hall(state: Gen4State) -> Gen4FrontierBattleHall:
	var data := Cartridge.new()
	data.id = &"platinum"
	return Gen4FrontierBattleHall.new(data, state)


func test_a_type_rises_as_it_is_beaten_and_a_round_in_the_hall_pays() -> void:
	var state := Gen4State.new()
	state.party = [{"species": 25, "level": 50}]
	var hall: Gen4FrontierBattleHall = _hall(state)
	hall.start(Gen4FrontierBattleHall.Mode.SINGLE, [0])
	var levels: Array[int] = []
	for square: int in Gen4FrontierBattleHall.ROUND:
		hall.square = square % 3
		levels.append(hall.foe_level())
		hall.rise()
		hall.run["streak"] += 1
		hall.beat_one()
	hall.finish(true)
	assert_true(hall.enter_record())
	assert_eq(hall.run["ranks"].slice(0, 4), [4, 3, 3, 0])
	assert_eq([levels[0], levels[1], levels[9]], [29, 30, 35], "higher by the rank, and by half a level for each other type begun")
	assert_eq([hall.stat(34), hall.stat(35), hall.record(Gen4FrontierBattleHall.Mode.SINGLE, 25)], [10, 10, 10])
	hall.start(Gen4FrontierBattleHall.Mode.SINGLE, [0])
	assert_eq(hall.run["ranks"].slice(0, 4), [4, 3, 3, 0], "the ranks are kept for the next round")
	hall.run["streak"] = 49
	assert_eq(hall.head(), Gen4FrontierBattleHall.Kind.SILVER)
	hall.finish(false)
	hall.start(Gen4FrontierBattleHall.Mode.SINGLE, [0])
	assert_eq(hall.run["ranks"].slice(0, 4), [0, 0, 0, 0], "and lost with a battle")


func test_a_round_that_rests_in_a_hall_goes_through_a_cartridge_save() -> void:
	var flags: Dictionary = {"factory_flags": 0x21, "hall_flags": 2, "castle_flags": 1, "arcade_flags": 2, "castle_heard": true}
	var factory: Dictionary = {"mode": 1, "open": 1, "battle": 3, "kept": true, "trainers": range(300, 314)}
	var row := func(number: int) -> Dictionary: return {"set": number, "ivs": 31 - number % 7, "personality": 0xFFFFFFF0 + number % 7}
	factory["party"] = [700, 701, 704].map(row)
	factory["foes"] = [702, 703, 705].map(row)
	var hall: Dictionary = {"mode": 1, "battle": 6, "kept": true, "slots": [4, 2], "trainers": range(14), "sets": range(400, 414)}
	var castle: Dictionary = {"mode": 1, "battle": 2, "kept": true, "slots": [5, 0, 3], "trainers": range(20, 34), "sets": [900, 901, 902]}
	castle["party"] = range(3).map(func(slot: int) -> Dictionary: return {"hp": 300 + slot, "status": 0x80 << slot * 8, "item": 400 + slot, "pp": [slot, 5, 0, 61]})
	var arcade: Dictionary = {"mode": 1, "battle": 4, "kept": true, "slots": [2, 5, 1], "trainers": range(40, 54), "sets": [7, 8, 9], "speed": 6, "random": 1}
	arcade["party"] = [{"item": 153}, {"item": 0}, {"item": 230}]
	for one: Array in [[&"platinum", 562, "factory", factory], [&"heartgold", 276, "hall", hall], [&"heartgold", 277, "castle", castle], [&"platinum", 565, "arcade", arcade]]:
		var bytes := PackedByteArray()
		bytes.resize(0x1700)
		var memory: Dictionary = flags.merged({one[2]: one[3], "flags": 0, "seed": 0})
		var pack := Gen4SramBlock.new(null, bytes, true)
		assert_eq(Gen4SramFrontier.new(pack, {"frontier": 0}, one[0], one[1]).run({"frontier": memory}), "")
		var back: Dictionary = {}
		Gen4SramFrontier.new(Gen4SramBlock.new(null, pack.bytes, false), {"frontier": 0}, one[0], one[1]).run(back)
		for name: String in flags:
			assert_eq(back["frontier"][name], flags[name], name)
		assert_eq_deep(back["frontier"][one[2]], one[3])
		assert_false(back["frontier"].has("tower"), "The halls and the Tower keep their rounds in one place.")


class Sheet:
	extends Gen4FrontierRecordsPage

	func _furnish() -> void:
		_texts = PackedStringArray(range(64).map(func(entry: int) -> String: return "%s{STRVAR_1 53, 0, 0}" % Entry.find_key(entry)))


func test_each_line_of_a_record_sheet_reads_its_own_number() -> void: ## `battle_frontier_stats.h`
	var data := Cartridge.new()
	data.id = &"platinum"
	var state := Gen4State.new()
	state.extra["frontier"] = {"stats": range(112), "castle_flags": 4}
	for row: Array in [
		[1, Gen4FrontierRecordsPage.Hall.TOWER, "PREV STREAK3 RECORD STREAK2"],
		[2, Gen4FrontierRecordsPage.Hall.CASTLE, "POINTS CURRENT CASTLE_STREAK87 CASTLE_POINTS88 RECORD CASTLE_STREAK86 CASTLE_POINTS90"],
		[1, Gen4FrontierRecordsPage.Hall.FACTORY, "LEVEL_50 TRADES PREV STREAK19 NUMBER21 RECORD STREAK18 NUMBER20 OPEN PREV STREAK23 NUMBER25 RECORD STREAK22 NUMBER24"],
		[0, Gen4FrontierRecordsPage.Hall.ARCADE, "PREV GAMES95 RECORD GAMES94"],
	]:
		var page: Gen4FrontierRecordsPage = autofree(Sheet.new(data, state, row[0], row[1]))
		var told: PackedStringArray = []
		for line: PackedStringArray in page.lines():
			for part: String in line:
				if not part.is_empty():
					told.append(part.replace("{STRVAR_1 53, 0, 0}", "").remove_chars("\u2009"))
		assert_eq(" ".join(told), row[2])
