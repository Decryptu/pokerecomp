extends Gen4FieldTest

const STEP: int = 8 # Frames.


func test_a_map_is_read_with_its_people_warps_triggers_and_first_scripts() -> void:
	var first := PackedByteArray([Gen4Events.Init.TRANSITION, 4, 0, 0, 0, Gen4Events.Init.FRAME, 1, 0, 0, 0, 0]) + bytes_of([0x4005, 2, 9, 0])
	var read: Gen4Events = Gen4Events.parse(events([person(CLERK, Vector2i(3, 4), 7, 2)], [[5, 9, 2, 1, 0, 0]], [[8, 1, 2, 3, 1, 0, 4, 0x4006]], [[6, 0, 2, 0, 3, 0, 0, 0, 0, 0]]), first)
	assert_eq([read.object(CLERK).x, read.object(CLERK).z, read.object(CLERK).script, read.object(CLERK).movement], [3, 4, 7, 2])
	assert_eq(read.warp_at(5, 9), 0)
	assert_eq(read.warp_at(9, 5), -1)
	assert_eq([read.triggers[0].script, read.triggers[0].width, read.triggers[0].value, read.triggers[0].var], [8, 3, 4, 0x4006])
	assert_eq([read.signs[0].script, read.signs[0].x, read.signs[0].z], [6, 2, 3])
	assert_eq(read.init_scripts[Gen4Events.Init.TRANSITION], 4)
	assert_eq(read.init_scripts[Gen4Events.Init.FRAME], [PackedInt32Array([0x4005, 2, 9])])


func test_the_player_takes_eight_frames_a_square_and_stops_at_walls() -> void:
	var on: Gen4Field = field(cartridge(RomRegistry.PLATINUM, [[["end"]]], [], [], {Vector2i(5, 8): WALL}))
	walk(on, PokeButton.DOWN, STEP)
	assert_eq(on.player.body.tile, Vector3i(5, 0, 6))
	assert_almost_eq(on.player.body.position.z / float(Gen4FieldGround.TILE), 6.5, 0.2)
	walk(on, PokeButton.DOWN, STEP * 4)
	run(on)
	assert_eq(on.player.body.tile, Vector3i(5, 0, 7))
	walk(on, PokeButton.LEFT, STEP * 12)
	run(on)
	assert_eq(on.player.body.tile, Vector3i(1, 0, 7))
	on.close()


func test_people_are_in_the_way_and_answer_when_spoken_to() -> void:
	var on: Gen4Field = field(cartridge(RomRegistry.PLATINUM, [[["lock_all"], ["face_player"], ["message", 3], ["close_message"], ["release_all"], ["end"]]], [person(CLERK, Vector2i(5, 7), 1)]))
	walk(on, PokeButton.DOWN, STEP * 3)
	run(on)
	assert_eq(on.player.body.tile, Vector3i(5, 0, 6))
	on.step(Gen4Pad.new().step([PokeButton.A], [PokeButton.A]))
	assert_true(on.scripts.running())
	var rows: Array[Dictionary] = run(on)
	assert_eq(rows.filter(func(row: Dictionary) -> bool: return row.kind == "say").map(func(row: Dictionary) -> String: return row.text), ["41:3"])
	assert_eq(on.crowd.find(CLERK).facing, Gen4Object.Way.NORTH)
	on.close()


func test_who_stands_higher_on_a_slope_is_in_the_way_but_not_spoken_to() -> void:
	var on: Gen4Field = field(cartridge(RomRegistry.DIAMOND, [[["message", 3], ["end"]]], [person(CLERK, Vector2i(5, 7), 1)]))
	on.crowd.find(CLERK).position.y += Gen4Heights.TILE
	assert_eq(on.crowd.find(CLERK).level(), 2)
	walk(on, PokeButton.DOWN, STEP * 3)
	run(on)
	assert_eq(on.player.body.tile, Vector3i(5, 0, 6))
	assert_eq(on.input.facing_object(), on.crowd.find(CLERK), "A boulder there is pushed.")
	on.step(Gen4Pad.new().step([PokeButton.A], [PokeButton.A]))
	assert_false(on.scripts.running())
	on.close()


func test_a_trigger_runs_its_script_while_its_variable_holds() -> void:
	var on: Gen4Field = field(cartridge(RomRegistry.PLATINUM, [[["add_var", 0x4002, 1], ["set_var_from_value", 0x4001, 1], ["end"]]], [], [[1, 4, 6, 3, 1, 0, 0, 0x4001]]))
	walk(on, PokeButton.DOWN, STEP)
	run(on)
	assert_eq(on.state.variable(0x4002), 1)
	walk(on, PokeButton.DOWN, STEP)
	walk(on, PokeButton.UP, STEP * 2)
	run(on)
	assert_eq(on.state.variable(0x4002), 1)
	on.close()


