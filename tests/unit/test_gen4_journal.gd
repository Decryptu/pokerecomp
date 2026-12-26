extends Gen4FieldTest

const Place = Gen4Journal.Place
const Fate = Gen4Journal.Fate
const DAY: Array[int] = [26, 3, 10, 2]
const CAVE: Dictionary = {"type": 3, "label": 48}
const OPEN: Dictionary = {"type": 1, "label": 8}
const HOUSE: Dictionary = {"type": 4, "label": 90}


func _state(id: StringName = RomRegistry.PLATINUM) -> Gen4State:
	var state := Gen4State.new(id)
	state.set_flag(Gen4Journal.FLAG, true)
	return state


func _places(state: Gen4State) -> Array:
	return Gen4Journal.new(state).page(0).places.map(func(row: Dictionary) -> Array: return [row.kind, row.about, row.trainer])


func test_nothing_is_written_before_it_is_owned_nor_in_johto() -> void:
	for state: Gen4State in [Gen4State.new(RomRegistry.PLATINUM), _state(RomRegistry.HEARTGOLD)]:
		Gen4Journal.new(state).open_day(DAY, 3)
		Gen4Journal.note(state, Place.RESTED)
		Gen4Journal.battle(state, 3, 9)
		Gen4Journal.meet(state, Fate.CAUGHT, 25, 0, 1)
		assert_false(state.extra.has(Gen4Journal.KEY))
		assert_false(Gen4Journal.new(state).overdue(DAY))


func test_a_new_day_takes_a_page_and_the_eleventh_falls_out() -> void:
	var state: Gen4State = _state()
	for day: int in range(1, 13):
		Gen4Journal.new(state).open_day([26, 3, day, day % 7], 100 + day)
		Gen4Journal.new(state).open_day([26, 3, day, day % 7], 999)
	var journal := Gen4Journal.new(state)
	assert_eq(range(10).map(func(number: int) -> int: return journal.page(number).day), range(12, 2, -1))
	assert_eq(range(10).map(func(number: int) -> int: return journal.page(number).map), range(112, 102, -1))
	assert_eq([journal.page(0).year, journal.page(0).month, journal.page(0).week], [26, 3, 5])
	assert_true(journal.written(9))
	assert_false(journal.written(10))
	assert_false(journal.written(-1))
	assert_eq(journal.bytes.size(), Gen4Journal.SIZE)


func test_it_opens_by_itself_after_two_days_away() -> void:
	for row: Array in [
		[[26, 3, 10, 2], false], [[26, 3, 11, 3], false], [[26, 3, 12, 4], true], [[26, 3, 9, 1], false], [[26, 3, 8, 0], true], [[27, 3, 10, 3], true],
	]:
		var state: Gen4State = _state()
		Gen4Journal.new(state).open_day(DAY, 3)
		assert_eq(Gen4Journal.new(state).overdue(Array(row[0], TYPE_INT, &"", null)), row[1], str(row))
	var eve: Gen4State = _state()
	Gen4Journal.new(eve).open_day([25, 12, 31, 3], 3)
	assert_false(Gen4Journal.new(eve).overdue([26, 1, 1, 4]))
	assert_true(Gen4Journal.new(eve).overdue([27, 1, 1, 5]))
	assert_true(Gen4Journal.new(eve).overdue([26, 1, 2, 5]))


func test_four_events_are_kept_and_the_same_one_twice_is_one() -> void:
	var state: Gen4State = _state()
	for event: Array in [[Place.RESTED, 0], [Place.CUT, 5], [Place.CUT, 5], [Place.CUT, 6], [Place.CUT, 5]]:
		Gen4Journal.note(state, event[0], event[1])
	assert_eq(_places(state), [[Place.RESTED, 0, 0], [Place.CUT, 5, 0], [Place.CUT, 6, 0], [Place.CUT, 5, 0]])
	Gen4Journal.note(state, Place.ITEM, 467)
	assert_eq(_places(state).map(func(row: Array) -> int: return row[1]), [5, 6, 5, 467])


func test_a_gym_that_was_too_tough_is_forgotten_once_beaten() -> void:
	var state: Gen4State = _state()
	Gen4Journal.note(state, Place.TOO_TOUGH, 1)
	Gen4Journal.note(state, Place.RESTED)
	Gen4Journal.note(state, Place.TOO_TOUGH, 2)
	Gen4Journal.note(state, Place.TOO_TOUGH, 1)
	assert_eq(_places(state).map(func(row: Array) -> int: return row[1]), [0, 2, 1])
	Gen4Journal.note(state, Place.BEAT_LEADER, 1, 315)
	assert_eq(_places(state), [[Place.RESTED, 0, 0], [Place.TOO_TOUGH, 2, 0], [Place.BEAT_LEADER, 1, 315]])
	Gen4Journal.note(state, Place.BEAT_ELITE, 0, 261)
	Gen4Journal.note(state, Place.BEAT_ELITE, 0, 262)
	assert_eq(_places(state).filter(func(row: Array) -> bool: return row[0] == Place.BEAT_ELITE), [[Place.BEAT_ELITE, 0, 262]])


func test_the_phrase_about_a_wild_one_follows_the_play_time() -> void:
	var state: Gen4State = _state()
	var seen: Dictionary = {Fate.CAUGHT: [], Fate.DEFEATED: []}
	for fate: Fate in seen:
		for ten: int in 6:
			state.play_seconds = 3600 * 7 + ten * 600 + 59
			Gen4Journal.meet(state, fate, 399, 1, 3)
			seen[fate].append(Gen4Journal.new(state).page(0).mon.phrase)
	assert_eq(seen, {Fate.CAUGHT: [0, 1, 0, 1, 0, 2], Fate.DEFEATED: [2, 0, 1, 0, 1, 0]})
	assert_eq(Gen4Journal.new(state).page(0).mon, {"fate": Fate.DEFEATED, "phrase": 0, "part": 3, "gender": 1, "species": 399})
	Gen4Journal.battle(state, 345, 700)
	assert_eq(Gen4Journal.new(state).page(0).trainer, {"met": true, "id": 700, "map": 345})


