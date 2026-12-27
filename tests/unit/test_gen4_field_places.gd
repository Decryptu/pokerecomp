extends Gen4FieldTest
## What the story, the calendar and a map's number change of a place.

const STEP: int = 8 # Frames.
const LAKE: int = 88
const ROUTE_43: int = 45
const SUMMIT: int = 465
const HARD_RAIN: int = 4
const OLD_LAND: int = 7


func _state(id: StringName = RomRegistry.HEARTGOLD) -> Gen4State:
	return Gen4State.new(id)


func _world() -> Gen4Matrix: # Thirty blocks each way, all of the same land.
	var bytes := PackedByteArray([30, 30, 0, 1, 0])
	bytes.resize(5 + 900)
	return Gen4Matrix.parse(bytes + bytes_of(range(900).map(func(_block: int) -> int: return OLD_LAND)))


func test_the_lake_of_rage_is_low_on_a_wednesday_once_the_hideout_is_cleared() -> void:
	var state: Gen4State = _state()
	Gen4FieldLands.fill_lake(state, LAKE, 3)
	assert_eq(Gen4FieldLands.weather(state, LAKE, HARD_RAIN, 5, 5), HARD_RAIN)
	state.set_flag(Gen4FieldFlags.HIDEOUT_CLEARED, true)
	for row: Array in [[LAKE, 2, false], [LAKE, 3, true], [ROUTE_43, 3, true], [ROOM, 3, false]]:
		Gen4FieldLands.fill_lake(state, row[0], row[1])
		assert_eq(Gen4FieldFlags.place_revealed(state, Gen4FieldFlags.LOW_LAKE), row[2], str(row))
		var world: Gen4Matrix = _world()
		Gen4FieldLands.lay(state, true, world)
		var first: int = 95 if row[2] else 89
		assert_eq([world.land(15, 1), world.land(17, 1), world.land(15, 2), world.land(17, 2)], [first, first + 2, first + 3, first + 5])
		assert_eq(world.land(14, 1), OLD_LAND)
		assert_eq(Gen4FieldLands.weather(state, LAKE, HARD_RAIN, 5, 5), 0 if row[2] else HARD_RAIN)
		assert_eq(Gen4FieldLands.weather(state, ROOM, HARD_RAIN, 5, 5), HARD_RAIN)


func test_mahoganys_tree_is_an_antenna_until_the_story_takes_it_away() -> void:
	var state: Gen4State = _state()
	var world: Gen4Matrix = _world()
	Gen4FieldLands.lay(state, true, world)
	assert_eq(world.land(16, 5), OLD_LAND)
	Gen4FieldFlags.reveal_place(state, Gen4FieldFlags.NO_TREE, true)
	Gen4FieldLands.lay(state, true, world)
	assert_eq(world.land(16, 5), 86)


func test_diamond_dust_falls_on_eight_days_on_mt_silver_alone() -> void:
	var state: Gen4State = _state()
	assert_eq(Gen4FieldLands.weather(state, SUMMIT, 5, 12, 31), Gen4FieldLands.DIAMOND_DUST)
	assert_eq(Gen4FieldLands.weather(state, SUMMIT, 5, 12, 30), 5)
	assert_eq(Gen4FieldLands.weather(state, ROOM, 5, 12, 31), 5)


func test_each_family_marks_its_hidden_places_and_events_in_its_own_way() -> void:
	for id: StringName in [RomRegistry.PLATINUM, RomRegistry.HEARTGOLD]:
		var state: Gen4State = _state(id)
		Gen4FieldFlags.reveal_place(state, 0, true)
		assert_eq(state.variable(Gen4FieldFlags.VAR_HIDDEN_PLACES), 0x0208 if id == RomRegistry.PLATINUM else 0x6208)
		assert_true(Gen4FieldFlags.place_revealed(state, 0))
		var on: Gen4Field = field(cartridge(id, [[["check_distribution_event", 0, RESULT], ["set_var_from_var", 0x4001, RESULT], ["end"]]]))
		for mark: int in [0x1209, 0x06F2]:
			on.state.set_variable(0x4043, mark)
			on.scripts.start(1)
			run(on)
			assert_eq(on.state.variable(0x4001), int((mark == 0x1209) == (id == RomRegistry.PLATINUM)), "%s %x" % [id, mark])
		on.close()