func test_a_warp_leads_to_the_other_map_and_is_told_to_the_page() -> void:
	var on: Gen4Field = field(cartridge(RomRegistry.PLATINUM, [[["warp", YARD, 0, 4, 4, 1], ["end"]]]))
	on.scripts.start(1)
	var rows: Array[Dictionary] = run(on)
	assert_eq(on.map, YARD)
	assert_eq(on.player.body.tile, Vector3i(4, 0, 4))
	assert_eq(rows.filter(func(row: Dictionary) -> bool: return row.kind == "map").map(func(row: Dictionary) -> int: return row.map), [YARD])
	on.close()


func test_a_new_game_begins_with_the_bag() -> void: # No script gives it; the start menu asks for the flag.
	var on: Gen4Field = field(cartridge(RomRegistry.PLATINUM, [[["end"]]]), Vector2i.ZERO, Gen4State.new(RomRegistry.PLATINUM))
	assert_true(on.state.flag(Gen4FieldFlags.BAG))
	on.close()


func test_only_johtos_rooms_say_which_block_they_stand_for() -> void:
	for id: StringName in [RomRegistry.PLATINUM, RomRegistry.HEARTGOLD]:
		var on: Gen4Field = field(cartridge(id, [[["end"]]]))
		on.places.remember("exit", {"map": YARD, "x": 100, "z": 40})
		var there: Dictionary = on.places.whereabouts(on.header, on.player.body.tile)
		assert_eq([there.block, there.inside], [Vector2i(3, 1), Vector2i(7, 2) if id == RomRegistry.HEARTGOLD else Vector2i.ZERO])
		on.close()


func test_a_saved_field_goes_on_where_it_was() -> void:
	var from: Cartridge = cartridge(RomRegistry.PLATINUM, [[["end"]]], [person(CLERK, Vector2i(3, 3), 1, 14)]) # Turns north once, when its map is entered.
	var on: Gen4Field = field(from)
	walk(on, PokeButton.RIGHT, STEP * 2)
	run(on)
	on.crowd.find(CLERK).put(Vector3i(8, 0, 8), Gen4Object.Way.WEST)
	on.store()
	var saved: Gen4State = Gen4State.from_dict(JSON.parse_string(JSON.stringify(on.state.to_dict())))
	on.close()
	var again: Gen4Field = field(from, Vector2i.ZERO, saved)
	run(again)
	assert_eq(again.map, ROOM)
	assert_eq(again.player.body.tile, Vector3i(7, 0, 5))
	assert_eq(again.player.body.facing, Gen4Object.Way.EAST)
	assert_eq([again.crowd.find(CLERK).tile, again.crowd.find(CLERK).facing], [Vector3i(8, 0, 8), Gen4Object.Way.WEST])
	assert_eq(again.crowd.list.size(), on.crowd.list.size())
	again.close()


func test_a_map_saved_without_its_people_is_entered_afresh() -> void:
	var from: Cartridge = cartridge(RomRegistry.PLATINUM, [[["set_var_from_value", 0x4020, 77], ["end"]]])
	from.members[&"scr_seq"][0] = PackedByteArray([Gen4Events.Init.TRANSITION, 1, 0, 0, 0, 0])
	for kept: bool in [true, false]:
		var state := Gen4State.new(from.id)
		state.place = {"map": ROOM, "x": 5, "y": 0, "z": 5, "facing": Gen4Object.Way.SOUTH}
		state.set_variable(0x4001, 9)
		if kept:
			state.extra["field"] = {"people": []}
		var on: Gen4Field = field(from, Vector2i.ZERO, state)
		assert_eq([state.variable(0x4020), state.variable(0x4001)], [0, 9] if kept else [77, 0])
		on.close()


func test_johtos_first_pokemon_comes_out_behind_the_player() -> void:
	var from: Cartridge = cartridge(RomRegistry.HEARTGOLD, [[["end"]]])
	var state := Gen4State.new(from.id)
	state.place = {"map": ROOM, "x": 5, "y": 0, "z": 5, "facing": Gen4Object.Way.SOUTH}
	state.party = [{"species": MATE, "form": 0, "hp": 9, "egg": false, "personality": 1, "ot_id": 2}]
	var on: Gen4Field = field(from, Vector2i.ZERO, state)
	assert_true(on.follower.body().hidden)
	walk(on, PokeButton.DOWN, STEP * 2)
	run(on)
	assert_false(on.follower.body().hidden)
	assert_eq(on.follower.body().tile, on.player.body.tile - Vector3i(0, 0, 1))
	on.follower.call_back(false)
	walk(on, PokeButton.DOWN, STEP)
	run(on)
	assert_true(on.follower.body().hidden)
	state.party[0].hp = 0
	on.follower.refresh()
	assert_not_null(on.follower.body())
	state.party.clear()
	on.follower.refresh()
	assert_null(on.follower.body())
	on.close()