func _field_with(id: StringName = RomRegistry.PLATINUM) -> Gen4Field:
	var on: Gen4Field = field(cartridge(id, [[["end"]]]))
	on.state.set_flag(Gen4Journal.FLAG, true)
	return on


func test_doors_and_caves_leave_their_lines() -> void:
	var on: Gen4Field = _field_with()
	for row: Array in [
		[9, CAVE, OPEN, [Place.LEFT_CAVE, 48]], [9, HOUSE, OPEN, [Place.LEFT_BUILDING, 90]], [9, {"type": 5, "label": 8}, OPEN, []], [9, CAVE, HOUSE, []],
		[Gen4FieldJournal.HOUSE, HOUSE, OPEN, [Place.RESTED, 0]], [Gen4FieldJournal.LAB, HOUSE, OPEN, [Place.LEFT_LAB, 0]], [9, OPEN, HOUSE, []],
	]:
		on.state.extra.erase(Gen4Journal.KEY)
		on.journal._pass(row[0], row[1], row[2])
		assert_eq(_places(on.state), [] if row[3].is_empty() else [row[3] + [0]], str(row))
	on.state.extra.erase(Gen4Journal.KEY)
	on.map = Gen4FieldJournal.GYMS[2].y
	on.journal._pass(9, OPEN, HOUSE)
	assert_eq(_places(on.state), [[Place.TOO_TOUGH, 2, 0]])
	on.state.extra.erase(Gen4Journal.KEY)
	on.state.badges = 1 << Gen4FieldJournal.GYMS[2].z
	on.journal._pass(9, OPEN, HOUSE)
	assert_eq(_places(on.state), [])
	on.close()


func test_shops_count_what_was_bought_and_sold() -> void:
	var on: Gen4Field = _field_with()
	for row: Array in [[1, 0, Place.BOUGHT], [2, 0, Place.BOUGHT_MUCH], [0, 1, Place.SOLD], [0, 2, Place.SOLD_MUCH], [2, 1, Place.TRADED]]:
		on.state.extra.erase(Gen4Journal.KEY)
		on.journal.shopped(Gen4MartGoods.Kind.ITEMS, row[0], row[1])
		assert_eq(_places(on.state), [[row[2], 0, 0]])
	on.state.extra.erase(Gen4Journal.KEY)
	on.journal.shopped(Gen4MartGoods.Kind.ITEMS, 0, 0)
	on.journal.shopped(Gen4MartGoods.Kind.SEALS, 1, 0)
	assert_false(on.state.extra.has(Gen4Journal.KEY))
	on.close()


func _fight(on: Gen4Field, type: int, trainer: int = 0, outcome: int = Gen4BattleIds.BATTLE_RESULT_WIN, more: Dictionary = {}) -> Dictionary:
	on.battles.results = {"outcome": outcome}
	on.battles.results.merge(more)
	on.journal.fought({"type": type, "trainer_a": trainer, "time": 1, "enemy": [{"species": 399, "personality": 0}]}, on.battles.results)
	return Gen4Journal.new(on.state).page(0)


func test_battles_are_told_by_who_was_beaten() -> void:
	var on: Gen4Field = _field_with()
	on.data._species.assign(range(500).map(func(_index: int) -> Dictionary: return {"gender_ratio": 255}))
	for won: int in Gen4FieldJournal.DEFEATS - 1:
		assert_eq(_fight(on, 0).mon.fate, Fate.NONE)
	assert_eq(_fight(on, 0).mon.species, 399)
	assert_eq(_fight(on, 0x20, 0, Gen4BattleIds.BATTLE_RESULT_CAPTURED_MON, {"caught": {"species": 25, "personality": 0}}).mon, {"fate": Fate.CAUGHT, "phrase": 0, "part": 1, "gender": 2, "species": 25})
	assert_false(_fight(on, 1, 700, Gen4BattleIds.BATTLE_RESULT_LOSE).trainer.met)
	assert_false(_fight(on, 0x81, 700).trainer.met)
	assert_eq(_fight(on, 1, 700).trainer, {"met": true, "id": 700, "map": ROOM})
	_fight(on, 1, 246)
	_fight(on, 1, 866)
	_fight(on, 1, 267)
	assert_eq(_places(on.state), [[Place.BEAT_LEADER, 0, 246], [Place.BEAT_ELITE, 0, 866], [Place.BEAT_CHAMPION, 0, 267]])
	on.close()


func test_scripts_give_it_and_write_what_they_may() -> void:
	var on: Gen4Field = field(cartridge(RomRegistry.PLATINUM, [
		[["give_journal"], ["create_journal_event", Place.ITEM, 328, 0, 0, 0], ["create_journal_event", Place.RESTED, 0, 0, 0, 0], ["create_journal_event", Place.CUT, 3, 0, 0, 0], ["end"]],
	]))
	on.scripts.start(1)
	var rows: Array[Dictionary] = run(on)
	assert_eq(_places(on.state), [[Place.ITEM, 328, 0], [Place.CUT, 3, 0]])
	assert_true(Gen4Journal.new(on.state).written(0))
	assert_eq(Gen4Journal.new(on.state).page(0).map, ROOM)
	assert_eq(rows.filter(func(row: Dictionary) -> bool: return row.kind == "journal"), [])
	on.close()
