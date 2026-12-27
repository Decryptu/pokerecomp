extends GutTest

## Which entries the menu of the X button has, and where the pad leads from each.


func _with(flags: Array[int]) -> Gen5State:
	var out := Gen5State.new(&"black")
	for flag: int in flags:
		out.set_flag(flag, true)
	return out


func test_entries_come_with_the_story() -> void:
	assert_eq(Gen5FieldMenu.listed(_with([])), [&"bag", &"card", &"save", &"options"] as Array[StringName])
	var mon: Array[int] = [Gen5FieldMenu.Flag.POKEMON]
	assert_eq(Gen5FieldMenu.listed(_with(mon)), [&"pokemon", &"bag", &"card", &"save", &"options"] as Array[StringName])
	var both: Array[int] = [Gen5FieldMenu.Flag.POKEMON, Gen5FieldMenu.Flag.POKEDEX]
	assert_eq(Gen5FieldMenu.listed(_with(both)), [&"pokemon", &"pokedex", &"bag", &"card", &"save", &"options"] as Array[StringName])


func test_one_does_not_save_among_others_nor_carry_a_bag_in_the_tower() -> void:
	var state: Gen5State = _with([Gen5FieldMenu.Flag.POKEMON, Gen5FieldMenu.Flag.POKEDEX])
	assert_does_not_have(Gen5FieldMenu.listed(state, true), &"save")
	assert_eq(Gen5FieldMenu.listed(state, false, true), [&"pokemon", &"pokedex", &"card", &"save", &"options", &"retire"] as Array[StringName])


func test_the_pad_never_leaves_the_entries() -> void:
	for moves: Array in Gen5FieldMenu.MOVES:
		for from: Array in moves:
			for to: int in from:
				assert_between(to, 0, moves.size() - 1)


func test_the_report_dates_as_the_cartridge_does() -> void:
	assert_eq(Gen5SaveReport._date([2026, 1, 9]), {0: "26", 1: "1", 2: "9"})
	assert_eq(Gen5SaveReport._time([7, 5]), {0: "7", 1: "05"})