func test_a_game_in_the_other_slot_brings_two_wild_pokemon() -> void:
	var from: Cartridge = cartridge(RomRegistry.PLATINUM, [[["get_gba_cartridge_version", 0x4001], ["end"]]])
	var member := PackedByteArray()
	member.resize(0x1A8)
	member.encode_u32(0, 30)
	for slot: int in 12:
		member.encode_u32(8 + slot * 8, 10 + slot)
	member.encode_u32(0xB4, 273)
	member.encode_u32(0xB8, 274)
	from.members[&"enc_data"] = [member]
	from.homes = 0
	var on: Gen4Field = field(from)
	on.state.extra["gba"] = "emerald"
	var species := func() -> Array: return on.encounters.wild.land_rows().slice(7, 11).map(func(row: Vector2i) -> int: return row.x)
	assert_eq(species.call(), [17, 18, 19, 20], "Not before the National Pokédex.")
	on.dex()["national"] = true
	assert_eq(species.call(), [17, 273, 274, 20])
	on.scripts.start(1)
	run(on)
	assert_eq(on.state.variable(0x4001), 3)
	on.close()


func test_a_warp_lets_the_surf_song_be_heard_again_and_forgets_the_turns() -> void:
	var on: Gen4Field = field(cartridge(RomRegistry.HEARTGOLD, [[["set_hall_of_fame_seen_flag"], ["end"]], [["warp", YARD, 0, 4, 4, 1], ["end"]]]))
	on.scripts.start(1)
	run(on)
	assert_eq(on.music.effective(ROOM, 5, Gen4FieldPlayer.Ride.SURF), 5)
	on.scripts.start(2)
	run(on)
	assert_eq(on.map, YARD)
	assert_eq(on.music.effective(YARD, 5, Gen4FieldPlayer.Ride.SURF), &"SEQ_GS_NAMINORI")
	on.close()


func test_nobody_flies_off_in_a_rocket_uniform_nor_uses_strength_where_the_boulders_lie() -> void:
	for id: StringName in [RomRegistry.PLATINUM, RomRegistry.HEARTGOLD]:
		var johto: bool = id == RomRegistry.HEARTGOLD
		var on: Gen4Field = field(cartridge(id, [[["end"]]], [[CLERK, Gen4FieldMoves.BOULDER, 0, 0, 0, 1, 1, 0, 0, 0, 0, 0, 5, 6, 0, 0]]))
		on.state.badges = 0xFFFF
		on.header.merge({"fly": true}, true)
		assert_eq(on.moves.refusal(Gen4FieldMoves.Id.FLY), Gen4FieldMoves.Refusal.NONE)
		assert_eq(on.moves.refusal(Gen4FieldMoves.Id.STRENGTH), Gen4FieldMoves.Refusal.NONE)
		on.state.set_flag(Gen4FieldFlags.COSTUME, true)
		assert_eq(on.moves.refusal(Gen4FieldMoves.Id.FLY), Gen4FieldMoves.Refusal.COSTUME if johto else Gen4FieldMoves.Refusal.NONE)
		on.state.set_flag(Gen4FieldFlags.PARTNER, true)
		assert_eq(on.moves.refusal(Gen4FieldMoves.Id.FLY), Gen4FieldMoves.Refusal.PARTNER)
		on.map = Gen4FieldMoves.BOULDERS_LIE
		assert_eq(on.moves.refusal(Gen4FieldMoves.Id.STRENGTH), Gen4FieldMoves.Refusal.PLACE if johto else Gen4FieldMoves.Refusal.NONE)
		on.close()


func test_the_ruins_let_out_the_letters_of_the_puzzles_solved_and_one_hall_the_marks() -> void:
	var on: Gen4Field = field(cartridge(RomRegistry.HEARTGOLD, [[["end"]]]))
	var wild: Gen4FieldGoldWild = on.encounters.wild
	assert_eq(wild.letters(), [])
	on.state.set_flag(0x978, true)
	for map: int in [ROOM, 490, 492]:
		on.map = map
		assert_eq(wild.letters(), [17, 18, 19, 20, 21])
	on.map = 491
	assert_eq(wild.letters(), [26, 27])
	on.close()