func test_johtos_first_pokemon_follows_or_copies_a_player_whom_a_script_leads() -> void:
	var from: Cartridge = cartridge(RomRegistry.HEARTGOLD, [[["end"]]])
	var state := Gen4State.new(from.id)
	state.place = {"map": ROOM, "x": 5, "y": 0, "z": 5, "facing": Gen4Object.Way.SOUTH}
	state.party = [{"species": MATE, "form": 0, "hp": 9, "status": 0, "egg": false, "personality": 1, "ot_id": 2}]
	var on: Gen4Field = field(from, Vector2i.ZERO, state)
	walk(on, PokeButton.DOWN, STEP * 2)
	run(on)
	var player: Gen4Object = on.player.body
	var mate: Gen4Object = on.follower.body()
	var left: Vector3i = player.tile
	on.crowd.set_movement(mate, Gen4ObjectMind.FOLLOW_SCRIPTED)
	player.order(Gen4ObjectAction.WALK + Gen4Object.Way.EAST)
	walk(on, -1, STEP * 2)
	assert_eq([mate.tile, player.tile], [left, left + Vector3i(1, 0, 0)])
	on.crowd.set_movement(mate, Gen4ObjectMind.COPY_SCRIPTED)
	player.order(Gen4ObjectAction.WALK + Gen4Object.Way.WEST)
	walk(on, -1, STEP * 2)
	assert_eq([mate.tile, player.tile], [left - Vector3i(1, 0, 0), left])
	on.follower.call_back(true)
	mate.put(Vector3i(40, 0, 5), Gen4Object.Way.SOUTH) # No ground, as before a door's mat: only the pad's steps bring it out from there.
	on.crowd.set_movement(mate, Gen4ObjectMind.FOLLOW_SCRIPTED)
	player.order(Gen4ObjectAction.WALK + Gen4Object.Way.EAST)
	walk(on, -1, STEP * 2)
	assert_true(mate.hidden)
	on.crowd.set_movement(mate, Gen4ObjectMind.FOLLOW_PLAYER)
	player.release()
	walk(on, PokeButton.DOWN, STEP * 2)
	assert_false(mate.hidden)
	on.follower.tuck_in() # As Celebi's own scene does.
	walk(on, -1, STEP)
	assert_true(mate.hidden)
	on.close()


func test_johtos_first_pokemon_waits_for_the_landing_on_the_players_square() -> void:
	var from: Cartridge = cartridge(RomRegistry.HEARTGOLD, [[["end"]]])
	var state := Gen4State.new(from.id)
	state.place = {"map": ROOM, "x": 5, "y": 0, "z": 5, "facing": Gen4Object.Way.SOUTH}
	state.party = [{"species": MATE, "form": 0, "hp": 9, "egg": false, "personality": 1, "ot_id": 2}]
	var on: Gen4Field = field(from, Vector2i.ZERO, state)
	on.player.change(Gen4FieldPlayer.Ride.SURF)
	on.follower.body().put(Vector3i(1, 0, 1), Gen4Object.Way.SOUTH) # As a whirlpool leaves it behind.
	on.run_task(on.moves._go_ashore.bind(Gen4Object.Way.SOUTH))
	run(on)
	assert_eq(on.follower.body().tile, on.player.body.tile)
	assert_true(on.follower.body().hidden)
	on.close()


func test_a_partner_catches_up_as_fast_as_the_pad_last_had_the_player_walk() -> void:
	var on: Gen4Field = field(cartridge(RomRegistry.PLATINUM, [[["end"]]], [person(CLERK, Vector2i(5, 4), 1, Gen4ObjectMind.FOLLOW_PLAYER)]))
	walk(on, PokeButton.DOWN, STEP * 2)
	run(on)
	var mate: Gen4Object = on.crowd.find(CLERK)
	assert_eq(mate.tile, on.player.body.tile - Vector3i(0, 0, 1))
	var from: Vector3i = mate.tile
	on.crowd.player_action = Gen4ObjectAction.WALK + Gen4Object.Way.EAST
	on.player.body.put(on.player.body.tile + Vector3i(0, 0, 2), Gen4Object.Way.SOUTH) # As a script does, without an action.
	for frame: int in STEP + 1:
		on.crowd.step()
	assert_eq(mate.tile, from + Vector3i(0, 0, 1))
	on.close()
