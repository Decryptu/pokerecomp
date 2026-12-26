extends Gen4FieldTest # The rows the field puts for its big pictures, and what of the pictures is only numbers.

const STEP: int = 8 # Frames.
const TREE_NUMBER: int = 2
const YELLOW: int = 3
const ELSEWHERE: int = 77 # A map's number.


static func with_mate(id: StringName) -> Gen4Field: # A Pokémon that can fight leads, and behind the player it goes wherever it may.
	var from: Cartridge = cartridge(id, [[["end"]]])
	from.members[&"table/tree_apricorns"] = [PackedByteArray([1, 2, YELLOW + 1])]
	var state := Gen4State.new(from.id)
	state.place = {"map": ROOM, "x": 5, "y": 0, "z": 4, "facing": Gen4Object.Way.SOUTH}
	state.party = [{"species": MATE, "form": 0, "hp": 9, "egg": false, "personality": 1, "ot_id": 2}]
	var out: Gen4Field = field(from, Vector2i.ZERO, state)
	walk(out, PokeButton.DOWN, STEP * 2)
	run(out)
	return out


static func effects(rows: Array[Dictionary]) -> Array:
	return rows.filter(func(row: Dictionary) -> bool: return row.kind == "field_effect").map(func(row: Dictionary) -> String: return row.effect)


static func trips(rows: Array[Dictionary]) -> Array[Dictionary]:
	return rows.filter(func(row: Dictionary) -> bool: return row.kind == "travel")


func test_the_ball_is_seen_before_the_pokemon_that_comes_out_of_it() -> void:
	var on: Gen4Field = with_mate(RomRegistry.HEARTGOLD)
	on.follower.call_back(true)
	on.follower.pops = true
	var rows: Array[Dictionary] = walk(on, PokeButton.DOWN, 1)
	var hidden: int = 0
	while on.follower.body().hidden and hidden < STEP * 2:
		rows.append_array(walk(on, PokeButton.DOWN, 1))
		hidden += 1
	assert_eq(effects(rows), ["let_out"])
	assert_between(hidden, Gen4FieldFollower.OPENS, STEP)
	assert_false(on.follower.pops)
	run(on)
	on.run_task(on.follower.go_in.bind(false))
	assert_eq(effects(run(on)), ["call_back"])
	assert_true(on.follower.body().hidden)
	rows = walk(on, PokeButton.UP, STEP)
	assert_true(on.follower.body().hidden)
	assert_eq(effects(rows), [])
	on.close()


func test_the_pokemon_that_is_out_does_its_move_itself_where_others_get_a_banner() -> void:
	var on: Gen4Field = with_mate(RomRegistry.HEARTGOLD)
	on.run_task(on.moves.surf.bind(Gen4Object.Way.SOUTH, 0))
	var rows: Array[Dictionary] = run(on)
	assert_does_not_have(kinds(rows), "cut_in")
	assert_has(effects(rows), "burst")
	assert_true(on.follower.body().hidden)
	assert_eq(on.player.body.tile, Vector3i(5, 0, 7))
	on.close()
	on = with_mate(RomRegistry.PLATINUM)
	on.run_task(on.moves.surf.bind(Gen4Object.Way.SOUTH, 0))
	rows = run(on)
	assert_eq(kinds(rows).count("cut_in"), 1)
	assert_does_not_have(effects(rows), "burst")
	assert_eq(on.player.ride, Gen4FieldPlayer.Ride.SURF)
	on.close()


func test_leaving_a_map_altogether_is_shown_on_both_sides_and_turns_the_follower_too() -> void:
	for id: StringName in [RomRegistry.PLATINUM, RomRegistry.HEARTGOLD]:
		var on: Gen4Field = with_mate(id)
		var mate: Gen4Object = on.follower.body()
		assert_eq(mate != null, id == RomRegistry.HEARTGOLD)
		on.run_task(on.warps.travel.bind({"map": YARD, "warp": -1, "x": 4, "z": 4, "way": Gen4Object.Way.SOUTH}, Gen4FieldWarps.Travel.ESCAPE_ROPE))
		var rows: Array[Dictionary] = trips(run(on))
		assert_eq(rows.map(func(row: Dictionary) -> bool: return row.out), [true, false])
		assert_eq(rows[0].get("mate"), mate)
		assert_eq(on.map, YARD)
		on.close()


func test_a_tree_bears_its_apricorn_until_it_is_picked() -> void:
	var on: Gen4Field = with_mate(RomRegistry.HEARTGOLD)
	var tree := Gen4Object.new()
	tree.gfx = Gen4FieldBerries.TREE
	tree.data = PackedInt32Array([TREE_NUMBER, 0, 0])
	assert_eq(on.berries.apricorn(tree), YELLOW)
	on.berries.picked().append(float(TREE_NUMBER)) # As a saved game gives it back.
	assert_eq(on.berries.apricorn(tree), -1)
	tree.gfx = 0
	assert_eq(on.berries.apricorn(tree), -1)
	on.close()


static func rule(reaction: int, map: int, mood: int = 0) -> PackedByteArray: # One that always comes when it holds.
	var out: PackedByteArray = bytes_of([0, 0, 0, 0, 0, reaction << 6, map, 0, 100 << 8, 0])
	out[1] = mood
	return out


static func reaction(feeling: int, liking: int, friendship: int, asks: Array = []) -> PackedByteArray:
	var out: PackedByteArray = bytes_of([0, 0, 0, feeling, Gen4FieldShowsTalk.NO_MOTION])
	out.resize(Gen4FieldShowsTalk.AFTER)
	out.append_array(bytes_of([int(not asks.is_empty()), 0] + (asks if not asks.is_empty() else [0, 0])))
	return out + PackedByteArray([friendship, liking, 0, 0])