func test_eggs_hatch_sooner_on_festive_days_and_miss_no_cycle_that_got_shorter() -> void:
	for id: StringName in [RomRegistry.PLATINUM, RomRegistry.HEARTGOLD]:
		var on: Gen4Field = field(cartridge(id, [[["end"]]]))
		var today: Dictionary = {"year": 2026, "month": 12, "day": 24, "weekday": 4, "hour": 12, "minute": 0, "second": 0}
		on.clock.now = func() -> Dictionary: return today
		var cycle: int = 230 if id == RomRegistry.HEARTGOLD else 255
		on.daycare.record.steps = cycle - 2
		on.daycare.step()
		assert_eq(int(on.daycare.record.steps), cycle - 1)
		on.daycare.step()
		assert_eq(int(on.daycare.record.steps), 0)
		today["day"] = 14
		on.daycare.record.steps = 240
		for step: int in 16:
			on.daycare.step()
		assert_eq(int(on.daycare.record.steps), 0)
		on.close()


func test_a_day_draws_johtos_lottery_with_one_half_and_dirties_the_badges() -> void:
	var on: Gen4Field = field(cartridge(RomRegistry.HEARTGOLD, [[["end"]]]))
	on.state.badges = 1
	on.clock.draw_lottery(1)
	assert_eq(on.state.variable(Gen4FieldFlags.VAR_LOTTERY), ((0x41C64E6D + 12345) >> 16) & 0xFFFF)
	assert_eq(on.state.variable(Gen4FieldFlags.VAR_LOTTERY + 1), 0)
	Gen4TrainerCasePage.gather_dirt(on.state, 3)
	assert_eq(Gen4TrainerCasePage.shine(on.state).slice(0, 2), [Gen4TrainerCasePage.FIRST_POLISH - 3 * Gen4TrainerCasePage.DIRT, Gen4TrainerCasePage.FIRST_POLISH])
	Gen4TrainerCasePage.gather_dirt(on.state, 99)
	assert_eq(Gen4TrainerCasePage.shine(on.state)[0], 0)
	on.close()


func test_a_night_since_the_last_look_is_noticed() -> void: # Minutes of the day; night is from 20:00 to 4:00.
	for row: Array in [[1, 1199, false], [1, 1200, true], [30, 1210, true], [5, 1210, false], [1, 30, false], [600, 720, true], [60, 720, false], [1440, 720, true]]:
		assert_eq(Gen4FieldClock.night_fell(row[0], 1440 * 20000 + int(row[1])), row[2], str(row))


func test_the_globe_names_the_marked_place_it_points_at() -> void:
	var places: Array[Gen4Geonet.Place] = []
	for row: Array in [[Vector2i(100, 40), 3], [Vector2i(100, 10), 0], [Vector2i(100, 20), 1], [Vector2i(100, -20), 2], [Vector2i(0, -0x7FF8), 3]]:
		var place := Gen4Geonet.Place.new()
		place.at = row[0]
		place.country = places.size() + 1
		place.met = row[1]
		places.append(place)
	assert_eq(Gen4Geonet.pointed_at(places, Vector2i(100, 0x10000), &"platinum").country, 3, "Of two as near the first, after a whole turn too.")
	assert_eq(Gen4Geonet.pointed_at(places, Vector2i(100, 0), &"diamond").country, 4, "The first games name the last.")
	assert_null(Gen4Geonet.pointed_at(places, Vector2i(148, 40), &"diamond"), "They reach less far.")
	assert_eq(Gen4Geonet.pointed_at(places, Vector2i(227, 40), &"platinum").country, 1)
	assert_null(Gen4Geonet.pointed_at(places, Vector2i(228, 40), &"platinum"), "Too far off.")
	assert_null(Gen4Geonet.pointed_at(places, Vector2i(0, 0x7FF8), &"platinum"), "Sinnoh's games look on this side of the half turn.")
	assert_eq(Gen4Geonet.pointed_at(places, Vector2i(0, 0x7FF8), &"heartgold").country, 5)
	var state: Gen4State = _state()
	state.extra["geonet"] = {"seen": [[1, 1, 1], [1, 2, 3]]}
	Gen4Geonet.new_day(state)
	assert_eq(state.extra["geonet"]["seen"], [[1, 1, 2], [1, 2, 3]])


