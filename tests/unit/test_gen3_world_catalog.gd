extends GutTest

const HERE := Vector2i(0, 0)
const BALL: int = 0x100 # A script's offset.
const GUARD: int = 0x200
const GIFT: int = 0x300
const COORD: int = 0x600
const NEW_GAME: int = 0x800
const TAKEN: int = 0x500 # An event flag.
const GONE: int = 0x501
const TICKET: int = 260
const DOOR: int = 0x69 # `MB_ANIMATED_DOOR`.
const WATER: int = 0x10 # `MB_POND_WATER`.
const SIDE: int = Gen3FieldFixture.SIDE


func _write(data: Gen3FieldFixture, at: int, commands: Array) -> void: # Sixteen bytes a command, whatever it is.
	for command: Array in commands:
		data._world_scripts["instructions"][str(at)] = {"command": command[0], "operands": command[1], "next_offset": at + 16, "fallthrough": command[0] != "end"}
		at += 16


func _cartridge(game: StringName = RomRegistry.EMERALD) -> Gen3FieldFixture:
	var data: Gen3FieldFixture = Gen3FieldFixture.cartridge_with_maps(game)
	for key: String in data._world_headers:
		data._world_headers[key].merge({"group": int(key.get_slice(":", 0)), "number": int(key.get_slice(":", 1)), "connections": [], "map_scripts": []})
		data._world_headers[key]["events"].merge({"coords": [], "backgrounds": []})
		data._world_headers[key]["events"]["warps"] = []
	data._world_scripts["native"] = {"new_game": NEW_GAME}
	data._world_scripts["surfable_behaviors"] = [WATER]
	_write(data, NEW_GAME, [["end", []]])
	data.set_content_overlay(Gen2ContentOverlay.new())
	return data


func _object(id: int, cell: Vector2i, script: int, flag: int = 0) -> Dictionary:
	return {"local_id": id, "x": cell.x, "y": cell.y, "script_offset": script, "flag": flag, "movement_type": 1, "graphics_id": 1}


func _obtain(item: int, quantity: int = 1) -> Array:
	return [["setvar", [Gen3ScriptHost.VAR_0X8000, item]], ["setvar", [Gen3ScriptHost.VAR_0X8001, quantity]], ["callstd", [Gen3WorldCatalog.STD_OBTAIN]]]


func _pointer(at: int) -> int:
	return 0x08000000 + at


func _scan(data: GameData) -> Gen3WorldCatalog:
	data._catalog = Gen2WorldCatalog.build(data)
	return data._catalog


func test_a_gift_is_a_site_with_what_every_path_to_it_asks_for() -> void:
	var data: Gen3FieldFixture = _cartridge()
	data._world_headers["0:0"]["events"]["objects"] = [_object(1, Vector2i(5, 5), GIFT)]
	_write(data, GIFT, [["checkflag", [TAKEN]], ["goto_if", [1, _pointer(GIFT + 0x100)]], ["checkitem", [TICKET, 1]], ["compare_var_to_value", [Gen3ScriptFlow.RESULT, 0]], ["goto_if", [1, _pointer(GIFT + 0x100)]]]
		+ _obtain(Gen3MenuFixture.POTION, 3) + [["setflag", [TAKEN]], ["end", []]])
	_write(data, GIFT + 0x100, [["end", []]])
	var rows: Array = _scan(data).rows(Gen2WorldCatalog.KIND_ITEM)
	assert_eq(rows.size(), 1)
	assert_eq([rows[0]["item"], rows[0]["quantity"], rows[0]["map"], rows[0]["cell"]], [Gen3MenuFixture.POTION, 3, HERE, Vector2i(5, 5)])
	assert_eq(rows[0]["requires"], [{"event": TAKEN, "clear": true}, {"item": TICKET}])


func test_a_patched_site_changes_every_operand_that_spells_it_and_no_other() -> void:
	var data: Gen3FieldFixture = _cartridge()
	data._world_headers["0:0"]["events"]["objects"] = [_object(1, Vector2i(5, 5), GIFT), _object(2, Vector2i(6, 5), GIFT + 0x200)]
	_write(data, GIFT, _obtain(Gen3MenuFixture.POTION, 3) + [["end", []]])
	_write(data, GIFT + 0x200, _obtain(Gen3MenuFixture.POTION) + [["end", []]])
	var id: int = Gen3WorldCatalog.site_id(Gen2WorldCatalog.KIND_ITEM, GIFT)
	_scan(data)
	assert_true(data._overlay.patch(Gen2ContentOverlay.KIND_CHECK, &"probe", id, {"item": Gen3MenuFixture.BALL, "quantity": 5})["ok"])
	var read: Callable = func(at: int) -> int: return int(data.world_script_instruction(at)["operands"][1])
	assert_eq([read.call(GIFT), read.call(GIFT + 16)], [Gen3MenuFixture.BALL, 5])
	assert_eq([read.call(GIFT + 0x200), read.call(GIFT + 0x210)], [Gen3MenuFixture.POTION, 1])


