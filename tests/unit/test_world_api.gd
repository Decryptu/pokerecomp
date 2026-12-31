extends GutTest

## World runtime tests use a synthetic cache so movement and expansion remain
## independent of a real cartridge while still going through GameData.

var _directory: String = ""

## The species the visible-encounter tests stand a wild on, which is the one the
## fixture's own grass table offers.
const VISIBLE_ENCOUNTER_SPECIES: int = 16


func before_each() -> void:
	_directory = RomCache.directory_for(&"testworld", "0123456789abcdef")
	RomCache.clear(_directory)
	RomCache.prepare(_directory)
	_write_cache()


func after_each() -> void:
	RomCache.clear(_directory)


## Seven `PUT IT AWAY` headers and one decoration each, at the ids the source
## gives them, so `Gen2WorldDecoration` reads the same shape it reads from a
## cartridge. Names are the fixture's own.
func _decoration_fixture() -> Dictionary:
	var attributes: Array = []
	for deco: int in 31:
		attributes.append({
			"type": 1, "name": 0, "action": 0, "flag": 0, "sprite": 0,
		})
	## [id, action, event flag, block or sprite] for the header and the member.
	for row: Array in [
		[1, 2, 0, 0], [2, 1, 676, 0x1B],
		[6, 4, 0, 0], [7, 3, 680, 0x08],
		[11, 6, 0, 0], [12, 5, 684, 0x20],
		[15, 8, 0, 0], [16, 7, 687, 0x1F],
		[20, 10, 0, 0], [21, 9, 691, 0x5C],
		[25, 12, 0, 0], [26, 11, 719, 0x33],
		[29, 14, 0, 0], [30, 13, 695, 0x8E],
	]:
		attributes[row[0]] = {
			"type": 1, "name": row[0], "action": row[1], "flag": row[2],
			"sprite": row[3],
		}
	var names: Array = []
	for part: int in 31:
		names.append("DECO%d" % part)
	return {"attributes": attributes, "names": names}


func _write_cache(game_id: String = "testworld") -> void:
	RomCache.write_json(RomCache.species_path(_directory), [])
	RomCache.write_json(RomCache.moves_path(_directory), [])
	var items: Array = []
	for number: int in Gen2WorldInventory.ITEM_SUPER_ROD:
		items.append({
			"number": number,
			"name": "OLD ROD" if number == Gen2WorldInventory.ITEM_OLD_ROD
			else ("GOOD ROD" if number == Gen2WorldInventory.ITEM_GOOD_ROD
			else ("SUPER ROD" if number == Gen2WorldInventory.ITEM_SUPER_ROD else "ITEM%d" % number)),
			"pocket": 4 if number == 6 else 1,
		})
	RomCache.write_json(RomCache.items_path(_directory), items)
	# StringBufferPointers as Gold stores them, so a `text_ram` operand resolves
	# to the buffer a script filled. Order is data/text_buffers.asm's.
	RomCache.write_json(RomCache.text_buffers_path(_directory), [
		0xCF91, 0xCFA4, 0xCFB7, 0xCF7E, 0xCF6B, 0xCAF6, 0xCB01,
	])
	RomCache.write_json(RomCache.types_path(_directory), [])
	RomCache.write_json(RomCache.matchups_path(_directory), [])
	RomCache.write_json(RomCache.trainers_path(_directory), [])

	var meta: Array = []
	for block: int in 2:
		for tile: int in 16:
			meta.append(block * 16 + tile)

	RomCache.write_json(RomCache.world_tilesets_path(_directory), [{
		"number": 0,
		"block_count": 2,
		"tile_count": Gen2Layout.TILESET_TILE_COUNT,
		"meta": meta,
		"collision": [0, 0, 0, 0, 0x29, 0x29, 0x29, 0x29],
	}])

	var blocks: Array = []
	for index: int in 48:
		blocks.append(index % 2)

	var collision: Array = []
	collision.resize(16 * 12)
	for index: int in collision.size():
		collision[index] = 0
	collision[6 * 16 + 9] = 0x07
	collision[7 * 16 + 8] = 0x29
	collision[6 * 16 + 6] = 0x70

	# Ledge fixture, rows 2-4: a plain hop-down at (3,2) with a wall below it
	# and to its left, a hop-down-right at (5,2) with walls right and below,
	# and a hop-right at (14,2) whose landing cell would fall outside the
	# 16-wide grid. Every landing cell is left at its default LAND_TILE.
	collision[2 * 16 + 3] = 0xA3   # COLL_HOP_DOWN
	collision[3 * 16 + 3] = 0x07   # wall below the hop-down cell
	collision[2 * 16 + 2] = 0x07   # wall left of the hop-down cell
	collision[2 * 16 + 5] = 0xA4   # COLL_HOP_DOWN_RIGHT
	collision[2 * 16 + 6] = 0x07   # wall right of the diagonal hop cell
	collision[3 * 16 + 5] = 0x07   # wall below the diagonal hop cell
	collision[2 * 16 + 14] = 0xA0  # COLL_HOP_RIGHT, landing would be x=16
	collision[2 * 16 + 15] = 0x07  # wall right of the edge hop cell
	collision[2 * 16 + 10] = 0x93  # COLL_PC, faced (not stood on) for std scripts

	# Counter fixture, row 9: CheckFacingObject doubles the facing distance over
	# a counter, so an object on (13,10) is talked to from (13,8) across this
	# cell. (11,9) is left at LAND_TILE as the control for the same geometry.
	collision[9 * 16 + 13] = 0x90  # COLL_COUNTER

	# Side-wall fixture, row 8: a COLL_RIGHT_WALL/COLL_LEFT_WALL pair at (2,8)
	# and (3,8), matching Celadon Mansion Roof's railing. Both stay LAND_TILE
	# permission; every surrounding cell is left at its default LAND_TILE.
	collision[8 * 16 + 2] = 0xB0  # COLL_RIGHT_WALL
	collision[8 * 16 + 3] = 0xB1  # COLL_LEFT_WALL
	# A COLL_RIGHT_BUOY/COLL_LEFT_BUOY pair at (4,8) and (5,8), both
	# WATER_TILE permission, to check the same rule while surfing.
	collision[8 * 16 + 4] = 0xC0  # COLL_RIGHT_BUOY
	collision[8 * 16 + 5] = 0xC1  # COLL_LEFT_BUOY
	# An isolated COLL_LEFT_WALL at (7,8), approached from open land at
	# (6,8): the enter rule alone, with no leave-rule wall on the standing
	# tile to also block it. This is what the Gold/Silver profile quirk
	# changes: crystal blocks entering from the west, gold does not.
	collision[8 * 16 + 7] = 0xB1  # COLL_LEFT_WALL

	# Forced-tile fixture, row 5, for DoPlayerMovement.CheckTile: a waterfall at
	# (1,5) pushing DOWN onto open land, a door at (12,5) whose cell below is a
	# wall, and a forced-right tile at (15,5) on the east edge, where the forced
	# step leaves the map through the connection.
	collision[5 * 16 + 1] = 0x33   # COLL_WATERFALL
	collision[5 * 16 + 12] = 0x71  # COLL_DOOR
	collision[6 * 16 + 12] = 0x07  # wall below the door
	collision[5 * 16 + 15] = 0x41  # COLL_WALK_RIGHT

	# CheckDirectionalWarp's carpet, for DoPlayerMovement.CheckWarp: a warp cell
	# that is stood on rather than warped onto, with the wall an interior door
	# always has behind it.
	collision[4 * 16 + 13] = 0x78  # COLL_WARP_CARPET_UP
	collision[3 * 16 + 13] = 0x07  # wall above the carpet

	# A lone COLL_UP_WALL at (2,10), matching real Route 42 cliff cells: it
	# blocks stepping off the edge (entering from above, moving DOWN) but not
	# climbing it (moving UP from below), since the enter rule only tests the
	# DOWN handler's opposite-face condition, which COLL_UP_WALL matches.
	collision[10 * 16 + 2] = 0xB2  # COLL_UP_WALL

	# CheckWarpCollision gates a warp on the tile's own code, so the fixture's
	# warp cells carry COLL_PIT: walkable, immediate and not a forced tile.
	collision[6 * 16 + 6] = 0x60   # COLL_PIT under the warp at (6,6)

	# A two-cell pond on row 11 for SPRITEMOVEDATA_SWIM_WANDER, which needs a
	# water cell to stand on and another to step to. Everything around it stays
	# at the default LAND_TILE, which is what a swimming object must refuse.
	collision[11 * 16 + 11] = 0x29  # COLL_WATER
	collision[11 * 16 + 12] = 0x29  # COLL_WATER

	# A tall-grass cell at (5,10) for SetTallGrassFlags and the rustle ShakeGrass
	# spawns on a step into it. LAND_TILE permission, so an ordinary step reaches
	# it and nothing else in the fixture changes.
	collision[10 * 16 + 5] = 0x18  # COLL_TALL_GRASS

	# An ice cell beside it, which CanEncounterWildMon refuses on every
	# environment including the cave branch that skips the grass test.
	collision[10 * 16 + 6] = 0x23  # COLL_ICE

	# An ice run on row 1 for DoPlayerMovement.CheckForced: (2,1) to (5,1) are
	# ice with a wall at (6,1), so a step east from (1,1) slides the whole run
	# and bumps the wall. Everything else on the row stays LAND_TILE.
	for column: int in range(2, 6):
		collision[1 * 16 + column] = 0x23  # COLL_ICE
	collision[1 * 16 + 6] = 0x07           # wall the slide ends against

	var source_events: Dictionary = {
		"bank": 48,
		"warps": [
			{"x": 6, "y": 6, "destination": 1, "map_group": 1, "map_number": 2},
			{"x": 13, "y": 4, "destination": 1, "map_group": 1, "map_number": 2},
		],
		"coord_events": [{"scene": 0, "x": 7, "y": 6, "script": 0x6000}],
		"bg_events": [{"x": 8, "y": 6, "type": 0, "script": 0x6015}],
		## SPRITEMOVEDATA_STANDING_DOWN: an NPC that turns, where STILL would not.
		"objects": [{
			"sprite": 1, "x": 5, "y": 6, "script": 0x6030, "event_flag": 7,
			"movement": Gen2WorldObject.MOVEMENT_FIXED_DOWN,
		}],
	}

	var target_collision: Array = []
	target_collision.resize(16 * 12)
	for index: int in target_collision.size():
		target_collision[index] = 0
	target_collision[2 * 16 + 2] = 0x60  # COLL_PIT under the warp at (2,2)

	var source_map: Dictionary = {
		"group": 1,
		"number": 1,
		"tileset": 0,
		"fish_group": 1,
		"width_blocks": 8,
		"height_blocks": 6,
		"blocks": blocks,
		"collision": collision,
		"collision_width": 16,
		"collision_height": 12,
		"connection_flags": Gen2Layout.MAP_CONNECTION_FLAG_EAST,
		"connections": [{
			"direction": "east", "map_group": 1, "map_number": 2,
			"length": 6, "target_width_blocks": 8,
			"x_offset": 0, "y_offset": 0,
		}],
		"scripts": {
			"bank": 48,
			"address": 0x5000,
			"callbacks": [{"type": 3, "script": 0x6010}],
		},
		"events": source_events,
	}
	var target_map: Dictionary = {
		"group": 1,
		"number": 2,
		"tileset": 0,
		"fish_group": 1,
		"width_blocks": 8,
		"height_blocks": 6,
		"blocks": blocks,
		"collision": target_collision,
		"collision_width": 16,
		"collision_height": 12,
		"connection_flags": Gen2Layout.MAP_CONNECTION_FLAG_WEST,
		"connections": [{
			"direction": "west", "map_group": 1, "map_number": 1,
			"length": 6, "target_width_blocks": 8,
			"x_offset": 0, "y_offset": 0,
		}],
		"scripts": {
			"bank": 48,
			"callbacks": [{"type": 5, "script": 0x6040}],
		},
		"events": {"warps": [{
			"x": 2, "y": 2, "destination": 1, "map_group": 1, "map_number": 1,
		}]},
	}
	RomCache.write_json(RomCache.world_maps_path(_directory), [source_map, target_map])
	RomCache.write_json(RomCache.world_encounters_path(_directory), {
		"grass": {
			"1:1": {
				"map": "1:1", "rates": [255, 255, 255],
				"slots": [
					[{"level": 5, "species": 16}, {"level": 5, "species": 16},
					 {"level": 5, "species": 16}, {"level": 5, "species": 16},
					 {"level": 5, "species": 16}, {"level": 5, "species": 16},
					 {"level": 5, "species": 16}],
					[{"level": 5, "species": 16}, {"level": 5, "species": 16},
					 {"level": 5, "species": 16}, {"level": 5, "species": 16},
					 {"level": 5, "species": 16}, {"level": 5, "species": 16},
					 {"level": 5, "species": 16}],
					[{"level": 5, "species": 16}, {"level": 5, "species": 16},
					 {"level": 5, "species": 16}, {"level": 5, "species": 16},
					 {"level": 5, "species": 16}, {"level": 5, "species": 16},
					 {"level": 5, "species": 16}],
				],
			},
		},
		"water": {
			"1:1": {
				"map": "1:1", "rate": 255,
				"slots": [{"level": 5, "species": 16}, {"level": 5, "species": 16},
					{"level": 5, "species": 16}],
			},
		},
		"bug_contest": {
			"mons": [
				{"percent": 50, "species": 10, "min_level": 7, "max_level": 18},
				{"percent": 50, "species": 13, "min_level": 9, "max_level": 9},
				{"percent": 255, "species": 49, "min_level": 30, "max_level": 40},
			],
			"contestants": [
				{"trainer_class": 36, "trainer": 1, "placings": [
					{"species": 10, "score": 300}, {"species": 11, "score": 285},
					{"species": 12, "score": 226},
				]},
			],
		},
		"swarm_grass": {
			"1:1": {
				"map": "1:1", "rates": [255, 255, 255],
				"slots": [
					[{"level": 5, "species": 19}, {"level": 5, "species": 19}, {"level": 5, "species": 19}, {"level": 5, "species": 19}, {"level": 5, "species": 19}, {"level": 5, "species": 19}, {"level": 5, "species": 19}],
					[{"level": 5, "species": 19}, {"level": 5, "species": 19}, {"level": 5, "species": 19}, {"level": 5, "species": 19}, {"level": 5, "species": 19}, {"level": 5, "species": 19}, {"level": 5, "species": 19}],
					[{"level": 5, "species": 19}, {"level": 5, "species": 19}, {"level": 5, "species": 19}, {"level": 5, "species": 19}, {"level": 5, "species": 19}, {"level": 5, "species": 19}, {"level": 5, "species": 19}],
				],
			},
		},
		"swarm_water": {},
		"fishing": {
			"groups": [{
				"chance": 255,
				"rods": [[{"threshold": 255, "species": 16, "level": 5}], [], []],
			}],
			"time_groups": [],
		},
		"roaming": {
			"maps": [
				{"map_group": 1, "map_number": 1, "connections": [
					{"map_group": 1, "map_number": 2},
				]},
				{"map_group": 1, "map_number": 2, "connections": [
					{"map_group": 1, "map_number": 1},
				]},
			],
			"mons": [{"species": 0xF3, "level": 40, "map_group": 1, "map_number": 2}],
		},
	})
	RomCache.write_json(RomCache.world_scripts_path(_directory), {
		"48:6000": [0x33, 7, 0, 0x4C, 0x00, 0x70, 0x91],
		"48:6010": [0x14, 2, 0x91],
		"48:6015": [0x3C, 1, 2, 2, 2, 0x91],
		"48:6030": [0x6E, 2, 0x91],
		"48:6040": [0x14, 3, 0x91],
		"48:6050": [0x5D, 16, 5, 0x61, 3, 0x91],
	})
	RomCache.write_json(RomCache.world_standard_scripts_path(_directory), {
		"0": {"bank": 48, "address": 0x6020, "bytes": [0x4C, 0x00, 0x70, 0x91]},
		# BugContestResultsWarpScript's own index, so the contest can end the way
		# CheckTimeEvents ends it: through the std script, not a special case.
		"22": {"bank": 48, "address": 0x6020, "bytes": [0x4C, 0x00, 0x70, 0x91]},
	})
	RomCache.write_json(RomCache.world_text_path(_directory), {
		"48:7000": [0x00, 0x80, 0x81, Gen2WorldScript.TEXT_TERMINATOR],
	})

	var pixels := PackedByteArray()
	pixels.resize(Gen2Layout.TILESET_TILE_COUNT * PokeTiles.TILE_PIXELS)
	for index: int in pixels.size():
		pixels[index] = index % 4
	RomCache.write_indices(RomCache.world_tile_path(_directory, 0), pixels)

	RomCache.write_json(RomCache.overworld_sprites_path(_directory), [{
		"number": 1, "address": 0x4000, "bank": 0x30, "bytes": 64,
		"tiles": 4, "type": Gen2WorldSprite.TYPE_STANDING, "palette": 0,
	}])
	var sprite_palettes: Array = []
	for _group: int in Gen2Layout.OVERWORLD_SPRITE_PALETTE_GROUP_COUNT:
		sprite_palettes.append([0x7FFF, 0x421F, 0x2108, 0])
	RomCache.write_json(RomCache.overworld_sprite_palettes_path(_directory), sprite_palettes)
	var sprite_pixels := PackedByteArray()
	sprite_pixels.resize(4 * PokeTiles.TILE_PIXELS)
	for index: int in sprite_pixels.size():
		sprite_pixels[index] = index % 4
	RomCache.write_indices(RomCache.overworld_sprite_path(_directory, 1), sprite_pixels)

	RomCache.write_json(RomCache.manifest_path(_directory), {
		"format_version": RomCache.FORMAT_VERSION,
		"game_id": game_id,
		"sha1": "0123456789abcdef",
		"complete": true,
		## `UnownWalls`' four, since the special that draws one names them by
		## index and a wrong index has to be told from a right one.
		"unown_walls": ["WALLA", "WALLB", "WALLC", "WALLD"],
		## `DecorationAttributes` in the shape a real cache carries: one row per
		## category header and one decoration behind it, so a slot's own block or
		## sprite is read from the table rather than guessed.
		"decorations": _decoration_fixture(),
		## `MomItems_1`, `MomItems_2` and `Mom_GetScriptPointer`'s two answers, in
		## the shape a real cache carries. Two ladder rows are enough for a walk
		## that has to stop after the last one, and the doll row is decoration 30,
		## the one this fixture's own table owns.
		"mom_phone": {
			"items_1": [{"trigger": 0, "cost": 90, "kind": 1, "item": 7}],
			"items_2": [
				{"trigger": 900, "cost": 600, "kind": 1, "item": 7},
				{"trigger": 10000, "cost": 1800, "kind": 2, "item": 30},
			],
			"item_script": {"bank": 48, "address": 0x4234},
			"doll_script": {"bank": 48, "address": 0x5678},
		},
		## The `Gen2Layout.SPECIAL_TEXT_RUNS` boxes the deferred routines print,
		## with the `text_ram` markers a real cache carries so a filled buffer is
		## told from an unfilled one.
		"special_text": {
			"magikarp": {
				"measure": "It measures <RAM_CF6B>.",
				"record": "<RAM_CF6B> caught by <RAM_DD35>",
			},
			"lucky_number": {
				"match_party": "A match in your party.",
				"match_pc": "A match in your PC BOX.",
			},
			"photo_studio": {
				"which_mon": "Which one?", "hold_still": "Hold still.",
				"presto": "All done.", "no_photo": "No picture?",
				"egg": "An EGG?",
			},
			"poke_seer": {
				"see_all": "I see all.", "cant_tell_a_thing": "I cannot tell.",
				"name_location": "You met <RAM_D003> at <RAM_D00E>.",
				"time_level": "It was <RAM_D01F>, level <RAM_D036>.",
				"trade": "<RAM_D003> came from <RAM_D02A>.",
				"no_location": "Level <RAM_D036> somewhere.",
				"egg": "That is an EGG.", "do_nothing": "You did nothing.",
				"more_care": "More care.", "more_confident": "More confident.",
				"much_strength": "Much strength.", "mighty": "Mighty.",
				"impressed": "Impressed.",
			},
			"bank_of_mom": {
				"leaving_1": "Shall I save money?", "leaving_2": "I will save some.",
				"leaving_3": "Take care!", "is_this_about_your_money": "Your money?",
				"what_do_you_want_to_do": "What shall I do?",
				"store_money": "How much to save?", "take_money": "How much to get?",
				"save_money": "Shall I keep saving?",
				"havent_saved_that_much": "You have not saved that much.",
				"not_enough_room_in_wallet": "Your wallet is full.",
				"insufficient_funds_in_wallet": "You do not have that much.",
				"not_enough_room_in_bank": "I cannot hold that much.",
				"start_saving_money": "I will keep saving.",
				"stored_money": "Saved it.", "taken_money": "Here it is.",
				"just_do_what_you_can": "Do what you can.",
			},
			"buena_prize": {
				"ask_which_prize": "Which prize?", "is_that_right": "<RAM_CF6B>?",
				"here_you_go": "Here you go!", "not_enough_points": "Not enough.",
				"no_room": "No room.", "come_again": "Come again!",
			},
			## `engine/events/bug_contest/judging.asm`'s six, `text_pause` and all.
			"bug_contest": {
				"first": "This Bug-Catching\nContest winner is" + Gen2TextStream.PAUSE_MARK
					+ "…" + Gen2TextStream.PAGE_BREAK + "<RAM_CF01>,\nwho caught a\n<RAM_CF6B>!",
				"first_score": Gen2TextStream.PAGE_BREAK + "The winning score\nwas <NUM_CEEF> points!",
				"second": "Placing second was\n<RAM_CF01>," + Gen2TextStream.PAGE_BREAK
					+ "who caught a\n<RAM_CF6B>!",
				"second_score": Gen2TextStream.PAGE_BREAK + "The score was\n<NUM_CEF3> points!",
				"third": "Placing third was\n<RAM_CF01>," + Gen2TextStream.PAGE_BREAK
					+ "who caught a\n<RAM_CF6B>!",
				"third_score": Gen2TextStream.PAGE_BREAK + "The score was\n<NUM_CEF7> points!",
			},
		},
		## Gold and Silver's own addresses, matching the buffer table above.
		"special_text_ram": {
			"magikarp_record_holder": 0xDD35,
			"seer_nickname": 0xD003,
			"seer_caught_location": 0xD00E,
			"seer_time_of_day": 0xD01F,
			"seer_ot": 0xD02A,
			"seer_caught_level": 0xD036,
			"bug_contest_winner_name": 0xCF01,
		},
	})


func _world(
	start: Vector2i = Vector2i(8, 6), state: Gen2WorldState = null
) -> Gen2WorldAPI:
	var data: GameData = GameData.open_directory(_directory)
	var world_state: Gen2WorldState = state
	if world_state == null:
		world_state = Gen2WorldState.new(
			{}, {}, {Gen2WorldInventory.ITEM_OLD_ROD: 1}
		)
	return Gen2WorldAPI.open(data, 1, 1, start, world_state)


## Spends the frames a script's own waits ask for and returns every result the
## run produced, the dispatched ones first. A script that moves anything stops
## at the movement it started, so a test that only wants the end of one drives
## it through here rather than reading the first result.
func _run_script(world: Gen2WorldAPI, dispatched: Array) -> Array:
	var results: Array = dispatched.duplicate()
	for _frame: int in 1024:
		if world.pending_script_wait().is_empty():
			break
		results.append_array(
			world.advance_script_presentation_frame()
		)
	return results


func _final_status(results: Array) -> StringName:
	if results.is_empty():
		return &""
	return StringName((results[results.size() - 1] as Dictionary).get("status", &""))


## Every event the whole run emitted. The runner hands each one to its caller
## once, on the result that follows it, so a script with waits in it spreads
## them over several results.
func _all_events(results: Array) -> Array:
	var events: Array = []
	for result: Dictionary in results:
		events.append_array(result.get("events", []))
	return events


func _event_types(results: Array) -> Array[StringName]:
	var types: Array[StringName] = []
	for event: Dictionary in _all_events(results):
		types.append(StringName(event.get("type", &"")))
	return types


func _write_service_cache() -> void:
	RomCache.write_json(RomCache.world_marts_path(_directory), {
		"marts": [{"index": 0, "bank": 48, "address": 0x4000, "items": [7]}],
		"default": {"items": [7]}, "special": {},
	})
	RomCache.write_json(RomCache.world_phone_path(_directory), {
		"contacts": [{
			"index": 0, "caller_script": {"bank": 48, "address": 0x4234},
			"callee_script": {"bank": 48, "address": 0x5678},
			"callee_time": Gen2WorldPhoneHost.TIME_ANY,
			"caller_time": Gen2WorldPhoneHost.TIME_ANY,
		}, {
			## `PHONE_MOM`, whose row exists so the ring has a contact; the script
			## her call runs is `Mom_GetScriptPointer`'s, not this one.
			"index": Gen2WorldMomPhone.CONTACT_MOM,
			"caller_script": {"bank": 48, "address": 0x4234},
			"callee_script": {"bank": 48, "address": 0x5678},
			"callee_time": Gen2WorldPhoneHost.TIME_ANY,
			"caller_time": Gen2WorldPhoneHost.TIME_ANY,
		}],
		"special_calls": [{"index": 0, "condition_kind": "anywhere", "contact": 0,
			"script": {"bank": 48, "address": 0x7000}}],
	})
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:5678"] = [0x4C, 0x00, 0x70, 0x91]
	scripts["48:4234"] = [0x4C, 0x00, 0x70, 0x91]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var sfx: Array = []
	for index: int in 0x9C:
		sfx.append({"index": index, "bank": 48, "address": 0x4000, "bytes": [1, 2]})
	RomCache.write_json(RomCache.world_audio_path(_directory), {
		"music": [{"index": 0, "bank": 48, "address": 0x1234, "bytes": [1, 2]}],
		"sfx": sfx,
	})


func test_world_host_resolves_imported_mart_audio_and_phone_records() -> void:
	_write_service_cache()
	RomCache.write_json(RomCache.world_scripts_path(_directory), {
		"48:6100": [0x7F, 0x34, 0x12, 0x91],
		"48:6110": [0x94, 0, 0x00, 0x40, 0x91],
		"48:6120": [0x98, 0x34, 0x42, 0x91],
		"48:6130": [0x9C, 0x01, 0x00, 0x91],
		"48:7000": [0x91],
	})
	RomCache.write_json(RomCache.world_text_path(_directory), {
		"48:4234": [Gen2WorldScript.TEXT_START, 0x81, 0x88, 0x8B, 0x8B, Gen2WorldScript.TEXT_TERMINATOR],
	})
	var data: GameData = GameData.open_directory(_directory)
	var cases: Array = [
		{"script": 0x6100, "kind": &"audio_requested", "data_key": "audio", "row_key": "index"},
		{"script": 0x6110, "kind": &"mart_requested", "data_key": "mart", "row_key": "index"},
	]
	for test_case: Dictionary in cases:
		data.world_map(1, 1).events["coord_events"][0]["script"] = test_case["script"]
		var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6))
		var waiting: Array = world.dispatch_script_events()
		assert_eq(waiting[0]["status"], &"waiting")
		assert_eq(world.pending_runtime_request()["kind"], test_case["kind"])
		var complete: Dictionary = Gen2WorldHost.complete_runtime_request(world, {})
		assert_true(complete["ok"])
		assert_true(complete["handled"])
		assert_eq(complete["data"][test_case["data_key"]][test_case["row_key"]], 0)
		assert_eq(complete["results"][0]["status"], &"complete")

	data.world_map(1, 1).events["coord_events"][0]["script"] = 0x6120
	var phone_world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6))
	var phone_waiting: Array = phone_world.dispatch_script_events()
	assert_eq(phone_waiting[0]["status"], &"waiting")
	assert_eq(phone_world.pending_runtime_request()["kind"], &"phone_call_requested")
	var phone_complete: Dictionary = Gen2WorldHost.complete_runtime_request(phone_world, {})
	assert_true(phone_complete["ok"])
	assert_eq(phone_complete["data"]["phone_call"]["caller_name"], "BILL")
	assert_eq(phone_complete["results"][0]["status"], &"complete")

	data.world_map(1, 1).events["coord_events"][0]["script"] = 0x6130
	var special_world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6))
	var special_results: Array = special_world.dispatch_script_events()
	assert_eq(special_results[0]["status"], &"complete")
	assert_eq(special_world.state.pending_special_phone_call(), 1)


## `Script_SpecialBillCall`: `LoadCallerScript` takes the contact's *caller*
## script, which is `PHONE_CONTACT_SCRIPT2` and not the one an incoming call
## runs, and nothing gates the ring in front of it.
func test_an_event_call_rings_the_contact_caller_script() -> void:
	_write_service_cache()
	var data: GameData = GameData.open_directory(_directory)
	var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6))
	var contact: Dictionary = data.world_phone_contact(0)
	var resolved: Dictionary = Gen2WorldPhoneHost.resolve_caller(data, 0)
	assert_true(bool(resolved["ok"]), JSON.stringify(resolved))
	assert_eq(resolved["script"], contact["caller_script"])
	assert_ne(resolved["script"], contact["callee_script"])

	var started: Array = world.request_caller_phone_call(0)
	assert_true(bool(started[0]["ok"]), JSON.stringify(started))
	assert_true(world.phone_ring_active())
	assert_eq(world.pending_phone_ring()["phone"]["role"], &"caller")
	assert_false(Gen2WorldPhoneHost.resolve_caller(data, 999)["ok"])


## `CheckBalance_MomItem2`'s ladder half: she buys the next `MomItems_2` row the
## moment her savings reach its trigger, one row at a time, and never goes back.
## An item lands in the PC, a doll in the room, and `MomBuysItem_DeductFunds`
## takes the cost out of her savings rather than out of the player's.
func test_mom_buys_the_next_ladder_row_when_her_savings_reach_it() -> void:
	_write_service_cache()
	var data: GameData = GameData.open_directory(_directory)
	var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6))
	var savings: int = Gen2WorldScriptRunner.ACCOUNT_MOMS_MONEY

	world.state.apply_changes({}, {}, {"money": {savings: 800}})
	var early: Dictionary = world.mom_purchase()
	assert_false(bool(early["bought"]), JSON.stringify(early))
	assert_eq(world.state.money(savings), 800, "and nothing is spent")

	world.state.apply_changes({}, {}, {"money": {savings: 900}})
	var bought: Dictionary = world.mom_purchase()
	assert_true(bool(bought["bought"]), JSON.stringify(bought))
	assert_false(bool(bought["doll"]))
	assert_eq(world.state.pc_item_quantity(7), 1, "ReceiveItem into wNumPCItems")
	assert_eq(world.state.money(savings), 300, "900 less the row's 600")
	assert_eq(world.state.mom_item_index(), 1, ".ASMFunction's inc [hl]")
	assert_true(world.phone_ring_active(), "and she rings about it")


## The doll half of `Mom_GiveItemOrDoll`, which is `DecorationFlagAction_c` on a
## `DECO_*` id rather than on a `DECOFLAG_*`: the row names the decoration.
func test_mom_buys_a_doll_straight_into_the_room() -> void:
	_write_service_cache()
	var data: GameData = GameData.open_directory(_directory)
	var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6))
	var savings: int = Gen2WorldScriptRunner.ACCOUNT_MOMS_MONEY
	world.state.set_mom_purchase(1, 0, world.state.mom_item_trigger_balance())
	world.state.apply_changes({}, {}, {"money": {savings: 10000}})

	var bought: Dictionary = world.mom_purchase()
	assert_true(bool(bought["bought"]), JSON.stringify(bought))
	assert_true(bool(bought["doll"]))
	assert_true(Gen2WorldDecoration.owns(data, world.state, 30))
	assert_eq(world.state.money(savings), 8200)
	assert_eq(world.state.mom_item_index(), 2, "past the last ladder row")

	## `CheckBalance_MomItem2` falls straight through once the ladder is spent.
	world.state.apply_changes({}, {}, {"money": {savings: 8201}})
	assert_false(bool(world.mom_purchase()["bought"]))


## `.check_have_2300`: past the ladder, the trigger balance climbs by
## `MOM_MONEY` until it reaches her savings, and she buys one of `MomItems_1` at
## random only when it lands on them exactly. The climb is stored either way,
## because `.AddMoney` writes it before `.less_than` returns.
func test_mom_picks_at_random_only_on_a_mom_money_boundary() -> void:
	_write_service_cache()
	var data: GameData = GameData.open_directory(_directory)
	var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6))
	var savings: int = Gen2WorldScriptRunner.ACCOUNT_MOMS_MONEY
	world.state.set_mom_purchase(2, 0, Gen2Layout.MOM_MONEY)

	world.state.apply_changes({}, {}, {"money": {savings: 5000}})
	assert_false(bool(world.mom_purchase()["bought"]), "5000 is not a multiple")
	assert_eq(
		world.state.mom_item_trigger_balance(), Gen2Layout.MOM_MONEY * 3,
		"and the walk's own climb is kept"
	)

	world.state.set_mom_purchase(2, 0, Gen2Layout.MOM_MONEY)
	world.state.apply_changes({}, {}, {"money": {savings: Gen2Layout.MOM_MONEY * 4}})
	var bought: Dictionary = world.mom_purchase()
	assert_true(bool(bought["bought"]), JSON.stringify(bought))
	assert_eq(world.state.mom_item_index(), 2, "a random pick leaves the ladder alone")
	assert_eq(world.state.mom_item_set(), 1)
	assert_eq(
		world.state.mom_item_trigger_balance(), Gen2Layout.MOM_MONEY * 5,
		"and the next boundary is one step past the one she landed on"
	)


## `GetMapPhoneService`, which is the routine's second test: she cannot ring from
## a map a phone does not reach, so nothing is bought there either.
func test_mom_buys_nothing_where_the_phone_has_no_service() -> void:
	_write_service_cache()
	var data: GameData = GameData.open_directory(_directory)
	var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6))
	world.current_map.phone_flag = 1
	world.state.apply_changes(
		{}, {}, {"money": {Gen2WorldScriptRunner.ACCOUNT_MOMS_MONEY: 900}}
	)
	var refused: Dictionary = world.mom_purchase()
	assert_false(bool(refused["bought"]))
	assert_eq(StringName(refused["reason"]), &"phone_service_unavailable")
	assert_eq(world.state.mom_item_index(), 0)


## `CheckSpecialPhoneCall` is `CountStep`'s first test and answers with carry,
## which reaches `.doscript`: the step the phone is about to ring on is counted
## for nothing, poison phase included.
func test_a_pending_special_call_stops_the_step_being_counted() -> void:
	_write_service_cache()
	var data: GameData = GameData.open_directory(_directory)
	var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6))
	assert_true(world.state.set_pending_special_phone_call(1))
	assert_true(world.special_phone_call_ready())
	assert_false(world.count_step(), "the step the call rings on is not counted")
	assert_eq(world.state.poison_step_count(), 0)
	world.state.set_pending_special_phone_call(0)
	assert_true(world.count_step())
	assert_eq(world.state.poison_step_count(), 1)


## Spends [param frames] hardware frames of the two-ring sequence and returns
## whatever finishing it produced.
func _spend_phone_ring(world: Gen2WorldAPI, frames: int) -> Array:
	var results: Array = []
	for _frame: int in frames:
		var spent: Array = world.advance_phone_ring_frame()
		if not spent.is_empty():
			results = spent
	return results


func test_phone_ring_runs_before_the_imported_incoming_script() -> void:
	_write_service_cache()
	var data: GameData = GameData.open_directory(_directory)
	var world: Gen2WorldAPI = Gen2WorldAPI.open(
		data, 1, 1, Vector2i(7, 6), Gen2WorldState.new({}, {}, {}, {}, 0, {0: true})
	)
	var started: Array = world.request_incoming_phone_call(false, true, 0, true, 0)
	assert_eq(started[0]["status"], &"phone_ring")
	assert_true(world.phone_ring_active())
	assert_true(world.pending_runtime_request().is_empty())
	assert_eq(world.move_result(Vector2i.RIGHT)["reason"], &"phone_ring_active")
	assert_true(
		_spend_phone_ring(world, Gen2WorldPhoneRing.TOTAL_FRAMES - 1).is_empty(),
		"the last of the two rings has not been spent yet"
	)
	var resumed: Array = _spend_phone_ring(world, 1)
	assert_false(world.phone_ring_active())
	assert_eq(resumed[0]["status"], &"waiting", JSON.stringify(resumed))
	assert_eq(world.pending_script_input()["type"], &"text")


## `ChooseRandomCaller` reduces `swap(hRandomAdd) & $1f`, not the whole byte:
## $10 is caller 1 of two, where the byte's own remainder would be caller 0.
func test_the_incoming_caller_is_chosen_from_the_swapped_random_byte() -> void:
	_write_service_cache()
	var world: Gen2WorldAPI = _world(
		Vector2i(8, 6), Gen2WorldState.new({}, {}, {}, {}, 0, {0: true, 1: true})
	)
	world.request_incoming_phone_call(false, true, 0, false, 0x10)
	assert_eq(int(world.pending_phone_ring()["contact"]["index"]), 1)


## `CheckTimeEvents` runs `CheckBugContestTimer` in place of `CheckPhoneCall`, so
## a call due waits out the contest with its delay still spent, and
## `CheckPhoneCall` refuses a door, where `CheckStandingOnEntrance` answers z.
func test_no_call_rings_while_the_contest_timer_runs_or_on_a_door() -> void:
	_write_service_cache()
	var world: Gen2WorldAPI = _world(
		Vector2i(8, 6), Gen2WorldState.new({}, {}, {}, {}, 0, {0: true})
	)
	world.state.advance_phone_receive_timer(Gen2WorldState.PHONE_RECEIVE_DELAYS[0])
	var contest: int = Gen2WorldState.engine_flag(
		Gen2WorldState.ENGINE_BUG_CONTEST_TIMER, Gen2WorldState.is_crystal_profile(world.data)
	)
	world.state.set_engine_flag(contest)
	assert_false(world.try_receive_phone_call(null, 0, true).get("attempted", false))
	assert_true(world.state.phone_receive_ready())
	world.state.clear_engine_flag(contest)
	world.player_cell = Vector2i(12, 5)
	assert_false(world.try_receive_phone_call(null, 0, true).get("attempted", false))
	world.player_cell = Vector2i(8, 6)
	assert_true(world.try_receive_phone_call(null, 0, true).get("attempted", false))


## `StartMap`'s `InitCallReceiveDelay`: a Continue waits the first delay again,
## however far through a later one the save was written.
func test_a_continue_restarts_the_incoming_call_delay() -> void:
	var world: Gen2WorldAPI = _world()
	world.state.advance_phone_receive_timer(Gen2WorldState.PHONE_RECEIVE_DELAYS[0])
	world.state.consume_phone_receive_timer()
	world.state.advance_phone_receive_timer(Gen2WorldState.PHONE_RECEIVE_DELAYS[1] - 1)
	var continued: Gen2WorldAPI = Gen2WorldAPI.open_snapshot(world.data, world.snapshot())
	assert_eq(continued.state.phone_receive_cycle(), 0)
	assert_eq(continued.state.phone_receive_minutes(), Gen2WorldState.PHONE_RECEIVE_DELAYS[0])


## `PokegearPhone_MakePhoneCall` rings nothing: its two `……` are the card's, and
## `MakePhoneCallFromPokegear` runs the callee script, `PHONE_CONTACT_SCRIPT1`.
func test_an_outgoing_call_runs_the_callee_script_with_no_ring() -> void:
	_write_service_cache()
	var data: GameData = GameData.open_directory(_directory)
	var world: Gen2WorldAPI = Gen2WorldAPI.open(
		data, 1, 1, Vector2i(7, 6), Gen2WorldState.new({}, {}, {}, {}, 0, {0: true})
	)
	var started: Array = world.request_outgoing_phone_call(0)
	assert_false(world.phone_ring_active())
	assert_eq(started[0]["status"], &"waiting", JSON.stringify(started))
	assert_eq(world.pending_script_input()["type"], &"text")
	assert_eq(int(started[0]["source"]["script"]), 0x5678, "the callee half")


func test_phone_number_commands_stage_add_check_and_delete_atomically() -> void:
	_write_service_cache()
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:6200"] = [
		Gen2WorldScript.ADDCELLNUM, 0,
		Gen2WorldScript.CHECKCELLNUM, 0,
		Gen2WorldScript.DELCELLNUM, 0,
		Gen2WorldScript.CHECKCELLNUM, 0,
		Gen2WorldScript.END,
	]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)
	var map: Gen2WorldMap = data.world_map(1, 1)
	map.events["coord_events"][0]["script"] = 0x6200
	var state := Gen2WorldState.new()
	var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6), state)
	var results: Array = world.dispatch_script_events()
	assert_eq(results[0]["status"], &"complete", JSON.stringify(results[0]))
	assert_false(state.has_phone_contact(0))
	assert_true(results[0]["events"].any(func(event: Dictionary) -> bool:
		return event.get("type", &"") == &"phone_contact_changed"
	))


func test_phone_number_prompt_uses_source_accept_refuse_and_full_results() -> void:
	_write_service_cache()
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	# Synthetic caches use the Crystal command table, where askforphonenumber
	# is shifted from the Gold/Silver opcode $96 to $97.
	scripts["48:6210"] = [0x97, 0, Gen2WorldScript.END]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)
	var map: Gen2WorldMap = data.world_map(1, 1)
	map.events["coord_events"][0]["script"] = 0x6210

	var refused_world := Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6))
	assert_eq(refused_world.dispatch_script_events()[0]["status"], &"waiting")
	var refused: Array = refused_world.choose_script_input(1)
	assert_eq(refused[0]["status"], &"complete")
	assert_eq(_event_value(refused[0]["events"], &"phone_number_result", "result"), 2, JSON.stringify(refused))
	assert_false(refused_world.state.has_phone_contact(0))

	var accepted_world := Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6))
	assert_eq(accepted_world.dispatch_script_events()[0]["status"], &"waiting")
	var accepted: Array = accepted_world.choose_script_input(0)
	assert_eq(accepted[0]["status"], &"complete")
	assert_eq(_event_value(accepted[0]["events"], &"phone_number_result", "result"), 0, JSON.stringify(accepted))
	assert_true(accepted_world.state.has_phone_contact(0), JSON.stringify(accepted))

	var full_contacts: Dictionary = {}
	for contact: int in Gen2WorldState.PHONE_CONTACT_CAPACITY:
		full_contacts[contact] = true
	var full_state := Gen2WorldState.new({}, {}, {}, {}, 0, full_contacts)
	var full_world := Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6), full_state)
	assert_eq(full_world.dispatch_script_events()[0]["status"], &"waiting")
	var full: Array = full_world.choose_script_input(0)
	assert_eq(full[0]["status"], &"complete")
	assert_eq(_event_value(full[0]["events"], &"phone_number_result", "result"), 1, JSON.stringify(full))
	assert_eq(full_world.state.phone_contact_count(), Gen2WorldState.PHONE_CONTACT_CAPACITY)


func test_phone_special_ids_match_the_source_phone_routines() -> void:
	_write_service_cache()
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:6230"] = [
		Gen2WorldScript.SETVAL, 0xD3,
		Gen2WorldScript.SPECIAL, 72, 0,
		Gen2WorldScript.SPECIAL, 91, 0,
		Gen2WorldScript.SPECIAL, 92, 0,
		Gen2WorldScript.SPECIAL, 93, 0,
		Gen2WorldScript.END,
	]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)
	data.world_map(1, 1).events["coord_events"][0]["script"] = 0x6230
	var world := Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6))
	var result: Array = world.dispatch_script_events()
	assert_eq(result[0]["status"], &"complete", JSON.stringify(result))
	assert_eq(_event_value(result[0]["events"], &"phone_special_requested", "kind", 0), &"activate_fishing_swarm")
	assert_eq(_event_value(result[0]["events"], &"phone_special_requested", "kind", 1), &"random_unseen_wild_mon")
	assert_eq(_event_value(result[0]["events"], &"phone_special_requested", "kind", 2), &"random_phone_wild_mon")
	assert_eq(_event_value(result[0]["events"], &"phone_special_requested", "kind", 3), &"random_phone_mon")


## `special WarpToSpawnPoint`, whose whole body is two `res` on `wStatusFlags2`.
## The port's own escapes call it directly; this is the entry a decoded script
## reaches it by, and the four scripts that carry it are engine ones.
func test_the_spawn_point_special_clears_the_contest_and_safari_flags() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:6270"] = [
		Gen2WorldScript.SPECIAL, Gen2WorldScriptRunner.SPECIAL_WARP_TO_SPAWN_POINT, 0,
		Gen2WorldScript.END,
	]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)
	data.world_map(1, 1).events["coord_events"][0]["script"] = 0x6270
	var world := Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6))
	var crystal: bool = Gen2WorldState.is_crystal_profile(world.data)
	var timer: int = Gen2WorldState.engine_flag(
		Gen2WorldState.ENGINE_BUG_CONTEST_TIMER, crystal
	)
	var safari: int = Gen2WorldState.engine_flag(
		Gen2WorldState.ENGINE_SAFARI_ZONE, crystal
	)
	world.state.set_engine_flag(timer)
	world.state.set_engine_flag(safari)
	var result: Array = world.dispatch_script_events()
	assert_eq(result[0]["status"], &"complete", JSON.stringify(result))
	assert_false(world.state.is_engine_flag_active(timer))
	assert_false(world.state.is_engine_flag_active(safari))


## `Script_warpmod` writes the three backup-warp bytes and returns, so the script
## carries on to whatever puts the player on the -1 warp that spends them. Both
## dept store elevators and the Fast Ship's cabin are entered that way.
func test_warpmod_records_the_backup_warp_and_the_script_runs_on() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:6280"] = [
		Gen2WorldScript.WARPMOD, 3, 1, 2,
		Gen2WorldScript.END,
	]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)
	data.world_map(1, 1).events["coord_events"][0]["script"] = 0x6280
	var world := Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6))
	var result: Array = world.dispatch_script_events()
	assert_eq(result[0]["status"], &"complete", JSON.stringify(result))
	assert_eq(world.backup_warp, {"warp": 3, "map_group": 1, "map_number": 2})


func test_map_decoration_specials_stamp_the_selected_room_blocks() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:6250"] = [
		Gen2WorldScript.SPECIAL, Gen2WorldScriptRunner.SPECIAL_TOGGLE_DECORATIONS_VISIBILITY, 0,
		Gen2WorldScript.ENDCALLBACK,
	]
	scripts["48:6260"] = [
		Gen2WorldScript.SPECIAL, Gen2WorldScriptRunner.SPECIAL_TOGGLE_MAPTILE_DECORATIONS, 0,
		Gen2WorldScript.ENDCALLBACK,
	]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)
	data.world_tileset(0).block_count = 0x26
	var map: Gen2WorldMap = data.world_map(1, 1)
	map.scripts["callbacks"] = [
		{"type": 5, "script": 0x6250},
		{"type": 1, "script": 0x6260},
	]
	var state := Gen2WorldState.new()
	state.set_maptile_decoration(&"bed", 0x02)
	state.set_maptile_decoration(&"poster", 0x10)
	var world := Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6), state)
	var result: Array = world.dispatch_map_entry()
	assert_eq(result.size(), 2, JSON.stringify(result))
	for callback_result: Dictionary in result:
		assert_eq(callback_result["status"], &"complete", JSON.stringify(result))
	assert_true(world.event_flag_active(Gen2WorldScriptRunner.EVENT_PLAYERS_HOUSE_2F_CONSOLE))
	assert_true(world.event_flag_active(Gen2WorldScriptRunner.EVENT_PLAYERS_HOUSE_2F_DOLL_1))
	assert_true(world.event_flag_active(Gen2WorldScriptRunner.EVENT_PLAYERS_HOUSE_2F_DOLL_2))
	assert_true(world.event_flag_active(Gen2WorldScriptRunner.EVENT_PLAYERS_HOUSE_2F_BIG_DOLL))
	assert_true(world.event_flag_active(Gen2WorldScriptRunner.EVENT_PLAYERS_ROOM_POSTER))
	assert_eq(world.block_at(0, 2), 0x1B)
	assert_eq(world.block_at(3, 0), 0x1F)
	assert_eq(
		_event_value(result[0]["events"], &"decoration_callback_applied", "kind"),
		&"toggle_decorations_visibility",
		JSON.stringify(result),
	)
	assert_eq(
		_event_value(result[1]["events"], &"decoration_callback_applied", "kind"),
		&"toggle_maptile_decorations",
		JSON.stringify(result),
	)


func test_crystal_verbosegiveitemvar_reads_kurts_quantity_without_staging_a_swarm() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:6270"] = [0x9F, 1, 0x16, Gen2WorldScript.END]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)
	var state := Gen2WorldState.new()
	var runner := Gen2WorldScriptRunner.begin(data, state, {
		"kind": &"test", "bank": 48, "script": 0x6270,
		"kurt_apricorn_quantity": 3,
	})
	var result: Dictionary = runner.advance()
	## `ScriptCall GiveItemScript`'s received line, not the swarm request a
	## misread of this opcode would stage.
	assert_eq(result["status"], &"waiting", JSON.stringify(result))
	assert_eq(StringName(result["event"]["type"]), &"text", JSON.stringify(result))
	assert_string_contains(String(result["event"]["text"]), data.item_name(1))

	var finished: Dictionary = _drain_receipt(runner, runner.advance(true))
	assert_eq(finished["status"], &"complete", JSON.stringify(finished))
	assert_eq(state.item_quantity(1), 3)
	assert_eq(state.swarm_map(), Vector2i(-1, -1))


## `.GetGrassmon` reads its rare slot out of the time-of-day row and then
## `pop hl` restores the pointer from before that offset, so the four common
## species it is weighed against are the morning ones whatever the hour.
func test_random_unseen_wild_mon_reads_rare_by_hour_and_common_by_morning() -> void:
	_write_service_cache()
	var species: Array = []
	for number: int in 40:
		species.append({"number": number + 1, "name": "MON%d" % (number + 1)})
	RomCache.write_json(RomCache.species_path(_directory), species)
	var phone: Dictionary = RomCache.read_json(RomCache.world_phone_path(_directory))
	phone["contacts"][0]["map_group"] = 1
	phone["contacts"][0]["map_number"] = 1
	RomCache.write_json(RomCache.world_phone_path(_directory), phone)
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:6250"] = [Gen2WorldScript.SPECIAL, 91, 0, Gen2WorldScript.END]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)

	## The night row's own rares, told about at 20:00 and never at 06:00.
	_write_grass_rows(25, 31)
	var data: GameData = GameData.open_directory(_directory)
	assert_between(_unseen_rare_species(data, 20, {}), 31, 33)
	assert_between(_unseen_rare_species(data, 6, {}), 25, 27)

	## The same call with the night row's rares set to the morning row's own
	## common species, which is the half the bug leaves standing.
	_write_grass_rows(25, 16)
	var common_at_night: GameData = GameData.open_directory(_directory)
	for _round: int in 12:
		assert_eq(_unseen_rare_species(common_at_night, 20, {}), 0)

	assert_eq(
		_unseen_rare_species(data, 6, {"seen_species": {25: true, 26: true, 27: true}}),
		0, "CheckSeenMon refuses a species the player has met"
	)


## One grass record for map 1:1 whose morning row's rare slots start at
## [param morning_rare] and whose night row's start at [param night_rare]. Slots
## 1 to 4 are species 16 to 19 in both, which is what a rare one is weighed
## against.
func _write_grass_rows(morning_rare: int, night_rare: int) -> void:
	var rows: Array = []
	for rare: int in [morning_rare, morning_rare, night_rare]:
		var row: Array = []
		for index: int in Gen2Layout.WILD_GRASS_SLOT_COUNT:
			row.append({
				"level": 5, "species": (16 + index) if index < 4 else rare + index - 4,
			})
		rows.append(row)
	RomCache.write_json(RomCache.world_encounters_path(_directory), {
		"grass": {"1:1": {
			"map": "1:1", "rates": [255, 255, 255], "slots": rows,
		}},
		"water": {}, "fishing": {"groups": [], "time_groups": []},
	})


## `special RandomUnseenWildMon` on the phone at [param hour], as the species it
## reported, or 0 when it had nothing to tell the player about.
func _unseen_rare_species(data: GameData, hour: int, state: Dictionary) -> int:
	var runner := Gen2WorldScriptRunner.begin(data, Gen2WorldState.from_dict(state), {
		"kind": &"phone", "bank": 48, "script": 0x6250,
		"phone": {"caller_id": 0},
		"clock": {"day": 0, "hour": hour, "minute": 0},
	})
	var result: Dictionary = runner.advance()
	assert_eq(result["status"], &"complete", JSON.stringify(result))
	if not _event_value(result["events"], &"phone_special_requested", "internal_text"):
		return 0
	return int(_event_value(result["events"], &"phone_special_requested", "species"))


func test_script_text_expands_a_source_string_buffer() -> void:
	_write_service_cache()
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:6240"] = [
		Gen2WorldScript.GETITEMNAME, 8, 0,
		Gen2WorldScript.WRITETEXT, 0, 0x70,
		Gen2WorldScript.END,
	]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	RomCache.write_json(RomCache.world_text_path(_directory), {
		## `text_buffer 0` is a text command, so the literal before it is closed
		## with `@` the way every `text_ram` in the pins is; without that
		## `PlaceString` reads $14 as a character.
		"48:7000": [
			Gen2WorldScript.TEXT_START, Gen2TextStream.TX_END,
			0x14, 0, Gen2TextStream.TX_END,
		],
	})
	var data: GameData = GameData.open_directory(_directory)
	data.world_map(1, 1).events["coord_events"][0]["script"] = 0x6240
	var world := Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6))
	var waiting: Array = world.dispatch_script_events()
	assert_eq(waiting[0]["status"], &"waiting")
	assert_eq(world.pending_script_input()["text"], "ITEM7")


func test_world_host_resolves_contextual_warp_and_item_sounds() -> void:
	_write_service_cache()
	RomCache.write_json(RomCache.world_scripts_path(_directory), {
		"48:6140": [0x87, 0x91],
		"48:6150": [0x1F, 7, 1, 0x88, 0x91],
	})
	var data: GameData = GameData.open_directory(_directory)
	var scripts: Array = [0x6140, 0x6150]
	var expected_sfx: Array = [0x23, 0x9B]
	for index: int in scripts.size():
		data.world_map(1, 1).events["coord_events"][0]["script"] = scripts[index]
		var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6))
		var waiting: Array = world.dispatch_script_events()
		assert_eq(waiting[0]["status"], &"waiting")
		var complete: Dictionary = Gen2WorldHost.complete_runtime_request(world, {})
		assert_true(complete["ok"])
		assert_eq(complete["data"]["audio"]["index"], expected_sfx[index])


func test_collision_codes_keep_the_cartridge_permission_categories() -> void:
	assert_eq(Gen2WorldCollision.PERMISSIONS.size(), 256)
	assert_eq(Gen2WorldCollision.permission_for(0x00), Gen2WorldCollision.LAND_TILE)
	assert_eq(Gen2WorldCollision.permission_for(0x70), Gen2WorldCollision.LAND_TILE)
	assert_eq(Gen2WorldCollision.permission_for(0x20), Gen2WorldCollision.WATER_TILE)
	assert_eq(Gen2WorldCollision.permission_for(0x07), Gen2WorldCollision.WALL_TILE)
	assert_eq(Gen2WorldCollision.permission_for(0x90), Gen2WorldCollision.WALL_TILE)
	assert_eq(Gen2WorldCollision.permission_for(-1), Gen2WorldCollision.WALL_TILE)
	assert_eq(Gen2WorldCollision.permission_for(0x100), Gen2WorldCollision.WALL_TILE)

	for code: int in range(0x30, 0x40):
		assert_eq(
			Gen2WorldCollision.permission_for(code), Gen2WorldCollision.WATER_TILE,
			"$%02X is water" % code
		)
	for code: int in range(0xC0, 0xD0):
		assert_eq(
			Gen2WorldCollision.permission_for(code), Gen2WorldCollision.WATER_TILE,
			"$%02X is water" % code
		)

	# Both headbutt trees and both cut trees block, and the source marks all four
	# as tiles the player can face and press A on.
	for code: int in [0x12, 0x15, 0x1A, 0x1D]:
		assert_eq(
			Gen2WorldCollision.permission_for(code), Gen2WorldCollision.WALL_TILE,
			"$%02X blocks" % code
		)
		assert_true(Gen2WorldCollision.talks(code), "$%02X talks" % code)
	assert_false(Gen2WorldCollision.talks(0x07))

	# Whirlpools and buoys float and talk at once, which is why the TALK bit is
	# masked off rather than compared as part of the permission.
	for code: int in [0x22, 0x24, 0x2A, 0x2C]:
		assert_eq(
			Gen2WorldCollision.permission_for(code), Gen2WorldCollision.WATER_TILE,
			"$%02X is water" % code
		)
		assert_true(Gen2WorldCollision.talks(code), "$%02X talks" % code)


func test_api_resolves_map_and_clamps_start_cell() -> void:
	var world: Gen2WorldAPI = _world(Vector2i(100, -2))
	assert_not_null(world)
	assert_eq(world.map_id(), Vector2i(1, 1))
	assert_eq(world.map_size_cells(), Vector2i(16, 12))
	assert_eq(world.player_cell, Vector2i(15, 0))


func test_expanded_tiles_follow_block_and_metatile_order() -> void:
	var world: Gen2WorldAPI = _world()
	assert_eq(world.tile_index_at(0, 0), 0)
	assert_eq(world.tile_index_at(3, 3), 15)
	assert_eq(world.tile_index_at(4, 0), 16)
	assert_eq(world.tile_index_at(7, 3), 31)
	assert_eq(world.tile_index_at(-1, 0), -1)
	assert_eq(world.tile_index_at(32, 0), -1)


func test_visible_page_is_twenty_by_eighteen_tiles_and_centers_player() -> void:
	var world: Gen2WorldAPI = _world()
	assert_eq(world.visible_origin_cell(), Vector2i(4, 2))
	assert_eq(world.visible_subcell_offset_cells(), Vector2i.ZERO)
	assert_eq(world.visible_screen_origin_cell(), Vector2i(4, 2))
	assert_eq(world.player_view_cell(), Vector2i(4, 4))
	assert_eq(world.player_pixel_position(), Vector2i(64, 64))

	var page: PackedInt32Array = world.visible_tile_indices()
	assert_eq(page.size(), 20 * 18)
	assert_eq(page[0], world.tile_index_at(8, 4))
	assert_eq(page[19], world.tile_index_at(27, 4))

	# GetMapScreenCoords clamps nothing, so the player stays centred at a corner
	# and the page runs off the map into border block.
	var top_left: Gen2WorldAPI = _world(Vector2i.ZERO)
	assert_eq(top_left.visible_origin_cell(), Vector2i(-4, -4))
	var bottom_right: Gen2WorldAPI = _world(Vector2i(15, 11))
	assert_eq(bottom_right.visible_origin_cell(), Vector2i(10, 6))
	assert_eq(bottom_right.visible_subcell_offset_cells(), Vector2i.ONE)
	assert_eq(bottom_right.visible_screen_origin_cell(), Vector2i(11, 7))


func test_movement_uses_raw_collision_codes_without_mutating_them() -> void:
	var world: Gen2WorldAPI = _world()
	assert_eq(world.collision_code_at(Vector2i(9, 6)), 0x07)
	assert_false(world.can_walk_to(Vector2i(9, 6)))
	assert_false(world.move(Vector2i.RIGHT))
	assert_eq(world.player_cell, Vector2i(8, 6))

	assert_eq(world.collision_code_at(Vector2i(8, 7)), 0x29)
	assert_false(world.can_walk_to(Vector2i(8, 7)))
	assert_false(world.move(Vector2i.DOWN))

	assert_true(world.move(Vector2i.LEFT))
	assert_eq(world.player_cell, Vector2i(7, 6))


func test_player_walks_onto_a_ledge_cell_as_ordinary_land() -> void:
	# Hop codes are LAND_TILE, so entering one is an ordinary step, not a hop.
	var world: Gen2WorldAPI = _world(Vector2i(3, 1))
	var result: Dictionary = world.move_result(Vector2i.DOWN)
	assert_true(result["ok"])
	assert_eq(result["kind"], &"move")
	assert_eq(world.player_cell, Vector2i(3, 2))


func test_ledge_hop_crosses_two_cells_after_an_ordinary_step_is_blocked() -> void:
	var world: Gen2WorldAPI = _world(Vector2i(3, 2))
	assert_false(world.can_walk_to(Vector2i(3, 3)))
	var result: Dictionary = world.move_result(Vector2i.DOWN)
	assert_true(result["ok"], JSON.stringify(result))
	assert_eq(result["kind"], &"ledge_hop")
	assert_eq(result["from_cell"], Vector2i(3, 2))
	assert_eq(result["to_cell"], Vector2i(3, 4))
	assert_eq(world.player_cell, Vector2i(3, 4))
	assert_eq(world.player_facing, Gen2WorldSprite.FACING_DOWN)

	# The presentation offset starts two cells behind and eases to zero over
	# STEP_PASSES_HOP frames, the same generic step system a one-cell walk
	# uses with a magnitude-2 direction.
	assert_true(world.player_step_in_progress())
	assert_eq(world.player_step_offset_cells(), Vector2(0, -2))
	_finish_player_step(world)
	assert_false(world.player_step_in_progress())
	assert_eq(world.player_step_offset_cells(), Vector2.ZERO)


## `UpdateJumpPosition`'s own `.y_offsets`, spent one entry per frame of the
## hop: the sprite rises to twelve pixels above its cell and is back on it two
## frames before the step ends. An ordinary walk has no arc at all.
func test_a_ledge_hop_lifts_the_sprite_and_an_ordinary_step_does_not() -> void:
	var world: Gen2WorldAPI = _world(Vector2i(3, 2))
	assert_eq(world.player_jump_offset(), 0, "standing still is on the ground")
	assert_eq(world.move_result(Vector2i.DOWN)["kind"], &"ledge_hop")
	var arc: Array = []
	for _frame: int in Gen2WorldAPI.STEP_PASSES_HOP:
		arc.append(world.player_jump_offset())
		world.advance_player_step_pass()
	assert_eq(arc, Gen2WorldAPI.JUMP_OFFSETS)
	assert_eq(world.player_jump_offset(), 0, "and the arc ends with the step")

	## The mod-facing spelling of the same arc: world pixels, positive upward.
	var lifted: Gen2WorldAPI = _world(Vector2i(3, 2))
	assert_eq(lifted.player_height_offset_pixels(), 0.0, "at rest")
	assert_eq(lifted.move_result(Vector2i.DOWN)["kind"], &"ledge_hop")
	var cell: Vector2i = lifted.player_cell
	var highest: float = 0.0
	for _frame: int in Gen2WorldAPI.STEP_PASSES_HOP:
		highest = maxf(highest, lifted.player_height_offset_pixels())
		assert_eq(lifted.player_cell, cell, "the cell is the landing cell throughout")
		lifted.advance_player_step_pass()
	assert_eq(highest, 12.0, "the top of .y_offsets, above the ground")
	assert_eq(lifted.player_height_offset_pixels(), 0.0, "and back down on landing")

	## Every reader since SMOOTH SCROLL holds a progress rather than a
	## spent-and-total pair, and the two spellings have to answer the same entry
	## at every duration the source hops at.
	for total: int in [Gen2WorldAPI.STEP_PASSES_HOP, 8, 12, 16, 32]:
		for spent: int in total + 1:
			assert_eq(
				Gen2WorldAPI.jump_offset_at(spent, total),
				Gen2WorldAPI.jump_offset_for(float(spent) / float(total)),
				"%d of %d" % [spent, total]
			)
	assert_eq(Gen2WorldAPI.jump_offset_at(1, 0), 0, "a hop of no passes is flat")
	assert_eq(Gen2WorldAPI.jump_offset_for(-1.0), Gen2WorldAPI.JUMP_OFFSETS[0])
	assert_eq(Gen2WorldAPI.jump_offset_for(2.0), Gen2WorldAPI.JUMP_OFFSETS[-1])

	var walker: Gen2WorldAPI = _world(Vector2i(5, 11))
	assert_true(bool(walker.move_result(Vector2i.UP).get("ok", false)))
	assert_eq(walker.player_jump_offset(), 0)

	## StepFunction_PlayerJump is the only step type that runs
	## UpdateJumpPosition, so the step after the hop is on the ground for the
	## whole of it however the hop left the flag.
	assert_true(bool(world.move_result(Vector2i.DOWN).get("ok", false)), "a walk off the ledge")
	for _frame: int in Gen2WorldAPI.STEP_PASSES_WALK:
		assert_eq(world.player_jump_offset(), 0, "the walk after a hop has no arc")
		world.advance_player_step_pass()


func test_ledge_hop_refuses_a_direction_the_code_does_not_allow() -> void:
	var world: Gen2WorldAPI = _world(Vector2i(3, 2))
	assert_false(world.can_walk_to(Vector2i(2, 2)))
	var result: Dictionary = world.move_result(Vector2i.LEFT)
	assert_false(result["ok"])
	assert_eq(result["reason"], &"blocked")
	assert_eq(world.player_cell, Vector2i(3, 2))


func test_diagonal_ledge_hop_allows_both_of_its_directions() -> void:
	var right_world: Gen2WorldAPI = _world(Vector2i(5, 2))
	var right_result: Dictionary = right_world.move_result(Vector2i.RIGHT)
	assert_true(right_result["ok"], JSON.stringify(right_result))
	assert_eq(right_result["kind"], &"ledge_hop")
	assert_eq(right_world.player_cell, Vector2i(7, 2))

	var down_world: Gen2WorldAPI = _world(Vector2i(5, 2))
	var down_result: Dictionary = down_world.move_result(Vector2i.DOWN)
	assert_true(down_result["ok"], JSON.stringify(down_result))
	assert_eq(down_result["kind"], &"ledge_hop")
	assert_eq(down_world.player_cell, Vector2i(5, 4))


func test_ledge_hop_refuses_a_landing_cell_outside_the_map() -> void:
	var world: Gen2WorldAPI = _world(Vector2i(14, 2))
	assert_false(world.can_walk_to(Vector2i(15, 2)))
	var result: Dictionary = world.move_result(Vector2i.RIGHT)
	assert_false(result["ok"])
	assert_eq(result["reason"], &"blocked")
	assert_eq(world.player_cell, Vector2i(14, 2))


func test_ledge_hop_never_fires_while_surfing() -> void:
	var world: Gen2WorldAPI = _world(Vector2i(3, 2))
	world.set_movement_mode(Gen2WorldAPI.MOVEMENT_SURF)
	var result: Dictionary = world.move_result(Vector2i.DOWN)
	assert_false(result["ok"])
	assert_eq(result["reason"], &"blocked")
	assert_eq(world.player_cell, Vector2i(3, 2))


## Puts one SPRITEMOVEDATA_STRENGTH_BOULDER on [param at] and reloads, so the
## shared fixture's own object list is untouched by every other test here.
## ReadObjectEvents rebuilds from map data on a reload, which is what makes this
## the same path a real map load takes.
func _boulder_world(
	start: Vector2i, at: Vector2i, strength: bool = true, surfing: bool = false
) -> Gen2WorldAPI:
	var world: Gen2WorldAPI = _world(start)
	if strength:
		world.state.set_engine_flag(Gen2WorldState.strength_active_flag(
			Gen2WorldState.is_crystal_profile(world.data)
		))
	world.current_map.events["objects"].append({
		"sprite": 1, "x": at.x, "y": at.y,
		"movement": Gen2WorldObject.MOVEMENT_STRENGTH_BOULDER, "event_flag": 0xFFFF,
	})
	if surfing:
		world.set_movement_mode(Gen2WorldAPI.MOVEMENT_SURF)
	world.reload_current_map()
	return world


func _boulder_at(world: Gen2WorldAPI, cell: Vector2i) -> Gen2WorldObject:
	return world.object_at(cell)


## Column x=11 is open land from y=0 to the map's south edge, so a push there
## meets nothing but the rule under test.
const BOULDER_STAND: Vector2i = Vector2i(11, 4)
const BOULDER_CELL: Vector2i = Vector2i(11, 5)
const BOULDER_LANDING: Vector2i = Vector2i(11, 6)


## .CheckNPC's own comment: a movable boulder is treated the same as an NPC in
## front, so both bump. The boulder advances a cell, the player does not, and the
## step still reports blocked.
func test_strength_push_moves_the_boulder_and_bumps_the_player() -> void:
	var world: Gen2WorldAPI = _boulder_world(BOULDER_STAND, BOULDER_CELL)
	var boulder: Gen2WorldObject = _boulder_at(world, BOULDER_CELL)
	assert_not_null(boulder)

	var result: Dictionary = world.move_result(Vector2i.DOWN)
	assert_false(result["ok"], JSON.stringify(result))
	assert_eq(result["reason"], &"blocked")
	assert_eq(world.player_cell, BOULDER_STAND)
	assert_true(result.has("boulder_pushed"), JSON.stringify(result))
	assert_eq(result["boulder_pushed"]["from_cell"], BOULDER_CELL)
	assert_eq(result["boulder_pushed"]["to_cell"], BOULDER_LANDING)
	assert_eq(boulder.cell, BOULDER_LANDING)
	assert_null(_boulder_at(world, BOULDER_CELL))


## MovementFunction_Strength calls InitStep with `direction | 0`, the slow
## StepVectors row: 16 frames. The cell commits when the step starts, so only the
## drawn offset trails, and the boulder never rolls a wait afterwards because
## StepFunction_StrengthBoulder just stands it back up.
func test_strength_push_slides_the_boulder_over_the_slow_step_duration() -> void:
	var world: Gen2WorldAPI = _boulder_world(BOULDER_STAND, BOULDER_CELL)
	world.move_result(Vector2i.DOWN)
	var boulder: Gen2WorldObject = _boulder_at(world, BOULDER_LANDING)
	assert_not_null(boulder)
	assert_true(boulder.is_stepping())
	assert_eq(boulder.step_passes_total, Gen2WorldAPI.STEP_PASSES_BOULDER_PUSH)

	var random := RandomNumberGenerator.new()
	random.seed = 7
	for _frame: int in Gen2WorldAPI.STEP_PASSES_BOULDER_PUSH:
		world.advance_object_steps_pass(random)
	assert_false(boulder.is_stepping())
	assert_false(boulder.is_idle())
	assert_eq(boulder.cell, BOULDER_LANDING)


## The flag is the first thing .CheckStrengthBoulder tests, so without it the
## boulder is an ordinary blocking object.
func test_strength_push_refuses_without_the_active_flag() -> void:
	var world: Gen2WorldAPI = _boulder_world(BOULDER_STAND, BOULDER_CELL, false)
	var result: Dictionary = world.move_result(Vector2i.DOWN)
	assert_false(result["ok"])
	assert_eq(result["reason"], &"blocked")
	assert_false(result.has("boulder_pushed"))
	assert_eq(_boulder_at(world, BOULDER_CELL).cell, BOULDER_CELL)


## CanObjectMoveInDirection: WillObjectBumpIntoWater refuses a landing cell that
## is not LAND_TILE, and WillObjectBumpIntoSomeoneElse refuses an occupied one.
func test_strength_push_refuses_a_landing_cell_the_boulder_cannot_take() -> void:
	# (2,2) is a wall directly above the boulder at (2,3).
	var walled: Gen2WorldAPI = _boulder_world(Vector2i(2, 4), Vector2i(2, 3))
	var into_wall: Dictionary = walled.move_result(Vector2i.UP)
	assert_false(into_wall.has("boulder_pushed"), JSON.stringify(into_wall))
	assert_eq(_boulder_at(walled, Vector2i(2, 3)).cell, Vector2i(2, 3))

	# The shared fixture's own object stands at (5,6), so a boulder at (5,5)
	# pushed DOWN has nowhere to land.
	var occupied: Gen2WorldAPI = _boulder_world(Vector2i(5, 4), Vector2i(5, 5))
	assert_not_null(occupied.object_at(Vector2i(5, 6)))
	var into_object: Dictionary = occupied.move_result(Vector2i.DOWN)
	assert_false(into_object.has("boulder_pushed"), JSON.stringify(into_object))
	assert_eq(_boulder_at(occupied, Vector2i(5, 5)).cell, Vector2i(5, 5))


## .CheckLandPerms runs before .CheckNPC, so a boulder standing where the player
## could not walk anyway is never even considered: the leave rule on the player's
## own COLL_RIGHT_WALL cell refuses first.
func test_strength_push_refuses_when_the_step_itself_is_walled_off() -> void:
	var world: Gen2WorldAPI = _boulder_world(Vector2i(2, 8), Vector2i(3, 8))
	var result: Dictionary = world.move_result(Vector2i.RIGHT)
	assert_false(result["ok"])
	assert_false(result.has("boulder_pushed"), JSON.stringify(result))
	assert_eq(_boulder_at(world, Vector2i(3, 8)).cell, Vector2i(3, 8))


## MovementFunction_Strength .on_pit stops a boulder for good before it ever
## reads BOULDER_MOVING. Blackthorn Gym 2F is the only map that reaches it. The
## pit is LAND_TILE, so nothing else here would have refused.
func test_strength_push_refuses_a_boulder_standing_on_a_pit() -> void:
	var world: Gen2WorldAPI = _boulder_world(Vector2i(6, 5), Vector2i(6, 6))
	assert_true(Gen2WorldCollision.is_pit_tile(world.collision_code_at(Vector2i(6, 6))))
	var result: Dictionary = world.move_result(Vector2i.DOWN)
	assert_false(result.has("boulder_pushed"), JSON.stringify(result))
	assert_eq(_boulder_at(world, Vector2i(6, 6)).cell, Vector2i(6, 6))


## The fixture's warp at (6,6) is on COLL_PIT, which is exactly what a stone
## table needs: HandleStoneQueue wants a boulder standing on a pit that is also
## a warp event. Writes the queue the way a MAPCALLBACK_CMDQUEUE would, then
## pushes a boulder onto it from the north.
func _stone_table_world(rows: Array, boulder_at: Vector2i = Vector2i(6, 5)) -> Gen2WorldAPI:
	RomCache.write_json(RomCache.world_command_queues_path(_directory), {
		"48:6200": {
			"bank": 48, "address": 0x6200,
			"type": Gen2WorldScript.CMDQUEUE_STONETABLE,
			"data_address": 0x6205, "rows": rows,
		},
	})
	RomCache.write_json(RomCache.world_scripts_path(_directory), {
		"48:6210": [Gen2WorldScript.SETEVENT, 24, 0, Gen2WorldScript.END],
	})
	var world: Gen2WorldAPI = _boulder_world(boulder_at + Vector2i.UP, boulder_at)
	world.apply_command_queue_write(48, 0x6200)
	return world


## The warp at (6,6) is the map's first, so HandleStoneQueue's one-based count
## makes it warp 1. The boulder appended by _boulder_world() is the second
## object, so its object_const_def id is 3.
const STONE_WARP: int = 1
const STONE_OBJECT: int = 3
const STONE_SCRIPT: int = 0x6210


## CmdQueue_StoneTable then HandleStoneQueue, all five tests passing at once: a
## Strength boulder, standing, on a pit, on a warp, named by a written row. The
## push itself queues nothing: the boulder is not STANDING until its slide ends.
func test_a_boulder_that_comes_to_rest_on_a_stone_table_warp_runs_its_fall_script() -> void:
	var world: Gen2WorldAPI = _stone_table_world([
		{"warp": STONE_WARP, "object": STONE_OBJECT, "script": STONE_SCRIPT},
	])
	var result: Dictionary = world.move_result(Vector2i.DOWN)

	assert_true(result.has("boulder_pushed"), JSON.stringify(result))
	assert_eq(result["boulder_pushed"]["to_cell"], Vector2i(6, 6))
	assert_false(world.script_busy(), "a queued script would hold the map through the slide")
	assert_eq(world.run_command_queues(), [])
	_settle_boulder(world)
	var fell: Array = world.run_command_queues()
	assert_eq(fell.size(), 1)
	assert_eq(fell[0]["status"], &"complete")
	assert_true(world.event_flag_active(24))


func _settle_boulder(world: Gen2WorldAPI) -> void:
	var random := RandomNumberGenerator.new()
	for _step: int in Gen2WorldAPI.STEP_PASSES_BOULDER_PUSH:
		world.advance_object_steps_pass(random)


## The warp id is matched, not merely the fact of a warp: a row naming a
## different one leaves the push an ordinary push.
func test_a_stone_table_row_for_another_warp_does_not_fire() -> void:
	var world: Gen2WorldAPI = _stone_table_world([
		{"warp": STONE_WARP + 1, "object": STONE_OBJECT, "script": STONE_SCRIPT},
	])
	assert_true(world.move_result(Vector2i.DOWN).has("boulder_pushed"))
	_settle_boulder(world)
	assert_eq(world.run_command_queues(), [])


## And so is the object id, which is an object_const_def constant and so two
## more than the map's own index.
func test_a_stone_table_row_for_another_boulder_does_not_fire() -> void:
	var world: Gen2WorldAPI = _stone_table_world([
		{"warp": STONE_WARP, "object": STONE_OBJECT + 1, "script": STONE_SCRIPT},
	])
	assert_true(world.move_result(Vector2i.DOWN).has("boulder_pushed"))
	_settle_boulder(world)
	assert_eq(world.run_command_queues(), [])


## A boulder pushed onto ordinary floor is not on a warp at all, so the queue
## never answers however many rows it holds.
func test_a_boulder_pushed_onto_open_floor_fires_no_stone_table() -> void:
	var world: Gen2WorldAPI = _stone_table_world([
		{"warp": STONE_WARP, "object": STONE_OBJECT, "script": STONE_SCRIPT},
	], BOULDER_CELL)
	assert_true(world.move_result(Vector2i.DOWN).has("boulder_pushed"))
	_settle_boulder(world)
	assert_eq(world.run_command_queues(), [])


## HandleNewMap falls into HandleContinueMap, whose ClearCmdQueue empties the
## queue on every map load; MapSetupScript_ReloadMap reaches neither.
func test_a_written_command_queue_dies_with_the_map_but_not_with_a_reload() -> void:
	var world: Gen2WorldAPI = _stone_table_world([
		{"warp": STONE_WARP, "object": STONE_OBJECT, "script": STONE_SCRIPT},
	])
	assert_eq(world.command_queues().size(), 1)
	world.reload_current_map()
	assert_eq(world.command_queues().size(), 1)
	world.player_cell = Vector2i(6, 6)
	assert_true(bool(world.try_warp().get("ok", false)))
	assert_true(world.command_queues().is_empty())


## WriteCmdQueue fills the lowest free entry of four and drops the fifth write;
## DelCmdQueue matches on the type byte and frees the slot for a later write.
func test_the_command_queue_holds_four_entries_and_deletes_by_type() -> void:
	var world: Gen2WorldAPI = _stone_table_world([
		{"warp": STONE_WARP, "object": STONE_OBJECT, "script": STONE_SCRIPT},
	])
	for _extra: int in 4:
		world.apply_command_queue_write(48, 0x6200)
	assert_eq(world.command_queues().size(), Gen2WorldScript.CMDQUEUE_CAPACITY)
	for slot_type: int in world.command_queue_types():
		assert_eq(slot_type, Gen2WorldScript.CMDQUEUE_STONETABLE)
	var deleted: Dictionary = world.apply_command_queue_delete(
		Gen2WorldScript.CMDQUEUE_STONETABLE
	)
	assert_false(deleted.has("removed"), JSON.stringify(deleted))
	assert_eq(world.command_queues().size(), Gen2WorldScript.CMDQUEUE_CAPACITY - 1)
	var missing: Dictionary = world.apply_command_queue_delete(
		Gen2WorldScript.CMDQUEUE_STONETABLE + 1
	)
	assert_false(bool(missing["removed"]), JSON.stringify(missing))
	# The freed slot is the one the next write takes, which is why the delete is
	# by slot rather than by a handle.
	world.apply_command_queue_write(48, 0x6200)
	assert_eq(world.command_queues().size(), Gen2WorldScript.CMDQUEUE_CAPACITY)


## `Script_delcmdqueue`'s operand is a type byte and its `ret c` runs on the found
## path, so a delete that hits leaves wScriptVar FALSE and one that misses sets
## it TRUE. The script here sets event 24 only on the found path.
func test_delcmdqueue_matches_a_type_and_answers_false_when_it_deletes() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:6270"] = [
		0x7E, Gen2WorldScript.CMDQUEUE_STONETABLE,
		Gen2WorldScript.IFTRUE, 0x79, 0x62,
		Gen2WorldScript.SETEVENT, 24, 0,
		Gen2WorldScript.END,
	]
	scripts["48:6279"] = [Gen2WorldScript.END]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)
	for types: Array in [[Gen2WorldScript.CMDQUEUE_STONETABLE, 0, 0, 0], [1, 1, 1, 1]]:
		var state := Gen2WorldState.new()
		var runner := Gen2WorldScriptRunner.begin(data, state, {
			"kind": &"test", "bank": 48, "script": 0x6270,
		})
		runner.cmd_queue_types.assign(types)
		var result: Dictionary = runner.advance()
		assert_eq(result["status"], &"complete", JSON.stringify(result))
		var hit: bool = int(types[0]) == Gen2WorldScript.CMDQUEUE_STONETABLE
		assert_eq(state.is_event_flag_active(24), hit, JSON.stringify(result))


## HandleStoneQueue reads the queue that was written, so a map whose callback
## never ran has none and nothing falls.
func test_no_stone_table_fires_without_a_written_queue() -> void:
	var world: Gen2WorldAPI = _boulder_world(Vector2i(6, 4), Vector2i(6, 5))
	assert_true(world.command_queues().is_empty())
	assert_true(world.move_result(Vector2i.DOWN).has("boulder_pushed"))
	_settle_boulder(world)
	assert_eq(world.run_command_queues(), [])


## The one-based index .check_on_warp counts, and zero for a cell with no warp.
func test_warp_index_is_one_based_and_zero_off_a_warp() -> void:
	var world: Gen2WorldAPI = _world(Vector2i(7, 6))
	assert_eq(world.warp_index_at(Vector2i(6, 6)), 1)
	assert_eq(world.warp_index_at(Vector2i(7, 6)), 0)


## A boulder already sliding is not STANDING, which is .CheckStrengthBoulder's
## second test, so a second press does not chain it another cell. Nor does it
## walk the player in behind it: `IsNPCAtCoord` still finds the boulder on the
## cell it is leaving until the slide ends.
func test_a_sliding_boulder_is_neither_pushed_again_nor_walked_into() -> void:
	var world: Gen2WorldAPI = _boulder_world(BOULDER_STAND, BOULDER_CELL)
	assert_true(world.move_result(Vector2i.DOWN).has("boulder_pushed"))
	var again: Dictionary = world.move_result(Vector2i.DOWN)
	assert_false(again.has("boulder_pushed"), JSON.stringify(again))
	assert_false(bool(again["ok"]), JSON.stringify(again))
	assert_eq(world.player_cell, BOULDER_STAND)
	assert_eq(_boulder_at(world, BOULDER_LANDING).cell, BOULDER_LANDING)
	_settle_boulder(world)
	assert_true(bool(world.move_result(Vector2i.DOWN)["ok"]))
	assert_eq(world.player_cell, BOULDER_CELL)


## .TrySurf calls the same .CheckNPC and .CheckStrengthBoulder checks no player
## state, so a surfing player stepping onto a land cell pushes the boulder on it.
func test_strength_push_works_while_surfing_onto_land() -> void:
	# (4,8) is COLL_RIGHT_BUOY, water permission, with land below at (4,9).
	var world: Gen2WorldAPI = _boulder_world(
		Vector2i(4, 8), Vector2i(4, 9), true, true
	)
	var result: Dictionary = world.move_result(Vector2i.DOWN)
	assert_true(result.has("boulder_pushed"), JSON.stringify(result))
	assert_eq(_boulder_at(world, Vector2i(4, 10)).cell, Vector2i(4, 10))


func test_side_wall_blocks_leaving_the_standing_tile_only_in_its_own_direction() -> void:
	# (2,8) is COLL_RIGHT_WALL, land permission on every side.
	var world: Gen2WorldAPI = _world(Vector2i(2, 8))
	var right: Dictionary = world.move_result(Vector2i.RIGHT)
	assert_false(right["ok"], JSON.stringify(right))
	assert_eq(right["reason"], &"blocked")
	assert_eq(world.player_cell, Vector2i(2, 8))

	assert_true(world.move_result(Vector2i.UP)["ok"])
	assert_eq(world.player_cell, Vector2i(2, 7))


func test_side_wall_does_not_block_entering_from_the_far_side() -> void:
	# COLL_RIGHT_WALL only walls its own right edge; entering it from the
	# west is an ordinary step, matching the mansion-roof railing you can
	# walk up to but not cross.
	var world: Gen2WorldAPI = _world(Vector2i(1, 8))
	var result: Dictionary = world.move_result(Vector2i.RIGHT)
	assert_true(result["ok"], JSON.stringify(result))
	assert_eq(world.player_cell, Vector2i(2, 8))


func test_side_wall_pair_blocks_crossing_from_either_side() -> void:
	# COLL_RIGHT_WALL at (2,8) and COLL_LEFT_WALL at (3,8) form a fence
	# neither tile can cross into the other, though both are LAND_TILE.
	var from_right_wall: Gen2WorldAPI = _world(Vector2i(2, 8))
	var blocked_right: Dictionary = from_right_wall.move_result(Vector2i.RIGHT)
	assert_false(blocked_right["ok"])
	assert_eq(blocked_right["reason"], &"blocked")

	var from_left_wall: Gen2WorldAPI = _world(Vector2i(3, 8))
	var blocked_left: Dictionary = from_left_wall.move_result(Vector2i.LEFT)
	assert_false(blocked_left["ok"])
	assert_eq(blocked_left["reason"], &"blocked")


func test_side_wall_blocks_surfing_the_same_way_as_walking() -> void:
	# COLL_RIGHT_BUOY at (4,8) and COLL_LEFT_BUOY at (5,8) are WATER_TILE
	# permission, gated by the same wTilePermissions AND as land.
	var world: Gen2WorldAPI = _world(Vector2i(4, 8))
	world.set_movement_mode(Gen2WorldAPI.MOVEMENT_SURF)
	assert_eq(world.collision_permission_at(Vector2i(4, 8)), Gen2WorldCollision.WATER_TILE)
	var result: Dictionary = world.move_result(Vector2i.RIGHT)
	assert_false(result["ok"], JSON.stringify(result))
	assert_eq(result["reason"], &"blocked")
	assert_eq(world.player_cell, Vector2i(4, 8))


func test_can_walk_to_with_no_direction_ignores_side_walls() -> void:
	# The position-only form (Vector2i.ZERO) keeps answering the destination's
	# plain permission, matching every existing tool and test call site that
	# does not go through move_result().
	var world: Gen2WorldAPI = _world(Vector2i(2, 8))
	assert_true(world.can_walk_to(Vector2i(3, 8)))
	assert_true(world.can_walk_to(Vector2i(2, 8), Vector2i.ZERO))


func test_up_wall_blocks_stepping_off_the_edge_but_not_climbing_it() -> void:
	# (2,10) is COLL_UP_WALL: matches every real $b2 cell in the pinned
	# caches, which blocks entering from above (walking off a cliff) while
	# leaving the approach from below (climbing it) open, since the enter
	# rule for COLL_UP_WALL only feeds the DOWN handler.
	var from_above: Gen2WorldAPI = _world(Vector2i(2, 9))
	var stepped_off: Dictionary = from_above.move_result(Vector2i.DOWN)
	assert_false(stepped_off["ok"], JSON.stringify(stepped_off))
	assert_eq(stepped_off["reason"], &"blocked")

	var from_below: Gen2WorldAPI = _world(Vector2i(2, 11))
	var climbed: Dictionary = from_below.move_result(Vector2i.UP)
	assert_true(climbed["ok"], JSON.stringify(climbed))
	assert_eq(from_below.player_cell, Vector2i(2, 10))


func test_side_wall_enter_rule_blocks_crystal_from_the_isolated_wall() -> void:
	# (7,8) is a lone COLL_LEFT_WALL with open land to its west at (6,8), so
	# only the enter rule can be responsible for any block here.
	var world: Gen2WorldAPI = _world(Vector2i(6, 8))
	var result: Dictionary = world.move_result(Vector2i.RIGHT)
	assert_false(result["ok"], JSON.stringify(result))
	assert_eq(result["reason"], &"blocked")


func test_side_wall_gold_profile_enter_rule_only_blocks_down() -> void:
	# pokegold's .ok_right sets bit RIGHT, numerically FACE_DOWN rather than
	# FACE_RIGHT (wFacingDirection and wWalkingDirection use transposed bit
	# layouts), so the same isolated COLL_LEFT_WALL that blocks Crystal above
	# does not block Gold/Silver: the bit it sets is irrelevant to a RIGHT
	# move. No shipped Gold/Silver map has a code that reaches this branch;
	# this pins the source's own quirk for a mod-authored one.
	var gold_directory: String = RomCache.directory_for(&"testworldgold", "abcdef0123456789ab")
	RomCache.clear(gold_directory)
	RomCache.prepare(gold_directory)
	var saved_directory: String = _directory
	_directory = gold_directory
	_write_cache("gold")
	_directory = saved_directory

	var data: GameData = GameData.open_directory(gold_directory)
	assert_eq(data.id, &"gold")
	assert_false(Gen2WorldState.is_crystal_profile(data))
	var state: Gen2WorldState = Gen2WorldState.new({}, {}, {Gen2WorldInventory.ITEM_OLD_ROD: 1})
	var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(6, 8), state)

	var result: Dictionary = world.move_result(Vector2i.RIGHT)
	assert_true(result["ok"], JSON.stringify(result))
	assert_eq(world.player_cell, Vector2i(7, 8))

	RomCache.clear(gold_directory)


func test_gold_profile_specials_normalize_onto_the_crystal_handlers() -> void:
	# data/events/special_pointers.asm's SpecialsPointers shifts by one from
	# BattleTowerFade at Crystal 47, and Crystal's mobile block at 109 pushes the
	# DST entries to 166 and 167. Without the profile split these raw Gold bytes
	# reach RestartMapMusic, ToggleMaptileDecorations and PrintDiploma instead.
	var gold_directory: String = RomCache.directory_for(&"testworldgoldspecial", "9876543210fedcba")
	RomCache.clear(gold_directory)
	RomCache.prepare(gold_directory)
	var saved_directory: String = _directory
	_directory = gold_directory
	_write_cache("gold")

	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(gold_directory))
	scripts["48:6400"] = [
		Gen2WorldScript.SETVAL, 1,
		Gen2WorldScript.SPECIAL, 61, 0, # HealMachineAnim, one lower on this profile
		Gen2WorldScript.GOLD_END,
	]
	scripts["48:6410"] = [
		Gen2WorldScript.SPECIAL, 108, 0, # InitialSetDSTFlag
		Gen2WorldScript.YESORNO, Gen2WorldScript.GOLD_END,
	]
	scripts["48:6420"] = [
		Gen2WorldScript.SPECIAL, 73, 0, # ToggleDecorationsVisibility
		Gen2WorldScript.GOLD_ENDCALLBACK,
	]
	scripts["48:6430"] = [
		Gen2WorldScript.SPECIAL, 110, 0, # MrChrono, absent from Crystal
		Gen2WorldScript.GOLD_END,
	]
	RomCache.write_json(RomCache.world_scripts_path(gold_directory), scripts)
	_directory = saved_directory

	var data: GameData = GameData.open_directory(gold_directory)
	assert_eq(data.id, &"gold")

	var heal := Gen2WorldScriptRunner.begin(data, Gen2WorldState.new(), {
		"kind": &"test", "bank": 48, "script": 0x6400,
	})
	var heal_result: Dictionary = heal.advance()
	assert_eq(heal_result["status"], &"complete", JSON.stringify(heal_result))
	assert_eq(
		_event_value(heal_result["events"], &"presentation_special_applied", "kind"),
		&"heal_machine_anim",
		JSON.stringify(heal_result),
	)
	assert_eq(
		int(_event_value(heal_result["events"], &"presentation_special_applied", "machine_type")),
		1,
		JSON.stringify(heal_result),
	)

	var dst := Gen2WorldScriptRunner.begin(data, Gen2WorldState.new(), {
		"kind": &"test", "bank": 48, "script": 0x6410,
		"clock": {"day": 1, "hour": 10, "minute": 5},
	})
	assert_eq(dst.advance()["event"]["text"], "10:05 AM DST,\nis that OK?")
	assert_eq(dst.advance(true)["event"]["type"], &"choice")
	var dst_result: Dictionary = dst.advance(true, 0)
	assert_eq(dst_result["status"], &"complete", JSON.stringify(dst_result))
	assert_true(dst_result["dst_enabled"])

	var decoration_state := Gen2WorldState.new()
	var decoration := Gen2WorldScriptRunner.begin(data, decoration_state, {
		"kind": &"test", "bank": 48, "script": 0x6420,
	})
	var decoration_result: Dictionary = decoration.advance()
	assert_eq(decoration_result["status"], &"complete", JSON.stringify(decoration_result))
	assert_eq(
		_event_value(decoration_result["events"], &"decoration_callback_applied", "kind"),
		&"toggle_decorations_visibility",
		JSON.stringify(decoration_result),
	)
	for flag: int in [
		Gen2WorldScriptRunner.EVENT_PLAYERS_HOUSE_2F_CONSOLE,
		Gen2WorldScriptRunner.EVENT_PLAYERS_HOUSE_2F_DOLL_1,
		Gen2WorldScriptRunner.EVENT_PLAYERS_HOUSE_2F_DOLL_2,
		Gen2WorldScriptRunner.EVENT_PLAYERS_HOUSE_2F_BIG_DOLL,
	]:
		assert_true(decoration_state.is_event_flag_active(flag))

	var chrono := Gen2WorldScriptRunner.begin(data, Gen2WorldState.new(), {
		"kind": &"test", "bank": 48, "script": 0x6430,
	})
	var chrono_result: Dictionary = chrono.advance()
	assert_eq(chrono_result["status"], &"failed", JSON.stringify(chrono_result))
	assert_eq(chrono_result["reason"], &"unsupported_phone_special")

	RomCache.clear(gold_directory)


## Script_checkver answers GS_VERSION into wScriptVar, which
## constants/misc_constants.asm defines as 0 for Gold and 1 for Silver;
## pokecrystal defines it 0 unconditionally. RadioTower5FRocketBossScript is the
## one script on the walked route that reads it, and its `iftrue` is what
## chooses the Silver Wing over the Rainbow Wing, so the two profiles have to
## disagree here and Crystal has to answer with Gold. The opcode is $18 in both
## pins, below raw_opcode()'s $52 shift, so only `end` is profile split.
func test_checkver_answers_the_cartridges_own_gs_version() -> void:
	var address: int = 0xD1D8
	for row: Array in [
		["gold", 0, "0f1e2d3c4b5a6978"],
		["silver", 1, "69780f1e2d3c4b5a"],
		["", 0, ""],
	]:
		var game_id: String = String(row[0])
		var expected: int = int(row[1])
		var crystal: bool = game_id.is_empty()
		var directory: String = _directory
		var saved_directory: String = _directory
		if not crystal:
			directory = RomCache.directory_for(
				StringName("testworldver%s" % game_id), String(row[2])
			)
			RomCache.clear(directory)
			RomCache.prepare(directory)
			_directory = directory
			_write_cache(game_id)
			_directory = saved_directory

		var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(directory))
		scripts["48:6B00"] = [
			Gen2WorldScript.CHECKVER,
			Gen2WorldScript.WRITEMEM, address & 0xFF, address >> 8,
			Gen2WorldScript.END if crystal else Gen2WorldScript.GOLD_END,
		]
		RomCache.write_json(RomCache.world_scripts_path(directory), scripts)

		var data: GameData = GameData.open_directory(directory)
		var state := Gen2WorldState.new()
		var runner := Gen2WorldScriptRunner.begin(data, state, {
			"kind": &"test", "bank": 48, "script": 0x6B00,
		})
		var result: Dictionary = runner.advance()
		assert_eq(result["status"], &"complete", JSON.stringify(result))
		## Written rather than branched on, so the value itself is pinned: an
		## `iftrue` would pass for any non-zero answer.
		assert_eq(
			state.script_memory(address), expected,
			"checkver on %s" % (game_id if not crystal else "crystal"),
		)
		if not crystal:
			RomCache.clear(directory)


func test_fade_out_to_white_is_presentation_on_both_profiles() -> void:
	# Slowpoke Well's cleared script runs FadeOutToWhite before HealParty
	# (maps/SlowpokeWellB1F.asm, TrainerGruntM1). It is index 46 in both pins,
	# ahead of Crystal's inserted BattleTowerFade at 47, so the raw byte needs
	# no profile mapping.
	assert_eq(Gen2WorldScript.special_index(46, false), 46)
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:6A00"] = [Gen2WorldScript.SPECIAL, 46, 0, Gen2WorldScript.END]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)
	var runner := Gen2WorldScriptRunner.begin(data, Gen2WorldState.new(), {
		"kind": &"test", "bank": 48, "script": 0x6A00,
	})
	var result: Dictionary = runner.advance()
	## `ConvertTimePals*HL` spends `ld c, 2` on each of its four rows, so the
	## script holds for eight frames rather than running straight on.
	assert_eq(result["status"], &"waiting", JSON.stringify(result))
	assert_eq(int(result["event"]["frames"]), 8, JSON.stringify(result))
	assert_eq(
		int(_event_value(result["events"], &"presentation_special_applied", "special")),
		46,
		JSON.stringify(result),
	)
	assert_eq(
		_event_value(result["events"], &"presentation_special_applied", "orders"),
		Gen2WorldPalette.FADE_OUT_ORDERS,
		JSON.stringify(result),
	)


## `BattleTowerFade` is `FadeOutToWhite`'s four rows with `ld c, 7` instead of
## `ld c, 2`, and it is Crystal's own insertion at 47, which is why the four
## either side of it need no profile mapping.
func test_battle_tower_fade_walks_the_white_rows_at_seven_frames_each() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:6A40"] = [
		Gen2WorldScript.SPECIAL,
		Gen2WorldScriptRunner.SPECIAL_BATTLE_TOWER_FADE, 0,
		Gen2WorldScript.END,
	]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)
	var runner := Gen2WorldScriptRunner.begin(data, Gen2WorldState.new(), {
		"kind": &"test", "bank": 48, "script": 0x6A40,
	})
	var result: Dictionary = runner.advance()
	assert_eq(result["status"], &"waiting", JSON.stringify(result))
	assert_eq(int(result["event"]["frames"]), 28, JSON.stringify(result))
	assert_eq(
		int(_event_value(result["events"], &"presentation_special_applied", "step_frames")),
		Gen2WorldPalette.BATTLE_TOWER_FADE_STEP_FRAMES,
		JSON.stringify(result),
	)


## `FadeOutToBlack` and `FadeInFromBlack` walk the other half of `.cgbfade`, and
## neither runs `FillWhiteBGColor`, so colour 0 stays the map's own.
func test_the_two_black_fades_walk_the_dark_rows_without_the_white_fill() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:6A60"] = [
		Gen2WorldScript.SPECIAL,
		Gen2WorldScriptRunner.SPECIAL_FADE_OUT_TO_BLACK, 0,
		Gen2WorldScript.END,
	]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)
	var runner := Gen2WorldScriptRunner.begin(data, Gen2WorldState.new(), {
		"kind": &"test", "bank": 48, "script": 0x6A60,
	})
	var result: Dictionary = runner.advance()
	assert_eq(result["status"], &"waiting", JSON.stringify(result))
	assert_eq(
		_event_value(result["events"], &"presentation_special_applied", "orders"),
		Gen2WorldPalette.FADE_TO_BLACK_ORDERS,
		JSON.stringify(result),
	)
	assert_false(
		bool(_event_value(result["events"], &"presentation_special_applied", "white_fill")),
		JSON.stringify(result),
	)
	## `FadeOutToWhite` is the one that does, which is what says the flag is read
	## rather than always false.
	assert_true(
		Gen2WorldScriptRunner.SPECIAL_FADE_OUT_TO_WHITE
			in Gen2WorldScriptRunner.FADE_WHITE_FILL_SPECIALS
	)


## `CheckFirstMonIsEgg` reads slot zero alone and names it on both branches,
## since `GetPokemonName` runs before either `ld [wScriptVar]` is reached.
func test_check_first_mon_is_egg_reads_slot_zero_and_names_it() -> void:
	for is_egg: bool in [true, false]:
		var result: Array = _events_answering_special(
			90, 1 if is_egg else 0, 0x6A80,
			[172] as Array[int], [is_egg], [true], [70], [172], ["PICHU"]
		)
		assert_true(_flag_31_set(result), "egg %s" % is_egg)
		assert_eq(
			_event_value(result[0]["events"], &"text_buffer_changed", "value"),
			"PICHU", "GetPokemonName runs on both branches",
		)


## `GetFirstPokemonHappiness` walks past every EGG in the list rather than
## reading slot zero, which is the one step a reading of it drops.
func test_first_pokemon_happiness_skips_the_eggs_in_front_of_it() -> void:
	var result: Array = _events_answering_special(
		89, 200, 0x6AA0,
		[172, 25] as Array[int], [true, false], [true, true], [10, 200], [25],
		["PICHU", "PIKACHU"]
	)
	assert_true(_flag_31_set(result))
	## The box it fills names the member it answered for, not slot zero.
	assert_eq(
		_event_value(result[0]["events"], &"text_buffer_changed", "value"), "PIKACHU"
	)


## `CheckOwnMon` is three tests, not one: the species, the player's ID and the
## OT name. A traded mon of the right species owns nothing.
func test_mon_check_refuses_a_party_member_with_another_trainers_ot() -> void:
	for owned: Array in [[25], []]:
		var result: Array = _events_answering_special(
			151, 1 if not owned.is_empty() else 0, 0x6AC0,
			[25] as Array[int], [false], [not owned.is_empty()], [70], owned,
			["PIKACHU"], 25
		)
		assert_true(_flag_31_set(result), JSON.stringify(owned))


## `BeastsCheck` leaves the species it stopped on in wScriptVar, which is what
## `.notexist`'s own `xor a` does not do: the caller branches on which beast is
## missing rather than on a plain FALSE.
func test_beasts_check_answers_the_first_beast_the_player_does_not_own() -> void:
	var cases: Array = [[[], 243], [[243], 244], [[243, 244], 245], [[243, 244, 245], 1]]
	for case: Array in cases:
		var result: Array = _events_answering_special(
			150, int(case[1]), 0x6AE0,
			[25] as Array[int], [false], [true], [70], case[0], ["PIKACHU"]
		)
		assert_true(_flag_31_set(result), JSON.stringify(case))


## One script that runs [param special] with [param value] loaded and sets event
## 31 only when it answers [param expected], which is how a wScriptVar the API
## does not expose is read: the branch the cartridge's own caller takes.
func _events_answering_special(
	special: int, expected: int, address: int,
	species: Array[int], eggs: Array, own_ot: Array, happiness: Array,
	owned_species: Array, names: Array, value: int = -1
) -> Array:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	var refused: int = address + 0x10
	var body: Array = []
	if value >= 0:
		body.append_array([Gen2WorldScript.SETVAL, value])
	body.append_array([
		Gen2WorldScript.SPECIAL, special, 0,
		Gen2WorldScript.IFNOTEQUAL, expected, refused & 0xFF, (refused >> 8) & 0xFF,
		Gen2WorldScript.SETEVENT, 31, 0,
		Gen2WorldScript.END,
	])
	scripts["48:%04X" % address] = body
	scripts["48:%04X" % refused] = [Gen2WorldScript.END]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)
	var world := Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6))
	var moves: Array = []
	for _slot: int in species.size():
		moves.append([])
	world.set_party_summary(
		species.size(), false, species, moves, names, eggs,
		{"own_ot": own_ot, "happiness": happiness, "owned_species": owned_species},
		[]
	)
	world.current_map.events["coord_events"] = [{
		"scene": 0, "x": 7, "y": 6, "script": address,
	}]
	var result: Array = world.dispatch_script_events(Vector2i(7, 6))
	result.append(world)
	return result


## Whether the branch was taken, read off the world the helper appended.
func _flag_31_set(result: Array) -> bool:
	var world: Gen2WorldAPI = result.back() as Gen2WorldAPI
	return world != null and world.state.is_event_flag_active(31)


func test_fade_in_from_white_is_presentation_on_both_profiles() -> void:
	# maps/OlivineLighthouse6F.asm's OlivineLighthouseJasmine runs FadeOutToWhite
	# and then FadeInFromWhite either side of the Ampharos cry, and that script is
	# what clears EVENT_OLIVINE_GYM_JASMINE. FadeInFromWhite is 49 in Crystal and
	# 48 in Gold/Silver, one behind Crystal's inserted BattleTowerFade at 47.
	assert_eq(Gen2WorldScript.special_index(48, false), 49)
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:6A20"] = [Gen2WorldScript.SPECIAL, 49, 0, Gen2WorldScript.END]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)
	var runner := Gen2WorldScriptRunner.begin(data, Gen2WorldState.new(), {
		"kind": &"test", "bank": 48, "script": 0x6A20,
	})
	var result: Dictionary = runner.advance()
	## `ConvertTimePals*HL` spends `ld c, 2` on each of its four rows, so the
	## script holds for eight frames rather than running straight on.
	assert_eq(result["status"], &"waiting", JSON.stringify(result))
	assert_eq(int(result["event"]["frames"]), 8, JSON.stringify(result))
	assert_eq(
		int(_event_value(result["events"], &"presentation_special_applied", "special")),
		49,
		JSON.stringify(result),
	)
	assert_eq(
		_event_value(result["events"], &"presentation_special_applied", "orders"),
		Gen2WorldPalette.FADE_IN_ORDERS,
		JSON.stringify(result),
	)


## Ilex Forest's Farfetch'd herding is a ten-position state machine on
## wFarfetchdPosition, read and written with these three commands
## (maps/IlexForest.asm).
func test_script_memory_commands_read_write_and_commit_a_byte() -> void:
	var address: int = 0xD1D6
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:6C00"] = [
		Gen2WorldScript.LOADMEM, address & 0xFF, address >> 8, 5,
		Gen2WorldScript.READMEM, address & 0xFF, address >> 8,
		Gen2WorldScript.IFEQUAL, 5, 0x10, 0x6C,
		Gen2WorldScript.END,
	]
	# Reached only when the readmem answered 5: writemem then stores wScriptVar.
	scripts["48:6C10"] = [
		Gen2WorldScript.SETVAL, 9,
		Gen2WorldScript.WRITEMEM, address & 0xFF, address >> 8,
		Gen2WorldScript.END,
	]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)
	var state := Gen2WorldState.new()
	var runner := Gen2WorldScriptRunner.begin(data, state, {
		"kind": &"test", "bank": 48, "script": 0x6C00,
	})
	var result: Dictionary = runner.advance()
	assert_eq(result["status"], &"complete", JSON.stringify(result))
	assert_eq(state.script_memory(address), 9, "the ifequal branch ran and committed")


## Script_addval adds into wScriptVar, one byte, so it wraps in the variable
## itself. The Goldenrod switch room turns a switch off with `addval -1` on
## wUndergroundSwitchPositions and then branches on the result
## (maps/GoldenrodUndergroundSwitchRoomEntrances.asm).
func test_addval_wraps_in_the_script_variable_like_the_source_byte_add() -> void:
	var address: int = 0xD1D7
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	# setval 1, addval -1, writemem, then branch on zero.
	scripts["48:6C20"] = [
		Gen2WorldScript.SETVAL, 1,
		Gen2WorldScript.ADDVAL, 0xFF,
		Gen2WorldScript.WRITEMEM, address & 0xFF, address >> 8,
		Gen2WorldScript.IFEQUAL, 0, 0x30, 0x6C,
		Gen2WorldScript.END,
	]
	scripts["48:6C30"] = [
		Gen2WorldScript.SETVAL, 42,
		Gen2WorldScript.WRITEMEM, address & 0xFF, address >> 8,
		Gen2WorldScript.END,
	]
	# The other edge: 0 - 1 is 255, not -1, so the wrapped value is what a
	# later ifequal and any writemem see.
	scripts["48:6C40"] = [
		Gen2WorldScript.SETVAL, 0,
		Gen2WorldScript.ADDVAL, 0xFF,
		Gen2WorldScript.WRITEMEM, address & 0xFF, address >> 8,
		Gen2WorldScript.IFEQUAL, 255, 0x50, 0x6C,
		Gen2WorldScript.END,
	]
	scripts["48:6C50"] = [
		Gen2WorldScript.SETVAL, 7,
		Gen2WorldScript.WRITEMEM, address & 0xFF, address >> 8,
		Gen2WorldScript.END,
	]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)

	var down := Gen2WorldState.new()
	var to_zero := Gen2WorldScriptRunner.begin(data, down, {
		"kind": &"test", "bank": 48, "script": 0x6C20,
	})
	assert_eq(to_zero.advance()["status"], &"complete")
	assert_eq(down.script_memory(address), 42, "1 + -1 branched as 0")

	var under := Gen2WorldState.new()
	var to_255 := Gen2WorldScriptRunner.begin(data, under, {
		"kind": &"test", "bank": 48, "script": 0x6C40,
	})
	assert_eq(to_255.advance()["status"], &"complete")
	assert_eq(under.script_memory(address), 7, "0 + -1 branched as 255")


## Burned Tower's rival scene opens the hole under the player and then relies on
## warpcheck to drop them through it, so the command resolves the warp at the
## standing cell rather than one the script names. It only copies it:
## `CheckTileEvent` takes it on the next pass, through the screen's own warp.
func test_warpcheck_copies_the_warp_the_player_is_standing_on() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:6D00"] = [0x8E, Gen2WorldScript.END] # warpcheck, raw
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var world: Gen2WorldAPI = _world(Vector2i(6, 6))
	world.current_map.events["coord_events"] = [{
		"scene": 0, "x": 6, "y": 6, "script": 0x6D00,
	}]
	var before: Vector2i = world.map_id()

	var results: Array = world.dispatch_script_events(Vector2i(6, 6))
	assert_eq(results[0]["status"], &"complete", JSON.stringify(results))
	assert_true(results[0]["events"].any(func(event: Dictionary) -> bool:
		return event.get("type", &"") == &"warp_check" and bool(event.get("taken", false))
	), JSON.stringify(results[0]["events"]))
	assert_eq(world.map_id(), before, "the script ends on the map it ran on")
	assert_eq(world.take_warp_check(), &"fall", "the fixture's warp cell is COLL_PIT")
	assert_eq(world.take_warp_check(), &"", "one copy, spent once")


## `FallIntoMapScript` behind the fall's map load: `SFX_KINESIS`, the skyfall,
## `SFX_STRENGTH` and `LandAfterPitfallScript`'s `earthquake 16`.
func test_a_pitfall_lands_on_its_sounds_skyfall_and_earthquake() -> void:
	var world: Gen2WorldAPI = _world(Vector2i(6, 6))
	var results: Array = world.run_pitfall_landing()
	var sounds: Array = []
	var waits: int = 0
	for _step: int in 8:
		var request: Dictionary = world.pending_runtime_request()
		if StringName(request.get("kind", &"")) == &"audio_requested":
			sounds.append(int((request["values"] as Dictionary)["address"]))
			results = world.complete_runtime_request({"ok": true})
			continue
		if not world.pending_script_wait().is_empty():
			if waits == 0:
				assert_true(world.player_skyfall_hidden(), "the fall opens off the screen")
			waits += 1
			results = _run_script(world, results)
			continue
		break
	assert_eq(sounds, [Gen2Sfx.SFX_KINESIS, Gen2Sfx.SFX_STRENGTH])
	assert_eq(waits, 2, "the skyfall and the earthquake each hold the script")
	assert_false(world.player_skyfall_hidden())
	assert_eq(world.player_jump_offset(), 0, "landed")
	assert_false(world.script_busy())


## `StepFunction_Skyfall`'s `.Fall`: 96 pixels up on its first pass and on the
## ground by its sixteenth.
func test_the_skyfall_drops_from_ninety_six_pixels_up() -> void:
	var world: Gen2WorldAPI = _world(Vector2i(6, 6))
	world.call("_queue_player_step", Vector2i.ZERO, 32, false, Vector2i.ZERO, &"skyfall")
	var offsets: Array[int] = []
	var hidden: int = 0
	for _frame: int in 32:
		if world.player_skyfall_hidden():
			hidden += 1
		offsets.append(world.player_jump_offset())
		world.advance_player_step_pass()
	assert_eq(hidden, 16)
	assert_eq(offsets[16], floori(96 * sin(PI / 32.0)) - 96)
	assert_eq(offsets[31], 0)


## The magnet train's `warpcheck` and `newloadmap MAPSETUP_TRAIN`: the setup
## script loads the copied warp on the spot, and the commands behind it run on
## the station it lands in.
func test_newloadmap_takes_the_warp_a_warpcheck_copied() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:6D00"] = [0x8E, 0x8A, Gen2WorldAPI.MAP_ENTRY_TRAIN, Gen2WorldScript.END]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var world: Gen2WorldAPI = _world(Vector2i(6, 6))
	world.current_map.events["coord_events"] = [{
		"scene": 0, "x": 6, "y": 6, "script": 0x6D00,
	}]
	var before: Vector2i = world.map_id()

	var results: Array = world.dispatch_script_events(Vector2i(6, 6))
	assert_ne(world.map_id(), before, "the standing warp was taken")
	assert_true(results[0]["events"].any(func(event: Dictionary) -> bool:
		return event.get("type", &"") == &"warp"
	), JSON.stringify(results[0]["events"]))
	assert_eq(world.take_warp_check(), &"", "the load spent the copy")


## `MapSetupScript_ReloadMap`'s `LoadBlockData` ends in the tiles callback, so
## the block a `changeblock` there keeps survives every battle on the map.
func test_a_map_reload_runs_the_tiles_callback_again() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:6D10"] = [0x7A, 0, 0, 1, Gen2WorldScript.ENDCALLBACK] # changeblock 0, 0, 1
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)
	data.world_map(1, 1).scripts["callbacks"] = [{
		"type": Gen2WorldAPI.MAPCALLBACK_TILES, "script": 0x6D10,
	}]
	var world := Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6), Gen2WorldState.new())
	world.dispatch_map_entry()
	assert_eq(world.block_at(0, 0), 1)
	world.reload_current_map()
	assert_eq(world.block_at(0, 0), 1, "the reload put the callback's block back")


## CheckWarpCollision gates every warp on the tile's own code, so a warp_event
## on ordinary floor is inert. Burned Tower B1F's (10,8) is one, and the walk to
## the beasts crosses it.
func test_a_warp_event_on_ordinary_floor_never_fires() -> void:
	var world: Gen2WorldAPI = _world()
	var warp: Dictionary = world.warp_at(Vector2i(6, 6))
	assert_false(warp.is_empty(), "the fixture keeps its warp record")
	assert_eq(world.collision_code_at(Vector2i(6, 6)), 0x60)
	assert_true(bool(world.try_warp(Vector2i(6, 6)).get("ok", false)))

	var floor_world: Gen2WorldAPI = _world()
	floor_world.current_map.collision[6 * 16 + 6] = 0x00
	assert_false(floor_world.warp_at(Vector2i(6, 6)).is_empty())
	assert_true(
		floor_world.try_warp(Vector2i(6, 6)).is_empty(),
		"a warp record on floor answers nothing",
	)


## CheckDirectionalWarp clears carry on the four warp carpets, so CheckWarpTile
## refuses them and the step that lands on one takes nothing. Only
## DoPlayerMovement.CheckWarp takes a carpet, and only for the direction it names
## and only once the facing agrees: an interior door is stood on first and walked
## into afterwards.
func test_a_warp_carpet_is_walked_into_rather_than_landed_on() -> void:
	var world: Gen2WorldAPI = _world(Vector2i(13, 5))
	assert_eq(world.collision_code_at(Vector2i(13, 4)), 0x78, "COLL_WARP_CARPET_UP")

	assert_true(bool(world.move_result(Vector2i.UP).get("ok", false)), "the carpet is walkable")
	assert_eq(world.player_cell, Vector2i(13, 4))
	assert_false(world.warp_pending(), "and landing on it warps nothing")

	_finish_player_step(world)
	assert_false(world.edge_warp_ready(Vector2i.LEFT), "only the direction the carpet names")
	assert_true(world.edge_warp_ready(Vector2i.UP), "which the step up is already facing")

	var taken: Dictionary = world.player_input_move(Vector2i.UP)
	assert_eq(StringName(taken.get("kind", &"")), &"edge_warp")
	assert_false(world.player_step_in_progress(), ".StandInPlace spends no step")
	assert_eq(world.player_cell, Vector2i(13, 4), "the warp itself is the host's")


## `ld a, [wPlayerDirection] / rrca / rrca` against wWalkingDirection: the press
## that arrives with the wrong facing turns, and the one after it warps.
func test_a_warp_carpet_facing_the_wrong_way_turns_first() -> void:
	var world: Gen2WorldAPI = _world(Vector2i(13, 4))
	world.player_facing = Gen2WorldSprite.FACING_DOWN
	assert_false(world.edge_warp_ready(Vector2i.UP), "facing down, so no warp yet")
	assert_eq(StringName(world.player_input_move(Vector2i.UP).get("kind", &"")), &"turn")
	_finish_player_step(world)
	assert_eq(
		StringName(world.player_input_move(Vector2i.UP).get("kind", &"")), &"edge_warp",
		"and the second press takes it",
	)


## Script_startbattle copies wBattleResult into wScriptVar, and WIN is zero
## there, so a script branching straight off the result reads a win as false.
func test_a_won_battle_leaves_the_source_win_result_in_the_script_value() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:6D20"] = [
		0x5D, 16, 5, # loadwildmon, raw
		0x5F, # startbattle, raw
		Gen2WorldScript.IFEQUAL, Gen2WorldScriptRunner.BATTLE_RESULT_LOSE, 0x30, 0x6D,
		Gen2WorldScript.SETEVENT, 12, 0,
		Gen2WorldScript.END,
	]
	scripts["48:6D30"] = [Gen2WorldScript.END]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var world: Gen2WorldAPI = _world(Vector2i(8, 6))
	world.current_map.events["coord_events"] = [{
		"scene": 0, "x": 8, "y": 6, "script": 0x6D20,
	}]
	var waiting: Array = world.dispatch_script_events(Vector2i(8, 6))
	assert_eq(waiting[0]["status"], &"waiting", JSON.stringify(waiting))
	var completed: Array = world.complete_runtime_request({
		"ok": true, "outcome": Gen2WorldBattleAdapter.OUTCOME_WON,
	})
	assert_eq(completed[0]["status"], &"complete", JSON.stringify(completed))
	assert_true(
		world.state.is_event_flag_active(12),
		"ifequal LOSE must not match after a win",
	)


func test_init_roam_mons_reports_the_seeded_roaming_records() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:6D10"] = [Gen2WorldScript.SPECIAL, 105, 0, Gen2WorldScript.END]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var world: Gen2WorldAPI = _world(Vector2i(8, 6))
	world.current_map.events["coord_events"] = [{
		"scene": 0, "x": 8, "y": 6, "script": 0x6D10,
	}]
	var results: Array = world.dispatch_script_events(Vector2i(8, 6))
	assert_eq(results[0]["status"], &"complete", JSON.stringify(results))
	var reported: Variant = _event_value(
		results[0]["events"], &"roaming_mons_initialized", "count"
	)
	assert_eq(int(reported), world.state.roaming_mons().size())
	assert_gt(int(reported), 0, "the records the special reports are already seeded")


func test_interact_dispatches_a_tile_collision_std_script_when_nothing_else_answers() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:6900"] = [Gen2WorldScript.SETSCENE, 90, Gen2WorldScript.END]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var standard_scripts: Dictionary = RomCache.read_json(
		RomCache.world_standard_scripts_path(_directory)
	)
	standard_scripts["49"] = {"bank": 48, "address": 0x6900, "bytes": [
		Gen2WorldScript.SETSCENE, 90, Gen2WorldScript.END,
	]}
	RomCache.write_json(RomCache.world_standard_scripts_path(_directory), standard_scripts)

	# Faces the COLL_PC cell at (10,2) from below; nothing else is registered
	# at that cell, so TryTileCollisionEvent is the only stage that can answer.
	var world: Gen2WorldAPI = _world(Vector2i(10, 3))
	world.player_facing = Gen2WorldSprite.FACING_UP
	assert_true(world.state.map_scene(1, 1) != 90)
	var results: Array = world.interact()
	assert_false(results.is_empty())
	assert_eq(results[0]["status"], &"complete", JSON.stringify(results[0]))
	assert_eq(world.state.map_scene(1, 1), 90)


## A world facing a boulder whose script is `jumpstd StrengthBoulderScript`, the
## shape every boulder object in every map has. No standard-script entry is
## written for index 14 on purpose: the intercept must answer before the table is
## ever consulted, because the real entry is `farsjump AskStrengthScript` and
## that script's first command is a `callasm` this runner cannot execute.
func _boulder_script_world(
	moves: Array, badge: bool = true, strength: bool = false
) -> Gen2WorldAPI:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:6100"] = [Gen2WorldScript.JUMPSTD, 14, 0]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)

	var world: Gen2WorldAPI = _world(Vector2i(11, 4))
	var crystal: bool = Gen2WorldState.is_crystal_profile(world.data)
	if badge:
		world.state.set_engine_flag(
			Gen2WorldState.badge_flag(Gen2WorldFieldMove.BADGE_PLAIN, crystal)
		)
	if strength:
		world.state.set_engine_flag(Gen2WorldState.strength_active_flag(crystal))
	world.current_map.events["objects"].append({
		"sprite": 1, "x": 11, "y": 5,
		"movement": Gen2WorldObject.MOVEMENT_STRENGTH_BOULDER,
		"script": 0x6100, "event_flag": 0xFFFF,
	})
	world.reload_current_map()
	world.player_facing = Gen2WorldSprite.FACING_DOWN
	world.set_party_summary(1, false, [25] as Array[int], moves, ["CHIKORITA"])
	return world


## TryStrengthOW answers 1 when CheckPartyMove finds nothing or the badge is
## missing, and AskStrengthScript's `.DontMeetRequirements` shows
## BouldersMayMoveText for it.
func test_boulder_script_reports_no_strength_without_the_move_or_the_badge() -> void:
	var no_move: Gen2WorldAPI = _boulder_script_world([[]])
	var without_move: Array = no_move.interact()
	assert_eq(without_move[0]["status"], &"waiting", JSON.stringify(without_move[0]))
	assert_eq(
		String(without_move[0]["event"]["text"]),
		Gen2WorldScriptRunner.STRENGTH_MAY_MOVE_TEXT
	)
	assert_eq(no_move.run_event_queue(true)[0]["status"], &"complete")
	assert_false(no_move.strength_active())

	var no_badge: Gen2WorldAPI = _boulder_script_world(
		[[Gen2WorldFieldMove.MOVE_STRENGTH]], false
	)
	var without_badge: Array = no_badge.interact()
	assert_eq(
		String(without_badge[0]["event"]["text"]),
		Gen2WorldScriptRunner.STRENGTH_MAY_MOVE_TEXT
	)
	assert_false(no_badge.strength_active())


## TryStrengthOW answers 2 once the flag is set, and `.AlreadyUsedStrength` shows
## BouldersMoveText without asking again.
func test_boulder_script_reports_boulders_already_movable() -> void:
	var world: Gen2WorldAPI = _boulder_script_world(
		[[Gen2WorldFieldMove.MOVE_STRENGTH]], true, true
	)
	var results: Array = world.interact()
	assert_eq(
		String(results[0]["event"]["text"]),
		Gen2WorldScriptRunner.STRENGTH_BOULDERS_MOVE_TEXT
	)
	assert_eq(world.run_event_queue(true)[0]["status"], &"complete")
	assert_true(world.strength_active())


## TryStrengthOW answers 0, so `.AskStrength` opens the yes/no. A yes runs
## Script_UsedStrength: SetStrengthFlag, then its two texts.
func test_boulder_script_asks_and_a_yes_sets_the_flag() -> void:
	var world: Gen2WorldAPI = _boulder_script_world([[Gen2WorldFieldMove.MOVE_STRENGTH]])
	var asked: Array = world.interact()
	assert_eq(
		String(asked[0]["event"]["text"]), Gen2WorldScriptRunner.STRENGTH_ASK_TEXT
	)
	assert_false(world.strength_active())

	var choice: Array = world.run_event_queue(true)
	assert_eq(StringName(choice[0]["event"]["type"]), &"choice")
	assert_eq(choice[0]["event"]["choices"], [&"yes", &"no"])

	var used: Array = world.run_event_queue(true, 0)
	assert_eq(String(used[0]["event"]["text"]), "CHIKORITA used\nSTRENGTH!")
	## `_UseStrengthText` ends in `done` with no `waitbutton` behind it.
	assert_false(bool(used[0]["event"]["prompt"]), "the first box owes no press")

	## The `cry 0` after it names `wStrengthSpecies`, and `PlayMonCry` waits it out
	## before the second box.
	var cry: Array = world.run_event_queue(true)
	var cry_request: Dictionary = cry[0]["event"]["request"]["values"]
	assert_eq(cry_request["kind"], &"cry", JSON.stringify(cry))
	assert_eq(int(cry_request["species"]), 25, "the fixture party's own species")

	var boulders: Array = world.complete_runtime_request({"ok": true})
	assert_eq(String(boulders[0]["event"]["text"]), "CHIKORITA can\nmove boulders.")

	assert_eq(world.run_event_queue(true)[0]["status"], &"complete")
	assert_true(world.strength_active())


## A no falls through to closetext/end, so nothing is committed.
func test_boulder_script_leaves_the_flag_clear_on_a_no() -> void:
	var world: Gen2WorldAPI = _boulder_script_world([[Gen2WorldFieldMove.MOVE_STRENGTH]])
	world.interact()
	world.run_event_queue(true)
	var refused: Array = world.run_event_queue(true, 1)
	assert_eq(refused[0]["status"], &"complete", JSON.stringify(refused[0]))
	assert_false(world.strength_active())


## CheckPartyMove has nothing to read without the mirror, so the script fails
## rather than answering "nobody knows it", the way VAR_PARTYCOUNT does.
func test_boulder_script_fails_without_a_party_summary() -> void:
	var world: Gen2WorldAPI = _boulder_script_world([[Gen2WorldFieldMove.MOVE_STRENGTH]])
	world.clear_party_summary()
	var results: Array = world.interact()
	assert_eq(results[0]["status"], &"failed", JSON.stringify(results[0]))
	assert_eq(results[0]["reason"], &"missing_party_summary")


func test_interact_finds_no_tile_collision_script_for_an_untabled_code() -> void:
	var world: Gen2WorldAPI = _world(Vector2i(8, 6))
	world.player_facing = Gen2WorldSprite.FACING_LEFT
	assert_eq(world.collision_code_at(world.facing_cell()), 0)
	assert_eq(world.interact(), [])


## A world with a scripted object two cells ahead of [param stand], for
## CheckFacingObject's counter rule.
func _counter_world(stand: Vector2i) -> Gen2WorldAPI:
	var world: Gen2WorldAPI = _world(stand)
	world.current_map.events["objects"].append({
		"sprite": 1, "x": stand.x, "y": stand.y + 2,
		"script": 0x6040, "event_flag": 0xFFFF,
	})
	world.reload_current_map()
	world.player_facing = Gen2WorldSprite.FACING_DOWN
	return world


## CheckFacingObject doubles the facing distance when the faced tile is a
## counter, which is how a mart clerk or the Radio Tower's Radio Card woman is
## talked to from outside the desk they stand behind.
func test_interact_reaches_an_object_across_a_counter() -> void:
	var world: Gen2WorldAPI = _counter_world(Vector2i(13, 8))
	assert_eq(world.collision_code_at(world.facing_cell()), Gen2WorldCollision.COLL_COUNTER)
	assert_eq(world.object_facing_cell(), Vector2i(13, 10))
	var results: Array = world.interact()
	assert_false(results.is_empty())
	assert_eq(results[0]["status"], &"complete", JSON.stringify(results[0]))
	assert_eq(world.state.map_scene(1, 1), 3)


## The same geometry without a counter answers nothing: the doubling is the
## counter's, not a general two-cell reach.
func test_interact_does_not_reach_an_object_two_cells_away_without_a_counter() -> void:
	var world: Gen2WorldAPI = _counter_world(Vector2i(11, 8))
	assert_eq(world.collision_code_at(world.facing_cell()), 0)
	assert_eq(world.object_facing_cell(), Vector2i(11, 9))
	assert_eq(world.interact(), [])


## `CheckFacingObject` finds one object and its `CallScript` carry ends
## `CheckAPressOW` before `TryBGEvent`, so a Rock Smash rock over a hidden item
## runs the rock alone; one still mid-step is refused and the event answers.
## Either way `PlayTalkObject` clicks.
func test_an_object_shadows_the_background_event_under_it_unless_it_is_walking() -> void:
	var standing: Array = _object_over_event_world(false).interact()
	assert_eq(standing.size(), 1, JSON.stringify(standing))
	assert_eq(standing[0]["source"]["kind"], &"objects")
	var world: Gen2WorldAPI = _object_over_event_world(true)
	var walking: Array = world.interact()
	assert_eq(walking[0]["source"]["kind"], &"bg_events", JSON.stringify(walking))
	assert_true(world.take_talk_click())


func _object_over_event_world(walking: bool) -> Gen2WorldAPI:
	var world: Gen2WorldAPI = _world(Vector2i(11, 8))
	world.current_map.events["objects"].append({
		"sprite": 1, "x": 11, "y": 9, "script": 0x6040, "event_flag": 0xFFFF,
	})
	world.current_map.events["bg_events"].append({"x": 11, "y": 9, "type": 0, "script": 0x6015})
	world.reload_current_map()
	world.player_facing = Gen2WorldSprite.FACING_DOWN
	world.object_at(Vector2i(11, 9)).step_passes_remaining = 4 if walking else 0
	return world


## $98 ships in CheckCounterTile's pair but no map uses it. Both codes answer.
func test_counter_codes_are_the_pinned_pair() -> void:
	assert_true(Gen2WorldCollision.is_counter(Gen2WorldCollision.COLL_COUNTER))
	assert_true(Gen2WorldCollision.is_counter(Gen2WorldCollision.COLL_COUNTER_98))
	assert_eq(Gen2WorldCollision.COLL_COUNTER, 0x90)
	assert_eq(Gen2WorldCollision.COLL_COUNTER_98, 0x98)
	assert_false(Gen2WorldCollision.is_counter(Gen2WorldCollision.COLL_PC))


func test_tile_collision_std_index_is_profile_split_for_pc_only() -> void:
	assert_eq(
		Gen2WorldCollision.tile_collision_std_index(Gen2WorldCollision.COLL_PC, true), 49
	)
	assert_eq(
		Gen2WorldCollision.tile_collision_std_index(Gen2WorldCollision.COLL_PC, false), 43
	)
	for code: int in [
		Gen2WorldCollision.COLL_BOOKSHELF, Gen2WorldCollision.COLL_RADIO,
		Gen2WorldCollision.COLL_TOWN_MAP, Gen2WorldCollision.COLL_MART_SHELF,
		Gen2WorldCollision.COLL_TV, Gen2WorldCollision.COLL_WINDOW,
		Gen2WorldCollision.COLL_INCENSE_BURNER,
	]:
		assert_eq(
			Gen2WorldCollision.tile_collision_std_index(code, true),
			Gen2WorldCollision.tile_collision_std_index(code, false),
			"$%02X is not profile-split" % code
		)
	assert_eq(Gen2WorldCollision.tile_collision_std_index(0x00, true), -1)


func test_interact_dispatches_the_gold_silver_pc_index_under_that_profile() -> void:
	# Gold/Silver's raw command stream is not Crystal's shifted by one: END is
	# $90 there, not Crystal's $91 (Gen2WorldScript.raw_opcode/GOLD_END).
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:6910"] = [Gen2WorldScript.SETSCENE, 91, Gen2WorldScript.GOLD_END]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var standard_scripts: Dictionary = RomCache.read_json(
		RomCache.world_standard_scripts_path(_directory)
	)
	standard_scripts["43"] = {"bank": 48, "address": 0x6910, "bytes": [
		Gen2WorldScript.SETSCENE, 91, Gen2WorldScript.GOLD_END,
	]}
	RomCache.write_json(RomCache.world_standard_scripts_path(_directory), standard_scripts)
	var manifest: Dictionary = RomCache.read_json(RomCache.manifest_path(_directory))
	manifest["game_id"] = "gold"
	RomCache.write_json(RomCache.manifest_path(_directory), manifest)

	var data: GameData = GameData.open_directory(_directory)
	assert_false(Gen2WorldState.is_crystal_profile(data))
	var world: Gen2WorldAPI = Gen2WorldAPI.open(
		data, 1, 1, Vector2i(10, 3), Gen2WorldState.new()
	)
	world.player_facing = Gen2WorldSprite.FACING_UP
	var results: Array = world.interact()
	assert_false(results.is_empty())
	assert_eq(results[0]["status"], &"complete", JSON.stringify(results[0]))
	assert_eq(world.state.map_scene(1, 1), 91)


func test_active_map_objects_occupy_walk_cells() -> void:
	var world: Gen2WorldAPI = _world()
	assert_eq(world.visible_objects().size(), 1)
	assert_eq(world.object_at(Vector2i(5, 6)).index, 0)
	assert_false(world.can_walk_to(Vector2i(5, 6)))


func test_trainer_sight_queues_the_first_facing_trainer_in_range() -> void:
	var world: Gen2WorldAPI = _world(Vector2i(5, 4))
	var trainer: Gen2WorldObject = world.objects[0]
	trainer.object_type = Gen2WorldObject.OBJECTTYPE_TRAINER
	trainer.sight_range = 3
	trainer.facing = Gen2WorldSprite.FACING_UP

	var results: Array = world.dispatch_sight_events()
	assert_eq(results.size(), 1)
	assert_eq(results[0]["status"], &"complete")
	assert_eq(results[0]["source"]["kind"], &"sight")
	assert_eq(results[0]["source"]["distance"], 2)
	assert_eq(results[0]["source"]["direction"], Vector2i.UP)
	assert_eq(results[0]["events"][0]["type"], &"object_visibility")
	assert_false((world.objects[0] as Gen2WorldObject).active)

	var hidden_trainer: Gen2WorldObject = world.objects[0]
	hidden_trainer.active = true
	hidden_trainer.facing = Gen2WorldSprite.FACING_UP
	hidden_trainer.sight_range = 1
	assert_true(world.dispatch_sight_events().is_empty())


## The switch a staged run asks for, beside `wildoff`'s own: the trainer still
## stands, still draws and still talks, and only the sighting is gone. Without
## it a benchmark walking a route is stopped and every frame after it measures a
## text box.
func test_trainer_sightings_can_be_switched_off_without_touching_a_flag() -> void:
	var world: Gen2WorldAPI = _world(Vector2i(5, 4))
	var trainer: Gen2WorldObject = world.objects[0]
	trainer.object_type = Gen2WorldObject.OBJECTTYPE_TRAINER
	trainer.sight_range = 3
	trainer.facing = Gen2WorldSprite.FACING_UP

	world.state.set_trainer_sightings_off(true)
	assert_true(world.dispatch_sight_events().is_empty())
	assert_true(trainer.active, "the trainer is still standing there")
	assert_false(
		trainer.event_flag_active(world.state),
		"and its own flag was not set: it has not been beaten"
	)

	## It rides the snapshot the way `wild_encounters_off` does, so a driver asks
	## for it in the state it injects rather than at the door.
	var restored: Gen2WorldState = Gen2WorldState.from_dict(world.state.to_dict())
	assert_true(restored.trainer_sightings_off())

	world.state.set_trainer_sightings_off(false)
	assert_eq(world.dispatch_sight_events().size(), 1, "and the sighting comes back")


func test_trainer_approach_path_uses_the_source_longer_axis_first() -> void:
	assert_eq(
		Gen2WorldAPI.trainer_approach_path(Vector2i(1, 1), Vector2i(4, 3)),
		[Vector2i.RIGHT, Vector2i.RIGHT, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.DOWN]
	)
	assert_eq(
		Gen2WorldAPI.trainer_approach_path(Vector2i(4, 4), Vector2i(2, 1)),
		[Vector2i.UP, Vector2i.UP, Vector2i.UP, Vector2i.LEFT, Vector2i.LEFT]
	)
	assert_eq(
		Gen2WorldAPI.trainer_approach_path(Vector2i(1, 1), Vector2i(3, 3)),
		[Vector2i.RIGHT, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.DOWN]
	)


## `_UpdateSprites` and `ScrollScreen` are one after the other at the end of
## `HandleMapBackground`, so a pass's shadow OAM and its scroll are latched by
## the same VBlank: the drawn player never leaves PLAYER_VIEW_CELL and the camera
## moves the whole step, every pass of it, by the same two pixels. Measured on a
## real cartridge as OAM slot 0 against rSCX, which is what the PPU read; the
## `sprite_x - scx` of 62 the WRAM fields report is one pass of lead
## `HandleMapObjects` writes before `NextOverworldFrame` spends its two frames
## and nothing draws from.
func test_the_camera_and_the_drawn_player_move_on_the_same_pass() -> void:
	var world: Gen2WorldAPI = _world()
	# Standing still, the hardware page origin and the camera agree.
	assert_eq(world.player_position_cells(), Vector2(8.0, 6.0))
	assert_eq(world.visible_origin_cell(), Vector2i(4, 2))
	assert_eq(world.visible_origin_cells(), Vector2(4.0, 2.0))

	assert_true(world.move(Vector2i.LEFT))
	# Crossing an even-cell boundary moves the surrounding-page anchor by a whole
	# block at once. The fine scroll still frames the player's presentation cell.
	assert_eq(world.visible_origin_cell(), Vector2i(2, 2))
	assert_eq(world.player_position_cells(), Vector2(8.0, 6.0))
	assert_eq(world.visible_origin_cells(), Vector2(4.0, 2.0))

	var last: Vector2 = world.view_origin_pixels()
	for pass_index: int in Gen2WorldAPI.STEP_PASSES_WALK:
		assert_true(world.advance_player_step_pass())
		assert_eq(
			world.player_pixel_position(), Gen2WorldAPI.PLAYER_VIEW_CELL * 16,
			"pass %d draws the player where he rests" % pass_index,
		)
		assert_eq(
			world.view_origin_pixels(), last + Vector2(-2.0, 0.0),
			"pass %d scrolls the camera by the step vector" % pass_index,
		)
		last = world.view_origin_pixels()

	# The step ends on the committed cell with nothing left for a later pass to
	# catch up on: the pass after it moves the camera no further.
	assert_false(world.player_step_in_progress())
	assert_eq(world.player_position_cells(), Vector2(7.0, 6.0))
	assert_eq(world.visible_origin_cells(), Vector2(3.0, 2.0))
	assert_false(world.advance_player_step_pass())
	assert_eq(world.view_origin_pixels(), last)
	assert_eq(world.visible_origin_cells(), Vector2(world.visible_screen_origin_cell()))
	assert_eq(world.player_pixel_position(), Gen2WorldAPI.PLAYER_VIEW_CELL * 16)


func test_the_interpolated_camera_origin_runs_off_the_map_like_the_page_does() -> void:
	var corner: Gen2WorldAPI = _world(Vector2i(15, 11))
	assert_eq(corner.visible_origin_cell(), Vector2i(10, 6))
	assert_eq(corner.visible_origin_cells(), Vector2(11.0, 7.0))
	var top_left: Gen2WorldAPI = _world(Vector2i.ZERO)
	assert_eq(top_left.visible_origin_cells(), Vector2(-4.0, -4.0))


## One call, one hardware frame, whatever the host's frame rate is. The stall
## cap lives on the pump that feeds this
## (tests/integration/test_world_frame_pump.gd), not on the countdown.
func test_advance_player_step_spends_exactly_one_frame_per_call() -> void:
	var world: Gen2WorldAPI = _world()
	assert_true(world.move(Vector2i.LEFT))
	assert_eq(world.player_cell, Vector2i(7, 6))

	assert_true(world.advance_player_step_pass())
	assert_eq(world.player_step_offset_cells(), Vector2(0.875, 0.0))

	# STEP_PASSES_WALK is 8, one of which is spent above.
	for _frame: int in 4:
		assert_true(world.advance_player_step_pass())
	assert_eq(world.player_step_offset_cells(), Vector2(3.0 / 8.0, 0.0))
	assert_eq(world.player_cell, Vector2i(7, 6))

	for _frame: int in 3:
		assert_true(world.advance_player_step_pass())
	assert_false(world.player_step_in_progress())
	assert_eq(world.player_step_offset_cells(), Vector2.ZERO)
	assert_eq(world.player_cell, Vector2i(7, 6))
	assert_eq(world.player_walk_frame(), 0, "SetFacingStanding restores the resting cel")
	assert_false(world.advance_player_step_pass())


func test_player_step_does_not_affect_cell_collision_or_events() -> void:
	var world: Gen2WorldAPI = _world()
	assert_true(world.move(Vector2i.LEFT))
	assert_eq(world.player_cell, Vector2i(7, 6))
	assert_true(world.player_step_in_progress())
	var during_events: Array = world.dispatch_events()
	var during_permission: int = world.collision_permission_at(world.player_cell)
	var during_walkable: bool = world.can_walk_to(Vector2i(6, 6))

	_finish_player_step(world)
	assert_false(world.player_step_in_progress())

	# A presentation offset in flight never changes what resolves off the
	# already-committed cell.
	assert_eq(world.dispatch_events(), during_events)
	assert_eq(world.collision_permission_at(world.player_cell), during_permission)
	assert_eq(world.can_walk_to(Vector2i(6, 6)), during_walkable)
	assert_eq(world.player_cell, Vector2i(7, 6))


## CheckMovingOffEdgeOfMap only answers a step that has landed, so the crossing
## costs the frames any other step does: the map is swapped under a step that is
## still running, and the cell it is drawn walking out of is the connection
## strip the neighbour's edge was drawn in.
func test_connection_transition_spends_a_step() -> void:
	var world: Gen2WorldAPI = _world(Vector2i(14, 6))
	assert_true(world.move(Vector2i.RIGHT))
	assert_eq(world.player_cell, Vector2i(15, 6))
	assert_true(world.player_step_in_progress())

	var result: Dictionary = world.move_result(Vector2i.RIGHT)
	assert_true(result["ok"])
	assert_eq(result["kind"], &"connection")
	assert_eq(world.map_id(), Vector2i(1, 2))
	assert_true(world.player_step_in_progress())
	assert_eq(world.player_step_offset_cells(), Vector2(-1, 0))
	for _frame: int in Gen2WorldAPI.STEP_PASSES_WALK:
		world.advance_player_step_pass()
	assert_false(world.player_step_in_progress())
	assert_eq(world.player_step_offset_cells(), Vector2.ZERO)


func test_player_step_clears_on_warp() -> void:
	var world: Gen2WorldAPI = _world(Vector2i(7, 6))
	assert_true(world.move(Vector2i.LEFT))
	assert_eq(world.player_cell, Vector2i(6, 6))
	assert_true(world.player_step_in_progress())

	var result: Dictionary = world.try_warp()
	assert_true(result["ok"])
	assert_eq(world.map_id(), Vector2i(1, 2))
	assert_false(world.player_step_in_progress())
	assert_eq(world.player_step_offset_cells(), Vector2.ZERO)


func test_snapshot_ignores_transient_player_step() -> void:
	var world: Gen2WorldAPI = _world()
	assert_true(world.move(Vector2i.LEFT))
	assert_true(world.player_step_in_progress())
	var mid_step: Dictionary = world.snapshot().to_dict()

	_finish_player_step(world)
	assert_false(world.player_step_in_progress())
	var finished: Dictionary = world.snapshot().to_dict()

	# The snapshot is identical whether captured mid-step or after it
	# finishes: nothing about the transient offset reaches it.
	assert_eq(mid_step, finished)

	var restored: Gen2WorldAPI = Gen2WorldAPI.open_snapshot(
		GameData.open_directory(_directory), world.snapshot()
	)
	assert_not_null(restored)
	assert_false(restored.player_step_in_progress())
	assert_eq(restored.player_cell, Vector2i(7, 6))


## The fixture's single object stands still. These tests hand it a wandering
## template so the data-driven driver has something to decide about.
## The player stands three cells from the fixture's object, because
## `IsObjectMovingOffEdgeOfScreen` refuses a step off the ten by nine cells the
## screen shows and the object sits at (5, 6).
func _wandering_world(
	movement: int = Gen2WorldObject.MOVEMENT_WANDER, x_radius: int = 2, y_radius: int = 2,
	start: Vector2i = Vector2i(8, 6)
) -> Gen2WorldAPI:
	var world: Gen2WorldAPI = _world(start)
	var object: Gen2WorldObject = world.objects[0]
	object.movement = movement
	object.x_radius = x_radius
	object.y_radius = y_radius
	object.restore_default_movement()
	return world


func _advance_object_frames(
	world: Gen2WorldAPI, frames: int, random: RandomNumberGenerator
) -> void:
	for _frame: int in frames:
		world.advance_object_steps_pass(random)


## Spends the frames the player's step still owes. Bounded rather than a while
## loop so a step that never ends fails the assertion after it instead of
## hanging the suite.
func _finish_player_step(world: Gen2WorldAPI) -> void:
	for _frame: int in 64:
		if not world.player_step_in_progress():
			return
		world.advance_player_step_pass()


func test_wander_object_commits_its_cell_and_eases_over_the_slow_step() -> void:
	var world: Gen2WorldAPI = _wandering_world()
	var object: Gen2WorldObject = world.objects[0]
	var random := RandomNumberGenerator.new()
	random.seed = 90210
	var start: Vector2i = object.cell

	# The first frame is the object's turn at the movement function.
	assert_true(world.advance_object_steps_pass(random))
	assert_true(object.is_stepping())
	# StepVectors' slow row is 16 frames, half the player's walking speed.
	assert_eq(object.step_passes_total, Gen2WorldAPI.STEP_PASSES_NPC_WALK)
	# The cell commits when the step starts, exactly as InitStep and the
	# player's own walk do; only the drawn offset trails behind it.
	assert_ne(object.cell, start)
	assert_eq(object.step_offset_cells(), Vector2(start - object.cell))

	# The deciding frame starts the step without spending one of its frames,
	# the way the source runs the movement function and the step function on
	# separate frames, so the full duration follows it.
	_advance_object_frames(world, Gen2WorldAPI.STEP_PASSES_NPC_WALK, random)
	assert_false(object.is_stepping())
	assert_eq(object.step_offset_cells(), Vector2.ZERO)
	assert_eq(abs(object.cell.x - start.x) + abs(object.cell.y - start.y), 1)


## CanObjectMoveInDirection's swimming branch: WillObjectBumpIntoLand refuses
## anything but WATER_TILE, where the not-swimming branch's
## WillObjectBumpIntoWater refuses anything but LAND_TILE.
func test_a_swimming_object_wants_water_where_every_other_object_wants_land() -> void:
	var world: Gen2WorldAPI = _world(Vector2i(8, 6))
	var object: Gen2WorldObject = world.objects[0]
	object.cell = Vector2i(11, 11)
	object.initial_cell = object.cell
	assert_eq(world.collision_permission_at(Vector2i(12, 11)), Gen2WorldCollision.WATER_TILE)
	assert_eq(world.collision_permission_at(Vector2i(11, 10)), Gen2WorldCollision.LAND_TILE)

	assert_false(object.is_swimming())
	assert_true(world.can_object_walk_to(Vector2i(11, 10), object, Vector2i.UP))
	assert_false(world.can_object_walk_to(Vector2i(12, 11), object, Vector2i.RIGHT))

	object.movement = Gen2WorldObject.MOVEMENT_SWIM_WANDER
	assert_true(object.is_swimming())
	assert_true(world.can_object_walk_to(Vector2i(12, 11), object, Vector2i.RIGHT))
	assert_false(world.can_object_walk_to(Vector2i(11, 10), object, Vector2i.UP))


## WillObjectRemainOnWater's big-object branch checks the two cells newly
## occupied by the moving edge, rather than only the destination anchor.
func test_a_big_object_checks_both_cells_on_its_new_edge() -> void:
	var world: Gen2WorldAPI = _world(Vector2i(8, 6))
	var object: Gen2WorldObject = world.objects[0]
	object.movement = Gen2WorldObject.MOVEMENT_BIGDOLL
	object.cell = Vector2i(10, 9)
	object.initial_cell = object.cell

	# Moving down adds (10,11) and (11,11). The fixture's latter cell is water;
	# the old one-cell check would incorrectly accept the anchor at (10,10).
	assert_false(world.can_object_walk_to(Vector2i(10, 10), object, Vector2i.DOWN))

	world.current_map.collision[11 * world.current_map.collision_width + 11] = 0
	assert_true(world.can_object_walk_to(Vector2i(10, 10), object, Vector2i.DOWN))


## SPRITEMOVEDATA_SWIM_WANDER was already listed as supported and advancing, so
## before the permission split it was asked to decide every frame and refused
## every frame. Its radius still holds: the source's own bug doc says swimming
## NPCs ignore it, but at these two pins both branches of
## CanObjectMoveInDirection reach the same HasObjectReachedMovementLimit.
func test_a_swim_wander_object_moves_across_its_pond_within_its_radius() -> void:
	# The player stands beside the pond so IsObjectMovingOffEdgeOfScreen, the
	# other refusal in CanObjectMoveInDirection, is not the thing under test.
	var world: Gen2WorldAPI = _world(Vector2i(10, 8))
	var object: Gen2WorldObject = world.objects[0]
	object.cell = Vector2i(11, 11)
	object.initial_cell = object.cell
	object.movement = Gen2WorldObject.MOVEMENT_SWIM_WANDER
	object.x_radius = 1
	object.y_radius = 1
	var random := RandomNumberGenerator.new()
	random.seed = 90210

	var visited: Dictionary = {object.cell: true}
	for _frame: int in 1024:
		world.advance_object_steps_pass(random)
		visited[object.cell] = true
	assert_eq(
		visited.keys().size(), 2,
		"a swimming object should reach both pond cells and neither bank: %s" % [visited.keys()]
	)
	assert_true(visited.has(Vector2i(11, 11)))
	assert_true(visited.has(Vector2i(12, 11)))


func test_wander_object_waits_its_rolled_idle_before_deciding_again() -> void:
	var world: Gen2WorldAPI = _wandering_world()
	var object: Gen2WorldObject = world.objects[0]
	var random := RandomNumberGenerator.new()
	random.seed = 4242

	_advance_object_frames(world, 1 + Gen2WorldAPI.STEP_PASSES_NPC_WALK, random)
	assert_false(object.is_stepping())
	# The step's final frame rolls the next wait, exactly as
	# StepFunction_ContinueWalk jumps to RandomStepDuration_Slow. That mask is
	# $7F, so the wait never exceeds 127 frames.
	assert_true(object.is_idle())
	assert_true(object.idle_passes_remaining <= Gen2WorldAPI.IDLE_MASK_SLOW)

	var resting_cell: Vector2i = object.cell
	var idle_frames: int = object.idle_passes_remaining
	_advance_object_frames(world, idle_frames, random)
	assert_eq(object.cell, resting_cell)
	assert_false(object.is_idle())


func test_blocked_wander_object_keeps_its_cell_and_waits() -> void:
	# A radius of zero leaves every neighbouring cell outside the object's
	# bounds, which is the source's blocked branch.
	var world: Gen2WorldAPI = _wandering_world(Gen2WorldObject.MOVEMENT_WANDER, 0, 0)
	var object: Gen2WorldObject = world.objects[0]
	var random := RandomNumberGenerator.new()
	random.seed = 77
	var start: Vector2i = object.cell

	# InitStep writes the facing before CanObjectMoveInDirection refuses, so the
	# driver still reports a drawing change on the frame the step is blocked.
	assert_true(world.advance_object_steps_pass(random))
	assert_eq(object.cell, start)
	assert_false(object.is_stepping())
	# _RandomWalkContinue's .new_duration branch waits again rather than
	# retrying a direction on the very next frame.
	assert_true(object.is_idle())

	_advance_object_frames(world, 400, random)
	assert_eq(object.cell, start)


func test_wander_object_never_leaves_its_source_radius() -> void:
	var world: Gen2WorldAPI = _wandering_world(Gen2WorldObject.MOVEMENT_WANDER, 1, 1)
	var object: Gen2WorldObject = world.objects[0]
	var origin: Vector2i = object.initial_cell
	var random := RandomNumberGenerator.new()
	random.seed = 31337

	var strayed: Vector2i = Vector2i.MAX
	var visited: Dictionary = {}
	for _frame: int in 2000:
		world.advance_object_steps_pass(random)
		visited[object.cell] = true
		if abs(object.cell.x - origin.x) > 1 or abs(object.cell.y - origin.y) > 1:
			strayed = object.cell
			break
	assert_eq(strayed, Vector2i.MAX, "object left its radius")
	# The same run has to prove the object actually wandered, or a driver that
	# never moved anything would pass the bound above.
	assert_gt(visited.size(), 1, "object never moved")


## `MovementFunction_SpinCounterclockwise` and `_SpinClockwise`: sixteen passes
## on the row's own facing, then the next one out of the table, for ever.
## Measured against a real cartridge at 32 hardware frames a facing.
func test_fixed_spin_templates_walk_their_own_facing_table() -> void:
	for movement: int in [
		Gen2WorldObject.MOVEMENT_SPINCOUNTERCLOCKWISE,
		Gen2WorldObject.MOVEMENT_SPINCLOCKWISE,
	]:
		var world: Gen2WorldAPI = _wandering_world(movement)
		var object: Gen2WorldObject = world.objects[0]
		var random := RandomNumberGenerator.new()
		random.seed = 3
		var start: Vector2i = object.cell
		var table: Array = Gen2WorldObject.SPIN_NEXT_FACING[movement]

		assert_eq(object.facing, Gen2WorldSprite.FACING_LEFT \
			if movement == Gen2WorldObject.MOVEMENT_SPINCOUNTERCLOCKWISE \
			else Gen2WorldSprite.FACING_RIGHT)
		for turn: int in 8:
			var before: int = object.facing
			_advance_object_frames(world, Gen2WorldObject.SPIN_HOLD_PASSES, random)
			assert_eq(object.facing, before, "turned early on turn %d" % turn)
			_advance_object_frames(world, 1, random)
			assert_eq(object.facing, int(table[before]))
		assert_eq(object.cell, start)
		assert_false(object.is_stepping())


## `MovementFunction_RandomSpinFast` rerolls a repeat onto the opposite facing,
## so the drawing changes on every one of its waits.
func test_the_fast_random_spin_never_repeats_a_facing() -> void:
	var world: Gen2WorldAPI = _wandering_world(Gen2WorldObject.MOVEMENT_SPINRANDOM_FAST)
	var object: Gen2WorldObject = world.objects[0]
	var random := RandomNumberGenerator.new()
	random.seed = 99

	var facings: Dictionary = {}
	for _turn: int in 200:
		var before: int = object.facing
		while object.tick_idle():
			pass
		world.advance_object_steps_pass(random)
		assert_ne(object.facing, before)
		facings[object.facing] = true
	assert_eq(facings.size(), 4, "the reroll must still reach all four facings")


## `SetFacingBounce`: eight passes on `Facings`' down row and eight on its up
## row, which for a mon icon are the icon's two drawings. Measured against a
## real cartridge at 16 hardware frames a drawing.
func test_a_bouncing_object_alternates_the_two_icon_rows() -> void:
	var world: Gen2WorldAPI = _wandering_world(Gen2WorldObject.MOVEMENT_POKEMON)
	var object: Gen2WorldObject = world.objects[0]
	var random := RandomNumberGenerator.new()
	random.seed = 1
	var start: Vector2i = object.cell

	assert_eq(object.facing, Gen2WorldSprite.FACING_DOWN)
	for _step: int in 7:
		world.advance_object_steps_pass(random)
		assert_eq(object.facing, Gen2WorldSprite.FACING_DOWN)
	assert_true(world.advance_object_steps_pass(random))
	assert_eq(object.facing, Gen2WorldSprite.FACING_UP)
	for _step: int in 7:
		world.advance_object_steps_pass(random)
		assert_eq(object.facing, Gen2WorldSprite.FACING_UP)
	world.advance_object_steps_pass(random)
	assert_eq(object.facing, Gen2WorldSprite.FACING_DOWN)
	assert_eq(object.cell, start)
	assert_false(object.is_stepping())


## `IsObjectMovingOffEdgeOfScreen`, the refusal beside the movement radius: an
## object may not step off the ten by nine cells the screen shows, whatever its
## radius allows. Measured against a real cartridge.
func test_an_object_refuses_a_step_off_the_screen() -> void:
	var world: Gen2WorldAPI = _wandering_world(
		Gen2WorldObject.MOVEMENT_WALK_LEFT_RIGHT, 3, 0
	)
	var object: Gen2WorldObject = world.objects[0]
	var random := RandomNumberGenerator.new()
	random.seed = 12

	# The object sits at (5, 6) and the player at (8, 6), so the band's left
	# half is four columns out and the right half is not.
	var visited: Dictionary = {}
	for _frame: int in 4000:
		world.advance_object_steps_pass(random)
		visited[object.cell.x] = true
	assert_true(visited.has(4), "the object never reached the near edge")
	assert_false(visited.has(3), "the object stepped off the screen")


func test_spin_templates_turn_without_starting_a_step() -> void:
	for movement: int in [
		Gen2WorldObject.MOVEMENT_SPINRANDOM_SLOW, Gen2WorldObject.MOVEMENT_SPINRANDOM_FAST,
	]:
		var world: Gen2WorldAPI = _wandering_world(movement)
		var object: Gen2WorldObject = world.objects[0]
		var random := RandomNumberGenerator.new()
		random.seed = 8
		var start: Vector2i = object.cell

		_advance_object_frames(world, 200, random)
		# MovementFunction_RandomSpinSlow and _Fast set a facing and wait; they
		# never call InitStep, so a spinning object has no step to interpolate.
		assert_eq(object.cell, start)
		assert_false(object.is_stepping())
		var mask: int = Gen2WorldAPI.IDLE_MASK_SLOW \
			if movement == Gen2WorldObject.MOVEMENT_SPINRANDOM_SLOW else Gen2WorldAPI.IDLE_MASK_FAST
		assert_true(object.idle_passes_remaining <= mask)


func test_standing_objects_are_never_moved_by_the_driver() -> void:
	var world: Gen2WorldAPI = _world(Vector2i(12, 10))
	var object: Gen2WorldObject = world.objects[0]
	var random := RandomNumberGenerator.new()
	random.seed = 5
	var start: Vector2i = object.cell
	var facing: int = object.facing

	for _frame: int in 300:
		assert_false(world.advance_object_steps_pass(random))
	assert_eq(object.cell, start)
	assert_eq(object.facing, facing)


## One call, one frame. The stall cap is the pump's
## (tests/integration/test_world_frame_pump.gd), so this driver cannot be handed
## a hundred frames by a slow host either.
func test_object_driver_spends_exactly_one_frame_per_call() -> void:
	var world: Gen2WorldAPI = _wandering_world()
	var object: Gen2WorldObject = world.objects[0]
	var random := RandomNumberGenerator.new()
	random.seed = 90210

	# The deciding frame starts the step without spending one of its frames.
	assert_true(world.advance_object_steps_pass(random))
	assert_eq(object.step_passes_remaining, Gen2WorldAPI.STEP_PASSES_NPC_WALK)
	for _frame: int in 4:
		assert_true(world.advance_object_steps_pass(random))
	assert_eq(
		object.step_passes_remaining, Gen2WorldAPI.STEP_PASSES_NPC_WALK - 4
	)


func test_object_steps_do_not_survive_a_map_transition() -> void:
	var world: Gen2WorldAPI = _wandering_world(
		Gen2WorldObject.MOVEMENT_WANDER, 2, 2, Vector2i(6, 6)
	)
	var random := RandomNumberGenerator.new()
	random.seed = 90210
	var object: Gen2WorldObject = world.objects[0]
	# The player stands on the warp beside this object, so its first rolled
	# direction may be blocked. Run until a step is genuinely in flight.
	for _frame: int in 600:
		if object.is_stepping():
			break
		world.advance_object_steps_pass(random)
	assert_true(object.is_stepping())

	var result: Dictionary = world.try_warp()
	assert_true(result["ok"])
	assert_eq(world.map_id(), Vector2i(1, 2))
	for loaded: Gen2WorldObject in world.objects:
		assert_false(loaded.is_stepping())
		assert_eq(loaded.step_offset_cells(), Vector2.ZERO)


func test_object_movement_does_not_disturb_the_other_random_streams() -> void:
	var world: Gen2WorldAPI = _wandering_world()
	var script_random := RandomNumberGenerator.new()
	script_random.seed = 1000
	world.script_random = script_random
	var schedule_random := RandomNumberGenerator.new()
	schedule_random.seed = 2000
	world.schedule_random = schedule_random

	var object_random := RandomNumberGenerator.new()
	object_random.seed = 3000
	_advance_object_frames(world, 500, object_random)

	# Watching an NPC wander for hundreds of frames must not shift the next
	# encounter, phone or script roll by a single draw.
	var expected_script := RandomNumberGenerator.new()
	expected_script.seed = 1000
	assert_eq(script_random.randi(), expected_script.randi())
	var expected_schedule := RandomNumberGenerator.new()
	expected_schedule.seed = 2000
	assert_eq(schedule_random.randi(), expected_schedule.randi())


func test_object_driver_ignores_a_missing_generator() -> void:
	var world: Gen2WorldAPI = _wandering_world()
	var object: Gen2WorldObject = world.objects[0]
	var start: Vector2i = object.cell
	assert_false(world.advance_object_steps_pass(null))
	assert_eq(object.cell, start)
	assert_false(object.is_stepping())


func test_follower_carries_the_player_walk_step_offset() -> void:
	RomCache.write_json(RomCache.world_scripts_path(_directory), {
		"48:6080": [0x70, 0, 2, 0x91],
	})
	var data: GameData = GameData.open_directory(_directory)
	data.world_map(1, 1).events["coord_events"][0]["script"] = 0x6080
	var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(8, 6))
	assert_eq(world.dispatch_script_events(Vector2i(7, 6))[0]["status"], &"complete")
	assert_true(world.move(Vector2i.LEFT))

	var follower: Gen2WorldObject = world.objects[0]
	assert_eq(follower.cell, Vector2i(6, 6))
	# A follower keeps the player's pace, not the slower wandering one.
	assert_true(follower.is_stepping())
	assert_eq(follower.step_passes_total, Gen2WorldAPI.STEP_PASSES_WALK)
	# The follower moved right, into the cell the player left, so it is drawn
	# one cell to the left of its committed cell as the step begins.
	assert_eq(follower.step_offset_cells(), Vector2(-1.0, 0.0))


func test_script_object_visibility_changes_rendering_and_occupancy() -> void:
	var world: Gen2WorldAPI = _world(Vector2i(8, 6))
	var result: Array = world.dispatch_events(Vector2i(5, 6), true)
	assert_eq(result.size(), 1)
	assert_eq(result[0]["status"], &"complete")
	assert_eq(result[0]["events"][0]["type"], &"object_visibility")
	assert_eq(world.visible_objects().size(), 0)
	assert_true(world.can_walk_to(Vector2i(5, 6)))


func test_event_flags_hide_objects_from_rendering_occupancy_and_dispatch() -> void:
	var world: Gen2WorldAPI = _world(Vector2i(8, 6))
	assert_eq(world.dispatch_events(Vector2i(5, 6)).size(), 1)
	assert_false(world.can_walk_to(Vector2i(5, 6)))

	## `LoadObjectMasks` reads the flag once a map load and nothing re-tests it
	## while the map is up, so writing it moves nothing on its own. That is why
	## `appear` and `disappear` exist and edit the struct themselves.
	world.set_event_flag(7)
	assert_eq(world.visible_objects().size(), 1)
	assert_not_null(world.object_at(Vector2i(5, 6)))
	assert_false(world.can_walk_to(Vector2i(5, 6)))

	var reloaded: Gen2WorldAPI = Gen2WorldAPI.open_snapshot(world.data, world.snapshot())
	assert_eq(reloaded.visible_objects().size(), 0)
	assert_null(reloaded.object_at(Vector2i(5, 6)))
	assert_true(reloaded.can_walk_to(Vector2i(5, 6)))
	assert_eq(reloaded.dispatch_events(Vector2i(5, 6)).size(), 0)

	world.clear_event_flag(7)
	assert_eq(world.visible_objects().size(), 1)
	assert_eq(world.dispatch_events(Vector2i(5, 6)).size(), 1)


func test_a_map_entry_masks_on_the_flags_its_own_callbacks_wrote() -> void:
	## `MapSetupScript_Warp` runs `HandleNewMap`'s `MAPCALLBACK_NEWMAP` before
	## `LoadMapObjects` calls `LoadObjectMasks`, so a flag the entry callback set
	## hides its object on that entry rather than on the next map load. Reading
	## the flag while the record is built instead is what put the bedroom's four
	## decorations on screen for a new game.
	var world: Gen2WorldAPI = _world(Vector2i(8, 6))
	assert_eq(world.visible_objects().size(), 1)

	world.set_event_flag(7)
	var _entry: Array = world.dispatch_map_entry()
	assert_eq(world.visible_objects().size(), 0)
	assert_true(world.can_walk_to(Vector2i(5, 6)))
	assert_eq(world.dispatch_events(Vector2i(5, 6)).size(), 0)

	world.clear_event_flag(7)
	var _reentry: Array = world.dispatch_map_entry()
	assert_eq(world.visible_objects().size(), 1)


## `MapSetupScript_Warp` carries `LoadMapObjects`, so every warp owes its masks
## and not only the screen's first entry. Running them once at open is what left
## the player's bedroom carrying its four decoration objects, drawn as the
## `SPRITE_CHRIS` an unassigned variable sprite falls back to, on every map
## warped into after the screen had opened.
##
## `MapSetupScript_ReloadMap` deliberately carries neither `HandleNewMap` nor
## `LoadMapObjects`, so `reloadmapafterbattle` re-reads nothing.
func test_a_warp_runs_the_object_masks_the_map_it_landed_on_owes() -> void:
	var world: Gen2WorldAPI = _world(Vector2i(7, 6))
	var _entry: Array = world.dispatch_map_entry()
	## Staged on the map the warp lands on, before it is walked into, so the
	## warp's own setup is the only thing that can have masked it.
	var destination: Gen2WorldMap = world.data.world_map(1, 2)
	var event: Dictionary = (world.current_map.events["objects"][0] as Dictionary).duplicate()
	destination.events["objects"] = [event]
	world.set_event_flag(int(event["event_flag"]))

	assert_true(world.move(Vector2i.LEFT))
	assert_true(bool(world.try_warp().get("ok", false)))
	assert_true(world._object_masks_pending,
		"the map load owes its masks and its callbacks have not run yet")

	## `_apply_map` clears the temporary map-reload flags, so the flag is set on
	## the map that was landed on; what is proved here is that the masks are read
	## after the callbacks that map queued, not that a flag survives a warp.
	world.set_event_flag(int(event["event_flag"]))
	var _drained: Array = world.run_event_queue(false)
	assert_false(world._object_masks_pending, "and the drain spends them")
	assert_eq(world.visible_objects().size(), 0,
		"the map it landed on owes its own masks")


func test_event_dispatch_reports_decoded_records_without_running_scripts() -> void:
	var world: Gen2WorldAPI = _world(Vector2i(6, 6))
	var events: Array = world.dispatch_events()
	assert_eq(events.size(), 1)
	assert_eq(events[0]["kind"], &"warps")
	assert_eq(events[0]["destination"], 1)

	var coord_events: Array = world.dispatch_events(Vector2i(7, 6))
	assert_eq(coord_events.size(), 1)
	assert_eq(coord_events[0]["kind"], &"coord_events")
	assert_eq(coord_events[0]["script"], 0x6000)

	var object_events: Array = world.dispatch_events(Vector2i(5, 6))
	assert_eq(object_events[0]["kind"], &"objects")


func test_script_dispatch_pauses_for_text_then_commits_flags_atomically() -> void:
	var world: Gen2WorldAPI = _world(Vector2i(7, 6))
	var state: Gen2WorldState = world.state
	var waiting: Array = world.dispatch_script_events()
	assert_eq(waiting.size(), 1)
	assert_eq(waiting[0]["status"], &"waiting")
	assert_eq(waiting[0]["event"]["type"], &"text")
	assert_eq(waiting[0]["event"]["text"], "AB")
	assert_false(state.is_event_flag_active(7))

	var completed: Array = world.run_event_queue(true)
	assert_eq(completed.size(), 1)
	assert_eq(completed[0]["status"], &"complete")
	assert_true(state.is_event_flag_active(7))


func test_standard_script_jump_and_call_use_the_imported_pointer_table() -> void:
	var data: GameData = GameData.open_directory(_directory)
	var standard: Dictionary = data.world_standard_script(0)
	assert_eq(standard["bank"], 48)
	assert_eq(standard["address"], 0x6020)
	assert_eq(standard["data"], PackedByteArray([0x4C, 0x00, 0x70, 0x91]))

	for opcode: int in [Gen2WorldScript.JUMPSTD, Gen2WorldScript.CALLSTD]:
		var request: Dictionary = {"kind": &"test", "bank": 48, "script": 0x6025}
		var scripts: Dictionary = {
			"48:6025": [opcode, 0, 0, 0x91],
		}
		RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
		data = GameData.open_directory(_directory)
		var runner: Gen2WorldScriptRunner = Gen2WorldScriptRunner.begin(
			data, Gen2WorldState.new(), request
		)
		var waiting: Dictionary = runner.advance()
		assert_eq(waiting["status"], &"waiting")
		assert_eq(waiting["event"]["text"], "AB")
		var completed: Dictionary = runner.advance(true)
		assert_eq(completed["status"], &"complete")


func test_script_failure_does_not_commit_staged_state() -> void:
	var data: GameData = GameData.open_directory(_directory)
	RomCache.write_json(RomCache.world_scripts_path(_directory), {
		"48:6008": [0x33, 8, 0, 0xFE],
	})
	# The current GameData was opened before the replacement, so use a fresh API.
	data = GameData.open_directory(_directory)
	var map: Gen2WorldMap = data.world_map(1, 1)
	map.events["coord_events"][0]["script"] = 0x6008
	var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6))
	var result: Array = world.dispatch_script_events()
	assert_eq(result.size(), 1)
	assert_eq(result[0]["status"], &"failed")
	assert_eq(result[0]["reason"], &"unsupported_command")
	assert_false(world.event_flag_active(8))


func test_map_entry_dispatch_runs_the_current_map_callbacks() -> void:
	var world: Gen2WorldAPI = _world(Vector2i(8, 6))
	var result: Array = world.dispatch_map_entry()
	assert_eq(result.size(), 1)
	assert_eq(result[0]["source"]["kind"], &"callback")
	assert_eq(world.state.map_scene(1, 1), 2)


## `MAPSETUP_ENTER` runs the scene script once, as part of the map load. A host
## that dispatches the same entry twice is dispatching twice, not entering
## twice: a replayed scene walks its `applymovement`s again, which is what put
## the Dragon Shrine's player through the north wall.
func test_a_second_dispatch_of_one_entry_does_not_run_the_scene_again() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	# addval 1, so a second run would be visible in the flag it never sets.
	scripts["48:6190"] = [Gen2WorldScript.SETEVENT, 13, 0, Gen2WorldScript.END]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)
	var target_map: Gen2WorldMap = data.world_map(1, 2)
	target_map.scripts["callbacks"] = []
	target_map.scripts["scenes"] = [{"id": 0, "script": 0x6190}]
	var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 2, Vector2i(2, 2))

	var first: Array = world.dispatch_map_entry()
	assert_eq(first.size(), 1)
	assert_eq(first[0]["source"]["kind"], &"scene")

	var again: Array = world.dispatch_map_entry()
	assert_true(again.is_empty(), "the entry was already dispatched")

	# A warp is a new entry, so the destination's own scene is armed again: the
	# guard is per entry, not once per world.
	world.state.set_event_flag(13, false)
	assert_true(bool(world.try_warp(Vector2i(2, 2)).get("ok", false)), "onto map 1/1")
	world.dispatch_map_entry()
	assert_true(bool(world.try_warp(Vector2i(6, 6)).get("ok", false)), "and back")
	var kinds: Array[StringName] = []
	for result: Dictionary in world.dispatch_map_entry():
		kinds.append(StringName((result.get("source", {}) as Dictionary).get("kind", &"")))
	assert_true(kinds.has(&"scene"), "a warp is a new entry")
	assert_true(world.event_flag_active(13))


func test_map_entry_runs_the_default_scene_and_coordinate_events_follow_scene_state() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:6050"] = [Gen2WorldScript.SETEVENT, 13, 0, Gen2WorldScript.END]
	scripts["48:6060"] = [Gen2WorldScript.SETEVENT, 14, 0, Gen2WorldScript.END]
	scripts["48:6070"] = [Gen2WorldScript.SETEVENT, 15, 0, Gen2WorldScript.END]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)
	var target_map: Gen2WorldMap = data.world_map(1, 2)
	target_map.scripts["callbacks"] = []
	target_map.scripts["scenes"] = [{"id": 0, "script": 0x6050}]
	var target: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 2, Vector2i(2, 2))
	var entry: Array = target.dispatch_map_entry()
	assert_eq(entry.size(), 1)
	assert_eq(entry[0]["source"]["kind"], &"scene")
	assert_true(target.event_flag_active(13))
	assert_eq(target.state.map_scene(1, 2), 0)

	var source_map: Gen2WorldMap = data.world_map(1, 1)
	source_map.scripts["scenes"] = [
		{"id": 0, "script": 0x6060}, {"id": 1, "script": 0x6060},
	]
	source_map.events["coord_events"] = [
		{"scene": 1, "x": 7, "y": 6, "script": 0x6070},
	]
	var default_scene: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6))
	assert_eq(default_scene.dispatch_script_events().size(), 0)
	var scene_one_state := Gen2WorldState.new({}, {"1:1": 1})
	var scene_one: Gen2WorldAPI = Gen2WorldAPI.open(
		data, 1, 1, Vector2i(7, 6), scene_one_state
	)
	var active: Array = scene_one.dispatch_script_events()
	assert_eq(active.size(), 1)
	assert_true(scene_one.event_flag_active(15))


func test_script_requests_supply_the_live_player_facing_to_readvar() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:6080"] = [
		Gen2WorldScript.READVAR, 0x09,
		Gen2WorldScript.IFEQUAL, Gen2WorldSprite.FACING_RIGHT, 0x90, 0x60,
		Gen2WorldScript.END,
	]
	scripts["48:6090"] = [Gen2WorldScript.SETEVENT, 22, 0, Gen2WorldScript.END]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)
	var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6))
	world.current_map.events["coord_events"][0]["script"] = 0x6080
	world.player_facing = Gen2WorldSprite.FACING_RIGHT
	var result: Array = world.dispatch_script_events()
	assert_eq(result.size(), 1)
	assert_eq(result[0]["status"], &"complete")
	assert_true(world.event_flag_active(22))


## Every gym does `setflag` on its badge, then `readvar VAR_BADGES`, then
## branches on the count in the same script (maps/MahoganyGym.asm's
## MahoganyGymActivateRockets). The cartridge has no staging, so the read sees
## the badge just awarded; counting committed flags answered one short and took
## the wrong branch, which left Mahogany's east exit shut for the whole game.
func test_readvar_badges_counts_a_badge_set_earlier_in_the_same_script() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:60A0"] = [
		Gen2WorldScript.SETFLAG, Gen2WorldState.ENGINE_ZEPHYRBADGE, 0,
		Gen2WorldScript.READVAR, 0x07,
		Gen2WorldScript.IFEQUAL, 2, 0xB0, 0x60,
		Gen2WorldScript.END,
	]
	scripts["48:60B0"] = [Gen2WorldScript.SETEVENT, 23, 0, Gen2WorldScript.END]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)
	## One badge already committed, so the staged one has to make it two.
	var state := Gen2WorldState.new()
	state.set_engine_flag(Gen2WorldState.ENGINE_HIVEBADGE)
	var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6), state)
	world.current_map.events["coord_events"][0]["script"] = 0x60A0

	var result: Array = world.dispatch_script_events()

	assert_eq(result.size(), 1)
	assert_eq(result[0]["status"], &"complete")
	assert_true(world.event_flag_active(23), "the two-badge branch was taken")
	assert_eq(world.state.badge_count(), 2)


func test_facing_interaction_commits_map_and_engine_flags_after_text() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:6160"] = [
		Gen2WorldScript.WRITETEXT, 0x00, 0x70,
		Gen2WorldScript.SETEVENT, 7, 0,
		Gen2WorldScript.SETFLAG, Gen2WorldState.ENGINE_HALL_OF_FAME, 0,
		Gen2WorldScript.END,
	]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)
	var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(6, 6))
	world.player_facing = Gen2WorldSprite.FACING_LEFT
	world.current_map.events["objects"][0]["script"] = 0x6160
	(world.objects[0] as Gen2WorldObject).event_script = 0x6160

	var waiting: Array = world.interact()
	assert_eq(waiting.size(), 1)
	assert_eq(waiting[0]["status"], &"waiting")
	assert_eq(waiting[0]["event"]["text"], "AB")
	assert_false(world.event_flag_active(7))
	assert_false(world.state.hall_of_fame())

	var completed: Array = world.run_event_queue(true)
	assert_eq(completed.size(), 1)
	assert_eq(completed[0]["status"], &"complete")
	assert_true(world.event_flag_active(7))
	assert_true(world.state.hall_of_fame())
	## Still standing there: the flag hides it on the next map load, not on the
	## `setevent` that wrote it, which is what `restored` below is.
	assert_eq(world.visible_objects().size(), 1)

	var restored: Gen2WorldAPI = Gen2WorldAPI.open_snapshot(data, world.snapshot())
	assert_not_null(restored)
	assert_true(restored.event_flag_active(7))
	assert_true(restored.state.hall_of_fame())
	assert_eq(restored.visible_objects().size(), 0)


## `Script_faceplayer` turns the object the talk is with, and the turn has to
## reach what is drawn on the frame it runs: the override alone leaves the
## object standing the way its event placed it until some later reload.
func test_faceplayer_turns_the_talked_object_toward_the_player() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:6190"] = [Gen2WorldScript.FACEPLAYER, Gen2WorldScript.END]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)
	var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(6, 6))
	world.player_facing = Gen2WorldSprite.FACING_LEFT
	var object: Gen2WorldObject = world.objects[0]
	object.facing = Gen2WorldSprite.FACING_DOWN
	world.current_map.events["objects"][0]["script"] = 0x6190
	object.event_script = 0x6190

	world.interact()
	assert_eq(
		(world.objects[0] as Gen2WorldObject).facing, Gen2WorldSprite.FACING_RIGHT,
		"the object faces the player it was talked to by"
	)


## `Script_jumptextfaceplayer` jumps to JumpTextFacePlayerScript, whose first
## command is `faceplayer`; `jumptext` and `farjumptext` enter the same script
## one command later and turn nothing. Most NPCs in either pin are the first.
func test_jumptextfaceplayer_turns_the_object_and_jumptext_does_not() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:61A0"] = [Gen2WorldScript.JUMPTEXTFACEPLAYER, 0x00, 0x70]
	scripts["48:61B0"] = [Gen2WorldScript.JUMPTEXT, 0x00, 0x70]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)
	for row: Array in [[0x61A0, Gen2WorldSprite.FACING_RIGHT], [0x61B0, Gen2WorldSprite.FACING_DOWN]]:
		var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(6, 6))
		world.player_facing = Gen2WorldSprite.FACING_LEFT
		var object: Gen2WorldObject = world.objects[0]
		object.facing = Gen2WorldSprite.FACING_DOWN
		world.current_map.events["objects"][0]["script"] = int(row[0])
		object.event_script = int(row[0])

		var waiting: Array = world.interact()
		assert_eq(waiting[0]["event"]["text"], "AB")
		assert_eq((world.objects[0] as Gen2WorldObject).facing, int(row[1]))


## `ApplyObjectFacing` refuses an object whose flags1 carries FIXED_FACING, which
## SPRITEMOVEDATA_STILL's row does: talked to, it keeps facing where it stood.
func test_faceplayer_leaves_a_still_object_facing_where_it_stood() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:61A0"] = [Gen2WorldScript.JUMPTEXTFACEPLAYER, 0x00, 0x70]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)
	data.world_map(1, 1).events["objects"][0]["movement"] = Gen2WorldObject.MOVEMENT_STILL
	data.world_map(1, 1).events["objects"][0]["script"] = 0x61A0
	var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(6, 6))
	world.player_facing = Gen2WorldSprite.FACING_LEFT
	world.interact()
	assert_eq((world.objects[0] as Gen2WorldObject).facing, Gen2WorldSprite.FACING_DOWN)


func test_background_events_honor_source_direction_and_conditional_pointer_records() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:6170"] = [Gen2WorldScript.SETEVENT, 11, 0, Gen2WorldScript.END]
	scripts["48:6180"] = [12, 0, 0x70, 0x61]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)
	var world := Gen2WorldAPI.open(data, 1, 1, Vector2i(8, 6))
	world.current_map.events["bg_events"] = [
		{"x": 9, "y": 6, "type": Gen2WorldAPI.BGEVENT_RIGHT, "script": 0x6170},
		{"x": 8, "y": 5, "type": Gen2WorldAPI.BGEVENT_IFSET, "script": 0x6180},
	]

	world.player_facing = Gen2WorldSprite.FACING_UP
	assert_true(world.interact().is_empty())
	world.player_facing = Gen2WorldSprite.FACING_RIGHT
	var direct: Array = world.interact()
	assert_eq(direct.size(), 1)
	assert_eq(direct[0]["status"], &"complete")
	assert_true(world.event_flag_active(11))

	world.player_facing = Gen2WorldSprite.FACING_UP
	assert_eq(world.dispatch_events(Vector2i(8, 5)).size(), 0)
	world.set_event_flag(12)
	assert_eq(world.dispatch_events(Vector2i(8, 5)).size(), 1)
	var conditional: Array = world.dispatch_events(Vector2i(8, 5), true)
	assert_eq(conditional.size(), 1)
	assert_true(world.event_flag_active(11))


## `NormalStep` calls `ShakeGrass` where it starts the step, and
## `MovementFunction_ShakingGrass` gives the temporary object one frame less
## than that step, so the rustle belongs to the step rather than to the cell.
func test_a_step_into_grass_takes_one_rustle_per_step() -> void:
	var data: GameData = GameData.open_directory(_directory)
	var world := Gen2WorldAPI.open(data, 1, 1, Vector2i(5, 11))
	assert_true(world.take_grass_rustles().is_empty(), "standing still shakes nothing")

	assert_true(bool(world.move_result(Vector2i.UP).get("ok", false)))
	var rustles: Array = world.take_grass_rustles()
	assert_eq(rustles.size(), 1)
	assert_eq(rustles[0]["object_index"], -1, "the player is index -1")
	assert_eq(rustles[0]["cell"], Vector2i(5, 10))
	assert_eq(rustles[0]["frames"], Gen2WorldAPI.STEP_PASSES_WALK - 1)
	assert_true(world.take_grass_rustles().is_empty(), "the flag is taken once")

	for _frame: int in Gen2WorldAPI.STEP_PASSES_WALK:
		world.advance_player_step_pass()
	assert_true(bool(world.move_result(Vector2i.UP).get("ok", false)))
	assert_true(world.take_grass_rustles().is_empty(), "the cell left behind is not grass")


## CheckTileEvent (engine/overworld/events.asm) runs warps, coord events, the
## step count and encounters. TryBGEvent is behind CheckAPressOW, so walking
## onto a background event's own cell runs nothing; only interact() reaches it.
func test_a_step_onto_a_background_event_runs_nothing() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:6178"] = [Gen2WorldScript.SETEVENT, 13, 0, Gen2WorldScript.END]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)
	var world := Gen2WorldAPI.open(data, 1, 1, Vector2i(8, 6))
	world.current_map.events["bg_events"] = [
		{"x": 8, "y": 6, "type": Gen2WorldAPI.BGEVENT_READ, "script": 0x6178},
	]

	assert_true(world.dispatch_script_events(Vector2i(8, 6)).is_empty())
	assert_false(world.event_flag_active(13))

	# The same record still answers an A press and explicit execution.
	world.player_facing = Gen2WorldSprite.FACING_UP
	world.player_cell = Vector2i(8, 7)
	assert_eq(world.interact().size(), 1)
	assert_true(world.event_flag_active(13))


func test_players_house_pc_special_is_a_host_request_and_returns_false_without_decoration_changes() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:6190"] = [Gen2WorldScript.SPECIAL, 29, 0, Gen2WorldScript.IFTRUE, 0x99, 0x61, Gen2WorldScript.END]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)
	var world := Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6))
	world.current_map.events["coord_events"][0]["script"] = 0x6190
	var waiting: Array = world.dispatch_script_events()
	assert_eq(waiting.size(), 1)
	assert_eq(waiting[0]["status"], &"waiting")
	assert_eq(world.pending_runtime_request()["kind"], &"pc_requested")

	var resumed: Array = world.complete_runtime_request({"ok": true, "script_value": 0})
	assert_eq(resumed.size(), 1)
	assert_eq(resumed[0]["status"], &"complete")
	assert_true(world.pending_runtime_request().is_empty())


func test_describedecoration_runs_locally_and_opens_only_the_town_map_host() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:6440"] = [Gen2WorldScript.raw_opcode(0x99), 0x00, Gen2WorldScript.END]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)
	var state := Gen2WorldState.new()
	state.set_maptile_decoration(&"poster", 0x10)
	var runner := Gen2WorldScriptRunner.begin(data, state, {
		"kind": &"test", "bank": 48, "script": 0x6440,
	})

	var text_pause: Dictionary = runner.advance()
	assert_eq(text_pause["status"], &"waiting", JSON.stringify(text_pause))
	assert_eq(text_pause["event"]["type"], &"text", JSON.stringify(text_pause))
	assert_eq(text_pause["event"]["text"], "It's the TOWN MAP.")
	var map_pause: Dictionary = runner.advance(true)
	assert_eq(map_pause["status"], &"waiting", JSON.stringify(map_pause))
	assert_eq(map_pause["event"]["type"], &"runtime_request", JSON.stringify(map_pause))
	assert_eq(map_pause["event"]["request"]["kind"], &"town_map_requested")
	assert_ne(map_pause["event"]["request"]["kind"], &"decoration_requested")
	var complete: Dictionary = runner.complete_runtime_request({"ok": true})
	assert_eq(complete["status"], &"complete", JSON.stringify(complete))


func test_other_describedecoration_variants_never_become_host_requests() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:6450"] = [Gen2WorldScript.raw_opcode(0x99), 0x00, Gen2WorldScript.END]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)
	for decoration: int in [0x11, 0x12, 0x13]:
		var state := Gen2WorldState.new()
		state.set_maptile_decoration(&"poster", decoration)
		var runner := Gen2WorldScriptRunner.begin(data, state, {
			"kind": &"test", "bank": 48, "script": 0x6450,
		})
		var text_pause: Dictionary = runner.advance()
		assert_eq(text_pause["event"]["type"], &"text", JSON.stringify(text_pause))
		var result: Dictionary = runner.advance(true)
		assert_eq(result["status"], &"complete", JSON.stringify(result))


func test_every_describedecoration_target_is_resolved_without_a_host_request() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	var addresses: Array[int] = []
	for description: int in 5:
		var address: int = 0x6460 + description * 0x10
		addresses.append(address)
		scripts["48:%04X" % address] = [
			Gen2WorldScript.raw_opcode(0x99), description, Gen2WorldScript.END,
		]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)
	for description: int in 5:
		var state := Gen2WorldState.new()
		state.set_maptile_decoration(&"poster", 0x11)
		var runner := Gen2WorldScriptRunner.begin(data, state, {
			"kind": &"test", "bank": 48, "script": addresses[description],
		})
		assert_eq(runner.advance()["event"]["type"], &"text")
		var result: Dictionary = runner.advance(true)
		assert_eq(result["status"], &"complete", JSON.stringify(result))


func test_pokemon_center_pc_special_stages_the_pokemon_center_mode() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:6195"] = [
		Gen2WorldScript.SPECIAL, Gen2WorldScriptRunner.SPECIAL_POKEMON_CENTER_PC, 0,
		Gen2WorldScript.END,
	]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)
	var world := Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6))
	world.current_map.events["coord_events"][0]["script"] = 0x6195
	var waiting: Array = world.dispatch_script_events()
	assert_eq(waiting.size(), 1)
	assert_eq(waiting[0]["status"], &"waiting")
	assert_eq(world.pending_runtime_request()["kind"], &"pc_requested")
	assert_eq(world.pending_runtime_request()["values"]["mode"], &"pokemon_center")

	var resumed: Array = world.complete_runtime_request({"ok": true, "script_value": 0})
	assert_eq(resumed.size(), 1)
	assert_eq(resumed[0]["status"], &"complete")


func test_readvar_partycount_reads_the_set_party_summary() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:6320"] = [
		Gen2WorldScript.READVAR, 0x01,
		Gen2WorldScript.IFEQUAL, 2, 0x30, 0x63,
		Gen2WorldScript.END,
	]
	scripts["48:6330"] = [Gen2WorldScript.SETEVENT, 41, 0, Gen2WorldScript.END]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)
	var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6))
	world.set_party_summary(2, false)
	world.current_map.events["coord_events"][0]["script"] = 0x6320
	var result: Array = world.dispatch_script_events()
	assert_eq(result.size(), 1)
	assert_eq(result[0]["status"], &"complete", JSON.stringify(result))
	assert_true(world.event_flag_active(41))


## `DisplayUnownWords` draws the word a chamber wall spells and holds on
## `JoyWaitAorB`; the `setval` in front of it is which word. The script carries
## on into `closetext` once the box is acknowledged, and an index the table does
## not have refuses rather than drawing a blank box.
func test_the_unown_wall_special_says_the_word_its_setval_names() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:63B0"] = [
		Gen2WorldScript.SETVAL, 2,
		Gen2WorldScript.SPECIAL, Gen2WorldScriptRunner.SPECIAL_DISPLAY_UNOWN_WORDS, 0x00,
		Gen2WorldScript.END,
	]
	scripts["48:63C0"] = [
		Gen2WorldScript.SETVAL, 9,
		Gen2WorldScript.SPECIAL, Gen2WorldScriptRunner.SPECIAL_DISPLAY_UNOWN_WORDS, 0x00,
		Gen2WorldScript.END,
	]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)
	var runner := Gen2WorldScriptRunner.begin(data, Gen2WorldState.new(), {
		"kind": &"test", "bank": 48, "script": 0x63B0,
	})
	var word: Dictionary = runner.advance()
	assert_eq(word["status"], &"waiting", JSON.stringify(word))
	assert_eq(word["event"]["type"], &"text")
	assert_eq(word["event"]["text"], "WALLC")
	assert_eq(runner.advance(true)["status"], &"complete")

	var refused := Gen2WorldScriptRunner.begin(data, Gen2WorldState.new(), {
		"kind": &"test", "bank": 48, "script": 0x63C0,
	})
	var failure: Dictionary = refused.advance()
	assert_eq(failure["status"], &"failed", JSON.stringify(failure))
	assert_eq(failure["reason"], &"unknown_unown_wall")


## `_GetVarAction.UnownCaught` counts `wUnownDex` up to its first empty slot.
## All three Ruins of Alph scientists and the Kabuto chamber's wall open with
## `readvar VAR_UNOWNCOUNT`, so an unsupported variable stops them talking.
func test_readvar_unowncount_counts_the_unown_dex() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:6390"] = [
		Gen2WorldScript.READVAR, 0x0E,
		Gen2WorldScript.IFEQUAL, 2, 0xA0, 0x63,
		Gen2WorldScript.END,
	]
	scripts["48:63A0"] = [Gen2WorldScript.SETEVENT, 44, 0, Gen2WorldScript.END]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)
	var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6))
	world.state.update_unown_dex(4)
	world.state.update_unown_dex(19)
	world.current_map.events["coord_events"][0]["script"] = 0x6390
	var result: Array = world.dispatch_script_events()
	assert_eq(result.size(), 1)
	assert_eq(result[0]["status"], &"complete", JSON.stringify(result))
	assert_true(world.event_flag_active(44))


func test_checkpoke_answers_the_party_summary_species_and_fails_without_one() -> void:
	# Route 39's TrainerPokefanmDerek and Route 43's PicnickerTiffany both ask
	# checkpoke before offering a phone number. Script_checkpoke searches
	# wPartySpecies (engine/overworld/scripting.asm).
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:6350"] = [
		Gen2WorldScript.CHECKPOKE, 25, # PIKACHU
		Gen2WorldScript.IFTRUE, 0x60, 0x63,
		Gen2WorldScript.END,
	]
	scripts["48:6360"] = [Gen2WorldScript.SETEVENT, 42, 0, Gen2WorldScript.END]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)

	var carrying: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6))
	carrying.set_party_summary(2, false, [25, 1] as Array[int])
	carrying.current_map.events["coord_events"][0]["script"] = 0x6350
	var found: Array = carrying.dispatch_script_events()
	assert_eq(found[0]["status"], &"complete", JSON.stringify(found))
	assert_true(carrying.event_flag_active(42))

	var without: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6))
	without.set_party_summary(2, false, [1, 4] as Array[int])
	without.current_map.events["coord_events"][0]["script"] = 0x6350
	var missing: Array = without.dispatch_script_events()
	assert_eq(missing[0]["status"], &"complete", JSON.stringify(missing))
	assert_false(without.event_flag_active(42))

	var unset: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6))
	unset.current_map.events["coord_events"][0]["script"] = 0x6350
	var failed: Array = unset.dispatch_script_events()
	assert_eq(failed[0]["status"], &"failed")
	assert_eq(failed[0]["reason"], &"missing_party_summary")


func test_disappear_writes_the_object_flag_the_same_script_can_check() -> void:
	# TeamRocketBaseB2F's third Electrode disappears itself and then checks all
	# three electrode events before running the script that ends the hideout, so
	# the flag has to be readable inside the same script the way Script_disappear
	# writes it.
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:6380"] = [
		Gen2WorldScript.raw_opcode(0x6D, true), 2, # disappear, first object
		Gen2WorldScript.CHECKEVENT, 0, 0,
		Gen2WorldScript.IFTRUE, 0x90, 0x63,
		Gen2WorldScript.END,
	]
	scripts["48:6390"] = [Gen2WorldScript.SETEVENT, 44, 0, Gen2WorldScript.END]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)
	var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6))
	var flag: int = (world.objects[0] as Gen2WorldObject).event_flag
	assert_gt(flag, 0, "the fixture's first object needs an event flag")
	scripts["48:6380"][3] = flag & 0xFF
	scripts["48:6380"][4] = flag >> 8
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)

	var reloaded: GameData = GameData.open_directory(_directory)
	var checked: Gen2WorldAPI = Gen2WorldAPI.open(reloaded, 1, 1, Vector2i(7, 6))
	checked.current_map.events["coord_events"][0]["script"] = 0x6380
	var result: Array = checked.dispatch_script_events()
	assert_eq(result[0]["status"], &"complete", JSON.stringify(result))
	assert_true(checked.event_flag_active(flag), JSON.stringify(result))
	assert_true(checked.event_flag_active(44), JSON.stringify(result))


func test_talking_to_a_beaten_trainer_clears_the_just_battled_flag_first() -> void:
	# LoadTrainer_continue clears wRunningTrainerBattleScript for every trainer
	# encounter (home/trainers.asm), so an after-battle script only stops at
	# endifjustbattled on the turn the battle happened. The Rocket hideout's two
	# password grunts put their setevent past that command
	# (maps/TeamRocketBaseB3F.asm, GruntF5Script and GruntM28Script).
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:6370"] = [
		Gen2WorldScript.raw_opcode(0x65, true), # endifjustbattled
		Gen2WorldScript.SETEVENT, 43, 0,
		Gen2WorldScript.END,
	]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)

	var battled: Gen2WorldState = Gen2WorldState.from_dict({"just_battled": true})
	assert_true(battled.just_battled())
	var talked := Gen2WorldScriptRunner.begin(data, battled, {
		"kind": &"trainer", "bank": 48, "script": 0x6370, "trainer_phase": &"after",
	})
	var talked_result: Dictionary = talked.advance()
	assert_eq(talked_result["status"], &"complete", JSON.stringify(talked_result))
	assert_true(battled.is_event_flag_active(43), JSON.stringify(talked_result))

	# A script that is not a trainer encounter still sees the committed flag.
	var plain: Gen2WorldState = Gen2WorldState.from_dict({"just_battled": true})
	var ordinary := Gen2WorldScriptRunner.begin(data, plain, {
		"kind": &"test", "bank": 48, "script": 0x6370,
	})
	var ordinary_result: Dictionary = ordinary.advance()
	assert_eq(ordinary_result["status"], &"complete", JSON.stringify(ordinary_result))
	assert_false(plain.is_event_flag_active(43), JSON.stringify(ordinary_result))


func test_crystal_opcodes_past_verbosegiveitemvar_normalize_two_lower() -> void:
	# Crystal's stream inserts two commands pokegold does not have: farjumptext
	# at $52 and verbosegiveitemvar at $9f (macros/scripts/events.asm). So
	# Crystal is one ahead from $53 and two ahead from $a0.
	assert_eq(Gen2WorldScript.source_opcode(0x9E, true), 0x9D) # verbosegiveitem
	assert_eq(Gen2WorldScript.source_opcode(0xA0, true), 0x9E) # swarm
	assert_eq(Gen2WorldScript.source_opcode(0xA1, true), 0x9F) # halloffame
	assert_eq(Gen2WorldScript.source_opcode(0xA3, true), 0xA1) # warpfacing
	assert_eq(Gen2WorldScript.source_opcode(0xA1, false), 0xA1)
	assert_eq(Gen2WorldScript.raw_opcode(0x9D, true), 0x9E)
	assert_eq(Gen2WorldScript.raw_opcode(0x9E, true), 0xA0)
	assert_eq(Gen2WorldScript.raw_opcode(0x9F, true), 0xA1)
	assert_eq(Gen2WorldScript.raw_opcode(0x9F, false), 0x9F)
	# Crystal's swarm carries a flag byte pokegold's omits, so the widths differ
	# even though both name the same command.
	assert_eq(Gen2WorldScript.command_width(0xA0, true), 4)
	assert_eq(Gen2WorldScript.command_width(0x9E, false), 3)
	assert_eq(Gen2WorldScript.command_width(0x9F, true), 3) # verbosegiveitemvar
	assert_eq(Gen2WorldScript.command_width(0xA3, true), 6) # warpfacing
	assert_eq(Gen2WorldScript.command_name(0xA0, true), &"swarm")
	assert_eq(Gen2WorldScript.command_name(0xA1, true), &"halloffame")
	assert_eq(Gen2WorldScript.command_name(0x9F, true), &"verbosegiveitemvar")


func test_readvar_partycount_fails_without_a_party_summary() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:6340"] = [Gen2WorldScript.READVAR, 0x01, Gen2WorldScript.END]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)
	var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6))
	world.current_map.events["coord_events"][0]["script"] = 0x6340
	var result: Array = world.dispatch_script_events()
	assert_eq(result.size(), 1)
	assert_eq(result[0]["status"], &"failed")
	assert_eq(result[0]["reason"], &"missing_party_summary")


func test_heal_machine_anim_special_emits_presentation_event_without_state_change() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:6350"] = [
		Gen2WorldScript.SETVAL, 0,
		Gen2WorldScript.SPECIAL, Gen2WorldScriptRunner.SPECIAL_HEAL_MACHINE_ANIM, 0,
		Gen2WorldScript.END,
	]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)
	var world := Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6))
	world.current_map.events["coord_events"][0]["script"] = 0x6350
	var result: Array = world.dispatch_script_events()
	assert_eq(result.size(), 1)
	assert_eq(result[0]["status"], &"complete", JSON.stringify(result))
	assert_eq(
		_event_value(result[0]["events"], &"presentation_special_applied", "kind"),
		&"heal_machine_anim",
		JSON.stringify(result),
	)
	assert_eq(
		int(_event_value(result[0]["events"], &"presentation_special_applied", "machine_type")),
		0,
		JSON.stringify(result),
	)
	assert_false(world.event_flag_active(0))
	## `ld a, [wPartyCount] / and a / ret z`: with no party the routine returns
	## before it has loaded a tile, so it spends no frame and no sound.
	assert_eq(
		_event_value(result[0]["events"], &"presentation_special_applied", "sounds"), []
	)


## `CelebiShrineEvent` holds the script for its own loop: one `DelayFrame` on
## the way in and two frames a pass, and `CelebiEvent_CountDown` reads its
## counter before decrementing, so the pass that reads zero is spent as well.
func test_the_celebi_shrine_event_waits_for_the_loop_it_runs() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:6360"] = [
		Gen2WorldScript.SPECIAL, Gen2WorldScriptRunner.SPECIAL_CELEBI_SHRINE_EVENT, 0,
		Gen2WorldScript.END,
	]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)
	var runner := Gen2WorldScriptRunner.begin(data, Gen2WorldState.new(), {
		"kind": &"test", "bank": 48, "script": 0x6360,
	})
	var result: Dictionary = runner.advance()
	assert_eq(result["status"], &"waiting", JSON.stringify(result))
	assert_eq(StringName(result["event"]["kind"]), &"celebi_shrine")
	assert_eq(int(result["event"]["frames"]), 323, JSON.stringify(result))


## `.HallOfFame`'s sequence is the only one that differs: two effects around
## `.FlashPalettes8Times` where the other two start `MUSIC_HEAL` under it.
func test_heal_machine_sounds_follow_the_sequence_the_machine_type_selects() -> void:
	var centre: Array = Gen2WorldScriptRunner.heal_machine_sounds(0, 3)
	assert_eq(centre.size(), 4)
	for ball: int in 3:
		assert_eq(int(centre[ball]["frame"]), ball * 30)
		assert_eq(
			int(centre[ball]["index"]),
			Gen2Sfx.SFX_SECOND_PART_OF_ITEMFINDER,
		)
	assert_eq(StringName(centre[3]["kind"]), &"music")
	assert_eq(int(centre[3]["frame"]), 90)

	var hall: Array = Gen2WorldScriptRunner.heal_machine_sounds(
		Gen2WorldScriptRunner.HEAL_MACHINE_HALL_OF_FAME, 1
	)
	assert_eq(
		[int(hall[1]["frame"]), int(hall[1]["index"])],
		[30, Gen2Sfx.SFX_GAME_FREAK_LOGO_GS],
	)
	## `WaitSFX` between the two is not spent, like the world's other two.
	assert_eq(
		[int(hall[2]["frame"]), int(hall[2]["index"])],
		[110, Gen2Sfx.SFX_BOOT_PC],
	)


## `ItemFinder.ItemfinderSound`: four passes of two `WaitPlaySFX`, so eight
## entries that wait on the channels rather than on a frame count. The other
## branch, `.Script_FoundNothing`, has no `callasm` at all.
func test_the_itemfinder_sounds_are_eight_waited_effects_in_pairs() -> void:
	var sounds: Array = Gen2WorldScriptRunner.itemfinder_sounds()
	assert_eq(sounds.size(), Gen2WorldScriptRunner.ITEMFINDER_SFX_PASSES * 2)
	for index: int in sounds.size():
		var entry: Dictionary = sounds[index]
		assert_true(bool(entry["wait"]), "every one of them is a `WaitPlaySFX`")
		assert_false(entry.has("frame"), "and none is due on a count")
		assert_eq(
			int(entry["index"]),
			Gen2Sfx.SFX_TRANSACTION if index % 2 == 1 \
				else Gen2Sfx.SFX_SECOND_PART_OF_ITEMFINDER,
		)


func test_check_pokerus_special_reads_the_low_nibble_across_the_party_summary() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:6360"] = [
		Gen2WorldScript.SPECIAL, Gen2WorldScriptRunner.SPECIAL_CHECK_POKERUS, 0,
		Gen2WorldScript.IFTRUE, 0x70, 0x63,
		Gen2WorldScript.END,
	]
	scripts["48:6370"] = [Gen2WorldScript.SETEVENT, 42, 0, Gen2WorldScript.END]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)
	var infected := Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6))
	infected.set_party_summary(1, true)
	infected.current_map.events["coord_events"][0]["script"] = 0x6360
	var infected_result: Array = infected.dispatch_script_events()
	assert_eq(infected_result[0]["status"], &"complete", JSON.stringify(infected_result))
	assert_true(infected.event_flag_active(42))

	var clean_data: GameData = GameData.open_directory(_directory)
	var clean := Gen2WorldAPI.open(clean_data, 1, 1, Vector2i(7, 6))
	clean.set_party_summary(1, false)
	clean.current_map.events["coord_events"][0]["script"] = 0x6360
	var clean_result: Array = clean.dispatch_script_events()
	assert_eq(clean_result[0]["status"], &"complete", JSON.stringify(clean_result))
	assert_false(clean.event_flag_active(42))


func test_check_pokerus_special_fails_without_a_party_summary() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:6380"] = [
		Gen2WorldScript.SPECIAL, Gen2WorldScriptRunner.SPECIAL_CHECK_POKERUS, 0,
		Gen2WorldScript.END,
	]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)
	var world := Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6))
	world.current_map.events["coord_events"][0]["script"] = 0x6380
	var result: Array = world.dispatch_script_events()
	assert_eq(result.size(), 1)
	assert_eq(result[0]["status"], &"failed")
	assert_eq(result[0]["reason"], &"missing_party_summary")


func test_party_summary_round_trips_and_reaches_queued_script_requests() -> void:
	var world: Gen2WorldAPI = _world()
	assert_true(world.party_summary().is_empty())
	assert_true(world.set_party_summary(
		3, true, [25, 1] as Array[int], [[0x46], []], ["PIKA", "BULBASAUR"], [false, true],
		{}, [false, true]
	)["ok"])
	var expected: Dictionary = {
		"count": 3, "pokerus": true, "species": [25, 1],
		"moves": [[0x46], []], "names": ["PIKA", "BULBASAUR"], "eggs": [false, true],
		## Per slot beside the rest: a fainted Pokemon in slot 2 is a fact the
		## lead's own flag cannot carry.
		"fainted": [false, true],
	}
	assert_eq(world.party_summary(), expected)
	assert_false(world.set_party_summary(-1, false)["ok"])
	assert_eq(world.party_summary(), expected)
	world.clear_party_summary()
	assert_true(world.party_summary().is_empty())


func test_set_day_of_week_follows_the_source_selection_and_confirmation_flow() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:61A0"] = [
		Gen2WorldScript.SPECIAL, Gen2WorldScriptRunner.SPECIAL_SET_DAY_OF_WEEK, 0,
		Gen2WorldScript.WRITETEXT, 0x30, 0x70,
		Gen2WorldScript.END,
	]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	RomCache.write_json(RomCache.world_text_path(_directory), {
		"48:7030": [Gen2WorldScript.TEXT_START, 0x80, 0x81, Gen2WorldScript.TEXT_TERMINATOR],
	})
	var data: GameData = GameData.open_directory(_directory)
	var state := Gen2WorldState.new()
	var runner := Gen2WorldScriptRunner.begin(data, state, {
		"kind": &"test", "bank": 48, "script": 0x61A0,
		"clock": {"day": 2, "hour": 8, "minute": 15},
	})

	var menu: Dictionary = runner.advance()
	assert_eq(menu["status"], &"waiting")
	assert_eq(menu["event"]["type"], &"menu")
	## `SetDayOfWeek` shows one weekday between two arrows, not a seven-row list:
	## seven rows at `_InitVerticalMenuCursor`'s two-row step do not fit a screen.
	assert_eq(menu["event"]["menu_kind"], &"spinner")
	## `.WeekdayStrings`' own padding, which is what centres the name in the
	## nine-wide box `hlcoord 10, 5` places it in.
	assert_eq(menu["event"]["options"], [
		" SUNDAY", " MONDAY", " TUESDAY", "WEDNESDAY", "THURSDAY", " FRIDAY", "SATURDAY",
	])

	var confirmation_text: Dictionary = runner.advance(true, 3)
	assert_eq(confirmation_text["event"]["type"], &"text")
	assert_eq(confirmation_text["event"]["text"], "WEDNESDAY, is it?")
	var confirmation: Dictionary = runner.advance(true)
	assert_eq(confirmation["event"]["type"], &"choice")
	assert_eq(confirmation["event"]["choices"], [&"yes", &"no"])

	var text: Dictionary = runner.advance(true, 0)
	assert_eq(text["event"]["type"], &"text")
	assert_eq(text["event"]["text"], "AB")
	var complete: Dictionary = runner.advance(true)
	assert_eq(complete["status"], &"complete")
	assert_eq(complete["clock"], {"day": 3, "hour": 8, "minute": 15})


## `Script_yesorno` is `YesNoBox` drawn over the box `writetext` left open, and
## `Script_verticalmenu` is `_2DMenu` over the same box, so the question a choice
## answers is the last text the script wrote. Without it a host has nothing but
## the command's own name, which is how "yesorno" reached the screen.
func test_a_choice_carries_the_text_the_open_box_is_still_showing() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:6640"] = [
		Gen2WorldScript.WRITETEXT, 0x00, 0x70,
		Gen2WorldScript.YESORNO,
		Gen2WorldScript.END,
	]
	scripts["48:6650"] = [
		Gen2WorldScript.WRITETEXT, 0x00, 0x70,
		Gen2WorldScript.CLOSETEXT,
		Gen2WorldScript.YESORNO,
		Gen2WorldScript.END,
	]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)

	var runner := Gen2WorldScriptRunner.begin(data, Gen2WorldState.new(), {
		"kind": &"test", "bank": 48, "script": 0x6640,
	})
	assert_eq(runner.advance()["event"]["text"], "AB")
	var choice: Dictionary = runner.advance(true)
	assert_eq(choice["event"]["type"], &"choice")
	assert_eq(choice["event"]["text"], "AB", JSON.stringify(choice))

	var closed := Gen2WorldScriptRunner.begin(data, Gen2WorldState.new(), {
		"kind": &"test", "bank": 48, "script": 0x6650,
	})
	assert_eq(closed.advance()["event"]["text"], "AB")
	assert_eq(closed.advance(true)["event"]["text"], "")


## `Paragraph` clears the box at every `<PARA>`, so what a several-page text
## leaves for `YesNoBox` to stand over is its last page. Carrying the whole
## string put the opening lines of `MomGivesPokegearText` under `SetDayOfWeek`'s
## dial and of `ComeHomeForDSTText` under the phone question behind it.
func test_a_choice_over_a_paged_text_carries_that_text_s_last_page_alone() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:6644"] = [
		Gen2WorldScript.WRITETEXT, 0x40, 0x70,
		Gen2WorldScript.YESORNO,
		Gen2WorldScript.END,
	]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var text: Dictionary = RomCache.read_json(RomCache.world_text_path(_directory))
	text["48:7040"] = [
		Gen2WorldScript.TEXT_START, 0x80, 0x81,
		Gen2TextStream.CHAR_PARA, 0x82, 0x83,
		Gen2WorldScript.TEXT_TERMINATOR,
	]
	RomCache.write_json(RomCache.world_text_path(_directory), text)
	var data: GameData = GameData.open_directory(_directory)

	var runner := Gen2WorldScriptRunner.begin(data, Gen2WorldState.new(), {
		"kind": &"test", "bank": 48, "script": 0x6644,
	})
	assert_eq(
		runner.advance()["event"]["text"], "AB%sCD" % Gen2TextStream.PAGE_BREAK
	)
	var choice: Dictionary = runner.advance(true)
	assert_eq(choice["event"]["type"], &"choice")
	assert_eq(choice["event"]["text"], "CD", JSON.stringify(choice))


## `_GetVarAction.BoxFreeSpace` is `MONS_PER_BOX - [sBoxCount]`. Route 29's
## catching tutorial reads it before it hands a POKé BALL over, so an
## unsupported variable stops that NPC talking at all.
func test_readvar_boxspace_reads_the_party_summary_mirror() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:6660"] = [
		Gen2WorldScript.READVAR, 0x10,
		Gen2WorldScript.IFEQUAL, 14, 0x70, 0x66,
		Gen2WorldScript.END,
	]
	scripts["48:6670"] = [Gen2WorldScript.SETEVENT, 41, 0, Gen2WorldScript.END]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)

	var state := Gen2WorldState.new()
	var runner := Gen2WorldScriptRunner.begin(data, state, {
		"kind": &"test", "bank": 48, "script": 0x6660,
		"party": {"count": 1, "box_free_space": 14},
	})
	assert_eq(runner.advance()["status"], &"complete")
	assert_true(state.is_event_flag_active(41))

	var unmirrored := Gen2WorldScriptRunner.begin(data, Gen2WorldState.new(), {
		"kind": &"test", "bank": 48, "script": 0x6660,
	})
	var refused: Dictionary = unmirrored.advance()
	assert_eq(refused["status"], &"failed", JSON.stringify(refused))
	assert_eq(refused["reason"], &"missing_party_summary")


## `_GetVarAction`'s `.BoxFreeSpace` is `MONS_PER_BOX - [sBoxCount]`, and
## `sBoxCount` is the open box alone: a full one answers 0 with the other
## thirteen still empty, and CHANGE BOX is what the player is expected to do
## about it.
func test_box_free_space_answers_the_open_box_and_no_other() -> void:
	var save: Gen2SaveData = Gen2SaveData.new()
	assert_eq(save.box_free_space(), Gen2SaveBox.CAPACITY)
	for slot: int in Gen2SaveBox.CAPACITY:
		(save.boxes[0] as Gen2SaveBox).put(Gen2SaveMon.new())
	assert_eq(save.box_free_space(), 0, "box 1 is full and box 2 is not the open one")
	assert_false(bool(save.deposit_box_slot().get("ok", false)))
	save.current_box = 1
	assert_eq(save.box_free_space(), Gen2SaveBox.CAPACITY)
	assert_eq(int(save.deposit_box_slot()["box"]), 1)


func test_initial_dst_specials_publish_source_confirmation_text_and_commit_state() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:61B0"] = [
		Gen2WorldScript.SPECIAL, Gen2WorldScriptRunner.SPECIAL_INITIAL_SET_DST_FLAG, 0,
		Gen2WorldScript.YESORNO, Gen2WorldScript.END,
	]
	scripts["48:61C0"] = [
		Gen2WorldScript.SPECIAL, Gen2WorldScriptRunner.SPECIAL_INITIAL_CLEAR_DST_FLAG, 0,
		Gen2WorldScript.YESORNO, Gen2WorldScript.END,
	]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)

	var enabled := Gen2WorldScriptRunner.begin(data, Gen2WorldState.new(), {
		"kind": &"test", "bank": 48, "script": 0x61B0,
		"clock": {"day": 1, "hour": 10, "minute": 5},
	})
	var enabled_text: Dictionary = enabled.advance()
	assert_eq(enabled_text["event"]["text"], "10:05 AM DST,\nis that OK?")
	var enabled_choice: Dictionary = enabled.advance(true)
	assert_eq(enabled_choice["event"]["type"], &"choice")
	var enabled_result: Dictionary = enabled.advance(true, 0)
	assert_eq(enabled_result["status"], &"complete")
	assert_true(enabled_result["dst_enabled"])

	var disabled := Gen2WorldScriptRunner.begin(data, Gen2WorldState.new(), {
		"kind": &"test", "bank": 48, "script": 0x61C0,
		"clock": {"day": 1, "hour": 10, "minute": 5},
	})
	var disabled_text: Dictionary = disabled.advance()
	assert_eq(disabled_text["event"]["text"], "10:05 AM,\nis that OK?")
	var disabled_choice: Dictionary = disabled.advance(true)
	assert_eq(disabled_choice["event"]["type"], &"choice")
	var disabled_result: Dictionary = disabled.advance(true, 0)
	assert_eq(disabled_result["status"], &"complete")
	assert_false(disabled_result["dst_enabled"])


func test_restart_map_music_special_uses_the_audio_runtime_request() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:61D0"] = [
		Gen2WorldScript.SPECIAL, Gen2WorldScriptRunner.SPECIAL_RESTART_MAP_MUSIC, 0,
		Gen2WorldScript.END,
	]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)
	var runner := Gen2WorldScriptRunner.begin(data, Gen2WorldState.new(), {
		"kind": &"test", "bank": 48, "script": 0x61D0,
	})
	var waiting: Dictionary = runner.advance()
	assert_eq(waiting["event"]["type"], &"runtime_request")
	assert_eq(waiting["event"]["request"]["kind"], &"audio_requested")
	assert_eq(waiting["event"]["request"]["values"]["kind"], &"map_music")
	var complete: Dictionary = runner.complete_runtime_request({"ok": true})
	assert_eq(complete["status"], &"complete")


func test_script_warp_is_validated_before_transition() -> void:
	var world: Gen2WorldAPI = _world(Vector2i(8, 6))
	var result: Array = world.dispatch_events(Vector2i(8, 6), true)
	assert_eq(result.size(), 2)
	assert_eq(result[0]["status"], &"complete")
	assert_eq(result[1]["source"]["kind"], &"callback")
	assert_eq(world.map_id(), Vector2i(1, 2))
	assert_eq(world.player_cell, Vector2i(2, 2))


func test_script_queue_keeps_event_source_order() -> void:
	var world: Gen2WorldAPI = _world(Vector2i(8, 6))
	var coordinate: Dictionary = world.current_map.events["coord_events"][0]
	coordinate["x"] = 8
	coordinate["y"] = 6
	coordinate["script"] = 0x6010
	var results: Array = world.dispatch_events(Vector2i(8, 6), true)
	assert_eq(results.size(), 3)
	assert_eq(results[0]["source"]["kind"], &"coord_events")
	assert_eq(results[1]["source"]["kind"], &"bg_events")
	assert_eq(results[2]["source"]["kind"], &"callback")
	assert_eq(world.state.map_scene(1, 1), 2)
	assert_eq(world.map_id(), Vector2i(1, 2))


func test_warp_resolves_one_based_destination_and_reloads_the_target_map() -> void:
	var world: Gen2WorldAPI = _world(Vector2i(6, 6))
	var result: Dictionary = world.try_warp()
	assert_true(result["ok"])
	assert_eq(result["from_map"], Vector2i(1, 1))
	assert_eq(result["from_cell"], Vector2i(6, 6))
	assert_eq(result["to_map"], Vector2i(1, 2))
	assert_eq(result["to_cell"], Vector2i(2, 2))
	assert_eq(world.map_id(), Vector2i(1, 2))
	assert_eq(world.player_cell, Vector2i(2, 2))


func test_a_staircase_warp_faces_and_steps_the_player_out() -> void:
	var data: GameData = GameData.open_directory(_directory)
	var target: Gen2WorldMap = data.world_map(1, 2)
	var landing := Vector2i(2, 2)
	target.collision[landing.y * target.collision_width + landing.x] = 0x7A
	var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(6, 6))
	world.player_facing = Gen2WorldSprite.FACING_UP

	assert_true(world.try_warp()["ok"])
	assert_eq(world.player_cell, landing)
	assert_eq(world.player_facing, Gen2WorldSprite.FACING_DOWN)
	assert_eq(world.forced_movement()["direction"], Vector2i.DOWN)
	var step: Dictionary = world.advance_forced_movement()
	assert_true(step["ok"], JSON.stringify(step))
	assert_eq(world.player_cell, landing + Vector2i.DOWN)
	assert_eq(world.player_facing, Gen2WorldSprite.FACING_DOWN)


## home/map.asm's map load calls ReadObjectEvents, which clears the object
## structs and re-reads every object event from ROM, so the coordinates
## moveobject wrote into wMapObjects
## (engine/overworld/scripting.asm's Script_moveobject through
## CopyDECoordsToMapObject) do not outlive the loaded map. A MAPCALLBACK_OBJECTS
## callback re-applies them when its own condition still holds.
func test_scripted_object_position_does_not_survive_a_map_change() -> void:
	var world: Gen2WorldAPI = _object_script_world([0x72, 2, 3, 4, Gen2WorldScript.END])
	assert_eq(world.objects[0].cell, Vector2i(5, 6))
	var moved: Array = world.dispatch_script_events()
	assert_eq(moved[0]["status"], &"complete", JSON.stringify(moved[0]))
	assert_eq(world.objects[0].cell, Vector2i(3, 4))

	world.player_cell = Vector2i(6, 6)
	assert_true(world.try_warp()["ok"])
	assert_eq(world.map_id(), Vector2i(1, 2))
	assert_true(world.try_warp()["ok"])
	assert_eq(world.map_id(), Vector2i(1, 1))
	assert_eq(world.objects[0].cell, Vector2i(5, 6))


func test_scripted_object_facing_does_not_survive_a_map_change() -> void:
	var world: Gen2WorldAPI = _object_script_world([
		0x76, 2, Gen2WorldSprite.FACING_RIGHT, Gen2WorldScript.END,
	])
	assert_eq(world.dispatch_script_events()[0]["status"], &"complete")
	assert_eq(world.objects[0].facing, Gen2WorldSprite.FACING_RIGHT)

	world.player_cell = Vector2i(6, 6)
	assert_true(world.try_warp()["ok"])
	assert_true(world.try_warp()["ok"])
	assert_eq(world.objects[0].facing, Gen2WorldSprite.FACING_DOWN)


## reloadmapafterbattle reloads the live records without the map load that
## rebuilds them from the cache, so a trainer written to its post-approach cell
## still answers there.
func test_scripted_object_position_survives_a_reload_of_the_same_map() -> void:
	var world: Gen2WorldAPI = _object_script_world([0x72, 2, 3, 4, Gen2WorldScript.END])
	assert_eq(world.dispatch_script_events()[0]["status"], &"complete")
	assert_eq(world.objects[0].cell, Vector2i(3, 4))
	assert_true(world.reload_current_map()["ok"])
	assert_eq(world.objects[0].cell, Vector2i(3, 4))


## disappear writes an event flag rather than a map-object coordinate, and the
## cartridge does persist event flags, so visibility is not cleared with the
## position and facing overrides.
func test_object_visibility_override_survives_a_map_change() -> void:
	var world: Gen2WorldAPI = _object_script_world([0x6E, 2, Gen2WorldScript.END])
	assert_eq(world.dispatch_script_events()[0]["status"], &"complete")
	assert_false(world.objects[0].active)

	world.player_cell = Vector2i(6, 6)
	assert_true(world.try_warp()["ok"])
	assert_true(world.try_warp()["ok"])
	assert_false(world.objects[0].active)


## Object zero is the player, and `GetScriptObject` hands it to every object
## command exactly as it hands over an NPC. Each row here is a real operand in
## the corpus, counted by `tools/checks/world_scripts.gd`, and each was a silent
## no-op while the runner answered "no object" for PLAYER: the cells were right,
## so nothing that measured cells could see it. Raw Crystal opcodes, and PLAYER
## is operand 0.
func test_turnobject_on_the_player_turns_the_player() -> void:
	var world: Gen2WorldAPI = _object_script_world([
		0x76, 0, Gen2WorldSprite.FACING_RIGHT, Gen2WorldScript.END,
	])
	assert_eq(world.player_facing, Gen2WorldSprite.FACING_DOWN)
	assert_eq(world.dispatch_script_events()[0]["status"], &"complete")
	assert_eq(world.player_facing, Gen2WorldSprite.FACING_RIGHT)


## `showemote EMOTE_SHOCK, PLAYER, 15` is the "!" over the player's own head, and
## it is 49 of the corpus's `showemote` sites.
func test_showemote_on_the_player_puts_the_bubble_over_the_player() -> void:
	var world: Gen2WorldAPI = _object_script_world([0x75, 1, 0, 2, Gen2WorldScript.END])
	assert_eq(world.dispatch_script_events()[0]["status"], &"waiting")
	assert_eq(world.player_emote(), 1)
	assert_false((world.objects[0] as Gen2WorldObject).emote_visible,
		"the bubble belongs to the player, not to whatever sits at index zero")

	for _frame: int in 3:
		assert_true(world.advance_script_wait_frame().is_empty())
	assert_eq(world.player_emote(), 1, "still up while the pause runs")
	assert_eq(_final_status(world.advance_script_wait_frame()), &"complete")
	assert_eq(world.player_emote(), Gen2WorldActors.EMOTE_NONE)


## `faceobject PLAYER, LAST_TALKED` opens `SeenByTrainerScript`, so this is every
## trainer who spots the player as well as the two receptionists who name an
## object outright.
func test_faceobject_on_the_player_turns_the_player_toward_the_object() -> void:
	var world: Gen2WorldAPI = _object_script_world([0x6C, 0, 2, Gen2WorldScript.END])
	assert_eq(world.player_cell, Vector2i(7, 6))
	assert_eq((world.objects[0] as Gen2WorldObject).cell, Vector2i(5, 6))
	assert_eq(world.dispatch_script_events()[0]["status"], &"complete")
	assert_eq(world.player_facing, Gen2WorldSprite.FACING_LEFT)


## `disappear PLAYER` is `DeleteObjectStruct` on object zero, which takes the
## player out of OAM. Lance's room is the corpus's one site, and the player is
## gone from it while Mary runs about.
func test_disappear_on_the_player_takes_the_player_out_of_the_drawing() -> void:
	var world: Gen2WorldAPI = _object_script_world([0x6E, 0, Gen2WorldScript.END])
	assert_true(world.player_visible())
	assert_eq(world.dispatch_script_events()[0]["status"], &"complete")
	assert_false(world.player_visible())
	assert_true((world.objects[0] as Gen2WorldObject).active,
		"and no map object is deleted in its place")


## A map load rebuilds every object struct, object zero included, so neither of
## the two above outlives the map it ran on.
func test_the_player_record_is_rebuilt_by_a_map_load() -> void:
	var world: Gen2WorldAPI = _object_script_world([0x6E, 0, Gen2WorldScript.END])
	assert_eq(world.dispatch_script_events()[0]["status"], &"complete")
	assert_false(world.player_visible())
	world.player_cell = Vector2i(6, 6)
	assert_true(world.try_warp()["ok"])
	assert_true(world.player_visible())


## Opens map 1/1 standing on the coordinate event at (7, 6) with
## [param script_bytes] behind it, so a test can drive one object command.
func _object_script_world(script_bytes: Array) -> Gen2WorldAPI:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:6220"] = script_bytes
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)
	data.world_map(1, 1).events["coord_events"][0]["script"] = 0x6220
	return Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6), Gen2WorldState.new())


func test_roaming_records_are_integers_rather_than_json_floats() -> void:
	var world: Gen2WorldAPI = _world(Vector2i(6, 6))
	var mon: Dictionary = world.roaming_mons()[0]
	for field: String in ["species", "level", "map_group", "map_number"]:
		assert_eq(typeof(mon[field]), TYPE_INT, "%s must be an int" % field)


## The fixture's own beasts, loosed the way Burned Tower looses them.
func _released_state(roaming: Array = []) -> Gen2WorldState:
	var state := Gen2WorldState.new()
	state.set_event_flag(Gen2WorldState.EVENT_RELEASED_THE_BEASTS)
	state.init_roaming_mons(
		roaming if not roaming.is_empty() else GameData.open_directory(_directory).world_roaming_mons()
	)
	return state


func test_roaming_mons_move_on_map_setup_and_not_on_elapsed_time() -> void:
	var world: Gen2WorldAPI = _world(Vector2i(6, 6), _released_state())
	var random := RandomNumberGenerator.new()
	random.seed = 2
	world.schedule_random = random
	var before: Array = world.roaming_mons()
	assert_eq(before[0]["map_group"], 1)
	assert_eq(before[0]["map_number"], 2)

	# An hour of clock does not move a roamer: the cartridge advances them in
	# map setup, so standing still keeps them where they are.
	var clock := Gen2WorldClock.new(6, 0, 0)
	clock.advance(60.0 * 60.0, world)
	var after_clock: Array = world.roaming_mons()
	assert_eq(after_clock[0]["map_group"], 1)
	assert_eq(after_clock[0]["map_number"], 2)

	assert_true(world.try_warp()["ok"])
	var moved: Array = world.last_schedule().get("roaming", [])
	assert_eq(moved.size(), 1)
	assert_eq(world.roaming_mons()[0]["map_number"], 1)


## `data/maps/setup_scripts.asm`: only `_Connection` and the `_Fall`/`_Door`/
## `_Train` body carry `UpdateRoamMons`, and only `_Teleport` and `_Fly` carry
## `JumpRoamMons`, so a script `warp`, a blackout and a `reloadmap` move nobody.
func test_which_map_entry_methods_move_a_roamer() -> void:
	for row: Array in [
		[Gen2WorldAPI.MAP_ENTRY_WARP, false],
		[Gen2WorldAPI.MAP_ENTRY_RELOADMAP, false],
		[Gen2WorldAPI.MAP_ENTRY_CONTINUE, false],
		[Gen2WorldAPI.MAP_ENTRY_BADWARP, false],
		[Gen2WorldAPI.MAP_ENTRY_CONNECTION, true],
		[Gen2WorldAPI.MAP_ENTRY_DOOR, true],
		[Gen2WorldAPI.MAP_ENTRY_FALL, true],
		[Gen2WorldAPI.MAP_ENTRY_TRAIN, true],
		[Gen2WorldAPI.MAP_ENTRY_FLY, true],
		[Gen2WorldAPI.MAP_ENTRY_TELEPORT, true],
	]:
		## Standing the roamer on the player's own map settles both routines on
		## the same answer: 1:1's one connection is 1:2, and a jump may not land
		## on the map the player is on, so either way it ends at 1:2.
		var world: Gen2WorldAPI = _world(Vector2i(6, 6), _released_state([
			{"species": 0xF3, "level": 40, "map_group": 1, "map_number": 1},
		]))
		var random := RandomNumberGenerator.new()
		random.seed = 2
		var schedule: Dictionary = world.advance_schedule(random, int(row[0]))
		assert_eq(
			not (schedule["roaming"] as Array).is_empty(), bool(row[1]),
			"map entry method %02x" % int(row[0])
		)
		assert_eq(
			int(world.roaming_mons()[0]["map_number"]), 2 if bool(row[1]) else 1,
			"map entry method %02x" % int(row[0])
		)


func test_map_transition_queues_target_callbacks_for_the_next_script_pump() -> void:
	var world: Gen2WorldAPI = _world(Vector2i(6, 6))
	var transition: Dictionary = world.try_warp()
	assert_true(transition["ok"])
	var callbacks: Array = world.dispatch_callbacks(5)
	assert_eq(callbacks.size(), 1)
	assert_eq(callbacks[0]["status"], &"complete")
	assert_eq(world.state.map_scene(1, 2), 3)


func test_connected_edge_step_translates_the_player_and_reloads_the_target_map() -> void:
	var world: Gen2WorldAPI = _world(Vector2i(15, 6))
	var result: Dictionary = world.move_result(Vector2i.RIGHT)
	assert_true(result["ok"])
	assert_eq(result["kind"], &"connection")
	assert_eq(result["from_map"], Vector2i(1, 1))
	assert_eq(result["from_cell"], Vector2i(15, 6))
	assert_eq(result["to_map"], Vector2i(1, 2))
	assert_eq(result["to_cell"], Vector2i(0, 6))
	assert_eq(world.map_id(), Vector2i(1, 2))
	assert_eq(world.player_cell, Vector2i(0, 6))

	var return_result: Dictionary = world.move_result(Vector2i.LEFT)
	assert_true(return_result["ok"])
	assert_eq(return_result["kind"], &"connection")
	assert_eq(world.map_id(), Vector2i(1, 1))
	assert_eq(world.player_cell, Vector2i(15, 6))


## The cartridge copies the connection strip into the same block buffer the
## current map lives in, so `.CheckLandPerms` reads the neighbour's real
## collision and refuses a wall across an edge exactly as it does inside one.
func test_connected_edge_step_refuses_a_wall_on_the_target_map() -> void:
	var data: GameData = GameData.open_directory(_directory)
	var target: Gen2WorldMap = data.world_map(1, 2)
	target.collision[4 * target.collision_width + 0] = 0x07
	var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(15, 4))
	var result: Dictionary = world.move_result(Vector2i.RIGHT)
	assert_false(result["ok"])
	assert_eq(result["kind"], &"connection")
	assert_eq(result["reason"], &"blocked_target_cell")
	assert_eq(world.map_id(), Vector2i(1, 1))
	assert_eq(world.player_cell, Vector2i(15, 4))


## A connection spans only part of its edge, so an edge cell the connected map
## does not reach resolves to nothing. connection_target() answers that without
## moving anyone, which is what a walk planner needs before it settles on a cell.
func test_connection_target_reports_the_span_without_moving_the_player() -> void:
	var data: GameData = GameData.open_directory(_directory)
	var source: Gen2WorldMap = data.world_map(1, 1)
	(source.connections[0] as Dictionary)["y_offset"] = 6
	var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(15, 0))

	var inside: Dictionary = world.connection_target(Vector2i(15, 0), Vector2i.RIGHT)
	assert_true(inside["ok"])
	assert_eq(inside["map_group"], 1)
	assert_eq(inside["map_number"], 2)
	assert_eq(inside["cell"], Vector2i(0, 6))

	var outside: Dictionary = world.connection_target(Vector2i(15, 6), Vector2i.RIGHT)
	assert_false(outside["ok"])
	assert_eq(outside["reason"], &"invalid_target_cell")

	var inland: Dictionary = world.connection_target(Vector2i(8, 6), Vector2i.RIGHT)
	assert_false(inland["ok"])
	assert_eq(inland["reason"], &"not_at_edge")

	assert_true(world.connection_target(Vector2i(0, 6), Vector2i.LEFT).is_empty())

	assert_eq(world.map_id(), Vector2i(1, 1))
	assert_eq(world.player_cell, Vector2i(15, 0))
	# The step itself lands where the plan said it would.
	assert_true(world.move_result(Vector2i.RIGHT)["ok"])
	assert_eq(world.player_cell, Vector2i(0, 6))


func test_connection_requires_the_player_to_be_on_the_requested_edge() -> void:
	var world: Gen2WorldAPI = _world(Vector2i(8, 6))
	var result: Dictionary = world.try_connection(Vector2i.RIGHT)
	assert_false(result["ok"])
	assert_eq(result["reason"], &"not_at_edge")
	assert_eq(world.map_id(), Vector2i(1, 1))
	assert_eq(world.player_cell, Vector2i(8, 6))


## `.CheckTurning` sits between `.CheckTile` and `.TryStep` in
## `DoPlayerMovement`, and its own comment is "This also lets the player change
## facing without moving by tapping a direction". It runs before any collision
## check, and `StepFunction_Turn` costs four frames and no cell.
func test_a_press_in_a_new_direction_turns_on_the_spot_before_it_walks() -> void:
	var world: Gen2WorldAPI = _world(Vector2i(4, 4))
	var from: Vector2i = world.player_cell
	assert_eq(world.player_facing, Gen2WorldSprite.FACING_DOWN)

	var turn: Dictionary = world.player_input_move(Vector2i.RIGHT)
	assert_true(turn["ok"])
	assert_eq(turn["kind"], &"turn")
	assert_eq(world.player_facing, Gen2WorldSprite.FACING_RIGHT)
	assert_eq(world.player_cell, from, "a turn costs no cell")
	assert_true(world.player_step_in_progress(), "and it costs four frames")
	assert_eq(world.player_walk_frame(), 0, "StepFunction_Turn stays standing")

	while world.player_step_in_progress():
		world.advance_player_step_pass()
	assert_eq(world.player_walk_frame(), 0, "the completed turn stays standing")
	var walk: Dictionary = world.player_input_move(Vector2i.RIGHT)
	assert_true(walk["ok"])
	assert_ne(walk["kind"], &"turn", "the facing already agrees, so this one walks")
	assert_eq(world.player_cell, from + Vector2i.RIGHT)


func test_invalid_directions_and_map_edges_do_not_move_player() -> void:
	var world: Gen2WorldAPI = _world(Vector2i(0, 0))
	assert_false(world.move(Vector2i.ZERO))
	assert_false(world.move(Vector2i(1, 1)))
	assert_false(world.move(Vector2i.LEFT))
	assert_false(world.move(Vector2i.UP))
	assert_eq(world.player_cell, Vector2i.ZERO)

	world.player_cell = Vector2i(15, 11)
	assert_false(world.move(Vector2i.DOWN))


func test_script_applymovement_executes_imported_object_and_player_streams() -> void:
	RomCache.write_json(RomCache.world_movements_path(_directory), {
		"48:6100": [0x0F, 0x47],
		"48:6110": [0x0D, 0x47],
	})
	RomCache.write_json(RomCache.world_scripts_path(_directory), {
		"48:6070": [
			0x69, 2, 0x00, 0x61,
			0x69, 0, 0x10, 0x61,
			0x91,
		],
	})
	var data: GameData = GameData.open_directory(_directory)
	data.world_map(1, 1).events["coord_events"][0]["script"] = 0x6070
	var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6))
	var dispatched: Array = world.dispatch_script_events()
	assert_eq(dispatched.size(), 1)
	assert_eq(dispatched[0]["status"], &"waiting", "the first stream holds the script")
	assert_eq(dispatched[0]["event"]["wait"], Gen2WorldScriptRunner.WAIT_MOVEMENT)
	assert_eq(_final_status(_run_script(world, dispatched)), &"complete")
	assert_eq((world.objects[0] as Gen2WorldObject).cell, Vector2i(6, 6))
	assert_eq(world.player_cell, Vector2i(7, 5))


## Team Rocket's security camera: `moveobject` then `applymovement` in one run.
## The walk starts from the moved cell, not from where the object stood before.
func test_a_moveobject_lands_before_the_applymovement_behind_it() -> void:
	RomCache.write_json(RomCache.world_movements_path(_directory), {"48:6100": [0x0F, 0x47]})
	## moveobject 2, 3, 3 / applymovement 2, step right / end
	RomCache.write_json(RomCache.world_scripts_path(_directory), {
		"48:6070": [0x72, 2, 3, 3, 0x69, 2, 0x00, 0x61, 0x91],
	})
	var data: GameData = GameData.open_directory(_directory)
	data.world_map(1, 1).events["coord_events"][0]["script"] = 0x6070
	var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6))
	assert_eq(_final_status(_run_script(world, world.dispatch_script_events())), &"complete")
	assert_eq((world.objects[0] as Gen2WorldObject).cell, Vector2i(4, 3))


## The Dragon Shrine elder's walk away: a `turnobject` on another object and the
## `applymovement` behind it in one run. The turn rebuilds every record, and the
## walker's first step still faces the way it walks, not where its stream ends,
## while the other objects stay frozen under `FreezeAllOtherObjects`.
func test_a_turnobject_leaves_a_walk_behind_it_facing_its_step() -> void:
	RomCache.write_json(RomCache.world_movements_path(_directory), {"48:6100": [0x0F, 0x00, 0x47]})
	## turnobject 3, UP / applymovement 2, step right and turn_head down / end
	RomCache.write_json(RomCache.world_scripts_path(_directory), {
		"48:6070": [0x76, 3, 1, 0x69, 2, 0x00, 0x61, 0x91],
	})
	var data: GameData = GameData.open_directory(_directory)
	data.world_map(1, 1).events["coord_events"][0]["script"] = 0x6070
	data.world_map(1, 1).events["objects"].append({
		"sprite": 1, "x": 2, "y": 2, "movement": Gen2WorldObject.MOVEMENT_FIXED_DOWN,
	})
	var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6))
	world.dispatch_script_events()
	var walker: Gen2WorldObject = world.objects[0]
	assert_true(walker.is_stepping())
	assert_eq(walker.facing, Gen2WorldSprite.FACING_RIGHT)
	assert_true((world.objects[1] as Gen2WorldObject).frozen)
	assert_eq((world.objects[1] as Gen2WorldObject).facing, Gen2WorldSprite.FACING_UP)
	assert_eq(_final_status(_run_script(world, [])), &"complete")
	assert_eq(walker.facing, Gen2WorldSprite.FACING_DOWN)


func test_script_movement_publishes_source_shake_effects() -> void:
	RomCache.write_json(RomCache.world_movements_path(_directory), {
		"48:6100": [0x55, 16, 0x47],
		"48:6110": [0x56, 0x47],
		"48:6120": [0x57, 0, 0x47],
	})
	RomCache.write_json(RomCache.world_scripts_path(_directory), {
		"48:6070": [
			0x69, 0, 0x00, 0x61,
			0x69, 2, 0x10, 0x61,
			0x69, 2, 0x20, 0x61,
			0x91,
		],
	})
	var data: GameData = GameData.open_directory(_directory)
	data.world_map(1, 1).events["coord_events"][0]["script"] = 0x6070
	var world := Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6))
	var results: Array = _run_script(world, world.dispatch_script_events())
	assert_eq(_final_status(results), &"complete")
	var events: Array = _all_events(results)
	var types: Array[StringName] = _event_types(results)
	assert_true(types.has(&"screen_shake_requested"))
	assert_true(types.has(&"tree_shake_requested"))
	assert_true(types.has(&"rock_smash_effect_requested"))
	for event: Dictionary in events:
		if event.get("type", &"") == &"screen_shake_requested":
			assert_eq(event["strength"], 16)
	## `Movement_tree_shake` shakes the object, not the screen: 24 frames of
	## OBJECT_ACTION_WEIRD_TREE on the object the stream was applied to.
	for event: Dictionary in events:
		if event.get("type", &"") == &"tree_shake_requested":
			assert_eq(event["frames"], Gen2WorldAPI.TREE_SHAKE_FRAMES)


## Every step command reaches NormalStep (engine/overworld/movement.asm), which
## only calls InitStep and never reads a permission, so a scripted step walks
## through a wall. The S.S. Aqua's granddaughter scene is built on it.
func test_script_movement_steps_through_a_wall_the_way_normal_step_does() -> void:
	RomCache.write_json(RomCache.world_movements_path(_directory), {
		"48:6100": [0x0F, 0x47],
	})
	RomCache.write_json(RomCache.world_scripts_path(_directory), {
		"48:6070": [0x69, 0, 0x00, 0x61, 0x91],
	})
	var data: GameData = GameData.open_directory(_directory)
	data.world_map(1, 1).events["coord_events"][0]["script"] = 0x6070
	var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(8, 6))
	assert_false(world.can_walk_to(Vector2i(9, 6)), "the fixture wall moved")
	var results: Array = _run_script(world, world.dispatch_script_events(Vector2i(7, 6)))
	assert_eq(_final_status(results), &"complete")
	assert_eq(world.player_cell, Vector2i(9, 6))


## An applymovement applies its whole stream in one call, so every cell of the path
## commits at once and the drawing is what trails.
## Below, the four turning commands, which are not what their names suggest.
## `TurnStep` sets STEP_TYPE_TURN and never calls `InitStep`, so it only turns;
## `turn_away`, `turn_in` and `turn_waterfall` all reach `TurningStep`, which does
## call it, so each steps one cell in the direction it names. `turn_away` does not
## reverse anything, and `engine/events/forced_movement.asm` is the case that shows
## it: a whirlpool spins the player and `turn_in` steps them back off the tile.
func test_the_turning_movement_commands_step_or_turn_as_their_source_does() -> void:
	RomCache.write_json(RomCache.world_movements_path(_directory), {
		# turn_step down, then turn_in up.
		"48:6110": [0x04, 0x25, 0x47],
	})
	RomCache.write_json(RomCache.world_scripts_path(_directory), {
		"48:6070": [0x69, 0, 0x10, 0x61, 0x91],
	})
	var data: GameData = GameData.open_directory(_directory)
	data.world_map(1, 1).events["coord_events"][0]["script"] = 0x6070
	var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6))
	var dispatched: Array = world.dispatch_script_events()
	assert_eq(dispatched[0]["status"], &"waiting", "the stream holds the script")

	# turn_step faced down and moved nothing; turn_in stepped one cell up and
	# left the player facing the way it named.
	assert_eq(world.player_cell, Vector2i(7, 5))
	assert_eq(world.player_facing, Gen2WorldSprite.FACING_UP)
	# One cell of trail, at turn_in's own STEP_WALK duration.
	assert_eq(world.player_step_offset_cells(), Vector2(0.0, 1.0))
	for _frame: int in Gen2WorldAPI.STEP_PASSES_WALK:
		world.advance_player_step_pass()
	assert_eq(world.player_step_offset_cells(), Vector2.ZERO)
	assert_eq(_final_status(_run_script(world, dispatched)), &"complete")


## `InitStep` skips the direction under FIXED_FACING_F, and the flag is the
## struct's: Dragon's Den's Clair hops back in one stream and steps on in the
## next, `remove_fixed_facing` last, facing the player throughout.
func test_fix_facing_holds_the_facing_across_streams_until_removed() -> void:
	RomCache.write_json(RomCache.world_movements_path(_directory), {
		"48:6100": [0x3B, 0x12, 0x47],  # fix_facing, big_step LEFT
		"48:6110": [0x0A, 0x3A, 0x47],  # slow_step LEFT, remove_fixed_facing
		"48:6120": [0x0A, 0x47],  # slow_step LEFT
	})
	RomCache.write_json(RomCache.world_scripts_path(_directory), {
		"48:6070": [0x69, 2, 0x00, 0x61, 0x69, 2, 0x10, 0x61, 0x91],
		"48:6080": [0x69, 2, 0x20, 0x61, 0x91],
	})
	var data: GameData = GameData.open_directory(_directory)
	data.world_map(1, 1).events["coord_events"][0]["script"] = 0x6070
	var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6))
	var object: Gen2WorldObject = world.objects[0]
	var before: int = object.facing
	assert_ne(before, Gen2WorldSprite.FACING_LEFT)
	assert_eq(_final_status(_run_script(world, world.dispatch_script_events())), &"complete")
	assert_eq(object.facing, before)
	data.world_map(1, 1).events["coord_events"][0]["script"] = 0x6080
	assert_eq(_final_status(_run_script(world, world.dispatch_script_events())), &"complete")
	assert_eq(object.facing, Gen2WorldSprite.FACING_LEFT, "removed, a step turns again")


## SLIDING_F sends `SetFacingStepAction` to `SetFacingCurrent`, so a step taken
## under `set_sliding` is drawn standing, as Burned Tower's beasts leap.
func test_a_step_under_set_sliding_is_drawn_standing() -> void:
	RomCache.write_json(RomCache.world_movements_path(_directory), {
		"48:6100": [0x39, 0x0E, 0x38, 0x47],  # set_sliding, step LEFT, remove_sliding
	})
	RomCache.write_json(RomCache.world_scripts_path(_directory), {
		"48:6070": [0x69, 2, 0x00, 0x61, 0x91],
	})
	var data: GameData = GameData.open_directory(_directory)
	data.world_map(1, 1).events["coord_events"][0]["script"] = 0x6070
	var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6))
	world.dispatch_script_events()
	var object: Gen2WorldObject = world.objects[0]
	var drawn: Dictionary = {}
	for _frame: int in Gen2WorldAPI.STEP_PASSES_WALK:
		world.advance_scripted_steps_pass()
		drawn[object.frame] = true
	assert_eq(drawn.keys(), [0])


## `JumpStep` sets STEP_TYPE_NPC_JUMP, whose jumptable is `.Jump` then `.Land`
## with a `GetNextTile` between them, so one `jump_step` covers two cells over
## twice the duration and wears `UpdateJumpPosition`'s arc for the whole of it.
func test_a_scripted_jump_step_covers_two_cells_and_arcs_over_them() -> void:
	RomCache.write_json(RomCache.world_movements_path(_directory), {
		"48:6100": [0x33, 0x47],
	})
	RomCache.write_json(RomCache.world_scripts_path(_directory), {
		"48:6070": [0x69, 2, 0x00, 0x61, 0x91],
	})
	var data: GameData = GameData.open_directory(_directory)
	data.world_map(1, 1).events["coord_events"][0]["script"] = 0x6070
	var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6))
	var object: Gen2WorldObject = world.objects[0]
	var start: Vector2i = object.cell
	assert_eq(world.dispatch_script_events()[0]["status"], &"waiting")
	assert_eq(object.cell, start + Vector2i(2, 0), "two cells, committed at once")

	var highest: float = 0.0
	for _frame: int in Gen2WorldAPI.STEP_PASSES_WALK * 2:
		assert_true(world.advance_scripted_steps_pass())
		highest = maxf(highest, object.height_offset_pixels())
	assert_eq(highest, 12.0, "the top of .y_offsets")
	assert_eq(object.step_offset_cells(), Vector2.ZERO, "and the whole hop is drawn")
	assert_eq(object.height_offset_pixels(), 0.0, "back on the ground where it lands")


func test_script_movement_leaves_a_trail_the_renderer_walks_a_step_at_a_time() -> void:
	RomCache.write_json(RomCache.world_movements_path(_directory), {
		"48:6100": [0x0F, 0x0F, 0x47],
	})
	RomCache.write_json(RomCache.world_scripts_path(_directory), {
		"48:6070": [0x69, 2, 0x00, 0x61, 0x91],
	})
	var data: GameData = GameData.open_directory(_directory)
	data.world_map(1, 1).events["coord_events"][0]["script"] = 0x6070
	var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6))
	var object: Gen2WorldObject = world.objects[0]
	var start: Vector2i = object.cell
	assert_eq(world.dispatch_script_events()[0]["status"], &"waiting")

	assert_eq(object.cell, start + Vector2i(2, 0), "both cells commit at once")
	assert_eq(object.step_offset_cells(), Vector2(-2.0, 0.0), "and the drawing is behind both")

	# Each of the two cells costs STEP_PASSES_WALK frames.
	for _frame: int in Gen2WorldAPI.STEP_PASSES_WALK:
		assert_true(world.advance_scripted_steps_pass())
	assert_eq(object.step_offset_cells(), Vector2(-1.0, 0.0), "one step drawn, one to go")
	assert_eq(object.cell, start + Vector2i(2, 0), "and no cell moved with it")

	for _frame: int in Gen2WorldAPI.STEP_PASSES_WALK:
		world.advance_scripted_steps_pass()
	assert_eq(object.step_offset_cells(), Vector2.ZERO)
	assert_false(world.advance_scripted_steps_pass())


## `NormalStep` writes OBJECT_FACING where it starts each step, so a stream whose
## legs turn is drawn turning with them. The whole path commits in one call here,
## which is why the facing has to travel with the trail rather than with the
## commit: applied with the cells it would walk the first two legs already facing
## the way the last one ends.
func test_a_turning_stream_is_drawn_facing_each_leg_in_turn() -> void:
	RomCache.write_json(RomCache.world_movements_path(_directory), {
		# step down, step down, step right.
		"48:6100": [0x0C, 0x0C, 0x0F, 0x47],
	})
	RomCache.write_json(RomCache.world_scripts_path(_directory), {
		"48:6070": [0x69, 2, 0x00, 0x61, 0x91],
	})
	var data: GameData = GameData.open_directory(_directory)
	data.world_map(1, 1).events["coord_events"][0]["script"] = 0x6070
	var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6))
	var object: Gen2WorldObject = world.objects[0]
	assert_eq(world.dispatch_script_events()[0]["status"], &"waiting")

	assert_eq(object.facing, Gen2WorldSprite.FACING_DOWN, "the first leg")
	for _frame: int in Gen2WorldAPI.STEP_PASSES_WALK:
		world.advance_scripted_steps_pass()
	assert_eq(object.facing, Gen2WorldSprite.FACING_DOWN, "still the second")
	for _frame: int in Gen2WorldAPI.STEP_PASSES_WALK:
		world.advance_scripted_steps_pass()
	assert_eq(object.facing, Gen2WorldSprite.FACING_RIGHT, "and the last one turns")
	for _frame: int in Gen2WorldAPI.STEP_PASSES_WALK:
		world.advance_scripted_steps_pass()
	assert_eq(object.step_offset_cells(), Vector2.ZERO)


## `Script_applymovement` sets SCRIPT_WAIT_MOVEMENT and StopScript, and
## `WaitScriptMovement` holds the script until the stream clears
## SCRIPTED_MOVEMENT_STATE_F, which `Movement_step_end` is what does. So the
## command after it does not run until the object has been drawn walking, which
## is what kept a text box off the top of Mom's walk.
func test_applymovement_holds_the_script_until_the_trail_has_been_drawn() -> void:
	RomCache.write_json(RomCache.world_movements_path(_directory), {
		"48:6100": [0x0F, 0x0F, 0x47],
	})
	RomCache.write_json(RomCache.world_scripts_path(_directory), {
		# applymovement, then the fixture text the wait must not reach.
		"48:6070": [0x69, 2, 0x00, 0x61, 0x4C, 0x00, 0x70, 0x91],
	})
	var data: GameData = GameData.open_directory(_directory)
	data.world_map(1, 1).events["coord_events"][0]["script"] = 0x6070
	var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6))
	var object: Gen2WorldObject = world.objects[0]

	var dispatched: Array = world.dispatch_script_events()
	assert_eq(dispatched[0]["status"], &"waiting")
	assert_eq(dispatched[0]["event"]["type"], &"wait")
	assert_eq(dispatched[0]["event"]["wait"], Gen2WorldScriptRunner.WAIT_MOVEMENT)
	assert_true(world.scripted_movement_in_progress())
	assert_true(world.pending_runtime_request().is_empty(), "no host answers a wait")

	# Two `step` commands, so the wait outlasts the first one's frames.
	for _frame: int in Gen2WorldAPI.STEP_PASSES_WALK:
		assert_true(
			world.advance_script_presentation_frame().is_empty()
		)
	assert_false(world.pending_script_wait().is_empty(), "one step still to draw")
	assert_eq(object.step_offset_cells(), Vector2(-1.0, 0.0))

	var resumed: Array = world.finish_script_waits()
	assert_false(object.scripted_steps)
	assert_eq(object.step_offset_cells(), Vector2.ZERO)
	assert_eq(StringName((resumed[0] as Dictionary).get("status", &"")), &"waiting")
	assert_eq((resumed[0] as Dictionary)["event"]["text"], "AB")


## `Movement_step_sleep_common` puts the object in STEP_TYPE_SLEEP for its own
## count before the stream reads on, so a sleep is part of what the wait waits
## for even though nothing moves.
func test_a_movement_sleep_holds_the_wait_without_moving_anything() -> void:
	RomCache.write_json(RomCache.world_movements_path(_directory), {
		# step_sleep 8, step_end.
		"48:6100": [0x45, 0x47],
	})
	RomCache.write_json(RomCache.world_scripts_path(_directory), {
		"48:6070": [0x69, 2, 0x00, 0x61, 0x91],
	})
	var data: GameData = GameData.open_directory(_directory)
	data.world_map(1, 1).events["coord_events"][0]["script"] = 0x6070
	var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6))
	var object: Gen2WorldObject = world.objects[0]
	var start: Vector2i = object.cell

	assert_eq(world.dispatch_script_events()[0]["status"], &"waiting")
	for _frame: int in 7:
		world.advance_script_presentation_frame()
	assert_false(world.pending_script_wait().is_empty(), "eight frames of sleep")
	assert_eq(object.cell, start)
	assert_eq(object.walk_frame(), 0, "STEP_TYPE_SLEEP stands still")

	assert_eq(_final_status(world.finish_script_waits()), &"complete")
	assert_eq(object.cell, start)


## `Script_hangup` is `HangUp` inline, which spends seven twenty-frame waits and
## asks for no button. Before this the command emitted an event nothing answered
## and the script ran straight on.
func test_hangup_holds_the_script_for_the_whole_hang_up_sequence() -> void:
	_write_service_cache()
	RomCache.write_json(RomCache.world_scripts_path(_directory), {
		"48:6070": [0x99, 0x91],
	})
	var data: GameData = GameData.open_directory(_directory)
	data.world_map(1, 1).events["coord_events"][0]["script"] = 0x6070
	var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6))
	assert_eq(world.dispatch_script_events()[0]["status"], &"waiting")
	var wait: Dictionary = world.pending_script_wait()
	assert_true(bool(wait.get("hang_up", false)))
	assert_eq(int(wait.get("frames", 0)), Gen2WorldPhoneRing.HANG_UP_FRAMES)
	for _frame: int in Gen2WorldPhoneRing.HANG_UP_FRAMES - 1:
		world.advance_script_wait_frame()
	assert_false(world.pending_script_wait().is_empty(), "one frame of the boop left")
	assert_eq(_final_status(world.advance_script_wait_frame()), &"complete")


## `Script_pause` delays two frames per counted unit inside the command, and
## `Script_deactivatefacing` hands the same count to SCRIPT_WAIT, whose
## `WaitScript` runs once per overworld pass, which is two frames as well. Both
## write wScriptDelay only when their operand is nonzero, which is what makes
## `pause 0` reuse it.
func test_pause_and_deactivatefacing_spend_their_own_frame_counts() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	# pause 3, deactivatefacing 0, end.
	scripts["48:6160"] = [0x8B, 3, 0x8C, 0, Gen2WorldScript.END]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)
	var runner := Gen2WorldScriptRunner.begin(data, Gen2WorldState.new(), {
		"kind": &"test", "bank": 48, "script": 0x6160,
	})

	assert_eq(runner.advance()["status"], &"waiting")
	assert_eq(runner.pending_wait()["frames"], 6, "three units of two frames")

	assert_eq(runner.complete_wait()["status"], &"waiting")
	assert_eq(
		runner.pending_wait()["frames"], Gen2WorldAPI.passes_in_frames(3),
		"a zero operand reuses wScriptDelay, and WaitScript spends one a pass"
	)
	assert_eq(runner.complete_wait()["status"], &"complete")


## `Script_earthquake` is `ScriptCall` on `applymovement PLAYER,
## wEarthquakeMovementDataBuffer`, so it hands the world the same
## `player_movement_requested` an ordinary `applymovement` does and waits on the
## movement rather than on a frame count.
func test_earthquake_applies_its_own_movement_to_the_player() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:6170"] = [0x78, 84, Gen2WorldScript.END]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)
	var runner := Gen2WorldScriptRunner.begin(data, Gen2WorldState.new(), {
		"kind": &"test", "bank": 48, "script": 0x6170,
	})

	var result: Dictionary = runner.advance()

	assert_eq(result["status"], &"waiting")
	assert_eq(
		runner.pending_wait().get("wait", &""),
		Gen2WorldScriptRunner.WAIT_MOVEMENT
	)
	assert_true(result["events"].any(func(event: Dictionary) -> bool:
		return event.get("type", &"") == &"player_movement_requested" \
			and PackedByteArray(event.get("movement", [])) \
				== Gen2WorldMovement.earthquake_stream(84)
	), JSON.stringify(result["events"]))


## The whole duration is the stream's `step_sleep`, which is counted in overworld
## passes like every other movement: `earthquake 84` is twenty passes.
func test_an_earthquake_holds_the_player_for_its_own_sleep() -> void:
	RomCache.write_json(RomCache.world_scripts_path(_directory), {
		"48:6070": [0x78, 84, Gen2WorldScript.END],
	})
	var data: GameData = GameData.open_directory(_directory)
	data.world_map(1, 1).events["coord_events"][0]["script"] = 0x6070
	var world := Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6))
	var results: Array = _run_script(world, world.dispatch_script_events())

	assert_eq(_final_status(results), &"complete")
	var events: Array = _all_events(results)
	var shakes: Array = events.filter(func(event: Dictionary) -> bool:
		return event.get("type", &"") == &"screen_shake_requested"
	)
	assert_eq(shakes.size(), 1)
	assert_eq(int((shakes[0] as Dictionary)["strength"]), 84)


## `Script_endall` drops the whole stack; `Script_reloadend` is `newloadmap` and
## then `Script_end`, which returns to a caller; `Script_stopandsjump` jumps and
## yields a pass. None of the three had a handler, so each answered
## `unsupported_runtime_command`.
func test_the_three_script_enders_dispatch() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	# scall .sub, newloadmap 5, end | .sub: reloadend 1
	scripts["48:6190"] = [0x00, 0xA0, 0x61, 0x8A, 5, Gen2WorldScript.END]
	scripts["48:61A0"] = [0x92, 1]
	# The same with endall, which the caller never comes back from.
	scripts["48:61B0"] = [0x00, 0xC0, 0x61, 0x8A, 5, Gen2WorldScript.END]
	scripts["48:61C0"] = [0x93]
	# stopandsjump to a bare end.
	scripts["48:61D0"] = [0x8F, 0xE0, 0x61]
	scripts["48:61E0"] = [Gen2WorldScript.END]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)

	var reloaded := Gen2WorldScriptRunner.begin(data, Gen2WorldState.new(), {
		"kind": &"test", "bank": 48, "script": 0x6190,
	})
	var reload_result: Dictionary = reloaded.advance()
	assert_eq(reload_result["status"], &"complete")
	assert_eq(
		_types_of(reload_result).count(&"map_entry_method_requested"), 2,
		"reloadend ended its own frame and the caller ran on"
	)

	var ended := Gen2WorldScriptRunner.begin(data, Gen2WorldState.new(), {
		"kind": &"test", "bank": 48, "script": 0x61B0,
	})
	var end_result: Dictionary = ended.advance()
	assert_eq(end_result["status"], &"complete")
	assert_eq(
		_types_of(end_result).count(&"map_entry_method_requested"), 0,
		"endall dropped the caller too"
	)

	var jumped := Gen2WorldScriptRunner.begin(data, Gen2WorldState.new(), {
		"kind": &"test", "bank": 48, "script": 0x61D0,
	})
	var jump_result: Dictionary = jumped.advance()
	assert_eq(jump_result["status"], &"waiting", JSON.stringify(jump_result))
	assert_eq(jumped.complete_wait()["status"], &"complete")


## `Script_getlandmarkname` and `Script_gettrainerclassname`, Crystal's own two
## raw bytes. Both had operands nobody decoded and no handler at all, and the
## phone scripts name them 119 times between them.
func test_the_crystal_name_commands_fill_their_string_buffers() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	# getlandmarkname STRING_BUFFER_4, 1 | gettrainerclassname STRING_BUFFER_5, 1
	scripts["48:6200"] = [
		0xA5, 1, Gen2Layout.STRING_BUFFER_4,
		0xA6, 1, Gen2Layout.STRING_BUFFER_5,
		Gen2WorldScript.END,
	]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	_write_landmark(1, "VIOLET CITY")
	var data: GameData = GameData.open_directory(_directory)
	var runner := Gen2WorldScriptRunner.begin(data, Gen2WorldState.new(), {
		"kind": &"test", "bank": 48, "script": 0x6200,
	})

	assert_eq(runner.advance()["status"], &"complete")
	var buffers: Dictionary = runner.text_context().get("buffers", {})
	assert_eq(String(buffers.get(Gen2Layout.STRING_BUFFER_4, "")), "VIOLET CITY")
	assert_eq(String(buffers.get(Gen2Layout.STRING_BUFFER_5, "")), data.trainer_name(1))


## Every gym statue's `getcurlandmarkname` and the contest's `getnum` fill the
## buffer their text prints; left empty, the box showed the raw marker.
func test_getnum_and_getcurlandmarkname_fill_their_string_buffers() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:6200"] = [
		Gen2WorldScript.GETCURLANDMARKNAME, Gen2Layout.STRING_BUFFER_3,
		Gen2WorldScript.SETVAL, 2,
		Gen2WorldScript.GETNUM, Gen2Layout.STRING_BUFFER_4,
		Gen2WorldScript.END,
	]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	_write_landmark(1, "VIOLET CITY")
	var data: GameData = GameData.open_directory(_directory)
	data.world_map(1, 1).location = 1
	var runner := Gen2WorldScriptRunner.begin(data, Gen2WorldState.new(), {
		"kind": &"test", "bank": 48, "script": 0x6200, "map_group": 1, "map_number": 1,
	})

	assert_eq(runner.advance()["status"], &"complete")
	var buffers: Dictionary = runner.text_context().get("buffers", {})
	assert_eq(String(buffers.get(Gen2Layout.STRING_BUFFER_3, "")), "VIOLET CITY")
	assert_eq(String(buffers.get(Gen2Layout.STRING_BUFFER_4, "")), "2")


func _write_landmark(index: int, landmark_name: String) -> void:
	var manifest: Dictionary = RomCache.read_json(RomCache.manifest_path(_directory))
	var landmarks: Array = []
	for _row: int in index + 1:
		landmarks.append({"x": 0, "y": 0, "codes": []})
	landmarks[index]["codes"] = Array(Gen2Text.encode(landmark_name))
	manifest["town_map"] = {"landmarks": landmarks}
	RomCache.write_json(RomCache.manifest_path(_directory), manifest)


## An event is handed to its caller once. The runner drains its list on every
## result, because the caller is what applies a movement and starts a screen
## shake: repeating the list on the next pause would do both twice.
func test_a_script_hands_each_event_to_its_caller_once() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	# earthquake 4, pause 1, end.
	scripts["48:6180"] = [0x78, 4, 0x8B, 1, Gen2WorldScript.END]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)
	var runner := Gen2WorldScriptRunner.begin(data, Gen2WorldState.new(), {
		"kind": &"test", "bank": 48, "script": 0x6180,
	})

	var shaken: Dictionary = runner.advance()
	assert_eq(_types_of(shaken).count(&"player_movement_requested"), 1)

	var paused: Dictionary = runner.complete_wait()
	assert_eq(paused["status"], &"waiting")
	assert_eq(
		_types_of(paused).count(&"player_movement_requested"), 0,
		"the shake was already delivered"
	)


func _types_of(result: Dictionary) -> Array[StringName]:
	var types: Array[StringName] = []
	for event: Dictionary in result.get("events", []):
		types.append(StringName(event.get("type", &"")))
	return types


## The two drivers own different objects. advance_object_steps_pass() decides
## movement and skips the object whose trail a script owns, which is exactly the
## object advance_scripted_steps_pass() draws, so draining it in both would walk
## it at twice the speed.
func test_the_movement_driver_leaves_a_scripted_trail_to_its_own_driver() -> void:
	RomCache.write_json(RomCache.world_movements_path(_directory), {
		"48:6100": [0x0F, 0x47],
	})
	RomCache.write_json(RomCache.world_scripts_path(_directory), {
		"48:6070": [0x69, 2, 0x00, 0x61, 0x91],
	})
	var data: GameData = GameData.open_directory(_directory)
	data.world_map(1, 1).events["coord_events"][0]["script"] = 0x6070
	var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6))
	var object: Gen2WorldObject = world.objects[0]
	assert_eq(world.dispatch_script_events()[0]["status"], &"waiting")
	assert_true(object.scripted_steps)

	var random := RandomNumberGenerator.new()
	random.seed = 7
	for _frame: int in Gen2WorldAPI.STEP_PASSES_WALK:
		world.advance_object_steps_pass(random)
	assert_eq(object.step_offset_cells(), Vector2(-1.0, 0.0), "untouched by the other driver")

	@warning_ignore("integer_division")
	var half: int = Gen2WorldAPI.STEP_PASSES_WALK / 2
	for _frame: int in half:
		assert_true(world.advance_scripted_steps_pass())
	assert_eq(object.step_offset_cells(), Vector2(-0.5, 0.0))


## `ApplyMovement` freezes every other object for as long as the wait it staged
## lasts, and `HandleStepType` returns in front of every step function while
## FROZEN_F is set: a wanderer beside a scripted walk stands still, and starts
## again the frame `UnfreezeAllObjects` runs.
func test_an_applymovement_freezes_the_map_around_it_until_its_wait_ends() -> void:
	RomCache.write_json(RomCache.world_movements_path(_directory), {
		"48:6100": [0x0F, 0x47],
	})
	RomCache.write_json(RomCache.world_scripts_path(_directory), {
		"48:6070": [0x69, 2, 0x00, 0x61, 0x91],
	})
	var data: GameData = GameData.open_directory(_directory)
	data.world_map(1, 1).events["coord_events"][0]["script"] = 0x6070
	data.world_map(1, 1).events["objects"].append({
		"sprite": 1, "x": 9, "y": 6, "x_radius": 2, "y_radius": 2,
		"movement": Gen2WorldObject.MOVEMENT_WANDER, "event_flag": 0xFFFF,
	})
	var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6))
	var walker: Gen2WorldObject = world.objects[0]
	var wanderer: Gen2WorldObject = world.objects[world.objects.size() - 1]
	assert_eq(wanderer.movement, Gen2WorldObject.MOVEMENT_WANDER)

	assert_eq(world.dispatch_script_events()[0]["status"], &"waiting")
	assert_true(walker.scripted_steps, "the object the stream names walks")
	assert_true(wanderer.frozen, "everything else is frozen")
	assert_false(world.script_stops_the_map(), "a wait is HandleMap's own frame")

	var random := RandomNumberGenerator.new()
	random.seed = 7
	var resting: Vector2i = wanderer.cell
	for _frame: int in 240:
		world.advance_object_steps_pass(random)
	assert_eq(wanderer.cell, resting, "a frozen object decides nothing")

	while not world.pending_script_wait().is_empty():
		world.advance_scripted_steps_pass()
		world.advance_script_wait_frame()
	assert_false(wanderer.frozen, "UnfreezeAllObjects runs when the wait ends")
	var moved: bool = false
	for _frame: int in 240:
		world.advance_object_steps_pass(random)
		if wanderer.cell != resting:
			moved = true
			break
	assert_true(moved, "and it wanders again")


## The player's half of the same thing, plus the walk frame that goes with it.
## OBJECT_STEP_FRAME advances once per hardware frame and its two high bits pick
## the drawing, so the frame changes every four.
func test_a_scripted_player_stream_trails_and_advances_the_walk_frame() -> void:
	RomCache.write_json(RomCache.world_movements_path(_directory), {
		"48:6110": [0x0D, 0x0D, 0x47],
	})
	RomCache.write_json(RomCache.world_scripts_path(_directory), {
		"48:6070": [0x69, 0, 0x10, 0x61, 0x91],
	})
	var data: GameData = GameData.open_directory(_directory)
	data.world_map(1, 1).events["coord_events"][0]["script"] = 0x6070
	var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6))
	assert_eq(world.dispatch_script_events()[0]["status"], &"waiting")

	assert_eq(world.player_cell, Vector2i(7, 4), "both cells commit at once")
	assert_eq(world.player_step_offset_cells(), Vector2(0.0, 2.0))
	assert_eq(world.player_walk_frame(), 0)

	for _frame: int in Gen2WorldAPI.STEP_PASSES_WALK:
		assert_true(world.advance_player_step_pass())
	assert_eq(world.player_step_offset_cells(), Vector2(0.0, 1.0), "one step drawn")
	# Eight frames in, the counter is on its third drawing: stand, walk, stand.
	assert_eq(world.player_walk_frame(), 2)

	for _frame: int in Gen2WorldAPI.STEP_PASSES_WALK:
		world.advance_player_step_pass()
	assert_eq(world.player_step_offset_cells(), Vector2.ZERO)
	assert_eq(world.player_cell, Vector2i(7, 4))
	assert_eq(world.player_walk_frame(), 0, "EndSpriteMovement leaves the player standing")


func test_script_movement_still_refuses_a_step_off_the_map() -> void:
	RomCache.write_json(RomCache.world_movements_path(_directory), {
		"48:6100": [0x0F, 0x47],
	})
	RomCache.write_json(RomCache.world_scripts_path(_directory), {
		"48:6070": [0x69, 0, 0x00, 0x61, 0x91],
	})
	var data: GameData = GameData.open_directory(_directory)
	data.world_map(1, 1).events["coord_events"][0]["script"] = 0x6070
	var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(15, 6))
	var results: Array = _run_script(world, world.dispatch_script_events(Vector2i(7, 6)))
	assert_eq(_final_status(results), &"complete")
	assert_eq(world.player_cell, Vector2i(15, 6))
	assert_true(_event_types(results).has(&"movement_blocked"))


## `follow NEWBARKTOWN_TEACHER, PLAYER`, which is what walks the player back out
## of the route and what a swapped pair of operands leaves standing still.
func test_follow_names_the_leader_first_so_the_player_can_be_the_follower() -> void:
	RomCache.write_json(RomCache.world_movements_path(_directory), {
		"48:6100": [0x0F, 0x0F, 0x47],
	})
	RomCache.write_json(RomCache.world_scripts_path(_directory), {
		"48:6080": [0x70, 2, 0, 0x69, 2, 0x00, 0x61, 0x91],
	})
	var data: GameData = GameData.open_directory(_directory)
	data.world_map(1, 1).events["coord_events"][0]["script"] = 0x6080
	var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(4, 6))
	var leader: Gen2WorldObject = world.objects[0]
	var from: Vector2i = leader.cell
	assert_eq(_final_status(_run_script(world, world.dispatch_script_events(Vector2i(7, 6)))),
		&"complete")
	assert_eq(leader.cell, from + Vector2i(2, 0), "the leader walked its own two steps")
	assert_eq(world.player_cell, from + Vector2i(1, 0), "the player followed into its trail")


## `StartFollow` returns on `SetLeaderIfVisible`'s carry, before the
## `ResetFollower` inside `SetFollowerIfVisible` ever runs, so naming a leader
## that is not on the map leaves whoever was already following where they were.
func test_a_follow_naming_an_absent_leader_leaves_the_standing_pair_alone() -> void:
	RomCache.write_json(RomCache.world_movements_path(_directory), {
		"48:6100": [0x0F, 0x0F, 0x47],
	})
	RomCache.write_json(RomCache.world_scripts_path(_directory), {
		"48:6080": [0x70, 2, 0, 0x70, 9, 0, 0x69, 2, 0x00, 0x61, 0x91],
	})
	var data: GameData = GameData.open_directory(_directory)
	data.world_map(1, 1).events["coord_events"][0]["script"] = 0x6080
	var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(4, 6))
	var leader: Gen2WorldObject = world.objects[0]
	var from: Vector2i = leader.cell
	assert_eq(_final_status(_run_script(world, world.dispatch_script_events(Vector2i(7, 6)))),
		&"complete")
	assert_eq(world.player_cell, from + Vector2i(1, 0), "the player still followed")


## `FollowNotExact` moves object1 beside object2 immediately, taking X before Y.
func test_follow_not_exact_places_an_object_follower_beside_its_leader() -> void:
	RomCache.write_json(RomCache.world_scripts_path(_directory), {
		"48:6080": [0x77, 0, 2, 0x91],
	})
	var data: GameData = GameData.open_directory(_directory)
	data.world_map(1, 1).events["coord_events"][0]["script"] = 0x6080
	var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(10, 9))
	var follower: Gen2WorldObject = world.objects[0]
	assert_eq(follower.cell, Vector2i(5, 6))
	assert_eq(_final_status(_run_script(world, world.dispatch_script_events(Vector2i(7, 6)))),
		&"complete")
	assert_eq(follower.cell, Vector2i(9, 9), "X takes precedence when both axes differ")


func test_follow_not_exact_places_the_player_follower_beside_its_leader() -> void:
	RomCache.write_json(RomCache.world_scripts_path(_directory), {
		"48:6080": [0x77, 2, 0, 0x91],
	})
	var data: GameData = GameData.open_directory(_directory)
	data.world_map(1, 1).events["coord_events"][0]["script"] = 0x6080
	var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(10, 9))
	assert_eq(_final_status(_run_script(world, world.dispatch_script_events(Vector2i(7, 6)))),
		&"complete")
	assert_eq(world.player_cell, Vector2i(6, 6), "the second operand is the follower")


## `Script_writetext` is `MapTextbox` and returns. A text ending in `<DONE>`
## owes no press of its own, so the `waitbutton` behind the command is what the
## script holds on; one ending in `<PROMPT>` owes its own.
func test_a_writetext_says_whether_its_text_owes_a_press() -> void:
	RomCache.write_json(RomCache.world_text_path(_directory), {
		"48:7000": [0x00, 0x80, 0x57],
		"48:7010": [0x00, 0x80, 0x58],
	})
	RomCache.write_json(RomCache.world_scripts_path(_directory), {
		"48:6060": [
			Gen2WorldScript.WRITETEXT, 0x00, 0x70, Gen2WorldScript.WAITBUTTON, 0x91,
		],
		"48:6070": [Gen2WorldScript.WRITETEXT, 0x10, 0x70, 0x91],
	})
	for expected: Dictionary in [
		{"script": 0x6060, "prompt": false}, {"script": 0x6070, "prompt": true},
	]:
		var data: GameData = GameData.open_directory(_directory)
		data.world_map(1, 1).events["coord_events"][0]["script"] = int(expected["script"])
		var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(8, 6))
		assert_eq(world.dispatch_script_events(Vector2i(7, 6))[0]["status"], &"waiting")
		var waiting: Dictionary = world.pending_script_input()
		assert_eq(StringName(waiting.get("type", &"")), &"text")
		assert_eq(bool(waiting.get("prompt", true)), bool(expected["prompt"]),
			"script %04X" % int(expected["script"]))


func test_script_items_money_and_coins_commit_as_one_runtime_transaction() -> void:
	var data: GameData = GameData.open_directory(_directory)
	RomCache.write_json(RomCache.world_scripts_path(_directory), {
		"48:6050": [
			0x1F, 3, 2,
			0x22, 0, 0, 0, 0x10,
			0x25, 10, 0,
			0x91,
		],
	})
	data = GameData.open_directory(_directory)
	var state := Gen2WorldState.new({}, {}, {3: 2}, {0: 100}, 20)
	var runner := Gen2WorldScriptRunner.begin(data, state, {
		"kind": &"test", "bank": 48, "script": 0x6050,
	})
	var result: Dictionary = runner.advance()
	assert_eq(result["status"], &"complete")
	assert_eq(state.item_quantity(3), 4)
	assert_eq(state.money(), 110)
	assert_eq(state.coins(), 30)


func test_memcall_and_memjump_follow_far_pointers_supplied_by_runtime_memory() -> void:
	var data: GameData = GameData.open_directory(_directory)
	RomCache.write_json(RomCache.world_scripts_path(_directory), {
		"48:6058": [Gen2WorldScript.MEMCALL, 0x00, 0xD0, Gen2WorldScript.END],
		"48:6068": [Gen2WorldScript.SETEVENT, 9, 0, Gen2WorldScript.END],
		"48:6078": [Gen2WorldScript.MEMJUMP, 0x10, 0xD0, Gen2WorldScript.END],
	})
	data = GameData.open_directory(_directory)
	var state := Gen2WorldState.new()
	var runner := Gen2WorldScriptRunner.begin(data, state, {
		"kind": &"test", "bank": 48, "script": 0x6058,
		"memory_pointers": {
			"0xD000": {"bank": 48, "address": 0x6068},
		},
	})
	var completed: Dictionary = runner.advance()
	assert_eq(completed["status"], &"complete", JSON.stringify(completed))
	assert_true(state.is_event_flag_active(9))

	var jump_runner := Gen2WorldScriptRunner.begin(data, state, {
		"kind": &"test", "bank": 48, "script": 0x6078,
		"memory_pointers": {
			0xD010: {"bank": 48, "address": 0x6068},
		},
	})
	var jumped: Dictionary = jump_runner.advance()
	assert_eq(jumped["status"], &"complete", JSON.stringify(jumped))


## Script_verticalmenu stores wMenuCursorY, which counts from one, so the
## Dragon Shrine's `ifequal 1, .RightAnswer` is asking for the first option.
## cancel_input() keeps the zero the source's carry branch writes.
func test_a_vertical_menu_answers_the_source_one_based_option() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:6C60"] = [
		Gen2WorldScript.LOADMENU, 0x34, 0x12,
		0x59, # verticalmenu, raw Crystal
		Gen2WorldScript.IFEQUAL, 2, 0x70, 0x6C,
		Gen2WorldScript.END,
	]
	scripts["48:6C70"] = [
		Gen2WorldScript.SETVAL, 99,
		Gen2WorldScript.WRITEMEM, 0xD8, 0xD1,
		Gen2WorldScript.END,
	]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)

	var chosen := Gen2WorldState.new()
	var runner := Gen2WorldScriptRunner.begin(data, chosen, {
		"kind": &"test", "bank": 48, "script": 0x6C60,
	})
	assert_eq(runner.advance()["event"]["type"], &"menu")
	# The second option, which the source numbers 2.
	assert_eq(runner.advance(true, 1)["status"], &"complete")
	assert_eq(chosen.script_memory(0xD1D8), 99, "option 1 answered the source's 2")

	var first := Gen2WorldState.new()
	var other := Gen2WorldScriptRunner.begin(data, first, {
		"kind": &"test", "bank": 48, "script": 0x6C60,
	})
	assert_eq(other.advance()["event"]["type"], &"menu")
	assert_eq(other.advance(true, 0)["status"], &"complete")
	assert_eq(first.script_memory(0xD1D8), 0, "option 0 answered the source's 1")

	var cancelled := Gen2WorldState.new()
	var backed_out := Gen2WorldScriptRunner.begin(data, cancelled, {
		"kind": &"test", "bank": 48, "script": 0x6C60,
	})
	assert_eq(backed_out.advance()["event"]["type"], &"menu")
	assert_eq(backed_out.cancel_input()["status"], &"complete")
	assert_eq(cancelled.script_memory(0xD1D8), 0, "cancelling still answers zero")


func test_script_menu_and_battle_are_explicit_runtime_requests() -> void:
	var data: GameData = GameData.open_directory(_directory)
	RomCache.write_json(RomCache.world_scripts_path(_directory), {
		"48:6060": [
			0x4F, 0x34, 0x12,
			0x59,
			0x5D, 25, 5,
			0x5F,
			0x91,
		],
	})
	data = GameData.open_directory(_directory)
	var runner := Gen2WorldScriptRunner.begin(data, Gen2WorldState.new(), {
		"kind": &"test", "bank": 48, "script": 0x6060,
	})
	var menu: Dictionary = runner.advance()
	assert_eq(menu["status"], &"waiting")
	assert_eq(menu["event"]["type"], &"menu")
	assert_eq(menu["event"]["header"]["address"], 0x1234)

	var still_menu: Dictionary = runner.advance(true)
	assert_eq(still_menu["status"], &"waiting")
	var battle: Dictionary = runner.advance(true, 0)
	assert_eq(battle["status"], &"waiting")
	assert_eq(battle["event"]["type"], &"runtime_request")
	assert_eq(battle["event"]["request"]["kind"], &"battle_requested")
	assert_eq(battle["event"]["request"]["values"]["pokemon"], 25)

	var still_waiting: Dictionary = runner.advance(true)
	assert_eq(still_waiting["status"], &"waiting")

	var complete: Dictionary = runner.complete_runtime_request({
		"ok": true, "outcome": Gen2WorldBattleAdapter.OUTCOME_WON,
	})
	assert_eq(complete["status"], &"complete")
	assert_true(complete["events"].any(func(event: Dictionary) -> bool:
		return event.get("type", &"") == &"battle_completed"
	))


func test_missing_audio_data_does_not_acknowledge_an_audio_request() -> void:
	var data: GameData = GameData.open_directory(_directory)
	RomCache.write_json(RomCache.world_scripts_path(_directory), {
		"48:6098": [0x7F, 0x34, 0x12, 0x91],
	})
	data = GameData.open_directory(_directory)
	data.world_map(1, 1).events["coord_events"][0]["script"] = 0x6098
	var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6))
	var waiting: Array = world.dispatch_script_events()
	assert_eq(waiting[0]["status"], &"waiting")
	assert_eq(world.pending_runtime_request()["kind"], &"audio_requested")
	var unavailable: Dictionary = Gen2WorldHost.complete_runtime_request(world, {"ok": true})
	assert_false(unavailable["ok"])
	assert_eq(unavailable["reason"], &"audio_data_unavailable")
	assert_eq(world.pending_runtime_request()["kind"], &"audio_requested")


func test_swarm_runtime_request_commits_its_map_indices_as_one_transaction() -> void:
	var data: GameData = GameData.open_directory(_directory)
	RomCache.write_json(RomCache.world_scripts_path(_directory), {
		# Crystal inserts verbosegiveitemvar at $9f; swarm moves to $a0 and
		# carries the event-flag byte before its two map indices.
		"48:60B0": [0xA0, 0, 1, 2, 0x91],
	})
	data = GameData.open_directory(_directory)
	var state := Gen2WorldState.new()
	var runner := Gen2WorldScriptRunner.begin(data, state, {
		"kind": &"test", "bank": 48, "script": 0x60B0,
	})
	var waiting: Dictionary = runner.advance()
	assert_eq(waiting["status"], &"waiting")
	assert_eq(waiting["event"]["request"]["kind"], &"swarm_requested")
	assert_eq(state.swarm_map(), Vector2i(-1, -1))
	var complete: Dictionary = runner.complete_runtime_request({
		"ok": true, "active": true, "map_group": 1, "map_number": 2,
		"fishing_species": 0xD3,
	})
	assert_eq(complete["status"], &"complete")
	assert_eq(state.swarm_map(), Vector2i(1, 2))
	assert_eq(state.fishing_swarm_species(), 0xD3)


## Crystal's two swarms are two WRAM pairs with a `wSwarmFlags` bit each, and
## `_SwarmWildmonCheck` tries Dunsparce before Yanma, so setting one leaves the
## other standing. pokegold has one pair and its `StoreSwarmMapIndices` takes no
## kind at all.
func test_the_two_crystal_swarms_stand_at_once() -> void:
	RomCache.write_json(RomCache.world_scripts_path(_directory), {
		"48:60B0": [0xA0, Gen2WorldState.SWARM_DUNSPARCE, 1, 2, 0x91],
		"48:60C0": [0xA0, Gen2WorldState.SWARM_YANMA, 3, 4, 0x91],
	})
	var data: GameData = GameData.open_directory(_directory)
	var state := Gen2WorldState.new()
	for entry: Array in [
		[0x60B0, Gen2WorldState.SWARM_DUNSPARCE, 1, 2],
		[0x60C0, Gen2WorldState.SWARM_YANMA, 3, 4],
	]:
		var runner := Gen2WorldScriptRunner.begin(data, state, {
			"kind": &"test", "bank": 48, "script": int(entry[0]),
		})
		var waiting: Dictionary = runner.advance()
		assert_eq(waiting["event"]["request"]["values"]["kind"], int(entry[1]))
		var done: Dictionary = runner.complete_runtime_request({
			"ok": true, "active": true,
			"map_group": int(entry[2]), "map_number": int(entry[3]),
		})
		assert_eq(done["status"], &"complete")

	assert_eq(state.swarm_map(Gen2WorldState.SWARM_DUNSPARCE), Vector2i(1, 2))
	assert_eq(state.swarm_map(Gen2WorldState.SWARM_YANMA), Vector2i(3, 4))
	assert_true(state.swarm_active_on(1, 2))
	assert_true(state.swarm_active_on(3, 4))
	assert_false(state.swarm_active_on(1, 4))

	var restored: Gen2WorldState = Gen2WorldState.from_dict(state.to_dict())
	assert_eq(restored.swarm_map(Gen2WorldState.SWARM_YANMA), Vector2i(3, 4))
	# A state written before the second slot existed restores with Yanma clear.
	var old_state: Dictionary = state.to_dict()
	old_state.erase("yanma_swarm_map")
	assert_eq(
		Gen2WorldState.from_dict(old_state).swarm_map(Gen2WorldState.SWARM_YANMA),
		Vector2i(-1, -1),
	)


func test_crystal_engine_flags_and_hall_of_fame_commit_at_script_end() -> void:
	RomCache.write_json(RomCache.world_scripts_path(_directory), {
		"48:60C0": [
			0x36, Gen2WorldState.ENGINE_GOLDENROD_UNDERGROUND_MERCHANT_CLOSED, 0,
			0x34, Gen2WorldState.ENGINE_GOLDENROD_UNDERGROUND_MERCHANT_CLOSED, 0,
			0x09, 0xD0, 0x60,
			0x91,
		],
		"48:60D0": [0x33, 7, 0, 0x91],
		# halloffame is Crystal $a1: pokegold's $9f plus farjumptext at $52 and
		# verbosegiveitemvar at $9f. Crystal $a0 is swarm.
		"48:60E0": [0xA1, 0x91],
	})
	var data: GameData = GameData.open_directory(_directory)
	var state := Gen2WorldState.new()
	var flag_runner := Gen2WorldScriptRunner.begin(data, state, {
		"kind": &"test", "bank": 48, "script": 0x60C0,
	})
	var flag_result: Dictionary = flag_runner.advance()
	assert_eq(flag_result["status"], &"complete")
	assert_true(state.bargain_merchant_closed())
	assert_true(state.is_event_flag_active(7))

	var hall_runner := Gen2WorldScriptRunner.begin(data, state, {
		"kind": &"test", "bank": 48, "script": 0x60E0,
	})
	var hall_result: Dictionary = hall_runner.advance()
	assert_eq(hall_result["status"], &"complete")
	assert_true(state.hall_of_fame())
	assert_true(hall_result["events"].any(func(event: Dictionary) -> bool:
		return event.get("type", &"") == &"hall_of_fame_requested"
	))


## Script_credits farcalls RedCredits and falls into the same Script_endall tail
## as Script_halloffame (engine/overworld/scripting.asm's ReturnFromCredits), so
## the cartridge commits no flag. The port records the completion in `beat_red`,
## which has no cartridge flag. maps/SilverCaveRoom3.asm's Red is its one call site.
func test_credits_records_beat_red_and_no_cartridge_flag() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	# credits is Crystal $a2: pokegold's $a0 plus farjumptext at $52 and
	# verbosegiveitemvar at $9f.
	scripts["48:6100"] = [0xA2, Gen2WorldScript.END]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)
	var state := Gen2WorldState.new()
	var runner := Gen2WorldScriptRunner.begin(data, state, {
		"kind": &"test", "bank": 48, "script": 0x6100,
	})

	var result: Dictionary = runner.advance()

	assert_eq(result["status"], &"complete", JSON.stringify(result))
	assert_eq(state.beat_red, 1)
	assert_false(state.hall_of_fame())
	assert_eq(state.engine_flags().size(), 0)
	assert_eq(result["events"].filter(func(event: Dictionary) -> bool:
		return event.get("type", &"") == &"credits_requested"
	).size(), 1)


## ProfOaksPCBoot prints, counts the set bits in wPokedexSeen and wPokedexCaught
## and waits for a button (engine/events/prof_oaks_pc.asm). Oak's Kanto script
## reaches it on every branch, including the one that opens Mt. Silver.
func test_prof_oaks_pc_boot_is_presentation_and_writes_nothing() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:6110"] = [Gen2WorldScript.SPECIAL, 101, 0, Gen2WorldScript.END]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)
	var state := Gen2WorldState.new()
	var runner := Gen2WorldScriptRunner.begin(data, state, {
		"kind": &"test", "bank": 48, "script": 0x6110,
	})

	var result: Dictionary = runner.advance()

	assert_eq(result["status"], &"complete", JSON.stringify(result))
	assert_eq(state.event_flags().size(), 0)
	assert_eq(state.engine_flags().size(), 0)
	assert_true(result["events"].any(func(event: Dictionary) -> bool:
		return event.get("type", &"") == &"presentation_special_applied" \
			and event.get("kind", &"") == &"prof_oaks_pc_boot"
	), JSON.stringify(result["events"]))


## `wait` is one of the commands Crystal added, so it has no pokegold opcode and
## has to be answered from the raw byte. Script_wait delays its operand times six
## frames and reads nothing; the two Magnet Train stations are its only call
## sites in either pin.
func test_wait_is_timing_only_and_reports_its_frame_count() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:6140"] = [0xA8, 20, Gen2WorldScript.END]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)
	var state := Gen2WorldState.new()
	var runner := Gen2WorldScriptRunner.begin(data, state, {
		"kind": &"test", "bank": 48, "script": 0x6140,
	})

	var result: Dictionary = runner.advance()

	assert_eq(result["status"], &"waiting", JSON.stringify(result))
	assert_eq(runner.pending_wait()["wait"], Gen2WorldScriptRunner.WAIT_FRAMES)
	assert_eq(runner.pending_wait()["frames"], 120, "twenty units of six frames")
	assert_eq(state.event_flags().size(), 0)
	assert_true(result["events"].any(func(event: Dictionary) -> bool:
		return event.get("type", &"") == &"script_timing_requested" \
			and event.get("kind", &"") == &"wait" \
			and int(event.get("frames", 0)) == 120
	), JSON.stringify(result["events"]))
	assert_eq(runner.advance(true)["status"], &"waiting", "a button does not end it")
	assert_eq(runner.complete_wait()["status"], &"complete")


## Script_newloadmap sets hMapEntryMethod and re-enters the map, then yields
## rather than ending: StopScript only clears SCRIPT_RUNNING in wScriptFlags, so
## the commands after it still run. FallIntoMapScript's pitfall animation is the
## proof (engine/overworld/events.asm).
func test_newloadmap_carries_its_entry_method_and_does_not_end_the_script() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	# newloadmap is Crystal $8a: pokegold's $89 plus farjumptext at $52.
	scripts["48:6150"] = [
		0x8A, 0xF9, Gen2WorldScript.SETEVENT, 44, 0, Gen2WorldScript.END,
	]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)
	var state := Gen2WorldState.new()
	var runner := Gen2WorldScriptRunner.begin(data, state, {
		"kind": &"test", "bank": 48, "script": 0x6150,
	})

	var result: Dictionary = runner.advance()

	assert_eq(result["status"], &"complete", JSON.stringify(result))
	assert_true(result["events"].any(func(event: Dictionary) -> bool:
		return event.get("type", &"") == &"map_entry_method_requested" \
			and int(event.get("method", 0)) == 0xF9
	), JSON.stringify(result["events"]))
	assert_true(state.is_event_flag_active(44), "the command after newloadmap ran")


## MagnetTrain runs its own loop with the map suspended behind it, so the script
## waits on the ride rather than running on. It reads wScriptVar for the
## direction, which a preceding SETVAL loads, and writes nothing the overworld
## can observe.
func test_magnet_train_special_waits_on_the_ride_and_writes_nothing() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	for row: Array in [["48:6160", 1], ["48:6170", 0]]:
		scripts[row[0]] = [
			Gen2WorldScript.SETVAL, int(row[1]),
			Gen2WorldScript.SPECIAL, 35, 0, Gen2WorldScript.END,
		]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)

	for row: Array in [["48:6160", 0x6160, true], ["48:6170", 0x6170, false]]:
		var state := Gen2WorldState.new()
		var runner := Gen2WorldScriptRunner.begin(data, state, {
			"kind": &"test", "bank": 48, "script": int(row[1]),
		})

		var result: Dictionary = runner.advance()

		assert_eq(result["status"], &"waiting", JSON.stringify(result))
		assert_eq(state.event_flags().size(), 0)
		assert_eq(state.engine_flags().size(), 0)
		var request: Dictionary = result["event"]["request"]
		assert_eq(request["kind"], &"magnet_train_requested")
		assert_eq(bool(request["values"]["to_goldenrod"]), bool(row[2]))


## GetMonSprite's `.Variable` branch reads wVariableSprites and falls through to
## `.NoBreedmon` when the slot is still zero, which answers SPRITE_CHRIS rather
## than nothing (engine/overworld/overworld.asm). Slot $fd carries no row in
## either corpus, so it is the one that still reaches the fallback: every slot a
## map stands an object on is seeded or filled, which is the test below.
func test_an_unassigned_variable_sprite_still_occupies_and_is_talkable() -> void:
	var data: GameData = GameData.open_directory(_directory)
	var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6))
	var objects: Array = world.current_map.events["objects"]
	objects[0]["sprite"] = Gen2WorldScriptRunner.VARIABLE_SPRITE_BASE + 0x0D
	objects[0]["x"] = 7
	objects[0]["y"] = 5
	world.reload_current_map()

	var standing: Gen2WorldObject = world.object_at(Vector2i(7, 5))

	assert_not_null(standing, "an unassigned variable sprite left the cell empty")
	assert_eq(standing.sprite_number, Gen2WorldAPI.SPRITE_CHRIS)
	assert_false(world.can_walk_to(Vector2i(7, 5)), "it did not occupy its cell")


## `wVariableSprites` is inside `wPlayerData`, which `SaveData` copies whole into
## `sPlayerData` (ram/wram.asm, engine/menus/save.asm), so a row assigned in one
## session opens the next one still assigned. Keeping the table on the loaded
## world instead drew Route 40's swimmers, Azalea's Rockets and the Copycat as
## the player on every reload.
func test_a_variablesprite_assignment_survives_a_save() -> void:
	var data: GameData = GameData.open_directory(_directory)
	var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6))
	var objects: Array = world.current_map.events["objects"]
	objects[0]["sprite"] = Gen2WorldScriptRunner.VARIABLE_SPRITE_BASE + 0x05
	objects[0]["x"] = 7
	objects[0]["y"] = 5
	world.reload_current_map()

	# InitializeEventsScript's own row for SPRITE_OLIVINE_RIVAL.
	assert_eq(world.object_at(Vector2i(7, 5)).sprite_number, 0x04)

	world.state.set_variable_sprite(
		Gen2WorldScriptRunner.VARIABLE_SPRITE_BASE + 0x05, 0x31
	)
	var reopened: Gen2WorldState = Gen2WorldState.from_dict(world.state.to_dict())
	var next_session: Gen2WorldAPI = Gen2WorldAPI.open(
		data, 1, 1, Vector2i(7, 6), reopened
	)
	next_session.current_map.events["objects"][0]["sprite"] = \
		Gen2WorldScriptRunner.VARIABLE_SPRITE_BASE + 0x05
	next_session.current_map.events["objects"][0]["x"] = 7
	next_session.current_map.events["objects"][0]["y"] = 5
	next_session.reload_current_map()

	assert_eq(next_session.object_at(Vector2i(7, 5)).sprite_number, 0x31)


## `GetMonSprite`'s two `.BreedMon` branches read wBreedMon1Species and
## wBreedMon2Species and hand the species to `LoadOverworldMonIcon`, so Route
## 34's two day care objects are drawn as whatever is boarding there. An empty
## slot is `.NoBreedmon`, which is the same `ld a, WALKING_SPRITE` the
## unassigned variable sprite above answers with.
func test_a_day_care_object_is_drawn_as_the_mon_boarding_there() -> void:
	var data: GameData = GameData.open_directory(_directory)
	var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6))
	var objects: Array = world.current_map.events["objects"]
	objects[0]["sprite"] = Gen2WorldAPI.SPRITE_DAY_CARE_MON_1
	objects[0]["x"] = 7
	objects[0]["y"] = 5

	world.reload_current_map()
	var empty: Gen2WorldObject = world.object_at(Vector2i(7, 5))
	assert_not_null(empty, "an empty day care slot left the cell empty")
	assert_eq(empty.sprite_number, Gen2WorldAPI.SPRITE_CHRIS, "and it drew nothing")

	var boarder := Gen2SaveMon.new()
	boarder.species = 1
	world.state.set_day_care_mon(0, boarder)
	world.reload_current_map()

	var standing: Gen2WorldObject = world.object_at(Vector2i(7, 5))
	assert_not_null(standing)
	assert_eq(
		standing.sprite_number, Gen2WorldAPI.SPRITE_DAY_CARE_MON_1,
		"a boarding mon was still drawn as the player"
	)


## `ReadObjectEvents` builds wMapObjects from map data and `LoadSpriteGFX` fills
## VRAM afterwards, so an object exists before its graphics do and none of
## IsNPCAtCoord, CheckFacingObject or CanObjectMoveInDirection asks what loaded.
## A sprite this build cannot draw, a Pokemon sprite among them, therefore has to
## keep blocking and keep answering A: Vermilion's SPRITE_MACHOP and Celadon's
## SPRITE_POLIWAG were both walked straight through while that was not true.
func test_an_object_whose_sprite_is_missing_still_blocks_and_is_talkable() -> void:
	var data: GameData = GameData.open_directory(_directory)
	var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6))
	var objects: Array = world.current_map.events["objects"]
	# Outside the complete SPRITE_POKEMON range and below SPRITE_VARS, so it
	# resolves to nothing at all rather than to an icon or variable fallback.
	objects[0]["sprite"] = 0xA3
	objects[0]["x"] = 7
	objects[0]["y"] = 5
	world.reload_current_map()

	var standing: Gen2WorldObject = world.object_at(Vector2i(7, 5))
	assert_not_null(standing, "a missing sprite emptied the cell")
	assert_null(standing.sprite, "and the fixture really cannot draw it")
	assert_false(world.can_walk_to(Vector2i(7, 5)), "it did not occupy its cell")

	# Drawing is the one thing that may ask for a sprite.
	assert_eq(world.visible_objects().size(), 0)
	assert_eq(world.active_objects().size(), 1)

	world.player_facing = Gen2WorldSprite.FACING_UP
	assert_false(world.interact().is_empty(), "and it could not be talked to")


## constants/event_flags.asm, the flag Oak sets on the sixteen-badge branch.
const EVENT_OPENED_MT_SILVER: int = 1871


## maps/OaksLab.asm's Oak reads VAR_BADGES and opens Mt. Silver only on
## `ifequal NUM_BADGES`, which is NUM_JOHTO_BADGES + NUM_KANTO_BADGES = 16
## (constants/ram_constants.asm). Eight badges take `.Complain` instead, so the
## count has to span both badge bytes for the walk west to be earned.
func test_oaks_lab_opens_mt_silver_only_on_all_sixteen_badges() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:6120"] = [
		Gen2WorldScript.READVAR, 0x07,
		Gen2WorldScript.IFEQUAL, 16, 0x30, 0x61,
		Gen2WorldScript.END,
	]
	scripts["48:6130"] = [
		Gen2WorldScript.SETEVENT, EVENT_OPENED_MT_SILVER & 0xFF,
		EVENT_OPENED_MT_SILVER >> 8, Gen2WorldScript.END,
	]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)

	for badges: int in [8, 16]:
		var state := Gen2WorldState.new()
		for badge: int in range(badges):
			state.set_engine_flag(Gen2WorldState.badge_flag(badge))
		var runner := Gen2WorldScriptRunner.begin(data, state, {
			"kind": &"test", "bank": 48, "script": 0x6120,
		})

		var result: Dictionary = runner.advance()

		assert_eq(result["status"], &"complete", JSON.stringify(result))
		assert_eq(state.badge_count(), badges)
		assert_eq(
			state.is_event_flag_active(EVENT_OPENED_MT_SILVER), badges == 16,
			"%d badges" % badges
		)


## LancesRoomLanceScript ends on `warpfacing UP, HALL_OF_FAME, 4, 13`, and the
## Hall of Fame's own scene is what runs `halloffame`. A map scene queued by a
## warp is picked up by the same run_event_queue() loop that took the warp, so
## both happen inside one drain and the presentation event surfaces on the
## warping dispatch's results rather than on a later dispatch_map_entry().
##
## The facing is the other half: Script_warpfacing writes it before the warp and
## nothing in the map load clears it.
func test_a_warpfacing_runs_the_target_map_scene_in_the_same_event_queue() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	# Raw Crystal bytes: warpfacing is source $a1, sdefer $8c, halloffame $9f.
	scripts["48:6300"] = [0xA3, Gen2WorldSprite.FACING_UP, 1, 2, 2, 2, Gen2WorldScript.END]
	scripts["48:6310"] = [0x8D, 0x20, 0x63, Gen2WorldScript.END]
	scripts["48:6320"] = [Gen2WorldScript.SETEVENT, 31, 0, 0xA1, Gen2WorldScript.END]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)
	var target_map: Gen2WorldMap = data.world_map(1, 2)
	target_map.scripts["callbacks"] = []
	target_map.scripts["scenes"] = [{"id": 0, "script": 0x6310}]
	target_map.collision[2 * target_map.collision_width + 2] = 0x7A

	var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6))
	world.current_map.events["coord_events"][0]["script"] = 0x6300
	var results: Array = world.dispatch_script_events()

	assert_eq(world.map_id(), Vector2i(1, 2))
	assert_eq(world.player_cell, Vector2i(2, 2))
	assert_eq(world.player_facing, Gen2WorldSprite.FACING_UP)
	assert_true(world.event_flag_active(31))
	assert_true(world.state.hall_of_fame())
	assert_true(results.any(func(result: Dictionary) -> bool:
		return result.get("events", []).any(func(event: Dictionary) -> bool:
			return event.get("type", &"") == &"hall_of_fame_requested"
		)
	))


## The same handoff, but with the warp reached from a host request rather than a
## text pause: `OlivinePortSailorAtGangwayScript` plays a sound and then warps
## onto the S.S. Aqua, so the ship's entry scene resumes through
## complete_runtime_request() instead of run_event_queue(). Dropping the pending
## scene there left the player standing in the ship's doorway.
func test_a_warp_taken_while_resuming_a_host_request_still_runs_the_map_scene() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	# playsound, then warp to map 1/2. Raw Crystal: playsound $85, warp $3c.
	scripts["48:6400"] = [0x85, 0x1C, 0x00, 0x3C, 1, 2, 2, 2, Gen2WorldScript.END]
	scripts["48:6410"] = [0x8D, 0x20, 0x64, Gen2WorldScript.END]
	scripts["48:6420"] = [Gen2WorldScript.SETEVENT, 41, 0, Gen2WorldScript.END]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)
	var target_map: Gen2WorldMap = data.world_map(1, 2)
	target_map.scripts["callbacks"] = []
	target_map.scripts["scenes"] = [{"id": 0, "script": 0x6410}]

	var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6))
	world.current_map.events["coord_events"][0]["script"] = 0x6400
	var results: Array = world.dispatch_script_events()
	assert_false(world.pending_runtime_request().is_empty(), "the sound should be pending")

	results = world.complete_runtime_request({"ok": true})
	assert_eq(world.map_id(), Vector2i(1, 2))
	assert_true(
		world.event_flag_active(41),
		"the destination's map scene did not run on the resume"
	)
	assert_false(results.is_empty())


func test_the_source_random_command_rolls_on_the_injected_generator() -> void:
	# RANDOM 4, then set one of four event flags by the value it rolled.
	RomCache.write_json(RomCache.world_scripts_path(_directory), {
		"48:6100": [
			0x17, 4,
			0x06, 0, 0x10, 0x61,
			0x06, 1, 0x20, 0x61,
			0x06, 2, 0x30, 0x61,
			0x33, 103, 0, 0x91,
		],
		"48:6110": [0x33, 100, 0, 0x91],
		"48:6120": [0x33, 101, 0, 0x91],
		"48:6130": [0x33, 102, 0, 0x91],
	})
	var data: GameData = GameData.open_directory(_directory)

	# A seeded generator has to reproduce the branch. Before this was injected the
	# command rolled on the engine's global generator, which no seed can reach, so
	# a script that branches on RANDOM could not be pinned by a test or replayed.
	var rolled: Array[int] = []
	for attempt: int in 2:
		var random := RandomNumberGenerator.new()
		random.seed = 20250806
		var state := Gen2WorldState.new()
		var runner := Gen2WorldScriptRunner.begin(
			data, state, {"kind": &"test", "bank": 48, "script": 0x6100},
			Callable(), random
		)
		assert_eq(runner.advance()["status"], &"complete")
		for flag: int in [100, 101, 102, 103]:
			if state.is_event_flag_active(flag):
				rolled.append(flag)
	assert_eq(rolled.size(), 2)
	assert_eq(rolled[0], rolled[1])

	# And the roll has to be a roll: over many seeds it must not always land in
	# the same branch.
	var seen: Dictionary = {}
	for attempt: int in 40:
		var random := RandomNumberGenerator.new()
		random.seed = attempt
		var state := Gen2WorldState.new()
		var runner := Gen2WorldScriptRunner.begin(
			data, state, {"kind": &"test", "bank": 48, "script": 0x6100},
			Callable(), random
		)
		runner.advance()
		for flag: int in [100, 101, 102, 103]:
			if state.is_event_flag_active(flag):
				seen[flag] = true
	assert_gt(seen.size(), 1, "RANDOM must reach more than one branch")


func test_world_snapshot_round_trips_map_player_and_mutable_state() -> void:
	var data: GameData = GameData.open_directory(_directory)
	var state := Gen2WorldState.new({}, {"1:1": 3}, {4: 2}, {0: 100}, 7, {9: true}, 5, Vector2i(1, 1), 0xD3, [], true)
	state.set_hall_of_fame()
	var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(8, 6), state)
	world.set_world_clock(2, 7, 12)
	## The clock crossing a day is CheckDailyResetTimer, which ends a Crystal
	## swarm, so the one this round trip carries is set after it.
	world.state.set_swarm_map(Vector2i(1, 1))
	world.set_daylight_saving_time_enabled(true)
	world.player_facing = Gen2WorldSprite.FACING_LEFT
	assert_true(world.set_movement_mode(Gen2WorldAPI.MOVEMENT_SURF)["ok"])
	var snapshot: Gen2WorldSnapshot = world.snapshot()
	world.state.set_repel_steps(99)
	assert_eq(snapshot.world_state.repel_steps(), 5)
	var encoded: Dictionary = snapshot.to_dict()
	var decoded := Gen2WorldSnapshot.from_dict(encoded)
	var restored: Gen2WorldAPI = Gen2WorldAPI.open_snapshot(data, decoded)
	assert_not_null(restored)
	assert_eq(restored.map_id(), Vector2i(1, 1))
	assert_eq(restored.player_cell, Vector2i(8, 6))
	assert_eq(restored.player_facing, Gen2WorldSprite.FACING_LEFT)
	assert_eq(restored.movement_mode, Gen2WorldAPI.MOVEMENT_SURF)
	assert_eq(restored.world_clock(), {"day": 2, "hour": 7, "minute": 12, "cur_day": 2})
	assert_true(restored.daylight_saving_time_enabled())
	assert_eq(restored.state.map_scene(1, 1), 3)
	assert_eq(restored.state.repel_steps(), 5)
	assert_eq(restored.state.swarm_map(), Vector2i(1, 1))
	assert_true(restored.state.just_battled())
	assert_true(restored.state.hall_of_fame())
	var schedule_random := RandomNumberGenerator.new()
	schedule_random.seed = 4046
	var schedule: Dictionary = restored.advance_schedule(schedule_random)
	assert_true(schedule["ok"])
	assert_eq(schedule["kind"], &"world_schedule_updated")


func test_schedule_refuses_active_roaming_without_a_random_stream() -> void:
	var data: GameData = GameData.open_directory(_directory)
	var state := Gen2WorldState.new()
	var initial: Array = [{"species": 243, "level": 40, "map_group": 1, "map_number": 1}]
	state.set_event_flag(Gen2WorldState.EVENT_RELEASED_THE_BEASTS)
	state.init_roaming_mons(initial)
	var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(8, 6), state)

	var result: Dictionary = world.advance_schedule()
	assert_false(result["ok"])
	assert_eq(result["kind"], &"world_schedule_failed")
	assert_eq(result["reason"], &"missing_schedule_random")
	assert_eq(result["roaming"], [])
	assert_eq(state.roaming_mons_on(1, 1).size(), 1, "nothing moved")


func test_world_clock_day_change_clears_daily_engine_flags() -> void:
	var state := Gen2WorldState.new()
	state.set_hall_of_fame()
	state.set_engine_flag(Gen2WorldState.ENGINE_GOLDENROD_UNDERGROUND_MERCHANT_CLOSED)
	var world: Gen2WorldAPI = _world(Vector2i(8, 6), state)
	world.set_world_clock(0, 23, 59)
	world.set_world_clock(1, 0, 0)
	assert_true(world.state.hall_of_fame())
	assert_false(world.state.bargain_merchant_closed())
	## `wCurDay`, not the weekday: a week away lands on the same weekday and is
	## still seven days to `CheckDailyResetTimer` and `CheckPokerusTick`.
	world.state.set_engine_flag(Gen2WorldState.ENGINE_GOLDENROD_UNDERGROUND_MERCHANT_CLOSED)
	world.take_pokerus_days()
	world.set_world_clock(1, 0, 0, world.world_cur_day + 7)
	assert_false(world.state.bargain_merchant_closed())
	assert_eq(world.take_pokerus_days(), 7)


func test_battle_request_keeps_trainer_source_and_result_text_pointers() -> void:
	var data: GameData = GameData.open_directory(_directory)
	RomCache.write_json(RomCache.world_scripts_path(_directory), {
		"48:6090": [
			0x64, 0x00, 0x70, 0x00, 0x71,
			0x5E, 1, 0,
			0x5F,
			0x91,
		],
	})
	data = GameData.open_directory(_directory)
	var runner := Gen2WorldScriptRunner.begin(data, Gen2WorldState.new(), {
		"kind": &"sight", "map_group": 1, "map_number": 1, "bank": 48,
		"script": 0x6090, "object_index": 2,
		"distance": 3, "direction": Vector2i.DOWN,
		"event": {"event_flag": 0x1234, "object_index": 2},
	})
	var waiting: Dictionary = runner.advance()
	assert_eq(waiting["status"], &"waiting")
	var values: Dictionary = waiting["event"]["request"]["values"]
	assert_eq(values["kind"], &"trainer")
	assert_eq(values["trainer_group"], 1)
	assert_eq(values["trainer_id"], 0)
	assert_eq(values["event"]["event_flag"], 0x1234)
	assert_eq(values["object_index"], 2)
	assert_eq(values["distance"], 3)
	assert_eq(values["win_text"]["bank"], 48)
	assert_eq(values["win_text"]["address"], 0x7000)
	assert_eq(values["loss_text"]["address"], 0x7100)


func test_real_trainer_metadata_runs_seen_text_battle_and_beaten_flag() -> void:
	var world: Gen2WorldAPI = _world(Vector2i(5, 4))
	var trainer: Gen2WorldObject = world.objects[0]
	trainer.object_type = Gen2WorldObject.OBJECTTYPE_TRAINER
	trainer.sight_range = 3
	trainer.facing = Gen2WorldSprite.FACING_UP
	trainer.trainer_data = {
		"event_flag": 42,
		"trainer_group": 1,
		"trainer_id": 1,
		"seen_text": {"bank": 48, "address": 0x7000},
		"win_text": {"bank": 48, "address": 0x7000},
		"loss_text": {"bank": 48, "address": 0x7000},
		"after_script": 0x6040,
	}
	var audio: Array = world.dispatch_sight_events()
	assert_eq(audio[0]["status"], &"waiting")
	assert_eq(audio[0]["event"]["type"], &"runtime_request")
	assert_eq(audio[0]["event"]["request"]["kind"], &"audio_requested")
	assert_eq(audio[0]["event"]["request"]["values"]["kind"], &"encounter_music")
	var approach: Array = world.complete_runtime_request({
		"ok": true, "audio_played": false,
	})
	assert_eq(approach[0]["status"], &"waiting")
	assert_eq(approach[0]["event"]["type"], &"runtime_request")
	assert_eq(approach[0]["event"]["request"]["kind"], &"trainer_approach_requested")
	var approach_values: Dictionary = approach[0]["event"]["request"]["values"]
	assert_eq(approach_values["object_index"], 0)
	assert_eq(approach_values["distance"], 2)
	assert_eq(approach_values["direction"], Vector2i.UP)
	var plan: Dictionary = world.start_trainer_approach(
		int(approach_values["object_index"]), approach_values["direction"],
		int(approach_values["distance"])
	)
	assert_true(plan["ok"])
	assert_eq(plan["path"], [Vector2i.UP])
	assert_eq(world.objects[0].emote_remaining, Gen2WorldAPI.TRAINER_SHOCK_FRAMES)
	for _frame: int in Gen2WorldAPI.TRAINER_SHOCK_FRAMES - 1:
		world.advance_emotes_frame()
	assert_true(world.objects[0].emote_visible)
	assert_true(world.advance_emotes_frame())
	assert_false(world.objects[0].emote_visible)
	var step: Dictionary = world.advance_trainer_approach_step(0, Vector2i.UP)
	assert_true(step["ok"])
	assert_eq(world.objects[0].cell, Vector2i(5, 5))
	## The screen's own `tick_step` spends the walk before the approach ends.
	while (world.objects[0] as Gen2WorldObject).tick_step():
		pass
	var finished: Dictionary = world.finish_trainer_approach(0)
	assert_true(finished["ok"])
	assert_eq(finished["facing"], Gen2WorldSprite.FACING_UP)
	assert_eq(finished["player_facing"], Gen2WorldSprite.FACING_DOWN)
	assert_eq(world.player_facing, Gen2WorldSprite.FACING_DOWN)
	var text: Array = world.complete_runtime_request({
		"ok": true, "object_index": 0, "path": plan["path"],
	})
	assert_eq(text[0]["status"], &"waiting")
	assert_eq(text[0]["event"]["type"], &"text")
	assert_eq(text[0]["event"]["text"], "AB")
	var button: Array = world.run_event_queue(true)
	assert_eq(button[0]["event"]["type"], &"button")
	var battle: Array = world.run_event_queue(true)
	assert_eq(battle[0]["event"]["type"], &"runtime_request")
	assert_eq(battle[0]["event"]["request"]["kind"], &"battle_requested")
	var values: Dictionary = battle[0]["event"]["request"]["values"]
	assert_eq(values["trainer_group"], 1)
	assert_eq(values["trainer_id"], 0)
	assert_eq(values["win_text"]["address"], 0x7000)
	var complete: Array = world.complete_runtime_request({
		"ok": true, "outcome": Gen2WorldBattleAdapter.OUTCOME_WON,
	})
	assert_eq(complete[0]["status"], &"complete")
	assert_true(world.state.is_event_flag_active(42))
	assert_true(complete[0]["events"].any(func(event: Dictionary) -> bool:
		return event.get("type", &"") == &"battle_map_reload_requested"
	))
	assert_true(world.dispatch_sight_events().is_empty())
	assert_true((world.objects[0] as Gen2WorldObject).active)
	assert_false((world.objects[0] as Gen2WorldObject).event_flag_active(world.state))
	assert_true((world.objects[0] as Gen2WorldObject).trainer_flag_active(world.state))

	var after_battle: Array = world.interact()
	assert_eq(after_battle.size(), 1)
	assert_eq(after_battle[0]["status"], &"complete")
	assert_eq(after_battle[0]["source"]["trainer_phase"], &"after")
	assert_eq(after_battle[0]["source"]["script"], 0x6040)


## The approach is `applymovementlasttalked wMovementBuffer`, so every step
## reaches NormalStep (engine/overworld/movement.asm) and no permission stands
## between a seen trainer and the cell beside the player. Cerulean Gym is what
## needs it: its three swimmers stand on the pool.
func test_trainer_approach_crosses_water_a_wandering_object_could_not() -> void:
	var world: Gen2WorldAPI = _world(Vector2i(8, 5))
	var trainer: Gen2WorldObject = world.objects[0]
	trainer.cell = Vector2i(8, 8)
	trainer.object_type = Gen2WorldObject.OBJECTTYPE_TRAINER
	assert_eq(world.collision_permission_at(Vector2i(8, 7)), Gen2WorldCollision.WATER_TILE)
	assert_false(world.can_object_walk_to(Vector2i(8, 7), trainer, Vector2i.UP))

	var plan: Dictionary = world.trainer_approach_plan(0, Vector2i.UP, 3)
	assert_true(plan["ok"], JSON.stringify(plan))
	assert_eq(plan["target_cell"], Vector2i(8, 6))
	assert_eq(plan["path"], [Vector2i.UP, Vector2i.UP])

	var crossed: Dictionary = world.advance_trainer_approach_step(0, Vector2i.UP)
	assert_true(crossed["ok"], JSON.stringify(crossed))
	assert_eq(trainer.cell, Vector2i(8, 7))
	# TrainerWalkToPlayer passes 1 to ComputePathToWalkToPlayer, which selects
	# `step` rather than `slow_step`: StepVectors' normal row, 8 frames.
	assert_eq(trainer.step_passes_total, Gen2WorldAPI.STEP_PASSES_WALK)
	assert_true(world.advance_trainer_approach_step(0, Vector2i.UP)["ok"])
	assert_eq(trainer.cell, Vector2i(8, 6))


## Only GetNextTile's own bounds refuse, the same limit _apply_object_movement()
## keeps for a scripted step.
func test_trainer_approach_step_refuses_only_outside_the_map() -> void:
	var world: Gen2WorldAPI = _world(Vector2i(8, 5))
	var trainer: Gen2WorldObject = world.objects[0]
	trainer.cell = Vector2i(8, 0)
	trainer.object_type = Gen2WorldObject.OBJECTTYPE_TRAINER

	var refused: Dictionary = world.advance_trainer_approach_step(0, Vector2i.UP)
	assert_false(refused["ok"])
	assert_eq(refused["reason"], &"movement_blocked")
	assert_eq(refused["cell"], Vector2i(8, -1))
	assert_eq(trainer.cell, Vector2i(8, 0))


## StartBattleWithMapTrainerScript (engine/events/trainer_scripts.asm) falls
## through into AlreadyBeatenTrainerScript's scripttalkafter with
## wRunningTrainerBattleScript set, so the after-battle script runs at once and
## its own endifjustbattled is what usually ends it. Slowpoke Well's
## TrainerGruntM1 omits that command and clears the well from there.
func test_a_beaten_trainer_runs_its_after_script_before_any_second_interaction() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:6B00"] = [
		Gen2WorldScript.SETEVENT, 0x11, 0x00, Gen2WorldScript.END,
	]
	scripts["48:6B10"] = [
		0x66, # endifjustbattled, raw
		Gen2WorldScript.SETEVENT, 0x12, 0x00, Gen2WorldScript.END,
	]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)

	for probe: Array in [[0x6B00, 0x11, true], [0x6B10, 0x12, false]]:
		var world: Gen2WorldAPI = _world(Vector2i(5, 4))
		var trainer: Gen2WorldObject = world.objects[0]
		trainer.object_type = Gen2WorldObject.OBJECTTYPE_TRAINER
		trainer.sight_range = 3
		trainer.facing = Gen2WorldSprite.FACING_UP
		trainer.trainer_data = {
			"event_flag": 42,
			"trainer_group": 1,
			"trainer_id": 1,
			"seen_text": {"bank": 48, "address": 0x7000},
			"win_text": {"bank": 48, "address": 0x7000},
			"loss_text": {"bank": 48, "address": 0x7000},
			"after_script": int(probe[0]),
		}
		world.dispatch_sight_events()
		world.complete_runtime_request({"ok": true, "audio_played": false})
		var approach: Dictionary = (world.pending_runtime_request()["values"] as Dictionary)
		world.start_trainer_approach(
			int(approach["object_index"]), approach["direction"], int(approach["distance"])
		)
		world.advance_trainer_approach_step(0, Vector2i.UP)
		world.finish_trainer_approach(0)
		world.complete_runtime_request({
			"ok": true, "object_index": 0, "path": [Vector2i.UP],
		})
		world.run_event_queue(true)
		world.run_event_queue(true)
		var complete: Array = world.complete_runtime_request({
			"ok": true, "outcome": Gen2WorldBattleAdapter.OUTCOME_WON,
		})
		assert_eq(complete[0]["status"], &"complete", JSON.stringify(complete))
		assert_true(world.state.is_event_flag_active(42), "the beaten flag still commits")
		assert_eq(
			world.state.is_event_flag_active(int(probe[1])), bool(probe[2]),
			"after script at %s" % probe[0],
		)


func test_catch_tutorial_uses_wild_setup_without_persistent_capture_changes() -> void:
	var data: GameData = GameData.open_directory(_directory)
	var state := Gen2WorldState.new({}, {}, {Gen2WorldPartyHost.ITEM_POKE_BALL: 3})
	var runner := Gen2WorldScriptRunner.begin(data, state, {
		"kind": &"coord_events", "bank": 48, "script": 0x6050,
	})
	var waiting: Dictionary = runner.advance()
	assert_eq(waiting["status"], &"waiting")
	var request: Dictionary = waiting["event"]["request"]
	assert_eq(request["kind"], &"catch_tutorial_requested")
	assert_eq(request["values"]["kind"], &"wild")
	assert_eq(request["values"]["pokemon"], 16)
	assert_eq(request["values"]["level"], 5)
	assert_true(request["values"]["tutorial"])
	assert_eq(request["values"]["battle_type"], 3)
	var complete: Dictionary = runner.complete_runtime_request({
		"ok": true, "outcome": Gen2WorldBattleAdapter.OUTCOME_CAUGHT,
	})
	assert_eq(complete["status"], &"complete")
	assert_eq(state.item_quantity(Gen2WorldPartyHost.ITEM_POKE_BALL), 3)
	assert_false(state.just_battled())
	assert_true(complete["events"].any(func(event: Dictionary) -> bool:
		return event.get("type", &"") == &"catch_tutorial_completed"
	))
	assert_true(complete["events"].any(func(event: Dictionary) -> bool:
		return event.get("type", &"") == &"battle_map_reload_requested"
	))


func test_reloadmapafterbattle_is_reported_after_a_confirmed_win() -> void:
	var data: GameData = GameData.open_directory(_directory)
	RomCache.write_json(RomCache.world_scripts_path(_directory), {
		"48:60A0": [0x5D, 25, 5, 0x5F, 0x60, 0x91],
	})
	data = GameData.open_directory(_directory)
	var runner := Gen2WorldScriptRunner.begin(data, Gen2WorldState.new(), {
		"kind": &"test", "bank": 48, "script": 0x60A0,
	})
	assert_eq(runner.advance()["status"], &"waiting")
	var complete: Dictionary = runner.complete_runtime_request({
		"ok": true, "outcome": Gen2WorldBattleAdapter.OUTCOME_WON,
	})
	assert_eq(complete["status"], &"complete")
	assert_true(complete["events"].any(func(event: Dictionary) -> bool:
		return event.get("type", &"") == &"battle_map_reload_requested"
	))


func test_crystal_rival_battle_preserves_can_lose_and_continues_after_reloadmap() -> void:
	var data: GameData = GameData.open_directory(_directory)
	RomCache.write_json(RomCache.world_scripts_path(_directory), {
		"48:60B8": [0x5E, 9, 3, 0x1E, 3, 1, 0x5F, 0x7B, 0x91],
	})
	data = GameData.open_directory(_directory)
	var runner := Gen2WorldScriptRunner.begin(data, Gen2WorldState.new(), {
		"kind": &"test", "bank": 48, "script": 0x60B8,
	})
	var waiting: Dictionary = runner.advance()
	assert_eq(waiting["status"], &"waiting")
	var values: Dictionary = waiting["event"]["request"]["values"]
	assert_eq(values["kind"], &"trainer")
	assert_eq(values["trainer_group"], 9)
	assert_eq(values["trainer_id"], 2)
	assert_eq(values["battle_type"], 1)
	assert_true(values["can_lose"])

	var lost: Dictionary = runner.complete_runtime_request({
		"ok": true, "outcome": Gen2WorldBattleAdapter.OUTCOME_LOST,
	})
	assert_eq(lost["status"], &"complete")
	assert_true(lost["events"].any(func(event: Dictionary) -> bool:
		return event.get("type", &"") == &"battle_lost" and bool(event.get("can_lose", false))
	))
	assert_true(lost["events"].any(func(event: Dictionary) -> bool:
		return event.get("type", &"") == &"map_reload_requested"
	))
	assert_false(lost["events"].any(func(event: Dictionary) -> bool:
		return event.get("type", &"") == &"blackout"
	))


func test_crystal_post_starter_specials_and_checkitem_have_explicit_boundaries() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:60C8"] = [Gen2WorldScript.SPECIAL, 27, 0, Gen2WorldScript.END]
	scripts["48:60D8"] = [Gen2WorldScript.SPECIAL, 36, 0, Gen2WorldScript.END]
	scripts["48:60E8"] = [Gen2WorldScript.CHECKITEM, 7, Gen2WorldScript.END]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)

	var heal_runner := Gen2WorldScriptRunner.begin(data, Gen2WorldState.new(), {
		"kind": &"test", "bank": 48, "script": 0x60C8,
	})
	var heal_waiting: Dictionary = heal_runner.advance()
	assert_eq(heal_waiting["status"], &"waiting")
	assert_eq(heal_waiting["event"]["request"]["kind"], &"party_heal_requested")
	var healed: Dictionary = heal_runner.complete_runtime_request({
		"ok": true, "script_value": 1,
	})
	assert_eq(healed["status"], &"complete")

	var rival_runner := Gen2WorldScriptRunner.begin(data, Gen2WorldState.new(), {
		"kind": &"test", "bank": 48, "script": 0x60D8,
	})
	var rival_waiting: Dictionary = rival_runner.advance()
	assert_eq(rival_waiting["status"], &"waiting")
	assert_eq(rival_waiting["event"]["request"]["kind"], &"rival_name_requested")
	assert_eq(rival_waiting["event"]["request"]["values"]["default_name"], "SILVER")
	var named: Dictionary = rival_runner.complete_runtime_request({
		"ok": true, "name": "RIVAL",
	})
	assert_eq(named["status"], &"complete")
	assert_eq(named["events"].filter(func(event: Dictionary) -> bool:
		return event.get("type", &"") == &"rival_name_changed"
	)[0]["name"], "RIVAL")

	var item_runner := Gen2WorldScriptRunner.begin(
		data, Gen2WorldState.new({}, {}, {7: 1}), {
			"kind": &"test", "bank": 48, "script": 0x60E8,
		}
	)
	var item_result: Dictionary = item_runner.advance()
	assert_eq(item_result["status"], &"complete", JSON.stringify(item_result))


func test_world_battle_completion_commits_just_battled_only_after_the_host_result() -> void:
	var data: GameData = GameData.open_directory(_directory)
	RomCache.write_json(RomCache.world_scripts_path(_directory), {
		"48:6068": [0x5D, 25, 5, 0x5F, 0x91],
	})
	data = GameData.open_directory(_directory)
	data.world_map(1, 1).events["coord_events"][0]["script"] = 0x6068
	var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6))

	var waiting: Array = world.dispatch_script_events()
	assert_eq(waiting[0]["status"], &"waiting")
	assert_eq(world.pending_runtime_request()["kind"], &"battle_requested")
	assert_false(world.state.just_battled())

	var acknowledged: Array = world.run_event_queue(true)
	assert_eq(acknowledged[0]["status"], &"waiting")
	assert_false(world.state.just_battled())

	var complete: Array = world.complete_runtime_request({
		"ok": true, "outcome": Gen2WorldBattleAdapter.OUTCOME_WON,
	})
	assert_eq(complete[0]["status"], &"complete")
	assert_true(world.state.just_battled())


func test_caught_world_battle_completes_without_marking_just_battled() -> void:
	var data: GameData = GameData.open_directory(_directory)
	RomCache.write_json(RomCache.world_scripts_path(_directory), {
		"48:6088": [0x5D, 25, 5, 0x5F, 0x91],
	})
	data = GameData.open_directory(_directory)
	data.world_map(1, 1).events["coord_events"][0]["script"] = 0x6088
	var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6))
	assert_eq(world.dispatch_script_events()[0]["status"], &"waiting")

	var complete: Array = world.complete_runtime_request({
		"ok": true,
		"outcome": Gen2WorldBattleAdapter.OUTCOME_CAUGHT,
		"capture": {"species": 25, "ball": 0x01},
	})
	assert_eq(complete[0]["status"], &"complete")
	assert_true(complete[0]["events"].any(func(event: Dictionary) -> bool:
		return event.get("type", &"") == &"battle_captured"
	))
	assert_false(world.state.just_battled())
	assert_true(world.pending_runtime_request().is_empty())


func test_world_battle_loss_fails_without_committing_world_state() -> void:
	var data: GameData = GameData.open_directory(_directory)
	RomCache.write_json(RomCache.world_scripts_path(_directory), {
		"48:6078": [0x5D, 25, 5, 0x5F, 0x91],
	})
	data = GameData.open_directory(_directory)
	data.world_map(1, 1).events["coord_events"][0]["script"] = 0x6078
	var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6))
	assert_eq(world.dispatch_script_events()[0]["status"], &"waiting")

	var recovered: Array = world.complete_runtime_request({
		"ok": true, "outcome": Gen2WorldBattleAdapter.OUTCOME_LOST,
		"recovery": {"ok": true, "source": &"save", "slot": 0},
	})
	assert_eq(recovered[0]["status"], &"recovered")
	assert_true(recovered[0]["events"].any(func(event: Dictionary) -> bool:
		return event.get("type", &"") == &"blackout"
	))
	assert_false(world.state.just_battled())
	assert_true(world.pending_runtime_request().is_empty())


func test_world_battle_loss_requires_host_recovery_before_ending() -> void:
	var data: GameData = GameData.open_directory(_directory)
	RomCache.write_json(RomCache.world_scripts_path(_directory), {
		"48:6098": [0x5D, 25, 5, 0x5F, 0x91],
	})
	data = GameData.open_directory(_directory)
	data.world_map(1, 1).events["coord_events"][0]["script"] = 0x6098
	var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6))
	assert_eq(world.dispatch_script_events()[0]["status"], &"waiting")

	var failed: Array = world.complete_runtime_request({
		"ok": true, "outcome": Gen2WorldBattleAdapter.OUTCOME_LOST,
	})
	assert_eq(failed[0]["status"], &"failed")
	assert_eq(failed[0]["reason"], &"battle_recovery_failed")
	assert_false(world.state.just_battled())


func test_reloading_the_current_map_rebuilds_live_objects_without_moving_player() -> void:
	var world: Gen2WorldAPI = _world(Vector2i(5, 6))
	var before: Vector2i = world.player_cell
	var reloaded: Dictionary = world.reload_current_map()
	assert_true(reloaded["ok"])
	assert_eq(reloaded["kind"], &"reload_map")
	assert_eq(world.player_cell, before)
	assert_eq(world.objects.size(), 1)


## `EnterMap`'s one entry-method branch: MAPSETUP_RELOADMAP zeroes
## `wPoisonStepCount`, so the four-step poison phase starts again after every
## battle, `reloadmap` and the catch tutorial.
func test_reloading_the_current_map_starts_the_poison_phase_again() -> void:
	var world: Gen2WorldAPI = _world(Vector2i(5, 6))
	for _step: int in Gen2WorldState.POISON_STEP_PHASE - 1:
		world.count_step()
	assert_eq(world.state.poison_step_count(), Gen2WorldState.POISON_STEP_PHASE - 1)
	assert_true(world.reload_current_map()["ok"])
	assert_eq(world.state.poison_step_count(), 0)


func test_world_battle_requires_an_explicit_outcome() -> void:
	var data: GameData = GameData.open_directory(_directory)
	RomCache.write_json(RomCache.world_scripts_path(_directory), {
		"48:6088": [0x5D, 25, 5, 0x5F, 0x91],
	})
	data = GameData.open_directory(_directory)
	data.world_map(1, 1).events["coord_events"][0]["script"] = 0x6088
	var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6))
	assert_eq(world.dispatch_script_events()[0]["status"], &"waiting")

	var failed: Array = world.complete_runtime_request({"ok": true})
	assert_eq(failed[0]["status"], &"failed")
	assert_eq(failed[0]["reason"], &"invalid_battle_outcome")


func test_disappear_and_appear_update_the_object_event_flag() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:6035"] = [0x6F, 2, 0x91]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var world := _world(Vector2i(5, 6))
	var disappeared: Array = world.dispatch_events(world.player_cell, true)
	assert_eq(disappeared[0]["status"], &"complete")
	assert_true(world.event_flag_active(7))
	assert_eq(world.visible_objects().size(), 0)

	world.clear_event_flag(7)
	var map: Gen2WorldMap = world.current_map
	map.events["bg_events"][0]["script"] = 0x6035
	var appeared: Array = world.dispatch_events(Vector2i(8, 6), true)
	assert_eq(appeared[0]["status"], &"complete")
	assert_false(world.event_flag_active(7))
	assert_eq(world.visible_objects().size(), 1)


## `MAPSETUP_RELOADMAP` has no `LoadMapObjects`, so a battle's reload keeps the
## struct deleted; the next map load rebuilds it from `wMapObjects`.
func test_flagless_disappear_returns_when_the_map_rebuilds_objects() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:6045"] = [Gen2WorldScript.raw_opcode(0x6D, true), 2, 0x91]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)
	data.world_map(1, 1).events["objects"][0]["event_flag"] = 0
	data.world_map(1, 1).events["coord_events"][0]["script"] = 0x6045
	var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6))

	var disappeared: Array = world.dispatch_script_events()
	assert_eq(disappeared[0]["status"], &"complete", JSON.stringify(disappeared))
	assert_eq(world.visible_objects().size(), 0)
	assert_true(world.reload_current_map()["ok"])
	assert_eq(world.visible_objects().size(), 0, "a reload keeps it gone")
	_warp_out_and_back(world)
	assert_eq(world.visible_objects().size(), 1)


## Map 1/1's warp to 1/2 and 1/2's back, a map load each way.
func _warp_out_and_back(world: Gen2WorldAPI) -> void:
	assert_true(bool(world.try_warp(Vector2i(6, 6)).get("ok", false)), "onto map 1/2")
	assert_true(bool(world.try_warp(Vector2i(2, 2)).get("ok", false)), "and back")


func test_movement_remove_object_is_live_until_the_next_map_load() -> void:
	RomCache.write_json(RomCache.world_movements_path(_directory), {
		"48:6120": [0x49, 0x47],
	})
	RomCache.write_json(RomCache.world_scripts_path(_directory), {
		"48:6130": [0x69, 2, 0x20, 0x61, 0x91],
	})
	var data: GameData = GameData.open_directory(_directory)
	data.world_map(1, 1).events["coord_events"][0]["script"] = 0x6130
	var world := Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6))
	assert_eq(
		_final_status(_run_script(world, world.dispatch_script_events())), &"complete"
	)
	assert_eq(world.visible_objects().size(), 0)

	world.reload_current_map()
	assert_eq(world.visible_objects().size(), 0)
	_warp_out_and_back(world)
	assert_eq(world.visible_objects().size(), 1)


func test_change_block_updates_tiles_and_collision_from_the_tileset_block() -> void:
	var world := _world()
	assert_eq(world.block_at(0, 0), 0)
	assert_eq(world.tile_index_at(0, 0), 0)
	assert_eq(world.change_block(0, 0, 1)["ok"], true)
	assert_eq(world.block_at(0, 0), 1)
	assert_eq(world.tile_index_at(0, 0), 16)
	assert_eq(world.collision_code_at(Vector2i(0, 0)), 0x29)
	assert_eq(world.change_block(0, 0, 0)["ok"], true)
	assert_eq(world.collision_code_at(Vector2i(0, 0)), 0)


func test_scripted_change_block_refresh_and_command_queue_state_are_explicit() -> void:
	RomCache.write_json(RomCache.world_scripts_path(_directory), {
		"48:6140": [0x7A, 14, 2, 0, 0x7C, 0x7D, 0x20, 0x60, 0x7E, 0, 0x91],
	})
	var data: GameData = GameData.open_directory(_directory)
	data.world_map(1, 1).events["coord_events"][0]["script"] = 0x6140
	var world := Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6))
	var result: Array = world.dispatch_script_events()
	assert_eq(result[0]["status"], &"complete")
	assert_eq(world.block_at(7, 1), 0)
	var block_event: Dictionary = {}
	for event: Dictionary in result[0]["events"]:
		if event.get("type", &"") == &"map_block_changed" and event.has("change"):
			block_event = event["change"]
	assert_eq(block_event["source_cell"], Vector2i(14, 2))
	assert_eq(block_event["cell"], Vector2i(7, 1))
	assert_true(result[0]["events"].any(func(event: Dictionary) -> bool:
		return event.get("type", &"") == &"map_refreshed"
	))
	assert_true(world.command_queues().is_empty())
	world.reload_current_map()
	assert_eq(world.block_at(7, 1), 1)


## Script_showemote is `ScriptCall ShowEmoteScript`, whose middle command is
## `pause 0` over the delay this one just wrote into wScriptDelay. So the third
## operand holds the script rather than counting down on the object, and the
## emote comes back down from the same script's last command.
func test_scripted_emote_holds_the_script_for_its_own_pause() -> void:
	RomCache.write_json(RomCache.world_scripts_path(_directory), {
		"48:6150": [0x75, 1, 2, 2, 0x91],
	})
	var data: GameData = GameData.open_directory(_directory)
	data.world_map(1, 1).events["coord_events"][0]["script"] = 0x6150
	var world := Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6))
	var dispatched: Array = world.dispatch_script_events()
	assert_eq(dispatched[0]["status"], &"waiting")
	assert_eq(dispatched[0]["event"]["frames"], 4, "two units of two frames")
	var object: Gen2WorldObject = world.objects[0]
	assert_true(object.emote_visible)
	assert_eq(object.emote_id, 1)

	for _frame: int in 3:
		assert_true(world.advance_script_wait_frame().is_empty())
	assert_true(object.emote_visible, "still up while the pause runs")
	assert_false(world.advance_emotes_frame(), "and not on a countdown of its own")

	var finished: Array = world.advance_script_wait_frame()
	assert_eq(_final_status(finished), &"complete")
	assert_false(object.emote_visible)


func test_surf_movement_accepts_water_and_exposes_an_encounter_request() -> void:
	var world := _world(Vector2i(8, 6))
	assert_true(world.set_movement_mode(Gen2WorldAPI.MOVEMENT_SURF)["ok"])
	var movement: Dictionary = world.move_result(Vector2i.DOWN)
	assert_true(movement["ok"])
	assert_eq(movement["kind"], &"water_move")
	assert_eq(world.collision_permission_at(world.player_cell), Gen2WorldCollision.WATER_TILE)
	## EnterMap's five-step cooldown: the map this world opened on set it, and
	## every request spends one step of it before the tile is even looked at.
	## The generator is seeded because the fixture's rate is 255 and one roll in
	## 256 is the one that refuses: unseeded, this case failed about that often.
	var random: RandomNumberGenerator = _seeded()
	for step: int in Gen2WorldState.WILD_ENCOUNTER_COOLDOWN_STEPS - 1:
		assert_true(world.encounter_request(random).is_empty(), "cooldown step %d" % step)
	var encounter: Dictionary = world.encounter_request(random)
	assert_eq(encounter["kind"], &"wild_encounter_requested")
	assert_eq(encounter["fish_group"], 1)
	assert_eq(encounter["values"]["kind"], &"wild")
	assert_eq(encounter["values"]["pokemon"], 16)
	assert_between(encounter["values"]["level"], 5, 9)
	assert_true(world.move(Vector2i.UP))


func test_stepping_onto_land_while_surfing_gets_out_of_the_water() -> void:
	# .TrySurf's .ExitWater: .GetOutOfWater restores PLAYER_NORMAL and the
	# walking sprite before .DoStep, so the mode is already back by the time the
	# result is reported.
	var world := _world(Vector2i(8, 7))
	assert_true(world.set_movement_mode(Gen2WorldAPI.MOVEMENT_SURF)["ok"])
	world.player_sprite_number = Gen2WorldSprite.SPRITE_SURF
	assert_eq(world.collision_permission_at(Vector2i(8, 7)), Gen2WorldCollision.WATER_TILE)

	var exited: Dictionary = world.move_result(Vector2i.UP)
	assert_true(exited["ok"], JSON.stringify(exited))
	assert_eq(exited["kind"], &"exit_water")
	assert_eq(world.player_cell, Vector2i(8, 6))
	assert_eq(world.movement_mode, Gen2WorldAPI.MOVEMENT_WALK)
	assert_eq(world.player_sprite_number, Gen2WorldSprite.SPRITE_PLAYER)
	# Walking again, so the water cell is no longer a legal step.
	assert_false(world.move(Vector2i.DOWN))


func test_a_step_between_water_cells_stays_a_water_move() -> void:
	var world := _world(Vector2i(8, 6))
	assert_true(world.set_movement_mode(Gen2WorldAPI.MOVEMENT_SURF)["ok"])
	world.player_sprite_number = Gen2WorldSprite.SPRITE_SURF
	assert_eq(world.move_result(Vector2i.DOWN)["kind"], &"water_move")
	assert_eq(world.movement_mode, Gen2WorldAPI.MOVEMENT_SURF)
	assert_eq(world.player_sprite_number, Gen2WorldSprite.SPRITE_SURF)


func test_surf_request_refuses_a_facing_object_on_crystal_only() -> void:
	# Crystal's .TrySurf ends with a CheckFacingObject that pokegold's omits,
	# under its own "You can Surf on top of NPCs" bug comment.
	var state := Gen2WorldState.new()
	state.set_engine_flag(Gen2WorldState.badge_flag(Gen2WorldFieldMove.BADGE_FOG, true))
	var world := _world(Vector2i(8, 6), state)
	world.player_facing = Gen2WorldSprite.FACING_DOWN
	world.objects[0].cell = Vector2i(8, 7)
	assert_not_null(world.object_at(Vector2i(8, 7)))
	# CheckPartyMove runs before CheckFacingObject, so the party has to know Surf
	# for the object test to be the one that answers.
	world.set_party_summary(
		1, false, [1] as Array[int], [[Gen2WorldFieldMove.MOVE_SURF]], ["MON"], [false]
	)
	assert_eq(world.surf_request()["reason"], &"cannot_surf")

	var gold_directory: String = RomCache.directory_for(&"testworldsurfgold", "abcdef0123456789cd")
	RomCache.clear(gold_directory)
	RomCache.prepare(gold_directory)
	var saved_directory: String = _directory
	_directory = gold_directory
	_write_cache("gold")
	_directory = saved_directory

	var gold_data: GameData = GameData.open_directory(gold_directory)
	assert_false(Gen2WorldState.is_crystal_profile(gold_data))
	var gold_state := Gen2WorldState.new()
	gold_state.set_engine_flag(Gen2WorldState.badge_flag(Gen2WorldFieldMove.BADGE_FOG, false))
	var gold_world: Gen2WorldAPI = Gen2WorldAPI.open(
		gold_data, 1, 1, Vector2i(8, 6), gold_state
	)
	gold_world.player_facing = Gen2WorldSprite.FACING_DOWN
	gold_world.objects[0].cell = Vector2i(8, 7)
	assert_not_null(gold_world.object_at(Vector2i(8, 7)))
	gold_world.set_party_summary(
		1, false, [1] as Array[int], [[Gen2WorldFieldMove.MOVE_SURF]], ["MON"], [false]
	)
	assert_true(bool(gold_world.surf_request().get("ok", false)))
	RomCache.clear(gold_directory)


func test_world_snapshot_round_trips_the_surfing_player_sprite() -> void:
	var data: GameData = GameData.open_directory(_directory)
	var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(8, 7))
	assert_true(world.set_movement_mode(Gen2WorldAPI.MOVEMENT_SURF)["ok"])
	world.player_sprite_number = Gen2WorldSprite.SPRITE_SURFING_PIKACHU
	var encoded: Dictionary = world.snapshot().to_dict()
	var restored: Gen2WorldAPI = Gen2WorldAPI.open_snapshot(
		data, Gen2WorldSnapshot.from_dict(encoded)
	)
	assert_not_null(restored)
	assert_eq(restored.movement_mode, Gen2WorldAPI.MOVEMENT_SURF)
	assert_eq(restored.player_sprite_number, Gen2WorldSprite.SPRITE_SURFING_PIKACHU)

	# A snapshot written before the sprite joined the format carries the movement
	# mode alone, which resolves every state but the Pikachu variant.
	encoded.erase("player_sprite_number")
	var legacy := Gen2WorldSnapshot.from_dict(encoded)
	assert_eq(legacy.player_sprite_number, Gen2WorldSprite.SPRITE_SURF)
	encoded["movement_mode"] = "walk"
	assert_eq(
		Gen2WorldSnapshot.from_dict(encoded).player_sprite_number,
		Gen2WorldSprite.SPRITE_PLAYER
	)


## `wSpawnAfterChampion` is saved with the snapshot, and `continue_spawn_index`
## is the `.SpawnAfterE4`/`.AfterRed` pair. The warp it drives is covered where
## the spawn table is, in `test_world_field_move.gd`.
func test_the_post_champion_spawn_byte_round_trips() -> void:
	var data: GameData = GameData.open_directory(_directory)
	var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(8, 6))
	world.spawn_after_champion = Gen2WorldSnapshot.SPAWN_AFTER_RED
	var decoded := Gen2WorldSnapshot.from_dict(world.snapshot().to_dict())
	assert_eq(decoded.spawn_after_champion, Gen2WorldSnapshot.SPAWN_AFTER_RED)
	assert_eq(decoded.continue_spawn_index(), Gen2WorldSnapshot.SPAWN_MT_SILVER)
	decoded.spawn_after_champion = Gen2WorldSnapshot.SPAWN_AFTER_LANCE
	assert_eq(decoded.continue_spawn_index(), Gen2WorldSnapshot.SPAWN_NEW_BARK)
	decoded.spawn_after_champion = Gen2WorldSnapshot.SPAWN_AFTER_NONE
	assert_eq(decoded.continue_spawn_index(), -1)


func test_explicit_fishing_uses_the_current_map_fish_group() -> void:
	var world := _world(Vector2i(8, 6))
	var encounter: Dictionary = world.encounter_request(
		null, true, Gen2WorldEncounter.METHOD_OLD_ROD
	)
	assert_eq(encounter["source"], Gen2WorldEncounter.SOURCE_FISHING)
	assert_eq(encounter["method"], Gen2WorldEncounter.METHOD_OLD_ROD)
	assert_eq(encounter["fish_group"], 1)
	assert_eq(encounter["values"]["pokemon"], 16)
	assert_eq(encounter["facing_cell"], Vector2i(8, 7))


func test_fishing_requires_a_facing_water_tile_and_not_surfing() -> void:
	var world := _world(Vector2i(8, 6))
	var started: Dictionary = world.fishing_request(
		Gen2WorldEncounter.METHOD_OLD_ROD, null, true
	)
	assert_true(started["ok"])
	assert_eq(started["kind"], &"fishing_started")
	assert_eq(started["state"], Gen2WorldFishing.STATE_CASTING)
	assert_eq(world.fishing_state(), Gen2WorldFishing.STATE_CASTING)

	var bite: Dictionary = world.advance_fishing()
	assert_eq(bite["kind"], &"fishing_bite")
	assert_eq(bite["state"], Gen2WorldFishing.STATE_BITE)
	var battle: Dictionary = world.advance_fishing()
	assert_eq(battle["kind"], &"battle_requested")
	assert_eq(battle["values"]["pokemon"], 16)
	assert_eq(world.fishing_state(), Gen2WorldFishing.STATE_IDLE)

	world.player_facing = Gen2WorldSprite.FACING_LEFT
	var invalid: Dictionary = world.fishing_request(
		Gen2WorldEncounter.METHOD_OLD_ROD, null, true
	)
	assert_false(invalid["ok"])
	assert_eq(invalid["reason"], &"not_facing_water")

	world.player_facing = Gen2WorldSprite.FACING_DOWN
	assert_true(world.set_movement_mode(Gen2WorldAPI.MOVEMENT_SURF)["ok"])
	invalid = world.fishing_request(Gen2WorldEncounter.METHOD_OLD_ROD, null, true)
	assert_false(invalid["ok"])
	assert_eq(invalid["reason"], &"cannot_fish_while_surfing")


func test_fishing_requires_the_matching_inventory_item() -> void:
	var world := _world(Vector2i(8, 6), Gen2WorldState.new())
	var missing: Dictionary = world.fishing_request(
		Gen2WorldEncounter.METHOD_OLD_ROD, null, true
	)
	assert_false(missing["ok"])
	assert_eq(missing["reason"], &"rod_not_owned")
	var added: Dictionary = world.inventory.set_item_quantity(
		Gen2WorldInventory.ITEM_OLD_ROD, 1
	)
	assert_true(added["ok"])
	assert_true(world.available_fishing_rods().has(Gen2WorldEncounter.METHOD_OLD_ROD))
	assert_true(world.fishing_request(
		Gen2WorldEncounter.METHOD_OLD_ROD, null, true
	)["ok"])


## `ItemUsePtrTable`'s three rod rows are $4C to $4E, which are a Dire Hit, a
## Guard Spec and a Max Repel in Crystal's numbering, so a bag read through the
## wrong run reports a rod nobody owns.
func test_a_generation_1_rod_is_the_item_its_own_cartridge_numbers() -> void:
	assert_eq(
		Gen2WorldInventory.item_for_rod(
			Gen2WorldEncounter.METHOD_OLD_ROD, RomRegistry.GEN1
		),
		Gen1Layout.ITEM_OLD_ROD
	)
	assert_eq(
		Gen2WorldInventory.rod_for_item(Gen1Layout.ITEM_SUPER_ROD, RomRegistry.GEN1),
		Gen2WorldEncounter.METHOD_SUPER_ROD
	)
	assert_eq(
		Gen2WorldInventory.rod_for_item(
			Gen2WorldInventory.ITEM_OLD_ROD, RomRegistry.GEN1
		),
		&""
	)
	assert_eq(
		Gen2WorldInventory.rod_for_item(Gen2WorldInventory.ITEM_OLD_ROD),
		Gen2WorldEncounter.METHOD_OLD_ROD
	)


func test_inventory_adapter_changes_items_and_currency_atomically() -> void:
	var world := _world(Vector2i(8, 6), Gen2WorldState.new())
	assert_true(world.inventory.set_item_quantity(1, 2)["ok"])
	assert_eq(world.state.item_quantity(1), 2)
	assert_true(world.inventory.change_item_quantity(1, -1)["ok"])
	assert_eq(world.state.item_quantity(1), 1)
	assert_true(world.inventory.set_money(0, 3000)["ok"])
	assert_true(world.inventory.change_money(0, -500)["ok"])
	assert_eq(world.state.money(), 2500)
	assert_true(world.inventory.set_coins(25)["ok"])
	assert_true(world.inventory.change_coins(5)["ok"])
	assert_eq(world.state.coins(), 30)


func test_fishing_cast_can_end_without_a_bite() -> void:
	var fishing := Gen2WorldFishing.new()
	var started: Dictionary = fishing.begin(
		Gen2WorldEncounter.METHOD_OLD_ROD,
		{"chance": 0, "rods": [[{"threshold": 255, "species": 16, "level": 5}], [], []]},
		1, 1, Gen2WorldPalette.TIME_MORNING, [], Vector2i(1, 1), Vector2i(8, 6),
		Gen2WorldSprite.FACING_DOWN, Vector2i(8, 7), Gen2WorldAPI.MOVEMENT_WALK,
	)
	assert_true(started["ok"])
	var result: Dictionary = fishing.advance()
	assert_eq(result["kind"], &"fishing_no_bite")
	assert_eq(fishing.state(), Gen2WorldFishing.STATE_IDLE)


func test_active_swarm_replaces_the_normal_map_record() -> void:
	var world := _world(Vector2i(8, 6))
	world.set_swarm_map(Vector2i(1, 1))
	var encounter: Dictionary = world.encounter_request(
		null, true, Gen2WorldEncounter.METHOD_GRASS
	)
	assert_eq(encounter["source"], Gen2WorldEncounter.SOURCE_SWARM)
	assert_eq(encounter["values"]["pokemon"], 19)


## `CheckEncounterRoamMon`'s `cp 100` is what a roam-chance provider answers:
## none at 0, more at 256 than the cartridge's own, on the same draws.
func test_a_roam_chance_provider_answers_the_roamers_share_of_the_roll() -> void:
	var world := _world(Vector2i(8, 6), _released_state([
		{"species": 0xF3, "level": 40, "map_group": 1, "map_number": 1},
	]))
	var met: Dictionary = {}
	for chance: int in [-1, 0, 256]:
		Gen2ModHost.reset()
		if chance >= 0:
			Gen2ModHost.instance().register_roam_encounter_chance(&"test", RoamChance.new(chance))
		met[chance] = 0
		for seed_value: int in 200:
			var random := RandomNumberGenerator.new()
			random.seed = seed_value
			var encounter: Dictionary = world.encounter_request(
				random, true, Gen2WorldEncounter.METHOD_GRASS
			)
			if encounter.get("source", &"") == Gen2WorldEncounter.SOURCE_ROAMING:
				met[chance] += 1
	## Asked on the step that met a wild on grass, and never on a surf step,
	## where `CheckEncounterRoamMon` is not reached.
	var counting := RoamChance.new(256)
	Gen2ModHost.reset()
	Gen2ModHost.instance().register_roam_encounter_chance(&"test", counting)
	world.encounter_request(RandomNumberGenerator.new(), true, Gen2WorldEncounter.METHOD_SURF)
	assert_eq(counting.asked, 0)
	Gen2ModHost.reset()
	assert_eq(met[0], 0)
	assert_gt(met[-1], 0, "the cartridge's own share")
	assert_gt(met[256], met[-1])


## A mod's wild takes the met wild's place with the word, HP, status and tag it
## named, passes the Repel the rolled one would have, and a provider that answers
## nothing, or names a species the cache lacks, leaves the table's own.
func test_a_wild_substitute_replaces_the_wild_a_step_met() -> void:
	var species: Array = []
	for number: int in range(1, 21):
		species.append({"number": number, "name": "MON%d" % number})
	RomCache.write_json(RomCache.species_path(_directory), species)
	var world := _world(Vector2i(8, 6))
	var provider := WildSubstitute.new()
	Gen2ModHost.instance().register_wild_substitute(&"legends", provider)
	var rolled: int = int(world.encounter_request(null, true, Gen2WorldEncounter.METHOD_GRASS)["pokemon"])
	assert_eq(provider.asked["species"], rolled)

	provider.answer = {
		"species": 19, "level": 30, "dvs": 0xABCD, "hp": 7, "status": Gen2Status.BURN,
		"tag": &"mewtwo",
	}
	var met: Dictionary = world.encounter_request(null, true, Gen2WorldEncounter.METHOD_GRASS)
	assert_eq(met["source"], Gen2WorldEncounter.SOURCE_MOD)
	assert_eq(met["values"]["pokemon"], 19)
	assert_eq(met["values"]["level"], 30)
	assert_eq(met["values"]["dvs"], 0xABCD)
	assert_eq(met["values"]["hp"], 7)
	assert_eq(met["values"]["status"], Gen2Status.BURN)
	assert_eq(met["values"]["mod_tag"], &"mewtwo")

	provider.answer = {"species": 19, "level": 2}
	world.set_repel_steps(5)
	assert_true(world.encounter_request(null, true, &"auto", 6).is_empty(), "the Repel")

	world.set_repel_steps(0)
	provider.answer = {"species": 9999, "level": 30}
	var kept: Dictionary = world.encounter_request(null, true, Gen2WorldEncounter.METHOD_GRASS)
	assert_eq(int(kept["values"]["pokemon"]), rolled)
	assert_eq(Gen2ModHost.instance().failures()[-1]["reason"], &"unknown_wild_species")
	Gen2ModHost.reset()


func test_repel_blocks_lower_level_candidates() -> void:
	var world := _world(Vector2i(8, 6))
	world.set_repel_steps(2)
	assert_true(world.move(Vector2i.LEFT))
	var blocked: Dictionary = world.encounter_request(
		null, true, &"auto", 6
	)
	assert_true(blocked.is_empty())
	var allowed: Dictionary = world.encounter_request(
		null, true, &"auto", 5
	)
	assert_false(allowed.is_empty())


## `CanEncounterWildMon`: outdoors it is `CheckGrassCollision` on the standing
## tile alone, so open ground rolls nothing however high the map's rate is.
func test_an_unforced_encounter_needs_the_grass_the_source_checks_for() -> void:
	var world := _world(Vector2i(5, 10))
	world.state.set_wild_encounter_cooldown(0)
	assert_true(world.can_encounter_wild_mon(), "COLL_TALL_GRASS")
	assert_false(world.encounter_request(_seeded()).is_empty())

	world.player_cell = Vector2i(5, 9)
	assert_eq(world.collision_code_at(world.player_cell), 0, "plain land")
	assert_false(world.can_encounter_wild_mon())
	assert_true(world.encounter_request(_seeded()).is_empty())


## The `CAVE`/`DUNGEON` branch skips the grass test, and the ice test is the one
## thing both branches share.
func test_a_cave_rolls_on_any_tile_and_ice_refuses_on_every_environment() -> void:
	var world := _world(Vector2i(5, 9))
	world.state.set_wild_encounter_cooldown(0)
	world.current_map.environment = Gen2WorldAPI.ENVIRONMENT_CAVE
	assert_true(world.can_encounter_wild_mon(), "a cave floor is not grass")
	world.current_map.environment = Gen2WorldAPI.ENVIRONMENT_DUNGEON
	assert_true(world.can_encounter_wild_mon())

	world.player_cell = Vector2i(6, 10)
	assert_eq(world.collision_code_at(world.player_cell), Gen2WorldCollision.COLL_ICE)
	for environment: int in [
		Gen2WorldAPI.ENVIRONMENT_CAVE, Gen2WorldAPI.ENVIRONMENT_DUNGEON, 2,
	]:
		world.current_map.environment = environment
		assert_false(world.can_encounter_wild_mon(), "ice in environment %d" % environment)


## `wildoff` and `wildon`, the one thing that turns the whole roll off from a
## script.
func test_wildoff_stops_every_roll_until_wildon_puts_it_back() -> void:
	var world := _world(Vector2i(5, 10))
	world.state.set_wild_encounter_cooldown(0)
	world.state.set_wild_encounters_off(true)
	assert_false(world.can_encounter_wild_mon())
	assert_true(world.encounter_request(_seeded()).is_empty())
	world.state.set_wild_encounters_off(false)
	assert_false(world.encounter_request(_seeded()).is_empty())


## `CheckWildEncounterCooldown`: five steps are written on map entry and the
## fifth is the one that rolls, since the step taking the counter to zero is let
## through.
func test_a_map_entry_costs_four_steps_of_wild_encounters() -> void:
	var world := _world(Vector2i(5, 10))
	assert_eq(
		world.state.wild_encounter_cooldown(),
		Gen2WorldState.WILD_ENCOUNTER_COOLDOWN_STEPS
	)
	for step: int in Gen2WorldState.WILD_ENCOUNTER_COOLDOWN_STEPS - 1:
		assert_true(world.encounter_request(_seeded()).is_empty(), "step %d" % step)
	assert_false(world.encounter_request(_seeded()).is_empty())
	assert_eq(world.state.wild_encounter_cooldown(), 0)

	## `Script_reloadmap` re-enters the map, which is what a finished battle
	## does, so the counter is back up afterwards.
	assert_true(world.reload_current_map()["ok"])
	assert_eq(
		world.state.wild_encounter_cooldown(),
		Gen2WorldState.WILD_ENCOUNTER_COOLDOWN_STEPS
	)


## A generator whose first roll is under every fixture rate, so a request that
## reaches the roll resolves and one that does not is the gate's answer.
func _seeded() -> RandomNumberGenerator:
	var random := RandomNumberGenerator.new()
	random.seed = 1
	return random


func _event_value(
	events: Array, event_type: StringName, key: String, index: int = -1
) -> Variant:
	var matches: Array = []
	for event: Dictionary in events:
		if event.get("type", &"") == event_type:
			matches.append(event)
	if index >= 0:
		return (matches[index] as Dictionary).get(key, null) if index < matches.size() else null
	return (matches[0] as Dictionary).get(key, null) if not matches.is_empty() else null


## engine/overworld/player_movement.asm's DoPlayerMovement.CheckTile, which runs
## before .CheckTurning and .TryStep and overwrites wWalkingDirection, so the
## standing tile decides the step and the pressed direction is discarded.
func test_a_waterfall_tile_pushes_the_player_down_whatever_is_pressed() -> void:
	var world: Gen2WorldAPI = _world(Vector2i(1, 5))
	assert_eq(StringName(world.forced_movement()["kind"]), &"walk")
	assert_eq(world.forced_movement()["direction"], Vector2i.DOWN)

	var forced: Dictionary = world.move_result(Vector2i.UP)
	assert_true(bool(forced.get("ok", false)), JSON.stringify(forced))
	assert_eq(forced["kind"], &"forced_move")
	assert_eq(world.player_cell, Vector2i(1, 6))
	assert_eq(world.player_facing, Gen2WorldSprite.FACING_DOWN)
	# Off the waterfall, ordinary movement resumes.
	assert_eq(StringName(world.forced_movement()["kind"]), &"none")
	assert_eq(world.move_result(Vector2i.UP)["kind"], &"move")


func test_a_forced_step_commits_into_a_cell_an_ordinary_step_refuses() -> void:
	# .continue_walk reaches .DoStep, which never consults permissions, so the
	# wall below a door does not stop the step off it.
	var world: Gen2WorldAPI = _world(Vector2i(12, 5))
	assert_false(world.can_walk_to(Vector2i(12, 6), Vector2i.DOWN))
	var forced: Dictionary = world.move_result(Vector2i.LEFT)
	assert_true(bool(forced.get("ok", false)), JSON.stringify(forced))
	assert_eq(forced["kind"], &"forced_move")
	assert_eq(world.player_cell, Vector2i(12, 6))


func test_a_forced_step_off_the_map_edge_takes_the_connection() -> void:
	var world: Gen2WorldAPI = _world(Vector2i(15, 5))
	assert_eq(world.forced_movement()["direction"], Vector2i.RIGHT)
	var forced: Dictionary = world.move_result(Vector2i.LEFT)
	assert_true(bool(forced.get("ok", false)), JSON.stringify(forced))
	assert_eq(world.map_id(), Vector2i(1, 2))


## advance_forced_movement() is the no-input path, since the source polls
## .CheckTile every frame rather than only on a press.
func test_advance_forced_movement_moves_without_a_pressed_direction() -> void:
	var world: Gen2WorldAPI = _world(Vector2i(1, 5))
	var forced: Dictionary = world.advance_forced_movement()
	assert_true(bool(forced.get("ok", false)), JSON.stringify(forced))
	assert_eq(world.player_cell, Vector2i(1, 6))
	assert_true(world.advance_forced_movement().is_empty())


## engine/overworld/player_movement.asm's DoPlayerMovement.CheckForced and
## CheckStandingOnIce. A step onto ice leaves wPlayerTurningDirection set, and
## the next poll ORs that direction back into wCurInput, so the walk carries on
## with nothing held.
func test_a_step_onto_ice_keeps_going_with_nothing_held() -> void:
	var world: Gen2WorldAPI = _world(Vector2i(1, 1))
	world.player_facing = world.facing_for_direction(Vector2i.RIGHT)
	assert_true(bool(world.player_input_move(Vector2i.RIGHT).get("ok", false)))
	assert_eq(world.player_cell, Vector2i(2, 1))
	assert_true(world.standing_on_ice())
	assert_eq(world.effective_input_direction(Vector2i.ZERO), Vector2i.RIGHT)

	# The run to the wall, one poll a cell, all of it with nothing held.
	for expected: int in [3, 4, 5]:
		_finish_step(world)
		var forced: Vector2i = world.effective_input_direction(Vector2i.ZERO)
		assert_true(bool(world.player_input_move(forced).get("ok", false)))
		assert_eq(world.player_cell, Vector2i(expected, 1))

	# `.NotMoving` reaches `._WalkInPlace`, which clears the byte, so the wall
	# ends the slide rather than the player being stuck against it.
	_finish_step(world)
	assert_false(bool(world.player_input_move(Vector2i.RIGHT).get("ok", false)))
	assert_eq(world.player_cell, Vector2i(5, 1))
	assert_false(world.standing_on_ice())
	assert_eq(world.effective_input_direction(Vector2i.ZERO), Vector2i.ZERO)


## Standing on ice is not enough: CheckStandingOnIce tests the turning direction
## first, so a player who walked onto the ice and then stopped may press again.
func test_ice_forces_nothing_once_the_player_has_stood_still() -> void:
	var world: Gen2WorldAPI = _world(Vector2i(1, 1))
	world.player_facing = world.facing_for_direction(Vector2i.RIGHT)
	assert_true(bool(world.player_input_move(Vector2i.RIGHT).get("ok", false)))
	_finish_step(world)
	world.note_standing_still()
	assert_false(world.standing_on_ice())
	assert_eq(world.effective_input_direction(Vector2i.ZERO), Vector2i.ZERO)
	assert_eq(world.effective_input_direction(Vector2i.LEFT), Vector2i.LEFT)


## `.CheckForced`'s `and PAD_BUTTONS` drops the whole d-pad before it ORs the
## slide's own direction in, so no held key reaches `.GetAction` while a slide is
## running: the four presses and nothing held all answer the same way.
func test_a_held_direction_never_beats_the_slide() -> void:
	var world: Gen2WorldAPI = _world(Vector2i(1, 1))
	world.player_facing = world.facing_for_direction(Vector2i.RIGHT)
	assert_true(bool(world.player_input_move(Vector2i.RIGHT).get("ok", false)))
	_finish_step(world)
	for held: Vector2i in [
		Vector2i.DOWN, Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.ZERO
	]:
		assert_eq(world.effective_input_direction(held), Vector2i.RIGHT, str(held))


## `.TryStep` reads the tile the player is standing on and its `.ice` branch
## sits in front of `.BikeCheck`, so a step off an ice cell is `STEP_ICE`. That
## is `fast_slide_step`, `StepVectors`' four-pass row, and `SlideStep` sets
## OBJECT_ACTION_STAND, so the drawing holds frame 0 for the whole slide.
func test_a_slide_step_is_the_fast_row_and_does_not_animate() -> void:
	var world: Gen2WorldAPI = _world(Vector2i(1, 1))
	world.player_facing = world.facing_for_direction(Vector2i.RIGHT)
	# The first step is onto the ice from a walking tile: eight passes and the
	# ordinary walk cycle.
	assert_true(bool(world.player_input_move(Vector2i.RIGHT).get("ok", false)))
	var walking: int = 0
	while world.player_step_in_progress():
		walking += 1
		world.advance_player_step_pass()
	assert_eq(walking, Gen2WorldAPI.STEP_PASSES_WALK)

	assert_true(world.standing_on_ice())
	assert_true(bool(world.player_input_move(Vector2i.RIGHT).get("ok", false)))
	var sliding: int = 0
	while world.player_step_in_progress():
		assert_eq(world.player_walk_frame(), 0)
		sliding += 1
		world.advance_player_step_pass()
	assert_eq(sliding, Gen2WorldAPI.STEP_PASSES_FAST)


## `.NotMoving` reaches `.BumpSound` for every refused press with a direction,
## and `.CheckWarp` raises `wWalkingIntoEdgeWarp` first when the player stands on
## the carpet naming that direction, which is what keeps a door silent.
func test_a_refused_step_reports_the_bump_unless_it_is_an_edge_warp() -> void:
	var world: Gen2WorldAPI = _world(Vector2i(8, 6))
	var blocked: Dictionary = world.move_result(Vector2i.RIGHT)
	assert_false(bool(blocked.get("ok", false)))
	assert_true(bool(blocked.get("bump", false)), JSON.stringify(blocked))

	# The carpet at (13,4) faces UP and the cell above it is the wall an
	# interior door always has, so the step is refused and stays silent.
	var carpet: Gen2WorldAPI = _world(Vector2i(13, 4))
	var quiet: Dictionary = carpet.move_result(Vector2i.UP)
	assert_false(bool(quiet.get("ok", false)))
	assert_false(bool(quiet.get("bump", false)), JSON.stringify(quiet))


## `.CheckTurning`'s first test is wPlayerTurningDirection, so the tap-to-turn
## only happens from a standstill. The poll right after a step still has the
## byte set, which is what keeps a walk around a corner from spending a turn.
func test_a_direction_pressed_straight_after_a_step_steps_rather_than_turns() -> void:
	var world: Gen2WorldAPI = _world(Vector2i(8, 6))
	assert_eq(world.player_input_move(Vector2i.LEFT)["kind"], &"turn")
	_finish_step(world)
	assert_eq(world.player_input_move(Vector2i.LEFT)["kind"], &"move")
	_finish_step(world)
	# Still walking: the byte is set, so UP is a step and not a turn.
	assert_eq(world.player_input_move(Vector2i.UP)["kind"], &"move")
	_finish_step(world)
	# A poll that commits nothing is `.StandInPlace`, and the tap turns again.
	world.note_standing_still()
	assert_eq(world.player_input_move(Vector2i.RIGHT)["kind"], &"turn")


## `RefreshPlayerSprite` clears the byte, and every warp and connection reaches
## it, so no walk carries its turning direction into the map it arrives on.
func test_a_warp_clears_the_turning_direction() -> void:
	var world: Gen2WorldAPI = _world(Vector2i(5, 6))
	world.player_facing = world.facing_for_direction(Vector2i.RIGHT)
	assert_true(bool(world.player_input_move(Vector2i.RIGHT).get("ok", false)))
	assert_eq(world.player_cell, Vector2i(6, 6))
	_finish_step(world)
	assert_true(bool(world.try_warp().get("ok", false)))
	# The byte is zero on the far side, so a tap turns rather than steps.
	assert_eq(world.player_input_move(Vector2i.LEFT)["kind"], &"turn")


func _finish_step(world: Gen2WorldAPI) -> void:
	for _step: int in 64:
		if not world.player_step_in_progress():
			return
		world.advance_player_step_pass()


## ObjectEventTypeArray's `.itemball` copies `db item, quantity` into
## wItemBallData rather than running it, so the pointer must never reach the
## script runner as code.
func test_an_item_ball_is_dispatched_from_its_two_data_bytes() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	# itemball ITEM3, 2. Byte $02 is `iffalse` and $91 `end`, so a runner that
	# parsed these as code would branch, not hand over an item.
	scripts["48:6030"] = [3, 2, 0x91]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)

	var world: Gen2WorldAPI = _world(Vector2i(5, 5))
	var ball: Gen2WorldObject = world.objects[0]
	ball.object_type = Gen2WorldObject.OBJECTTYPE_ITEMBALL
	world.player_facing = Gen2WorldSprite.FACING_DOWN

	var results: Array = world.interact()
	assert_eq(results.size(), 1, JSON.stringify(results))
	assert_eq(results[0]["source"]["kind"], &"item_ball")
	assert_eq(results[0]["source"]["item"], 3)
	assert_eq(results[0]["source"]["quantity"], 2)
	# FindItemInBallScript receives before it shows anything, and the text names
	# the item off the imported table, whose lookup is one-based like the source's.
	assert_eq(results[0]["status"], &"waiting", JSON.stringify(results[0]))
	assert_eq(results[0]["event"]["text"], "<PLAYER> found\n%s!" % _item_name(3))

	# `playsound SFX_ITEM` by name, not `specialsound`, and then `itemnotify`.
	var notified: Array = _receipt_sound(world, &"sound")
	assert_eq(
		int(notified[0]["event"]["request"]["values"]["address"]),
		Gen2Sfx.SFX_ITEM
	)
	var finished: Array = _receipt_notify(world, 3)
	assert_eq(finished[0]["status"], &"complete", JSON.stringify(finished[0]))
	assert_eq(world.state.items().get(3, 0), 2)
	# `disappear LAST_TALKED` writes the ball's own event flag, so it stays gone.
	assert_true(world.event_flag_active(7))
	assert_false((world.objects[0] as Gen2WorldObject).active)


func test_an_item_ball_with_no_item_byte_fails_instead_of_running_data() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:6030"] = [0, 0, 0x91]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)

	var world: Gen2WorldAPI = _world(Vector2i(5, 5))
	var ball: Gen2WorldObject = world.objects[0]
	ball.object_type = Gen2WorldObject.OBJECTTYPE_ITEMBALL
	world.player_facing = Gen2WorldSprite.FACING_DOWN

	# A zero item is not an item ball the cache can answer, so the typed request
	# is not built and the object falls back to its own pointer.
	var results: Array = world.interact()
	assert_eq(results.size(), 1, JSON.stringify(results))
	assert_ne(results[0]["source"]["kind"], &"item_ball")


func test_a_full_item_pocket_keeps_an_item_ball_and_its_flag() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:6030"] = [3, 1, Gen2WorldScript.END]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var items: Array = RomCache.read_json(RomCache.items_path(_directory))
	for raw: Dictionary in items:
		var item: int = int(raw.get("number", 0))
		if item >= 3 and item <= 23:
			raw["pocket"] = Gen2WorldPack.TYPE_ITEM
	RomCache.write_json(RomCache.items_path(_directory), items)
	var data: GameData = GameData.open_directory(_directory)
	var owned: Dictionary = {}
	for item: int in range(4, 24):
		owned[item] = 1
	var world: Gen2WorldAPI = Gen2WorldAPI.open(
		data, 1, 1, Vector2i(5, 5), Gen2WorldState.new({}, {}, owned)
	)
	var ball: Gen2WorldObject = world.objects[0]
	ball.object_type = Gen2WorldObject.OBJECTTYPE_ITEMBALL
	world.player_facing = Gen2WorldSprite.FACING_DOWN
	assert_eq(world.interact().size(), 1)
	var finished: Array = world.run_event_queue(true)
	assert_eq(finished[0]["status"], &"complete")
	assert_eq(world.state.item_quantity(3), 0)
	assert_false(world.event_flag_active(7))
	assert_true((world.objects[0] as Gen2WorldObject).active)


## `.itemifset` copies the `hiddenitem` macro's `dwb event, item` into
## wHiddenItemData rather than running it, so a BGEVENT_ITEM pointer must never
## reach the runner as code either. The flag comes first, little-endian.
func test_a_hidden_item_is_dispatched_from_its_three_data_bytes() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	# hiddenitem ITEM3, EVENT 20. Byte $14 is a real opcode, so a runner that
	# parsed this as code would run it instead of handing over an item.
	scripts["48:61A0"] = [20, 0, 3, Gen2WorldScript.END]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)
	var world := Gen2WorldAPI.open(data, 1, 1, Vector2i(8, 7))
	world.current_map.events["bg_events"] = [
		{"x": 8, "y": 6, "type": Gen2WorldAPI.BGEVENT_ITEM, "script": 0x61A0},
	]
	world.player_facing = Gen2WorldSprite.FACING_UP

	var results: Array = world.interact()
	assert_eq(results.size(), 1, JSON.stringify(results))
	assert_eq(results[0]["source"]["kind"], &"hidden_item")
	assert_eq(results[0]["source"]["item"], 3)
	assert_eq(results[0]["source"]["flag"], 20)
	assert_eq(results[0]["status"], &"waiting", JSON.stringify(results[0]))
	# _PlayerFoundItemText is _FoundItemText's wording, so both share one string.
	assert_eq(results[0]["event"]["text"], "<PLAYER> found\n%s!" % _item_name(3))

	# HiddenItemScript's own `specialsound` and `itemnotify`, which name the
	# pocket the item landed in.
	_receipt_sound(world, &"special_sound")
	var finished: Array = _receipt_notify(world, 3)
	assert_eq(finished[0]["status"], &"complete", JSON.stringify(finished[0]))
	assert_eq(world.state.items().get(3, 0), 1)
	# `callasm SetMemEvent` writes the record's own flag, not an object's.
	assert_true(world.event_flag_active(20))


## A mod's ask through `Gen2ModHost.request_item_gift`, which has no cell, no
## event flag and no script at all behind it: `verbosegiveitem`'s own
## transaction and nothing else, so the received line, the sound and the pocket
## line are the host's exactly as they are for a give a map makes.
func test_an_item_gift_runs_verbosegiveitem_with_no_script_behind_it() -> void:
	var data: GameData = GameData.open_directory(_directory)
	var world := Gen2WorldAPI.open(data, 1, 1, Vector2i(8, 7))

	var results: Array = world.give_item_gift(3, 2)
	assert_eq(results.size(), 1, JSON.stringify(results))
	assert_eq(results[0]["source"]["kind"], &"item_gift")
	assert_eq(results[0]["status"], &"waiting", JSON.stringify(results[0]))
	## GiveItemScript's own `_ReceivedItemText`, whose STRING_BUFFER_4 the
	## staging filled: without the fill the name never resolves.
	assert_eq(results[0]["event"]["text"], "<PLAYER> received\n%s." % _item_name(3))

	_receipt_sound(world, &"special_sound")
	var held: Array = world.complete_runtime_request({"ok": true})
	assert_eq(held[0]["event"]["type"], &"button", "`waitbutton` behind the sound")
	assert_string_contains(String(world.run_event_queue(true)[0]["event"]["text"]), _item_name(3))
	var finished: Array = world.run_event_queue(true)
	assert_eq(finished[0]["status"], &"complete", JSON.stringify(finished[0]))
	assert_eq(world.state.items().get(3, 0), 2)


## An item number the cartridge does not know is refused where the ask is spent
## rather than running a give of nothing, which is the one validation the host
## does on a mod's behalf.
func test_an_item_gift_of_an_unknown_item_does_nothing() -> void:
	var data: GameData = GameData.open_directory(_directory)
	var world := Gen2WorldAPI.open(data, 1, 1, Vector2i(8, 7))
	assert_eq(world.give_item_gift(0, 1), [])
	assert_eq(world.give_item_gift(0xFFFF, 1), [])
	assert_true(world.state.items().is_empty())


func test_a_full_item_pocket_leaves_a_hidden_item_flag_clear() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:61A0"] = [20, 0, 3, Gen2WorldScript.END]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var items: Array = RomCache.read_json(RomCache.items_path(_directory))
	for raw: Dictionary in items:
		var item: int = int(raw.get("number", 0))
		if item >= 3 and item <= 23:
			raw["pocket"] = Gen2WorldPack.TYPE_ITEM
	RomCache.write_json(RomCache.items_path(_directory), items)
	var data: GameData = GameData.open_directory(_directory)
	var owned: Dictionary = {}
	for item: int in range(4, 24):
		owned[item] = 1
	var world := Gen2WorldAPI.open(
		data, 1, 1, Vector2i(8, 7), Gen2WorldState.new({}, {}, owned)
	)
	world.current_map.events["bg_events"] = [{
		"x": 8, "y": 6, "type": Gen2WorldAPI.BGEVENT_ITEM, "script": 0x61A0,
	}]
	world.player_facing = Gen2WorldSprite.FACING_UP
	assert_eq(world.interact().size(), 1)
	var finished: Array = world.run_event_queue(true)
	assert_eq(finished[0]["status"], &"complete")
	assert_eq(world.state.item_quantity(3), 0)
	assert_false(world.event_flag_active(20))


## CheckBGEventFlag then `jp nz, .dontread`: the record answers only while its
## flag is clear, which is what stops a hidden item being picked up twice.
func test_a_hidden_item_answers_only_while_its_flag_is_clear() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:61A8"] = [21, 0, 3, Gen2WorldScript.END]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)
	var world := Gen2WorldAPI.open(data, 1, 1, Vector2i(8, 7))
	world.current_map.events["bg_events"] = [
		{"x": 8, "y": 6, "type": Gen2WorldAPI.BGEVENT_ITEM, "script": 0x61A8},
	]
	world.player_facing = Gen2WorldSprite.FACING_UP

	world.set_event_flag(21)
	assert_true(world.interact().is_empty())

	world.clear_event_flag(21)
	assert_eq(world.interact().size(), 1)
	_receipt_sound(world, &"special_sound")
	assert_eq(_receipt_notify(world, 3)[0]["status"], &"complete")
	assert_eq(world.state.items().get(3, 0), 1)
	# And the flag it just wrote closes it again, so a second A press is inert.
	assert_true(world.interact().is_empty())
	assert_eq(world.state.items().get(3, 0), 1)


func test_a_hidden_item_with_no_item_byte_fails_instead_of_running_data() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:61B0"] = [22, 0, 0, Gen2WorldScript.END]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)
	var world := Gen2WorldAPI.open(data, 1, 1, Vector2i(8, 7))
	world.current_map.events["bg_events"] = [
		{"x": 8, "y": 6, "type": Gen2WorldAPI.BGEVENT_ITEM, "script": 0x61B0},
	]
	world.player_facing = Gen2WorldSprite.FACING_UP

	# A zero item is not a record the cache can answer, so nothing is dispatched
	# rather than the three bytes being run as opcodes.
	assert_true(world.interact().is_empty())
	assert_false(world.event_flag_active(22))


## `CheckForHiddenItems`, the whole of the Itemfinder: the screen the player is
## in the middle of, which is four cells up and left and four down and five
## right, and only while the record's flag is clear.
func test_the_itemfinder_answers_for_a_hidden_item_inside_the_screen() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:61C0"] = [23, 0, 3, Gen2WorldScript.END]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)
	var world := Gen2WorldAPI.open(data, 1, 1, Vector2i(8, 7))
	world.current_map.events["bg_events"] = [
		{"x": 8, "y": 6, "type": Gen2WorldAPI.BGEVENT_ITEM, "script": 0x61C0},
	]
	assert_true(world.hidden_item_nearby())

	# The window is asymmetric on x, because the bottom right corner is
	# `wXCoord + SCREEN_WIDTH / 4` and the difference is compared against half a
	# screen: the item may sit four cells left of the player and five right.
	world.player_cell = Vector2i(12, 6)
	assert_true(world.hidden_item_nearby(), "the item four cells left")
	world.player_cell = Vector2i(13, 6)
	assert_false(world.hidden_item_nearby())
	world.player_cell = Vector2i(3, 6)
	assert_true(world.hidden_item_nearby(), "the item five cells right")
	world.player_cell = Vector2i(2, 6)
	assert_false(world.hidden_item_nearby())
	world.player_cell = Vector2i(8, 10)
	assert_true(world.hidden_item_nearby(), "the item four cells up")
	world.player_cell = Vector2i(8, 11)
	assert_false(world.hidden_item_nearby())

	# A found item is not a nearby one, which is the same flag check the read is
	# gated on.
	world.player_cell = Vector2i(8, 7)
	world.set_event_flag(23)
	assert_false(world.hidden_item_nearby())


## The map gate every key-item effect opens with. Only `_Squirtbottle` answers
## anyway: it writes `wItemEffectSucceeded` before the script it queues decides
## anything, so the pack closes and the queued script says the line instead.
## Which script each of the three reaches on its own map is swept over all three
## cartridges by `tools/checks/pack.gd`, since no synthetic map can carry them.
func test_a_key_item_effect_refuses_off_its_own_map() -> void:
	var world := Gen2WorldAPI.open(GameData.open_directory(_directory), 1, 1, Vector2i(8, 7))
	assert_false(bool(world.card_key_request().get("ok", false)))
	assert_false(bool(world.basement_key_request().get("ok", false)))

	var nothing: Dictionary = world.squirtbottle_request()
	assert_true(bool(nothing.get("ok", false)))
	assert_eq(StringName(nothing.get("kind", &"")), &"squirtbottle_nothing")
	assert_true(world.queue_item_script(nothing).is_empty())


func _item_name(number: int) -> String:
	return GameData.open_directory(_directory).item_name(number)


## `GiveItemScript`'s tail, which every item receipt now ends on. Acknowledging
## the receipt's own line is what puts the sound out with the host.
func _receipt_sound(world: Gen2WorldAPI, kind: StringName) -> Array:
	var sound: Array = world.run_event_queue(true)
	assert_eq(
		StringName(sound[0]["event"]["request"]["values"]["kind"]), kind,
		JSON.stringify(sound)
	)
	return sound


## `itemnotify` behind the sound: one box naming the item and its pocket.
func _receipt_notify(world: Gen2WorldAPI, item: int) -> Array:
	var notified: Array = world.complete_runtime_request({"ok": true})
	assert_string_contains(String(notified[0]["event"]["text"]), _item_name(item))
	return world.run_event_queue(true)


## S2: `?RAM?CFA4?` was the text engine faithfully reporting an unresolved
## pointer. `_ReceivedItemText` is `text_ram wStringBuffer4`, and nothing mapped
## an address to the buffers the runner fills by number.
func test_verbosegiveitem_fills_the_buffer_its_text_reads_by_address() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	# verbosegiveitem item 1 x1, then end. This cache carries Crystal's stream,
	# where verbosegiveitem is $9e rather than pokegold's $9d.
	scripts["48:6400"] = [
		Gen2WorldScript.raw_opcode(0x9D, true), 1, 1, Gen2WorldScript.END,
	]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)
	var runner := Gen2WorldScriptRunner.begin(data, Gen2WorldState.from_dict({}), {
		"kind": &"script", "bank": 48, "script": 0x6400,
	})
	runner.advance()

	var context: Dictionary = runner.text_context()
	var ram: Dictionary = context["ram"]
	assert_true(
		ram.has(0xCFA4),
		"wStringBuffer4 is what _ReceivedItemText names: %s" % JSON.stringify(ram.keys())
	)
	assert_eq(String(ram[0xCFA4]), data.item_name(1))
	assert_eq(
		String(context["buffers"][Gen2Layout.STRING_BUFFER_4]), data.item_name(1),
		"the same value is still reachable by text_buffer number"
	)


## `GiveItemScript`, which every `verbosegiveitem` calls: the received line, the
## sound and `itemnotify`'s box, and on a full pack the same line followed by
## `pocketisfull` instead. The line is printed either way, because the source's
## `iffalse` sits behind its own `writetext`.
func test_a_verbose_give_prints_the_line_the_pocket_and_the_full_branch() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:6420"] = [
		Gen2WorldScript.raw_opcode(0x9D, true), 1, 1, Gen2WorldScript.END,
	]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	## One pocket for the given item and the twenty that fill it, so
	## `GetPocketName` has the same answer either way.
	var items: Array = RomCache.read_json(RomCache.items_path(_directory))
	for raw: Dictionary in items:
		if int(raw.get("number", 0)) <= Gen2WorldPack.MAX_ITEMS + 1:
			raw["pocket"] = Gen2WorldPack.TYPE_ITEM
	RomCache.write_json(RomCache.items_path(_directory), items)
	var data: GameData = GameData.open_directory(_directory)
	var request: Dictionary = {"kind": &"script", "bank": 48, "script": 0x6420}

	var runner := Gen2WorldScriptRunner.begin(data, Gen2WorldState.from_dict({}), request)
	assert_eq(runner.advance()["event"]["text"], "<PLAYER> received\n%s." % data.item_name(1))
	var sound: Dictionary = runner.advance(true)
	assert_eq(
		StringName(sound["event"]["request"]["values"]["kind"]), &"special_sound",
		JSON.stringify(sound)
	)
	assert_eq(runner.complete_runtime_request({"ok": true})["event"]["type"], &"button")
	var notified: Dictionary = runner.advance(true)
	## `cont`, so the box scrolls one line and the item name stays under it.
	assert_eq(
		notified["event"]["text"],
		"<PLAYER> put the\n%s in%sthe ITEM POCKET." % [
			data.item_name(1), Gen2TextStream.SCROLL_BREAK,
		]
	)
	assert_eq(runner.advance(true)["status"], &"complete")

	## A pack with no room for it: `ReceiveItem` returns false, the line is still
	## printed, and `pocketisfull` names the pocket that had no room.
	var owned: Dictionary = {}
	for number: int in range(2, 2 + Gen2WorldPack.MAX_ITEMS):
		owned[number] = 1
	var full := Gen2WorldState.new({}, {}, owned)
	var refused := Gen2WorldScriptRunner.begin(data, full, request)
	assert_eq(refused.advance()["event"]["text"], "<PLAYER> received\n%s." % data.item_name(1))
	var pocket: Dictionary = refused.advance(true)
	assert_eq(pocket["event"]["text"], "The ITEM POCKET\nis full…", JSON.stringify(pocket))
	assert_eq(refused.advance(true)["status"], &"complete")
	assert_eq(full.item_quantity(1), 0, "and nothing was received")


## The command on its own, which seventy-nine scripts across the three cartridges
## run after a plain `giveitem`. `CurItemName` reads wCurItem, so the box names
## whatever that give wrote and the script runs on behind it.
func test_itemnotify_names_the_item_the_give_before_it_wrote() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:6430"] = [
		Gen2WorldScript.GIVEITEM, 1, 1,
		Gen2WorldScript.ITEMNOTIFY, Gen2WorldScript.END,
	]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)
	var state := Gen2WorldState.new()
	var runner := Gen2WorldScriptRunner.begin(data, state, {
		"kind": &"script", "bank": 48, "script": 0x6430,
	})
	var notified: Dictionary = runner.advance()
	assert_string_contains(String(notified["event"]["text"]), data.item_name(1))
	assert_string_contains(String(notified["event"]["text"]), "POCKET")
	assert_eq(runner.advance(true)["status"], &"complete")
	assert_eq(state.item_quantity(1), 1)


## `Script_giveitem`'s `cp ITEM_FROM_MEM`: the Battle Tower hands over the
## reward `BattleTower_GiveReward` left in wScriptVar, not an item numbered $FF.
func test_giveitem_from_mem_gives_the_item_in_the_script_variable() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:6440"] = [
		Gen2WorldScript.SETVAL, 1,
		Gen2WorldScript.GIVEITEM, Gen2WorldScriptRunner.ITEM_FROM_MEM, 5,
		Gen2WorldScript.END,
	]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var state := Gen2WorldState.new()
	var runner := Gen2WorldScriptRunner.begin(GameData.open_directory(_directory), state, {
		"kind": &"script", "bank": 48, "script": 0x6440,
	})
	assert_eq(runner.advance()["status"], &"complete")
	assert_eq(state.item_quantity(1), 5)


func test_text_ram_resolves_through_the_cartridges_own_pointer_table() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	# getitemname into STRING_BUFFER_1, which the table puts at $CF6B on Gold.
	# The macro emits the item before the buffer (macros/scripts/events.asm:437).
	scripts["48:6410"] = [
		Gen2WorldScript.GETITEMNAME, 1, Gen2Layout.STRING_BUFFER_1, Gen2WorldScript.END,
	]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)
	var runner := Gen2WorldScriptRunner.begin(data, Gen2WorldState.from_dict({}), {
		"kind": &"script", "bank": 48, "script": 0x6410,
	})
	runner.advance()

	var ram: Dictionary = runner.text_context()["ram"]
	assert_true(ram.has(0xCF6B), "buffer 4 is wStringBuffer1, not wStringBuffer4")
	assert_false(ram.has(0xCFA4))


## `Script_getstring` is `CopyName1`: a plain character run ending in `@`, not a
## text-command stream. `PokegearName` is `db "#GEAR@"`, and `#` is `$54`, which
## the command layer refuses as an unknown command; decoding it that way filled
## the buffer with nothing and printed "<PLAYER> received !" in Mom's own scene.
func test_getstring_reads_a_name_and_not_a_text_stream() -> void:
	var texts: Dictionary = RomCache.read_json(RomCache.world_text_path(_directory))
	# "#GEAR@": the word code for POKé, four letters, and the name terminator.
	texts["48:6500"] = [0x54, 0x86, 0x84, 0x80, 0x91, 0x50]
	RomCache.write_json(RomCache.world_text_path(_directory), texts)
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:6430"] = [
		Gen2WorldScript.GETSTRING, 0x00, 0x65, Gen2Layout.STRING_BUFFER_4,
		Gen2WorldScript.END,
	]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)
	var runner := Gen2WorldScriptRunner.begin(data, Gen2WorldState.from_dict({}), {
		"kind": &"script", "bank": 48, "script": 0x6430,
	})
	runner.advance()

	var context: Dictionary = runner.text_context()
	assert_eq(String(context["buffers"][Gen2Layout.STRING_BUFFER_4]), "POKéGEAR")
	assert_eq(
		String((context["ram"] as Dictionary)[0xCFA4]), "POKéGEAR",
		"_ReceivedItemText reads wStringBuffer4 by address, not by number"
	)


## M2: LoadMetatiles substitutes wMapBorderBlock for a block byte of $00, and the
## padding ChangeMap puts around the map is that same block. Both are graphics
## only, so collision still reads the raw byte.
func test_the_page_draws_border_block_past_the_edge_of_the_map() -> void:
	var world: Gen2WorldAPI = _world(Vector2i.ZERO)
	world.current_map.border_block = 1

	assert_eq(world.drawn_block_at(-1, 0), 1, "west of the map is border block")
	assert_eq(world.drawn_block_at(0, -1), 1, "north of the map is border block")
	assert_eq(
		world.drawn_block_at(world.current_map.width_blocks, 0), 1,
		"east of the map is border block"
	)
	assert_eq(
		world.drawn_block_at(0, world.current_map.height_blocks), 1,
		"south of the map is border block"
	)


## FillMapConnections copies three real block rows or columns into the padded
## block buffer. The renderer must see those bytes before falling back to the
## current map's border block.
func test_the_page_draws_connected_map_strips_past_each_edge() -> void:
	var data: GameData = GameData.open_directory(_directory)
	var source: Gen2WorldMap = data.world_map(1, 1)
	var target: Gen2WorldMap = data.world_map(1, 2)
	target.blocks.fill(0)
	var connection: Dictionary = source.connections[0]
	var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(8, 6))

	connection["direction"] = "north"
	target.blocks[5 * target.width_blocks + 2] = 1
	assert_eq(world.drawn_block_at(2, -1), 1)
	assert_eq(world.drawn_block_at(2, -4), source.border_block, "north strip is three blocks")

	connection["direction"] = "south"
	target.blocks[2] = 1
	assert_eq(world.drawn_block_at(2, source.height_blocks), 1)
	assert_eq(
		world.drawn_block_at(2, source.height_blocks + 3), source.border_block,
		"south strip is three blocks",
	)

	connection["direction"] = "west"
	target.blocks[2 * target.width_blocks + 7] = 1
	assert_eq(world.drawn_block_at(-1, 2), 1)
	assert_eq(world.drawn_block_at(-4, 2), source.border_block, "west strip is three blocks")

	connection["direction"] = "east"
	target.blocks[2 * target.width_blocks] = 1
	assert_eq(world.drawn_block_at(source.width_blocks, 2), 1)
	assert_eq(
		world.drawn_block_at(source.width_blocks + 3, 2), source.border_block,
		"east strip is three blocks",
	)


func test_connection_strip_offsets_map_source_padding_to_target_blocks() -> void:
	var data: GameData = GameData.open_directory(_directory)
	var source: Gen2WorldMap = data.world_map(1, 1)
	var target: Gen2WorldMap = data.world_map(1, 2)
	target.blocks.fill(0)
	target.blocks[2 * target.width_blocks] = 1
	var connection: Dictionary = source.connections[0]
	connection["direction"] = "east"
	connection["y_offset"] = 4
	var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(15, 0))

	assert_eq(world.drawn_block_at(source.width_blocks, 0), 1)
	assert_eq(
		world.drawn_block_at(source.width_blocks, target.height_blocks - 2),
		source.border_block,
		"the connection ends when its translated target coordinate leaves the map",
	)
	target.blocks[3 * target.width_blocks] = 1
	connection["length"] = 1
	assert_eq(
		world.drawn_block_at(source.width_blocks, 1), source.border_block,
		"the copied strip stops at the record's own length even inside the target map",
	)


func test_a_zero_block_in_a_connection_strip_uses_the_current_border() -> void:
	var data: GameData = GameData.open_directory(_directory)
	var source: Gen2WorldMap = data.world_map(1, 1)
	var target: Gen2WorldMap = data.world_map(1, 2)
	source.border_block = 1
	target.blocks[2 * target.width_blocks] = 0
	var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(15, 4))

	assert_eq(world.drawn_block_at(source.width_blocks, 2), 1)


func test_a_zero_block_is_drawn_as_border_but_still_collides_as_zero() -> void:
	var world: Gen2WorldAPI = _world()
	world.current_map.border_block = 1
	world.change_block(0, 0, 0)

	assert_eq(world.drawn_block_at(0, 0), 1, "LoadMetatiles swaps $00 for the border")
	assert_eq(world.block_at(0, 0), 0, "GetCoordTileCollision still reads the raw byte")


func test_the_page_is_fully_drawn_even_when_the_map_is_smaller_than_it() -> void:
	# Every tile answered, none left at the -1 the old clamp produced.
	var world: Gen2WorldAPI = _world(Vector2i.ZERO)
	var page: PackedInt32Array = world.visible_tile_indices()

	assert_eq(page.size(), 20 * 18)
	assert_false(page.has(-1), "no tile of the page is left undrawn")


## FruitTreeScript (engine/events/fruit_trees.asm) runs inline the way an item
## ball's does: the tree's own line, then TryResetFruitTrees, CheckFruitTree and
## the give. FRUITTREE_AZALEA_TOWN is row 20 and bears WHT_APRICORN.
const FRUIT_TREE_AZALEA: int = 20
const FRUIT_TREE_ITEM: int = 0x61


func _write_fruit_tree_cache() -> void:
	var rows: Array = []
	for index: int in Gen2Layout.FRUIT_TREE_COUNT:
		rows.append(FRUIT_TREE_ITEM if index == FRUIT_TREE_AZALEA - 1 else 0xAD)
	RomCache.write_json(RomCache.world_fruit_trees_path(_directory), rows)
	var items: Array = RomCache.read_json(RomCache.items_path(_directory))
	while items.size() < FRUIT_TREE_ITEM:
		items.append({"number": items.size() + 1, "name": "ITEM%d" % (items.size() + 1), "pocket": 1})
	items[FRUIT_TREE_ITEM - 1] = {
		"number": FRUIT_TREE_ITEM, "name": "WHT APRICORN", "pocket": 1,
	}
	RomCache.write_json(RomCache.items_path(_directory), items)
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	## `fruittree` is $9a in pokegold's table and one byte higher in the raw
	## Crystal stream; this fixture is a Crystal-profile cache.
	scripts["48:6280"] = [
		Gen2WorldScript.raw_opcode(0x9A), FRUIT_TREE_AZALEA, Gen2WorldScript.END,
	]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)


func _pick_fruit_tree(data: GameData, state: Gen2WorldState) -> Dictionary:
	var runner := Gen2WorldScriptRunner.begin(data, state, {
		"kind": &"test", "bank": 48, "script": 0x6280,
	})
	var opened: Dictionary = runner.advance()
	if StringName(opened.get("status", &"")) != &"waiting":
		return opened
	var second: Dictionary = runner.advance(true)
	if StringName(second.get("status", &"")) != &"waiting":
		return second
	return _drain_receipt(runner, runner.advance(true))


## The `specialsound` and `itemnotify` behind a successful give, which a full
## pack or a bare tree never reaches: whatever the caller was already looking at
## is returned untouched in that case.
func _drain_receipt(runner: Gen2WorldScriptRunner, result: Dictionary) -> Dictionary:
	if StringName(result.get("status", &"")) != &"waiting":
		return result
	var event: Dictionary = result.get("event", {})
	if StringName(event.get("type", &"")) != &"runtime_request":
		return result
	var sounded: Dictionary = runner.complete_runtime_request({"ok": true})
	if StringName(sounded.get("event", {}).get("type", &"")) == &"button":
		sounded = runner.advance(true)
	if StringName(sounded.get("status", &"")) != &"waiting":
		return sounded
	return runner.advance(true)


func test_a_fruit_tree_gives_its_fruit_once_and_is_bare_until_the_day_turns() -> void:
	_write_fruit_tree_cache()
	var data: GameData = GameData.open_directory(_directory)
	var state := Gen2WorldState.new()
	var all_trees: int = Gen2WorldState.engine_flag(Gen2WorldState.ENGINE_ALL_FRUIT_TREES)

	var picked: Dictionary = _pick_fruit_tree(data, state)
	assert_eq(picked["status"], &"complete", JSON.stringify(picked))
	assert_eq(state.item_quantity(FRUIT_TREE_ITEM), 1)
	assert_true(state.fruit_tree_picked(FRUIT_TREE_AZALEA))
	## ResetFruitTrees sets ENGINE_ALL_FRUIT_TREES behind itself, so the refill
	## happens on the first tree touched after the day turned and not again.
	assert_true(state.is_engine_flag_active(all_trees))

	var again: Dictionary = _pick_fruit_tree(data, state)
	assert_eq(again["status"], &"complete", JSON.stringify(again))
	assert_eq(state.item_quantity(FRUIT_TREE_ITEM), 1)

	assert_true(state.reset_daily_flags())
	assert_false(state.is_engine_flag_active(all_trees))
	var tomorrow: Dictionary = _pick_fruit_tree(data, state)
	assert_eq(tomorrow["status"], &"complete", JSON.stringify(tomorrow))
	assert_eq(state.item_quantity(FRUIT_TREE_ITEM), 2)
	assert_true(state.fruit_tree_picked(FRUIT_TREE_AZALEA))


func test_a_full_stack_leaves_the_fruit_on_the_tree() -> void:
	_write_fruit_tree_cache()
	var data: GameData = GameData.open_directory(_directory)
	var state := Gen2WorldState.new({}, {}, {FRUIT_TREE_ITEM: Gen2WorldPack.MAX_ITEM_STACK})

	var refused: Dictionary = _pick_fruit_tree(data, state)
	assert_eq(refused["status"], &"complete", JSON.stringify(refused))
	assert_eq(state.item_quantity(FRUIT_TREE_ITEM), Gen2WorldPack.MAX_ITEM_STACK)
	## The source sets the tree's flag only past `giveitem`, so a full pack
	## leaves the fruit hanging.
	assert_false(state.fruit_tree_picked(FRUIT_TREE_AZALEA))


func test_the_picked_fruit_trees_survive_a_snapshot_round_trip() -> void:
	var state := Gen2WorldState.new()
	state.apply_changes({}, {}, {"fruit_trees": {FRUIT_TREE_AZALEA: true, 1: true}})
	var restored: Gen2WorldState = Gen2WorldState.from_dict(state.to_dict())
	assert_true(restored.fruit_tree_picked(FRUIT_TREE_AZALEA))
	assert_true(restored.fruit_tree_picked(1))
	assert_false(restored.fruit_tree_picked(2))
	## A tree id outside the source table is refused rather than stored.
	var bad: Dictionary = state.apply_changes({}, {}, {"fruit_trees": {0: true}})
	assert_false(bad["ok"])
	assert_eq(bad["reason"], &"invalid_fruit_trees")


## The Bug Catching Contest, from the officer's specials to the encounter and
## the timer (engine/events/bug_contest/, engine/overworld/events.asm).
func _contest_world(cell: Vector2i = Vector2i(5, 10)) -> Gen2WorldAPI:
	var world := _world(cell)
	world.state.set_wild_encounter_cooldown(0)
	## The officer's own `setflag ENGINE_BUG_CONTEST_TIMER`, resolved for the
	## profile the way every flag past ENGINE_MOBILE_SYSTEM has to be.
	world.state.set_engine_flag(Gen2WorldState.engine_flag(
		Gen2WorldState.ENGINE_BUG_CONTEST_TIMER,
		Gen2WorldState.is_crystal_profile(world.data)
	))
	return world


func test_a_contest_replaces_the_maps_own_tables_with_contest_mons() -> void:
	var world := _contest_world()
	assert_true(world.bug_contest_active())
	var encounter: Dictionary = world.encounter_request(_seeded(), true)
	assert_eq(encounter["source"], Gen2WorldBugContest.SOURCE_CONTEST)
	assert_eq(encounter["rate"], Gen2WorldBugContest.RATE_ELSEWHERE)
	assert_ne(int(encounter["pokemon"]), 16, "not the fixture map's own slot")
	assert_eq(int(encounter["battle_type"]), Gen2WorldBugContest.BATTLE_TYPE)

	## Its own rate rather than the map's 255, so a walk in the grass draws some
	## of the time instead of every step.
	var random: RandomNumberGenerator = _seeded()
	var drawn: int = 0
	for _step: int in 200:
		world.state.set_wild_encounter_cooldown(0)
		if not world.encounter_request(random).is_empty():
			drawn += 1
	assert_between(drawn, 1, 199, "the contest rate is neither never nor always")

	## `CanEncounterWildMon` still gates it: a contest rolls nothing off grass.
	world.player_cell = Vector2i(5, 9)
	world.state.set_wild_encounter_cooldown(0)
	assert_true(world.encounter_request(_seeded()).is_empty())


func test_giving_park_balls_starts_the_timer_and_the_count() -> void:
	var world := _contest_world()
	var started: Dictionary = world.start_bug_contest()
	assert_eq(int(started["park_balls"]), Gen2WorldBugContest.BALLS)
	assert_eq(world.bug_contest_minutes_remaining(), Gen2WorldBugContest.MINUTES)
	assert_eq(world.state.bug_contest_started()["hour"], world.world_hour)
	assert_true(world.check_bug_contest_timer().is_empty(), "twenty minutes left")

	## `CheckTimeEvents` ends it on the reading that runs out, and running out of
	## balls reaches the same warp.
	world.set_world_clock(
		world.world_day, world.world_hour, world.world_minute + Gen2WorldBugContest.MINUTES
	)
	world.world_second = 1
	assert_eq(world.bug_contest_minutes_remaining(), 0)
	assert_false(world.check_bug_contest_timer().is_empty())


func test_the_contest_ends_when_the_park_balls_run_out() -> void:
	var world := _contest_world()
	world.start_bug_contest()
	world.state.set_park_balls(0)
	assert_false(world.check_bug_contest_timer().is_empty())


func test_ending_the_contest_clears_the_flag_and_keeps_what_was_caught() -> void:
	var world := _contest_world()
	world.start_bug_contest()
	world.state.set_contest_mon({"species": 10, "level": 12, "max_hp": 30})
	assert_true(world.end_bug_contest()["ok"])
	assert_false(world.bug_contest_active())
	assert_eq(world.state.park_balls(), 0)
	assert_eq(int(world.state.contest_mon()["species"]), 10, "judging still needs it")


## `BugContestJudging` announces third, second and then first place, each with the
## winner's name and Pokemon, its placing effect once they are up and its score on the
## next paragraph, and leaves the player's own place for the results script. Every draw
## comes off the generator the runner was handed.
func test_the_judging_announces_third_second_then_first_from_the_injected_draws() -> void:
	var judged: Dictionary = _judge_contest(7)
	var texts: Array = judged["texts"]
	assert_eq(texts.size(), 3, "three PrintTexts")
	var placings: Array = judged["event"]["placings"]
	var effects: Array[int] = [Gen2Sfx.SFX_3RD_PLACE, Gen2Sfx.SFX_2ND_PLACE, Gen2Sfx.SFX_1ST_PLACE]
	for index: int in 3:
		var place: Dictionary = placings[2 - index]
		var split: Dictionary = Gen2TextStream.split_sounds(String(texts[index]))
		assert_eq(
			split["sounds"].map(func(sound: Dictionary) -> int: return int(sound["id"])),
			[effects[index]], "the effect for place %d" % (3 - index)
		)
		assert_string_contains(split["text"], "MON%d" % int(place["species"]))
		assert_string_contains(split["text"], "%d points" % int(place["score"]))
		assert_eq(Gen2TextLayout.unfilled_marker(split["text"]), "")
	assert_eq(Gen2TextStream.split_sounds(texts[2])["beats"].size(), 2, "first place's pause and effect")
	assert_eq(int(judged["event"]["score"]), 193)
	assert_eq(int(judged["event"]["player_place"]), 1, "ahead of the best 157")
	assert_string_contains(texts[2], "GOLD")
	assert_eq(_judge_contest(7)["texts"], texts, "the same generator announces the same placings")
	assert_ne(_judge_contest(8)["texts"], texts, "and another one does not")


## Three contestants who turned up, each with the same three placings, against a
## 193-point catch. Answers the texts the run showed in order and its judging event.
func _judge_contest(seed_value: int) -> Dictionary:
	var species: Array = []
	for number: int in 20:
		species.append({"number": number + 1, "name": "MON%d" % (number + 1)})
	RomCache.write_json(RomCache.species_path(_directory), species)
	var trainers: Array = [{
		"number": 1, "name": "BUG CATCHER", "palette": [0, 0],
		"trainers": [{"name": "DON", "party": []}, {"name": "ED", "party": []}, {"name": "BEN", "party": []}],
	}]
	RomCache.write_json(RomCache.trainers_path(_directory), trainers)
	var encounters: Dictionary = RomCache.read_json(RomCache.world_encounters_path(_directory))
	var placings: Array = [
		{"species": 10, "score": 150}, {"species": 11, "score": 140}, {"species": 12, "score": 130},
	]
	encounters["bug_contest"]["contestants"] = [
		{"trainer_class": 1, "trainer": 1, "placings": placings},
		{"trainer_class": 1, "trainer": 2, "placings": placings},
		{"trainer_class": 1, "trainer": 3, "placings": placings},
	]
	RomCache.write_json(RomCache.world_encounters_path(_directory), encounters)
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:6280"] = [Gen2WorldScript.SPECIAL, 20, 0, Gen2WorldScript.END]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)

	var state := Gen2WorldState.new()
	state.set_contest_mon({
		"species": 13, "level": 12, "max_hp": 30, "hp": 30,
		"attack": 12, "defense": 13, "speed": 14,
		"special_attack": 15, "special_defense": 16, "dvs": 0, "item": 0,
	})
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	var runner := Gen2WorldScriptRunner.begin(
		GameData.open_directory(_directory), state,
		{"kind": &"test", "bank": 48, "script": 0x6280, "player_name": "GOLD"},
		Callable(), random
	)
	var out: Dictionary = {"texts": [], "event": {}}
	var result: Dictionary = runner.advance()
	for _step: int in 8:
		for event: Dictionary in result.get("events", []):
			if StringName(event["type"]) == &"bug_contest_judged":
				out["event"] = event
		if StringName(result["status"]) != &"waiting":
			break
		out["texts"].append(String(result["event"]["text"]))
		result = runner.advance(true)
	assert_eq(result["status"], &"complete", JSON.stringify(result))
	return out


## The park balls and what was caught survive a save and come back, since a
## contest can be walked out of and resumed.
func test_contest_state_round_trips_through_the_state_dictionary() -> void:
	var world := _contest_world()
	world.start_bug_contest()
	world.state.set_contest_mon({"species": 13, "level": 9, "max_hp": 22})
	world.state.set_contest_second_party_species(155)
	var restored: Gen2WorldState = Gen2WorldState.from_dict(world.state.to_dict())
	assert_eq(restored.park_balls(), Gen2WorldBugContest.BALLS)
	assert_eq(int(restored.contest_mon()["species"]), 13)
	assert_eq(restored.contest_second_party_species(), 155)
	assert_eq(restored.bug_contest_started(), world.state.bug_contest_started())


## What a visible-encounter provider is handed instead of deriving it: the cells
## a wild may stand on, grouped by the method the terrain resolves to.
func test_visible_encounter_cells_group_by_terrain_and_refuse_ice() -> void:
	var world := _world()
	var cells: Dictionary = world.visible_encounter_cells()
	var grass: PackedVector2Array = cells[Gen2WorldEncounter.METHOD_GRASS]
	var surf: PackedVector2Array = cells[Gen2WorldEncounter.METHOD_SURF]
	assert_true(grass.has(Vector2(5, 10)), "the tall grass cell")
	assert_false(grass.has(Vector2(5, 9)), "plain land is not grass")
	assert_false(grass.has(Vector2(6, 10)), "ice")
	assert_true(surf.has(Vector2(11, 11)), "the pond")
	assert_true(surf.has(Vector2(12, 11)), "and its second cell")
	assert_false(surf.has(Vector2(5, 10)), "grass is not surfable")

	## The cave branch skips the grass test, so every walkable floor is eligible.
	world.current_map.environment = Gen2WorldAPI.ENVIRONMENT_CAVE
	var cave: PackedVector2Array = world.visible_encounter_cells()[
		Gen2WorldEncounter.METHOD_GRASS
	]
	assert_true(cave.has(Vector2(5, 9)), "plain land in a cave")
	assert_false(cave.has(Vector2(6, 10)), "ice in a cave")


## `COLL_WALL`.
const WALL_CODE: int = 0x07


## A cave rolls on every floor cell, including floor its walls shut off. A
## wild stood there is one the player sees and can never walk up to (#728).
func test_visible_encounter_cells_leave_out_floor_no_one_can_reach() -> void:
	var world := _world()
	world.current_map.environment = Gen2WorldAPI.ENVIRONMENT_CAVE
	var pocket := Vector2i(5, 9)
	for y: int in range(pocket.y - 1, pocket.y + 2):
		for x: int in range(pocket.x - 1, pocket.x + 2):
			if Vector2i(x, y) != pocket:
				world.current_map.collision[y * world.current_map.collision_width + x] = WALL_CODE
	world.current_map.events["warps"].append({"x": pocket.x, "y": pocket.y})
	var cave: PackedVector2Array = world.visible_encounter_cells()[
		Gen2WorldEncounter.METHOD_GRASS
	]
	assert_true(world.can_encounter_wild_mon_at(pocket), "the roll still accepts it")
	assert_false(cave.has(Vector2(pocket)), "walled in")
	assert_true(cave.has(Vector2(world.player_cell)), "where the player stands")
	var revision: int = world.encounter_reach_revision()
	world.player_cell = pocket
	cave = world.visible_encounter_cells()[Gen2WorldEncounter.METHOD_GRASS]
	assert_true(cave.has(Vector2(pocket)), "a same-map warp changes the reachable room")
	assert_gt(world.encounter_reach_revision(), revision)


## `wildoff` empties the sweep, so a mod cannot stand a Pokemon on a map a script
## has switched encounters off for.
func test_visible_encounter_cells_are_empty_while_wild_encounters_are_off() -> void:
	var world := _world()
	world.state.set_wild_encounters_off(true)
	var cells: Dictionary = world.visible_encounter_cells()
	assert_eq((cells[Gen2WorldEncounter.METHOD_GRASS] as PackedVector2Array).size(), 0)
	assert_eq((cells[Gen2WorldEncounter.METHOD_SURF] as PackedVector2Array).size(), 0)


## The active table is the one a roll would read: the day's slots, and the swarm's
## in place of them while one is on.
func test_active_encounter_tables_follow_the_clock_and_the_swarm() -> void:
	var world := _world()
	world.set_object_time(12, Gen2WorldPalette.TIME_DAY)
	var tables: Dictionary = world.active_encounter_tables()
	var grass: Dictionary = tables[Gen2WorldEncounter.METHOD_GRASS]
	assert_eq(StringName(grass["source"]), Gen2WorldEncounter.SOURCE_NORMAL)
	assert_eq(int((grass["slots"] as Array)[0]["species"]), 16)
	assert_eq(int((grass["slots"] as Array)[0]["min_level"]), 5)
	assert_eq(int((grass["slots"] as Array)[0]["max_level"]), 5)
	assert_eq(
		int((tables[Gen2WorldEncounter.METHOD_SURF]["slots"] as Array)[0]["species"]), 16
	)

	world.set_swarm_map(Vector2i(1, 1))
	var swarmed: Dictionary = world.active_encounter_tables()[
		Gen2WorldEncounter.METHOD_GRASS
	]
	assert_eq(StringName(swarmed["source"]), Gen2WorldEncounter.SOURCE_SWARM)
	assert_eq(int((swarmed["slots"] as Array)[0]["species"]), 19)


## A mod patch landing while the map is up moves the key, so the visible
## population's cached tables are rebuilt from the patched row.
func test_a_mod_patch_mid_run_moves_the_encounter_tables_key() -> void:
	Gen2ModHost.reset()
	var world := _world()
	world.set_object_time(12, Gen2WorldPalette.TIME_DAY)
	var key: Array = world.encounter_tables_key()
	var day: Array = []
	for _slot: int in Gen2Layout.WILD_GRASS_SLOT_COUNT:
		day.append({"level": 5, "species": 25})
	assert_true(bool(Gen2ModHost.instance().patch_encounter(&"testmod", &"grass", 1, 1, {
		"slots": [day, day, day],
	})["ok"]))
	assert_ne(world.encounter_tables_key(), key)
	var grass: Dictionary = world.active_encounter_tables()[Gen2WorldEncounter.METHOD_GRASS]
	assert_eq(int((grass["slots"] as Array)[0]["species"]), 25)
	Gen2ModHost.reset()


## The provider belongs to the mod host, so it meets every save the player opens.
func test_a_reopened_save_never_hands_a_provider_a_lower_generation() -> void:
	var provider: Object = _pulse_provider()
	var last: int = 0
	for _session: int in 2:
		var driver := Gen2WorldEncounters.new()
		driver.set_providers([provider])
		for _map: int in 3:
			driver.set_world(_world())
			driver.advance_frame()
			var generation: int = int(provider.get("context")["generation"])
			assert_gt(generation, last)
			last = generation


## A standing wild outlives the hour turning over, but not a mod's patch: a patch
## is a new population, as a map change is, so providers replan at once.
func test_a_mod_patch_rechecks_the_standing_wilds_and_the_hour_does_not() -> void:
	Gen2ModHost.reset()
	var world := _world()
	world.set_object_time(12, Gen2WorldPalette.TIME_DAY)
	var driver := Gen2WorldEncounters.new()
	var provider: Object = _pulse_provider()
	driver.set_providers([provider])
	driver.set_world(world)
	driver.advance_frame()
	assert_eq(driver.entries().size(), 1)
	var generation: int = int(provider.get("context")["generation"])
	var night: Array = []
	for _slot: int in Gen2Layout.WILD_GRASS_SLOT_COUNT:
		night.append({"level": 5, "species": 25})
	var row: Dictionary = world.data.world_encounter(&"grass", 1, 1)
	var slots: Array = (row["slots"] as Array).duplicate(true)
	slots[2] = night
	assert_true(bool(Gen2ModHost.instance().patch_encounter(&"testmod", &"grass", 1, 1, {
		"slots": slots,
	})["ok"]))
	driver.advance_frame()
	assert_eq(driver.entries().size(), 1, "the day table still offers it")
	generation += 1
	assert_eq(int(provider.get("context")["generation"]), generation, "a new population")
	world.set_object_time(20, Gen2WorldPalette.TIME_NIGHT)
	driver.advance_frame()
	assert_eq(driver.entries().size(), 1, "kept across the hour")
	assert_eq(int(provider.get("context")["generation"]), generation, "the same population")

	var day: Array = []
	for _slot: int in Gen2Layout.WILD_GRASS_SLOT_COUNT:
		day.append({"level": 5, "species": 25})
	assert_true(bool(Gen2ModHost.instance().patch_encounter(&"testmod", &"grass", 1, 1, {
		"slots": [day, day, day],
	})["ok"]))
	driver.advance_frame()
	assert_eq(driver.entries().size(), 0, "the patched table no longer offers it")
	Gen2ModHost.reset()


## The contest replaces the map's own grass table wholesale, and its rows are a
## level RANGE where a cartridge table's slot is one level.
func test_active_encounter_tables_take_the_contest_table_while_it_runs() -> void:
	var world := _contest_world()
	world.start_bug_contest()
	var grass: Dictionary = world.active_encounter_tables()[
		Gen2WorldEncounter.METHOD_GRASS
	]
	assert_eq(StringName(grass["source"]), Gen2WorldBugContest.SOURCE_CONTEST)
	assert_eq(int((grass["slots"] as Array)[0]["species"]), 10)
	assert_eq(int((grass["slots"] as Array)[0]["min_level"]), 7)
	assert_eq(int((grass["slots"] as Array)[0]["max_level"]), 18)


## `ANIM_SEND_OUT_MON` with the shiny param, anchored to the Pokemon rather than
## to a battler and with no field behind it: the host's whole pulse. A provider
## may ask on every frame; only the first of a window is played.
func test_a_shiny_pulse_runs_the_cartridge_animation_and_is_deduplicated() -> void:
	var world := _world()
	var driver := Gen2WorldEncounters.new()
	var provider: Object = _pulse_provider()
	driver.set_providers([provider])
	driver.set_world(world, _shiny_anim_data())
	driver.advance_frame()
	assert_eq(driver.entries().size(), 1)
	assert_true(bool(driver.entries()[0]["shiny"]))
	assert_eq(driver.pulse_anchor(), Vector2(5, 10) * float(Gen2WorldAPI.CELL_PIXELS))
	assert_false(driver.pulse_sprites().is_empty(), "the animation put objects in OAM")

	## The provider asks for a pulse on every frame of the window and gets one
	## sparkle: the host owns the cadence.
	for _frame: int in 8:
		driver.advance_frame()
	assert_null(driver.pulse_anchor(), "no second sparkle inside the window")

	## An ordinary Pokemon asking for one gets nothing, since the cartridge's
	## sparkle is the only animation this seam plays.
	provider.set("dvs", 0)
	var plain := Gen2WorldEncounters.new()
	plain.set_providers([provider])
	plain.set_world(world, _shiny_anim_data())
	plain.advance_frame()
	assert_false(bool(plain.entries()[0]["shiny"]))
	assert_true(plain.pulse_sprites().is_empty())
	assert_null(plain.pulse_anchor())


## An entry the map cannot produce is dropped rather than drawn, and so is one
## that asserts a shininess of its own.
func test_a_visible_encounter_entry_is_validated_against_the_snapshot() -> void:
	var world := _world()
	var driver := Gen2WorldEncounters.new()
	var provider: Object = _pulse_provider()
	driver.set_providers([provider])
	driver.set_world(world)
	for bad: Dictionary in [
		{"cell": Vector2i(5, 9)},          # not an eligible cell
		{"species": 200},                  # not in the active table
		{"level": 40},                     # off the slot's own level
		{"id": &""},                       # no stable id
		{"shiny": true},                   # the host's answer, not the mod's
	]:
		provider.set("overrides", bad)
		driver.advance_frame()
		assert_eq(driver.entries().size(), 0, str(bad))
	provider.set("overrides", {})
	driver.advance_frame()
	assert_eq(driver.entries().size(), 1)


## The one fact a world actor cannot infer: whether the party is physically with
## the player. False for the Day Care counter, the trade cable and both machines,
## and true again on the frame the host answers.
func test_the_party_holder_names_the_scene_the_party_is_in() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:6900"] = [
		Gen2WorldScript.SPECIAL, Gen2WorldScriptRunner.SPECIAL_DAY_CARE_MAN, 0,
		Gen2WorldScript.END,
	]
	scripts["48:6910"] = [
		Gen2WorldScript.SPECIAL, Gen2WorldScriptRunner.SPECIAL_DAY_CARE_MON_1, 0,
		Gen2WorldScript.END,
	]
	scripts["48:6920"] = [
		Gen2WorldScript.SETVAL, Gen2WorldScriptRunner.HEAL_MACHINE_HALL_OF_FAME,
		Gen2WorldScript.SPECIAL, Gen2WorldScriptRunner.SPECIAL_HEAL_MACHINE_ANIM, 0,
		Gen2WorldScript.END,
	]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)

	## The counter opens its own party list, so the balls are over it.
	var care: Gen2WorldAPI = _party_holder_world(data, 0x6900)
	assert_eq(care.dispatch_script_events()[0]["status"], &"waiting")
	assert_eq(care.party_holder(), &"day_care")
	assert_false(care.party_with_player())
	care.complete_runtime_request({})
	assert_true(care.party_with_player(), "true again on the frame it is answered")

	## The other three Day Care specials talk about a Pokemon already deposited
	## and take nothing.
	var talk: Gen2WorldAPI = _party_holder_world(data, 0x6910)
	assert_eq(talk.dispatch_script_events()[0]["status"], &"waiting")
	assert_true(talk.party_with_player())

	## `HealMachineAnim` position 2 is the Hall of Fame's machine, named apart
	## from a heal so a mod can tell the two scenes.
	var hall: Gen2WorldAPI = _party_holder_world(data, 0x6920)
	hall.set_party_summary(1, false)
	hall.dispatch_script_events()
	assert_eq(hall.party_holder(), Gen2WorldAPI.PARTY_HOLDER_HALL_OF_FAME)


func _party_holder_world(data: GameData, script: int) -> Gen2WorldAPI:
	var map: Gen2WorldMap = data.world_map(1, 1)
	map.events["coord_events"][0]["script"] = script
	return Gen2WorldAPI.open(data, 1, 1, Vector2i(7, 6))


## A visible encounter walks the way a map object does: the host owns the cell
## for the length of the step, both ends answer for a battle, and the sprite is
## drawn between them.
func test_a_visible_encounter_walks_to_the_next_cell() -> void:
	var world := _drawable_world()
	var driver := Gen2WorldEncounters.new()
	var provider: Object = _pulse_provider()
	provider.set("dvs", 0)
	driver.set_providers([provider])
	driver.set_world(world)
	## The fixture's two water cells, which are the one adjacent pair of eligible
	## cells it ships. The surf table offers the same species and level the grass
	## one does, so the entry is admitted on either.
	var from := Vector2i(11, 11)
	var direction := Vector2i.RIGHT
	var to: Vector2i = from + direction
	var surf: PackedVector2Array = world.visible_encounter_cells()[
		Gen2WorldEncounter.METHOD_SURF
	]
	assert_true(surf.has(Vector2(from)) and surf.has(Vector2(to)), "an adjacent pair")

	provider.set("overrides", {"cell": from, "step": direction})
	driver.advance_frame()
	assert_eq(Vector2i(driver.entries()[0]["cell"]), from, "the cell it left")
	assert_eq(int(driver.entries()[0]["facing"]), world.facing_for_direction(direction))
	assert_almost_eq(float(driver.entries()[0]["step_span"]["progress"]), 0.0, 0.0001)

	## Both cells answer while the walk runs, which is what `occupied` already
	## holds for a mid-step object.
	assert_false(driver.battle_request_at(from).is_empty())
	assert_false(driver.battle_request_at(to).is_empty())

	## Spent on map passes, and the sprite is drawn between the two cells.
	for _tick: int in Gen2WorldEncounters.STEP_PASSES / 2:
		driver.advance_frame()
	assert_almost_eq(float(driver.entries()[0]["step_span"]["progress"]), 0.5, 0.0001)
	assert_eq(
		Vector2(driver.actor_entries()[0]["position_cells"]),
		Vector2(from) + Vector2(direction) * 0.5
	)

	## SMOOTH SCROLL reaches the wild as well: the drawn frame stands part way
	## into the pass, and the sprite is read there rather than where the pass
	## left it. The row a view draws carries the same walk as a span.
	world.pass_fraction = 0.5
	var walked: float = Gen2WorldAPI.step_progress(
		Gen2WorldEncounters.STEP_PASSES / 2, Gen2WorldEncounters.STEP_PASSES, 0.5
	)
	var drawn: Dictionary = driver.actor_entries()[0]
	assert_almost_eq(
		Vector2(drawn["position_cells"]),
		Vector2(from) + Vector2(direction) * walked, Vector2(0.0001, 0.0001)
	)
	assert_almost_eq(float((drawn["span"] as Dictionary)["progress"]), walked, 0.0001)
	world.pass_fraction = 0.0

	## It lands on the target, and stays there while the provider keeps naming
	## the cell it stepped off.
	for _tick: int in Gen2WorldEncounters.STEP_PASSES / 2:
		driver.advance_frame()
	assert_eq(Vector2i(driver.entries()[0]["cell"]), to, "it landed")
	assert_false(driver.entries()[0].has("step_span"))
	driver.advance_frame()
	assert_eq(Vector2i(driver.entries()[0]["cell"]), to, "the row that asked did not undo it")

	## A frame that is not the map's own pass spends nothing of a walk.
	provider.set("overrides", {"cell": to, "step": -direction})
	driver.advance_frame()
	var progress: float = float(driver.entries()[0]["step_span"]["progress"])
	driver.advance_frame(false)
	assert_almost_eq(float(driver.entries()[0]["step_span"]["progress"]), progress, 0.0001)


## A step the host will not run costs the step and not the entry: the wild
## stands where it is.
func test_a_refused_visible_encounter_step_leaves_the_wild_standing() -> void:
	var world := _drawable_world()
	var driver := Gen2WorldEncounters.new()
	var provider: Object = _pulse_provider()
	provider.set("dvs", 0)
	driver.set_providers([provider])
	driver.set_world(world)
	for bad: Variant in [
		Vector2i(1, 1),        # not one of the four directions
		Vector2i.ZERO,         # no step asked for
		Vector2i.UP,           # (5, 9) is not an eligible cell
	]:
		provider.set("overrides", {"step": bad})
		driver.advance_frame()
		assert_eq(driver.entries().size(), 1, str(bad))
		assert_eq(Vector2i(driver.entries()[0]["cell"]), Vector2i(5, 10), str(bad))
		assert_false(driver.entries()[0].has("step_span"), str(bad))


## The optional `glow`: quantized by the host, applied to every colour but the
## cut-out, and in `_changed` so a view repaints when only the rung moves.
func test_a_visible_encounter_glow_is_quantized_and_walks_its_own_colours() -> void:
	var world := _drawable_world()
	var driver := Gen2WorldEncounters.new()
	var provider: Object = _pulse_provider()
	provider.set("dvs", 0)
	driver.set_providers([provider])
	driver.set_world(world)

	## Nothing asked for, nothing carried: an entry without a glow costs no
	## second texture.
	driver.advance_frame()
	assert_eq(driver.actor_entries().size(), 1, "the species has an icon to draw")
	assert_false(driver.entries()[0].has("glow"))
	var plain: PackedColorArray = driver.actor_entries()[0]["colors"]

	## An amount between two rungs lands on the nearer one, and the walk reaches
	## colours 1 up rather than the icon's cut-out.
	provider.set("overrides", {"glow": {"color": Color.GOLD, "amount": 0.6}})
	driver.advance_frame()
	assert_almost_eq(float(driver.entries()[0]["glow"]["amount"]), 0.625, 0.0001)
	var lit: PackedColorArray = driver.actor_entries()[0]["colors"]
	assert_eq(lit[0], plain[0], "colour 0 is the cut-out and is left alone")
	for index: int in range(1, plain.size()):
		assert_eq(lit[index], plain[index].lerp(Color.GOLD, 0.625), "colour %d" % index)

	## A malformed glow costs the glow and not the entry, and an amount that
	## rounds to nothing is no glow at all.
	for bad: Variant in [
		{"color": "gold", "amount": 1.0}, {"amount": 1.0}, "gold",
		{"color": Color.GOLD, "amount": 0.05},
		{"color": Color.GOLD, "amount": -4.0},
	]:
		provider.set("overrides", {"glow": bad})
		driver.advance_frame()
		assert_eq(driver.entries().size(), 1, str(bad))
		assert_false(driver.entries()[0].has("glow"), str(bad))

	## `GLOW_RUNGS` is the whole of what a mod can reach, however smooth the ramp
	## it sends: both renderers cache a texture per palette and never evict.
	var rungs: Dictionary = {}
	for step: int in 101:
		provider.set("overrides", {
			"glow": {"color": Color.GOLD, "amount": float(step) / 100.0},
		})
		driver.advance_frame()
		var glow: Dictionary = driver.entries()[0].get("glow", {})
		rungs[float(glow.get("amount", 0.0))] = true
	assert_eq(rungs.size(), Gen2WorldEncounters.GLOW_RUNGS + 1)


## The tables move while one map is up, and a provider that mints an entry after
## the map change plans against whatever it was last handed. So they are pushed
## when they move, without a new generation, and a population already admitted is
## not deleted by the move.
func test_a_populations_tables_are_refreshed_without_discarding_it() -> void:
	var world := _world()
	var driver := Gen2WorldEncounters.new()
	var provider: Object = _table_provider()
	driver.set_providers([provider])
	driver.set_world(world)
	driver.advance_frame()
	assert_eq(driver.entries().size(), 1, "the map's own day species stands")
	var generation: int = int((provider.get("context") as Dictionary)["generation"])
	assert_eq(
		int((provider.get("context")["tables"][Gen2WorldEncounter.METHOD_GRASS]
			as Dictionary)["slots"][0]["species"]),
		16
	)

	## A swarm is one of the three movers, and it changes what a roll would read
	## without changing the map.
	world.set_swarm_map(Vector2i(1, 1))
	driver.advance_frame()
	var swarmed: Dictionary = provider.get("context")["tables"][
		Gen2WorldEncounter.METHOD_GRASS
	]
	assert_eq(StringName(swarmed["source"]), Gen2WorldEncounter.SOURCE_SWARM)
	assert_eq(int((swarmed["slots"] as Array)[0]["species"]), 19)
	assert_eq(
		int((provider.get("context") as Dictionary)["generation"]), generation,
		"an hour or a swarm is not a map change"
	)

	## The one the mod already placed keeps standing: revalidating it against the
	## table that just moved would empty the route in a single frame.
	assert_eq(driver.entries().size(), 1)
	assert_eq(int(driver.entries()[0]["species"]), 16)

	## A NEW entry is checked against the table in force now, which is what stops
	## a day species being spawned at night with nothing reporting a fault.
	provider.set("rows", [
		{"id": &"one", "cell": Vector2i(5, 10), "species": 16, "level": 5, "dvs": 0},
		{"id": &"two", "cell": Vector2i(5, 10), "species": 16, "level": 5, "dvs": 0},
		{"id": &"three", "cell": Vector2i(5, 10), "species": 19, "level": 5, "dvs": 0},
	])
	driver.advance_frame()
	var ids: Array = []
	for entry: Dictionary in driver.entries():
		ids.append(StringName(entry["id"]))
	assert_eq(ids, [&"one", &"three"], "the standing one and the swarm's own")

	## And an id the provider stopped sending is checked again if it comes back,
	## rather than carrying its admission forever.
	provider.set("rows", [
		{"id": &"three", "cell": Vector2i(5, 10), "species": 19, "level": 5, "dvs": 0},
	])
	driver.advance_frame()
	provider.set("rows", [
		{"id": &"one", "cell": Vector2i(5, 10), "species": 16, "level": 5, "dvs": 0},
	])
	driver.advance_frame()
	assert_eq(driver.entries().size(), 0, "off the table it left")

	## `wildoff` moves the other half of the snapshot, and a script may run it in
	## the middle of a walk. The sweep is taken again and the population standing
	## on it goes: an admission is against a table, not against a map that has
	## switched wild encounters off.
	world.set_swarm_map(Vector2i(1, 1), false)
	provider.set("rows", [
		{"id": &"one", "cell": Vector2i(5, 10), "species": 16, "level": 5, "dvs": 0},
	])
	driver.advance_frame()
	assert_eq(driver.entries().size(), 1, "the day species is back on the map's table")
	world.state.set_wild_encounters_off(true)
	driver.advance_frame()
	assert_eq(
		((provider.get("context")["eligible"] as Dictionary)[
			Gen2WorldEncounter.METHOD_GRASS
		] as PackedVector2Array).size(),
		0, "the sweep is empty while wilds are off"
	)
	assert_eq(driver.entries().size(), 0, "and nothing stands on it")
	world.state.set_wild_encounters_off(false)
	driver.advance_frame()
	assert_eq(driver.entries().size(), 1, "`wildon` puts the map back")


## A provider whose population and recorded context the caller owns.
func _table_provider() -> Object:
	var script := GDScript.new()
	script.source_code = """extends RefCounted

var context: Dictionary = {}
var rows: Array = [{
	"id": &"one", "cell": Vector2i(5, 10), "species": 16, "level": 5, "dvs": 0,
}]

func set_context(value: Dictionary) -> void:
	context = value

func advance_frame() -> void:
	pass

func encounters() -> Array:
	return rows

func battle_finished(_id, _result) -> void:
	pass
"""
	script.reload()
	return script.new()


## `_changed` is what decides whether a view repaints, so a glow that moves while
## the Pokemon stands still has to be in it.
func test_a_moving_glow_repaints_a_standing_pokemon() -> void:
	var world := _world()
	var driver := Gen2WorldEncounters.new()
	var provider: Object = _pulse_provider()
	provider.set("dvs", 0)
	provider.set("overrides", {"glow": {"color": Color.GOLD, "amount": 1.0}})
	driver.set_providers([provider])
	driver.set_world(world)
	driver.advance_frame()

	assert_false(driver.advance_frame(), "nothing moved")
	provider.set("overrides", {"glow": {"color": Color.GOLD, "amount": 0.5}})
	assert_true(driver.advance_frame(), "the rung moved")
	provider.set("overrides", {"glow": {"color": Color.RED, "amount": 0.5}})
	assert_true(driver.advance_frame(), "the light moved")
	provider.set("overrides", {})
	assert_true(driver.advance_frame(), "the glow went out")


## The fixture's own species list carries no rows, so `actor_entries()` finds no
## icon and draws nothing. This gives the one species the visible-encounter tests
## stand on an icon and a palette, which is what those two answers are read from.
func _drawable_world() -> Gen2WorldAPI:
	## The table is read by position, so the rows in front of the one that
	## matters have to be there.
	var species: Array = []
	for number: int in VISIBLE_ENCOUNTER_SPECIES:
		species.append({
			"number": number + 1, "name": "MON%d" % (number + 1), "icon": 1,
			## `GetMonNormalOrShinyPalettePointer`'s two packed middle colours,
			## one pair for each of the two answers.
			"palette": {"normal": [0x1CE7, 0x0C63], "shiny": [0x7FFF, 0x001F]},
		})
	RomCache.write_json(RomCache.species_path(_directory), species)
	return _world()


func _pulse_provider() -> Object:
	var script := GDScript.new()
	script.source_code = """extends RefCounted

var dvs: int = 0
var overrides: Dictionary = {}
var context: Dictionary = {}

func set_context(given) -> void:
	context = given

func advance_frame() -> void:
	pass

func encounters() -> Array:
	var entry: Dictionary = {
		"id": &"one", "cell": Vector2i(5, 10), "species": 16, "level": 5,
		"dvs": dvs, "pulse": true,
	}
	entry.merge(overrides, true)
	return [entry]

func battle_finished(_id, _result) -> void:
	pass
"""
	script.reload()
	var out: Object = script.new()
	## `CheckShininess`: the attack mask and three tens.
	out.set("dvs", Gen2Stats.pack_dvs(2, 10, 10, 10))
	return out


## A hand-built animation region whose only script sits at the shiny index, so
## the pulse has something real to run without a cartridge in hand. One object
## spawned and held, which is all the pulse is asked to prove here.
func _shiny_anim_data() -> Gen2BattleAnimData:
	var base: int = 0x4000
	var table: int = (Gen2WorldEncounters.SHINY_ANIM + 1) * 2
	var body: int = base + table
	var bytes := PackedByteArray()
	bytes.resize(table)
	bytes[Gen2WorldEncounters.SHINY_ANIM * 2] = body & 0xFF
	bytes[Gen2WorldEncounters.SHINY_ANIM * 2 + 1] = body >> 8
	# `anim_obj` row 0 at (80, 64), a yield, and `anim_ret`.
	for value: int in [0xD0, 0x00, 0x50, 0x40, 0x00, 0x01, 0xFF]:
		bytes.append(value)
	var frameset: int = base + 2
	var oam: int = base + Gen2Layout.BATTLE_ANIM_OAM_SET_SIZE
	return Gen2BattleAnimData.create({
		&"scripts": {
			"bank": 0x32, "address": base,
			"count": Gen2WorldEncounters.SHINY_ANIM + 1, "data": bytes,
		},
		&"objects": {
			"bank": 0x33, "address": base, "count": 1,
			"data": PackedByteArray([0x00, 0x90, 0x00, 0x00, 0x02, 0x01]),
		},
		&"framesets": {
			"bank": 0x33, "address": base, "count": 1,
			"data": PackedByteArray([frameset & 0xFF, frameset >> 8,
				0x00, 0x0F, Gen2BattleAnimObject.OAM_END]),
		},
		&"oam_sets": {
			"bank": 0x33, "address": base, "count": 1,
			"data": PackedByteArray([0x00, 0x01, oam & 0xFF, oam >> 8,
				0xF8, 0xF8, 0x00, 0x00]),
		},
	}, [{"tiles": 0, "sheet": false}, {"tiles": 4, "sheet": true}])


## The catalog over a hand-built cache: what each shape decodes to, and that a
## patch reaches the request the SCRIPT makes rather than only the row.
func test_a_catalogued_site_hands_over_what_a_mod_patched() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	## `loadwildmon KOFFING, 21` then `startbattle`, which is what a static IS,
	## and a `verbosegiveitem` behind it.
	scripts["48:6E00"] = [
		0x5D, 109, 21,
		0x5F,
		0x9E, 0x2A, 1,
		Gen2WorldScript.END,
	]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var overlay := Gen2ContentOverlay.new()
	var data: GameData = GameData.open_directory(_directory)
	data.set_content_overlay(overlay)
	var catalog: Gen2WorldCatalog = data.catalog()

	var statics: Array = catalog.rows(Gen2WorldCatalog.KIND_STATIC)
	assert_eq(statics.size(), 1, JSON.stringify(statics))
	assert_eq(int(statics[0]["species"]), 109)
	assert_eq(int(statics[0]["level"]), 21)
	## The id is the byte the command sits at, not its offset in a blob: the
	## `loadwildmon` is the first command of the script at $6E00.
	assert_eq(
		int(statics[0]["id"]),
		Gen2WorldCatalog.pack_id(Gen2WorldCatalog.KIND_STATIC, 48, 0x6E00)
	)
	var items: Array = catalog.rows(Gen2WorldCatalog.KIND_ITEM)
	var given: Array = items.filter(func(row: Dictionary) -> bool:
		return row.has("address") and int(row["address"]) == 0x6E04
	)
	assert_eq(given.size(), 1, "the verbosegiveitem behind the battle")
	assert_eq(int(given[0]["item"]), 0x2A)

	overlay.patch(Gen2ContentOverlay.KIND_CHECK, &"mod", int(statics[0]["id"]), {
		"species": 25, "level": 3,
	})
	overlay.patch(Gen2ContentOverlay.KIND_CHECK, &"mod", int(given[0]["id"]), {
		"item": 1, "quantity": 4,
	})

	var world: Gen2WorldAPI = Gen2WorldAPI.open(
		data, 1, 1, Vector2i(8, 6),
		Gen2WorldState.new({}, {}, {Gen2WorldInventory.ITEM_OLD_ROD: 1})
	)
	world.current_map.events["coord_events"] = [{
		"scene": 0, "x": 8, "y": 6, "script": 0x6E00,
	}]
	var waiting: Array = world.dispatch_script_events(Vector2i(8, 6))
	assert_eq(waiting[0]["status"], &"waiting", JSON.stringify(waiting))
	var request: Dictionary = waiting[0]["event"]["request"]
	assert_eq(int(request["values"]["pokemon"]), 25, "the script asked for the patch")
	assert_eq(int(request["values"]["level"]), 3)

	## The battle is answered and the give runs behind it, into its own
	## acknowledge text, which is where the script is left pending.
	var after: Array = world.complete_runtime_request({
		"ok": true, "outcome": Gen2WorldBattleAdapter.OUTCOME_WON,
	})
	var changed: Dictionary = {}
	for event: Dictionary in after[0]["events"]:
		if StringName(event.get("type", &"")) == &"item_changed":
			changed = event
	assert_eq(int(changed.get("item", 0)), 1, "the patched item")
	assert_eq(int(changed.get("quantity", 0)), 4, "in the patched quantity")


## A patched `giveegg` hands over an egg of the patched species, never a hatched
## Pokemon: the party host reads a `pokemon` key as a `givepoke`.
func test_a_catalogued_giveegg_stays_an_egg_under_a_patch() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:6E00"] = [Gen2WorldScript.GIVEEGG, 175, 5, Gen2WorldScript.END]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var overlay := Gen2ContentOverlay.new()
	var data: GameData = GameData.open_directory(_directory)
	data.set_content_overlay(overlay)
	var gifts: Array = data.catalog().rows(Gen2WorldCatalog.KIND_GIFT)
	assert_eq(gifts.size(), 1, JSON.stringify(gifts))
	overlay.patch(Gen2ContentOverlay.KIND_CHECK, &"mod", int(gifts[0]["id"]), {
		"species": 25, "level": 7,
	})
	var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(8, 6))
	world.current_map.events["coord_events"] = [{
		"scene": 0, "x": 8, "y": 6, "script": 0x6E00,
	}]
	var waiting: Array = world.dispatch_script_events(Vector2i(8, 6))
	assert_eq(waiting[0]["status"], &"waiting", JSON.stringify(waiting))
	var values: Dictionary = waiting[0]["event"]["request"]["values"]
	assert_false(values.has("pokemon"), "an egg request: %s" % JSON.stringify(values))
	assert_eq(int(values["value"]), 25, "the patched species")
	assert_eq(int(values["value_2"]), 7, "at the patched level")


## A wall with one cell through it, a coord event there walking the player back
## until event 100, an NPC setting it for item 5, and a badge beyond: the proof
## opens the gate only once the item is in hand, and refuses the item behind it.
func test_a_key_item_behind_the_gate_it_opens_is_refused() -> void:
	var start: Vector2i = _write_gate_fixture()
	var data: GameData = GameData.open_directory(_directory)
	var catalog: Gen2WorldCatalog = data.catalog()

	var gates: Array = catalog.story().gates.filter(func(gate: Dictionary) -> bool:
		return gate["cells"] == [[10, 5]])
	assert_eq(gates.size(), 1, JSON.stringify(catalog.story().gates))
	assert_eq(gates[0]["closing"], [["s:%d:%d=0" % [start.x, start.y], "!e:100"]])
	var setters: Array = catalog.story().setters.filter(func(setter: Dictionary) -> bool:
		return setter["sets"] == ["e:100"])
	assert_eq(setters.size(), 1)
	assert_true((setters[0]["requires"] as Array).has("i:5"), "the NPC sets the event on the item")

	var balls: Dictionary = {}
	for row: Dictionary in catalog.rows(Gen2WorldCatalog.KIND_ITEM):
		balls[int(row["item"])] = int(row["id"])
	assert_true(bool(Gen2WorldProgression.validate(data, {})["ok"]), "the fixture's own placement")
	var locked: Dictionary = Gen2WorldProgression.validate(data, {
		balls[5]: {"item": 6}, balls[6]: {"item": 5},
	})
	assert_false(bool(locked["ok"]), "the item behind the gate it opens")
	assert_eq(StringName(locked["missing"]["kind"]), Gen2WorldCatalog.KIND_BADGE)
	assert_true(bool(Gen2WorldProgression.validate(data, {})["ok"]), "nothing was left installed")
	Gen2WorldProgression.reset()


## The same gate asked an assumed fill's question: item 5 held from the start
## opens it, an emptied site hands nothing, and only what a gate reads is listed.
func test_a_held_item_opens_its_gate_and_an_emptied_site_hands_nothing() -> void:
	_write_gate_fixture()
	var data: GameData = GameData.open_directory(_directory)
	var catalog: Gen2WorldCatalog = data.catalog()
	var ids: Dictionary = {}
	for row: Dictionary in catalog.rows(Gen2WorldCatalog.KIND_ITEM):
		ids[int(row["item"])] = int(row["id"])
	var badge: int = int(catalog.rows(Gen2WorldCatalog.KIND_BADGE)[0]["id"])
	assert_true(catalog.progression_items().has(5), "the item the NPC checks")
	assert_false(catalog.progression_items().has(6), "an item nothing reads")
	var emptied: Dictionary = {ids[5]: {"item": 0}}
	assert_true(bool(Gen2ContentOverlay.new().patch(
		Gen2ContentOverlay.KIND_CHECK, &"test", ids[5], emptied[ids[5]])["ok"]), "an empty site patches")
	var whole: Array = Gen2WorldProgression.reachable(data)["reached"]
	assert_true(whole.has(ids[6]) and whole.has(badge), "the item on its own site opens the gate")
	var bare: Array = Gen2WorldProgression.reachable(data, emptied)["reached"]
	assert_eq(bare, [ids[5]], "the emptied site is reached and opens nothing")
	var held: Dictionary = Gen2ModHost.new().reachable_checks(data, emptied, {"items": [5], "badges": []})
	var expected: Array = [ids[5], ids[6], badge]
	expected.sort()
	assert_eq(held, {"reached": expected}, "item 5 held opens the gate")
	Gen2WorldProgression.reset()


## A badge held counts as earned: the NPC asks for the first badge instead.
func test_a_held_badge_opens_a_gate_its_flag_closes() -> void:
	_write_gate_fixture(&"badge")
	var data: GameData = GameData.open_directory(_directory)
	var badge: Dictionary = data.catalog().rows(Gen2WorldCatalog.KIND_BADGE)[0]
	var none: Dictionary = {"items": [], "badges": []}
	assert_false(Gen2WorldProgression.reachable(data, {}, none)["reached"].has(int(badge["id"])))
	var held: Dictionary = {"items": [], "badges": [int(badge["badge"])]}
	assert_true(Gen2WorldProgression.reachable(data, {}, held)["reached"].has(int(badge["id"])))
	assert_false(bool(Gen2WorldProgression.validate(data)["ok"]), "the badge behind the gate it opens")
	Gen2WorldProgression.reset()


## A plain engine flag another NPC sets opens the gate with no badge earned first.
func test_a_task_waiting_on_a_plain_engine_flag_runs_once_it_is_set() -> void:
	_write_gate_fixture(&"flag")
	var data: GameData = GameData.open_directory(_directory)
	assert_true(bool(Gen2WorldProgression.validate(data)["ok"]), "the flag setter opens the gate")
	Gen2WorldProgression.reset()


## Two maps split by a wall with one cell through it, a coord event there walking
## the player back until event 100, an NPC setting it for item 5 (or the first
## badge, or a flag a second NPC sets), a ball of item 5 on the near side, and
## item 6 and a badge beyond.
func _write_gate_fixture(gate: StringName = &"item") -> Vector2i:
	var probe: GameData = GameData.open_directory(_directory)
	var crystal: bool = Gen2WorldState.is_crystal_profile(probe)
	var end: int = Gen2WorldScript.END if crystal else Gen2WorldScript.GOLD_END
	var flags: Array[int] = Gen2WorldState.BADGE_ENGINE_FLAGS if crystal \
		else Gen2WorldState.BADGE_ENGINE_FLAGS_GOLD_SILVER
	var plain: int = flags[-1] + 8
	var flag: int = flags[0] if gate == &"badge" else plain
	RomCache.write_json(RomCache.world_scripts_path(_directory), {
		## checkevent 100 / iftrue .ok / applymovement PLAYER / end / .ok: end
		"48:6100": [0x31, 100, 0, 0x09, 0x0B, 0x61,
			Gen2WorldScript.raw_opcode(0x68, crystal), 0, 0x00, 0x70, end, end],
		## checkitem 5 (or checkflag) / iffalse .no / setevent 100 / end / .no: end
		"48:6110": [0x21, 5, 0x08, 0x19, 0x61, 0x33, 100, 0, end, end] if gate == &"item"
			else [0x34, flag & 0xFF, flag >> 8, 0x08, 0x1A, 0x61, 0x33, 100, 0, end, end],
		## setflag of the first badge / end, and of the plain flag
		"48:6120": [0x36, flags[0] & 0xFF, flags[0] >> 8, end],
		"48:6140": [0x36, plain & 0xFF, plain >> 8, end],
		"48:6130": [5, 1],
		"48:6134": [6, 1],
	})
	var maps: Array = RomCache.read_json(RomCache.world_maps_path(_directory))
	var west: Dictionary = maps[0]
	var east: Dictionary = maps[1]
	var start: Vector2i = Gen2WorldProgression.START_MAP
	west["group"] = start.x
	west["number"] = start.y
	east["group"] = start.x
	east["number"] = start.y + 1
	var collision: Array = []
	for index: int in 16 * 12:
		collision.append(0x07 if index % 16 == 10 and index / 16 != 5 else 0)
	west["collision"] = collision
	east["collision"] = collision.map(func(_code: int) -> int: return 0)
	west["connections"] = [{"direction": "east", "map_group": start.x, "map_number": start.y + 1,
		"length": 6, "target_width_blocks": 8, "x_offset": 0, "y_offset": 0}]
	east["connections"] = [{"direction": "west", "map_group": start.x, "map_number": start.y,
		"length": 6, "target_width_blocks": 8, "x_offset": 0, "y_offset": 0}]
	west["scripts"] = {"bank": 48}
	east["scripts"] = {"bank": 48}
	west["events"] = {"bank": 48, "coord_events": [{"scene": 0, "x": 10, "y": 5, "script": 0x6100}],
		"objects": [
			{"sprite": 1, "x": 3, "y": 3, "script": 0x6110, "object_type": 0, "movement": 2},
			{"sprite": 1, "x": 4, "y": 8, "script": 0x6130, "object_type": 1, "event_flag": 200},
			{"sprite": 1, "x": 6, "y": 8, "script": 0x6140, "object_type": 0, "movement": 2},
		]}
	east["events"] = {"bank": 48, "objects": [
		{"sprite": 1, "x": 8, "y": 8, "script": 0x6120, "object_type": 0, "movement": 2},
		{"sprite": 1, "x": 3, "y": 3, "script": 0x6134, "object_type": 1, "event_flag": 201},
	]}
	RomCache.write_json(RomCache.world_maps_path(_directory), [west, east])
	Gen2WorldProgression.reset()
	return start


## A starter's species drives the BALL as well as the gift: patching the
## `givepoke` alone would show one Pokemon and hand over another.
func test_a_patched_starter_shows_and_gives_the_same_pokemon() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	## `pokepic CYNDAQUIL` then `givepoke CYNDAQUIL, 5, BERRY`, which is the one
	## shape Elm's three balls take.
	scripts["48:6F00"] = [
		0x56, 155,
		Gen2WorldScript.GIVEPOKE, 155, 5, 0, 0,
		Gen2WorldScript.END,
	]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var overlay := Gen2ContentOverlay.new()
	var data: GameData = GameData.open_directory(_directory)
	data.set_content_overlay(overlay)
	var catalog: Gen2WorldCatalog = data.catalog()
	var starters: Array = catalog.rows(Gen2WorldCatalog.KIND_STARTER)
	assert_eq(starters.size(), 1, JSON.stringify(starters))
	assert_eq(int(starters[0]["picture_address"]), 0x6F00, "the ball's own pokepic")

	overlay.patch(Gen2ContentOverlay.KIND_CHECK, &"mod", int(starters[0]["id"]), {
		"species": 25, "level": 9,
	})
	var world: Gen2WorldAPI = Gen2WorldAPI.open(
		data, 1, 1, Vector2i(8, 6),
		Gen2WorldState.new({}, {}, {Gen2WorldInventory.ITEM_OLD_ROD: 1})
	)
	world.current_map.events["coord_events"] = [{
		"scene": 0, "x": 8, "y": 6, "script": 0x6F00,
	}]
	var results: Array = world.dispatch_script_events(Vector2i(8, 6))
	var pictured: int = -1
	for event: Dictionary in results[0]["events"]:
		if StringName(event.get("type", &"")) == &"pokemon_picture_requested":
			pictured = int(event["pokemon"])
	assert_eq(pictured, 25, "the ball shows the patch")
	var request: Dictionary = results[0]["event"]["request"]
	assert_eq(int(request["values"]["pokemon"]), 25, "and hands the same one over")
	assert_eq(int(request["values"]["level"]), 9)
	## What the ball carries is the cartridge's and is not a species patch.
	assert_eq(int(request["values"]["item"]), 0)


## A prize's price is its affordability branch and its deduction, one linked
## transaction. Patching the Pokemon alone would sell a Mewtwo for 100 coins.
func test_a_patched_prize_checks_and_charges_the_patched_price() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	## The Game Corner vendor's own shape: `checkcoins`, a branch on HAVE_LESS,
	## then the give and the charge.
	scripts["48:6F40"] = [
		Gen2WorldScript.CHECKCOINS, 100, 0,
		Gen2WorldScript.IFEQUAL, 0, 0x60, 0x6F,
		Gen2WorldScript.GIVEPOKE, 63, 5, 0, 0,
		Gen2WorldScript.TAKECOINS, 100, 0,
		Gen2WorldScript.END,
	]
	## `.NotEnoughCoins`: sets a flag and stops, so the refusal is observable.
	scripts["48:6F60"] = [Gen2WorldScript.SETEVENT, 12, 0, Gen2WorldScript.END]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var overlay := Gen2ContentOverlay.new()
	var data: GameData = GameData.open_directory(_directory)
	data.set_content_overlay(overlay)
	var catalog: Gen2WorldCatalog = data.catalog()
	var prizes: Array = catalog.rows(Gen2WorldCatalog.KIND_PRIZE)
	assert_eq(prizes.size(), 1, JSON.stringify(prizes))
	assert_eq(int(prizes[0]["price"]), 100)
	assert_eq(int(prizes[0]["check_address"]), 0x6F40, "the affordability branch")
	assert_eq(int(prizes[0]["take_address"]), 0x6F4C, "and the deduction")

	overlay.patch(Gen2ContentOverlay.KIND_CHECK, &"mod", int(prizes[0]["id"]), {
		"species": 150, "price": 9000,
	})

	## One coin short of the PATCHED price takes the refusal branch, though the
	## cartridge's own 100 is long since covered.
	var short: Gen2WorldAPI = _coin_world(data, 8999)
	var short_results: Array = _run_script(short, short.dispatch_script_events(Vector2i(8, 6)))
	assert_eq(_final_status(short_results), &"complete", JSON.stringify(short_results))
	assert_true(short.state.is_event_flag_active(12), "refused below the patched price")
	assert_eq(short.state.coins(), 8999, "and nothing was charged")

	var rich: Gen2WorldAPI = _coin_world(data, 9000)
	var paid: Array = rich.dispatch_script_events(Vector2i(8, 6))
	var request: Dictionary = paid[0]["event"]["request"]
	assert_eq(int(request["values"]["pokemon"]), 150, "the patched prize")
	var after: Array = rich.complete_runtime_request({"ok": true, "accepted": true})
	assert_eq(_final_status(after), &"complete", JSON.stringify(after))
	assert_false(rich.state.is_event_flag_active(12))
	assert_eq(rich.state.coins(), 0, "and the patched price was charged")


func _coin_world(data: GameData, coins: int) -> Gen2WorldAPI:
	var state := Gen2WorldState.new(
		{}, {}, {Gen2WorldInventory.ITEM_OLD_ROD: 1}, {}, coins
	)
	var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(8, 6), state)
	world.current_map.events["coord_events"] = [{
		"scene": 0, "x": 8, "y": 6, "script": 0x6F40,
	}]
	return world


## A shop sells the shelf its own site names, at that site's prices. Two shops on
## one mart list can differ without either inventing a mart.
func test_a_patched_shop_sells_its_own_shelf_at_its_own_prices() -> void:
	_write_service_cache()
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	## `pokemart MARTTYPE_STANDARD, 0`.
	scripts["48:6F80"] = [0x94, 0, 0, 0, Gen2WorldScript.END]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var overlay := Gen2ContentOverlay.new()
	var data: GameData = GameData.open_directory(_directory)
	data.set_content_overlay(overlay)
	var shops: Array = data.catalog().rows(Gen2WorldCatalog.KIND_SHOP)
	assert_eq(shops.size(), 1, JSON.stringify(shops))
	assert_eq(shops[0]["items"], [{"item": 7, "price": 0}], "the mart's own shelf")

	overlay.patch(Gen2ContentOverlay.KIND_CHECK, &"mod", int(shops[0]["id"]), {
		"items": [{"item": 3, "price": 4242}],
	})
	var world: Gen2WorldAPI = Gen2WorldAPI.open(
		data, 1, 1, Vector2i(8, 6),
		Gen2WorldState.new({}, {}, {Gen2WorldInventory.ITEM_OLD_ROD: 1})
	)
	world.current_map.events["coord_events"] = [{
		"scene": 0, "x": 8, "y": 6, "script": 0x6F80,
	}]
	var waiting: Array = world.dispatch_script_events(Vector2i(8, 6))
	var request: Dictionary = waiting[0]["event"]["request"]
	var resolved: Dictionary = Gen2WorldHost.resolve_runtime_request(world, request)
	assert_true(bool(resolved.get("ok", false)), JSON.stringify(resolved))
	var entries: Array = Gen2WorldMartHost.entries(
		data, resolved["data"]["mart"]
	)
	assert_eq(entries.size(), 1)
	assert_eq(int(entries[0]["item"]), 3, "the patched shelf")
	assert_eq(int(entries[0]["price"]), 4242, "at the patched price")


## A cached script is a fixed span past its own `end`, so a site in the script
## behind it decodes twice, and its `script_base` is the entry point a map
## reaches it through: Goldenrod Dept Store 2F's second clerk stands eight bytes
## past the first's script and sells the second mart, not the first.
func test_a_site_behind_a_scripts_end_names_its_own_entry_point() -> void:
	_write_service_cache()
	var marts: Dictionary = RomCache.read_json(RomCache.world_marts_path(_directory))
	(marts["marts"] as Array).append({"index": 1, "bank": 48, "address": 0x4010, "items": [8]})
	RomCache.write_json(RomCache.world_marts_path(_directory), marts)
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	var second: Array = [0x94, 0, 1, 0, Gen2WorldScript.END]
	scripts["48:6F80"] = [0x94, 0, 0, 0, Gen2WorldScript.END] + second
	scripts["48:6F85"] = second
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var maps: Array = RomCache.read_json(RomCache.world_maps_path(_directory))
	(maps[1] as Dictionary)["events"]["bank"] = 48
	(maps[1] as Dictionary)["events"]["objects"] = [
		{"sprite": 1, "x": 13, "y": 5, "script": 0x6F80,
			"object_type": Gen2WorldImporter.OBJECTTYPE_SCRIPT},
		{"sprite": 1, "x": 13, "y": 6, "script": 0x6F85,
			"object_type": Gen2WorldImporter.OBJECTTYPE_SCRIPT},
	]
	RomCache.write_json(RomCache.world_maps_path(_directory), maps)
	var data: GameData = GameData.open_directory(_directory)
	var bases: Dictionary = {}
	for row: Dictionary in data.catalog().rows(Gen2WorldCatalog.KIND_SHOP):
		bases[int(row["mart"])] = [int(row["script_base"]), row.get("map")]
	assert_eq(bases, {0: [0x6F80, Vector2i(1, 2)], 1: [0x6F85, Vector2i(1, 2)]})


## Both halves of a trade take the patch, and the cartridge record they came from
## is left alone for whatever other site names it.
func test_a_patched_trade_uses_both_halves_without_moving_the_record() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	## `trade 0`.
	scripts["48:6FA0"] = [0x96, 0, Gen2WorldScript.END]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	RomCache.write_json(RomCache.world_trades_path(_directory), [{
		"trade_id": 0, "dialog": 0, "requested_species": 16, "offered_species": 19,
		"nickname": "SWAPPY", "ot_name": "MIKE", "ot_id": 1234, "dvs": 0,
		"item": 0, "gender": Gen2Layout.TRADE_GENDER_EITHER,
	}])
	var overlay := Gen2ContentOverlay.new()
	var data: GameData = GameData.open_directory(_directory)
	data.set_content_overlay(overlay)
	var trades: Array = data.catalog().rows(Gen2WorldCatalog.KIND_TRADE)
	assert_eq(trades.size(), 1, JSON.stringify(trades))
	assert_eq(int(trades[0]["species"]), 19)
	assert_eq(int(trades[0]["requested_species"]), 16)

	overlay.patch(Gen2ContentOverlay.KIND_CHECK, &"mod", int(trades[0]["id"]), {
		"species": 25, "requested_species": 1,
	})
	var world: Gen2WorldAPI = Gen2WorldAPI.open(
		data, 1, 1, Vector2i(8, 6),
		Gen2WorldState.new({}, {}, {Gen2WorldInventory.ITEM_OLD_ROD: 1})
	)
	world.current_map.events["coord_events"] = [{
		"scene": 0, "x": 8, "y": 6, "script": 0x6FA0,
	}]
	var waiting: Array = world.dispatch_script_events(Vector2i(8, 6))
	var values: Dictionary = waiting[0]["event"]["request"]["values"]
	assert_eq(int(values["offered_species"]), 25, "what the trade hands over")
	assert_eq(int(values["requested_species"]), 1, "and what it asks for")
	assert_eq(int(values["trade_id"]), 0, "still the cartridge's own record")
	## The record itself is untouched, so a second site naming it is unaffected.
	assert_eq(int(data.world_trade(0)["offered_species"]), 19)
	assert_eq(int(data.world_trade(0)["requested_species"]), 16)


## A world is a run, so opening one installs the rules it was opened with: the
## statics that read them ([Gen2Experience], [Gen2Damage], [Gen2BattleAI]) take no
## world object, and the battles inside the walk have to be fought under the same
## set the walk is.
func test_opening_a_world_carries_and_installs_its_rules() -> void:
	var rules := Gen2Rules.new()
	rules.set_flag(&"belly_drum_boosts_below_half_hp", true)
	var data: GameData = GameData.open_directory(_directory)
	var world: Gen2WorldAPI = Gen2WorldAPI.open(
		data, 1, 1, Vector2i(8, 6), Gen2WorldState.new(), rules
	)
	assert_same(world.rules, rules)
	assert_true(Gen2Rules.hardware(&"belly_drum_boosts_below_half_hp"))

	# A snapshot restore is the same run continuing, so it takes the rules the
	# same way rather than adopting whatever is installed.
	var restored: Gen2WorldAPI = Gen2WorldAPI.open_snapshot(data, world.snapshot(), rules)
	assert_same(restored.rules, rules)

	Gen2Rules.install(null)
	var plain: Gen2WorldAPI = Gen2WorldAPI.open(data, 1, 1, Vector2i(8, 6), Gen2WorldState.new())
	assert_not_null(plain.rules, "a world opened without rules plays the installed set")
	assert_false(Gen2Rules.hardware(&"belly_drum_boosts_below_half_hp"))
	Gen2Rules.install(null)


## The public read a mod plans a pickup from: every BGEVENT_ITEM on the map,
## taken or not, and never the Itemfinder's one bool over its own window.
func test_hidden_items_lists_every_record_on_the_map_with_its_flag() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:6200"] = [30, 0, 3, Gen2WorldScript.END]
	scripts["48:6208"] = [31, 0, 4, Gen2WorldScript.END]
	# A third whose item byte is zero: it decodes to nothing and is dropped
	# rather than offered with a zero item.
	scripts["48:6210"] = [32, 0, 0, Gen2WorldScript.END]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)
	var world := Gen2WorldAPI.open(data, 1, 1, Vector2i(8, 7))
	world.current_map.events["bg_events"] = [
		{"x": 8, "y": 6, "type": Gen2WorldAPI.BGEVENT_ITEM, "script": 0x6200},
		{"x": 2, "y": 2, "type": Gen2WorldAPI.BGEVENT_ITEM, "script": 0x6208},
		{"x": 3, "y": 3, "type": Gen2WorldAPI.BGEVENT_ITEM, "script": 0x6210},
		{"x": 4, "y": 4, "type": Gen2WorldAPI.BGEVENT_READ, "script": 0x6200},
	]
	world.set_event_flag(31)

	var listed: Array = world.hidden_items()
	assert_eq(listed.size(), 2, JSON.stringify(listed))
	assert_eq(listed[0]["cell"], Vector2i(8, 6))
	assert_eq(int(listed[0]["item"]), 3)
	assert_eq(int(listed[0]["flag"]), 30)
	assert_false(bool(listed[0]["taken"]))
	assert_eq(listed[1]["cell"], Vector2i(2, 2))
	assert_true(bool(listed[1]["taken"]), "A set flag is listed as taken, not dropped.")
	# The Itemfinder is the same walk narrowed to its window and the untaken.
	world.player_cell = Vector2i(8, 6)
	assert_true(world.hidden_item_nearby())
	world.set_event_flag(30)
	assert_false(world.hidden_item_nearby())
	## Only Yellow walks a follower of its own.
	assert_false(world.cartridge_follower_out())


## The mod names a cell; the map's own script runs through the ordinary path, so
## the box, the flag, the bag and the pack-full branch are all the host's.
func test_take_hidden_item_runs_the_maps_own_script_from_a_named_cell() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:6218"] = [33, 0, 3, Gen2WorldScript.END]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)
	var world := Gen2WorldAPI.open(data, 1, 1, Vector2i(8, 7))
	world.current_map.events["bg_events"] = [
		{"x": 2, "y": 5, "type": Gen2WorldAPI.BGEVENT_ITEM, "script": 0x6218},
	]
	# Nowhere near the player and not the cell being faced: naming it is the
	# whole ask, which is what makes a follower's own cell reachable.
	assert_true(world.interact().is_empty())
	assert_true(world.take_hidden_item(Vector2i(4, 4)).is_empty(), "A cell with no record.")

	var results: Array = world.take_hidden_item(Vector2i(2, 5))
	assert_eq(results.size(), 1, JSON.stringify(results))
	assert_eq(results[0]["source"]["kind"], &"hidden_item")
	assert_eq(results[0]["event"]["text"], "<PLAYER> found\n%s!" % _item_name(3))
	_receipt_sound(world, &"special_sound")
	assert_eq(_receipt_notify(world, 3)[0]["status"], &"complete")
	assert_eq(world.state.items().get(3, 0), 1)
	assert_true(world.event_flag_active(33))
	# And the flag it wrote closes it, the way a second A press on one is inert.
	assert_true(world.take_hidden_item(Vector2i(2, 5)).is_empty())
	assert_eq(world.state.items().get(3, 0), 1)


## A request may not cut into a script that is already running.
func test_take_hidden_item_refuses_while_a_script_is_running() -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:6220"] = [34, 0, 3, Gen2WorldScript.END]
	scripts["48:6228"] = [35, 0, 4, Gen2WorldScript.END]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)
	var data: GameData = GameData.open_directory(_directory)
	var world := Gen2WorldAPI.open(data, 1, 1, Vector2i(8, 7))
	world.current_map.events["bg_events"] = [
		{"x": 8, "y": 6, "type": Gen2WorldAPI.BGEVENT_ITEM, "script": 0x6220},
		{"x": 2, "y": 5, "type": Gen2WorldAPI.BGEVENT_ITEM, "script": 0x6228},
	]
	world.player_facing = Gen2WorldSprite.FACING_UP
	assert_eq(world.interact().size(), 1, "The faced record is waiting on its box.")
	assert_true(world.take_hidden_item(Vector2i(2, 5)).is_empty())
	assert_false(world.event_flag_active(35))


## SCREEN FILL: the connection graph places whole maps around this one, in the
## same block coordinates `FillMapConnections` writes its strip in.
func test_the_connection_graph_places_the_neighbour_at_its_own_edge() -> void:
	var world: Gen2WorldAPI = _world()
	var placements: Dictionary = world.map_placements()
	assert_eq(placements.size(), 1)
	assert_true(placements.has("1:2"))
	assert_eq(
		placements["1:2"]["origin"],
		Vector2i(world.current_map.width_blocks, 0),
		"an east connection starts where this map ends",
	)
	assert_eq((placements["1:2"]["map"] as Gen2WorldMap).number, 2)


## Inside `wOverworldMapBlocks` the expansion is the cartridge's own fold, so a
## 20x18 screen sees exactly what it always saw.
func test_expanded_blocks_are_the_hardware_buffer_inside_it() -> void:
	var world: Gen2WorldAPI = _world()
	var map: Gen2WorldMap = world.current_map
	for block_y: int in range(-Gen2WorldAPI.BUFFER_BLOCKS, map.height_blocks + Gen2WorldAPI.BUFFER_BLOCKS):
		for block_x: int in range(-Gen2WorldAPI.BUFFER_BLOCKS, map.width_blocks + Gen2WorldAPI.BUFFER_BLOCKS):
			assert_eq(
				world.expanded_block_at(block_x, block_y),
				world.drawn_block_at(block_x, block_y),
				"(%d,%d)" % [block_x, block_y],
			)


## The tileset's constant name rides the record out of the cache, and the same
## drawing is found under it whatever number the profile gives it.
func test_a_tileset_carries_its_constants_name() -> void:
	var world: Gen2WorldAPI = _world()
	var tileset: Gen2WorldTileset = world.current_tileset
	assert_eq(tileset.name, Gen2Layout.tileset_name(true, tileset.number))
	assert_null(world.data.world_tileset_named(&"BEACH_HOUSE"))
	tileset.name = &"JOHTO"
	assert_eq(world.data.world_tileset_named(&"JOHTO"), tileset)


## `LoadMetatiles` draws the border block for a `$00` byte and Generation 1's
## `LoadTileBlockMap` draws block 0, and every reader folds through one rule.
func test_block_zero_is_the_border_on_crystal_and_a_block_on_red() -> void:
	var world: Gen2WorldAPI = _world()
	var map: Gen2WorldMap = world.current_map
	assert_eq(Gen2WorldAPI.drawn_block_of(world.data, map, 0), map.border_block)
	assert_eq(Gen2WorldAPI.drawn_block_of(world.data, map, 5), 5)
	assert_eq(Gen2WorldAPI.drawn_block_of(null, map, 0), map.border_block)
	assert_false(map.is_outside(), "a map with no town or route environment")
	world.data.generation = RomRegistry.GEN1
	assert_eq(Gen2WorldAPI.drawn_block_of(world.data, map, 0), 0)
	map.generation = RomRegistry.GEN1
	map.tileset = Gen1Layout.TILESET_OVERWORLD
	assert_true(map.is_outside(), "`CheckIfInOutsideMap` on the OVERWORLD tileset")
	world.data.generation = RomRegistry.GEN2


## Past it, the neighbour answers with its own blocks rather than the border
## block the cartridge's buffer holds there.
func test_expanded_blocks_read_the_placed_neighbour_past_the_buffer() -> void:
	var world: Gen2WorldAPI = _world()
	var map: Gen2WorldMap = world.current_map
	var neighbour: Gen2WorldMap = world.data.world_map(1, 2)
	var past: int = map.width_blocks + Gen2WorldAPI.BUFFER_BLOCKS
	assert_lt(past, map.width_blocks + neighbour.width_blocks, "the strip stops short of the map")
	for block_x: int in range(past, map.width_blocks + neighbour.width_blocks):
		assert_eq(
			world.expanded_block_at(block_x, 2),
			Gen2WorldAPI.drawn_block_for(world.data, neighbour, block_x - map.width_blocks, 2),
			"block %d" % block_x,
		)
	assert_eq(
		world.expanded_block_at(map.width_blocks + neighbour.width_blocks + 4, 2),
		map.border_block,
		"past every placed map the border block fills the void",
	)


## A wider view is the same screen with more around it: the player keeps the
## place PLAYER_VIEW_CELL puts him in and only the surround grows.
func test_a_wider_view_keeps_the_player_where_the_hardware_put_him() -> void:
	var world: Gen2WorldAPI = _world()
	var framed: Vector2 = world.view_origin_pixels()
	assert_eq(framed, world.visible_origin_cells() * float(Gen2WorldAPI.CELL_PIXELS))
	world.view_pixels = Gen2WorldAPI.VIEW_PIXELS + Vector2i(320, 64)
	assert_eq(world.view_origin_pixels(), framed - Vector2(160, 32))
	assert_eq(
		Vector2(world.player_position_cells()) * float(Gen2WorldAPI.CELL_PIXELS)
			- world.view_origin_pixels(),
		Vector2(world.player_pixel_position()) + Vector2(160, 32),
		"the player moved by exactly half the extra surround",
	)
	assert_eq(
		world.player_view_pixel(), world.player_pixel_position() + Vector2i(160, 32),
		"and the sprite is drawn there",
	)
	# An odd surround has one whole-pixel answer, not a floor on one side and a
	# ceiling on the other: the map quads and the player are placed from it.
	world.view_pixels = Gen2WorldAPI.VIEW_PIXELS + Vector2i(321, 65)
	assert_eq(world.view_surround_offset(), Vector2i(160, 32))
	assert_eq(world.view_origin_pixels(), framed - Vector2(160, 32))
	assert_eq(world.player_view_pixel(), world.player_pixel_position() + Vector2i(160, 32))
	assert_eq(
		Vector2(world.player_view_pixel()),
		Vector2(world.player_cell) * float(Gen2WorldAPI.CELL_PIXELS)
			- world.view_origin_pixels(),
		"the player stands where an object on his own cell would be drawn",
	)


## The people on a connected map are drawn and nothing else: they are not in the
## object table, so no collision, script or interaction can reach them.
func test_connected_map_objects_are_drawn_but_not_in_the_object_table() -> void:
	var data: GameData = GameData.open_directory(_directory)
	data.world_map(1, 2).events["objects"] = [{
		"sprite": Gen2WorldAPI.SPRITE_CHRIS, "x": 5, "y": 4, "movement": 0,
		"x_radius": 0, "y_radius": 0, "hour_1": -1, "hour_2": -1, "palette": 0,
		"object_type": 0, "sight_range": 0, "script": 0, "event_flag": 0,
	}]
	var world := Gen2WorldAPI.open(data, 1, 1, Vector2i(8, 6))
	var neighbours: Array = world.connected_map_objects()
	assert_eq(neighbours.size(), 1)
	var entry: Dictionary = neighbours[0]
	var object: Gen2WorldObject = entry["object"]
	assert_eq(
		entry["offset"],
		Vector2i(world.current_map.width_blocks * Gen2Layout.MAP_BLOCK_CELL_WIDTH, 0),
	)
	assert_false(world.objects.has(object), "not one of this map's own")
	assert_null(
		world.object_at(object.cell + (entry["offset"] as Vector2i)),
		"and standing on nothing this map can walk into",
	)


## The draw list carries those people over a view wider than the hardware's, and
## at the hardware's own only out to the reach a renderer declared past it.
func test_connected_rows_reach_as_far_as_the_renderer_draws() -> void:
	var data: GameData = GameData.open_directory(_directory)
	data.world_map(1, 2).events["objects"] = [{
		"sprite": Gen2WorldAPI.SPRITE_CHRIS, "x": 5, "y": 4, "movement": 0,
		"x_radius": 0, "y_radius": 0, "hour_1": -1, "hour_2": -1, "palette": 0,
		"object_type": 0, "sight_range": 0, "script": 0, "event_flag": 0,
	}]
	var world := Gen2WorldAPI.open(data, 1, 1, Vector2i(8, 6))
	var list := Gen2WorldDrawList.new(world)
	var connected: Callable = func() -> Array:
		return list.sprites().filter(
			func(row: Dictionary) -> bool: return row["role"] == &"connected"
		)
	assert_eq(connected.call().size(), 0, "the cartridge draws no neighbour's people")
	# The screen ends at x 224 and the person stands at 336: 112 pixels past it,
	# and the list's own slack of two cells is for a picture reaching back in.
	list.reach_pixels = 64
	assert_eq(connected.call().size(), 0, "not that far")
	list.reach_pixels = 96
	var rows: Array = connected.call()
	assert_eq(rows.size(), 1, "within reach")
	assert_eq(rows[0]["position_cells"], Vector2(21, 4), "in this map's cells")
	assert_eq(rows[0]["ground"], Vector2(21 * 16 + 8, 4 * 16 + 12))
	list.reach_pixels = 0
	world.view_pixels = Gen2WorldAPI.VIEW_PIXELS + Vector2i(256, 0)
	assert_eq(connected.call().size(), 1, "a wider view draws it itself")


## `HoOhChamber` reads `wPartySpecies`' first byte and nothing else, and
## `OmanyteChamber` opens for a WATER STONE in the bag or held by any member.
## Both are Crystal's own event flags.
func test_the_two_reading_chambers_open_on_what_the_party_carries() -> void:
	_write_special_script([
		Gen2WorldScript.SPECIAL, Gen2WorldScriptRunner.SPECIAL_HO_OH_CHAMBER, 0,
		Gen2WorldScript.SPECIAL, Gen2WorldScriptRunner.SPECIAL_OMANYTE_CHAMBER, 0,
		Gen2WorldScript.END,
	])
	var world: Gen2WorldAPI = _special_world()
	world.set_party_summary(1, false, [1] as Array[int], [], [], [false], {
		"held_items": [0], "box_free_space": 20,
	})
	assert_eq(_run_special(world)[0]["status"], &"complete")
	assert_false(world.event_flag_active(
		Gen2WorldScriptRunner.EVENT_WALL_OPENED_IN_HO_OH_CHAMBER
	))
	assert_false(world.event_flag_active(
		Gen2WorldScriptRunner.EVENT_WALL_OPENED_IN_OMANYTE_CHAMBER
	))

	var opened: Gen2WorldAPI = _special_world()
	opened.set_party_summary(
		1, false, [Gen2WorldScriptRunner.SPECIES_HO_OH] as Array[int], [], [], [false],
		{"held_items": [Gen2WorldScriptRunner.ITEM_WATER_STONE], "box_free_space": 20}
	)
	assert_eq(_run_special(opened)[0]["status"], &"complete")
	assert_true(opened.event_flag_active(
		Gen2WorldScriptRunner.EVENT_WALL_OPENED_IN_HO_OH_CHAMBER
	))
	assert_true(opened.event_flag_active(
		Gen2WorldScriptRunner.EVENT_WALL_OPENED_IN_OMANYTE_CHAMBER
	), "a held WATER STONE opens it as a bagged one does")


## `SampleKenjiBreakCountdown` writes three to six days, and `readvar
## VAR_KENJI_BREAK_TIMER` reads the byte the special has just staged rather than
## the one still committed.
func test_the_kenji_countdown_is_written_and_read_back_in_one_run() -> void:
	_write_special_script([
		Gen2WorldScript.SPECIAL,
		Gen2WorldScriptRunner.SPECIAL_SAMPLE_KENJI_BREAK_COUNTDOWN, 0,
		Gen2WorldScript.READVAR, 0x1A,
		Gen2WorldScript.IFLESS, 3, 0x40, 0x62,
		Gen2WorldScript.END,
	], {"48:6240": [Gen2WorldScript.SETEVENT, 0x11, 0x00, Gen2WorldScript.END]})
	var world: Gen2WorldAPI = _special_world()
	assert_eq(_run_special(world)[0]["status"], &"complete")
	assert_false(world.event_flag_active(0x11), "no roll is below three")
	assert_between(world.state.kenji_break_timer(), 3, 6)


## `writevar` was decoded and never executed, so RadioTower2F's own award of a
## Blue Card point stopped its script. VAR_BLUECARDBALANCE is a RETVAR_ADDR_DE
## row, which is the only kind `_GetVarAction` can write back to.
func test_writevar_awards_a_blue_card_point() -> void:
	_write_special_script([
		Gen2WorldScript.READVAR, 0x18,
		Gen2WorldScript.ADDVAL, 1,
		Gen2WorldScript.WRITEVAR, 0x18,
		Gen2WorldScript.END,
	])
	var state := Gen2WorldState.new()
	state.set_blue_card_balance(4)
	var world: Gen2WorldAPI = _special_world(state)
	assert_eq(_run_special(world)[0]["status"], &"complete")
	assert_eq(world.state.blue_card_balance(), 5)


## `MagikarpHouseSign` prints the record straight out of the save, with both
## buffers filled: the length in wStringBuffer1 and the holder's name in the
## buffer that is at a different address on each profile.
func test_the_magikarp_sign_prints_the_record_and_its_holder() -> void:
	_write_special_script([
		Gen2WorldScript.SPECIAL, Gen2WorldScriptRunner.SPECIAL_MAGIKARP_HOUSE_SIGN, 0,
		Gen2WorldScript.END,
	])
	var state := Gen2WorldState.new()
	state.set_best_magikarp(4, 7, "MANIA")
	var world: Gen2WorldAPI = _special_world(state)
	var results: Array = _run_special(world)
	assert_eq(results[0]["status"], &"waiting")
	assert_eq(results[0]["event"]["text"], "4′7″ caught by MANIA")


## `PrintTodaysLuckyNumber` draws the number and stamps the day, and
## `CheckForLuckyNumberWinners` runs over the party behind it.
## `LoadOrRegenerateLuckyIDNumber` has two callers, a new game and
## `ResetLuckyNumberShowFlag`, which also takes off the GAME_OVER bit Radio Tower
## 1F sets behind a prize. Printing the number and checking the party only read it.
func test_only_the_show_reset_draws_the_lucky_number_and_it_reopens_the_show() -> void:
	_write_special_script([
		Gen2WorldScript.SPECIAL,
		Gen2WorldScriptRunner.SPECIAL_PRINT_TODAYS_LUCKY_NUMBER, 0,
		Gen2WorldScript.SPECIAL,
		Gen2WorldScriptRunner.SPECIAL_CHECK_FOR_LUCKY_NUMBER_WINNERS, 0,
		Gen2WorldScript.SPECIAL,
		Gen2WorldScriptRunner.SPECIAL_RESET_LUCKY_NUMBER_SHOW_FLAG, 0,
		Gen2WorldScript.END,
	])
	var world: Gen2WorldAPI = _special_world()
	var game_over: int = Gen2WorldState.engine_flag(
		Gen2WorldScriptRunner.ENGINE_LUCKY_NUMBER_SHOW,
		Gen2WorldState.is_crystal_profile(world.data),
	)
	world.state.set_engine_flag(game_over)
	world.script_random = RandomNumberGenerator.new()
	world.script_random.seed = 3
	world.set_party_summary(1, false, [1] as Array[int], [], ["KARP"], [false], {
		"box_free_space": 20, "id_numbers": [12345], "stored_id_numbers": [],
		"stored_species": [],
	})
	var results: Array = _run_special(world)
	assert_eq(results[0]["status"], &"complete", JSON.stringify(results))
	var printed: Array = (results[0].get("events", []) as Array).filter(
		func(event: Dictionary) -> bool: return event.get("kind", &"") == &"lucky_number"
	)
	assert_eq(printed[0]["value"], "00000", "printed before anything was drawn")
	assert_ne(world.state.lucky_number_day(), 0, "the reset stamps the day it drew on")
	assert_false(world.state.is_engine_flag_active(game_over))


## `BankOfMom`'s first visit: `.CheckIfBankInitialized` sets MOM_ACTIVE before
## the question, so the account is open whichever way it is answered, and
## `MomLeavingText3` is printed on both branches.
func test_moms_bank_opens_the_account_whichever_way_the_first_question_goes() -> void:
	_write_special_script([
		Gen2WorldScript.SPECIAL, Gen2WorldScriptRunner.SPECIAL_BANK_OF_MOM, 0,
		Gen2WorldScript.END,
	])
	var saving: Gen2WorldAPI = _special_world()
	var opened: Array = _run_special(saving)
	assert_eq(opened[0]["event"]["type"], &"choice")
	assert_eq(opened[0]["event"]["text"], "Shall I save money?")
	assert_eq(saving.choose_script_input(0)[0]["event"]["text"], "I will save some.")
	assert_eq(saving.run_event_queue(true)[0]["event"]["text"], "Take care!")
	assert_eq(saving.run_event_queue(true)[0]["status"], &"complete")
	assert_eq(
		saving.state.mom_savings_flags(),
		Gen2WorldScriptRunner.MOM_ACTIVE | Gen2WorldScriptRunner.MOM_SAVING_SOME_MONEY
	)

	var refused: Gen2WorldAPI = _special_world()
	_run_special(refused)
	## B is the same NO the second row is, which is `YesNoBox`' own carry.
	assert_eq(refused.cancel_script_input()[0]["event"]["text"], "Take care!")
	assert_eq(refused.run_event_queue(true)[0]["status"], &"complete")
	assert_eq(
		refused.state.mom_savings_flags(), Gen2WorldScriptRunner.MOM_ACTIVE,
		"the account is open and keeping nothing"
	)


## `.IsThisAboutYourMoney` and `.AccessBankOfMom`: an account already open goes
## straight to her four-row menu, and CANCEL and B both reach
## `.JustDoWhatYouCan` rather than ending the routine where they stand.
func test_a_second_visit_opens_her_menu_and_both_ways_out_print_her_line() -> void:
	_write_special_script([
		Gen2WorldScript.SPECIAL, Gen2WorldScriptRunner.SPECIAL_BANK_OF_MOM, 0,
		Gen2WorldScript.END,
	])
	for way_out: int in [3, -1]:
		var world: Gen2WorldAPI = _special_world(_mom_state())
		assert_eq(_run_special(world)[0]["event"]["text"], "Your money?")
		var menu: Dictionary = world.choose_script_input(0)[0]["event"]
		assert_eq(menu["type"], &"menu")
		assert_eq(menu["text"], "What shall I do?")
		assert_eq(menu["options"], Gen2WorldScriptRunner.MOM_MENU_ROWS)
		var left: Array = world.choose_script_input(way_out) if way_out >= 0 \
			else world.cancel_script_input()
		assert_eq(left[0]["event"]["text"], "Do what you can.", "way out %d" % way_out)
		assert_eq(world.run_event_queue(true)[0]["status"], &"complete")


## `.StoreMoney`'s tail, which is `CompareMoney`, `GiveMoney` into the buffer,
## `TakeMoney` out of the wallet and only then the copy into `wMomsMoney`.
func test_a_deposit_moves_the_money_and_reports_it_behind_the_sound() -> void:
	_write_special_script([
		Gen2WorldScript.SPECIAL, Gen2WorldScriptRunner.SPECIAL_BANK_OF_MOM, 0,
		Gen2WorldScript.END,
	])
	var world: Gen2WorldAPI = _special_world(_mom_state(5000, 300))
	_run_special(world)
	world.choose_script_input(0)
	assert_eq(world.choose_script_input(1)[0]["event"]["text"], "How much to save?")
	var dial: Dictionary = world.run_event_queue(true)[0]["event"]["request"]
	assert_eq(dial["kind"], &"mom_bank_dial_requested")
	assert_eq(dial["values"]["mode"], Gen2WorldMoneyDial.MODE_DEPOSIT)
	assert_eq(dial["values"]["held"], 5000)
	assert_eq(dial["values"]["saved"], 300)
	var sound: Dictionary = world.complete_runtime_request({
		"ok": true, "amount": 1200,
	})[0]["event"]["request"]
	assert_eq(sound["kind"], &"audio_requested")
	assert_eq(int(sound["values"]["address"]), Gen2Sfx.SFX_TRANSACTION)
	assert_eq(
		world.complete_runtime_request({"ok": true})[0]["event"]["text"], "Saved it."
	)
	assert_eq(world.run_event_queue(true)[0]["status"], &"complete")
	assert_eq(world.state.money(Gen2WorldScriptRunner.ACCOUNT_YOUR_MONEY), 3800)
	assert_eq(world.state.money(Gen2WorldScriptRunner.ACCOUNT_MOMS_MONEY), 1500)


## `.TakeMoney` is the same routine with the accounts the other way round.
func test_a_withdrawal_moves_the_money_the_other_way() -> void:
	_write_special_script([
		Gen2WorldScript.SPECIAL, Gen2WorldScriptRunner.SPECIAL_BANK_OF_MOM, 0,
		Gen2WorldScript.END,
	])
	var world: Gen2WorldAPI = _special_world(_mom_state(100, 4000))
	_run_special(world)
	world.choose_script_input(0)
	assert_eq(world.choose_script_input(0)[0]["event"]["text"], "How much to get?")
	var dial: Dictionary = world.run_event_queue(true)[0]["event"]["request"]
	assert_eq(dial["values"]["mode"], Gen2WorldMoneyDial.MODE_WITHDRAW)
	world.complete_runtime_request({"ok": true, "amount": 2500})
	assert_eq(
		world.complete_runtime_request({"ok": true})[0]["event"]["text"], "Here it is."
	)
	world.run_event_queue(true)
	assert_eq(world.state.money(Gen2WorldScriptRunner.ACCOUNT_YOUR_MONEY), 2600)
	assert_eq(world.state.money(Gen2WorldScriptRunner.ACCOUNT_MOMS_MONEY), 1500)


## Her four refusals. Each `ret`s with `wJumptableIndex` untouched, so the
## question is asked again and the dial reopens rather than the routine ending,
## and a dial left at zero is the same `.CancelDeposit` B is.
func test_every_refusal_asks_the_same_question_again_and_moves_nothing() -> void:
	_write_special_script([
		Gen2WorldScript.SPECIAL, Gen2WorldScriptRunner.SPECIAL_BANK_OF_MOM, 0,
		Gen2WorldScript.END,
	])
	var ceiling: int = Gen2WorldInventory.MAX_MONEY
	for row: Array in [
		[1, 500, 0, 900, "You do not have that much.", "How much to save?"],
		[1, 500, ceiling - 100, 200, "I cannot hold that much.", "How much to save?"],
		[0, 0, 500, 900, "You have not saved that much.", "How much to get?"],
		[0, ceiling - 100, 500, 200, "Your wallet is full.", "How much to get?"],
	]:
		var world: Gen2WorldAPI = _special_world(_mom_state(int(row[1]), int(row[2])))
		_run_special(world)
		world.choose_script_input(0)
		world.choose_script_input(int(row[0]))
		world.run_event_queue(true)
		var refused: Array = world.complete_runtime_request({
			"ok": true, "amount": int(row[3]),
		})
		assert_eq(refused[0]["event"]["text"], String(row[4]))
		assert_eq(
			world.run_event_queue(true)[0]["event"]["text"], String(row[5]),
			"the refusal falls back into the same question"
		)
		world.run_event_queue(true)
		var cancelled: Array = world.complete_runtime_request({"ok": true, "amount": 0})
		assert_eq(cancelled[0]["event"]["text"], "Do what you can.")
		assert_eq(world.run_event_queue(true)[0]["status"], &"complete")
		assert_eq(world.state.money(Gen2WorldScriptRunner.ACCOUNT_YOUR_MONEY), int(row[1]))
		assert_eq(world.state.money(Gen2WorldScriptRunner.ACCOUNT_MOMS_MONEY), int(row[2]))


## `.StopOrStartSavingMoney`, the CHANGE row: YES writes the one tier her menu
## offers and NO leaves the account open and keeping nothing.
func test_the_change_row_turns_her_saving_on_and_off() -> void:
	_write_special_script([
		Gen2WorldScript.SPECIAL, Gen2WorldScriptRunner.SPECIAL_BANK_OF_MOM, 0,
		Gen2WorldScript.END,
	])
	var saving: Gen2WorldAPI = _special_world(_mom_state())
	_run_special(saving)
	saving.choose_script_input(0)
	assert_eq(saving.choose_script_input(2)[0]["event"]["text"], "Shall I keep saving?")
	assert_eq(saving.choose_script_input(0)[0]["event"]["text"], "I will keep saving.")
	assert_eq(saving.run_event_queue(true)[0]["status"], &"complete")
	assert_eq(
		saving.state.mom_savings_flags(),
		Gen2WorldScriptRunner.MOM_ACTIVE | Gen2WorldScriptRunner.MOM_SAVING_SOME_MONEY
	)

	var stopped: Gen2WorldAPI = _special_world(
		_mom_state(0, 0, Gen2WorldScriptRunner.MOM_ACTIVE | Gen2WorldScriptRunner.MOM_SAVING_SOME_MONEY)
	)
	_run_special(stopped)
	stopped.choose_script_input(0)
	stopped.choose_script_input(2)
	assert_eq(stopped.choose_script_input(1)[0]["event"]["text"], "Do what you can.")
	assert_eq(stopped.run_event_queue(true)[0]["status"], &"complete")
	assert_eq(stopped.state.mom_savings_flags(), Gen2WorldScriptRunner.MOM_ACTIVE)


## `Mom_WithdrawDepositMenuJoypad`'s dial: up and down are `GiveMoney` and
## `TakeMoney` on the whole amount, so a digit column moves it by its own power
## of ten and clamps rather than wrapping, and the cursor stops at either end.
func test_her_dial_steps_by_the_column_it_stands_on_and_clamps() -> void:
	var dial := Gen2WorldMoneyDial.open(Gen2WorldMoneyDial.MODE_DEPOSIT, 0, 0)
	assert_eq(dial.cursor, Gen2WorldMoneyDial.DIGITS - 1, "it opens on the ones column")
	assert_eq(dial.press(PokeButton.UP), Gen2WorldMoneyDial.PENDING)
	assert_eq(dial.value, 1)
	assert_eq(dial.amount_string(), "¥000001")
	for _step: int in 5:
		dial.press(PokeButton.LEFT)
	assert_eq(dial.cursor, 0)
	dial.press(PokeButton.LEFT)
	assert_eq(dial.cursor, 0, "the cursor stops at the edge rather than wrapping")
	dial.press(PokeButton.UP)
	assert_eq(dial.value, 100001)
	for _step: int in 9:
		dial.press(PokeButton.UP)
	assert_eq(dial.value, Gen2WorldInventory.MAX_MONEY, "GiveMoney clamps at the ceiling")
	dial.press(PokeButton.DOWN)
	dial.press(PokeButton.DOWN)
	dial.press(PokeButton.DOWN)
	dial.press(PokeButton.DOWN)
	dial.press(PokeButton.DOWN)
	dial.press(PokeButton.DOWN)
	dial.press(PokeButton.DOWN)
	dial.press(PokeButton.DOWN)
	dial.press(PokeButton.DOWN)
	dial.press(PokeButton.DOWN)
	assert_eq(dial.value, 0, "TakeMoney leaves zero rather than borrowing past it")
	assert_eq(dial.press(PokeButton.A), Gen2WorldMoneyDial.CONFIRMED)
	assert_eq(dial.press(PokeButton.B), Gen2WorldMoneyDial.CANCELLED)


## `GiveMoney` writes `MAX_MONEY` and `TakeMoney` writes zero rather than either
## of them refusing, which is what a script command answers with.
func test_a_script_cannot_push_an_account_past_either_of_its_ends() -> void:
	_write_special_script([
		Gen2WorldScript.GIVEMONEY, 0, 0x99, 0x99, 0x99,
		Gen2WorldScript.GIVEMONEY, 0, 0x00, 0x50, 0x00,
		Gen2WorldScript.TAKEMONEY, 0, 0x99, 0x99, 0x99,
		Gen2WorldScript.TAKEMONEY, 0, 0x00, 0x50, 0x00,
		Gen2WorldScript.END,
	])
	var world: Gen2WorldAPI = _special_world()
	assert_eq(_run_special(world)[0]["status"], &"complete")
	assert_eq(world.state.money(Gen2WorldScriptRunner.ACCOUNT_YOUR_MONEY), 0)


## The wallet and the flags a visit to her starts from.
func _mom_state(
	money: int = 0, saved: int = 0, flags: int = Gen2WorldScriptRunner.MOM_ACTIVE
) -> Gen2WorldState:
	var state := Gen2WorldState.new({}, {}, {}, {
		Gen2WorldScriptRunner.ACCOUNT_YOUR_MONEY: money,
		Gen2WorldScriptRunner.ACCOUNT_MOMS_MONEY: saved,
	})
	state.set_mom_savings_flags(flags)
	return state


## `Diploma` and `PrintDiploma` are the same page under two loops, and neither
## writes anything a script reads: what the request carries is which loop.
func test_the_two_diploma_specials_differ_only_in_the_loop_they_open() -> void:
	for row: Array in [
		[Gen2WorldScriptRunner.SPECIAL_DIPLOMA, false],
		[Gen2WorldScriptRunner.SPECIAL_PRINT_DIPLOMA, true],
	]:
		_write_special_script([
			Gen2WorldScript.SPECIAL, int(row[0]), 0,
			Gen2WorldScript.SETEVENT, 0x12, 0x00,
			Gen2WorldScript.END,
		])
		var world: Gen2WorldAPI = _special_world()
		var opened: Array = _run_special(world)
		var request: Dictionary = opened[0]["event"]["request"]
		assert_eq(request["kind"], &"diploma_requested")
		assert_eq(bool(request["values"]["printing"]), bool(row[1]))
		var resumed: Array = world.complete_runtime_request({"ok": true})
		assert_eq(resumed[0]["status"], &"complete")
		assert_true(world.event_flag_active(0x12), "the script runs on behind the page")


## `_UnownPrinter`'s own `ld a, [wUnownDex] / and a / ret z`: the count is the
## whole of what the request carries, so the host and the runner refuse on the
## same byte.
func test_the_unown_printer_carries_the_dex_count_it_refuses_on() -> void:
	_write_special_script([
		Gen2WorldScript.SPECIAL, Gen2WorldScriptRunner.SPECIAL_UNOWN_PRINTER, 0,
		Gen2WorldScript.END,
	])
	for caught: int in [0, 3]:
		var state := Gen2WorldState.new()
		for form: int in range(1, caught + 1):
			state.update_unown_dex(form)
		var world: Gen2WorldAPI = _special_world(state)
		var request: Dictionary = _run_special(world)[0]["event"]["request"]
		assert_eq(request["kind"], &"unown_printer_requested")
		assert_eq(int(request["values"]["caught"]), caught)
		assert_eq(world.complete_runtime_request({"ok": true})[0]["status"], &"complete")


## `AskRememberPassword` is Buena's own yes/no box, not a mobile routine: the
## question is the `writetext` in front of it, YES writes 1 into wScriptVar and
## both NO and B write 0, and the box stands where `.DoMenu` puts it.
func test_buenas_password_box_answers_yes_no_where_the_routine_puts_it() -> void:
	for answer: int in [0, 1, -1]:
		_write_special_script([
			Gen2WorldScript.SPECIAL,
			Gen2WorldScriptRunner.SPECIAL_ASK_REMEMBER_PASSWORD, 0,
			Gen2WorldScript.WRITEMEM, 0xA0, 0xD1,
			Gen2WorldScript.END,
		])
		var state := Gen2WorldState.new()
		var world: Gen2WorldAPI = _special_world(state)
		world.dispatch_script_events()
		var pending_input: Dictionary = world.pending_script_input()
		assert_eq(StringName(pending_input.get("type", &"")), &"choice")
		var menu: Gen2WorldMenu = Gen2WorldMenu.from_input(pending_input)
		assert_eq(menu.box_left, 14)
		assert_eq(menu.box_top, 7)
		assert_eq(menu.box_right, 19)
		assert_eq(menu.box_bottom, 11)
		var answered: Array = world.cancel_script_input() if answer < 0 \
			else world.choose_script_input(answer)
		assert_eq(
			_final_status(_run_script(world, answered)), &"complete",
			"the box closes and the script carries on"
		)
		assert_eq(
			state.script_memory(0xD1A0), 1 if answer == 0 else 0,
			"YES is the only answer that writes 1"
		)


## `Buena_ExitMenu`'s own `DelayFrame` is spent between the answer and the
## branch the script takes on it.
func test_buenas_password_box_spends_its_own_close_frames() -> void:
	_write_special_script([
		Gen2WorldScript.SPECIAL,
		Gen2WorldScriptRunner.SPECIAL_ASK_REMEMBER_PASSWORD, 0,
		Gen2WorldScript.END,
	])
	var world: Gen2WorldAPI = _special_world()
	world.dispatch_script_events()
	world.choose_script_input(0)
	var wait: Dictionary = world.pending_script_wait()
	assert_eq(StringName(wait.get("wait", &"")), Gen2WorldScriptRunner.WAIT_FRAMES)
	assert_eq(
		int(wait.get("frames", 0)),
		Gen2WorldScriptRunner.ASK_REMEMBER_PASSWORD_CLOSE_FRAMES
	)


## One script at a fixed address, reached by the map's own coordinate event, so
## every special test above drives the same path a real script does.
func _write_special_script(bytes: Array, extra: Dictionary = {}) -> void:
	var scripts: Dictionary = RomCache.read_json(RomCache.world_scripts_path(_directory))
	scripts["48:6230"] = bytes
	for key: Variant in extra:
		scripts[String(key)] = extra[key]
	RomCache.write_json(RomCache.world_scripts_path(_directory), scripts)


## The world standing on that coordinate event, with the map patched before it
## opens: a map read after the world is built is a different object.
func _special_world(state: Gen2WorldState = null) -> Gen2WorldAPI:
	var data: GameData = GameData.open_directory(_directory)
	data.world_map(1, 1).events["coord_events"][0]["script"] = 0x6230
	return Gen2WorldAPI.open(
		data, 1, 1, Vector2i(7, 6), state if state != null else Gen2WorldState.new()
	)


func _run_special(world: Gen2WorldAPI) -> Array:
	return _run_script(world, world.dispatch_script_events())


## `BattleTowerAction` is one special reached with a `setval` in front of it, and
## its jumptable both reads and writes wScriptVar. The three rows the tower's own
## scripts open with: the state is set, read back, and the streak reset.
func test_the_battle_tower_action_reads_and_writes_the_sram_section() -> void:
	_write_special_script([
		Gen2WorldScript.SETVAL, Gen2BattleTower.ACTION_SET_WON_CHALLENGE,
		Gen2WorldScript.SPECIAL, Gen2WorldScriptRunner.SPECIAL_BATTLE_TOWER_ACTION, 0,
		Gen2WorldScript.SETVAL, Gen2BattleTower.ACTION_GET_CHALLENGE_STATE,
		Gen2WorldScript.SPECIAL, Gen2WorldScriptRunner.SPECIAL_BATTLE_TOWER_ACTION, 0,
		Gen2WorldScript.WRITEMEM, 0xA0, 0xD1,
		Gen2WorldScript.END,
	])
	var state := Gen2WorldState.new()
	state.battle_tower().beaten = 5
	state.battle_tower().trainers[0] = 12
	var world: Gen2WorldAPI = _special_world(state)
	assert_eq(_final_status(_run_special(world)), &"complete")
	assert_eq(state.battle_tower().challenge_state, Gen2BattleTower.WON_CHALLENGE)
	assert_eq(
		state.script_memory(0xD1A0), Gen2BattleTower.WON_CHALLENGE,
		"the read leaves the state in wScriptVar"
	)

	_write_special_script([
		Gen2WorldScript.SETVAL, Gen2BattleTower.ACTION_RESET_DATA,
		Gen2WorldScript.SPECIAL, Gen2WorldScriptRunner.SPECIAL_BATTLE_TOWER_ACTION, 0,
		Gen2WorldScript.END,
	])
	var reset: Gen2WorldAPI = _special_world(state)
	assert_eq(_final_status(_run_special(reset)), &"complete")
	assert_eq(state.battle_tower().beaten, 0)
	assert_eq(state.battle_tower().trainers[0], Gen2BattleTower.NO_TRAINER)


## `BattleTowerAction_GSBall` and `BattleTowerAction_05` read SRAM bytes only the
## Virtual Console hook and the mobile adapter write, so each leaves zero in
## wScriptVar rather than the `setval` in front of it: the Goldenrod receptionist
## has no GS BALL, and the tower's registration deletes no record.
func test_the_gs_ball_and_mobile_record_actions_answer_zero() -> void:
	for action: int in [Gen2BattleTower.ACTION_GS_BALL, Gen2BattleTower.ACTION_MOBILE_RECORD_CHECK]:
		_write_special_script([
			Gen2WorldScript.SETVAL, action,
			Gen2WorldScript.SPECIAL, Gen2WorldScriptRunner.SPECIAL_BATTLE_TOWER_ACTION, 0,
			Gen2WorldScript.WRITEMEM, 0xA0, 0xD1,
			Gen2WorldScript.END,
		])
		var state := Gen2WorldState.new()
		assert_eq(_final_status(_run_special(_special_world(state))), &"complete")
		assert_eq(state.script_memory(0xD1A0), 0, "action %d" % action)


## A mod's GS Ball ask writes `sGSBallFlag` the way the Virtual Console does, so
## Goldenrod's doorway script reads `GS_BALL_AVAILABLE` and runs its own give, and
## the flag is the save's: it survives the round trip the slot takes.
func test_an_offered_gs_ball_is_what_the_doorway_reads_and_the_save_keeps() -> void:
	_write_special_script([
		Gen2WorldScript.SETVAL, Gen2BattleTower.ACTION_GS_BALL,
		Gen2WorldScript.SPECIAL, Gen2WorldScriptRunner.SPECIAL_BATTLE_TOWER_ACTION, 0,
		Gen2WorldScript.WRITEMEM, 0xA0, 0xD1,
		Gen2WorldScript.END,
	])
	var world: Gen2WorldAPI = _special_world()
	assert_eq(world.offer_gs_ball(), &"")
	var kept := Gen2WorldState.from_dict(world.state.to_dict())
	world = _special_world(kept)
	assert_eq(_final_status(_run_special(world)), &"complete")
	assert_eq(kept.script_memory(0xD1A0), Gen2BattleTower.GS_BALL_AVAILABLE)


## `SaveBattleTowerLevelGroup` and `LoadBattleTowerLevelGroup` are the two halves
## of one byte: the room menu writes WRAM, only the save at the end of a session
## copies it into SRAM, and a resumed challenge reads it back.
func test_the_chosen_room_only_reaches_sram_when_the_session_is_saved() -> void:
	_write_special_script([
		Gen2WorldScript.SETVAL, Gen2BattleTower.ACTION_SAVE_LEVEL_GROUP,
		Gen2WorldScript.SPECIAL, Gen2WorldScriptRunner.SPECIAL_BATTLE_TOWER_ACTION, 0,
		Gen2WorldScript.END,
	])
	var state := Gen2WorldState.new()
	state.battle_tower().chosen_group = 6
	assert_eq(state.battle_tower().level_group, 0, "nothing has been saved yet")
	assert_eq(_final_status(_run_special(_special_world(state))), &"complete")
	assert_eq(state.battle_tower().level_group, 6)

	_write_special_script([
		Gen2WorldScript.SETVAL, Gen2BattleTower.ACTION_LOAD_LEVEL_GROUP,
		Gen2WorldScript.SPECIAL, Gen2WorldScriptRunner.SPECIAL_BATTLE_TOWER_ACTION, 0,
		Gen2WorldScript.WRITEMEM, 0xA0, 0xD1,
		Gen2WorldScript.END,
	])
	state.battle_tower().chosen_group = 0
	assert_eq(_final_status(_run_special(_special_world(state))), &"complete")
	assert_eq(state.battle_tower().chosen_group, 6)
	assert_eq(state.script_memory(0xD1A0), 6)


## `Reset` is `home/init.asm`'s own soft reset, and nothing follows it in any
## script: the room's save-and-quit branch ends there.
func test_the_battle_tower_reset_ends_the_script_and_asks_for_a_restart() -> void:
	_write_special_script([
		Gen2WorldScript.SPECIAL, Gen2WorldScriptRunner.SPECIAL_RESET, 0,
		Gen2WorldScript.SETEVENT, 0x12, 0x00,
		Gen2WorldScript.END,
	])
	var world: Gen2WorldAPI = _special_world()
	var results: Array = _run_special(world)
	var asked: bool = false
	for result: Dictionary in results:
		for event: Dictionary in result.get("events", []):
			if event.get("type", &"") == &"soft_reset_requested":
				asked = true
	assert_true(asked, "the console restarts")
	assert_false(world.event_flag_active(0x12), "nothing behind it runs")


## `CheckMysteryGift` is a scene script, so it has to answer on the frame the
## map loads rather than wait on a host: an empty section is zero and a waiting
## gift is the item plus one, which is the byte POKECENTER_2F branches on.
func test_check_mystery_gift_answers_the_waiting_item_plus_one() -> void:
	_write_special_script([
		Gen2WorldScript.SPECIAL, Gen2WorldScriptRunner.SPECIAL_CHECK_MYSTERY_GIFT, 0,
		Gen2WorldScript.IFEQUAL, 0, 0x50, 0x62,
		Gen2WorldScript.SETEVENT, 31, 0,
		Gen2WorldScript.END,
	], {"48:6250": [Gen2WorldScript.END]})
	for waiting: int in [0, 0xAD]:
		var state := Gen2WorldState.new()
		state.mystery_gift()["item"] = waiting
		var world: Gen2WorldAPI = _special_world(state)
		_run_special(world)
		assert_eq(
			world.state.is_event_flag_active(31), waiting != 0,
			"a waiting item is the branch the officer appears on"
		)


## `GetMysteryGiftItem`: the gift into the bag and its own received box, and
## `.no_room`'s refusal leaves the byte where it is so the player can come back
## for it. Both branches are the same script row with a different pack.
func test_get_mystery_gift_item_keeps_the_gift_when_the_pack_is_full() -> void:
	_write_special_script([
		Gen2WorldScript.SPECIAL, Gen2WorldScriptRunner.SPECIAL_GET_MYSTERY_GIFT_ITEM, 0,
		Gen2WorldScript.END,
	])
	var state := Gen2WorldState.new()
	state.mystery_gift()["item"] = Gen2WorldPartyHost.ITEM_POKE_BALL
	var world: Gen2WorldAPI = _special_world(state)
	_run_special(world)
	## The received box is `GetMysteryGiftItem`'s own `PrintText`, so the script
	## is waiting on it and the bag is not written until it is acknowledged.
	world.run_event_queue(true)
	assert_eq(int(world.state.mystery_gift()["item"]), 0, "a received gift is cleared")
	assert_true(
		world.state.item_quantity(Gen2WorldPartyHost.ITEM_POKE_BALL) > 0,
		"the gift reached the bag"
	)

	var full := Gen2WorldState.new({}, {}, {
		Gen2WorldPartyHost.ITEM_POKE_BALL: Gen2WorldPack.MAX_ITEM_STACK,
	})
	full.mystery_gift()["item"] = Gen2WorldPartyHost.ITEM_POKE_BALL
	var refused: Gen2WorldAPI = _special_world(full)
	_run_special(refused)
	refused.run_event_queue(true)
	assert_eq(
		int(refused.state.mystery_gift()["item"]), Gen2WorldPartyHost.ITEM_POKE_BALL,
		"a full pack leaves the gift at the counter"
	)


## `UnlockMysteryGift` clears the locked byte once and never touches a section
## that already has a gift in it, which is what stops Carrie throwing one away.
func test_unlock_mystery_gift_clears_the_locked_byte_once() -> void:
	_write_special_script([
		Gen2WorldScript.SPECIAL, Gen2WorldScriptRunner.SPECIAL_UNLOCK_MYSTERY_GIFT, 0,
		Gen2WorldScript.END,
	])
	var state := Gen2WorldState.new()
	var world: Gen2WorldAPI = _special_world(state)
	_run_special(world)
	assert_eq(int(world.state.mystery_gift()["unlocked"]), 0)

	world.state.mystery_gift()["item"] = 0xAD
	_run_special(_special_world(world.state))
	assert_eq(
		int(world.state.mystery_gift()["item"]), 0xAD,
		"an unlocked section keeps whatever is waiting in it"
	)


## `GetTrainerName`'s CAL branch reads `sMysteryGiftTrainerHouseFlag`, and the
## Trainer House's own special hands the same byte to its script: a player who
## has never received a gift is turned away.
func test_the_trainer_house_reads_the_mystery_gift_flag() -> void:
	_write_special_script([
		Gen2WorldScript.SPECIAL, Gen2WorldScriptRunner.SPECIAL_TRAINER_HOUSE, 0,
		Gen2WorldScript.IFEQUAL, 0, 0x50, 0x62,
		Gen2WorldScript.SETEVENT, 31, 0,
		Gen2WorldScript.END,
	], {"48:6250": [Gen2WorldScript.END]})
	for linked: int in [0, 1]:
		var state := Gen2WorldState.new()
		state.mystery_gift()["trainer_house_flag"] = linked
		var world: Gen2WorldAPI = _special_world(state)
		_run_special(world)
		assert_eq(world.state.is_event_flag_active(31), linked == 1)


## `PokeSeer`'s `.cancel` and `PhotoStudio`'s are both a `PrintText` rather than
## a script value, which is what a cancelled party list owes on those two
## specials alone. A staged box is a pause, so the answer says so: a completion
## handler that stages one and reports the plain `{"ok": true}` of `_stage_*`
## has its box dropped with the script.
func test_a_cancelled_party_list_prints_the_two_boxes_that_have_one() -> void:
	for row: Array in [
		[Gen2WorldScriptRunner.SPECIAL_POKE_SEER, "You did nothing.", "You met KARP at ."],
		[Gen2WorldScriptRunner.SPECIAL_PHOTO_STUDIO, "No picture?", "Hold still."],
	]:
		for chosen: int in [-1, 0]:
			_write_special_script([
				Gen2WorldScript.SPECIAL, int(row[0]), 0, Gen2WorldScript.END,
			])
			var world: Gen2WorldAPI = _special_world()
			var results: Array = _run_special(world)
			while world.pending_runtime_request().is_empty():
				results = _run_script(world, world.run_event_queue(true))
			results = _run_script(world, world.complete_runtime_request({
				"ok": true, "party_index": chosen, "species": 1, "nickname": "KARP",
				"original_trainer": "RED", "ot_id": 0, "level": 10,
				"caught_level": 5, "caught_time": 1, "caught_location": 2,
			}))
			assert_eq(results[0]["status"], &"waiting")
			assert_eq(results[0]["event"]["text"], String(row[1 if chosen < 0 else 2]))


## `PhotoStudio` calls `PrintPartymon` between "Hold still" and `.cancel`'s box:
## the printer's own screen stands there until B, and the box follows it.
func test_the_photo_studio_stands_on_the_printer_between_its_two_boxes() -> void:
	_write_special_script([
		Gen2WorldScript.SPECIAL, Gen2WorldScriptRunner.SPECIAL_PHOTO_STUDIO, 0,
		Gen2WorldScript.END,
	])
	var world: Gen2WorldAPI = _special_world()
	_run_special(world)
	while world.pending_runtime_request().is_empty():
		_run_script(world, world.run_event_queue(true))
	var results: Array = _run_script(world, world.complete_runtime_request({
		"ok": true, "party_index": 0, "species": 1, "nickname": "KARP",
		"original_trainer": "RED", "ot_id": 0, "level": 10,
	}))
	assert_eq(results[0]["event"]["text"], "Hold still.")
	_run_script(world, world.run_event_queue(true))
	var request: Dictionary = world.pending_runtime_request()
	assert_eq(request.get("kind"), &"party_print_requested")
	assert_eq(request["values"]["slot"], 0)
	results = _run_script(world, world.complete_runtime_request({"ok": true}))
	assert_eq(results[0]["event"]["text"], "No picture?")


## A Generation 1 cache: three maps whose collision grid holds the tile each cell
## draws, which is what `CheckTilePassable` reads. Map 0 is a town with a door
## tile and a ledge, map 1 the house behind it, whose mat warps back through
## `LAST_MAP`, and map 2 a FOREST map holding one `TilePairCollisionsLand` pair.
const GEN1_FLOOR: int = 0x00
const GEN1_WALL: int = 0x0A
const GEN1_DOOR: int = 0x1B
const GEN1_MAT: int = 0x14
const GEN1_TOWN_CELLS: Array[int] = [
	0x0A, 0x0A, 0x0A, 0x0A,
	0x00, 0x1B, 0x00, 0x00,
	0x00, 0x00, 0x00, 0x00,
	0x00, 0x2C, 0x00, 0x00,
	0x00, 0x37, 0x00, 0x14,
	0x00, 0x00, 0x00, 0x00,
]
const GEN1_HOUSE_CELLS: Array[int] = [
	0x0A, 0x0A, 0x0A, 0x0A,
	0x00, 0x00, 0x00, 0x00,
	0x00, 0x00, 0x00, 0x00,
	0x00, 0x14, 0x00, 0x0A,
]
const GEN1_FOREST_CELLS: Array[int] = [
	0x00, 0x00, 0x00, 0x00,
	0x00, 0x30, 0x2E, 0x00,
	0x00, 0x00, 0x00, 0x00,
	0x00, 0x00, 0x00, 0x00,
]


func _gen1_directory() -> String:
	return RomCache.directory_for(&"testred", "fedcba9876543210")


func _write_gen1_cache() -> void:
	var directory: String = _gen1_directory()
	RomCache.clear(directory)
	RomCache.prepare(directory)
	for path: String in [
		RomCache.species_path(directory), RomCache.moves_path(directory),
		RomCache.items_path(directory), RomCache.types_path(directory),
		RomCache.matchups_path(directory), RomCache.trainers_path(directory),
	]:
		RomCache.write_json(path, [])
	var wall_block: Array = []
	for _tile: int in 16:
		wall_block.append(GEN1_WALL)
	var tilesets: Array = []
	for number: int in 4:
		tilesets.append({
			"number": number, "block_count": 1, "tile_count": 96,
			"meta": wall_block, "passable_tiles": [GEN1_FLOOR, GEN1_DOOR, 0x2C, 0x30, 0x2E],
			"counter_tiles": [], "grass_tile": 0xFF, "animation": 0,
			"water": number == Gen1Layout.TILESET_OVERWORLD,
		})
	tilesets[1]["passable_tiles"] = [GEN1_FLOOR, GEN1_MAT]
	RomCache.write_json(RomCache.world_tilesets_path(directory), tilesets)
	RomCache.write_json(RomCache.world_maps_path(directory), [
		_gen1_map(0, Gen1Layout.TILESET_OVERWORLD, 2, 3, GEN1_TOWN_CELLS,
			[{"x": 1, "y": 1, "destination": 0, "map_group": 0, "map_number": 1}]),
		_gen1_gate_map(),
		_gen1_map(2, 3, 2, 2, GEN1_FOREST_CELLS, []),
		_gen1_wander_map(),
	])
	var pixels := PackedByteArray()
	pixels.resize(96 * PokeTiles.TILE_PIXELS)
	for number: int in 4:
		RomCache.write_indices(RomCache.world_tile_path(directory, number), pixels)
	RomCache.write_json(RomCache.manifest_path(directory), {
		"format_version": RomCache.FORMAT_VERSION,
		"game_id": "red",
		"generation": RomRegistry.GEN1,
		"sha1": "fedcba9876543210",
		"complete": true,
		## `BikeRidingTilesets` and `ForcedBikeOrSurfMaps`: the town and the
		## forest are rideable, the house is not, and the town's own warp cell is
		## the one `CheckForceBikeOrSurf` mounts on.
		"special_warps": {
			"bike_riding_tilesets": [Gen1Layout.TILESET_OVERWORLD, 3],
			"forced_bike_surf": [{"map": 0, "y": 1, "x": 1}],
		},
	})


func _gen1_map(
	number: int, tileset: int, width: int, height: int, cells: Array[int], warps: Array
) -> Dictionary:
	var blocks: Array = []
	for _block: int in width * height:
		blocks.append(0)
	return {
		"group": 0, "number": number, "tileset": tileset, "border_block": 0,
		"width_blocks": width, "height_blocks": height, "blocks": blocks,
		"collision": cells, "collision_width": width * 2, "collision_height": height * 2,
		"connection_flags": 0, "connections": [],
		"events": {"warps": warps, "coord_events": [], "bg_events": [], "objects": []},
	}


## Map 1: the house behind the town's door, standing in for Route 16 Gate 1F as
## the one map whose script opens by clearing `BIT_ALWAYS_ON_BIKE`.
func _gen1_gate_map() -> Dictionary:
	var map: Dictionary = _gen1_map(1, 1, 2, 2, GEN1_HOUSE_CELLS, [{
		"x": 1, "y": 3, "destination": 0, "map_group": 0,
		"map_number": Gen1Layout.WARP_TO_LAST_MAP,
	}])
	map["scripts"] = {"entry": [
		{"op": "flag", "flag": Gen2WorldState.ENGINE_ALWAYS_ON_BIKE,
			"set": false, "engine": true},
	]}
	return map


## Map 3: a clear four by twelve floor with one object walking its own column,
## which is room for the eight cells `CanWalkOntoTile` lets it climb.
func _gen1_wander_map() -> Dictionary:
	var cells: Array[int] = []
	for _cell: int in 4 * 12:
		cells.append(GEN1_FLOOR)
	var map: Dictionary = _gen1_map(3, Gen1Layout.TILESET_OVERWORLD, 2, 6, cells, [])
	(map["events"] as Dictionary)["objects"] = [{
		"sprite": 1, "x": 1, "y": 9, "text": 1,
		"movement": Gen2WorldObject.MOVEMENT_WALK_UP_DOWN,
	}]
	(map["events"] as Dictionary)["bg_events"] = [{"x": 0, "y": 0, "text": 2}]
	map["texts"] = [{"text": ""}, {"text": "A sign."}]
	return map


## One set of terms for a cell on either generation: Generation 2 reads the
## collision code, Generation 1 the tile at the cell's foot and `HandleLedges`'
## pair of tiles.
func test_a_cell_answers_the_same_questions_on_either_generation() -> void:
	var gen2: Gen2WorldAPI = _world()
	assert_true(gen2.is_door_at(Vector2i(12, 5)))
	assert_false(gen2.is_door_at(Vector2i(8, 6)))
	assert_eq(gen2.permission_at(Vector2i(8, 6)), Gen2WorldCollision.LAND_TILE)
	assert_eq(gen2.permission_at(Vector2i(11, 11)), Gen2WorldCollision.WATER_TILE)
	assert_eq(gen2.permission_at(Vector2i(2, 2)), Gen2WorldCollision.WALL_TILE)
	assert_eq(gen2.ledge_hops_at(Vector2i(3, 2)), [Vector2i.DOWN] as Array[Vector2i])
	var gen1: Gen2WorldAPI = _gen1_world(0, Vector2i(0, 1))
	assert_true(gen1.is_door_at(Vector2i(1, 1)))
	assert_eq(gen1.permission_at(Vector2i(0, 1)), Gen2WorldCollision.LAND_TILE)
	assert_eq(gen1.permission_at(Vector2i(0, 0)), Gen2WorldCollision.WALL_TILE)
	assert_eq(gen1.ledge_hops_at(Vector2i(1, 3)), [Vector2i.DOWN] as Array[Vector2i])
	assert_eq(gen1.ledge_hops_at(Vector2i(0, 3)), [] as Array[Vector2i], "not the stood-on tile")
	assert_eq(
		gen1.current_map.permission_at(gen1.data, Vector2i(0, 1)), Gen2WorldCollision.LAND_TILE,
		"the records answer as the world does"
	)


func _gen1_world(number: int, start: Vector2i) -> Gen2WorldAPI:
	_write_gen1_cache()
	return Gen2WorldAPI.open(
		GameData.open_directory(_gen1_directory()), 0, number, start, Gen2WorldState.new()
	)


## `IsBikeRidingAllowed` reads the map's tileset and nothing about the cell the
## player stands on, and `LoadPlayerSpriteGraphics`' `.ridingBike` puts the bike
## away on a map it refuses.
func test_gen1_the_bike_reads_the_tileset_the_map_wears() -> void:
	var world: Gen2WorldAPI = _gen1_world(0, Vector2i(1, 2))
	var mounted: Dictionary = world.bike_request()
	assert_true(bool(mounted.get("ok", false)), "the town is rideable")
	assert_eq(world.movement_mode, Gen2WorldAPI.MOVEMENT_BIKE)
	assert_eq(world.player_sprite_number, Gen1Layout.bike_sprite(&"red"))
	assert_eq(StringName(mounted["kind"]), &"bike_on")

	world.player_cell = Vector2i(1, 1)
	world.player_facing = Gen2WorldSprite.FACING_DOWN
	assert_true(bool(world.try_warp().get("ok", false)), "the door opened")
	assert_eq(world.map_id(), Vector2i(0, 1))
	assert_eq(world.movement_mode, Gen2WorldAPI.MOVEMENT_WALK, "the house is not rideable")
	assert_eq(
		StringName(world.bike_request().get("reason", &"")), &"no_cycling_here",
		"`NoCyclingAllowedHere` rather than `.Oak`"
	)
	RomCache.clear(_gen1_directory())


## `CheckForceBikeOrSurf` on the cell the gate's door lands on, and the gate
## script's own `res BIT_ALWAYS_ON_BIKE` on the way back in. `HandleNewMap` has
## no counterpart here, so nothing else clears the flag between the two.
func test_gen1_a_forced_ride_outlives_the_map_and_only_the_gate_ends_it() -> void:
	var world: Gen2WorldAPI = _gen1_world(0, Vector2i(1, 1))
	var flag: int = Gen2WorldState.always_on_bike_flag(world.data)
	world.player_facing = Gen2WorldSprite.FACING_DOWN
	assert_true(bool(world.try_warp().get("ok", false)), "the door opened")
	assert_false(world.always_on_bike(), "the gate is not a forced cell")
	world.player_facing = Gen2WorldSprite.FACING_DOWN
	assert_true(bool(world.try_warp().get("ok", false)), "the mat led back outside")
	assert_eq(world.player_cell, Vector2i(1, 1))
	assert_true(world.always_on_bike(), "`ForcedBikeOrSurfMaps` names that cell")
	assert_eq(world.movement_mode, Gen2WorldAPI.MOVEMENT_BIKE)
	assert_eq(world.player_sprite_number, Gen1Layout.bike_sprite(&"red"))

	var refused: Dictionary = world.bike_request()
	assert_false(bool(refused.get("ok", false)))
	assert_eq(StringName(refused["reason"]), &"cannot_get_off")
	assert_eq(world.movement_mode, Gen2WorldAPI.MOVEMENT_BIKE, "still riding")

	world.player_facing = Gen2WorldSprite.FACING_DOWN
	assert_true(bool(world.try_warp().get("ok", false)), "the door opened again")
	assert_false(world.state.is_engine_flag_active(flag), "the gate script cleared it")
	assert_eq(world.movement_mode, Gen2WorldAPI.MOVEMENT_WALK)
	RomCache.clear(_gen1_directory())


## `CheckWarpsCollision`: a step blocked while standing on a warp still takes it
## when `ExtraWarpCheck` passes, which is what leaves a map through a warp at its
## own edge. Crystal has no such path.
func test_gen1_a_blocked_step_on_a_warp_takes_it() -> void:
	var world: Gen2WorldAPI = _gen1_world(1, Vector2i(1, 3))
	world.player_facing = Gen2WorldSprite.FACING_DOWN
	assert_true(world.blocked_step_warps(), "the mat sits on the map's own edge")
	world.player_facing = Gen2WorldSprite.FACING_UP
	assert_false(world.blocked_step_warps(), "`ExtraWarpCheck` fails facing the room")
	world.player_cell = Vector2i(1, 2)
	world.player_facing = Gen2WorldSprite.FACING_DOWN
	assert_false(world.blocked_step_warps(), "no warp on that cell")
	RomCache.clear(_gen1_directory())

	## The town's own door tile, which `IsPlayerStandingOnDoorTileOrWarpTile`
	## takes on a landed step and `ExtraWarpCheck` refuses facing the wall above.
	var town: Gen2WorldAPI = _gen1_world(0, Vector2i(1, 1))
	town.player_facing = Gen2WorldSprite.FACING_UP
	assert_true(town.warp_pending(), "a door tile needs no ExtraWarpCheck")
	assert_false(town.blocked_step_warps(), "the collision path asks that check alone")
	RomCache.clear(_gen1_directory())
	assert_false(_world(Vector2i(8, 6)).blocked_step_warps(), "Generation 2 never does")


## `CheckTilePassable` walks the tileset's own list, so a tile that is not on it
## walls the cell whatever a Generation 2 permission table would have said of it.
func test_gen1_walking_reads_the_tilesets_passable_list() -> void:
	var world: Gen2WorldAPI = _gen1_world(0, Vector2i(1, 1))
	assert_eq(world.collision_permission_at(Vector2i(1, 1)), Gen2WorldCollision.LAND_TILE)
	assert_eq(world.collision_permission_at(Vector2i(1, 0)), Gen2WorldCollision.WALL_TILE)
	assert_false(world.move(Vector2i.UP), "the wall row let the player through")
	assert_true(world.move(Vector2i.DOWN))
	RomCache.clear(_gen1_directory())


## `IsNextTileShoreOrWater`: $14 is water on a `WaterTilesets` row and the mat in
## front of Red's own door everywhere else.
func test_gen1_water_needs_a_water_tileset() -> void:
	var world: Gen2WorldAPI = _gen1_world(0, Vector2i(0, 4))
	assert_eq(world.collision_permission_at(Vector2i(3, 4)), Gen2WorldCollision.WATER_TILE)
	world = _gen1_world(1, Vector2i(1, 2))
	assert_eq(world.collision_permission_at(Vector2i(1, 3)), Gen2WorldCollision.LAND_TILE)
	RomCache.clear(_gen1_directory())


## `warp_event` stores its destination already counting from zero, and the way
## back out names `LAST_MAP` rather than a map of its own.
func test_gen1_warp_and_the_way_back_through_last_map() -> void:
	var world: Gen2WorldAPI = _gen1_world(0, Vector2i(1, 1))
	world.player_facing = Gen2WorldSprite.FACING_UP
	assert_true(bool(world.try_warp().get("ok", false)), "the door refused")
	assert_eq(world.map_id(), Vector2i(0, 1))
	assert_eq(world.player_cell, Vector2i(1, 3))
	assert_eq(world.gen1_last_map(), 0)
	world.player_facing = Gen2WorldSprite.FACING_DOWN
	assert_true(bool(world.try_warp().get("ok", false)), "the mat refused")
	assert_eq(world.map_id(), Vector2i(0, 0))
	assert_eq(world.player_cell, Vector2i(1, 1))
	RomCache.clear(_gen1_directory())


## `.goBackOutside` lands on the door tile, and `PlayerStepOutFromDoor`'s
## simulated DOWN walks the player off it on the first pass.
func test_gen1_a_warp_back_onto_a_door_steps_out_of_it() -> void:
	var world: Gen2WorldAPI = _gen1_world(0, Vector2i(1, 1))
	world.player_facing = Gen2WorldSprite.FACING_UP
	assert_true(bool(world.try_warp().get("ok", false)))
	assert_false(world.gen1_step_out_of_door(), "the house's mat is not a door tile")
	world.player_facing = Gen2WorldSprite.FACING_DOWN
	assert_true(bool(world.try_warp().get("ok", false)))
	assert_eq(world.player_cell, Vector2i(1, 1))
	assert_true(world.gen1_step_out_of_door())
	assert_true(world.gen1_player_movement_running())
	assert_eq(world.player_cell, Vector2i(1, 2))
	assert_false(world.gen1_step_out_of_door(), "spent once per warp")
	RomCache.clear(_gen1_directory())


## `.handleDirectionButtonPress`: a press away from `wPlayerLastStopDirection`
## turns without stepping and shows the old facing for one pass, the next press
## walks, and only a poll with nothing held arms the turn again.
func test_gen1_a_direction_change_turns_for_one_pass_before_it_walks() -> void:
	var world: Gen2WorldAPI = _gen1_world(3, Vector2i(2, 3))
	world.player_facing = Gen2WorldSprite.FACING_DOWN
	var turned: Dictionary = world.player_input_move(Vector2i.UP)
	assert_eq(StringName(turned["kind"]), &"turn")
	assert_eq(world.player_cell, Vector2i(2, 3))
	assert_eq(world.player_facing, Gen2WorldSprite.FACING_UP)
	assert_eq(world.player_drawn_facing(), Gen2WorldSprite.FACING_DOWN, "the old facing stands")
	assert_true(world.gen1_turned_this_pass())
	world.frame_number += Gen2WorldAPI.FRAMES_PER_OVERWORLD_PASS
	assert_eq(world.player_drawn_facing(), Gen2WorldSprite.FACING_UP)
	var walked: Dictionary = world.player_input_move(Vector2i.UP)
	assert_eq(StringName(walked["kind"]), &"move", "the held press walks the next poll")
	assert_eq(world.player_cell, Vector2i(2, 2))
	while world.player_step_in_progress():
		world.advance_player_step_pass()
	assert_eq(StringName(world.player_input_move(Vector2i.LEFT)["kind"]), &"move",
		"a bump-free walk arms no turn")
	world.note_standing_still()
	while world.player_step_in_progress():
		world.advance_player_step_pass()
	assert_eq(StringName(world.player_input_move(Vector2i.DOWN)["kind"]), &"turn")
	RomCache.clear(_gen1_directory())


## `AdvancePlayerSprite`'s first pass runs `LoadCurrentMapView` behind
## `UpdateSprites` and overruns VBlank by a frame as soon as that loop has a
## slot to run; an empty map keeps sixteen frames a step.
func test_gen1_a_step_start_runs_a_frame_over_when_an_object_is_on_the_map() -> void:
	var peopled: Gen2WorldAPI = _gen1_world(3, Vector2i(2, 3))
	assert_true(bool(peopled.move_result(Vector2i.UP).get("ok", false)))
	peopled.advance_player_step_pass()
	assert_eq(peopled.take_pass_overrun_frames(), 1)
	assert_eq(peopled.take_pass_overrun_frames(), 0, "read once")
	var empty: Gen2WorldAPI = _gen1_world(2, Vector2i(2, 2))
	assert_true(bool(empty.move_result(Vector2i.UP).get("ok", false)))
	empty.advance_player_step_pass()
	assert_eq(empty.take_pass_overrun_frames(), 0)
	RomCache.clear(_gen1_directory())


## `HandleLedges` reads the faced tile as well as the one stood on, and the hop
## covers two cells as `wSimulatedJoypadStatesIndex`'s 2 does.
## `HandleLedges` writes its two simulated presses and returns through
## `.collision`, so the poll that finds the ledge spends nothing but the sound,
## and the pass after it, reading the simulated DOWN, is the one that hops.
func test_gen1_ledge_hop_crosses_the_ledge_tile() -> void:
	var world: Gen2WorldAPI = _gen1_world(0, Vector2i(1, 3))
	var found: Dictionary = world.move_result(Vector2i.DOWN)
	assert_false(bool(found.get("ok", true)), "the finding pass moves nothing")
	assert_true(bool(found.get("ledge", false)), "and plays SFX_LEDGE")
	assert_false(bool(found.get("bump", true)))
	assert_eq(world.player_cell, Vector2i(1, 3))
	assert_eq(StringName(world.forced_movement().get("kind", &"")), &"ledge")
	var hop: Dictionary = world.advance_forced_movement()
	assert_eq(StringName(hop.get("kind", &"")), &"ledge_hop")
	assert_eq(world.player_cell, Vector2i(1, 5))
	assert_eq(StringName(world.forced_movement().get("kind", &"")), &"none")
	assert_eq(
		world.state.poison_step_count(), 0,
		"`.doneStepCounting` skips the counter under the hop's simulated presses"
	)
	RomCache.clear(_gen1_directory())


## `.battleOccurred`'s `AnyPartyAlive` over `wPartyCount` zero loops 256 times
## across WRAM and answers alive, so Yellow's Pikachu demo, fought before the
## player owns a Pokemon, blacks nobody out; a fainted party still does.
func test_gen1_an_empty_party_does_not_black_out_after_a_fight() -> void:
	var world: Gen2WorldAPI = _gen1_world(0, Vector2i(1, 2))
	var save := Gen2SaveData.new()
	assert_false(world.gen1_blackout_due(save, Gen2WorldBattleAdapter.OUTCOME_WON))
	assert_false(world.gen1_blackout_due(save, Gen2WorldBattleAdapter.OUTCOME_LOST))
	var fainted := Gen2SaveMon.new()
	fainted.species = 1
	fainted.hp = 0
	save.party = [fainted]
	assert_true(world.gen1_blackout_due(save, Gen2WorldBattleAdapter.OUTCOME_LOST))


## `EnterMap` writes `wNumberOfNoRandomBattleStepsLeft` only under the bit
## `EndOfBattle` sets, so a door costs no quiet steps, a fight's reload three,
## and a door taken inside those three starts them again.
func test_gen1_only_a_fight_arms_the_wild_encounter_cooldown() -> void:
	var world: Gen2WorldAPI = _gen1_world(0, Vector2i(1, 2))
	assert_eq(world.state.wild_encounter_cooldown(), 0, "opening a map arms nothing")
	world.player_cell = Vector2i(1, 1)
	world.player_facing = Gen2WorldSprite.FACING_DOWN
	assert_true(bool(world.try_warp().get("ok", false)))
	assert_eq(world.state.wild_encounter_cooldown(), 0, "and neither does a door")
	world.gen1_end_of_battle()
	assert_eq(world.state.wild_encounter_cooldown(), Gen1Layout.WILD_ENCOUNTER_COOLDOWN_STEPS)
	assert_true(world.state.consume_wild_encounter_cooldown())
	assert_true(bool(world.try_warp().get("ok", false)), "back out through LAST_MAP")
	assert_eq(
		world.state.wild_encounter_cooldown(), Gen1Layout.WILD_ENCOUNTER_COOLDOWN_STEPS,
		"a door under the bit re-arms the count"
	)
	world.state.set_wild_encounter_cooldown(0)
	assert_true(world.reload_current_map()["ok"])
	assert_eq(world.state.wild_encounter_cooldown(), Gen1Layout.WILD_ENCOUNTER_COOLDOWN_STEPS)
	RomCache.clear(_gen1_directory())


## `TryDoWildEncounter` counts the Repel down behind its door and edge tests
## and in front of the tile's rate, where `CountStep` spends nothing: a step on
## bare ground costs one, a step onto a door none, and the step it runs out on
## is `.lastRepelStep`.
func test_gen1_the_repel_is_spent_by_the_encounter_check() -> void:
	var world: Gen2WorldAPI = _gen1_world(0, Vector2i(1, 3))
	world.state.set_repel_steps(2)
	assert_true(world.count_step(), "the step is counted")
	assert_eq(world.state.repel_steps(), 2, "and `CountStep` spent no Repel step")
	assert_true(world.encounter_request(_seeded()).is_empty(), "bare ground rolls nothing here")
	assert_eq(world.state.repel_steps(), 1, "but the check spent one")
	world.player_cell = Vector2i(1, 1)
	assert_true(world.encounter_request(_seeded()).is_empty())
	assert_eq(world.state.repel_steps(), 1, "`IsPlayerStandingOnDoorTileOrWarpTile` returns first")
	world.player_cell = Vector2i(1, 3)
	assert_true(world.encounter_request(_seeded()).is_empty())
	assert_eq(world.state.repel_steps(), 0)
	assert_true(world.repel_expired(), "`.lastRepelStep`")
	RomCache.clear(_gen1_directory())


## `CheckForTilePairCollisions`: two passable FOREST tiles the player may not
## cross between, refused in either order.
func test_gen1_tile_pair_collision_blocks_a_step_between_two_passable_tiles() -> void:
	var world: Gen2WorldAPI = _gen1_world(2, Vector2i(1, 1))
	assert_eq(world.collision_permission_at(Vector2i(2, 1)), Gen2WorldCollision.LAND_TILE)
	assert_false(world.move(Vector2i.RIGHT), "the pair let the player across")
	world = _gen1_world(2, Vector2i(2, 1))
	assert_false(world.move(Vector2i.LEFT), "the pair let the player back")
	assert_true(world.move(Vector2i.UP))
	RomCache.clear(_gen1_directory())


## `CanWalkOntoTile`'s displacement counters: a Generation 1 wanderer climbs at
## most the eight cells its counter starts on, and the source's own commented
## bug stops it coming back down once it has climbed five.
func test_gen1_wanderer_climbs_eight_cells_and_never_comes_back_down() -> void:
	var world: Gen2WorldAPI = _gen1_world(3, Vector2i(2, 9))
	var walker: Gen2WorldObject = world.objects[0]
	var random := RandomNumberGenerator.new()
	random.seed = 20260905
	var highest: int = walker.cell.y
	for _frame: int in 20000:
		world.player_cell = Vector2i(2, walker.cell.y)
		world.advance_object_steps_pass(random)
		highest = mini(highest, walker.cell.y)
		if highest <= walker.initial_cell.y - 5:
			assert_true(walker.cell.y <= walker.initial_cell.y - 5, "it walked back down")
	assert_eq(highest, walker.initial_cell.y - 8, "it stopped short of its counter")
	assert_eq(walker.cell.y, walker.initial_cell.y - 8, "it left the top of its band")
	RomCache.clear(_gen1_directory())


## `CanWalkOntoTile` tests `YPIXELS + 4 + d < $80` with a one-pixel delta, so
## a wanderer on the window's last row steps only up; `CheckSpriteAvailability`
## returns before any wait or turn for one outside the window. Measured on the
## cartridge.
func test_gen1_a_wanderer_on_the_last_row_steps_up_and_one_off_the_screen_freezes() -> void:
	var world: Gen2WorldAPI = _gen1_world(3, Vector2i(2, 5))
	var walker: Gen2WorldObject = world.objects[0]
	walker.movement = Gen2WorldObject.MOVEMENT_WANDER
	walker.restore_default_movement()
	var random := RandomNumberGenerator.new()
	random.seed = 20260921
	var climbed: int = 0
	for _frame: int in 4000:
		world.player_cell = Vector2i(2, walker.cell.y - Gen2WorldAPI.OBJECT_SCREEN_MAX.y)
		var before: Vector2i = walker.cell
		world.advance_object_steps_pass(random)
		assert_true(walker.cell.y <= before.y, "it stepped down off the last row")
		assert_eq(walker.cell.x, before.x, "it stepped along the last row")
		climbed += before.y - walker.cell.y
	assert_true(climbed > 0, "it never stepped up from the last row")
	world.player_cell = Vector2i(2, walker.cell.y - Gen2WorldAPI.OBJECT_SCREEN_MAX.y - 2)
	var cell: Vector2i = walker.cell
	var facing: int = walker.facing
	for _frame: int in 300:
		assert_false(world.advance_object_steps_pass(random), "an unseen sprite changed")
	assert_eq(walker.cell, cell)
	assert_eq(walker.facing, facing)
	RomCache.clear(_gen1_directory())


## `UpdateNPCSprite` returns on `wWalkCounter` in front of a ready sprite's
## decision, and the pass that starts the player's step runs `UpdateSprites`
## before the counter is written. Measured: five of five step starts on the
## cartridge fell on the pass the player's own step began.
func test_gen1_a_ready_object_decides_on_a_standing_pass_or_a_steps_first() -> void:
	var world: Gen2WorldAPI = _gen1_world(3, Vector2i(2, 8))
	var walker: Gen2WorldObject = world.objects[0]
	var random := RandomNumberGenerator.new()
	random.seed = 7
	walker.start_idle(0)
	assert_true(bool(world.move_result(Vector2i.DOWN).get("ok", false)))
	world.frame_number += 1
	world.advance_player_step_pass()
	assert_true(world.advance_object_steps_pass(random), "the step's first pass decides")
	while walker.is_stepping():
		walker.tick_step()
	walker.start_idle(0)
	while world.player_step_in_progress():
		world.frame_number += 1
		world.advance_player_step_pass()
		assert_false(world.advance_object_steps_pass(random), "a pass mid-step decided")
	world.frame_number += 1
	assert_true(world.advance_object_steps_pass(random), "the standing pass after decides")
	RomCache.clear(_gen1_directory())


## `IsSpriteInFrontOfPlayer` sets BIT_FACE_PLAYER, so a talked-to sprite turns
## to the player and keeps its own wait; a STAY sprite on `$D1` writes UP back
## through `TryWalking` once that wait runs out. Measured on the cartridge.
func test_gen1_a_talked_to_sprite_faces_the_player_until_its_own_wait_ends() -> void:
	var world: Gen2WorldAPI = _gen1_world(3, Vector2i(1, 10))
	var walker: Gen2WorldObject = world.objects[0]
	walker.movement = Gen2WorldObject.MOVEMENT_FIXED_UP
	walker.restore_default_movement()
	walker.start_idle(5)
	world.player_facing = Gen2WorldSprite.FACING_UP
	## The fixture's row has no text behind it; the turn is the talk's own.
	world.interact()
	assert_eq(walker.facing, Gen2WorldSprite.FACING_DOWN)
	assert_eq(walker.idle_passes_remaining, 5, "the talk rewrote the sprite's own wait")
	world.run_event_queue(true)
	var random := RandomNumberGenerator.new()
	random.seed = 3
	var passes: int = 0
	while walker.facing == Gen2WorldSprite.FACING_DOWN and passes < 300:
		world.frame_number += Gen2WorldAPI.FRAMES_PER_OVERWORLD_PASS
		world.advance_object_steps_pass(random)
		passes += 1
	assert_eq(walker.facing, Gen2WorldSprite.FACING_UP, "it never turned back")
	assert_eq(passes, 6, "it turned back on the pass after its wait")
	RomCache.clear(_gen1_directory())


## `DisplayTextIDInit`'s `.spriteStandStillLoop`: `and $fc` on every visible
## image index, and nothing on the counter `UpdateSpriteImage` rebuilds it from.
func test_gen1_a_text_box_draws_a_sprite_mid_step_standing() -> void:
	var world: Gen2WorldAPI = _gen1_world(3, Vector2i(0, 1))
	var walker: Gen2WorldObject = world.objects[0]
	walker.cell = Vector2i(1, 3)
	walker.start_step(Vector2i.UP, 16)
	for _frame: int in 5:
		walker.tick_step()
	assert_eq(walker.frame, 1, "five frames in is the first walking frame")
	world.player_facing = Gen2WorldSprite.FACING_UP
	var said: Array = world.interact()
	assert_eq(String((said[0] as Dictionary)["event"]["text"]), "A sign.")
	assert_eq(walker.frame, 0, "the box left the walking frame up")
	assert_eq(walker.step_frame, 5, "the box touched the counter")
	world.run_event_queue(true)
	walker.tick_step()
	assert_eq(walker.frame, 1, "the step did not walk on from its own counter")
	## `UpdateSprites` runs from `OverworldLoop` alone, so `RedrawMapView`'s
	## `DelayFrame`s hold every sprite still; a movement wait is the loop's own.
	world.set("_gen1_steps", [Gen1MapScripts._gen1_redraw_step()])
	assert_true(world.script_stops_the_map(), "a routine's own wait let the map run")
	world.set("_gen1_steps", [{"type": &"wait", "values": {
		"type": &"wait", "wait": Gen2WorldScriptRunner.WAIT_MOVEMENT,
	}}])
	assert_false(world.script_stops_the_map(), "a movement wait stopped the map")
	world.set("_gen1_steps", [])
	RomCache.clear(_gen1_directory())


func test_gen1_script_branches_read_pending_flags_and_scratch_in_each_choice() -> void:
	var world: Gen2WorldAPI = _gen1_world(0, Vector2i(1, 2))
	var source: int = 0xCC55
	var chosen: Array = [
		{"op": "scratch", "address": source, "value": 5},
		{"op": "flag", "flag": 680, "index_source": source, "index_offset": 254, "set": true},
		{"op": "branch", "flag": 683, "then": [{"op": "text", "text": "OPEN"}], "else": []},
		{"op": "flag_test", "snapshot": 0, "flag": 683},
		{"op": "flag_range", "first": 683, "count": 1, "set": false},
		{"op": "branch", "snapshot": 0, "then": [{"op": "text", "text": "WAS OPEN"}], "else": []},
		{"op": "branch", "flag": 683, "then": [], "else": [{"op": "text", "text": "CLOSED"}]},
	]
	var steps: Array = Gen1ScriptNodes._gen1_script_steps(world, {"script": [
		{"op": "text", "text": "QUESTION"},
		{"op": "choice", "yes": chosen, "no": [
			{"op": "branch", "flag": 683, "then": [], "else": [{"op": "text", "text": "NO"}]},
		]},
	]})
	assert_false(steps.is_empty())
	if not steps.is_empty():
		assert_eq((steps[0]["yes"] as Array).filter(func(row: Dictionary) -> bool:
			return row["type"] == &"text").map(func(row: Dictionary) -> String:
			return row["text"]), ["OPEN", "WAS OPEN", "CLOSED"])
		assert_eq(steps[0]["no"], [{"type": &"text", "text": "NO"}])
	assert_false(world.state.is_event_flag_active(683), "planning a choice writes no save flags")
	RomCache.clear(_gen1_directory())


## The catalog over the Generation 1 fixture: a give and a `wPlayerStarter`
## store in one row are a starter, an object with an item is an item ball, a
## mart row is a shop, and a patch reaches the request the NODE makes.
func test_gen1_a_catalogued_site_hands_over_what_a_mod_patched() -> void:
	_write_gen1_cache()
	var maps: Array = RomCache.read_json(RomCache.world_maps_path(_gen1_directory()))
	var town: Dictionary = maps[0]
	## `OaksLabMonChoiceMenu`'s shape: the store, then `AddPartyMon`, both at
	## addresses in bank 7.
	town["texts"] = [
		{"command": 8, "text": "", "script": [
			{"op": "set_starter", "who": "player", "value": 176, "at": 7 * 0x4000 + 0x11C7},
			{"op": "give_pokemon", "species": 4, "level": 5, "at": 7 * 0x4000 + 0x120D},
			{"op": "wild_battle", "species": 143, "level": 30, "at": 22 * 0x4000 + 0x1636},
		]},
		{"command": Gen1Layout.TEXT_SCRIPT_MART, "text": "", "items": [4, 20]},
	]
	(town["events"] as Dictionary)["objects"] = [
		{"sprite": 1, "x": 1, "y": 2, "text": 1, "movement": 0, "item": 0x1D, "toggle_index": 3},
	]
	RomCache.write_json(RomCache.world_maps_path(_gen1_directory()), maps)
	## Dex numbers to internal indices, the way `PokedexOrder` maps them.
	var species: Array = []
	for number: int in 151:
		species.append({"number": number + 1, "name": "MON%d" % (number + 1), "index": {
			1: 153, 4: 176, 7: 177, 25: 84, 143: 132,
		}.get(number + 1, number + 1)})
	RomCache.write_json(RomCache.species_path(_gen1_directory()), species)
	var stocked: Array = []
	for number: int in 0x1D:
		stocked.append({"number": number + 1, "name": "ITEM%d" % (number + 1), "price": 100, "pocket": 1})
	RomCache.write_json(RomCache.items_path(_gen1_directory()), stocked)
	var overlay := Gen2ContentOverlay.new()
	var data: GameData = GameData.open_directory(_gen1_directory())
	data.set_content_overlay(overlay)
	var catalog: Gen2WorldCatalog = data.catalog()
	var starters: Array = catalog.rows(Gen2WorldCatalog.KIND_STARTER)
	assert_eq(starters.size(), 1, JSON.stringify(starters))
	assert_eq(int(starters[0]["id"]), Gen2WorldCatalog.pack_id(Gen2WorldCatalog.KIND_STARTER, 7, 0x520D))
	assert_eq(int(starters[0]["starter_address"]), 0x51C7)
	assert_eq(catalog.possible_starters(), [4] as Array[int])
	assert_eq(catalog.rows(Gen2WorldCatalog.KIND_STATIC).size(), 1)
	var items: Array = catalog.rows(Gen2WorldCatalog.KIND_ITEM)
	assert_eq(items.size(), 1, JSON.stringify(items))
	assert_eq(int(items[0]["id"]), Gen2WorldCatalog.pack_event_id(
		Gen2WorldCatalog.KIND_ITEM, Gen2WorldCatalog.GEN1_SOURCE_OBJECT, 0, 0
	))
	var shops: Array = catalog.rows(Gen2WorldCatalog.KIND_SHOP)
	assert_eq(shops.size(), 1)
	assert_eq((shops[0]["items"] as Array).size(), 2)

	overlay.patch(Gen2ContentOverlay.KIND_CHECK, &"mod", int(starters[0]["id"]), {"species": 7})
	overlay.patch(Gen2ContentOverlay.KIND_CHECK, &"mod", int(items[0]["id"]), {"item": 1})
	overlay.patch(Gen2ContentOverlay.KIND_CHECK, &"mod", int(shops[0]["id"]), {
		"items": [{"item": 3, "price": 1}],
	})
	overlay.patch(
		Gen2ContentOverlay.KIND_CHECK, &"mod",
		int(catalog.rows(Gen2WorldCatalog.KIND_STATIC)[0]["id"]), {"species": 25, "level": 3}
	)
	var world: Gen2WorldAPI = Gen2WorldAPI.open(data, 0, 0, Vector2i(1, 2), Gen2WorldState.new())
	var steps: Array = Gen1ScriptNodes._gen1_script_steps(world, world.current_map.texts[0])
	assert_eq(steps.size(), 3, JSON.stringify(steps))
	assert_eq(int(steps[0]["value"]), 177, "the store follows the patched species' own index")
	assert_eq(int(steps[1]["values"]["values"]["pokemon"]), 7, "the give hands over the patch")
	assert_eq(int(steps[2]["values"]["values"]["pokemon"]), 25)
	assert_eq(int(steps[2]["values"]["values"]["level"]), 3)
	var shelf: Array = Gen1FacilityScripts._gen1_mart_steps(world, world.current_map.texts[1], 2)
	assert_eq(shelf[0]["values"]["values"]["items"], [{"item": 3, "price": 1}])
	var picked: Array = []
	var run: Dictionary = Gen1ScriptNodes._gen1_run(world, world.current_map.events["objects"][0])
	run["object"]["object_index"] = 0
	assert_true(Gen1ScriptNodes._gen1_pick_up_item(world, {}, picked, run))
	assert_eq(picked[0]["items"], {1: 1}, "the ball holds the patched item")

	## The Old and Good Rod are two fishing groups above the Super Rod's.
	assert_eq(
		data.world_fishing_group(GameData.GEN1_OLD_ROD_GROUP)["slots"],
		Gen1Layout.rod_slots(Gen2WorldEncounter.METHOD_OLD_ROD)
	)
	overlay.patch(Gen2ContentOverlay.KIND_FISHING, &"mod", GameData.GEN1_GOOD_ROD_GROUP, {
		"slots": [{"level": 20, "species": 130}],
	})
	assert_eq(data.world_fishing_group(GameData.GEN1_GOOD_ROD_GROUP)["slots"], [{"level": 20, "species": 130}])
	var cast: Dictionary = world._gen1_fishing_context(Gen2WorldEncounter.METHOD_GOOD_ROD, Vector2i(1, 1))
	assert_eq(cast["record"]["slots"], [{"level": 20, "species": 130}])
	assert_eq(Gen2WorldProgression.start_map(data), Vector2i(0, 0))
	RomCache.clear(_gen1_directory())


## `OverworldLoop` reads `wCurOpponent` after the script has returned, so a
## flag the row sets behind the store is set before the fight opens, and the
## `wBattleType` byte rides the request read across onto Crystal's numbering.
func test_gen1_a_rows_battle_stands_behind_the_rest_of_the_row() -> void:
	var world: Gen2WorldAPI = _gen1_world(0, Vector2i(1, 2))
	world._gen1_steps = Gen1ScriptNodes._gen1_script_steps(world, {"script": [
		{"op": "wild_battle", "species": 19, "level": 5,
			"battle_type": Gen1Layout.BATTLE_TYPE_OLD_MAN},
		{"op": "flag", "flag": 47, "set": true},
	]})
	var results: Array = Gen1MapScripts._gen1_result(world)
	assert_true(world.state.is_event_flag_active(47), "the flag behind the store is set first")
	var request: Dictionary = world.pending_runtime_request()
	assert_eq(StringName(request.get("kind", &"")), &"battle_requested")
	var values: Dictionary = request.get("values", {})
	assert_eq(int(values.get("battle_type", -1)), Gen2Battle.BATTLETYPE_TUTORIAL)
	assert_true(bool(values.get("tutorial", false)))
	assert_eq(int(values.get("gen1_battle_type", -1)), Gen1Layout.BATTLE_TYPE_OLD_MAN)
	assert_true(world.gen1_tutorial_ball_lands())
	assert_eq(StringName((results[0] as Dictionary).get("status", &"")), &"waiting")
	RomCache.clear(_gen1_directory())


class WildSubstitute:
	var answer: Dictionary = {}
	var asked: Dictionary = {}

	func substitute_wild(context: Dictionary) -> Dictionary:
		asked = context
		return answer


class RoamChance:
	var chance: int = 0

	func _init(value: int) -> void:
		chance = value

	var asked: int = 0

	func roam_encounter_chance(_context: Dictionary) -> int:
		asked += 1
		return chance


func test_visible_unown_tables_wait_for_a_puzzle_on_both_profiles() -> void:
	for game: String in ["crystal", "gold"]:
		_write_cache(game)
		var rows: Dictionary = RomCache.read_json(RomCache.world_encounters_path(_directory))
		for row: Dictionary in rows["grass"].values():
			for slots: Array in row.get("slots", []):
				for slot: Dictionary in slots:
					slot["species"] = Gen2Layout.UNOWN_SPECIES
		RomCache.write_json(RomCache.world_encounters_path(_directory), rows)
		var world: Gen2WorldAPI = _world()
		assert_eq(world.active_encounter_tables()[&"grass"]["slots"], [])
		var key: Array = world.encounter_tables_key()
		world.state.set_engine_flag(Gen2WorldState.engine_flag(
			Gen2WorldState.ENGINE_UNLOCKED_UNOWNS_FIRST, game == "crystal"
		), true)
		assert_ne(world.encounter_tables_key(), key)
		assert_false(world.active_encounter_tables()[&"grass"]["slots"].is_empty())


func test_gold_gs_ball_delivery_kurt_wait_and_shrine_are_saved_once() -> void:
	_write_cache("gold")
	var world: Gen2WorldAPI = _world()
	assert_eq(world.state.gs_ball_stage, Gen2WorldState.GS_BALL_DISABLED)
	world.current_map.group = 11
	world.current_map.number = 9
	world.player_cell = Vector2i(3, 7)
	assert_eq(world.dispatch_script_events(), [])
	assert_eq(world.offer_gs_ball(), &"")
	var delivery: Array = world.dispatch_script_events()
	assert_eq(delivery[0]["status"], &"waiting")
	world.run_event_queue(true)
	assert_eq(world.state.gs_ball_stage, Gen2WorldState.GS_BALL_HELD)
	assert_eq(world.state.items().get(Gen2WorldState.GS_BALL_ITEM, 0), 1)
	assert_eq(world.data.item_name(Gen2WorldState.GS_BALL_ITEM), "GS BALL")
	world.offer_gs_ball()
	assert_eq(world.state.gs_ball_stage, Gen2WorldState.GS_BALL_HELD)
	world.current_map.group = 8
	world.current_map.number = 4
	world.player_cell = Vector2i(3, 4)
	world.player_facing = Gen2WorldSprite.FACING_UP
	var kurt: Gen2WorldObject = world.objects[0]
	kurt.cell = Vector2i(3, 3)
	kurt.active = true
	world.interact()
	world.run_event_queue(true)
	assert_eq(world.state.gs_ball_stage, Gen2WorldState.GS_BALL_CHECKING)
	assert_eq(world.state.items().get(Gen2WorldState.GS_BALL_ITEM, 0), 0)
	world.state = Gen2WorldState.from_dict(world.state.to_dict())
	world.interact()
	world.run_event_queue(true)
	assert_eq(world.state.gs_ball_stage, Gen2WorldState.GS_BALL_CHECKING)
	world.state.reset_daily_flags(false)
	world.interact()
	world.run_event_queue(true)
	assert_eq(world.state.gs_ball_stage, Gen2WorldState.GS_BALL_READY)
	assert_eq(world.state.items().get(Gen2WorldState.GS_BALL_ITEM, 0), 1)
	world.current_map.group = 3
	world.current_map.number = 44
	world.player_cell = Vector2i(8, 23)
	world.interact()
	world.run_event_queue(true)
	world.choose_script_input(1)
	assert_eq(world.state.gs_ball_stage, Gen2WorldState.GS_BALL_READY)
	world.interact()
	world.run_event_queue(true)
	world.choose_script_input(0)
	var request: Dictionary = world.pending_runtime_request()
	assert_eq(request["kind"], &"battle_requested")
	assert_eq(request["values"]["pokemon"], 251)
	assert_eq(request["values"]["level"], 30)
	assert_eq(world.state.gs_ball_stage, Gen2WorldState.GS_BALL_FINISHED)
	assert_eq(world.state.items().get(Gen2WorldState.GS_BALL_ITEM, 0), 0)
	world.complete_runtime_request({"ok": true, "outcome": &"won"})
	world.offer_gs_ball()
	assert_eq(world.state.gs_ball_stage, Gen2WorldState.GS_BALL_FINISHED)
	assert_false(world.script_busy())


func test_gen1_an_escort_hides_its_original_object_after_a_map_change() -> void:
	var world: Gen2WorldAPI = _gen1_world(3, Vector2i(1, 8))
	(world.objects[0] as Gen2WorldObject).toggle_index = 7
	Gen1MapScripts._gen1_start_movement_script(world, Gen1Layout.MOVEMENT_SCRIPT_PALLET, 0)
	(world.objects[0] as Gen2WorldObject).toggle_index = 9
	world._gen1_movement_script["function"] = 4
	world.advance_gen1_movement_script()
	assert_true(world.state.is_object_toggled(7))
	assert_false(world.state.is_object_toggled(9))
	assert_false(world.gen1_movement_script_running())