func test_a_place_has_a_picture_for_each_part_of_the_day() -> void:
	var row: Array = [LAKE, 9]
	row.append_array(range(12).map(func(member: int) -> int: return 20 + member))
	row.append(0)
	var files: Gen4Files = Gen4Files.from_members({Gen4PlacePicture.TABLE: [bytes_of(row, 4)]})
	assert_eq(Gen4PlacePicture.members(files, LAKE), PackedInt32Array([20, 21, 22]))
	assert_eq(Gen4PlacePicture.members(files, LAKE, 3), PackedInt32Array([29, 30, 31]))
	assert_eq(Gen4PlacePicture.members(files, LAKE, 4), PackedInt32Array([29, 30, 31]))
	assert_true(Gen4PlacePicture.members(files, ROOM).is_empty())


func test_the_camera_rests_while_the_player_goes_on_and_follows_on_the_next_map() -> void:
	var on: Gen4Field = field(cartridge(RomRegistry.HEARTGOLD, [[["warp", YARD, 0, 4, 4, 1], ["end"]]]))
	var spot: Vector3i = on.crowd.watched_place()
	on.crowd.rest_camera()
	walk(on, PokeButton.DOWN, STEP * 2)
	run(on)
	assert_ne(on.player.body.position, spot)
	assert_eq(on.crowd.watched_place(), spot)
	on.scripts.start(1)
	run(on)
	assert_eq(on.crowd.watched_place(), on.player.body.position)
	on.close()


func test_a_ladder_is_climbed_on_both_maps_and_the_camera_does_not_lag() -> void:
	var from: Cartridge = cartridge(RomRegistry.HEARTGOLD, [[["end"]]], [], [], {DOOR: Gen4FieldTiles.LADDER_DOWN})
	var on: Gen4Field = field(from, Vector2i(DOOR.x, DOOR.y - 1))
	var rows: Array[Dictionary] = walk(on, PokeButton.DOWN, STEP)
	rows.append_array(run(on))
	assert_eq(on.map, YARD)
	assert_eq(rows.filter(func(row: Dictionary) -> bool: return row.kind == "camera_late").map(func(row: Dictionary) -> bool: return row.on), [false, true])
	assert_eq(on.player.body.tile, Vector3i(3, 0, 4))
	assert_false(on.player.body.flies)
	assert_eq(on.player.body.position.y, 0)
	on.close()


func test_a_cave_shows_its_picture_until_a_press_and_none_to_who_comes_from_a_cave() -> void:
	for type: int in [0, 3]:
		var from: Cartridge = cartridge(RomRegistry.HEARTGOLD, [[["end"]]], [], [], {DOOR: Gen4FieldTiles.LADDER_DOWN})
		var row: Array = [YARD, 0]
		row.append_array(range(13))
		from.members[Gen4PlacePicture.TABLE] = [bytes_of(row, 4)]
		var on: Gen4Field = field(from, Vector2i(DOOR.x, DOOR.y - 1))
		on.header.merge({"type": type}, true)
		var rows: Array[Dictionary] = walk(on, PokeButton.DOWN, STEP)
		rows.append_array(run(on))
		assert_eq(kinds(rows).has("place_picture"), type == 0)
		assert_eq(kinds(rows).has("place_picture_goes"), type == 0)
		assert_eq([on.map, on.player.body.position.y], [YARD, 0])
		on.close()


func test_the_camera_stands_still_at_most_doors() -> void: # By the model of the door; 124 opens into a gate.
	for row: Array in [[RomRegistry.HEARTGOLD, false, 124, false], [RomRegistry.HEARTGOLD, false, 63, true], [RomRegistry.HEARTGOLD, true, 63, false], [RomRegistry.HEARTGOLD, true, 124, true], [RomRegistry.PLATINUM, false, 75, false], [RomRegistry.PLATINUM, false, 66, true]]:
		var on: Gen4Field = field(cartridge(row[0], [[["end"]]]))
		assert_false(on.props.moves_camera(on.ground, 1))
		on.ground.indoors = row[1]
		on.props._tags[1] = {"model": row[2]}
		assert_eq(on.props.moves_camera(on.ground, 1), row[3], str(row))
		assert_eq(on.props.model_of(1), row[2])
		on.close()


