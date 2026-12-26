extends Gen4FieldTest

const GIVER := Vector2i(6, 5)
const GAP := Vector2i(6, 7) # The one square open in the wall across the room.
const FAR := [0, ROOM, 2, 9]
const NEAR := [0, ROOM, 2, 2]
const WATER: int = 0x10
const POTION: int = 17
const BALL: int = 4
const TICKET: int = 455
const GONE: int = 301
const COUNT: int = 0x4050
const BURIED: int = 3
const SOUTH: int = 13 # `MOVEMENT_ACTION_WALK_NORMAL_SOUTH`, then its squares.


class World:
	extends Cartridge # Whose games start in a second yard, a door away from the room.

	var home: int = 415

	func map_count() -> int:
		return home + 1

	func world_map_header(group: int, number: int) -> Dictionary:
		return super(group, YARD if number == home else number)


func _world(scripts: Array, objects: Array = [], marks: Dictionary = {}, triggers: Array = []) -> World:
	var from: Cartridge = cartridge(&"platinum", scripts, objects, triggers, marks)
	var out := World.new()
	out.id = from.id
	out.generation = from.generation
	out.members = from.members
	out.members[&"land_data"][1] = land({Vector2i(3, 3): Gen4FieldTiles.DOOR})
	out.members[&"table/tile_flags"][0][WATER] = Gen4FieldTiles.FLAG_SURFABLE
	while (out.members[&"scr_seq"] as Array).size() <= Gen4Script.of(&"platinum").located(Gen4Field.NEW_GAME, {})[0]:
		(out.members[&"scr_seq"] as Array).append(written(&"platinum", [[["end"]]]))
	out.set_content_overlay(Gen2ContentOverlay.new())
	return out


func _scan(data: World) -> Gen4WorldCatalog:
	data._catalog = Gen2WorldCatalog.build(data)
	return data._catalog


func _give(item: int, quantity: int = 1) -> Array:
	return [["set_var_from_value", 0x8004, item], ["set_var_from_value", 0x8005, quantity], ["add_item", 0x8004, 0x8005, RESULT]]


func _wall(but: Dictionary = {}) -> Dictionary: # Across the room, but for some squares.
	var out: Dictionary = {}
	for x: int in range(1, 12):
		out[Vector2i(x, GAP.y)] = WALL
	out.merge(but, true)
	return out


func _hidden_by(flag: int, row: Array) -> Array:
	row[4] = flag
	return row


func _reaches(data: World, moves: Dictionary = {}, open: Dictionary = {}) -> bool: # From one side of the room's wall to the other.
	var walk: Gen2WorldReachability = Gen2WorldReachability.build(data, data._catalog.story())
	var built: Dictionary = walk.graph(moves)
	var reached := PackedByteArray()
	reached.resize(int(built["count"]))
	Gen2WorldReachability.spread(built, reached, Array(walk.place_nodes(built, NEAR)), open)
	return Array(walk.place_nodes(built, FAR)).any(func(node: int) -> bool: return reached[node] != 0)


func test_a_gift_is_a_site_with_what_every_path_to_it_asks_for() -> void:
	var data: World = _world([[["check_flag", FLAG], ["go_to_if", 1, "out"], ["check_item", TICKET, 1, RESULT], ["compare_var_to_value", RESULT, 0], ["go_to_if", 1, "out"]]
		+ _give(POTION, 3) + [["set_flag", FLAG], ["out:"], ["end"]]], [person(CLERK, GIVER, 1)])
	var rows: Array = _scan(data).rows(Gen2WorldCatalog.KIND_ITEM)
	assert_eq(rows.size(), 1)
	assert_eq([rows[0]["item"], rows[0]["quantity"], rows[0]["map"], rows[0]["cell"]], [POTION, 3, Vector2i(0, ROOM), GIVER])
	assert_eq(rows[0]["requires"], [{"event": FLAG, "clear": true}, {"item": TICKET}])


func test_a_patched_site_changes_what_the_field_gives() -> void:
	var data: World = _world([_give(POTION, 3) + [["end"]]], [person(CLERK, GIVER, 1)])
	data.members[&"zone_event"][ROOM] = events([person(CLERK, GIVER, 1)], [[DOOR.x, DOOR.y, YARD, 0, 0, 0]], [], [[Gen4WorldCatalog.HIDDEN_ITEMS + BURIED, Gen4Events.SignKind.HIDDEN_ITEM, 2, 0, 2, 0, 0, 0, 0, 0]])
	data.members[&"table/hidden_items"] = [bytes_of([POTION, 1, 0, BURIED])]
	var by_hidden: Dictionary = {}
	for row: Dictionary in _scan(data).rows(Gen2WorldCatalog.KIND_ITEM):
		by_hidden[row.get("hidden", false)] = row
	assert_eq([by_hidden[true]["item"], by_hidden[true]["cell"]], [POTION, Vector2i(2, 2)])
	for hidden: bool in by_hidden:
		assert_true(data._overlay.patch(Gen2ContentOverlay.KIND_CHECK, &"probe", int(by_hidden[hidden]["id"]), {"item": BALL, "quantity": 5})["ok"])
	var on: Gen4Field = field(data)
	on.run_script(1, null)
	run(on)
	assert_eq(on.state.item_counts(), {BALL: 5})
	assert_eq(on.scripts.hidden_item(Gen4WorldCatalog.HIDDEN_ITEMS + BURIED), Vector3i(BALL, 5, 0))


