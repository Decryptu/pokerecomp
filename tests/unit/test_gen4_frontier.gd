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
	for _battle: int in won:
		tower.beat_one()
	tower.finish(tower.round_won())


func test_a_streak_grows_by_rounds_and_ends_with_a_defeat() -> void:
	var state := Gen4State.new()
	var tower: Gen4FrontierTower = _tower(state)
	for paid: int in [3, 3, 4, 4]:
		_round(tower, Mode.SINGLE, 7)
		assert_eq(tower.pay(tower.points()), paid)
	assert_eq(state.extra["battle_points"], 14)
	_round(tower, Mode.SINGLE, 2)
	assert_eq([tower.stat(0), tower.stat(1), tower.room(Mode.SINGLE)], [30, 30, 0], "the two battles before the defeat count")
	assert_false(tower.standing(Mode.SINGLE))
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
