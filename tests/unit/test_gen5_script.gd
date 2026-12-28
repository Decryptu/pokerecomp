extends Gen5FieldTest
## What the scripts of Generation 5 and the field ask of each other, in a made-up cartridge.

const MARK: int = 0x4100
const WAY_IN := Vector2i(5, 7)
const EQUAL: int = 1


func test_a_question_is_answered_into_its_variable() -> void:
	for id: StringName in [RomRegistry.BLACK, RomRegistry.WHITE2]:
		var game: GameData = cartridge(id, [[
			["actors_pause_all"], ["yes_no_window", RESULT], ["push_value", RESULT], ["push", 0], ["stack_compare", EQUAL], ["jump_if", Gen5ScriptContext.LAST_CONDITION, "no"],
			["flag_set", FLAG], ["no:"], ["actors_unpause_all"], ["end"],
		]], [], events([person(CLERK, Vector2i(5, 7), 1)]))
		var here: Gen5Field = field(game)
		Gen4FieldTest.walk(here, PokeButton.A, 1)
		var rows: Array[Dictionary] = Gen4FieldTest.run(here, [0])
		assert_true("yes_no" in Gen4FieldTest.kinds(rows), "%s: %s" % [id, Gen4FieldTest.kinds(rows)])
		assert_true(here.state.flag(FLAG), id)
		here.close()


func test_a_trigger_comes_before_the_warp_under_it() -> void:
	var on: Dictionary = {"warps": [warp(WAY_IN, YARD, 0, Gen5Events.Transition.NONE)], "triggers": [trigger(WAY_IN, 1, MARK)]}
	var here: Gen5Field = field(cartridge(RomRegistry.BLACK2, [[["var_set_value", MARK, 1], ["end"]]], [], events([], on.warps, on.triggers)))
	Gen4FieldTest.walk(here, PokeButton.DOWN, 8)
	Gen4FieldTest.run(here)
	assert_eq([here.zone, here.state.variable(MARK), here.player.body.grid()], [ROOM, 1, Vector3i(5, 0, 7)])
	Gen4FieldTest.walk(here, PokeButton.UP, 16)
	Gen4FieldTest.run(here)
	Gen4FieldTest.walk(here, PokeButton.DOWN, 24)
	Gen4FieldTest.run(here)
	assert_eq(here.zone, YARD, "Once the trigger has had its say.")
	here.close()


func test_a_warp_pad_that_is_told_a_variable_turns_the_player_south() -> void:
	var way: int = 0x8021
	var on: Array = [trigger(Vector2i(6, 6), 1, MARK)]
	var here: Gen5Field = field(cartridge(RomRegistry.BLACK2, [[["player_get_direction", way], ["map_change_warp_pad", YARD, 5, 4, way], ["end"]]], [], events([], [], on)))
	Gen4FieldTest.walk(here, PokeButton.RIGHT, 14)
	Gen4FieldTest.run(here)
	assert_eq([here.zone, here.player.body.grid(), here.player.body.facing], [YARD, Vector3i(5, 0, 4), Gen4Object.Way.SOUTH])
	here.close()


func test_a_barrier_is_as_wide_as_its_row_says() -> void:
	var here: Gen5Field = field(cartridge(RomRegistry.BLACK, [[["end"]]], [], events([person(CLERK, Vector2i(5, 8), 0, Gen5Actors.BARRIER, [3, 1, 0])])))
	var ends: Dictionary = {}
	for x: int in [4, 5, 6, 7, 8]:
		here.player.body.put_on_grid(Vector3i(x, 0, 6), Gen4Object.Way.SOUTH)
		Gen4FieldTest.walk(here, PokeButton.DOWN, 40)
		Gen4FieldTest.run(here)
		ends[x] = here.player.body.grid().z >= 8
	assert_eq(ends, {4: true, 5: false, 6: false, 7: false, 8: true})
	here.close()