func test_one_gift_that_two_scripts_hold_is_one_site() -> void:
	var gift: Array = [["check_flag", FLAG], ["go_to_if", 1, "%s"]] + _give(TICKET) + [["set_flag", FLAG], ["%s:"], ["end"]]
	var scripts: Array = ["one", "two"].map(func(label: String) -> Array: return gift.map(func(row: Array) -> Array: return row.map(func(word: Variant) -> Variant: return word % label if word is String and word.contains("%s") else word)))
	var data: World = _world(scripts, [person(1, GIVER, 1), person(2, Vector2i(8, 5), 2)])
	var rows: Array = _scan(data).rows(Gen2WorldCatalog.KIND_ITEM)
	assert_eq([rows.size(), rows[0]["requires"], rows[0].has("cell")], [1, [{"event": FLAG, "clear": true}], false])
	data._overlay.patch(Gen2ContentOverlay.KIND_CHECK, &"probe", int(rows[0]["id"]), {"item": BALL})
	for script: int in [1, 2]:
		var on: Gen4Field = field(data)
		on.run_script(script, null)
		run(on)
		assert_eq(on.state.item_counts(), {BALL: 1})


func test_what_is_paid_for_is_no_gift() -> void:
	var data: World = _world([[["remove_money", 500]] + _give(POTION) + [["end"]]], [person(CLERK, GIVER, 1)])
	assert_eq(_scan(data).rows(Gen2WorldCatalog.KIND_ITEM), [])


func test_someone_in_the_way_leaves_by_their_flag_or_on_foot_or_never() -> void:
	var leave: Array = [["check_item", TICKET, 1, RESULT], ["compare_var_to_value", RESULT, 0], ["go_to_if", 1, "out"], ["remove_object", 1], ["out:"], ["end"]]
	var data: World = _world([leave], [_hidden_by(GONE, person(1, GAP, 1))], _wall({GAP: 0}))
	assert_eq(_scan(data).story().gates, [{"map": [0, ROOM], "cells": [[GAP.x, GAP.y]], "closing": [["!e:%d" % GONE]]}])
	assert_has(data._catalog.story().setters, {"sets": ["e:%d" % GONE], "requires": ["!e:%d" % GONE, "i:%d" % TICKET], "at": [[0, ROOM, GAP.x, GAP.y]]})
	assert_eq([_reaches(data), _reaches(data, {}, {0: true})], [false, true])
	leave[3] = ["apply_movement", 1, "away"]
	data = _world([leave + [["away:"], ["steps", SOUTH, 2]]], [person(1, GAP, 1)], _wall({GAP: 0}))
	assert_eq((_scan(data).story().gates[0]["closing"] as Array).size(), 1)
	assert_eq([_reaches(data), _reaches(data, {}, {0: true})], [false, true])
	data = _world([[["end"]]], [_hidden_by(GONE, person(1, GAP, 1))], _wall({GAP: 0}))
	assert_eq(_scan(data).story().gates, [], "No script hides them.")


func test_water_asks_for_surf_however_often_one_looks() -> void:
	var data: World = _world([[["end"]]], [], _wall({GAP: WATER}))
	_scan(data)
	var surf: Dictionary = {Gen4FieldMoves.Id.SURF: true}
	assert_eq([{}, surf, {}, surf].map(func(moves: Dictionary) -> bool: return _reaches(data, moves)), [false, true, false, true])


func test_whom_every_arrival_hides_is_away_until_their_time() -> void:
	var data: World = _world([[["set_flag", GONE], ["compare_var_to_value", COUNT, 4], ["go_to_if", 5, "out"], ["clear_flag", GONE], ["out:"], ["end"]]])
	data.members[&"scr_seq"][0] = PackedByteArray([Gen4Events.Init.TRANSITION, 1, 0, 0, 0, 0])
	assert_eq(_scan(data).story().initial, ["e:%d" % GONE])


func test_a_var_that_three_places_raise_is_as_high_as_those_done_with() -> void:
	var data: World = _world([[["add_var", COUNT, 1], ["end"]]], [2, 4, 6].map(func(x: int) -> Array: return person(x, Vector2i(x, 5), 1)))
	var all: Array = _scan(data).story().setters.filter(func(setter: Dictionary) -> bool: return setter["sets"] == ["v:%d=3" % COUNT])
	assert_eq([all.size(), (all[0]["requires"] as Array).size()], [1, 3])
	assert_false(data._catalog.story().setters.any(func(setter: Dictionary) -> bool: return (setter["sets"] as Array).has("v:%d=*" % COUNT)))