func test_shaymin_behind_the_player_is_out_of_form_once_its_flowers_close() -> void:
	var from: Cartridge = cartridge(RomRegistry.HEARTGOLD, [[["end"]]])
	var forms: PackedByteArray = (from.members[&"table/follower_forms"][0] as PackedByteArray).duplicate()
	forms.encode_u16((Gen4FieldFollower.SHAYMIN - 1) * 2, 1)
	from.members[&"table/follower_forms"] = [forms]
	from.members[&"tp_param"] = [PackedByteArray([0, 0, 0, 0]), PackedByteArray([0, 0, 0, 0])]
	var state := Gen4State.new(from.id)
	state.place = {"map": ROOM, "x": 5, "y": 0, "z": 5, "facing": Gen4Object.Way.SOUTH}
	state.party = [{"species": Gen4FieldFollower.SHAYMIN, "form": 1, "hp": 9, "egg": false, "personality": 1, "ot_id": 2}]
	var on: Gen4Field = field(from, Vector2i.ZERO, state)
	var sky: int = on.follower.body().gfx
	assert_false(on.follower.out_of_form())
	state.party[0].form = 0
	assert_true(on.follower.out_of_form())
	on.run_task(on.follower.change_form)
	run(on)
	assert_eq(on.follower.body().gfx, sky - 1)
	assert_false(on.follower.out_of_form())
	on.close()


func test_the_followers_mood_wears_off_and_starts_anew_with_another_one() -> void:
	var from: Cartridge = cartridge(RomRegistry.HEARTGOLD, [[["end"]]])
	from.members[&"tp_param"] = [PackedByteArray([0, 0, 0, 0]), PackedByteArray([0, 0, 0, 0])]
	var state := Gen4State.new(from.id)
	state.place = {"map": ROOM, "x": 5, "y": 0, "z": 5, "facing": Gen4Object.Way.SOUTH}
	for own: int in [1, 2]:
		state.party.append({"species": 1, "form": 0, "hp": 9, "egg": false, "personality": own, "ot_id": 2, "status": 0, "mood": 50})
	var on: Gen4Field = field(from, Vector2i.ZERO, state)
	assert_eq(state.party[0].mood, 0)
	for mood: int in [2, -2]:
		state.party[0].mood = mood
		on.follower.body().hidden = false
		on.steps.count()
		assert_eq(state.party[0].mood, signi(mood))
		on.follower.body().hidden = true
		on.steps.count()
		assert_eq(state.party[0].mood, signi(mood))
	on.follower.refresh()
	assert_eq(state.party[0].mood, -1)
	state.party.reverse()
	on.follower.refresh()
	assert_eq(state.party[0].mood, 0)
	on.close()


func test_platinums_picture_holds_the_name_at_the_left() -> void: ## Its frame would be as wide as the name.
	assert_eq([54, 80, 87].map(Gen4PlaceName.left_of), [13, 12, 12])


func test_pearls_honey_trees_have_lists_of_their_own() -> void:
	for row: Array in [[RomRegistry.DIAMOND, 2], [RomRegistry.PEARL, 5], [RomRegistry.PLATINUM, 2]]:
		var from: Cartridge = cartridge(row[0], [[["end"]]])
		from.members[&"table/honey_trees"] = [PackedInt32Array([ROOM]).to_byte_array()]
		from.members[&"encdata_ex"] = range(8).map(func(member: int) -> PackedByteArray: return PackedInt32Array([member]).to_byte_array())
		var on: Gen4Field = field(from)
		on.honey.tree()["group"] = Gen4FieldHoney.COMMON
		assert_eq(on.honey.species(), row[1], row[0])
		on.close()


func test_pearls_spear_pillar_stands_on_another_matrix() -> void:
	var row := PackedByteArray()
	row.resize(Gen4MapHeader.SIZE)
	row.encode_u16(2, Gen4MapHeader.SPEAR_PILLAR.x)
	assert_eq(Gen4MapHeader.parse(RomRegistry.DIAMOND, row, 0).matrix, Gen4MapHeader.SPEAR_PILLAR.x)
	assert_eq(Gen4MapHeader.parse(RomRegistry.PEARL, row, 0).matrix, Gen4MapHeader.SPEAR_PILLAR.y)