func test_a_companion_comes_along_into_the_next_zone() -> void:
	for kind: Gen5Events.Transition in [Gen5Events.Transition.WALK_IN, Gen5Events.Transition.DOOR]:
		var here: Gen5Field = field(cartridge(RomRegistry.BLACK2, [[["end"]]], [], events([person(CLERK, Vector2i(5, 5), 0)], [warp(DOOR, YARD, 0, kind)]), kind), Vector2i(5, 4))
		here.pair.begin(here.actor(CLERK), 2, true, 0, 0)
		Gen4FieldTest.walk(here, PokeButton.UP, 8)
		Gen4FieldTest.run(here)
		assert_eq([here.zone, here.player.body.grid()], [YARD, Vector3i(5, 0, 4)])
		assert_eq(here.actor(Gen5Actors.COMPANION).hidden, kind == Gen5Events.Transition.DOOR, "Out of a door they come with the next step.")
		Gen4FieldTest.walk(here, PokeButton.DOWN, 8)
		Gen4FieldTest.run(here)
		assert_eq([here.actor(Gen5Actors.COMPANION).grid(), here.actor(Gen5Actors.COMPANION).hidden], [Vector3i(5, 0, 4), false])
		here.close()


func test_a_saved_game_goes_on_where_it_was() -> void:
	var game: GameData = cartridge(RomRegistry.WHITE, [[["flag_set", FLAG], ["end"]], [["get_continue_flag", MARK], ["end"]]],
			[[Gen5Script.When.ZONE_LOAD, 1], [Gen5Script.When.COME_BACK, 2]], events([person(CLERK, Vector2i(8, 8), 0)]))
	var here: Gen5Field = field(game)
	assert_eq([here.state.flag(FLAG), here.state.variable(MARK)], [true, 0], "One comes in.")
	here.state.set_flag(FLAG, false)
	var after: Gen5Field = again(game, here)
	assert_eq([after.state.flag(FLAG), after.state.variable(MARK), after.crowd.list.size()], [false, 1, here.crowd.list.size()], "One goes on.")
	here.close()
	after.close()


func test_a_saved_game_goes_on_on_its_rail() -> void:
	var game: GameData = cartridge(RomRegistry.BLACK, [[["end"]]])
	var here: Gen5Field = field(game, Vector2i.ZERO, BRIDGE)
	here.put_on_rail(here.player.body, Vector3i(0, 3, 1))
	var after: Gen5Field = again(game, here)
	assert_true(after.player.body.rail)
	assert_eq(after.player.body.place, Vector3i(0, 3, 1))
	Gen4FieldTest.walk(after, PokeButton.UP, 8)
	Gen4FieldTest.run(after)
	assert_eq(after.player.body.place, Vector3i(0, 4, 1))
	here.close()
	after.close()


func test_a_new_day_begins_while_one_plays() -> void:
	var here: Gen5Field = field(cartridge(RomRegistry.BLACK2, [[["end"]]]))
	var today: Dictionary = {"year": 2012, "month": 5, "day": 27, "weekday": 0, "hour": 23, "minute": 59, "second": 0}
	here.clock.now = func() -> Dictionary: return today
	Gen5Days.catch_up(here)
	var daily: int = Gen5Days.DAILY_FLAGS[here.family].x
	here.state.set_flag(daily, true)
	var seen: Array[bool] = []
	for hour: int in [23, 0]:
		today.merge({"day": 28 if hour == 0 else 27, "hour": hour}, true)
		for frame: int in Gen5Field.CLOCK_EVERY:
			here.step(Gen4Pad.new())
		seen.append(here.state.flag(daily))
	assert_eq(seen, [true, false])
	here.close()


class Machinery:
	extends Gen5FieldPuzzle

	var log: Array[int] = []

	func lead_out() -> void:
		var out: Gen5Field = field
		await out.changes.change(&"plain", {"zone": YARD, "at": Vector3i(6, 0, 6), "facing": Gen4Object.Way.WEST})
		log.append(out.zone)


func test_machinery_lives_until_its_task_has_led_out_of_the_zone() -> void:
	var here: Gen5Field = field(cartridge(RomRegistry.WHITE2, [[["end"]]]))
	var log: Array[int] = []
	var machinery := Machinery.new()
	machinery.field = here
	machinery.log = log
	here.puzzle = machinery
	here.run_task(machinery.lead_out)
	machinery = null
	Gen4FieldTest.run(here)
	assert_eq([log, here.zone, here.tasks()], [[YARD], YARD, 0])
	here.close()
