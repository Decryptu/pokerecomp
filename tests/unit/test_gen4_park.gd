extends Gen4FieldTest

const TYPES: Dictionary = {1: [0, 2], 2: [0, 0], 3: [10, 10], 4: [11, 14], 5: [11, 11], 6: [2, 10]}
const POINTS: int = 30
const CAUGHT: Dictionary = {"outcome": Gen4BattleIds.BATTLE_RESULT_CAPTURED_MON, "safari_balls": 5}


class Park:
	extends Cartridge

	func species(number: int) -> Dictionary:
		return {"types": TYPES[number]}


func _field_with(area: PackedByteArray) -> Gen4Field: # Six Pokémon of one [param area], land and water; the first is the only one that comes often.
	var plain: Cartridge = cartridge(&"platinum", [[["end"]], [["end"]], [["set_flag", FLAG], ["end"]]], [], [], {Vector2i(5, 5): GRASS})
	var from := Park.new()
	from.id = plain.id
	from.generation = plain.generation
	from.members = plain.members
	var rows := PackedByteArray()
	for species: int in range(1, 7):
		rows.append_array(area + PackedByteArray([POINTS, 200 if species == 1 else 0, 0, 0]))
	var songs := PackedByteArray()
	songs.resize(256)
	from.members.merge({&"ppark": [rows], &"table/battle_songs": [songs]})
	var on: Gen4Field = field(from)
	on.state.extra["migrants"] = range(1, 7).map(func(species: int) -> Dictionary: return {"species": species, "level": 5})
	on.park.act(Gen4FieldPark.Act.START)
	return on


func test_points_are_for_who_was_caught_how_fast_and_in_which_order() -> void:
	var on: Gen4Field = _field_with([1, 0])
	on.memory["park"]["caught"] = [0, 1, 2, 5, 3, 4]
	on.state.play_seconds += 100
	on.park.act(Gen4FieldPark.Act.END)
	assert_false(on.park.on())
	# Changes of type: 2 to 3 and 6 to 4. Types met: 0, 2, 10, 11 and 14.
	assert_eq(range(4).map(on.park.points), [6 * POINTS, 1800, 2 * 200 + 5 * 50, 6 * POINTS + 1800 + 650])


func test_only_those_of_the_area_come_and_each_once() -> void:
	var on: Gen4Field = _field_with([0, 1])
	assert_eq(on.park.area_here(), 1, "grass of the north-west")
	assert_eq(range(300).filter(func(_step: int) -> bool: return on.park.on_step()), [], "they live in its water")
	on = _field_with([1, 0])
	var met: bool = range(300).any(func(_step: int) -> bool: return on.park.on_step())
	assert_true(met)
	run(on, [CAUGHT])
	assert_eq([on.memory["park"]["caught"], on.memory["park_balls"], on.state.party], [[0], 5, []])
	assert_eq(range(300).filter(func(_step: int) -> bool: return on.park.on_step()), [], "nobody else is ever drawn")


func test_the_six_go_to_the_boxes() -> void:
	var on: Gen4Field = _field_with([1, 0])
	on.memory["park"]["caught"] = [1, 2, 3, 4, 5]
	while not on.park.on_step():
		pass
	run(on, [CAUGHT])
	assert_true(on.state.flag(FLAG), "the park's third script")