func test_the_first_rule_that_holds_says_what_the_follower_feels() -> void:
	var on: Gen4Field = with_mate(RomRegistry.HEARTGOLD)
	var mon: Dictionary = on.state.party[0]
	mon.merge({"stats": [9, 9, 9, 9, 9, 9], "mood": 0, "friendship": 100}, true)
	var tables: Dictionary = (on.data as Cartridge).members
	tables[&"table/performance_members"] = [PackedByteArray()]
	tables[Gen4FieldShowsTalk.SIZES] = [PackedByteArray(range(MATE + 1))]
	tables[Gen4FieldShowsTalk.RULES] = [rule(1, ELSEWHERE) + rule(2, 0, 1) + rule(3, ROOM + 1), PackedByteArray(), PackedByteArray()]
	tables[Gen4FieldShowsTalk.REACTIONS] = [reaction(1, 0, 0), reaction(2, 0, 0), reaction(3, 10, 5, [4, 1]), reaction(4, 20, 0)]
	on.files = Gen4Files.from_members(tables)
	var talk := Gen4FieldShowsTalk.new(on)
	on.run_task(talk.talk)
	var rows: Array[Dictionary] = run(on, [1])
	assert_eq(rows.filter(func(row: Dictionary) -> bool: return row.kind == "emote").map(func(row: Dictionary) -> int: return row.emote - Gen4FieldFollower.FEELINGS), [2, 3])
	assert_eq(kinds(rows).count("yes_no"), 1)
	assert_eq([mon.mood, mon.friendship], [30, 105])
	on.close()


func test_every_burst_and_feeling_has_its_picture() -> void:
	for kind: int in Gen4MapViewMoves.BURSTS:
		var model: Vector3i = Gen4MapViewMoves.MODELS[kind]
		assert_eq(model.x, model.y + model.z)
	var first: Array = Gen4MapViewEffect.card(Gen4MapViewEffect.Kind.FEELING)
	var next: Array = Gen4MapViewEffect.card(Gen4MapViewEffect.Kind.FEELING + 1)
	assert_eq(first.size(), next.size())
	assert_ne(first, next)


func test_the_fog_measures_a_room_seen_flat_evenly_and_any_other_by_the_inverse() -> void:
	var camera: Gen4MapViewCamera = autofree(Gen4MapViewCamera.new())
	camera.set_clip(Vector2(100, 1124))
	for flat: bool in [false, true]:
		camera.set_flat(flat)
		var part: Vector3 = camera.fog_depth()
		var at: Callable = func(distance: float) -> float: return part.x + part.y / distance + part.z * distance
		assert_almost_eq(float(at.call(100.0)), 0.0, 2.0)
		assert_almost_eq(float(at.call(1124.0)), 32767.0, 2.0)
		assert_almost_eq(float(at.call(612.0)), 16383.0 if flat else 30090.0, 2.0)


func test_the_fog_takes_people_for_as_near_as_they_are_drawn_and_shadows_for_the_ground() -> void:
	for kind: int in [NdsModelMesh.SOLID, NdsModelMesh.CUTOUT, NdsModelMesh.BLENDED]:
		for nearer: bool in [false, true]:
			assert_eq(NdsModelShader.program(kind, false, nearer).code.contains("#define OVER"), nearer and kind != NdsModelMesh.BLENDED)


func test_what_an_animation_fades_is_drawn_whole_too_and_comes_back_from_nothing() -> void:
	var clear: Dictionary = {"row": 3, "kinds": PackedInt32Array([NdsModelMesh.BLENDED]), "double": false, "hidden": true, "colour": 0}
	var leaf: Dictionary = Gen4ModelBody._grouped(clear, Vector2i(0, 31))
	assert_false(leaf["hidden"])
	assert_eq(leaf["kinds"], PackedInt32Array([NdsModelMesh.BLENDED, NdsModelMesh.CUTOUT]))
	assert_true(leaf["changes"])
	assert_true(Gen4ModelBody._grouped(clear, Vector2i.ZERO)["hidden"])


func test_the_librarys_television_shows_for_eight_seconds_and_goes_by_itself() -> void:
	var page := Gen4LibraryTv.new(cartridge(RomRegistry.PLATINUM, [[["end"]]]))
	var steps: int = 0
	while not page.finished and steps < 400:
		page.advance(Gen4Pad.new())
		steps += 1
	assert_between(steps, 240, 260)
	page.close()


func test_the_camera_counts_the_steps_of_whom_it_follows_and_never_jumps_to_them() -> void:
	var on: Gen4Field = field(cartridge(RomRegistry.PLATINUM, [[["add_camera_override_object", 8, 8], ["end"]], [["add_free_camera", 8, 8], ["end"]]]))
	var stand: Vector3i = on.crowd.watched_place()
	for number: int in [1, 2]:
		on.run_script(number)
		run(on)
		assert_eq(on.crowd.watched_place(), stand)
		on.crowd.find(Gen4Object.CAMERA).position.x += Gen4Object.UNIT
		assert_eq(on.crowd.watched_place().x - stand.x, 0 if number == 1 else Gen4Object.UNIT)
		on.crowd.drop_marker()
	on.close()


func test_a_creature_holds_its_pose_while_everybody_is_paused() -> void:
	var lugia := Gen4Object.new()
	var style: Gen4MapViewPerson.Style = Gen4MapViewPerson.Style.SLEEPER
	assert_false(Gen4MapViewPerson.passes_over(style, lugia))
	lugia.paused = true
	assert_true(Gen4MapViewPerson.passes_over(style, lugia))
	lugia.held = true
	assert_false(Gen4MapViewPerson.passes_over(style, lugia), "a script moves it")