func test_what_stands_in_the_way_opens_with_the_flag_that_hides_it() -> void:
	var data: Gen3FieldFixture = _cartridge()
	var blocks: Dictionary = {}
	for x: int in SIDE:
		blocks[Vector2i(x, 4)] = 0x3400 # A wall across the map but for one cell.
	blocks[Vector2i(2, 4)] = 0x3000
	data.shape(blocks, [0, WATER, DOOR])
	data._world_headers["0:0"]["events"]["objects"] = [_object(1, Vector2i(2, 4), GUARD, GONE), _object(2, Vector2i(6, 6), BALL)]
	_write(data, GUARD, [["checkitem", [TICKET, 1]], ["compare_var_to_value", [Gen3ScriptFlow.RESULT, 1]], ["goto_if", [1, _pointer(GUARD + 0x80)]], ["end", []]])
	_write(data, GUARD + 0x80, [["setflag", [GONE]], ["removeobject", [1]], ["end", []]])
	_write(data, BALL, _obtain(TICKET) + [["end", []]])
	var story: Gen2WorldStory = _scan(data).story()
	assert_eq(story.gates, [{"map": [0, 0], "cells": [[2, 4]], "closing": [["!e:%d" % GONE]]}])
	assert_has(story.setters, {"sets": ["e:%d" % GONE], "requires": ["!e:%d" % GONE, "i:%d" % TICKET], "at": [[0, 0, 2, 4]]})
	var walk: Gen2WorldReachability = Gen2WorldReachability.build(data, story)
	assert_eq(_spread(walk, {}, [0, 0, 1, 1], [0, 0, 6, 6]), [false, true])


func _spread(walk: Gen2WorldReachability, moves: Dictionary, from: Array, to: Array) -> Array: # Whether one gets there with the gates shut, and with them open.
	var built: Dictionary = walk.graph(moves)
	var out: Array = []
	for open: Dictionary in [{}, {0: true}]:
		var reached := PackedByteArray()
		reached.resize(int(built["count"]))
		Gen2WorldReachability.spread(built, reached, Array(walk.place_nodes(built, from)), open)
		out.append(Array(walk.place_nodes(built, to)).any(func(node: int) -> bool: return reached[node] != 0))
	return out


func test_water_elevations_and_doors_decide_where_one_gets() -> void:
	var data: Gen3FieldFixture = _cartridge()
	var blocks: Dictionary = {}
	for x: int in SIDE:
		blocks[Vector2i(x, 3)] = 0x1001 # Water across the map, and higher ground under it.
		blocks[Vector2i(x, 6)] = 0x4000
	blocks[Vector2i(7, 7)] = 0x3002
	data.shape(blocks, [0, WATER, DOOR])
	data._world_headers["0:0"]["events"]["warps"] = [{"x": 7, "y": 7, "elevation": 0, "group": 0, "number": 1, "warp_id": 0}, {"x": 6, "y": 5, "elevation": 0, "group": 0, "number": 1, "warp_id": 0}]
	data._world_headers["0:1"]["events"]["warps"] = [{"x": 1, "y": 1, "elevation": 0, "group": 0, "number": 0, "warp_id": 0}]
	var walk: Gen2WorldReachability = Gen2WorldReachability.build(data)
	var surf: Dictionary = {Gen3FieldActions.SURF: true}
	assert_eq(_spread(walk, {}, [0, 0, 1, 1], [0, 0, 1, 5])[0], false, "Nobody swims without Surf.")
	assert_eq(_spread(walk, surf, [0, 0, 1, 1], [0, 0, 1, 5])[0], true)
	assert_eq(_spread(walk, surf, [0, 0, 1, 1], [0, 0, 1, 6])[0], false, "Nor climbs a step without stairs.")
	assert_eq(_spread(walk, surf, [0, 0, 1, 5], [0, 1, 1, 1])[0], false, "A warp on bare ground leads nowhere.")
	assert_eq(_spread(walk, surf, [0, 0, 1, 7], [0, 1, 1, 1])[0], true)


func test_a_var_a_script_counts_with_is_asked_for_and_set() -> void:
	const COUNT: int = 0x4050
	var data: Gen3FieldFixture = _cartridge()
	data._world_headers["0:0"]["events"]["coords"] = [{"x": 3, "y": 2, "variable": COUNT, "value": 2, "script_offset": COORD}]
	data._world_headers["0:0"]["events"]["objects"] = [_object(1, Vector2i(5, 5), GIFT)]
	_write(data, COORD, _obtain(TICKET) + [["addvar", [COUNT, 1]], ["end", []]])
	_write(data, GIFT, [["compare_var_to_value", [COUNT, 3]], ["goto_if", [0, _pointer(GIFT + 0x100)]]] + _obtain(Gen3MenuFixture.POTION) + [["end", []]])
	_write(data, GIFT + 0x100, [["setvar", [COUNT, 2]], ["end", []]])
	var catalog: Gen3WorldCatalog = _scan(data)
	var by_item: Dictionary = {}
	for row: Dictionary in catalog.rows(Gen2WorldCatalog.KIND_ITEM):
		by_item[row["item"]] = row["requires"]
	assert_eq(by_item, {TICKET: [{"var": str(COUNT), "is": "=", "value": 2}], Gen3MenuFixture.POTION: [{"var": str(COUNT), "is": ">", "value": 2}]})
	var sets: Array = catalog.story().setters.filter(func(setter: Dictionary) -> bool: return not (setter["at"] as Array).is_empty()).map(func(setter: Dictionary) -> Array: return setter["sets"] + setter["requires"])
	assert_has(sets, ["v:%d=3" % COUNT, "v:%d=2" % COUNT])
	assert_has(sets, ["v:%d=2" % COUNT, "v:%d<3" % COUNT])
