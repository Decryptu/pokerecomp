extends GutTest

## Protect GBA bounds, header/event formats, script dispatch and encounter variants.
## GB world tests miss packed unions, padding, rod slices and Hoenn species IDs.
const LAYOUT: Dictionary = {"map_groups": 0, "map_group_sizes": [2], "item_count": 10,
	"wild_headers": 0x400, "wild_header_count": 2, "species_to_national": 0x800,
	"standard_scripts": 0xC00, "standard_script_count": 1,
	"berries": 0x820, "movement_types": 0xF80, "movement_type_count": 2,
	"trainer_battle_scripts": [0xD01, 0xD01, 0xD01, 0xD01, 0xD01]}


func _dump(id: StringName = RomRegistry.EMERALD) -> PackedByteArray:
	var bytes := PackedByteArray()
	bytes.resize(4096)
	bytes.encode_u32(0xC00, 0x08000D01)
	bytes[0xD01] = 2
	for berry: int in 43:
		bytes[0x820 + berry * 28 + 20] = 3
		bytes[0x820 + berry * 28 + 10] = 3
		bytes[0x820 + berry * 28 + 11] = 2
	bytes.encode_u32(0, 0x08000020)
	for number: int in 2:
		bytes.encode_u32(0x20 + number * 4, 0x08000040 + number * 28)
		var at: int = 0x40 + number * 28
		for field: int in 3:
			bytes.encode_u32(at + field * 4, 0x08000100 + field * 0x40)
		bytes.encode_u32(at + 12, 0x08000200)
		bytes.encode_u16(at + 16, 123)
		bytes.encode_u16(at + 18, 7)
		bytes[at + 20] = 9
		bytes[at + 23] = 4
		bytes[at + 24] = 1
		bytes[at + 25] = 5
		bytes[at + 26] = 0xFE
	bytes.encode_u32(0x100, 3)
	bytes.encode_u32(0x104, 2)
	for field: int in 4:
		bytes.encode_u32(0x108 + field * 4, 0x08000300 + field * 32)
	bytes[0x118] = 3
	bytes[0x119] = 2
	bytes.encode_u32(0x200, 1)
	bytes.encode_u32(0x204, 0x08000220)
	bytes[0x220] = 3
	bytes.encode_u32(0x224, 0xFFFFFFCE)
	bytes[0x229] = 1
	for variant: int in 2:
		var at: int = 0x400 + variant * 20
		bytes.encode_u32(at + 4, 0x08000500 + variant * 16)
		bytes.encode_u32(at + 16, 0x08000540)
		bytes[0x500 + variant * 16] = 20 + variant
		bytes.encode_u32(0x504 + variant * 16, 0x08000600 + variant * 64)
		for slot: int in 12:
			var mon: int = 0x600 + variant * 64 + slot * 4
			bytes[mon] = 2
			bytes[mon + 1] = 5
			bytes.encode_u16(mon + 2, 277 + variant)
	bytes[0x428] = 0xFF
	bytes[0x429] = 0xFF
	bytes[0x540] = 30
	bytes.encode_u32(0x544, 0x08000700)
	for slot: int in 10:
		bytes[0x700 + slot * 4] = 5 + slot
		bytes[0x701 + slot * 4] = 10 + slot
		bytes.encode_u16(0x702 + slot * 4, 277)
	bytes.encode_u16(0x800 + 276 * 2, 252)
	bytes.encode_u16(0x800 + 277 * 2, 253)
	var frlg: bool = id in [RomRegistry.FIRERED, RomRegistry.LEAFGREEN]
	for secondary: int in 2:
		var at: int = 0x340 + secondary * 32
		bytes[at] = 1
		bytes[at + 1] = secondary
		bytes.encode_u32(at + 4, 0x08000E00)
		bytes.encode_u32(at + 8, 0x08000B00)
		bytes.encode_u32(at + 12, 0x08000E80 + secondary * 32)
		bytes.encode_u32(at + (20 if frlg else 16), 0x08000E90 + secondary * 32)
		bytes.encode_u16(0xE80 + secondary * 32, 0xFC00)
		if frlg:
			bytes.encode_u32(0xE90 + secondary * 32, 0xC7000123)
		else:
			bytes.encode_u16(0xE90 + secondary * 32, 0x2123)
	bytes.encode_u32(0xE00, 0x00002010)
	for tile_byte: int in 32:
		bytes[0xE05 + tile_byte + tile_byte / 8] = tile_byte
	return bytes


func test_headers_decode_their_own_flags_and_signed_connections() -> void:
	for id: StringName in [RomRegistry.RUBY, RomRegistry.FIRERED, RomRegistry.EMERALD]:
		var world: Dictionary = Gen3World.read(RomFile.from_bytes(_dump(id), id), LAYOUT)
		assert_false(world.is_empty(), str(id))
		var row: Dictionary = world["headers"]["0:0"]
		assert_eq(row["connections"], [{"direction": 3, "offset": -50, "group": 0, "number": 1}])
		assert_eq([row["width"], row["height"], row["music"], row["layout_id"]], [3, 2, 123, 7])
		if id == RomRegistry.RUBY:
			assert_eq(row["escape_rope"], 5)
			assert_eq(row["flags"], 254)
			assert_false(row.has("allow_running"))
		else:
			assert_true(row["allow_cycling"] if id == RomRegistry.FIRERED else row["allow_running"])
			assert_true(row["allow_escaping"])
			assert_false(row["allow_running"] if id == RomRegistry.FIRERED else row["allow_cycling"])
		if id == RomRegistry.FIRERED:
			assert_eq(row["floor_number"], -2)
			assert_eq(row["border_width"], 3)
		else:
			assert_eq(row["border_width"], 2)


func test_cache_api_keeps_variants_rod_slots_and_integer_fields() -> void:
	var bytes: PackedByteArray = _dump()
	bytes[0x600] = 5
	bytes[0x601] = 2
	var world: Dictionary = Gen3World.read(RomFile.from_bytes(bytes, RomRegistry.EMERALD), LAYOUT)
	var data := GameData.new()
	data.generation = RomRegistry.GEN3
	data._sections = {"headers": true, "encounters": true}
	data._world_headers = JSON.parse_string(JSON.stringify(world["headers"]))
	data._world_encounters = JSON.parse_string(JSON.stringify(world["encounters"]))
	assert_eq(data.map_count(), 2)
	assert_eq(data.world_map_headers().size(), 2)
	assert_typeof(data.world_map_header(0, 0)["width"], TYPE_INT)
	assert_null(data.world_map(0, 0))
	assert_true(data.world_map_header(0, 2).is_empty())
	assert_eq(data.world_encounter_variant_count(&"land", 0, 0), 2)
	assert_eq(data.world_encounter(&"land", 0, 0)["slots"][0]["species"], 252)
	assert_eq(data.world_encounter(&"land", 0, 0)["slots"][0]["min_level"], 5)
	assert_eq(data.world_encounter(&"land", 0, 0)["slots"][0]["max_level"], 2)
	assert_eq(data.world_encounter(&"land", 0, 0, 1)["slots"][0]["species"], 253)
	assert_true(data.world_encounter(&"land", 0, 0, -1).is_empty())
	assert_true(data.world_encounter(&"land", 0, 0, 2).is_empty())
	var rod: Dictionary = data.world_encounter(&"good_rod", 0, 0)
	assert_eq(rod["slots"].map(func(slot: Dictionary) -> int: return slot["slot"]), [2, 3, 4])
	assert_eq(rod["slots"].map(func(slot: Dictionary) -> int: return slot["chance"]), [60, 20, 20])
	assert_typeof(rod["slots"][0]["min_level"], TYPE_INT)
	rod["slots"][0]["species"] = 99
	assert_eq(data.world_encounter(&"good_rod", 0, 0)["slots"][0]["species"], 252)


func test_bad_pointers_records_and_terminator_refuse_the_entire_world() -> void:
	var changes: Array = [
		[0, 0, 4], [0, 0x08000FFC, 4], [0x20, 0x08000041, 4],
		[0x44, 0x07000140, 4], [0x100, 0xFFFFFFFF, 4], [0x10C, 0x08000FFC, 4],
		[0x229, 2, 1], [0x200, 0xFFFFFFFF, 4], [0x204, 0x08000FFC, 4],
		[0x428, 0, 1], [0x404, 0x08000501, 4], [0x504, 0x08000FFC, 4],
		[0x600, 0, 1], [0x600, 101, 1], [0x601, 0, 1], [0x601, 101, 1], [0x602, 252, 2],
	]
	for change: Array in changes:
		var bytes: PackedByteArray = _dump()
		match int(change[2]):
			1: bytes[int(change[0])] = int(change[1])
			2: bytes.encode_u16(int(change[0]), int(change[1]))
			4: bytes.encode_u32(int(change[0]), int(change[1]))
		assert_true(Gen3World.read(RomFile.from_bytes(bytes, RomRegistry.EMERALD), LAYOUT).is_empty(), str(change))


func test_missing_method_does_not_shift_a_later_set_into_the_default() -> void:
	var bytes: PackedByteArray = _dump()
	bytes.encode_u32(0x404, 0)
	var world: Dictionary = Gen3World.read(RomFile.from_bytes(bytes, RomRegistry.EMERALD), LAYOUT)
	assert_true(world["encounters"]["land"]["0:0"][0].is_empty())
	assert_eq(world["encounters"]["land"]["0:0"][1]["rate"], 21)


func _event_dump(id: StringName = RomRegistry.EMERALD) -> PackedByteArray:
	var bytes: PackedByteArray = _dump(id)
	for kind: int in 4:
		bytes[0x140 + kind] = 1
		bytes.encode_u32(0x144 + kind * 4, 0x08000900 + kind * 0x40)
	bytes[0x900] = 17
	bytes[0x901] = 200
	bytes.encode_u16(0x904, 0xFFFF)
	bytes.encode_u16(0x906, 10)
	bytes[0x908] = 3
	bytes[0x909] = 7
	bytes[0x90A] = 0xA2
	bytes.encode_u16(0x90C, 2)
	bytes.encode_u16(0x90E, 300)
	bytes.encode_u32(0x910, 0x08000D01)
	bytes.encode_u16(0x914, 1000)
	bytes.encode_u16(0x940, 5)
	bytes.encode_u16(0x942, 6)
	bytes[0x944] = 4
	bytes[0x945] = 0xFF
	bytes[0x946] = 0x7F
	bytes[0x947] = 0x7F
	bytes.encode_u16(0x980, 0xFFFF)
	bytes.encode_u16(0x986, 0x4001)
	bytes.encode_u16(0x988, 2)
	bytes[0x9C5] = 7
	bytes.encode_u16(0x9C8, 200)
	bytes.encode_u16(0x9CA, 0x8305)
	bytes[0x180] = 2
	bytes.encode_u32(0x181, 0x08000A01)
	bytes[0x185] = 3
	bytes.encode_u32(0x186, 0x08000D01)
	bytes.encode_u16(0xA01, 0x4001)
	bytes.encode_u16(0xA03, 0x4002)
	bytes.encode_u32(0xA05, 0x08000D01)
	return bytes


func _event_data(bytes: PackedByteArray, id: StringName) -> GameData:
	var world: Dictionary = Gen3World.read(RomFile.from_bytes(bytes, id), LAYOUT)
	var data := GameData.new()
	data.generation = RomRegistry.GEN3
	data._sections = {"headers": true}
	data._world_headers = JSON.parse_string(JSON.stringify(world.get("headers", {})))
	return data


func test_event_unions_and_script_entries_survive_the_cache_api() -> void:
	for id: StringName in [RomRegistry.RUBY, RomRegistry.EMERALD, RomRegistry.FIRERED]:
		var data: GameData = _event_data(_event_dump(id), id)
		var events: Dictionary = data.world_map_events(0, 0)
		assert_false(events.is_empty(), str(id))
		var object: Dictionary = events["objects"][0]
		assert_eq([object["local_id"], object["x"], object["movement_range_x"],
			object["movement_range_y"], object["trainer_sight_or_berry_tree_id"],
			object["script_offset"], object["flag"]], [17, -1, 2, 10, 300, 0xD01, 1000])
		assert_typeof(object["script_offset"], TYPE_INT)
		assert_eq(events["warps"][0]["group"], 0x7F)
		assert_eq(events["warps"][0]["warp_id"], 255)
		assert_eq(events["coords"][0]["script_offset"], 0)
		assert_eq(events["coords"][0]["x"], 65535 if id == RomRegistry.FIRERED else -1)
		var item: Dictionary = events["backgrounds"][0]
		assert_eq(item["hidden_item_id"], 5 if id == RomRegistry.FIRERED else 0x8305)
		if id == RomRegistry.FIRERED:
			assert_eq(item["quantity"], 3)
			assert_true(item["underfoot"])
		else:
			assert_false(item.has("quantity"))
		var scripts: Array = data.world_map_script_entries(0, 0)
		assert_eq(scripts, [{"type": 2, "table_offset": 0xA01,
			"conditions": [{"variable": 0x4001, "value": 0x4002, "script_offset": 0xD01}]},
			{"type": 3, "script_offset": 0xD01}])
		object["flag"] = 0
		scripts[0]["conditions"][0]["value"] = 0
		assert_eq(data.world_map_events(0, 0)["objects"][0]["flag"], 1000)
		assert_eq(data.world_map_script_entries(0, 0)[0]["conditions"][0]["value"], 0x4002)
		assert_true(data.world_map_events(0, 2).is_empty())
		assert_true(data.world_map_script_entries(0, 2).is_empty())


func test_clone_objects_secret_bases_and_null_map_scripts_keep_their_union() -> void:
	var bytes: PackedByteArray = _event_dump(RomRegistry.FIRERED)
	bytes[0x902] = 255
	bytes[0x908] = 42
	bytes.encode_u16(0x90C, 1)
	bytes.encode_u16(0x90E, 0)
	bytes.encode_u32(0x48, 0)
	var data: GameData = _event_data(bytes, RomRegistry.FIRERED)
	assert_eq(data.world_map_events(0, 0)["objects"][0], {"local_id": 17,
		"graphics_id": 200, "kind": 255, "x": -1, "y": 10,
		"target_local_id": 42, "target_group": 0, "target_number": 1})
	assert_true(data.world_map_script_entries(0, 0).is_empty())
	bytes = _event_dump()
	bytes[0x9C5] = 8
	bytes.encode_u32(0x9C8, 123)
	data = _event_data(bytes, RomRegistry.EMERALD)
	assert_eq(data.world_map_events(0, 0)["backgrounds"][0]["secret_base_id"], 123)


func test_event_and_dispatch_bounds_refuse_the_whole_world() -> void:
	var changes: Array = [[0x144, 0, 4], [0x148, 0x08000FFC, 4],
		[0x14C, 0x08000981, 4], [0x150, 0x08000FFC, 4], [0x902, 1, 1],
		[0x910, 0x09000000, 4], [0x947, 42, 1], [0x98C, 0x08001000, 4],
		[0x9C5, 0, 1], [0x180, 8, 1], [0x181, 0, 4],
		[0x181, 0x08000FFF, 4], [0xA05, 0, 4], [0x186, 0x08001000, 4]]
	for change: Array in changes:
		var bytes: PackedByteArray = _event_dump()
		if int(change[2]) == 1:
			bytes[int(change[0])] = int(change[1])
		else:
			bytes.encode_u32(int(change[0]), int(change[1]))
		assert_true(Gen3World.read(RomFile.from_bytes(bytes, RomRegistry.EMERALD), LAYOUT).is_empty(), str(change))


func test_dispatch_and_condition_terminators_fit_at_the_end_of_the_dump() -> void:
	var bytes: PackedByteArray = _event_dump()
	bytes.encode_u32(0x48, 0x08000FFF)
	assert_true(_event_data(bytes, RomRegistry.EMERALD).world_map_script_entries(0, 0).is_empty())
	bytes[0xFFF] = 3
	assert_true(Gen3World.read(RomFile.from_bytes(bytes, RomRegistry.EMERALD), LAYOUT).is_empty())
	bytes = _event_dump()
	bytes.encode_u32(0x181, 0x08000FFE)
	assert_eq(_event_data(bytes, RomRegistry.EMERALD).world_map_script_entries(0, 0)[0]["conditions"], [])
	bytes[0xFFE] = 1
	assert_true(Gen3World.read(RomFile.from_bytes(bytes, RomRegistry.EMERALD), LAYOUT).is_empty())


## Protect the independent Tileset formats and binary cache boundary. A shared
## GB decoder or a swapped FRLG pointer passes header/event-only checks.
func test_graphics_payloads_keep_bank_splits_attributes_and_detached_bytes() -> void:
	for id: StringName in [RomRegistry.RUBY, RomRegistry.FIRERED, RomRegistry.EMERALD]:
		var world: Dictionary = Gen3World.read(RomFile.from_bytes(_dump(id), id), LAYOUT)
		assert_false(world.is_empty(), str(id))
		var path: String = "user://test_gen3_graphics.json"
		assert_true(RomCache.write_section(path, RomCache.blob_path(path), world["graphics"]))
		var data := GameData.new()
		data.id = id
		data.generation = RomRegistry.GEN3
		data._sections = {"headers": true, "gba_graphics": true}
		data._world_headers = JSON.parse_string(JSON.stringify(world["headers"]))
		data._world_tilesets = RomCache.read_json(path)
		data._indices["blob/tilesets"] = RomCache.read_blob(RomCache.blob_path(path))
		var primary: Dictionary = data.world_map_tileset(0, 0)
		var secondary: Dictionary = data.world_map_tileset(0, 0, true)
		assert_typeof(primary["tiles"]["bytes"], TYPE_PACKED_BYTE_ARRAY)
		assert_eq(primary["tiles"]["bytes"].size(), 32)
		assert_eq(primary["tiles"]["bytes"][31], 31)
		assert_eq(secondary["tile_offset"], 640 if id == RomRegistry.FIRERED else 512)
		assert_eq(secondary["palette_offset"], 7 if id == RomRegistry.FIRERED else 6)
		assert_eq(secondary["palette_count"], 7 if id == RomRegistry.EMERALD else 6)
		var metatile: Dictionary = data.world_metatile(0, 0, int(secondary["metatile_offset"]))
		assert_eq(metatile["tiles"][0], {"tile": 0, "flip_x": true, "flip_y": true, "palette": 15})
		assert_eq(metatile["behavior"], 0x123 if id == RomRegistry.FIRERED else 0x23)
		assert_eq(metatile["layer_type"], 2)
		# One row past the array, DrawMetatileAt reads the attribute array as tiles.
		var past: Dictionary = data.world_metatile(0, 0, int(secondary["metatile_offset"]) + 1)
		assert_eq(past["tiles"][0]["tile"], 0x123)
		assert_eq(data.world_map_layout(0, 0)["blocks"]["bytes"].size(), 12)
		primary["tiles"]["bytes"][31] = 0
		assert_eq(data.world_map_tileset(0, 0)["tiles"]["bytes"][31], 31)
		assert_true(data.world_metatile(0, 0, 1024).is_empty())
		assert_true(data.world_map_layout(0, 9).is_empty())
		assert_true(data.world_map_tileset(0, 9).is_empty())
		assert_null(data.world_tileset(0))
		DirAccess.remove_absolute(path)
		DirAccess.remove_absolute(RomCache.blob_path(path))


func test_graphics_bounds_flags_and_lz_refuse_the_entire_world() -> void:
	var changes: Array = [[0x114, 0x08000340, 4], [0x340, 2, 1], [0x341, 2, 1], [0x344, 0, 4],
		[0x348, 0x08000FFC, 4], [0x34C, 0x08000E81, 4], [0x350, 0x08000E91, 4],
		[0x354, 0x08001001, 4], [0x354, 0x08000F01, 4], [0x350, 0x08000E80, 4], [0xE00, 0, 1]]
	for change: Array in changes:
		var bytes: PackedByteArray = _dump()
		if int(change[2]) == 1:
			bytes[int(change[0])] = int(change[1])
		else:
			bytes.encode_u32(int(change[0]), int(change[1]))
		assert_true(Gen3World.read(RomFile.from_bytes(bytes, RomRegistry.EMERALD), LAYOUT).is_empty(), str(change))


## Late opcodes and disabled handlers consume different bytes on each engine.
## The header checks cannot catch a command silently eating its successor.
func test_script_operand_widths_follow_handlers_instead_of_assembler_macros() -> void:
	var bytes := PackedByteArray([0xC7, 9, 2, 0x72, 2, 0x74, 1, 2, 3, 4, 2])
	var frlg: RomFile = RomFile.from_bytes(bytes, RomRegistry.FIRERED)
	var emerald: RomFile = RomFile.from_bytes(bytes, RomRegistry.EMERALD)
	assert_eq(Gen3Script.instruction(frlg, 0)["operands"], [9])
	assert_eq(Gen3Script.instruction(emerald, 0)["next_offset"], 1)
	assert_eq(Gen3Script.instruction(frlg, 3)["next_offset"], 4)
	assert_eq(Gen3Script.instruction(emerald, 3)["next_offset"], 4)
	assert_eq(Gen3Script.instruction(frlg, 5)["next_offset"], 6)
	assert_eq(Gen3Script.instruction(emerald, 5)["operands"], [1, 2, 3, 4])
	assert_true(Gen3Script.instruction(RomFile.from_bytes(bytes, RomRegistry.RUBY), 0).is_empty())
	bytes = PackedByteArray([0x79, 0x15, 1, 50, 200, 0, 0, 0, 0, 2, 0, 0, 0, 3, 1])
	var row: Dictionary = Gen3Script.instruction(RomFile.from_bytes(bytes, RomRegistry.EMERALD), 0)
	assert_eq(row["operands"], [277, 50, 200, 0x02000000, 0x03000000, 1])
	assert_eq(row["next_offset"], 15)


func test_script_graph_keeps_calls_cycles_dispatch_and_warp_boundaries_in_cache() -> void:
	var bytes: PackedByteArray = _event_dump()
	bytes[0xD01] = 4
	bytes.encode_u32(0xD02, 0x08000D31)
	bytes[0xD06] = 6
	bytes[0xD07] = 1
	bytes.encode_u32(0xD08, 0x08000D01)
	bytes[0xD0C] = 9
	bytes[0xD0D] = 0
	bytes[0xD0E] = 0x39
	bytes[0xD16] = 0xFF
	bytes[0xD31] = 3
	var world: Dictionary = Gen3World.read(RomFile.from_bytes(bytes, RomRegistry.EMERALD), LAYOUT)
	assert_false(world.is_empty())
	var path: String = "user://test_gen3_scripts.json"
	assert_true(RomCache.write_section(path, RomCache.blob_path(path), world["scripts"]))
	var data := GameData.new()
	data.generation = RomRegistry.GEN3
	data._sections = {"scripts": true}
	data._world_scripts = RomCache.read_json(path)
	data._indices["blob/scripts"] = RomCache.read_blob(RomCache.blob_path(path))
	assert_eq(data.world_script_offsets(), [0xD01, 0xD06, 0xD0C, 0xD0E, 0xD31])
	var call_row: Dictionary = data.world_script_instruction(0xD01)
	assert_eq(call_row["operands"], [0x08000D31])
	assert_typeof(call_row["operands"][0], TYPE_INT)
	assert_eq(call_row["script_offsets"], [0xD31])
	assert_eq(call_row["bytes"], PackedByteArray([4, 0x31, 0x0D, 0, 8]))
	assert_eq(data.world_script_instruction(0xD06)["script_offsets"], [0xD01])
	assert_eq(data.world_script_instruction(0xD0C)["script_offsets"], [0xD01])
	assert_false(data.world_script_instruction(0xD0E)["fallthrough"])
	assert_true(data.world_script_instruction(0xD16).is_empty())
	assert_true(data.world_script_instruction(-1).is_empty())
	assert_eq(data.world_standard_script_offset(0), 0xD01)
	assert_eq(data.world_standard_script_offset(1), -1)
	assert_eq(data.world_standard_script_offset(-1), -1)
	call_row["bytes"][0] = 0
	call_row["operands"][0] = 0
	assert_eq(data.world_script_instruction(0xD01)["bytes"][0], 4)
	assert_eq(data.world_script_instruction(0xD01)["operands"][0], 0x08000D31)
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(RomCache.blob_path(path))


func test_trainer_script_formats_keep_continuations_and_frlg_rival_texts() -> void:
	for id: StringName in [RomRegistry.RUBY, RomRegistry.FIRERED, RomRegistry.EMERALD]:
		var modes: int = int({RomRegistry.EMERALD: 13, RomRegistry.FIRERED: 10, RomRegistry.RUBY: 9}[id])
		for mode: int in modes:
			var bytes: PackedByteArray = _dump(id)
			bytes[0xD01] = 0x5C
			bytes[0xD02] = mode
			bytes.encode_u16(0xD03, 42)
			bytes.encode_u16(0xD05, 5)
			bytes[0xD41] = 2
			bytes[0xD51] = 0xFF
			var size: int = 14
			if mode == 3:
				size = 10
			elif mode in [6, 8]:
				size = 22
			elif mode in [1, 2, 4, 7]:
				size = 18
			for pointer: int in range(0xD07, 0xD01 + size, 4):
				var continuation: bool = mode in [1, 2, 6, 8] and pointer + 4 == 0xD01 + size
				bytes.encode_u32(pointer, 0x08000D41 if continuation else 0x08000D51)
			bytes[0xD01 + size] = 2
			var scripts: Dictionary = Gen3Script.read(RomFile.from_bytes(bytes, id), LAYOUT, {})
			assert_false(scripts.is_empty(), "%s mode %d" % [id, mode])
			var row: Dictionary = scripts["instructions"][str(0xD01)]
			assert_eq(row["next_offset"], 0xD01 + size)
			assert_eq(scripts["texts"].keys(), [str(0xD51)])
			var targets: Array = row["script_offsets"]
			if id == RomRegistry.EMERALD and mode in [10, 11]:
				assert_true(targets.is_empty())
			else:
				assert_true(targets.has(0xD01 + size))
				assert_eq(targets.has(0xD41), mode in [1, 2, 6, 8])


func test_script_bounds_unknown_opcodes_and_targets_refuse_the_whole_world() -> void:
	var changes: Array = [[0xC00, 0, 4], [0xD01, 0xFF, 1],
		[0xD01, 5, 1], [0xD01, 0x5C, 1]]
	for change: Array in changes:
		var bytes: PackedByteArray = _dump()
		if int(change[2]) == 4:
			bytes.encode_u32(int(change[0]), int(change[1]))
		else:
			bytes[int(change[0])] = int(change[1])
		bytes[0xD02] = 255
		assert_true(Gen3World.read(RomFile.from_bytes(bytes, RomRegistry.EMERALD), LAYOUT).is_empty(), str(change))
	var overlapping: PackedByteArray = _dump()
	overlapping[0xD01] = 4
	overlapping.encode_u32(0xD02, 0x08000D03)
	overlapping[0xD06] = 2
	assert_true(Gen3World.read(RomFile.from_bytes(overlapping, RomRegistry.EMERALD), LAYOUT).is_empty())
	for bytes: PackedByteArray in [PackedByteArray([4, 0, 0, 8]), PackedByteArray([0x5C]),
		PackedByteArray([0x5C, 6, 1, 0, 0, 0]), PackedByteArray([0x79, 1, 0, 5])]:
		assert_true(Gen3Script.instruction(RomFile.from_bytes(bytes, RomRegistry.EMERALD), 0).is_empty())


## No cartridge text carries $FF inside a control code's arguments, and none of
## the refusals below occurs in a dump, so the real-cache sweeps cannot see them.
func test_text_span_reads_control_code_arguments_per_engine() -> void:
	var bgm := PackedByteArray([0xFC, 0x0B, 0xFF, 0x01, 0xBB, 0xFF])
	assert_eq(Gen3Text.span(RomRegistry.RUBY, bgm, 0, 16), 6)
	assert_eq(Gen3Text.decode_fixed(RomRegistry.RUBY, bgm, 0, 6), "<PLAY_BGM 511>A")
	var resume := PackedByteArray([0xFC, 0x18, 0xFF])
	assert_eq(Gen3Text.span(RomRegistry.EMERALD, resume, 0, 16), 3)
	assert_eq(Gen3Text.span(RomRegistry.RUBY, resume, 0, 16), -1)
	assert_eq(Gen3Text.span(RomRegistry.EMERALD, PackedByteArray([0xFC, 0x19, 0xFF]), 0, 16), -1)
	var symbol := PackedByteArray([0xF9, 0xFF, 0xFF])
	assert_eq(Gen3Text.span(RomRegistry.FIRERED, symbol, 0, 16), 3)
	assert_eq(Gen3Text.span(RomRegistry.SAPPHIRE, symbol, 0, 16), 2)
	assert_eq(Gen3Text.span(RomRegistry.EMERALD, bgm, 0, 3), -1)
	assert_eq(Gen3Text.decode_fixed(RomRegistry.SAPPHIRE, PackedByteArray([0xFD, 0x08]), 0, 2), "<AQUA>")
	assert_eq(Gen3Text.decode_fixed(RomRegistry.RUBY, PackedByteArray([0xFD, 0x08]), 0, 2), "<MAGMA>")


func _data_dump(script: PackedByteArray) -> PackedByteArray:
	var bytes: PackedByteArray = _dump()
	for index: int in script.size():
		bytes[0xD01 + index] = script[index]
	for index: int in 6:
		bytes[0xF00 + index] = [0xFC, 0x0B, 0xFF, 0x01, 0xBB, 0xFF][index]
	bytes[0xF20] = 0x10
	bytes[0xF21] = 0x11
	bytes[0xF22] = 0xFE
	bytes.encode_u16(0xF30, 5)
	bytes.encode_u16(0xF32, 3)
	return bytes


## Protect which operands are data and how far each run reaches: msgbox's
## `loadword 0` but no other slot, null and RAM texts, a movement label inside
## another list, and a mart's ITEM_NONE. A wrong role or length moves a digest
## only after a reimport, and the refusals never happen on a real dump.
func test_script_data_follows_handler_operands_through_the_cache() -> void:
	var script := PackedByteArray([0x0F, 0, 0, 0x0F, 0, 8, 0x0F, 1, 0xF0, 0x0F, 0, 0xFF,
		0x67, 0, 0, 0, 0, 0x67, 0xC4, 0x1F, 0x02, 0x02, 0x4F, 1, 0, 0x20, 0x0F, 0, 8,
		0x4F, 2, 0, 0x21, 0x0F, 0, 8, 0x86, 0x30, 0x0F, 0, 8, 2])
	var world: Dictionary = Gen3World.read(RomFile.from_bytes(_data_dump(script), RomRegistry.EMERALD), LAYOUT)
	assert_false(world.is_empty())
	var path: String = "user://test_gen3_script_data.json"
	assert_true(RomCache.write_section(path, RomCache.blob_path(path), world["scripts"]))
	var data := GameData.new()
	data.generation = RomRegistry.GEN3
	data._sections = {"scripts": true}
	data._world_scripts = RomCache.read_json(path)
	data._indices["blob/scripts"] = RomCache.read_blob(RomCache.blob_path(path))
	assert_eq(data.world_script_offsets("texts"), [0xF00])
	assert_eq(data.world_script_data("texts", 0xF00)["bytes"], PackedByteArray([0xFC, 0x0B, 0xFF, 0x01, 0xBB, 0xFF]))
	assert_eq(data.world_script_offsets("movements"), [0xF20, 0xF21])
	assert_eq(data.world_script_data("movements", 0xF21)["bytes"], PackedByteArray([0x11, 0xFE]))
	var mart: Dictionary = data.world_script_data("marts", 0xF30)
	assert_eq(mart["entries"], [5, 3])
	assert_typeof(mart["entries"][0], TYPE_INT)
	mart["entries"][0] = 0
	assert_eq(data.world_script_data("marts", 0xF30)["entries"][0], 5)
	assert_true(data.world_script_data("braille", 0xF00).is_empty())
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(RomCache.blob_path(path))
	var refusals: Array = [{0xF32: 10}, {0xF20: 0x9E}, {0xF04: 0xFC, 0xF05: 0x19, 0xF06: 0xFF},
		{0xD03: 0x0C, 0xD04: 0x0D}]
	for change: Dictionary in refusals:
		var bytes: PackedByteArray = _data_dump(script)
		for at: int in change:
			bytes[at] = change[at]
		assert_true(Gen3World.read(RomFile.from_bytes(bytes, RomRegistry.EMERALD), LAYOUT).is_empty(), str(change))


func test_out_of_range_standard_script_calls_keep_their_fallthrough() -> void:
	var bytes: PackedByteArray = _dump()
	bytes[0xD01] = 8
	bytes[0xD02] = 255
	bytes[0xD03] = 2
	var scripts: Dictionary = Gen3Script.read(RomFile.from_bytes(bytes, RomRegistry.EMERALD), LAYOUT, {})
	assert_true(scripts["instructions"][str(0xD01)]["fallthrough"])
	assert_eq(scripts["instructions"].size(), 2)


func _field_objects(id: StringName) -> Gen3ObjectEvents:
	var data := GameData.new()
	data.id = id
	data.generation = RomRegistry.GEN3
	data._sections = {"headers": true, "scripts": true}
	data._world_headers = {"0:0": {"events": {"objects": []}}}
	var movement: Array = []
	for type: int in 12:
		movement.append({"ranged": false, "facing": 1})
	var surfable: Array = [0x6F] if id in [RomRegistry.RUBY, RomRegistry.SAPPHIRE, RomRegistry.EMERALD] else []
	data._world_scripts = {"movement_types": movement, "surfable_behaviors": surfable}
	var camera := Gen3FieldCamera.new()
	camera.data = data
	camera.group = 0
	camera.number = 0
	camera.grid = Gen3MapGrid.new()
	camera.grid.width = 32
	camera.grid.height = 32
	camera.grid.layout_width = 17
	camera.grid.layout_height = 18
	camera.grid.blocks.resize(32 * 32)
	camera.grid.blocks.fill(0x3000)
	camera.grid._behaviors.resize(1024)
	for behavior: int in 512:
		camera.grid._behaviors[behavior] = behavior
	return Gen3ObjectEvents.new(camera, Gen3EventData.new(id))


## Protect pool reservation, player persistence at map edges, locked turns and
## state-mask priority. Reusing an NPC spawn or replacing all flag bits breaks
## these; the importer and NPC corpus checks never create an avatar.
func test_player_avatar_reserves_a_slot_and_preserves_control_state() -> void:
	for id: StringName in [RomRegistry.RUBY, RomRegistry.SAPPHIRE, RomRegistry.FIRERED,
			RomRegistry.LEAFGREEN, RomRegistry.EMERALD]:
		var objects: Gen3ObjectEvents = _field_objects(id)
		var avatar: Gen3PlayerAvatar = Gen3PlayerAvatar.open(objects, Vector2i(12, 12), 4, 1)
		assert_eq(avatar.object_id, 0)
		assert_true(avatar.object().is_player)
		assert_eq(avatar.object().graphics_id, 7 if id in [RomRegistry.FIRERED, RomRegistry.LEAFGREEN] else 89)
		assert_eq(avatar.object().current, Vector2i(12, 12))
		assert_eq(avatar.object().previous_movement_direction, 1)
		assert_eq(avatar.object().current_elevation, 0)
		assert_eq(avatar.flags, 0x21)
		assert_null(Gen3PlayerAvatar.open(objects, Vector2i(12, 12), 1, 0))
		avatar.track_camera()
		assert_true(avatar.object().tracked_by_camera)
		objects.camera.pos = Vector2i(100, 100)
		objects.remove_outside_view()
		assert_true(avatar.object().active)
		avatar.object().facing_locked = true
		Gen3ObjectEvents.set_direction(avatar.object(), 2)
		assert_eq(avatar.object().facing, 4)
		assert_eq(avatar.object().previous_movement_direction, 4)
		assert_eq(avatar.object().movement_direction, 2)
		avatar.flags = 0xFF
		avatar.set_state_mask(8)
		assert_eq(avatar.flags, 0xE8)
		assert_eq(avatar.graphics_by_current_state(), 9 if id in [RomRegistry.FIRERED, RomRegistry.LEAFGREEN] else 92)
		avatar.set_state_mask(3)
		assert_eq(avatar.graphics_by_current_state(), avatar.graphics_for(0))
	var full_pool: Gen3ObjectEvents = _field_objects(RomRegistry.EMERALD)
	for object: Gen3ObjectEvents.ObjectEvent in full_pool.objects:
		object.active = true
	assert_null(Gen3PlayerAvatar.open(full_pool, Vector2i(12, 12), 1, 0))


func test_player_collision_precedence_and_effect_requests() -> void:
	var objects: Gen3ObjectEvents = _field_objects(RomRegistry.EMERALD)
	var avatar: Gen3PlayerAvatar = Gen3PlayerAvatar.open(objects, Vector2i(12, 12), 1, 0)
	var grid: Gen3MapGrid = objects.camera.grid
	grid.set_metatile_entry(12, 13, 0x3C3B)
	assert_eq(avatar.check_collision(1), {"collision": 6, "requests": [{"kind": "jumped_ledge"}]})
	assert_eq(avatar.collision_at(avatar.object(), Vector2i(12, 13), 1, true)["collision"], 2)
	assert_eq(avatar.check_collision(2)["collision"], 0)
	grid.set_metatile_entry(12, 13, 0x3000)
	avatar.object().current_elevation = 1
	avatar.flags = 8
	assert_eq(avatar.check_collision(1), {"collision": 5, "requests": [{"kind": "stop_surfing", "direction": 1}]})
	var other: Gen3ObjectEvents.ObjectEvent = objects.objects[1]
	other.active = true
	other.current = Vector2i(13, 13)
	other.previous = Vector2i(12, 13)
	other.current_elevation = 3
	assert_eq(avatar.check_collision(1)["collision"], 5)
	other.current = Vector2i(12, 13)
	assert_eq(avatar.check_collision(1)["collision"], 3)
	other.current_elevation = 0
	assert_eq(avatar.check_collision(1)["collision"], 3)
	avatar.object().current_elevation = 3
	other.graphics_id = 87
	objects.events.flag_set(0x829)
	other.previous = other.current
	assert_eq(avatar.check_collision(1)["collision"], 4)
	objects.events.flag_set(0x889)
	assert_eq(avatar.check_collision(1), {"collision": 7,
		"requests": [{"kind": "push_boulder", "object_id": 1, "direction": 1}]})
	grid.set_metatile_entry(12, 14, 0x3060)
	assert_eq(avatar.check_collision(1)["collision"], 4)
	other.current = Vector2i(13, 13)
	assert_eq(avatar.check_collision(1)["collision"], 4)
	other.active = false
	grid.set_metatile_entry(12, 13, 0x30D1)
	assert_eq(avatar.check_collision(1)["collision"], 9)


## FRLG's stairs read the source cell and its fall warp bypasses boulder
## blocking; ninth-bit behaviors narrow at u8 predicates. Hoenn checks and
## real maps without such high-bit attributes cannot catch these differences.
func test_frlg_stairs_fall_warps_and_behavior_narrowing() -> void:
	var objects: Gen3ObjectEvents = _field_objects(RomRegistry.FIRERED)
	var avatar: Gen3PlayerAvatar = Gen3PlayerAvatar.open(objects, Vector2i(12, 12), 4, 0)
	var grid: Gen3MapGrid = objects.camera.grid
	grid.set_metatile_entry(12, 12, 0x306C)
	assert_eq(avatar.check_collision(4)["collision"], 8)
	assert_eq(avatar.check_collision(3)["collision"], 0)
	grid.set_metatile_entry(12, 12, 0x3000)
	grid.set_metatile_entry(13, 12, 0x30D1)
	assert_eq(avatar.check_collision(4)["collision"], 0)
	var boulder: Gen3ObjectEvents.ObjectEvent = objects.objects[1]
	boulder.active = true
	boulder.current = Vector2i(13, 12)
	boulder.previous = boulder.current
	boulder.graphics_id = 97
	objects.events.flag_set(0x805)
	grid.set_metatile_entry(14, 12, 0x3C66)
	assert_eq(avatar.check_collision(4)["collision"], 7)
	grid.set_metatile_entry(14, 12, 0x3D66)
	assert_eq(avatar.check_collision(4)["collision"], 4)
	grid.set_metatile_entry(14, 12, 0x3C00)
	assert_eq(avatar.check_collision(4)["collision"], 4)
	boulder.active = false
	grid.set_metatile_entry(13, 12, 0x3131)
	assert_eq(avatar.check_collision(4)["collision"], 2)
	grid.set_metatile_entry(13, 12, 0x3138)
	assert_eq(avatar.check_collision(4)["collision"], 6)
	grid.set_metatile_entry(12, 12, 0x316C)
	assert_eq(avatar.check_collision(4)["collision"], 8)
	var probe := Gen3ObjectEvents.ObjectEvent.new()
	var collisions := PackedByteArray()
	for behavior: int in 512:
		grid.set_metatile_entry(13, 12, 0x3000 | behavior)
		for direction: int in range(1, 5):
			collisions.append(objects.collision_at(probe, 13, 12, direction))
	# GetCollisionAtCoords on the byte-matching FireRed ARM build, all nine-bit
	# behaviors and four directions; unrelated occupancy/bounds checks stubbed.
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA1)
	context.update(collisions)
	assert_eq(context.finish().hex_encode(), "52b7918b9a77eab781cb5694d5d6fd3fe3d8dc60")
	collisions.clear()
	grid.set_metatile_entry(13, 12, 0x3000)
	for behavior: int in 512:
		probe.current_behavior = behavior
		for direction: int in range(1, 5):
			collisions.append(objects.collision_at(probe, 13, 12, direction))
	context.start(HashingContext.HASH_SHA1)
	context.update(collisions)
	assert_eq(context.finish().hex_encode(), "a7a8366fd59a46b69c316cf1ba715119eb7e48b5")


## Surf prompts use the last nonzero elevation and, on FRLG, terrain rather
## than a water-looking behavior. Reusing the Hoenn predicate makes valid
## FRLG water fail and waterfalls pass; collision tests do not ask this query.
func test_player_water_query_reads_each_engines_source_of_water() -> void:
	for id: StringName in [RomRegistry.RUBY, RomRegistry.FIRERED, RomRegistry.EMERALD]:
		var objects: Gen3ObjectEvents = _field_objects(id)
		var avatar: Gen3PlayerAvatar = Gen3PlayerAvatar.open(objects, Vector2i(12, 12), 4, 0)
		avatar.object().current_elevation = 3
		avatar.object().previous_elevation = 3
		var grid: Gen3MapGrid = objects.camera.grid
		grid.set_metatile_entry(13, 12, 0x1010)
		if id == RomRegistry.FIRERED:
			var words := PackedByteArray()
			words.resize(256 * 4)
			words.encode_u32(0x10 * 4, 2 << 9)
			grid.primary = {"metatile_count": 256, "attribute_size": 4,
				"attributes": {"bytes": words}, "metatiles": {"bytes": PackedByteArray()}}
		assert_true(avatar.facing_fishable_water())
		avatar.object().previous_elevation = 1
		assert_false(avatar.facing_fishable_water())
		avatar.object().previous_elevation = 3
		grid.set_metatile_entry(13, 12, 0x1013)
		assert_false(avatar.facing_fishable_water())


const GEN3_TABLES = preload("res://tools/checks/gen3_tables.gd")


## The weather on each engine: clouds, snow, thunderstorm, horizontal fog, ash, sandstorm, diagonal fog, downpour
## and bubbles fading in from black, changing weather, a sprite palette load, a lightning ramp, preserved palettes
## and fades out and back in, with every raindrop, the thunder, the RNG, each sprite weather's state and every
## weather sprite. The digests are original pret C (`field_weather.c`, `palette.c`, every weather's callbacks and
## `sprite.c`'s anim interpreter) compiled in scratch. Ruby's kept RGB(31, 12, 11), FireRed's untouched BG palette
## 13, palette.c's two-call fade step, a Finish that let the change through at once, a raindrop that skipped its
## splash or a sprite weather's blend, sway or wrap all change them, and no other suite runs the weather without a
## cartridge.
func test_weather_palettes_match_each_cartridge_engine() -> void:
	var digests: Dictionary = {
		RomRegistry.RUBY: "2759fb608d9875bea601c5f72335553ce05cebe3",
		RomRegistry.FIRERED: "cfb68b4c323f1231979fb259545661e53aa09aab",
		RomRegistry.EMERALD: "2ef8182ae800d799d40311c01afb46c86f354c71",
	}
	for id: StringName in digests:
		var data := GameData.new()
		data.id = id
		data.generation = RomRegistry.GEN3
		data._sections = {"scripts": true, "gba_graphics": true}
		data._world_scripts = {"weather": {"palette": 0, "drought": [1, 1, 1, 1, 1, 1],
			"summed": data.id == RomRegistry.EMERALD, "sheets": {"cloud_palette": 0, "sandstorm_palette": 0}}}
		var blank := PackedByteArray()
		blank.resize(32)
		var tables := PackedByteArray()
		tables.resize(Gen3FieldWeather.DROUGHT_BYTES)
		data._world_tilesets = {"weather": {"0": {"bytes": blank}, "1": {"bytes": tables}}}
		data._indices["blob/tilesets"] = PackedByteArray()
		var lines := PackedStringArray()
		for run: int in [1, 4, 5, 6, 7, 8, 9, 13, 14]:
			lines.append_array(GEN3_TABLES.weather_stream(data, run, 5))
		assert_eq(("\n".join(lines) + "\n").sha1_text(), digests[id], str(id))


## ARM-handler traces protect destination reservation, slow-walk cadence,
## midpoint jumps, locked/contextual facings, persistent flags and emote requests.
## Substituting a generic tween or Hoenn action ids on FRLG changes this stream.
func test_held_movement_frames_match_each_cartridge_engine() -> void:
	var digests: Dictionary = {
		RomRegistry.RUBY: "a16c8b027612ee10665e8b1317ab99787e469c35",
		RomRegistry.SAPPHIRE: "a16c8b027612ee10665e8b1317ab99787e469c35",
		RomRegistry.FIRERED: "7f85d125b31f24b43046a3fda4bce3d9b769c8e1",
		RomRegistry.LEAFGREEN: "7f85d125b31f24b43046a3fda4bce3d9b769c8e1",
		RomRegistry.EMERALD: "917933e32eb5ac1a0c7d22ad3bf4c8dbf6c14c58",
	}
	for id: StringName in digests:
		assert_eq(_held_movement_trace(id).sha1_text(), digests[id], str(id))


func _held_movement_trace(id: StringName) -> String:
	var objects: Gen3ObjectEvents = _field_objects(id)
	var lines := PackedStringArray()
	for action: int in 256:
		for locked: int in 2:
			var object := Gen3ObjectEvents.ObjectEvent.new()
			object.active = true
			object.local_id = 0
			object.map_number = 0
			object.map_group = 0
			object.current = Vector2i(12, 12)
			object.previous = Vector2i(11, 12)
			object.pixel_position = object.current * 16
			object.facing = 4
			object.movement_direction = 4
			object.facing_locked = locked != 0
			object.frozen = true
			objects.objects[0] = object
			if not GEN3_TABLES.arm_traced(objects, action) or objects.set_held_movement(object, action):
				continue
			for frame: int in range(1, 41):
				var effects: Array = objects.step_movements().filter(GEN3_TABLES.arm_traced_effect)
				var effect: Array = [-1, 0, 0, 0] if effects.is_empty() else [effects[0]["effect_id"],
					effects[0]["local_id"], effects[0]["map_number"], effects[0]["map_group"]]
				var pixels: Vector2i = object.pixel_position - Vector2i(192, 192)
				lines.append(",".join([action, locked, frame, object.current.x, object.current.y,
					object.previous.x, object.previous.y, pixels.x, pixels.y, object.jump_y,
					object.facing, object.movement_direction, object.previous_movement_direction,
					int(object.facing_locked), int(object.held_movement_finished),
					int(object.invisible), int(object.disable_jump_landing_effect), int(object.fixed_priority)] + effect))
	return "\n".join(lines) + "\n"


## The collision host must reserve both endpoints until arrival and release
## only the departure cell then. No importer or stationary collision check
## exercises occupancy while a held action is progressing or awaiting clearing.
func test_held_movement_occupancy_ground_reads_and_explicit_clearing() -> void:
	var objects: Gen3ObjectEvents = _field_objects(RomRegistry.EMERALD)
	var avatar: Gen3PlayerAvatar = Gen3PlayerAvatar.open(objects, Vector2i(12, 12), 4, 0)
	var player: Gen3ObjectEvents.ObjectEvent = avatar.object()
	var grid: Gen3MapGrid = objects.camera.grid
	grid.set_metatile_entry(12, 12, 0x3001)
	grid.set_metatile_entry(13, 12, 0x4002)
	player.frozen = true
	assert_eq(Gen3ObjectEvents.held_movement_status(player), 16)
	assert_false(objects.set_held_movement(player, 0x0B))
	assert_false(player.frozen)
	assert_true(objects.set_held_movement(player, 0))
	assert_eq(objects.step_movements(), [{"kind": "spawn", "object_id": 0},
		{"kind": "begin_step", "object_id": 0}])
	assert_eq(player.current, Vector2i(13, 12))
	assert_eq(player.previous, Vector2i(12, 12))
	assert_eq(player.pixel_position, Vector2i(193, 192))
	assert_eq([player.current_behavior, player.previous_behavior, player.current_elevation], [2, 1, 4])
	var probe := Gen3ObjectEvents.ObjectEvent.new()
	assert_eq(objects.collision_at(probe, 12, 12, 4), Gen3ObjectEvents.Collision.OBJECT_EVENT)
	assert_eq(objects.collision_at(probe, 13, 12, 4), Gen3ObjectEvents.Collision.OBJECT_EVENT)
	assert_eq(Gen3ObjectEvents.clear_held_movement_if_finished(player), 0)
	for frame: int in 14:
		assert_eq(objects.step_movements(), [])
	assert_eq(objects.step_movements(), [{"kind": "finish_step", "object_id": 0}])
	assert_eq(player.previous, player.current)
	assert_eq(player.pixel_position, Vector2i(208, 192))
	assert_eq([player.current_behavior, player.previous_behavior], [2, 2])
	assert_eq(objects.collision_at(probe, 12, 12, 4), Gen3ObjectEvents.Collision.NONE)
	assert_eq(Gen3ObjectEvents.held_movement_status(player), 1)
	assert_true(objects.set_held_movement(player, 0))
	assert_eq(Gen3ObjectEvents.clear_held_movement_if_finished(player), 1)
	assert_eq(Gen3ObjectEvents.clear_held_movement_if_finished(player), 16)
	assert_true(objects.set_held_movement(player, 0xFE))
	assert_false(player.held_movement_active)


## ARM tasks and held dispatchers pin frame order, blocked/finished holds,
## facing locks and FRLG freezing. Swapping task/sprite order or clearing every
## finished hold erases cartridge differences no stationary probe exercises.
func test_avatar_movement_tasks_match_each_cartridge_engine() -> void:
	var digests: Dictionary = {
		RomRegistry.RUBY: "dcda455344be4fb5d7dff51eea65c3b67d356500",
		RomRegistry.SAPPHIRE: "dcda455344be4fb5d7dff51eea65c3b67d356500",
		RomRegistry.FIRERED: "f881d6493b11d6169671ed20ab47926d3eb5dc59",
		RomRegistry.LEAFGREEN: "f881d6493b11d6169671ed20ab47926d3eb5dc59",
		RomRegistry.EMERALD: "c9405ecfd60809f43167cc01942dfb66361a8727",
	}
	for id: StringName in digests:
		var trace: String = _avatar_task_trace(id)
		assert_eq(trace.sha1_text(), digests[id], str(id))


func _avatar_task_trace(id: StringName) -> String:
	var lines := PackedStringArray()
	for kind: int in 2:
		for direction: int in range(1, 5):
			for hold_state: int in 4:
				for locked: int in 2:
					var avatar: Gen3PlayerAvatar = _task_avatar(id, kind, direction, hold_state, locked)
					lines.append(_task_frame(avatar, [kind, direction, hold_state, locked, 0]))
					for frame: int in range(1, 41):
						var held: Gen3ObjectEvents.ObjectEvent = avatar.object() if kind == 1 else avatar.objects.objects[1]
						if frame == 4 and hold_state > 0 and (held.single_movement_active
								or held.movement_action == (0x19 if avatar.frlg else 0x11)):
							Gen3ObjectEvents.clear_held_movement(held)
							held.single_movement_active = false
						avatar.step_movement_tasks()
						avatar.objects.step_movements()
						lines.append(_task_frame(avatar, [kind, direction, hold_state, locked, frame]))
	return "\n".join(lines) + "\n"


func _task_avatar(id: StringName, kind: int, direction: int, hold_state: int, locked: int) -> Gen3PlayerAvatar:
	var objects: Gen3ObjectEvents = _field_objects(id)
	var avatar: Gen3PlayerAvatar = Gen3PlayerAvatar.open(objects, Vector2i(12, 12), 4, 1)
	avatar.flags = 0xE8 if kind == 1 else 0x21
	avatar.object().facing_locked = locked != 0
	avatar.object().frozen = true
	if kind == 1:
		avatar.object().graphics_id = avatar.graphics_for(Gen3PlayerAvatar.State.SURFING)
		avatar.object().current_elevation = 1
	for slot: int in range(1, 3):
		var object := Gen3ObjectEvents.ObjectEvent.new()
		object.active = true
		object.local_id = slot
		object.map_group = 0
		object.map_number = 0
		object.graphics_id = 97
		if slot == 1 and not avatar.frlg:
			object.graphics_id = 87
		object.current = Vector2i(12, 12) + Gen3FieldCamera.DIRECTIONS[direction] if slot == 1 else Vector2i(20, 20)
		object.previous = object.current
		object.pixel_position = object.current * 16
		object.facing = 4
		object.movement_direction = 4
		object.frozen = slot == 1 and kind == 0
		objects.objects[slot] = object
	if kind == 1:
		objects.objects[1].current_elevation = 1
	var held: Gen3ObjectEvents.ObjectEvent = avatar.object() if kind == 1 else objects.objects[1]
	if hold_state in [1, 2]:
		objects.set_held_movement(held, 0x19 if avatar.frlg else 0x11)
		held.held_movement_finished = hold_state == 2
	elif hold_state == 3:
		held.single_movement_active = true
	if kind == 1 and hold_state == 1:
		objects.set_held_movement(objects.objects[2], 0x1C if avatar.frlg else 0x14)
	objects.events.flag_set(Gen3EventData.STRENGTH_FLAG[id])
	avatar.collide(avatar.check_collision(direction), direction, [])
	return avatar


func _task_frame(avatar: Gen3PlayerAvatar, prefix: Array) -> String:
	var values: Array = prefix + [avatar.flags, int(avatar.prevent_step), int(avatar.objects.events.controls_locked)]
	var origins: Array[Vector2i] = [Vector2i(12, 12),
		Vector2i(12, 12) + Gen3FieldCamera.DIRECTIONS[int(prefix[1])], Vector2i(20, 20)]
	for slot: int in 3:
		var object: Gen3ObjectEvents.ObjectEvent = avatar.objects.objects[slot]
		var pixels: Vector2i = object.pixel_position - origins[slot] * 16
		values.append_array([object.current.x, object.current.y, object.previous.x, object.previous.y,
			pixels.x, pixels.y, object.jump_y, object.facing, object.movement_direction,
			object.previous_movement_direction, int(object.facing_locked), Gen3ObjectEvents.held_movement_status(object),
			object.movement_action, object.graphics_id, int(object.frozen)])
	return ",".join(values)


## A push lands before its task unlocks input. Using the object's byte-sized
## trainer type or removing without a hide flag loses a Seafoam floor's state;
## stationary avatar probes never run the landing or respawn objects.
func test_strength_landing_hides_boulder_reveals_floor_and_releases_occupancy() -> void:
	for id: StringName in [RomRegistry.FIRERED, RomRegistry.LEAFGREEN]:
		var avatar: Gen3PlayerAvatar = _boulder_avatar(id, 0x3C66)
		var objects: Gen3ObjectEvents = avatar.objects
		var boulder: Gen3ObjectEvents.ObjectEvent = objects.objects[1]
		var data: GameData = objects.camera.data
		data._sections["gba_graphics"] = true
		data._world_tilesets = {"object_palettes": {"9": {"bytes": PackedByteArray([31, 0])}}}
		data._world_scripts["map_effect_templates"] = {"10": {"width": 16, "height": 8, "images": 5,
			"anims": [[0x10000, 0xFFFF]], "palette_tag": 0x1004, "palette_offset": 9}}
		objects.events.flag_set(0x125)
		assert_eq(boulder.trainer_type, 0x25)
		avatar.step(4, 0, 0)
		assert_eq([avatar.task, avatar.objects.events.controls_locked], [Gen3PlayerAvatar.Task.PUSH_WAIT, true])
		var effects: Array = avatar.step(4, 0, 0)
		assert_eq(effects, [], "the push holds the next step")
		for frame: int in 33:
			effects.append_array(avatar.step_movement_tasks())
			objects.step_movements()
			if frame == 0:
				assert_eq(boulder.current, Vector2i(14, 12))
				assert_eq(boulder.previous, Vector2i(13, 12))
				var dust: Array = effects.filter(func(request: Dictionary) -> bool:
					return request.get("effect_id") == Gen3ObjectEvents.FLDEFF_DUST)
				assert_eq(dust.map(func(request: Dictionary) -> Vector2i: return request["at"]), [Vector2i(13, 12)],
					"the dust rises from the cell the boulder leaves")
				assert_eq(objects.collision_at(avatar.object(), 13, 12, 4), Gen3ObjectEvents.Collision.OBJECT_EVENT)
		assert_false(avatar.prevent_step)
		assert_false(avatar.objects.events.controls_locked)
		assert_false(boulder.active)
		assert_eq(avatar.object().current, Vector2i(12, 12))
		assert_true(objects.events.flag_get(0x25))
		assert_false(objects.events.flag_get(0x125))
		assert_true(effects.has({"kind": "sound", "name": "fall"}))
		objects.spawn_in_view()
		assert_eq(objects.at_position(Vector2i(13, 12)), -1)
		assert_eq(objects.collision_at(avatar.object(), 13, 12, 4), Gen3ObjectEvents.Collision.NONE)


## Switch dispatch ignores the normal coordinate-event variable/elevation
## gates and preserves duplicate rows, including null scripts. Filtering as a
## player step drops a boulder's scripts; no bytecode test pushes.
func test_strength_switch_dispatch_preserves_all_matching_coordinate_rows() -> void:
	for id: StringName in [RomRegistry.FIRERED, RomRegistry.LEAFGREEN, RomRegistry.EMERALD]:
		var avatar: Gen3PlayerAvatar = _boulder_avatar(id, 0x3020)
		var coords: Array = [
			{"x": 7, "y": 5, "elevation": 15, "variable": 0x4000, "value": 99, "script_offset": 0xD00},
			{"x": 8, "y": 5, "elevation": 0, "variable": 0, "value": 0, "script_offset": 0xD20},
			{"x": 7, "y": 5, "elevation": 0, "variable": 0, "value": 0, "script_offset": 0},
		]
		avatar.objects.camera.data._world_headers["0:0"]["events"]["coords"] = coords
		avatar.step(4, 0, 0)
		assert_eq(avatar.task, Gen3PlayerAvatar.Task.PUSH_WAIT)
		var scripts: Array = []
		for frame: int in 33:
			for effect: Dictionary in avatar.step_movement_tasks():
				if effect["kind"] == "script":
					scripts.append(int(effect["offset"]))
			avatar.objects.step_movements()
		assert_eq(scripts, [] if id == RomRegistry.EMERALD else [0xD00, 0])
		assert_false(avatar.objects.events.controls_locked)
		assert_true(avatar.objects.objects[1].active)


func _boulder_avatar(id: StringName, entry: int) -> Gen3PlayerAvatar:
	var objects: Gen3ObjectEvents = _field_objects(id)
	objects.camera.header = {"layout_id": 1}
	var avatar: Gen3PlayerAvatar = Gen3PlayerAvatar.open(objects, Vector2i(12, 12), 4, 0)
	var template: Dictionary = Gen3ObjectEvents.EMPTY_TEMPLATE.duplicate()
	template.merge({"local_id": 1, "graphics_id": 97 if avatar.frlg else 87,
		"x": 6, "y": 5, "elevation": 3, "trainer_type": 0x125, "flag": 0x25}, true)
	objects.camera.data._world_headers["0:0"]["events"]["objects"] = [template]
	objects.load_templates()
	objects.spawn_in_view()
	objects.camera.grid.set_metatile_entry(14, 12, entry)
	objects.events.flag_set(Gen3EventData.STRENGTH_FLAG[id])
	return avatar


## A ledge is a two-cell held jump that counts `GAME_STAT_JUMPED_DOWN_LEDGES`; `PlayerStep` leaves an unfinished
## hold alone and clears a finished one, so a held direction jumps again on landing.
func test_ledge_collision_starts_two_cell_jump_without_stealing_a_hold() -> void:
	var objects: Gen3ObjectEvents = _field_objects(RomRegistry.EMERALD)
	var avatar: Gen3PlayerAvatar = Gen3PlayerAvatar.open(objects, Vector2i(12, 12), 4, 0)
	objects.camera.grid.set_metatile_entry(13, 12, 0x3C38)
	objects.camera.grid.set_metatile_entry(15, 12, 0x3C38)
	assert_eq(avatar.step(4, 0, 0), [{"kind": "sound", "name": "ledge"}])
	assert_eq([avatar.object().player_copyable_movement, objects.events.stats], [8, {43: 1}])
	for frame: int in 32:
		objects.step_movements()
		if frame == 10:
			assert_eq(avatar.step(4, 0, 0), [])
	assert_eq(avatar.object().current, Vector2i(14, 12))
	assert_eq(avatar.object().pixel_position, Vector2i(224, 192))
	assert_true(avatar.object().held_movement_finished)
	assert_eq(avatar.step(4, 0, 0), [{"kind": "sound", "name": "ledge"}])
	assert_eq([avatar.object().movement_action, avatar.object().held_movement_finished, objects.events.stats],
		[0x0F, false, {43: 2}])


## `PlayerStep` turns in place before it walks, runs only with the shoes where the map allows it (Ruby by map
## type), and bumps walls, silently from an arrow warp. A bump gives way to a new direction, which walks at once,
## and on Emerald to the cell ahead opening.
func test_player_step_turns_walks_runs_and_bumps() -> void:
	for id: StringName in [RomRegistry.RUBY, RomRegistry.FIRERED, RomRegistry.EMERALD]:
		var objects: Gen3ObjectEvents = _field_objects(id)
		var avatar: Gen3PlayerAvatar = Gen3PlayerAvatar.open(objects, Vector2i(12, 12), 4, 0)
		var player: Gen3ObjectEvents.ObjectEvent = avatar.object()
		objects.camera.header = {"allow_running": false, "map_type": 8}
		_field_frames(avatar, Gen3Bike.KEY_DOWN, 1)
		assert_eq([player.movement_action, player.player_copyable_movement, avatar.running_state],
			[avatar.action(&"in_place_fast", 1), Gen3PlayerAvatar.Copy.FACE, Gen3PlayerAvatar.Running.TURN_DIRECTION])
		assert_eq(avatar.flags & Gen3PlayerAvatar.Flag.CONTROLLABLE, Gen3PlayerAvatar.Flag.CONTROLLABLE)
		_field_frames(avatar, Gen3Bike.KEY_DOWN, 8)
		assert_eq([player.current, player.movement_action, avatar.flags & Gen3PlayerAvatar.Flag.CONTROLLABLE],
			[Vector2i(12, 13), avatar.action(&"walk_normal", 1), 0])
		objects.events.flag_set(Gen3PlayerAvatar.FLAG_SYS_B_DASH[id])
		_field_frames(avatar, Gen3Bike.KEY_DOWN | Gen3Bike.KEY_B, 16)
		assert_eq(player.movement_action, avatar.action(&"walk_normal", 1), str(id))
		objects.camera.header = {"allow_running": true, "map_type": 1}
		_field_frames(avatar, Gen3Bike.KEY_DOWN | Gen3Bike.KEY_B, 16)
		assert_eq([player.current, player.movement_action, avatar.flags & Gen3PlayerAvatar.Flag.DASH],
			[Vector2i(12, 15), avatar.action(&"run", 1), Gen3PlayerAvatar.Flag.DASH], str(id))
		objects.camera.grid.set_metatile_entry(12, 16, 0x3400)
		_field_frames(avatar, 0, 8)
		var bumps: Array = _field_frames(avatar, Gen3Bike.KEY_DOWN, 2)
		assert_eq([bumps, player.movement_action], [[{"kind": "sound", "name": "wall_hit"}],
			avatar.action(&"in_place_slow", 1)], str(id))
		objects.camera.grid.set_metatile_entry(12, 16, 0x3000)
		_field_frames(avatar, Gen3Bike.KEY_DOWN, 1)
		assert_eq(player.movement_action == avatar.action(&"walk_normal", 1), id == RomRegistry.EMERALD,
			"%s: an opened cell interrupts Emerald's bump" % id)
		_field_frames(avatar, 0, 40)
		objects.camera.grid.set_metatile_entry(player.current.x, player.current.y + 1, 0x3400)
		player.current_behavior = 0x65
		assert_eq(_field_frames(avatar, Gen3Bike.KEY_DOWN, 1), [], "%s: no bump sound on a south arrow warp" % id)
		_field_frames(avatar, Gen3Bike.KEY_LEFT, 1)
		assert_eq(player.movement_action, avatar.action(&"walk_normal", 3), "%s: a new direction breaks the bump" % id)


## Ice slides in the movement direction until a wall hands the step back to the d-pad; FRLG's spin tiles turn a
## spinning player at each one, with the sound on every step, until the stop tile.
func test_forced_movement_slides_on_ice_and_spins_to_the_stop_tile() -> void:
	for id: StringName in [RomRegistry.EMERALD, RomRegistry.FIRERED]:
		var objects: Gen3ObjectEvents = _field_objects(id)
		var avatar: Gen3PlayerAvatar = Gen3PlayerAvatar.open(objects, Vector2i(12, 12), 1, 0)
		var player: Gen3ObjectEvents.ObjectEvent = avatar.object()
		var grid: Gen3MapGrid = objects.camera.grid
		var ice: int = 0x3023 if id == RomRegistry.FIRERED else 0x3020
		for y: int in [13, 14]:
			grid.set_metatile_entry(12, y, ice)
		grid.set_metatile_entry(12, 15, 0x3400)
		_field_frames(avatar, Gen3Bike.KEY_DOWN, 1)
		_field_frames(avatar, 0, 16)
		var slides: Array = []
		for frame: int in 24:
			_field_frames(avatar, Gen3Bike.KEY_LEFT, 1)
			if player.held_movement_active and player.movement_action not in slides:
				slides.append(player.movement_action)
		assert_eq(player.current, Vector2i(10, 14), str(id))
		assert_eq(slides, [avatar.action(&"walk_fast", 1), avatar.action(&"walk_normal", 3)],
			"%s: one slide, then the wall hands the step back to the d-pad" % id)
		assert_eq(avatar.flags & Gen3PlayerAvatar.Flag.FORCED_MOVE, 0)
	var objects: Gen3ObjectEvents = _field_objects(RomRegistry.FIRERED)
	var spinner: Gen3PlayerAvatar = Gen3PlayerAvatar.open(objects, Vector2i(12, 12), 4, 0)
	objects.camera.grid.set_metatile_entry(13, 12, 0x3057)
	objects.camera.grid.set_metatile_entry(13, 14, 0x3054)
	objects.camera.grid.set_metatile_entry(15, 14, 0x3058)
	var sounds: Array = []
	var actions: Array = []
	for frame: int in 60:
		sounds.append_array(_field_frames(spinner, Gen3Bike.KEY_RIGHT if frame == 0 else 0, 1))
		if actions.is_empty() or actions[-1] != spinner.object().movement_action:
			actions.append(spinner.object().movement_action)
	assert_eq(spinner.object().current, Vector2i(15, 14))
	assert_eq(sounds.count({"kind": "sound", "name": "m_razor_wind2"}), 4, "a sound for each spin step")
	assert_eq(actions.filter(func(action: int) -> bool: return action >= 0), [0x13, 0x94, 0x97, 0x03])


## A secret base jump mat hops the player twice in place, then hands control back through the transition flags;
## the spin mat turns it four laps, pausing longer after each, then backs it off the way it came.
func test_secret_base_mats_hop_twice_and_spin_four_laps() -> void:
	for id: StringName in [RomRegistry.RUBY, RomRegistry.EMERALD]:
		var objects: Gen3ObjectEvents = _field_objects(id)
		var avatar: Gen3PlayerAvatar = Gen3PlayerAvatar.open(objects, Vector2i(12, 12), 1, 0)
		objects.camera.grid.set_metatile_entry(12, 13, 0x30BB)
		var hops: Array = _field_frames(avatar, Gen3Bike.KEY_DOWN, 1)
		hops.append_array(_field_frames(avatar, 0, 60))
		assert_eq(hops.count({"kind": "sound", "name": "ledge"}), 2, str(id))
		assert_eq([avatar.task, avatar.prevent_step, avatar.object().current], [Gen3PlayerAvatar.Task.NONE, false,
			Vector2i(12, 13)])
		assert_eq(avatar.flags & Gen3PlayerAvatar.Flag.CONTROLLABLE, Gen3PlayerAvatar.Flag.CONTROLLABLE,
			"the mat returns control")
		objects.camera.grid.set_metatile_entry(12, 14, 0x30BC)
		var spin: Array = _field_frames(avatar, Gen3Bike.KEY_DOWN, 17)
		assert_eq([spin, objects.events.controls_locked], [[{"kind": "sound", "name": "warp_in"}], true])
		var faces: Array = [avatar.object().movement_action]
		var frames: int = 17
		while avatar.task != Gen3PlayerAvatar.Task.NONE and frames < 400:
			_field_frames(avatar, Gen3Bike.KEY_DOWN, 1)
			frames += 1
			if avatar.object().movement_action <= 3 and faces[-1] != avatar.object().movement_action:
				faces.append(avatar.object().movement_action)
		assert_eq(faces, [2, 1, 3, 0, 2, 1, 3, 0, 2, 1, 3, 0, 2, 1, 3, 0, 2, 1], str(id))
		assert_eq([frames, objects.events.controls_locked, avatar.object().movement_action],
			[82, false, avatar.action(&"walk_slow", 2)], str(id))


## `GetMachBikeTransition`: holding a direction climbs through the three paces; letting go rolls on, a pace slower
## each cell, before the bike stands. Riding south on a muddy slope below full speed slides back down.
func test_mach_bike_accelerates_rolls_on_and_slips_on_mud() -> void:
	for id: StringName in [RomRegistry.RUBY, RomRegistry.EMERALD]:
		var objects: Gen3ObjectEvents = _field_objects(id)
		var avatar: Gen3PlayerAvatar = Gen3PlayerAvatar.open(objects, Vector2i(12, 8), 1, 0)
		assert_eq(avatar.bike.get_on_off(Gen3PlayerAvatar.Flag.MACH_BIKE), [{"kind": "cycling_music"}])
		assert_eq([avatar.flags & 0x0F, avatar.object().graphics_id],
			[Gen3PlayerAvatar.Flag.MACH_BIKE, avatar.graphics_for(Gen3PlayerAvatar.State.MACH_BIKE)])
		var paces: Array = []
		for frame: int in 80:
			var cell: Vector2i = avatar.object().current
			_field_frames(avatar, Gen3Bike.KEY_DOWN if frame < 40 else 0, 1)
			if avatar.object().current != cell:
				paces.append(avatar.object().movement_action)
		assert_eq(paces, [0x08, 0x15, 0x2D, 0x2D, 0x2D, 0x2D, 0x2D, 0x15, 0x08], str(id))
		assert_eq([avatar.object().current, avatar.object().movement_action, avatar.bike.speed], [Vector2i(12, 17), 0, 0])
		var muddy: Gen3PlayerAvatar = Gen3PlayerAvatar.open(_field_objects(id), Vector2i(12, 12), 2, 0)
		muddy.bike.get_on_off(Gen3PlayerAvatar.Flag.MACH_BIKE)
		muddy.objects.camera.grid.set_metatile_entry(12, 11, 0x30D0)
		_field_frames(muddy, Gen3Bike.KEY_UP, 24)
		assert_eq([muddy.object().current, muddy.object().movement_action], [Vector2i(12, 12),
			muddy.action(&"walk_fast", 1)], "%s: a slow start slides back off the mud" % id)
		assert_eq(muddy.bike.get_on_off(0), [{"kind": "special_map_music"}])
		assert_eq(muddy.flags & 0x0F, Gen3PlayerAvatar.Flag.ON_FOOT)


## The Acro Bike: B alone pops a wheelie that turns to bunny hops after forty frames; a new direction with B within
## four frames jumps sideways, or turns round in place when it is the opposite way.
func test_acro_bike_wheelies_hops_and_jumps() -> void:
	for id: StringName in [RomRegistry.RUBY, RomRegistry.EMERALD]:
		var objects: Gen3ObjectEvents = _field_objects(id)
		var avatar: Gen3PlayerAvatar = Gen3PlayerAvatar.open(objects, Vector2i(12, 12), 4, 0)
		var wheelie: int = 0x62 if id == RomRegistry.RUBY else 0x64
		avatar.bike.get_on_off(Gen3PlayerAvatar.Flag.ACRO_BIKE)
		_field_frames(avatar, Gen3Bike.KEY_B, 1)
		assert_eq([avatar.object().movement_action, avatar.bike.state], [wheelie + 4 + 3, Gen3Bike.Acro.WHEELIE_STANDING])
		var hops: Array = _field_frames(avatar, Gen3Bike.KEY_B, 41, Gen3Bike.KEY_B)
		assert_eq([avatar.bike.state, avatar.object().movement_action], [Gen3Bike.Acro.BUNNY_HOP, wheelie + 12 + 3])
		assert_eq(hops, [{"kind": "sound", "name": "bike_hop"}])
		_field_frames(avatar, 0, 40)
		assert_eq(avatar.bike.state, Gen3Bike.Acro.NORMAL)
		var jump: Array = _field_frames(avatar, Gen3Bike.KEY_UP | Gen3Bike.KEY_B, 1)
		assert_eq([jump, avatar.object().movement_action, avatar.object().facing_locked],
			[[{"kind": "sound", "name": "bike_hop"}], avatar.action(&"jump", 2), true], str(id))
		_field_frames(avatar, 0, 40)
		assert_eq([avatar.object().current, avatar.object().facing], [Vector2i(12, 11), 4], "a sideways jump faces on")
		_field_frames(avatar, Gen3Bike.KEY_LEFT | Gen3Bike.KEY_B, 1)
		assert_eq(avatar.object().movement_action, 0x4D, "a reversed jump turns round in place")


## FRLG's bike: off B, a pull-down cell rolls it south at the fastest pace, turning south for a frame between cells
## because no input differs from south; B holds it, and the d-pad climbs the road at walking pace. Level ground
## rides at the current's pace, cracked ice at the fast one.
func test_frlg_bike_rolls_down_cycling_road_unless_b_holds_it() -> void:
	var objects: Gen3ObjectEvents = _field_objects(RomRegistry.FIRERED)
	var avatar: Gen3PlayerAvatar = Gen3PlayerAvatar.open(objects, Vector2i(12, 12), 2, 0)
	var grid: Gen3MapGrid = objects.camera.grid
	for y: int in range(8, 16):
		grid.set_metatile_entry(12, y, 0x30D0)
	avatar.bike.get_on_off(Gen3PlayerAvatar.Flag.MACH_BIKE)
	_field_frames(avatar, Gen3Bike.KEY_B, 20)
	assert_eq(avatar.object().current, Vector2i(12, 12), "B holds the bike on the slope")
	_field_frames(avatar, Gen3Bike.KEY_UP | Gen3Bike.KEY_B, 1)
	assert_eq([avatar.object().current, avatar.object().movement_action],
		[Vector2i(12, 11), avatar.action(&"walk_normal", 2)])
	_field_frames(avatar, 0, 16)
	_field_frames(avatar, 0, 1)
	assert_eq(avatar.object().movement_action, avatar.action(&"walk_faster", 1))
	_field_frames(avatar, 0, 12)
	assert_eq(avatar.object().current, Vector2i(12, 14), "each pulled cell faces south again for a frame")
	var rider: Gen3PlayerAvatar = Gen3PlayerAvatar.open(_field_objects(RomRegistry.FIRERED), Vector2i(12, 12), 4, 0)
	rider.bike.get_on_off(Gen3PlayerAvatar.Flag.MACH_BIKE)
	rider.objects.camera.grid.set_metatile_entry(13, 12, 0x3027)
	_field_frames(rider, Gen3Bike.KEY_RIGHT, 1)
	assert_eq(rider.object().movement_action, rider.action(&"walk_fast", 4), "cracked ice rides fast")
	_field_frames(rider, Gen3Bike.KEY_RIGHT, 8)
	assert_eq(rider.object().movement_action, rider.action(&"ride_current", 4))


## The field's frame: `DoCB1_Overworld`'s input, then `CB2_Overworld`'s tasks and objects, holding [param held].
func _field_frames(avatar: Gen3PlayerAvatar, held: int, frames: int, previous: int = 0) -> Array:
	var requests: Array = []
	for frame: int in frames:
		avatar.update_tile_state()
		requests.append_array(avatar.step(Gen3Bike.dpad_direction(held), held & ~previous, held))
		previous = held
		requests.append_array(avatar.step_movement_tasks())
		requests.append_array(avatar.objects.step_movements(avatar.flags & Gen3PlayerAvatar.Flag.DASH != 0,
			avatar.tile_state == Gen3PlayerAvatar.Tile.CENTER))
	return requests.filter(func(request: Dictionary) -> bool: return request["kind"] == "sound")


## The ARM lookup uses active local IDs, not the player bit or map identity;
## nearest-axis facing and unconditional coordinate shifts both corrupt it.
## Isolated action traces have no player and cannot detect these substitutions.
func test_contextual_facing_matches_cartridge_lookup_and_axis_priority() -> void:
	for id: StringName in [RomRegistry.RUBY, RomRegistry.SAPPHIRE, RomRegistry.FIRERED,
			RomRegistry.LEAFGREEN, RomRegistry.EMERALD]:
		assert_eq(_context_facing_trace(id).sha1_text(), "42f8b1b53021ea18a3e0f8d3c5869651ddf336f3", str(id))


func _context_facing_trace(id: StringName) -> String:
	var field: Gen3ObjectEvents = _field_objects(id)
	for entry: Vector2i in [Vector2i(7, 2), Vector2i(9, 3), Vector2i(10, 4)]:
		field.camera.data._world_scripts["movement_types"][entry.x]["facing"] = entry.y
	var objects := Gen3ObjectEvents.new(field.camera, field.events)
	var actions: Array = [0x4A, 0x4B, 0x5A] if objects._frlg else [0x3E, 0x3F, 0x4E]
	var lines := PackedStringArray()
	for mode: int in 3:
		for locked: int in 2:
			for presence: int in 4:
				for type: int in [0, 7, 8, 9, 10]:
					for dx: int in range(-2, 3):
						for dy: int in range(-2, 3):
							lines.append_array(_context_frames(objects, int(actions[mode]),
								[mode, locked, presence, type, dx, dy]))
	return "\n".join(lines) + "\n"


func _context_frames(objects: Gen3ObjectEvents, action: int, setup: Array) -> PackedStringArray:
	var object := Gen3ObjectEvents.ObjectEvent.new()
	object.active = true
	object.local_id = 42
	object.map_number = 7
	object.map_group = 9
	object.movement_type = int(setup[3])
	object.current = Vector2i(12, 12)
	object.previous = Vector2i(11, 12)
	object.pixel_position = object.current * 16
	object.facing = 4
	object.movement_direction = 4
	object.facing_locked = int(setup[1]) != 0
	objects.objects[0] = object
	var player := Gen3ObjectEvents.ObjectEvent.new()
	player.active = int(setup[2]) in [1, 3]
	player.is_player = int(setup[2]) == 3
	player.local_id = 42 if player.is_player else Gen3ObjectEvents.LOCALID_PLAYER
	player.map_number = 33
	player.map_group = 44
	player.current = object.current + Vector2i(int(setup[4]), int(setup[5]))
	objects.objects[1] = player
	objects.set_held_movement(object, action)
	var lines := PackedStringArray()
	for frame: int in range(1, 3):
		objects.step_movements()
		lines.append(",".join(setup + [frame, object.current.x, object.current.y,
			object.previous.x, object.previous.y, 0, 0, 0, object.facing, object.movement_direction,
			object.previous_movement_direction, int(object.facing_locked), int(object.held_movement_finished),
			0, 0, 0, -1, 0, 0, 0]))
	return lines


## `InitJumpRegular` starts FLDEFF_SHADOW once per jump for the drawing host and
## clears `hasShadow` on landing; `InitJumpSpecial` starts none. The ARM-pinned
## movement streams leave the shadow out, so only this asserts it.
func test_regular_jumps_start_one_shadow_and_clear_it_on_landing() -> void:
	for id: StringName in [RomRegistry.RUBY, RomRegistry.FIRERED]:
		var objects: Gen3ObjectEvents = _field_objects(id)
		var object := Gen3ObjectEvents.ObjectEvent.new()
		object.active = true
		object.local_id = 3
		object.current = Vector2i(12, 12)
		object.facing = Gen3ObjectEvents.Direction.EAST
		objects.objects[0] = object
		var frlg: bool = id == RomRegistry.FIRERED
		for action: int in [0x0F + 8 * int(frlg), 0x46 + 12 * int(frlg), 0x3D + 12 * int(frlg)]:
			Gen3ObjectEvents.clear_held_movement(object)
			objects.set_held_movement(object, action)
			var shadows: Array = []
			var shadowed: bool = false
			while not object.held_movement_finished:
				shadows.append_array(objects.step_movements().filter(func(request: Dictionary) -> bool:
					return request["kind"] == "field_effect" and request.get("effect_id", -1) == Gen3ObjectEvents.FLDEFF_SHADOW))
				shadowed = shadowed or object.has_shadow
			var special: bool = action == 0x3D + 12 * int(frlg)
			assert_eq(shadows.size(), 0 if special else 1, "%s %02X" % [id, action])
			assert_eq(shadowed, not special)
			assert_false(object.has_shadow)
		assert_eq(objects.step_movements().size(), 0)


## Follow the real jump input through the effect list: the request-only path never tracked or stopped a shadow.
func test_jump_shadow_lifetime_follows_identity_and_terrain() -> void:
	for id: StringName in [RomRegistry.RUBY, RomRegistry.SAPPHIRE, RomRegistry.FIRERED,
			RomRegistry.LEAFGREEN, RomRegistry.EMERALD]:
		var objects: Gen3ObjectEvents = _field_objects(id)
		var object := Gen3ObjectEvents.ObjectEvent.new()
		object.active = true
		object.local_id = 3
		object.current = Vector2i(12, 12)
		object.previous = object.current
		objects.objects[0] = object
		objects.set_held_movement(object, 0x17 if id in [RomRegistry.FIRERED, RomRegistry.LEAFGREEN] else 0x0F)
		objects.step_movements()
		assert_true(objects.field_effect_active(Gen3ObjectEvents.FLDEFF_SHADOW), str(id))
		while not object.held_movement_finished:
			objects.step_movements()
		assert_false(objects.field_effect_active(Gen3ObjectEvents.FLDEFF_SHADOW), str(id))
		for probe: Array in [[2, 0, false], [0, 2, true], [0, 0x16, false], [0x17, 0, true],
				[0xD1, 0, id in [RomRegistry.RUBY, RomRegistry.SAPPHIRE, RomRegistry.EMERALD]],
				[0x6F, 0, id in [RomRegistry.FIRERED, RomRegistry.LEAFGREEN]]]:
			object.has_shadow = true
			object.current_behavior = int(probe[0])
			object.previous_behavior = int(probe[1])
			var requests: Array = []
			objects.start_effect_sprite(object, 0, Gen3ObjectEvents.FLDEFF_SHADOW, -1, true, requests)
			objects.step_movements()
			assert_eq(objects.field_effect_active(Gen3ObjectEvents.FLDEFF_SHADOW), probe[2], "%s %s" % [id, probe])
			object.active = false
			objects.step_movements()
			assert_false(objects.field_effect_active(Gen3ObjectEvents.FLDEFF_SHADOW))
			object.active = true


## The shadow follows ground position without x2/y2 or visibility, keeps its spawn size, and sorts with objects.
## Existing movement tests see requests only; the BG compositor test supplies OAM rather than building it.
func test_shadow_oam_tracks_ground_and_keeps_spawn_geometry() -> void:
	var objects: Gen3ObjectEvents = _field_objects(RomRegistry.EMERALD)
	var data: GameData = objects.camera.data
	data._sections["gba_graphics"] = true
	var tiles := PackedByteArray()
	tiles.resize(32)
	tiles.fill(0x11)
	data._world_tilesets = {"sprite_images": {"1": {"bytes": tiles}}}
	data._world_scripts["sprite_images"] = {"5": [[1, 32]]}
	data._world_scripts["shadow_templates"] = [{"width": 8, "height": 8, "images": 5}]
	data._world_scripts["object_graphics"] = [{"width": 16, "height": 32, "shadow_size": 0,
		"anims": 0, "oam": {"shape": 2, "size": 2}, "subsprite_tables": 0}]
	data._world_scripts["sprite_anims"] = {}
	var tall: Dictionary = data._world_scripts["object_graphics"][0].duplicate(true)
	tall["height"] = 64
	tall["shadow_size"] = 3
	data._world_scripts["object_graphics"].append(tall)
	var object := Gen3ObjectEvents.ObjectEvent.new()
	object.active = true
	object.local_id = 3
	object.pixel_position = Vector2i(80, 80)
	object.current = Vector2i(6, 5)
	object.priority = 2
	object.subpriority = 149
	object.fixed_priority = true
	object.has_shadow = true
	object.trigger_ground_effects = false
	object.frozen = true
	object.anim.tiles = [1, 32]
	object.jump_y = -12
	object.x2 = 7
	objects.objects[0] = object
	var requests: Array = []
	objects.start_effect_sprite(object, 0, Gen3ObjectEvents.FLDEFF_SHADOW, -1, true, requests)
	objects.step_movements()
	var entries: Array = objects.sprites.oam(objects, Vector2i.ZERO)
	assert_eq(entries.size(), 2)
	assert_eq([entries[0]["x"], entries[0]["y"], entries[0]["size"], entries[0]["palette"], entries[0]["tiles"]],
		[84, 88, Vector2i(8, 8), 0, tiles])
	object.invisible = true
	object.pixel_position += Vector2i(16, 8)
	objects.step_movements()
	entries = objects.sprites.oam(objects, Vector2i.ZERO)
	assert_eq(entries.size(), 1)
	assert_eq([entries[0]["x"], entries[0]["y"]], [100, 96])
	objects.set_graphics_id(object, 1)
	entries = objects.sprites.oam(objects, Vector2i.ZERO)
	assert_eq([entries[0]["y"], entries[0]["size"]], [72, Vector2i(8, 8)])
	objects.remove(object.local_id, object.map_number, object.map_group)
	objects.step_movements()
	assert_true(objects.sprites.oam(objects, Vector2i.ZERO).is_empty())


## `UpdateObjectEventElevationAndPriority` returns before `ObjectEventUpdateElevation` under a
## fixed priority, so a fixed object keeps its elevation and OAM priority across a step onto
## another level while a free one takes the cell's.
func test_fixed_priority_skips_the_ground_elevation_and_priority_update() -> void:
	for id: StringName in [RomRegistry.RUBY, RomRegistry.FIRERED, RomRegistry.EMERALD]:
		for fixed: bool in [false, true]:
			var objects: Gen3ObjectEvents = _field_objects(id)
			objects.camera.grid.blocks[12 * 32 + 13] = 0x4000
			var object := Gen3ObjectEvents.ObjectEvent.new()
			object.active = true
			object.current = Vector2i(12, 12)
			object.previous = object.current
			object.current_elevation = 3
			object.previous_elevation = 3
			object.fixed_priority = fixed
			objects.objects[0] = object
			var walk: int = 0x10 if id == RomRegistry.FIRERED else 0x08
			objects.set_held_movement(object, Gen3ObjectEvents.direction_action(walk, Gen3ObjectEvents.Direction.EAST))
			while not object.held_movement_finished:
				objects.step_movements()
			assert_eq([object.current, object.current_elevation, object.previous_elevation, object.priority],
				[Vector2i(13, 12), 3 if fixed else 4, 3 if fixed else 4, 2 if fixed else 1], "%s %s" % [id, fixed])


## The OBJ layer takes each pixel from the first OAM entry with one there and only then
## weighs that entry's priority against the BG, so a later entry with the better priority
## stays behind it. Composing the layer by priority would draw the later one in front.
func test_first_oam_entry_owns_a_pixel_whatever_the_priorities() -> void:
	var grid: Gen3MapGrid = _field_objects(RomRegistry.EMERALD).camera.grid
	grid._layer_types.resize(1024)
	grid._layer_types.fill(Gen3FieldVram.LAYER_TYPES)
	var vram := Gen3FieldVram.new()
	vram.palette = Gen3Palette.new()
	vram.palette.load(PackedByteArray([0, 0, 0x1F, 0, 0, 0x7C]), Gen3Palette.OBJ_OFFSET)
	var oam: Array = []
	for entry: Array in [[0, 3, 0x11], [4, 0, 0x22]]:
		var tiles := PackedByteArray()
		tiles.resize(GbaTiles.TILE_BYTES)
		tiles.fill(entry[2])
		oam.append({"x": entry[0], "y": entry[0], "size": Vector2i(8, 8), "flip": Vector2i.ZERO,
			"priority": entry[1], "palette": 0, "tiles": tiles})
	var image: Image = vram.draw_screen(grid, Vector2i.ZERO, Vector2i(16, 16), oam)
	assert_eq([image.get_pixel(5, 5), image.get_pixel(10, 10), image.get_pixel(14, 2)],
		[PokePalette.from_packed(0x001F), PokePalette.from_packed(0x7C00), PokePalette.from_packed(0)])


## The field's BLDCNT names the BG layers and OBJ as second targets and nothing as first, so only a
## semi-transparent sprite (the fogs, clouds, ash and sandstorm) blends, by BLDALPHA with each coefficient held
## at 16, and over the backdrop it draws as it is. No other test composes one: dropping the blend, blending over
## the backdrop or reading the ash's BLDALPHA_BLEND(64, 63) as 31 sixteenths would each pass the rest.
func test_semi_transparent_sprites_blend_with_the_bg_layer_under_them() -> void:
	var grid: Gen3MapGrid = _field_objects(RomRegistry.EMERALD).camera.grid
	grid.blocks[1] = 0x3001
	grid._layer_types.resize(1024)
	grid._layer_types.fill(Gen3FieldVram.LAYER_TYPES)
	grid._layer_types[0] = 1
	var metatiles := PackedByteArray()
	metatiles.resize(32)
	grid.primary = {"metatile_count": 2, "metatiles": {"bytes": metatiles},
		"attributes": {"bytes": PackedByteArray([0, 0, 0, 0])}, "attribute_size": 2}
	var vram := Gen3FieldVram.new()
	vram.palette = Gen3Palette.new()
	vram.palette.load(PackedByteArray([0, 0, 0, 0x28]), 0)
	vram.palette.load(PackedByteArray([0, 0, 0x1F, 0]), Gen3Palette.OBJ_OFFSET)
	vram.tiles.resize(Gen3FieldVram.TILE_COUNT * GbaTiles.TILE_BYTES)
	vram.tiles.fill(0x11)
	var oam: Array = []
	for entry: Array in [[0, 0, true], [16, 0, true], [8, 8, false]]:
		var tiles := PackedByteArray()
		tiles.resize(GbaTiles.TILE_BYTES)
		tiles.fill(0x11)
		oam.append({"x": entry[0], "y": entry[1], "size": Vector2i(8, 8), "flip": Vector2i.ZERO, "priority": 1,
			"palette": 0, "tiles": tiles, "blend": entry[2]})
	var fog: Image = vram.draw_screen(grid, Vector2i.ZERO, Vector2i(32, 16), oam, 12 | 8 << 8)
	var ash: Image = vram.draw_screen(grid, Vector2i.ZERO, Vector2i(32, 16), oam, 63 << 8 | 64)
	var drawn: Array = [fog.get_pixel(2, 2), fog.get_pixel(18, 2), fog.get_pixel(10, 10), ash.get_pixel(2, 2)]
	var wanted: Array = [23 | 5 << 10, 0x001F, 0x001F, 10 << 10]
	assert_eq(drawn.map(func(color: Color) -> int: return color.to_rgba32()),
		wanted.map(func(color: int) -> int: return PokePalette.from_packed(color).to_rgba32()))


## State actions must survive hold clearing without freeing an invisible NPC's
## collision cells; emotes identify it once rather than repeating on each frame.
## Isolated frame traces reset state before every action and use identity zero.
func test_instant_actions_persist_without_changing_occupancy_or_repeating_emotes() -> void:
	for id: StringName in [RomRegistry.RUBY, RomRegistry.SAPPHIRE, RomRegistry.FIRERED,
			RomRegistry.LEAFGREEN, RomRegistry.EMERALD]:
		var objects: Gen3ObjectEvents = _field_objects(id)
		var template: Dictionary = Gen3ObjectEvents.EMPTY_TEMPLATE.duplicate()
		template.merge({"local_id": 42, "x": 5, "y": 5}, true)
		var object: Gen3ObjectEvents.ObjectEvent = objects.objects[objects.spawn(template, 7, 9)]
		var offset: int = 12 if objects._frlg else 0
		for action: int in [0x54 + offset, 0x51 + offset, 0x5C + (14 if objects._frlg else 0)]:
			assert_false(objects.set_held_movement(object, action))
			objects.step_movements()
			assert_eq(Gen3ObjectEvents.clear_held_movement_if_finished(object), 1)
		assert_true(object.invisible)
		assert_true(object.disable_jump_landing_effect)
		assert_true(object.fixed_priority)
		var probe := Gen3ObjectEvents.ObjectEvent.new()
		assert_eq(objects.collision_at(probe, 12, 12, 4), Gen3ObjectEvents.Collision.OBJECT_EVENT)
		assert_false(objects.set_held_movement(object, 0x56 + offset))
		assert_eq(objects.step_movements(), [{"kind": "field_effect", "effect_id": 0,
			"object_id": 0, "local_id": 42, "map_number": 7, "map_group": 9}])
		assert_eq(objects.step_movements(), [])
		assert_true(object.held_movement_active)
		Gen3ObjectEvents.clear_held_movement_if_finished(object)
		for action: int in [0x55 + offset, 0x50 + offset, 0x5D + (14 if objects._frlg else 0)]:
			assert_false(objects.set_held_movement(object, action))
			objects.step_movements()
			Gen3ObjectEvents.clear_held_movement_if_finished(object)
		assert_false(object.invisible)
		assert_false(object.disable_jump_landing_effect)
		assert_false(object.fixed_priority)
		assert_eq(object.current, Vector2i(12, 12))
		assert_eq(object.previous, Vector2i(12, 12))


## Movement traces only see effect requests. The icon must bounce above even an invisible jumping object,
## animate through the shared image clock, reserve its own sprite slot and disappear after its last frame.
func test_emote_movement_draws_and_releases_its_bouncing_sprite() -> void:
	for id: StringName in [RomRegistry.RUBY, RomRegistry.FIRERED, RomRegistry.EMERALD]:
		var objects: Gen3ObjectEvents = _field_objects(id)
		var data: GameData = objects.camera.data
		data._sections["gba_graphics"] = true
		var first := PackedByteArray()
		first.resize(128)
		first.fill(0x11)
		var last := first.duplicate()
		last.fill(0x22)
		data._world_tilesets = {"sprite_images": {"1": {"bytes": first}, "2": {"bytes": last}}}
		data._world_scripts["sprite_images"] = {"5": [[1, 128], [2, 128]]}
		data._world_scripts["sprite_anims"] = {}
		data._world_scripts["icon_templates"] = {"0": {"width": 16, "height": 16, "images": 5,
			"anims": [[0x40000, 0x380001, Gen3SpriteAnim.END]], "anim": 0, "palette": 0}}
		data._world_scripts["object_graphics"] = [{"width": 16, "height": 32, "anims": 0}]
		var object := Gen3ObjectEvents.ObjectEvent.new()
		object.active = true
		object.local_id = 3
		object.pixel_position = Vector2i(80, 80)
		object.current = Vector2i(12, 12)
		object.previous = object.current
		object.trigger_ground_effects = false
		object.invisible = true
		object.frozen = true
		object.jump_y = -12
		object.x2 = 7
		objects.objects[0] = object
		objects.set_held_movement(object, 0x62 if objects._frlg else 0x56)
		objects.step_movements()
		assert_eq(objects.sprites.effect_slot(), 60, str(id))
		var out: Array = objects.sprites.oam(objects, Vector2i.ZERO)
		assert_eq(out.size(), 1)
		if out.is_empty():
			continue
		assert_eq([out[0]["x"], out[0]["y"], out[0]["palette"], out[0]["tiles"]], [87, 39, 0, first])
		for frame: int in 4:
			objects.step_movements()
		out = objects.sprites.oam(objects, Vector2i(16, 8))
		assert_eq([out[0]["x"], out[0]["y"], out[0]["tiles"]], [71, 21, last])
		for frame: int in 56:
			objects.step_movements()
		assert_eq(objects.sprites.oam(objects, Vector2i.ZERO).size(), 1)
		objects.step_movements()
		assert_true(objects.sprites.oam(objects, Vector2i.ZERO).is_empty())
		assert_eq(objects.sprites.effect_slot(), 61)


## Grass remains on an occupied tile after its anim ends, then retires after departure or terrain change.
## Request-only movement traces miss lifetime, palette allocation and the actual OAM image.
func test_grass_keeps_its_last_image_until_departure_and_releases_shared_palette() -> void:
	for id: StringName in [RomRegistry.RUBY, RomRegistry.FIRERED, RomRegistry.EMERALD]:
		for behavior: int in ([2, 0x1D1] if id == RomRegistry.FIRERED else [2, 3]):
			var objects: Gen3ObjectEvents = _grass_objects(id, behavior)
			var object: Gen3ObjectEvents.ObjectEvent = objects.objects[0]
			objects.step_movements()
			assert_eq(objects.sprites.effects.size(), 1, str(id))
			if objects.sprites.effects.is_empty():
				continue
			var effect: Dictionary = objects.sprites.effects[0]
			var anim: Gen3SpriteAnim = effect["anim"]
			assert_eq(anim.image, 0, "spawn seeks the settled image")
			assert_eq(effect["palette"], 12, "grass allocates its tagged palette on every engine")
			for frame: int in 60:
				objects.step_movements()
			assert_true(anim.ended)
			assert_eq(objects.sprites.effects.size(), 1)
			var out: Array = objects.sprites.oam(objects, objects.camera.screen_origin())
			assert_eq(out.size(), 1)
			assert_eq([out[0]["x"], out[0]["y"], out[0]["size"]], [192, 152, Vector2i(16, 16)])
			object.current += Vector2i.RIGHT
			objects.step_movements()
			assert_eq(objects.sprites.effects.size(), 1, "previous cell still occupies the grass")
			object.previous = object.current
			objects.step_movements()
			assert_eq(objects.sprites.effects.size(), 1, "departure is latched before the next stop check")
			objects.step_movements()
			assert_true(objects.sprites.effects.is_empty())
			assert_eq(objects.sprites.palette.sprite_index(0x1005), 0xFF)
			object.current = Vector2i(12, 12)
			object.previous = object.current
			object.trigger_ground_effects = true
			objects.step_movements()
			objects.camera.grid.set_metatile_entry(12, 12, 0x3000)
			objects.step_movements()
			assert_true(objects.sprites.effects.is_empty(), "a cut tile stops grass even while occupied")
			objects.camera.grid.set_metatile_entry(13, 12, 0x3000 | behavior)
			objects.set_held_movement(object, 0x13 if objects._frlg else 0x0B)
			objects.step_movements()
			anim = objects.sprites.effects[0]["anim"]
			assert_eq(anim.image, 1, "entering grass starts the rustle rather than seeking the settled image")


func test_grass_jump_landing_and_covering_filter_follow_the_held_movement() -> void:
	for id: StringName in [RomRegistry.RUBY, RomRegistry.FIRERED, RomRegistry.EMERALD]:
		for mode: int in 4:
			if mode == 3 and id == RomRegistry.FIRERED:
				continue
			var behavior: int = 3 if mode == 3 else 2
			var objects: Gen3ObjectEvents = _grass_objects(id, behavior)
			var object: Gen3ObjectEvents.ObjectEvent = objects.objects[0]
			object.trigger_ground_effects = false
			object.disable_jump_landing_effect = mode == 1
			objects.camera.grid.set_metatile_entry(13, 12, 0x3000 | behavior)
			var action: int = 0x3D if mode == 2 else 0x45
			objects.set_held_movement(object, action + (12 if objects._frlg else 0))
			for frame: int in (31 if mode == 2 else 15):
				objects.step_movements()
				assert_false(objects.field_effect_active(4), "takeoff must not shake the landing tile")
			objects.step_movements()
			assert_eq(objects.field_effect_active(12), mode == 0, "%s mode %d" % [id, mode])
			assert_eq(objects.field_effect_active(18), mode == 3)
			assert_eq(objects.field_effect_active(4), mode == 0)
			assert_eq(objects.field_effect_active(17), mode == 3, "long grass is not filtered at takeoff")
			for frame: int in 60:
				objects.step_movements()
			assert_false(objects.field_effect_active(12) or objects.field_effect_active(18))
			assert_eq(objects.field_effect_active(4), mode == 0, "a finished held jump never repeats its landing")


## DoFlaggedGroundEffects gates every effect for Mew, while terrain flags still latch on hidden steps.
## Copy-player traces test movement choices, not grass or reflection sprites.
func test_mew_ground_effect_gate_covers_grass_and_reflections() -> void:
	for steps: int in [0, 1, 4, 0xFFFF]:
		for behavior: int in [2, 7]:
			var objects: Gen3ObjectEvents = _grass_objects(RomRegistry.EMERALD, behavior)
			objects.camera.group = 26
			objects.camera.number = 57
			var object: Gen3ObjectEvents.ObjectEvent = objects.objects[0]
			object.graphics_id = 229
			objects._graphics[229] = {"width": 16, "height": 32}
			objects.events.var_set(Gen3ObjectEvents.VAR_FARAWAY_ISLAND_STEP_COUNTER, steps)
			objects.camera.grid.set_metatile_entry(12, 13, 0x3010)
			objects.step_movements()
			var visible: bool = steps in [0, 4]
			assert_eq(objects.field_effect_active(4 if behavior == 2 else 41), visible, str(steps))
			assert_eq(objects.sprites.reflections.size(), int(visible))
			assert_true(object.has_reflection, "terrain state updates before Mew's display gate")
			assert_eq(object.in_short_grass, behavior == 7, "the short-grass latch also precedes that gate")


## The linked overlay survives animation end, restarts on pos1 motion and stops at terrain/jump boundaries.
## Tile-anchored grass cases never exercise the linked sprite callback or Hoenn-only terrain predicate.
func test_short_grass_follows_steps_restarts_and_hides_with_its_object() -> void:
	for id: StringName in [RomRegistry.RUBY, RomRegistry.SAPPHIRE, RomRegistry.EMERALD,
			RomRegistry.FIRERED, RomRegistry.LEAFGREEN]:
		var objects: Gen3ObjectEvents = _grass_objects(id, 7)
		var object: Gen3ObjectEvents.ObjectEvent = objects.objects[0]
		objects.step_movements()
		assert_eq(objects.field_effect_active(41), not objects._frlg, str(id))
		if objects._frlg:
			continue
		var effect: Dictionary = objects.sprites.effects[0]
		var anim: Gen3SpriteAnim = effect["anim"]
		for frame: int in 12:
			objects.step_movements()
		assert_true(anim.ended)
		var out: Array = objects.sprites.oam(objects, objects.camera.screen_origin())
		assert_eq([out[0]["x"], out[0]["y"], out[0]["priority"]], [192, 152, object.priority])
		object.x2 = 6
		object.jump_y = -10
		objects.step_movements()
		assert_true(anim.ended, "pos2 offsets never restart the linked grass")
		assert_eq(objects.sprites.oam(objects, objects.camera.screen_origin())[0]["x"], 192)
		object.x2 = 0
		object.jump_y = 0
		objects.camera.grid.set_metatile_entry(13, 12, 0x3007)
		objects.set_held_movement(object, 0x0B)
		objects.step_movements()
		assert_false(anim.ended, "moving inside short grass restarts its ended animation")
		assert_eq(anim.image, 0)
		assert_eq(objects.sprites.effects.size(), 1, "the terrain latch prevents duplicates")
		assert_eq(effect["subpriority"], (object.subpriority - 1) & 0xFF)
		object.invisible = true
		objects.step_movements()
		assert_true(objects.sprites.oam(objects, objects.camera.screen_origin()).is_empty())
		object.invisible = false
		for frame: int in 16:
			objects.step_movements()
		Gen3ObjectEvents.clear_held_movement(object)
		objects.set_held_movement(object, 0x0B)
		objects.step_movements()
		assert_false(objects.field_effect_active(41), "leaving short grass stops on begin-step")
		assert_eq(objects.sprites.palette.sprite_index(0x1005), 0xFF)
		for frame: int in 15:
			objects.step_movements()
		Gen3ObjectEvents.clear_held_movement(object)
		objects.set_held_movement(object, 0x0A)
		for frame: int in 15:
			objects.step_movements()
			assert_false(objects.field_effect_active(41), "entry waits until both occupied cells are short grass")
		objects.step_movements()
		assert_true(objects.field_effect_active(41))


func test_short_grass_covering_filter_stops_at_takeoff_and_restarts_on_landing() -> void:
	for id: StringName in [RomRegistry.RUBY, RomRegistry.EMERALD]:
		var objects: Gen3ObjectEvents = _landing_objects(id, 7)
		var object: Gen3ObjectEvents.ObjectEvent = objects.objects[0]
		objects.step_movements()
		objects.camera.grid.set_metatile_entry(13, 12, 0x3007)
		objects.set_held_movement(object, 0x45)
		objects.step_movements()
		assert_false(object.in_short_grass)
		assert_false(objects.field_effect_active(41))
		for frame: int in 14:
			objects.step_movements()
		var effects: Array = objects.step_movements().filter(func(request: Dictionary) -> bool:
			return request["kind"] == "field_effect")
		assert_eq(effects.map(func(request: Dictionary) -> int: return int(request["effect_id"])), [10, 41],
			"landing dust reserves its sprite and palette before the short-grass overlay")
		assert_true(object.in_short_grass)
		assert_true(objects.field_effect_active(41), "finish-step rechecks both occupied cells")
		object.active = false
		objects.step_movements()
		assert_false(objects.field_effect_active(41), "a removed identity releases the linked effect")


## OAM masks distant coordinates back onto the display unless field effects apply their own visibility gate.
## Existing grass screenshots stay near the camera and miss the wrap through both hardware coordinate masks.
func test_map_effects_outside_the_camera_do_not_wrap_back_onto_the_screen() -> void:
	for behavior: int in [2, 3, 7, 0, 0x10, 0x14, 0x16, -1]:
		var objects: Gen3ObjectEvents = _landing_objects(RomRegistry.EMERALD, maxi(behavior, 0))
		var object: Gen3ObjectEvents.ObjectEvent = objects.objects[0]
		for row: Dictionary in objects.camera.data._world_scripts["map_effect_templates"].values():
			row["anims"] = [[0x80000, 0x80001, 0xFFFF]]
		objects.step_movements()
		if behavior == -1:
			objects.start_effect_sprite(object, 0, 49, -1, false, [])
			objects.step_movements()
		elif behavior != 7:
			objects.camera.grid.set_metatile_entry(13, 12, 0x3000 | behavior)
			objects.set_held_movement(object, 0x45)
			for frame: int in 16:
				objects.step_movements()
		var origin: Vector2i = objects.camera.screen_origin()
		assert_false(objects.sprites.oam(objects, origin).is_empty())
		objects.camera.pixel_offset = Vector2i(-512, -256)
		objects.camera.pos = Vector2i(32, 16)
		assert_false(objects.sprites.oam(objects, origin).is_empty(), "visibility waits for the next sprite callback")
		if behavior == 7:
			object.x2 = 512
			object.jump_y = 256
		objects.step_movements()
		assert_true(objects.sprites.oam(objects, origin).is_empty(), "every map effect must cull before OAM wrapping")
		objects.camera.pixel_offset = Vector2i.ZERO
		objects.camera.pos = Vector2i.ZERO
		object.x2 = 0
		object.jump_y = 0
		objects.step_movements()
		assert_false(objects.sprites.oam(objects, origin).is_empty(), "offscreen culling never destroys a live effect")


## Held jumps must select the terrain's impact and draw it through END; grass-only cases miss water and dust.
func test_jump_impacts_select_terrain_and_outlive_the_jumper() -> void:
	for id: StringName in [RomRegistry.RUBY, RomRegistry.SAPPHIRE, RomRegistry.FIRERED,
			RomRegistry.LEAFGREEN, RomRegistry.EMERALD]:
		for behavior: int in [0, 0x16, 0x10, 0x17, 0x1B, 0x1C, 0x110, 0x116]:
			var objects: Gen3ObjectEvents = _landing_objects(id, behavior)
			objects.camera.grid.set_metatile_entry(13, 12, 0x3000 | behavior)
			var object: Gen3ObjectEvents.ObjectEvent = objects.objects[0]
			object.trigger_ground_effects = false
			objects.set_held_movement(object, 0x45 + (12 if objects._frlg else 0))
			for frame: int in 15:
				objects.step_movements()
				assert_false(objects.field_effect_active(10) or objects.field_effect_active(14)
					or objects.field_effect_active(16), "impacts start only on landing")
			objects.step_movements()
			var effect: int = 10
			if behavior in [0x10, 0x110]:
				effect = 14
			elif behavior in [0x16, 0x116, 0x17] or (not objects._frlg and behavior in [0x1B, 0x1C]):
				effect = 16
			assert_true(objects.field_effect_active(effect), "%s terrain %x" % [id, behavior])
			var oam: Array = objects.sprites.oam(objects, objects.camera.screen_origin()).filter(
				func(part: Dictionary) -> bool: return part["priority"] == object.priority)
			assert_eq(oam.size(), 2 if objects.field_effect_active(Gen3ObjectEvents.FLDEFF_FEET_IN_FLOWING_WATER) else 1)
			if oam.is_empty():
				continue
			var position: Vector2i = objects.camera.sprite_position(object.current) + objects.camera.sprite_coord_offset()
			assert_eq(Vector2i(oam[0]["x"], oam[0]["y"]), Vector2i(position.x & 511, (position.y + (0 if effect == 14 else 8)) & 255))
			assert_eq(oam[0]["priority"], object.priority)
			object.active = false
			object.current += Vector2i(1, 1)
			for frame: int in 6:
				objects.step_movements()
			assert_true(objects.field_effect_active(effect), "shortened cached animations reach END on pass seven")
			assert_has(oam, objects.sprites.oam(objects, Vector2i.ZERO).filter(
				func(part: Dictionary) -> bool: return part["priority"] == object.priority)[0],
				"impacts remain on their landing cell after the linked water stops")
			objects.step_movements()
			assert_false(objects.field_effect_active(effect), "the callback after END frees the impact")
			assert_false(objects.sprites.palette.sprite_tags.has(12), "the last impact releases its palette")


func test_ripples_start_on_finish_step_and_remain_at_the_sprite_feet_until_end() -> void:
	for id: StringName in [RomRegistry.RUBY, RomRegistry.SAPPHIRE, RomRegistry.FIRERED,
			RomRegistry.LEAFGREEN, RomRegistry.EMERALD]:
		for behavior: int in [0x10, 0x14, 0x16, 0x17, 0x110]:
			var objects: Gen3ObjectEvents = _landing_objects(id, behavior)
			var object: Gen3ObjectEvents.ObjectEvent = objects.objects[0]
			objects.camera.grid.set_metatile_entry(13, 12, 0x3000 | behavior)
			objects.step_movements()
			assert_false(objects.field_effect_active(5), "spawning on water leaves it still")
			objects.set_held_movement(object, 0x13 if objects._frlg else 0x0B)
			for frame: int in 15:
				objects.step_movements()
				assert_false(objects.field_effect_active(5), "ripples wait for the tile center")
			object.x2 = 9
			object.jump_y = -12
			objects.step_movements()
			var expected: bool = behavior != 0x17 and (behavior != 0x14 or not objects._frlg)
			assert_eq(objects.field_effect_active(5), expected, "%s %x" % [id, behavior])
			if not expected or not objects.field_effect_active(5):
				continue
			var effect: Dictionary = objects.sprites.effects.filter(
				func(row: Dictionary) -> bool: return row["request"]["effect_id"] == 5)[0]
			var oam: Array = objects.sprites.oam(objects, objects.camera.screen_origin()).filter(
				func(part: Dictionary) -> bool: return part["priority"] == 3)
			var at: Vector2i = object.pixel_position - objects.camera.screen_origin()
			assert_eq([oam[0]["x"], oam[0]["y"], oam[0]["priority"], effect["subpriority"]],
				[at.x & 511, (at.y + 6) & 255, 3, 151], "pos2 and the object's elevation never displace ripples")
			object.active = false
			object.pixel_position += Vector2i(16, 16)
			for frame: int in 6:
				objects.step_movements()
			assert_true(objects.field_effect_active(5), "END remains drawn until the following callback")
			assert_eq(objects.sprites.oam(objects, Vector2i.ZERO), oam)
			objects.step_movements()
			assert_false(objects.field_effect_active(5))
			assert_eq(objects.sprites.palette.sprite_index(0x1005), 0xFF)


func test_puddle_splashes_follow_pos1_at_step_ends_and_stop_with_the_object() -> void:
	for id: StringName in [RomRegistry.RUBY, RomRegistry.SAPPHIRE, RomRegistry.FIRERED,
			RomRegistry.LEAFGREEN, RomRegistry.EMERALD]:
		var objects: Gen3ObjectEvents = _landing_objects(id, 0x116)
		var object: Gen3ObjectEvents.ObjectEvent = objects.objects[0]
		objects.camera.grid.set_metatile_entry(13, 12, 0x3016)
		objects.camera.grid.set_metatile_entry(14, 12, 0x3016)
		objects.step_movements()
		assert_false(objects.field_effect_active(15), "spawn does not splash")
		objects.set_held_movement(object, 0x13 if objects._frlg else 0x0B)
		var requests: Array = objects.step_movements()
		assert_true(objects.field_effect_active(15), str(id))
		assert_has(requests, {"kind": "sound", "name": "puddle"})
		if not objects.field_effect_active(15):
			continue
		var splash: Dictionary = objects.sprites.effects.filter(
			func(effect: Dictionary) -> bool: return effect["request"]["effect_id"] == 15)[0]
		var priority: int = object.priority
		object.x2 = 9
		object.jump_y = -12
		object.invisible = true
		objects.step_movements()
		var at: Vector2i = object.pixel_position - objects.camera.screen_origin()
		var oam: Array = objects.sprites.oam(objects, objects.camera.screen_origin()).filter(
			func(part: Dictionary) -> bool: return part["priority"] == priority)
		assert_eq([oam[0]["x"], oam[0]["y"], splash["subpriority"]],
			[at.x & 511, (at.y + 8) & 255, 0], "splash ignores pos2 and the parent's invisibility")
		for frame: int in 5:
			objects.step_movements()
		assert_true(objects.field_effect_active(15), "END is drawn until the next callback")
		objects.step_movements()
		assert_false(objects.field_effect_active(15))
		for frame: int in 8:
			objects.step_movements()
		assert_true(objects.field_effect_active(15), "finish-step splashes again")
		object.active = false
		objects.step_movements()
		assert_false(objects.field_effect_active(15), "identity removal stops a linked splash")
		assert_eq(objects.sprites.palette.sprite_index(0x1004), 0xFF)
		object.active = true
		objects.clear_held_movement(object)
		objects.set_held_movement(object, 0x45 + (12 if objects._frlg else 0))
		objects.step_movements()
		assert_true(objects.field_effect_active(15), "jump takeoff keeps the begin-step puddle effect")
		for frame: int in 15:
			objects.step_movements()
		assert_false(objects.field_effect_active(15), "jump landing filters the finish-step splash")
		assert_true(objects.field_effect_active(16))
		objects.clear_held_movement(object)
		objects.set_held_movement(object, 0x13 if objects._frlg else 0x0B)
		objects.step_movements()
		assert_false(objects.field_effect_active(15), "leaving a puddle requires both occupied cells")
		for frame: int in 15:
			objects.step_movements()
		objects.clear_held_movement(object)
		objects.set_held_movement(object, 0x12 if objects._frlg else 0x0A)
		objects.step_movements()
		assert_false(objects.field_effect_active(15), "entering a puddle waits until the tile center")
		for frame: int in 15:
			objects.step_movements()
		assert_true(objects.field_effect_active(15))


func test_flowing_water_latches_follows_and_loops_until_terrain_or_identity_changes() -> void:
	for id: StringName in [RomRegistry.RUBY, RomRegistry.SAPPHIRE, RomRegistry.FIRERED,
			RomRegistry.LEAFGREEN, RomRegistry.EMERALD]:
		for behavior: int in [0x117, 0x1B, 0x1C, 0x74, 0x75, 0x76, 0x77]:
			var objects: Gen3ObjectEvents = _landing_objects(id, behavior)
			var object: Gen3ObjectEvents.ObjectEvent = objects.objects[0]
			objects.camera.grid.set_metatile_entry(13, 12, 0x3017)
			var requests: Array = objects.step_movements()
			var expected: bool = not objects._frlg or behavior == 0x117
			assert_eq(objects.field_effect_active(Gen3ObjectEvents.FLDEFF_FEET_IN_FLOWING_WATER), expected, "%s %x" % [id, behavior])
			if not expected:
				continue
			assert_has(requests, {"kind": "sound", "name": "puddle"})
			var water: Dictionary = objects.sprites.effects.filter(
				func(effect: Dictionary) -> bool: return effect["request"]["effect_id"] == Gen3ObjectEvents.FLDEFF_FEET_IN_FLOWING_WATER)[0]
			assert_eq((water["anim"] as Gen3SpriteAnim).anim_num, 1)
			object.invisible = true
			object.x2 = 11
			object.jump_y = -12
			for frame: int in 64:
				assert_false(objects.step_movements().has({"kind": "sound", "name": "puddle"}))
			assert_eq(objects.sprites.effects.size(), 1, "a stationary object keeps one looping splash")
			assert_eq(water["subpriority"], object.subpriority)
			var at: Vector2i = object.pixel_position - objects.camera.screen_origin()
			var oam: Array = objects.sprites.oam(objects, objects.camera.screen_origin())
			assert_eq([oam[0]["x"], oam[0]["y"]], [at.x & 511, (at.y + 8) & 255])
			objects.set_held_movement(object, 0x13 if objects._frlg else 0x0B)
			requests = objects.step_movements()
			if behavior == 0x117 or behavior in [0x1B, 0x1C]:
				assert_has(requests, {"kind": "sound", "name": "puddle"})
				assert_eq(objects.sprites.effects.size(), 1)
				object.active = false
				objects.step_movements()
			assert_false(objects.field_effect_active(Gen3ObjectEvents.FLDEFF_FEET_IN_FLOWING_WATER), "removed identities and mixed log/water cells stop it")
			assert_eq(objects.sprites.palette.sprite_index(0x1004), 0xFF)
		var objects: Gen3ObjectEvents = _landing_objects(id, 0x17)
		objects.camera.grid.set_metatile_entry(13, 12, 0x3017)
		objects.step_movements()
		var object: Gen3ObjectEvents.ObjectEvent = objects.objects[0]
		objects.set_held_movement(object, 0x45 + (12 if objects._frlg else 0))
		objects.step_movements()
		assert_false(objects.field_effect_active(Gen3ObjectEvents.FLDEFF_FEET_IN_FLOWING_WATER), "jump takeoff clears the terrain latch")
		for frame: int in 15:
			objects.step_movements()
		assert_true(objects.field_effect_active(Gen3ObjectEvents.FLDEFF_FEET_IN_FLOWING_WATER), "landing restores the persistent covering effect")


func test_sand_pile_settles_restarts_on_motion_and_releases_with_terrain_or_identity() -> void:
	for id: StringName in [RomRegistry.RUBY, RomRegistry.SAPPHIRE, RomRegistry.FIRERED,
			RomRegistry.LEAFGREEN, RomRegistry.EMERALD]:
		var objects: Gen3ObjectEvents = _landing_objects(id, 0x106)
		objects.camera.grid.set_metatile_entry(13, 12, 0x3006)
		objects.camera.grid.set_metatile_entry(14, 12, 0x3006)
		objects.camera.data._world_scripts["map_effect_templates"]["39"] = {"width": 16, "height": 8,
			"images": 5, "anims": [[0x40000, 0x40001, 0x40002, 0xFFFF]],
			"palette_tag": 0x1004, "palette_offset": 9}
		var object: Gen3ObjectEvents.ObjectEvent = objects.objects[0]
		objects.step_movements()
		assert_eq(objects.field_effect_active(39), not objects._frlg, str(id))
		if objects._frlg:
			continue
		var sand: Dictionary = objects.sprites.effects.filter(
			func(effect: Dictionary) -> bool: return effect["request"]["effect_id"] == 39)[0]
		var anim: Gen3SpriteAnim = sand["anim"]
		assert_eq(anim.image, 2, "spawn seeks the settled image")
		for frame: int in 16:
			objects.step_movements()
		assert_true(anim.ended)
		object.invisible = true
		object.x2 = 11
		object.jump_y = -12
		objects.set_held_movement(object, 0x0B)
		objects.step_movements()
		assert_eq(anim.image, 0, "pos1 motion restarts an ended animation")
		assert_eq(sand["subpriority"], object.subpriority)
		var at: Vector2i = object.pixel_position - objects.camera.screen_origin()
		var oam: Array = objects.sprites.oam(objects, objects.camera.screen_origin())
		assert_eq([oam[0]["x"], oam[0]["y"]], [at.x & 511, (at.y + 10) & 255], "sand ignores pos2 and parent visibility")
		for frame: int in 31:
			objects.step_movements()
		assert_eq(objects.sprites.effects.size(), 1, "motion never duplicates the latched covering")
		objects.clear_held_movement(object)
		objects.set_held_movement(object, 0x45)
		objects.step_movements()
		assert_false(objects.field_effect_active(39), "jump takeoff clears the covering")
		for frame: int in 15:
			objects.step_movements()
		assert_true(objects.field_effect_active(39), "landing restores the covering")
		object.active = false
		objects.step_movements()
		assert_false(objects.field_effect_active(39))
		for frame: int in 8:
			objects.step_movements()
		assert_eq(objects.sprites.palette.sprite_index(0x1004), 0xFF, "landing dust releases the shared palette last")


func test_hot_springs_water_follows_until_terrain_jump_or_identity_releases_it() -> void:
	for id: StringName in [RomRegistry.RUBY, RomRegistry.SAPPHIRE, RomRegistry.FIRERED,
			RomRegistry.LEAFGREEN, RomRegistry.EMERALD]:
		var objects: Gen3ObjectEvents = _landing_objects(id, 0x128)
		objects.camera.grid.set_metatile_entry(13, 12, 0x3006)
		objects.camera.data._world_scripts["map_effect_templates"]["42"] = {"width": 16, "height": 16,
			"images": 5, "anims": [[0x40000, 0xFFFF]], "palette_tag": 0x1005, "palette_offset": 9}
		var object: Gen3ObjectEvents.ObjectEvent = objects.objects[0]
		objects.step_movements()
		assert_true(objects.field_effect_active(42), str(id))
		if not objects.field_effect_active(42):
			continue
		var water: Dictionary = objects.sprites.effects.filter(
			func(effect: Dictionary) -> bool: return effect["request"]["effect_id"] == 42)[0]
		for frame: int in 16:
			objects.step_movements()
		assert_true((water["anim"] as Gen3SpriteAnim).ended)
		assert_true(objects.field_effect_active(42), "the static water survives animation END")
		object.invisible = true
		object.x2 = 11
		object.jump_y = -12
		objects.step_movements()
		assert_eq(water["subpriority"], (object.subpriority - 1) & 255)
		var at: Vector2i = object.pixel_position - objects.camera.screen_origin()
		var oam: Array = objects.sprites.oam(objects, objects.camera.screen_origin())
		assert_eq([oam[0]["x"], oam[0]["y"]], [at.x & 511, at.y & 255], "water ignores pos2 and parent visibility")
		objects.set_held_movement(object, 0x13 if objects._frlg else 0x0B)
		objects.step_movements()
		assert_false(objects.field_effect_active(42), "leaving hot water clears the latch on begin-step")
		assert_eq(objects.sprites.palette.sprite_index(0x1005), 0xFF)
		objects.camera.grid.set_metatile_entry(13, 12, 0x3001)
		for frame: int in 15:
			objects.step_movements()
		objects.clear_held_movement(object)
		objects.set_held_movement(object, 0x12 if objects._frlg else 0x0A)
		objects.step_movements()
		assert_false(objects.field_effect_active(42), "entry waits for both occupied cells")
		for frame: int in 15:
			objects.step_movements()
		assert_true(objects.field_effect_active(42))
		objects.clear_held_movement(object)
		objects.camera.grid.set_metatile_entry(13, 12, 0x3128)
		objects.set_held_movement(object, 0x51 if objects._frlg else 0x45)
		objects.step_movements()
		assert_false(objects.field_effect_active(42), "jump takeoff clears the covering")
		for frame: int in 15:
			objects.step_movements()
		assert_true(objects.field_effect_active(42), "landing restores the covering")
		object.local_id += 1
		objects.step_movements()
		assert_false(objects.field_effect_active(42), "reused slots do not retain linked water")


## Digests of a Python transliteration of pret's `FieldMoveShowMon*Effect` tasks and `SpriteCB_FieldMoveMon*`
## callbacks, over registers, BG0's screen block and the picture's x, outdoors then indoors, Hoenn then FRLG.
func test_field_move_banner_matches_the_original_tasks() -> void:
	var expected: Array = ["bf0571e494f49b39660ccb0463d6e7462f885b14", "126aaadfed56a1e1216299b392bfb893e635eeaf",
		"c527e6dec76a1f91a230c5dab1a4b73070ffe5d4", "ac3dffad7e5e2be2ab9265ca175e6116e15bd121"]
	for outdoors: bool in [true, false]:
		for id: StringName in [RomRegistry.EMERALD, RomRegistry.FIRERED]:
			var objects: Gen3ObjectEvents = _field_objects(id)
			_streak_runs(objects.camera.data)
			var mon: Gen3FieldMoveMon = objects.field_move_mon
			assert_true(mon.start(25, 0, 0xFF0000, outdoors))
			var lines := PackedStringArray()
			var cries: int = 0
			for frame: int in range(1, 200):
				mon.run_task()
				cries += mon.animate().size()
				var registers: Array = ["win0h", "win0v", "win1h", "win1v", "winin", "winout"].map(
					func(key: String) -> int: return mon.registers[key])
				var screen: String = ",".join(Array(mon.bg0_map)).sha1_text().left(8)
				lines.append(",".join([frame, int(mon.active), mon.state] + registers + [mon.bg0_scroll.x,
					mon.bg0_scroll.y, mon.sprite["position"].x, screen, cries]))
			assert_eq(("\n".join(lines) + "\n").sha1_text(), expected.pop_front(), "%s outdoors %s" % [id, outdoors])
			assert_true(objects.sprites.pics.is_empty(), "the picture is destroyed with the task")


## `Task_SurfFieldEffect`: the banner starts once the pose's anim wait finishes, cries on its 31st frame and
## lasts 82; the jump follows it, and control returns when the jump lands.
func test_surf_mount_poses_shows_the_mon_then_jumps_onto_the_blob() -> void:
	for id: StringName in [RomRegistry.EMERALD, RomRegistry.FIRERED]:
		var avatar: Gen3PlayerAvatar = _surfing_avatar(id, false, 0)
		var objects: Gen3ObjectEvents = avatar.objects
		_streak_runs(objects.camera.data)
		objects.camera.header["map_type"] = 3
		var player: Gen3ObjectEvents.ObjectEvent = avatar.object()
		assert_eq(avatar.use_surf(25, 0, 0xFF0000), [{"kind": "surf_music"}])
		var marks: Array = []
		var task: int = avatar.task
		for frame: int in range(1, 200):
			var requests: Array = avatar.step_movement_tasks() + objects.step_movements()
			if avatar.task != task:
				task = avatar.task
				marks.append([frame, task])
			marks.append_array(requests.filter(func(request: Dictionary) -> bool: return request["kind"] == "cry") \
				.map(func(request: Dictionary) -> Array: return [frame, request["no_ducking"]]))
		var T := Gen3PlayerAvatar.Task
		assert_eq(marks.slice(0, 5), [[1, T.MOUNT_POSE], [2, T.MOUNT_SHOW_MON], [4, T.MOUNT_JUMP], [34, true],
			[86, T.MOUNT_END]], str(id))
		assert_eq(marks[-1][1], T.NONE)
		assert_eq([player.current, avatar.flags, avatar.prevent_step, avatar.objects.events.controls_locked, player.frozen],
			[Vector2i(12, 13), Gen3PlayerAvatar.Flag.SURFING, false, false, false], str(id))
		assert_eq(player.field_effect_sprite["bob"], Gen3ObjectEvents.Bob.PLAYER_AND_MON)
		assert_false(objects.field_effect_active(Gen3PlayerAvatar.FLDEFF_USE_SURF))


## `Task_PokecenterHeal`: a ball every 25 frames from the first, 32 frames to the fanfare, three rising flashes, the
## falling one and the 30-frame hold; the machine's picture is gone when the script's `waitfieldeffect` ends.
func test_heal_machine_places_balls_flashes_and_clears_its_sprites() -> void:
	for id: StringName in [RomRegistry.EMERALD, RomRegistry.FIRERED]:
		var avatar: Gen3PlayerAvatar = _surfing_avatar(id, false, 0)
		var objects: Gen3ObjectEvents = avatar.objects
		_heal_art(objects.camera.data)
		objects.events.party = [{}, {}] as Array[Dictionary]
		objects.heal_machine.start(Gen3HealMachine.FLDEFF_POKECENTER_HEAL)
		assert_true(objects.field_effect_active(Gen3HealMachine.FLDEFF_POKECENTER_HEAL))
		var marks: Array = []
		var lit: int = -1
		for frame: int in range(1, 230):
			for request: Dictionary in avatar.step_movement_tasks() + objects.step_movements():
				if request["kind"] in ["sound", "fanfare"]:
					marks.append([frame, request["name"]])
			if frame == 62:
				lit = objects.sprites.palette.faded_color(Gen3Palette.OBJ_OFFSET
					+ objects.sprites.palette.sprite_index(Gen3HealMachine.GLOW_PALETTE_TAG) * 16 + 5)
			if not objects.field_effect_active(Gen3HealMachine.FLDEFF_POKECENTER_HEAL):
				marks.append([frame, "done"])
				break
		assert_eq(marks, [[1, "ball"], [26, "ball"], [58, "mus_heal"], [211, "done"]], str(id))
		assert_eq(lit & 31, 31, "colour 5 starts at the full level, 16 sixteenths toward white")
		assert_true(objects.sprites.pics.is_empty(), "the balls and monitor free themselves")


## `Task_UseDive`: the banner without a pose, then the warp.
func test_dive_shows_the_mon_then_requests_the_warp() -> void:
	var avatar: Gen3PlayerAvatar = _surfing_avatar(RomRegistry.EMERALD, false, 0)
	var objects: Gen3ObjectEvents = avatar.objects
	_streak_runs(objects.camera.data)
	objects.camera.header["map_type"] = 3
	avatar.use_dive(25, 0, 0xFF0000)
	assert_true(objects.field_effect_active(Gen3PlayerAvatar.FLDEFF_USE_DIVE))
	var warped: bool = false
	for frame: int in 120:
		warped = warped or (avatar.step_movement_tasks() + objects.step_movements()) \
			.any(func(request: Dictionary) -> bool: return request["kind"] == "dive_warp")
	assert_true(warped)
	assert_false(objects.field_effect_active(Gen3PlayerAvatar.FLDEFF_USE_DIVE))


## `FldEff_Sparkle` hides after its animation and stops 35 frames later.
func test_sparkle_hides_then_stops() -> void:
	var avatar: Gen3PlayerAvatar = _surfing_avatar(RomRegistry.EMERALD, false, 0)
	var objects: Gen3ObjectEvents = avatar.objects
	objects.camera.data._world_scripts["map_effect_templates"] = {"54": {"width": 16, "height": 16, "images": 5,
		"anims": [[0x30000, 0x50001, 0x50000, 0xFFFF]], "palette_tag": 0x100F}}
	var requests: Array = []
	objects.start_sparkle(Vector2i(5, 5), 0, requests)
	assert_eq(requests[0]["effect_id"], Gen3ObjectEvents.FLDEFF_SPARKLE)
	var frames: int = 0
	while objects.field_effect_active(Gen3ObjectEvents.FLDEFF_SPARKLE) and frames < 90:
		frames += 1
		objects.step_movements()
	assert_eq(frames, 49, "14 animating, then 35 hidden")


func test_a_virtual_object_is_drawn_until_another_takes_its_number() -> void:
	var objects: Gen3ObjectEvents = _field_objects(RomRegistry.EMERALD)
	var data: GameData = objects.camera.data
	data._sections["gba_graphics"] = true
	data._world_tilesets = {"sprite_images": {"1": {"bytes": PackedByteArray([1])}, "2": {"bytes": PackedByteArray([2])}}}
	data._world_scripts["sprite_images"] = {"5": [[1, 32], [2, 32]]}
	data._world_scripts["sprite_anims"] = {"7": [[0x100000, 0xFFFF], [0x100001, 0xFFFF], [0x100001, 0xFFFF], [0x100001, 0xFFFF]]}
	data._world_scripts["object_graphics"] = [{"width": 16, "height": 32, "anims": 7, "images": 5, "palette_slot": 3, "oam": {"shape": 2, "size": 2}, "subsprite_tables": 0}]
	objects.create_virtual(9, 0, Vector2i(2, 2), 3, Gen3ObjectEvents.Direction.SOUTH)
	objects.step_movements()
	var first: Array = objects.sprites.oam(objects, Vector2i.ZERO)
	assert_eq(first.map(func(part: Dictionary) -> Array: return [part["palette"], part["size"], part["tiles"][0]]), [[3, Vector2i(16, 32), 1]])
	objects.turn_virtual(9, Gen3ObjectEvents.Direction.NORTH)
	objects.step_movements()
	assert_eq(objects.sprites.oam(objects, Vector2i.ZERO)[0]["tiles"][0], 2)
	objects.create_virtual(9, 0, Vector2i(3, 2), 3, Gen3ObjectEvents.Direction.SOUTH)
	objects.step_movements()
	var again: Array = objects.sprites.oam(objects, Vector2i.ZERO)
	assert_eq([again.size(), again[0]["x"], again[0]["tiles"][0]], [1, first[0]["x"] + 16, 1])
	objects.create_virtual(10, 0, Vector2i(3, 3), 3, Gen3ObjectEvents.Direction.SOUTH)
	objects.step_movements()
	assert_eq(objects.sprites.oam(objects, Vector2i.ZERO).size(), 2)


## `Task_DoFieldMove_*` for Rock Smash: pose, the banner once the pose's anim wait finishes, face again, then the
## sound and the script. Underwater the banner starts at once.
func test_field_move_task_poses_shows_the_mon_then_runs_the_move() -> void:
	for id: StringName in [RomRegistry.EMERALD, RomRegistry.FIRERED]:
		for map_type: int in [3, Gen3PlayerAvatar.MAP_TYPE_UNDERWATER]:
			var avatar: Gen3PlayerAvatar = _surfing_avatar(id, false, 0)
			var objects: Gen3ObjectEvents = avatar.objects
			_streak_runs(objects.camera.data)
			objects.camera.header["map_type"] = map_type
			assert_true(avatar.use_field_move(37, 25, 0, 0xFF0000))
			var marks: Array = []
			for frame: int in range(1, 120):
				var task: int = avatar.task
				for request: Dictionary in avatar.step_movement_tasks() + objects.step_movements():
					if request["kind"] in ["cry", "sound", "script_enable"]:
						marks.append([frame, request.get("name", request["kind"])])
				if avatar.task != task:
					marks.append([frame, avatar.task])
			var T := Gen3PlayerAvatar.Task
			var start: int = 3 if map_type == 3 else 1
			var expected: Array = [[1, T.MOVE_SHOW_MON if map_type != 3 else T.MOVE_POSE]]
			if map_type == 3:
				expected.append([start, T.MOVE_SHOW_MON])
			expected.append_array([[start + 30, "cry"], [start + 82, T.MOVE_RUN], [start + 83, "m_rock_throw"],
				[start + 83, "script_enable"], [start + 83, T.NONE]])
			assert_eq(marks, expected, "%s map type %d" % [id, map_type])
			assert_eq([avatar.prevent_step, avatar.objects.events.controls_locked, objects.field_effect_active(37)], [false, true, false])


## Ruby's `StartStrengthFieldEffect` opens the Desert Ruins chamber from a braille spot (pret's
## `DoBrailleStrengthEffect`) and unlocks the field without the script; elsewhere, and on Emerald, the script resumes.
func test_strength_opens_rubys_sealed_chamber_from_the_braille_spot() -> void:
	for id: StringName in [RomRegistry.RUBY, RomRegistry.EMERALD]:
		var avatar: Gen3PlayerAvatar = _surfing_avatar(id, false, Gen3PlayerAvatar.Flag.ON_FOOT)
		var objects: Gen3ObjectEvents = avatar.objects
		_streak_runs(objects.camera.data)
		objects.camera.header["map_type"] = 3
		objects.camera.group = 24
		objects.camera.number = 6
		avatar.object().current = Vector2i(17, 30)
		assert_true(avatar.use_field_move(Gen3PlayerAvatar.FLDEFF_USE_STRENGTH, 25, 0, 0xFF0000))
		var ends: Array = []
		for frame: int in 90:
			for request: Dictionary in avatar.step_movement_tasks() + objects.step_movements():
				if request["kind"] in ["sound", "script_enable"]:
					ends.append(request.get("name", request["kind"]))
		var grid: Gen3MapGrid = objects.camera.grid
		var opened: bool = id == RomRegistry.RUBY
		assert_eq(ends, ["bang"] if opened else ["script_enable"], str(id))
		assert_eq([grid.metatile_id_at(15, 26), grid.collision_at(14, 27), grid.collision_at(15, 27)],
			[0x22B, 3, 0] if opened else [0x010, 0, 0], str(id))
		assert_eq([objects.events.flag_get(0x850), objects.events.controls_locked],
			[opened, not opened], str(id))
		assert_true(objects.events.stats.is_empty(), "Strength counts no game stat")


## `Task_UseWaterfall`: the banner starts at once with no pose, then the player walks slowly north, again on each
## waterfall cell landed on; control returns on the first step that lands off one.
func test_waterfall_shows_the_mon_then_climbs_until_off_the_falls() -> void:
	for id: StringName in [RomRegistry.EMERALD, RomRegistry.FIRERED]:
		var avatar: Gen3PlayerAvatar = _surfing_avatar(id, false)
		var objects: Gen3ObjectEvents = avatar.objects
		_streak_runs(objects.camera.data)
		objects.camera.header["map_type"] = 3
		var player: Gen3ObjectEvents.ObjectEvent = avatar.object()
		for y: int in [10, 11]:
			objects.camera.grid.set_metatile_entry(12, y, 0x1000 | Gen3PlayerAvatar.MB_WATERFALL)
		avatar.use_waterfall(25, 0, 0xFF0000)
		assert_eq([avatar.prevent_step, objects.events.controls_locked, avatar.task],
			[true, true, Gen3PlayerAvatar.Task.WATERFALL_SHOW_MON])
		var rides: Array = []
		var end: int = -1
		for frame: int in range(1, 300):
			avatar.step_movement_tasks()
			objects.step_movements()
			if player.movement_action == Gen3ObjectEvents.direction_action(0x08 if id == RomRegistry.FIRERED else 0x04,
					Gen3ObjectEvents.Direction.NORTH) and player.current not in rides:
				rides.append(player.current)
			if end < 0 and avatar.task == Gen3PlayerAvatar.Task.NONE:
				end = frame
		assert_eq(rides, [Vector2i(12, 11), Vector2i(12, 10), Vector2i(12, 9)], str(id))
		assert_eq(player.current, Vector2i(12, 9))
		assert_eq([avatar.prevent_step, objects.events.controls_locked, objects.field_effect_active(43)],
			[false, false, false], str(id))
		assert_gt(end, 83, "the climb waits for the banner")


## `SetUpFieldMove_SecretPower` wants no base of the player's own and a spot to the north. The entrance sprite sits
## at `AdjustSecretPowerSpritePixelOffsets` (Emerald's bike column 16); the cave opens on its 20th frame, the tree on its 40th.
func test_secret_power_opens_the_entrance_then_resumes_the_script() -> void:
	var frlg: Gen3PlayerAvatar = _surfing_avatar(RomRegistry.FIRERED, false, Gen3PlayerAvatar.Flag.ON_FOOT)
	assert_false(frlg.use_field_move(Gen3SecretPower.FLDEFF_USE_CAVE, 25, 0, 0xFF0000), "FRLG's script is empty")
	for cave: bool in [true, false]:
		var avatar: Gen3PlayerAvatar = _secret_power_avatar(cave)
		var objects: Gen3ObjectEvents = avatar.objects
		var grid: Gen3MapGrid = objects.camera.grid
		var spot: int = grid.metatile_id_at(12, 11)
		var player: Gen3ObjectEvents.ObjectEvent = avatar.object()
		var events: Gen3EventData = objects.events
		assert_eq(objects.secret_power.set_up(player), -1, "facing south")
		Gen3ObjectEvents.set_direction(player, Gen3ObjectEvents.Direction.NORTH)
		events.secret_bases = [7]
		assert_eq(objects.secret_power.set_up(player), -1, "the player owns a base")
		events.secret_bases = [0, 0x1234]
		assert_eq(objects.secret_power.set_up(player), 100 if cave else 200)
		assert_eq([events.current_secret_base, events.var_get(0x800D), events.var_get(0x4054)], [0x1234, 1, 1])
		assert_true(avatar.use_field_move(Gen3SecretPower.FLDEFF_USE_CAVE if cave else Gen3SecretPower.FLDEFF_USE_TREE,
			25, 0, 0xFF0000))
		var marks: Array = []
		var start: int = -1
		for frame: int in range(1, 200):
			for request: Dictionary in avatar.step_movement_tasks() + objects.step_movements():
				if request["kind"] in ["sound", "script_enable"]:
					marks.append([frame, request.get("name", request["kind"])])
			if start < 0 and objects.secret_power.active:
				start = frame
				var corner: Vector2i = Gen3ObjectSprites.corner(player, objects.graphics_info(player.graphics_id),
					objects.camera.screen_origin())
				assert_eq(objects.secret_power.sprite["position"] - Vector2i(corner.x & 0x1FF, corner.y & 0xFF),
					Vector2i(8 if cave else 16, 8))
				assert_eq(objects.secret_power.sprite["flip"], Vector2i(int(not cave), 0))
			if start > 0 and grid.metatile_id_at(12, 11) != spot and marks.size() == 1:
				marks.append([frame, "open"])
		assert_eq(marks.map(func(mark: Array) -> Array: return [mark[0] - start, mark[1]]),
			[[0, "m_rock_throw"], [20, "open"], [42, "script_enable"]] if cave
			else [[0, "m_scratch"], [40, "open"], [41, "script_enable"]])
		assert_eq([grid.metatile_id_at(12, 11), grid.collision_at(12, 11)], [0x1A1 if cave else 0x037, 3])
		assert_eq([objects.field_effect_active(55), objects.field_effect_active(56), objects.sprites.pics.size(),
			objects.sprites.palette.sprite_index(0x1003 if cave else 0x1008)], [false, false, 0, 0xFF])


## Ruby on foot before a red cave, or Emerald on the Mach Bike before a right tree, with a base event in front.
func _secret_power_avatar(cave: bool) -> Gen3PlayerAvatar:
	var avatar: Gen3PlayerAvatar = _surfing_avatar(RomRegistry.RUBY if cave else RomRegistry.EMERALD, false,
		Gen3PlayerAvatar.Flag.ON_FOOT if cave else Gen3PlayerAvatar.Flag.MACH_BIKE)
	var objects: Gen3ObjectEvents = avatar.objects
	var data: GameData = objects.camera.data
	_streak_runs(data)
	data._world_scripts["native"] = {"cave_use_secret_power": 100, "tree_use_secret_power": 200}
	data._world_scripts["secret_power_templates"] = {}
	for effect: int in [Gen3SecretPower.FLDEFF_CAVE, Gen3SecretPower.FLDEFF_TREE]:
		data._world_scripts["secret_power_templates"][str(effect)] = {"width": 16, "height": 16, "images": 5,
			"anims": [[0x80000, 0x80001, 0xFFFF], [], [0x480000, 0x480001, 0xFFFF]], "palette_offset": 9,
			"palette_tag": 0x1003 if effect == Gen3SecretPower.FLDEFF_CAVE else 0x1008}
	data._world_headers["0:0"]["events"]["backgrounds"] = [{"kind": 8, "x": 5, "y": 4, "secret_base_id": 0x1234}]
	objects.camera.header["map_type"] = 3
	var spot: int = 0x1A0 if cave else 0x027
	objects.camera.grid._behaviors[spot] = 0x90 if cave else Gen3SecretPower.MB_TREE_RIGHT
	objects.camera.grid.set_metatile_entry(12, 11, 0x1000 | spot)
	objects.events.secret_bases = [0, 0x1234]
	return avatar


## Fly out: the player mounts 18 frames after `SE_M_FLY` starts the swoop, and `WarpFadeOutScreen` follows the
## bird's 32-frame swoop (FRLG: on at 2 a frame with the rider from 72). Fly in drops the player off along
## `FlyInFieldEffect_JumpOffBird`'s arc and restores the flags, facing south.
func test_fly_carries_the_player_off_and_sets_it_down() -> void:
	for id: StringName in [RomRegistry.EMERALD, RomRegistry.FIRERED]:
		var avatar: Gen3PlayerAvatar = _fly_avatar(id)
		var objects: Gen3ObjectEvents = avatar.objects
		var player: Gen3ObjectEvents.ObjectEvent = avatar.object()
		var palette: Gen3Palette = objects.sprites.palette
		objects.fly.fly_out(avatar, 25, 0, 0xFF0000, Gen3FieldWeather.Fade.TO_BLACK)
		var marks: Dictionary = {}
		for frame: int in range(1, 400):
			for request: Dictionary in avatar.step_movement_tasks() + objects.step_movements():
				if request.get("name", "") == "m_fly":
					marks["swoop"] = frame
			palette.update_fade()
			palette.transfer()
			if player.screen_fixed and not marks.has("mount"):
				marks["mount"] = frame
			if palette.fade_active and not marks.has("fade"):
				marks["fade"] = frame
		var frlg: bool = id == RomRegistry.FIRERED
		assert_eq([marks["mount"] - marks["swoop"], marks["fade"] - marks["swoop"]], [18, 46 if frlg else 32], str(id))
		assert_eq([objects.field_effect_active(Gen3Fly.FLDEFF_USE_FLY), player.graphics_id, avatar.prevent_step],
			[false, avatar.graphics_for(Gen3PlayerAvatar.State.SURFING), true], str(id))
		Gen3ObjectEvents.move_to_map_coords(player, Vector2i(12, 12))
		player.screen_fixed = false
		avatar.flags = Gen3PlayerAvatar.Flag.ON_FOOT | Gen3PlayerAvatar.Flag.CONTROLLABLE
		objects.fly.fly_in(avatar)
		var jumps: Array = []
		for frame: int in range(1, 300):
			var step: int = objects.fly.step
			avatar.step_movement_tasks()
			objects.step_movements()
			if step == Gen3Fly.Step.IN_JUMP_OFF:
				jumps.append(player.jump_y)
		assert_eq(jumps, Gen3Fly.JUMP_OFF, str(id))
		assert_eq([objects.field_effect_active(Gen3Fly.FLDEFF_FLY_IN), objects.fly.bird, player.screen_fixed,
			player.facing, player.graphics_id, avatar.flags, avatar.prevent_step],
			[false, {}, false, Gen3ObjectEvents.Direction.SOUTH, avatar.graphics_for(Gen3PlayerAvatar.State.NORMAL),
			Gen3PlayerAvatar.Flag.ON_FOOT | Gen3PlayerAvatar.Flag.CONTROLLABLE, false], str(id))


func _fly_avatar(id: StringName) -> Gen3PlayerAvatar:
	var avatar: Gen3PlayerAvatar = _surfing_avatar(id, false, Gen3PlayerAvatar.Flag.ON_FOOT)
	var objects: Gen3ObjectEvents = avatar.objects
	var data: GameData = objects.camera.data
	_streak_runs(data)
	objects.camera.header["map_type"] = 3
	var size: int = 64 if id == RomRegistry.FIRERED else 32
	data._world_scripts["fly_bird_template"] = {"26": {"width": size, "height": size, "images": 5,
		"anims": [[0x10000, 0xFFFF], [0x10001, 0xFFFF], [0x10002, 0xFFFF], [0x10003, 0xFFFF], [0x10004, 0xFFFF]],
		"palette_tag": 0xFFFF}}
	var weather := Gen3FieldWeather.new(data, objects.sprites.palette, objects.events)
	weather.start()
	objects.sprites.weather = weather
	return avatar


## fldeff_cut.c: Emerald's Hyper Cutter reaches the ring past passable cells and fixes long-grass roots, Ruby
## re-reads the 3x3 behaviors, FRLG reads terrain. Blade offsets come from pret's `gSineTable` and
## `CutGrassSpriteCallback2`; the first blade's end callback unlocks the field and frees the palette.
func test_cut_grass_mows_the_square_and_spins_the_blades() -> void:
	var tall: Array[Vector2i] = [Vector2i(12, 12), Vector2i(13, 11), Vector2i(14, 12), Vector2i(10, 12)]
	var mowed: Dictionary = {RomRegistry.RUBY: [true, true, false, false],
		RomRegistry.FIRERED: [true, true, false, false], RomRegistry.EMERALD: [true, true, true, false]}
	for id: StringName in mowed:
		var avatar: Gen3PlayerAvatar = _surfing_avatar(id, false, Gen3PlayerAvatar.Flag.ON_FOOT)
		var objects: Gen3ObjectEvents = avatar.objects
		var data: GameData = objects.camera.data
		_streak_runs(data)
		data._world_scripts["cut_grass_template"] = {"58": {"width": 8, "height": 8, "images": 5,
			"anims": [[0x1E0000, 0xFFFE]], "palette_tag": 0x1000, "palette_offset": 9}}
		objects.camera.header["map_type"] = 3
		var grid: Gen3MapGrid = objects.camera.grid
		grid.blocks.fill(0x1001)
		grid._behaviors[0x00D] = 2
		grid._behaviors[0x015] = 3
		var attributes := PackedByteArray()
		attributes.resize(64)
		attributes.encode_u32(0x00D * 4, 1 << 9)
		grid.primary = {"metatile_count": 16, "attribute_size": 4, "metatiles": {"bytes": PackedByteArray()},
			"attributes": {"bytes": attributes}, "metatile_tail": {"bytes": PackedByteArray()},
			"attribute_tail": {"bytes": PackedByteArray()}}
		for cell: Vector2i in tall:
			grid.set_metatile_entry(cell.x, cell.y, 0x100D)
		grid.set_metatile_entry(11, 12, 0x1401)
		var reach: int = 2 if id == RomRegistry.EMERALD else 1
		grid.set_metatile_entry(12, 11 - reach, 0x1015)
		grid.set_metatile_entry(12, 13 + reach, 0x1208)
		assert_eq(objects.cut_grass.set_up(avatar.object(), Gen3CutGrass.ABILITY_HYPER_CUTTER), 1, str(id))
		objects.step_movements()
		assert_true(avatar.use_field_move(1, 25, 0, 0xFF0000))
		var marks: Array = []
		var offsets: Array = []
		for frame: int in range(1, 130):
			for request: Dictionary in avatar.step_movement_tasks() + objects.step_movements():
				if request.get("name", "") == "m_cut" or (request["kind"] == "spawn" and request["object_id"] == 0):
					marks.append([frame, request.get("name", "spawn")])
			var blades: Array[Dictionary] = objects.cut_grass.blades
			if frame in [87, 115]:
				offsets.append_array([blades[0]["position"] - blades[0]["origin"],
					blades[3]["position"] - blades[3]["origin"]])
			if frame == 115:
				var corner: Vector2i = Gen3ObjectSprites.corner(avatar.object(),
					objects.graphics_info(avatar.object().graphics_id), objects.camera.screen_origin())
				assert_eq(blades[0]["origin"], Vector2i(corner.x & 0x1FF, corner.y & 0xFF) + Vector2i(8, 20))
				assert_eq(objects.sprites.oam(objects, objects.camera.screen_origin()).filter(
					func(part: Dictionary) -> bool: return part["size"] == Vector2i(8, 8)).size(), 8)
				assert_true(objects.events.controls_locked)
			if frame == 116:
				marks.append([frame, objects.events.controls_locked, objects.field_effect_active(58)])
		assert_eq(marks, [[86, "m_cut"], [86, "spawn"], [116, false, false]], str(id))
		assert_eq(offsets, [Vector2i(0, 8), Vector2i(5, -6), Vector2i(-85, 84), Vector2i(120, 0)])
		assert_eq(tall.map(func(cell: Vector2i) -> bool: return grid.metatile_id_at(cell.x, cell.y) == 0x001),
			mowed[id], str(id))
		var roots: Array = [grid.metatile_id_at(12, 12 - reach), grid.metatile_id_at(12, 13 + reach)]
		assert_eq(roots, [0x001, 0x208] if id == RomRegistry.FIRERED else [0x208, 0x001], str(id))
		assert_eq(objects.sprites.palette.sprite_index(0x1000), 0xFF)
		assert_true(objects.sprites.pics.is_empty())
		assert_eq(objects.events.stats.get(18, 0), 1)


static func _streak_runs(data: GameData) -> void:
	data._sections["gba_graphics"] = true
	var runs: Dictionary = {}
	for side: int in 2:
		var run := PackedByteArray()
		run.resize(Gen3FieldMoveMon.TILE_BYTES[side] + Gen3Layout.PALETTE_BYTES)
		for word: int in Gen3FieldMoveMon.TILEMAP_WORDS:
			run.append_array([(word * 7 + 1) & 0xFF, ((word * 7 + 1) >> 8) & 0x0F])
		runs[str(side + 1)] = {"bytes": run}
	data._world_scripts["field_move_streaks"] = [1, 2]
	data._world_tilesets["field_move_streaks"] = runs


func test_seaweed_bubbles_start_at_step_end_and_release_at_end_or_offscreen() -> void:
	for id: StringName in [RomRegistry.RUBY, RomRegistry.SAPPHIRE, RomRegistry.FIRERED,
			RomRegistry.LEAFGREEN, RomRegistry.EMERALD]:
		for behavior: int in [0x22, 0x2A, 0x122, 0x21]:
			var objects: Gen3ObjectEvents = _landing_objects(id, behavior)
			objects.camera.data._world_scripts["map_effect_templates"]["53"] = {"width": 16, "height": 32,
				"images": 5, "anims": [[0x30000, 0x30001, 0xFFFF]], "palette_tag": 0x1004, "palette_offset": 9}
			var object: Gen3ObjectEvents.ObjectEvent = objects.objects[0]
			objects.camera.grid.set_metatile_entry(13, 12, 0x3000 | behavior)
			objects.step_movements()
			assert_false(objects.field_effect_active(53), "spawning never stirs seaweed")
			objects.set_held_movement(object, 0x13 if objects._frlg else 0x0B)
			for frame: int in 15:
				objects.step_movements()
				assert_false(objects.field_effect_active(53), "entry waits for finish-step")
			object.invisible = true
			object.x2 = 9
			object.jump_y = -12
			objects.step_movements()
			var expected: bool = behavior != 0x21 and (behavior != 0x2A or not objects._frlg)
			assert_eq(objects.field_effect_active(53), expected, "%s %x" % [id, behavior])
			if not expected or not objects.field_effect_active(53):
				continue
			var bubbles: Dictionary = objects.sprites.effects[0]
			var oam: Array = objects.sprites.oam(objects, objects.camera.screen_origin())
			var at: Vector2i = objects.camera.sprite_position(object.current) + objects.camera.sprite_coord_offset()
			assert_eq([oam[0]["x"], oam[0]["y"], oam[0]["priority"], bubbles["subpriority"]],
				[at.x & 511, (at.y - 16) & 255, 1, 82])
			object.active = false
			for frame: int in 6:
				objects.step_movements()
			assert_true(objects.field_effect_active(53), "END remains drawn until the next callback")
			assert_eq(objects.sprites.oam(objects, Vector2i.ZERO), oam, "bubbles ignore removed objects and keep the cartridge's stationary Y")
			objects.step_movements()
			assert_false(objects.field_effect_active(53))
			assert_eq(objects.sprites.palette.sprite_index(0x1004), 0xFF)
			objects.start_effect_sprite(object, 0, 53, -1, false, [])
			objects.camera.pixel_offset = Vector2i(-512, -256)
			objects.camera.pos = Vector2i(32, 16)
			objects.step_movements()
			assert_false(objects.field_effect_active(53), "offscreen bubbles stop instead of wrapping or retaining a slot")


func test_tracks_mark_the_cell_left_and_fade_out() -> void:
	for id: StringName in [RomRegistry.RUBY, RomRegistry.SAPPHIRE, RomRegistry.FIRERED,
			RomRegistry.LEAFGREEN, RomRegistry.EMERALD]:
		for behavior: int in [0x21, 0x06, 0x25, 0x2B, 0x20]:
			for tracks: int in [Gen3ObjectEvents.Tracks.FOOT, Gen3ObjectEvents.Tracks.BIKE_TIRE]:
				var objects: Gen3ObjectEvents = _landing_objects(id, behavior)
				var frlg: bool = objects._frlg
				for effect: int in Gen3ObjectEvents.TRACK_EFFECTS:
					objects.camera.data._world_scripts["map_effect_templates"][str(effect)] = {"width": 16, "height": 16,
						"images": 5, "anims": [[0x10000, 0xFFFF]], "palette_tag": 0x1004, "palette_offset": 9}
				objects.camera.data._world_scripts["object_graphics"][0]["tracks"] = tracks
				var object: Gen3ObjectEvents.ObjectEvent = objects.objects[0]
				object.facing = Gen3ObjectEvents.Direction.SOUTH
				objects.step_movements()
				objects.set_held_movement(object, 0x13 if frlg else 0x0B)
				objects.step_movements()
				var sand: bool = behavior == 0x21 or (behavior == 0x2B and frlg) or (behavior in [0x06, 0x25] and not frlg)
				var effect: int = 13
				if tracks == Gen3ObjectEvents.Tracks.BIKE_TIRE:
					effect = 35
				elif behavior == 0x06:
					effect = 24
				var label: String = "%s %x %d" % [id, behavior, tracks]
				var live: Array = objects.sprites.effects.filter(func(row: Dictionary) -> bool:
					return int(row["request"]["effect_id"]) in Gen3ObjectEvents.TRACK_EFFECTS)
				assert_eq(live.map(func(row: Dictionary) -> int: return row["request"]["effect_id"]),
					[effect] if sand else [], label)
				if not sand:
					continue
				var mark: Dictionary = live[0]
				assert_eq((mark["anim"] as Gen3SpriteAnim).anim_num, 4 if tracks == Gen3ObjectEvents.Tracks.FOOT else 8,
					"footprints face east; a south-to-east turn draws the north-east corner")
				var at: Vector2i = objects.camera.sprite_position(Vector2i(12, 12)) + Vector2i(8, 8)
				assert_eq([mark["position"], mark["priority"], mark["subpriority"]], [at, 2, 149], label)
				var hidden: Array = []
				var expected: Array = []
				for timer: int in range(2, 57):
					objects.step_movements()
					hidden.append(mark["invisible"])
					expected.append(timer > 41 and timer % 2 == 0)
				assert_eq(hidden, expected, "41 shown callbacks, then a toggle each frame")
				objects.step_movements()
				assert_false(objects.field_effect_active(effect), "the 57th callback stops it")
				if tracks == Gen3ObjectEvents.Tracks.BIKE_TIRE:
					objects.set_held_movement(object, 0x52 if frlg else 0x46)
					objects.camera.grid.set_metatile_entry(13, 12, 0x3021)
					objects.step_movements()
					assert_false(objects.field_effect_active(35), "a jump in place leaves no tire track")


## Hoenn's blob bobs the player with it, half as fast beside elevation 3; FRLG's never moves and lowers the
## player on each anim's second frame. A dismount leaves it bobbing in place until the jump ends.
func test_surf_blob_bobs_the_player_and_stays_behind_on_dismount() -> void:
	for id: StringName in [RomRegistry.RUBY, RomRegistry.FIRERED, RomRegistry.EMERALD]:
		var frlg: bool = id == RomRegistry.FIRERED
		for shore: bool in [false, true]:
			var avatar: Gen3PlayerAvatar = _surfing_avatar(id, shore)
			var player: Gen3ObjectEvents.ObjectEvent = avatar.object()
			var blob: Dictionary = player.field_effect_sprite
			assert_eq([avatar.flags & 0x0F, player.graphics_id, blob["palette"], blob["subpriority"]],
				[Gen3PlayerAvatar.Flag.SURFING, avatar.graphics_for(Gen3PlayerAvatar.State.SURFING), 0, 150])
			assert_false(avatar.objects.field_effect_active(Gen3ObjectEvents.FLDEFF_SURF_BLOB),
				"FldEff_SurfBlob leaves the active list")
			var samples: Array = []
			for frame: int in range(1, 99):
				avatar.objects.step_movements()
				if frame in ([49, 50, 97, 98] if frlg else ([7, 8, 16, 24, 32] if shore else [3, 4, 16, 20, 32])):
					samples.append(player.jump_y)
			var expected: Array = [0, -1, -2, -1, 0] if shore else [0, -1, -4, -3, 0]
			assert_eq(samples, [0, 1, 1, 0] if frlg else expected, "%s shore %s" % [id, shore])
			assert_eq(blob["position"], avatar.objects.camera.sprite_position(Vector2i(12, 12)) + Vector2i(8, 8))
			Gen3ObjectEvents.set_direction(player, Gen3ObjectEvents.Direction.EAST)
			avatar.objects.step_movements()
			var anim: Gen3SpriteAnim = blob["anim"]
			assert_eq([anim.anim_num, anim.h_flip], [3, true], "the blob faces the movement direction")
		var dismount: Gen3PlayerAvatar = _surfing_avatar(id, true)
		var blob: Dictionary = dismount.object().field_effect_sprite
		var at: Vector2i = blob["position"]
		var requests: Array = dismount.step(Gen3ObjectEvents.Direction.SOUTH, 0, 0)
		for frame: int in 40:
			requests.append_array(dismount.step_movement_tasks())
			requests.append_array(dismount.objects.step_movements())
			if not dismount.object().field_effect_sprite.is_empty():
				assert_eq(blob["position"], at, "the blob stays on the water")
		assert_eq(dismount.object().current, Vector2i(12, 13))
		assert_true(dismount.object().field_effect_sprite.is_empty())
		assert_false(blob in dismount.objects.sprites.effects, "the landed jump destroys the blob")
		assert_false(requests.any(func(request: Dictionary) -> bool: return request["kind"] == "surf_bob"))
	var diver: Gen3PlayerAvatar = _surfing_avatar(RomRegistry.EMERALD, false, Gen3PlayerAvatar.Flag.UNDERWATER)
	var bobs: Array = []
	for frame: int in range(1, 34):
		diver.objects.step_movements()
		if frame in [1, 4, 5, 13, 17, 29, 33]:
			bobs.append(diver.object().jump_y)
	assert_eq(bobs, [1, 1, 2, 4, 3, 0, 1], "the underwater dummy bobs the player from its first callback")


static func _heal_art(data: GameData) -> void:
	var anims: Array = [[0x10000, 0xFFFE], [0x100000, 0x100001, 0xFFFF]]
	data._world_scripts["heal_templates"] = {}
	for art: int in Gen3HealMachine.Art.values():
		data._world_scripts["heal_templates"][str(art)] = {"width": 8, "height": 8, "images": 5, "anims": anims,
			"palette_tag": Gen3HealMachine.GLOW_PALETTE_TAG}


func _surfing_avatar(id: StringName, shore: bool, flags: int = Gen3PlayerAvatar.Flag.SURFING) -> Gen3PlayerAvatar:
	var objects: Gen3ObjectEvents = _grass_objects(id, 0x10)
	objects.objects[0] = Gen3ObjectEvents.ObjectEvent.new()
	var data: GameData = objects.camera.data
	data._world_scripts["object_graphics"] = []
	for graphics: int in 256:
		data._world_scripts["object_graphics"].append({"width": 16, "height": 32, "anims": 0})
	var hoenn: Array = [[0x10000, 0xFFFE], [0x10001, 0xFFFE], [0x10002, 0xFFFE], [0x410002, 0xFFFE]]
	var frlg: Array = [[0x300000, 0x300001, 0xFFFE], [0x300002, 0x300003, 0xFFFE],
		[0x300004, 0x300005, 0xFFFE], [0x700004, 0x700005, 0xFFFE]]
	data._world_scripts["surf_blob_template"] = {"8": {"width": 32, "height": 32, "images": 5,
		"anims": frlg if id == RomRegistry.FIRERED else hoenn, "palette_tag": 0xFFFF}}
	var grid: Gen3MapGrid = objects.camera.grid
	grid.blocks.fill(0x1010)
	if shore:
		grid.set_metatile_entry(12, 13, 0x3000)
	var avatar: Gen3PlayerAvatar = Gen3PlayerAvatar.open(objects, Vector2i(12, 12), 1, 0)
	avatar.object().current_elevation = 1
	avatar.object().previous_elevation = 1
	avatar.transition(flags)
	return avatar


func test_ash_leaves_the_grass_once_its_puff_shows_and_the_grass_then_covers_the_feet() -> void:
	for id: StringName in [RomRegistry.RUBY, RomRegistry.EMERALD]:
		var objects: Gen3ObjectEvents = _landing_objects(id, 0x24)
		objects.camera.data._world_scripts["map_effect_templates"]["7"] = {"width": 16, "height": 16, "images": 5,
			"anims": [[0xC0000, 0xC0001, 0xFFFF]], "palette_tag": 0x1005, "palette_offset": 9}
		var player: Gen3ObjectEvents.ObjectEvent = objects.objects[0]
		objects.step_movements()
		objects.start_ash(player, 2, [])
		var grass: Array = []
		for frame: int in 6:
			objects.step_movements()
			grass.append([objects.camera.grid.metatile_id_at(player.current.x, player.current.y), objects.sprites.effects.any(
				func(row: Dictionary) -> bool: return int(row["request"]["effect_id"]) == 4)])
		assert_eq(grass, [[0x24, false], [0x24, false], [0x24, false], [0x24, false], [2, false], [2, true]], id)


func _landing_objects(id: StringName, behavior: int) -> Gen3ObjectEvents:
	var objects: Gen3ObjectEvents = _grass_objects(id, behavior)
	var data: GameData = objects.camera.data
	data._world_scripts["surfable_behaviors"] = [0x10]
	data._world_scripts["map_effect_templates"] = {}
	for effect: int in [5, 10, 14, 15, 16]:
		data._world_scripts["map_effect_templates"][str(effect)] = {"width": 16, "height": 16 if effect in [5, 14] else 8,
			"images": 5, "anims": [[0x30000, 0x30001, 0xFFFF], [0x40000, 0x40001, 0xFFFE]],
			"palette_tag": 0x1005 if effect == 5 else 0x1004, "palette_offset": 9}
	data._world_scripts["ash_template"] = {"49": {"width": 16, "height": 16, "images": 5,
		"anims": [[0x80000, 0x80001, 0xFFFF]], "palette_tag": 0x100D, "palette_offset": 9}}
	return objects


func _grass_objects(id: StringName, behavior: int) -> Gen3ObjectEvents:
	var objects: Gen3ObjectEvents = _field_objects(id)
	var data: GameData = objects.camera.data
	data._sections["gba_graphics"] = true
	var pixels := PackedByteArray()
	pixels.resize(128)
	pixels.fill(0x11)
	data._world_tilesets = {"sprite_images": {"1": {"bytes": pixels}},
		"object_palettes": {"9": {"bytes": PackedByteArray([31, 0])}}}
	data._world_scripts["sprite_images"] = {"5": [[1, 128], [1, 128], [1, 128], [1, 128], [1, 128], [1, 128]]}
	data._world_scripts["grass_templates"] = {}
	data._world_scripts["sprite_anims"] = {}
	for effect: int in [4, 12, 17, 18, 41]:
		var words: Array = [0xA0001, 0xA0002, 0xA0003, 0xA0004, 0xA0000, 0xFFFF]
		if effect == 17:
			words = [0x30001, 0x30002, 0x40000, 0x40003, 0x40000, 0x40003, 0x40000, 0xFFFF]
		elif effect == 12:
			words = [0x80000, 0x80001, 0x80002, 0x80003, 0xFFFF]
		elif effect == 41:
			words = [0x40000, 0x40001, 0xFFFF]
		elif effect == 18:
			words = [0x40000, 0x40001, 0x80002, 0x80003, 0x80004, 0x80005, 0xFFFF]
		data._world_scripts["grass_templates"][str(effect)] = {"width": 16, "height": 8 if effect == 12 else 16,
			"images": 5, "anims": [words], "palette_tag": 0x1005, "palette_offset": 9}
	data._world_scripts["object_graphics"] = [{"width": 16, "height": 32, "anims": 0}]
	var object := Gen3ObjectEvents.ObjectEvent.new()
	object.active = true
	object.local_id = 1
	object.current = Vector2i(12, 12)
	object.previous = object.current
	object.pixel_position = object.current * 16
	objects.objects[0] = object
	objects.camera.grid.set_metatile_entry(12, 12, 0x3000 | behavior)
	return objects


## A field heart and weather share sprite.c's tagged slots; fixed weather slots overwrite an earlier effect.
## Existing weather streams start with an empty palette bank and cannot expose allocation order or exhaustion.
func test_field_effect_palettes_share_weather_allocation_and_release() -> void:
	for id: StringName in [RomRegistry.RUBY, RomRegistry.EMERALD]:
		var objects: Gen3ObjectEvents = _field_objects(id)
		var palettes: Gen3Palette = objects.sprites.palette
		var info: Dictionary = {"palette_tag": 0x1004, "palette": 2, "palette_bytes": PackedByteArray([31, 0])}
		var slot: int = objects.sprites.load_effect_palette(info)
		assert_eq(slot, 12 if id == RomRegistry.RUBY else 2)
		var weather := Gen3FieldWeather.new(objects.camera.data, palettes, objects.events)
		weather.start()
		assert_eq([weather.contrast_slot, weather.picture_slot], [13, 14])
		objects.sprites.weather = weather
		weather.set_current_and_next_no_delay(Gen3FieldWeather.Weather.RAIN)
		weather.run_tasks()
		assert_false(weather.sprites.pool.is_empty())
		objects.sprites.free_effect_palette({"palette": weather.contrast_slot})
		assert_eq(palettes.sprite_index(0x1200), weather.contrast_slot, "live weather sprites retain their palette")
		assert_eq(palettes.unfaded_color(256 + 12 * 16), 31)
		assert_eq(objects.sprites.load_effect_palette(info), slot)
		assert_eq(palettes.alloc_sprite(77), 15)
		assert_eq(palettes.alloc_sprite(88), 0xFF)
		objects.sprites.free_effect_palette({"palette": slot})
		assert_eq(palettes.alloc_sprite(88), 12 if id == RomRegistry.RUBY else 0xFF)
		objects.sprites.init_palettes(1)
		assert_eq(palettes.alloc_sprite(99), 12 if id == RomRegistry.RUBY else 8)
		objects.sprites.init_palettes(0)
		assert_eq(palettes.alloc_sprite(0xFFFF), 12)
		assert_eq(palettes.alloc_sprite(99), 12)


## Gate turns share temp-var bytes, static probes never turn, and only collision
## 1 blocks the arm. Stationary non-puzzle avatar probes miss all three seams.
func test_rotating_gate_collision_turns_shared_vars_once_and_preserves_static_queries() -> void:
	var objects: Gen3ObjectEvents = _field_objects(RomRegistry.EMERALD)
	objects.camera.group = 12
	objects.camera.number = 1
	var avatar: Gen3PlayerAvatar = Gen3PlayerAvatar.open(objects, Vector2i(12, 12), 4, 0)
	objects.events.var_set(0x4003, 0xA5A5)
	objects.events.var_set(0x4004, 0xBEEF)
	avatar.load_rotating_gates(true)
	assert_eq(objects.events.var_get(0x4000), 0x0201)
	assert_eq(objects.events.var_get(0x4003), 0x0200)
	assert_eq(objects.events.var_get(0x4004), 0xBEEF)
	# Gate 0, rotated east: push its south arm by walking west.
	var at := Vector2i(12, 14)
	assert_eq(avatar.collision_at(avatar.object(), at, 3, true), {"collision": 0, "requests": []})
	assert_eq(avatar.gate_orientation(0), 1)
	var result: Dictionary = avatar.collision_at(avatar.object(), at, 3)
	assert_eq(result, {"collision": 0, "requests": [{"kind": "rotate_gate", "gate": 0,
		"orientation": 1, "rotation": 2}]})
	assert_eq(objects.events.var_get(0x4000), 0x0202)
	avatar.load_rotating_gates()
	assert_eq(avatar.gate_orientation(0), 2)
	avatar.load_rotating_gates(true)
	objects.camera.grid.blocks[13 + 32 * 14] = 0x3400
	assert_eq(avatar.collision_at(avatar.object(), at, 3, true)["collision"], 8)
	assert_eq(avatar.collision_at(avatar.object(), at, 3)["collision"], 8)
	assert_eq(avatar.gate_orientation(0), 1)
	for collision: int in [2, 3]:
		objects.camera.grid.blocks[13 + 32 * 14] = 0x3000 | (collision << 10)
		avatar.load_rotating_gates(true)
		avatar.object().current = at + Vector2i(1, 0)
		var requests: Array = []
		avatar.collide(avatar.check_collision(3), 3, requests)
		assert_eq(requests, [{"kind": "rotate_gate", "gate": 0, "orientation": 1, "rotation": 2}])
		assert_eq(avatar.gate_orientation(0), 2)
	objects.camera.group = 0
	assert_eq(avatar.rotating_gate_collision(3, at), {"collision": 0, "requests": []})
	assert_eq(avatar.gate_orientation(0), 2)


## ARM callback traces protect every patrol's return axis, range turns,
## blocked in-place steps, fixed facing and each pace through freeze/hold gates.
## Existing held-action tests never dispatch an autonomous movement type.
func test_autonomous_patrol_frames_match_each_cartridge_engine() -> void:
	var digests: Dictionary = {
		RomRegistry.RUBY: "0d8353eb92e0df59191440a52c955957adae918f",
		RomRegistry.SAPPHIRE: "0d8353eb92e0df59191440a52c955957adae918f",
		RomRegistry.FIRERED: "0c0a12d599b9292d1760b8c39bdedd3bbb03a230",
		RomRegistry.LEAFGREEN: "0c0a12d599b9292d1760b8c39bdedd3bbb03a230",
		RomRegistry.EMERALD: "adb004e3736ee73894a1658beb8215a51cb45cd2",
	}
	for id: StringName in digests:
		var objects: Gen3ObjectEvents = _movement_objects(id)
		var lines := PackedStringArray()
		var types: Array = range(7, 11) + range(0x19, 0x35) + range(0x40, 0x4D)
		if id == RomRegistry.EMERALD:
			types += range(0x4D, 0x51)
		for type: int in types:
			for scenario: int in 7:
				lines.append_array(_patrol_trace(objects, type, scenario))
		var output: String = "\n".join(lines) + "\n"
		assert_eq(output.sha1_text(), digests[id], str(id))


func _movement_objects(id: StringName) -> Gen3ObjectEvents:
	var field: Gen3ObjectEvents = _field_objects(id)
	var types: Array = []
	for type: int in 81:
		types.append({"ranged": false, "facing": [2, 1, 3, 4][type - 0x19] if type >= 0x19 and type <= 0x1C else 4})
	field.camera.data._world_scripts["movement_types"] = types
	var data: GameData = field.camera.data
	data._sections["gba_graphics"] = true
	var pixels := PackedByteArray()
	pixels.resize(128)
	pixels.fill(0x11)
	data._world_tilesets = {"sprite_images": {"1": {"bytes": pixels}},
		"object_palettes": {"9": {"bytes": PackedByteArray([31, 0])}}}
	data._world_scripts["sprite_images"] = {"5": [[1, 128], [1, 128], [1, 128], [1, 128], [1, 128]]}
	data._world_scripts["ash_template"] = {"49": {"width": 16, "height": 16, "images": 5,
		"anims": [[0x60000, 0x60001, 0x60002, 0x60003, 0x60004, 0xFFFF]],
		"palette_tag": 0x100D, "palette_offset": 9}}
	return Gen3ObjectEvents.new(field.camera, field.events)


func _patrol_trace(objects: Gen3ObjectEvents, type: int, scenario: int) -> PackedStringArray:
	var object := Gen3ObjectEvents.ObjectEvent.new()
	object.active = true
	object.movement_type = type
	object.initial = Vector2i(12, 12)
	object.current = object.initial
	object.previous = Vector2i(11, 12)
	object.pixel_position = object.current * 16
	object.facing = 4
	object.movement_direction = 4
	object.current_elevation = 3
	object.previous_elevation = 3
	object.movement_range = Vector2i(2, 3)
	object.facing_locked = scenario == 2
	objects.objects[0] = object
	objects.camera.grid.set_metatile_entry(13, 12, 0x3400 if scenario == 1 else (0x1000 if scenario == 6 else 0x3000))
	var other := Gen3ObjectEvents.ObjectEvent.new()
	other.active = scenario == 5
	other.current = Vector2i(13, 12)
	other.previous = Vector2i(12, 13)
	other.current_elevation = 3
	objects.objects[1] = other
	var lines := PackedStringArray()
	for frame: int in range(1, 193):
		if scenario == 3 and frame in [9, 13]:
			object.frozen = frame == 9
		if scenario == 4:
			if frame == 85:
				objects.set_held_movement(object, 2)
			if frame == 100:
				Gen3ObjectEvents.clear_held_movement_if_finished(object)
		objects.step_movements()
		var pixels: Vector2i = object.pixel_position - Vector2i(192, 192)
		lines.append(",".join([type, scenario, frame, object.current.x, object.current.y,
			object.previous.x, object.previous.y, pixels.x, pixels.y, object.facing,
			object.movement_direction, object.previous_movement_direction, object.direction_sequence_index,
			object.movement_state, object.movement_action, int(object.single_movement_active),
			int(object.held_movement_active), int(object.held_movement_finished), int(object.frozen), int(object.invisible)]))
	return lines


## Original ARM callbacks protect random draw order, waits, weighted facings,
## trainer running reactions and freeze/hold resumption, absent from patrols.
func test_random_movement_frames_match_each_cartridge_engine() -> void:
	var digests: Dictionary = {
		RomRegistry.RUBY: "245271b5078f4456c2f52553262e3996241f6c2b",
		RomRegistry.SAPPHIRE: "245271b5078f4456c2f52553262e3996241f6c2b",
		RomRegistry.FIRERED: "f2e2f783da403b37d47183b08f0c6935d8a8e6b1",
		RomRegistry.LEAFGREEN: "f2e2f783da403b37d47183b08f0c6935d8a8e6b1",
		RomRegistry.EMERALD: "245271b5078f4456c2f52553262e3996241f6c2b",
	}
	for id: StringName in digests:
		var objects: Gen3ObjectEvents = _movement_objects(id)
		var lines := PackedStringArray()
		for type: int in range(1, 7) + range(0xD, 0x19):
			for scenario: int in 9:
				lines.append_array(_random_trace(objects, type, scenario))
		var output: String = "\n".join(lines) + "\n"
		assert_eq(output.sha1_text(), digests[id], str(id))


func _random_trace(objects: Gen3ObjectEvents, type: int, scenario: int) -> PackedStringArray:
	var object := Gen3ObjectEvents.ObjectEvent.new()
	object.active = true
	object.local_id = 1
	object.movement_type = type
	object.initial = Vector2i(12, 12)
	object.current = object.initial
	object.previous = Vector2i(11, 12)
	object.pixel_position = object.current * 16
	object.facing = 4
	object.movement_direction = 4
	object.current_elevation = 3
	object.previous_elevation = 3
	object.movement_range = Vector2i(2, 3)
	object.facing_locked = scenario == 2
	object.trainer_type = 1 if scenario == 5 else 3 if scenario == 6 else 2 if scenario == 7 else 0
	object.trainer_range = 4
	objects.objects[0] = object
	objects.events.random.value = 0x1234 + scenario
	objects.camera.grid.set_metatile_entry(13, 12, 0x3400 if scenario == 1 else 0x3000)
	var player := Gen3ObjectEvents.ObjectEvent.new()
	player.active = true
	player.local_id = Gen3ObjectEvents.LOCALID_PLAYER
	player.current_elevation = 15
	player.previous_elevation = 15
	player.current = Vector2i(25, 25)
	player.previous = player.current
	objects.objects[1] = player
	var lines := PackedStringArray()
	for frame: int in range(1, 1537 if scenario >= 5 else 513):
		if scenario == 3 and frame in [9, 25]:
			object.frozen = frame == 9
		if scenario == 4:
			if frame == 85:
				objects.set_held_movement(object, 2)
			if frame == 100:
				Gen3ObjectEvents.clear_held_movement_if_finished(object)
		if scenario >= 5:
			player.current = Vector2i(12 + ((frame / 16) % 9) - 4, 12 + ((frame / 144) % 9) - 4)
			player.previous = player.current
		objects.step_movements(scenario >= 5 and frame % 13 != 0)
		var pixels: Vector2i = object.pixel_position - Vector2i(192, 192)
		var waiting: bool = object.movement_state == (2 if type >= 0x17 else 3)
		lines.append(",".join([type, scenario, frame, object.current.x, object.current.y,
			object.previous.x, object.previous.y, pixels.x, pixels.y, object.facing,
			object.movement_direction, object.previous_movement_direction, object.movement_state,
			object.movement_action, int(object.single_movement_active), int(object.held_movement_active),
			int(object.held_movement_finished), int(object.frozen), object.movement_delay if waiting else 0,
			objects.events.random.value]))
	return lines


## Copy callbacks must latch entry facing, gate tile centers and check landing
## cells before grass-limited movement. Held-action and random traces miss this.
func test_copy_player_frames_match_each_cartridge_engine() -> void:
	var digests: Dictionary = {
		RomRegistry.RUBY: "8df6e03ba616d1b74a732e16cd7155476d314ad4", RomRegistry.SAPPHIRE: "8df6e03ba616d1b74a732e16cd7155476d314ad4",
		RomRegistry.FIRERED: "fb9e2094d414d336ff9c23bf254c9faf60dfb513", RomRegistry.LEAFGREEN: "fb9e2094d414d336ff9c23bf254c9faf60dfb513", RomRegistry.EMERALD: "8df6e03ba616d1b74a732e16cd7155476d314ad4",
	}
	for id: StringName in digests:
		var objects: Gen3ObjectEvents = _copy_objects(id)
		var lines := PackedStringArray()
		for type: int in range(0x35, 0x39) + range(0x3B, 0x3F):
			for initial: int in range(1, 5):
				for direction: int in range(1, 5):
					if initial != 2 or direction != 4:
						lines.append_array(_copy_trace(objects, type, initial, direction, 1, 0))
			for copy: int in 11:
				for scenario: int in 9:
					lines.append_array(_copy_trace(objects, type, 2, 4, copy, scenario))
		var output: String = "\n".join(lines) + "\n"
		assert_eq(output.sha1_text(), digests[id], str(id))


func _copy_objects(id: StringName) -> Gen3ObjectEvents:
	var field: Gen3ObjectEvents = _movement_objects(id)
	for type: int in range(0x35, 0x39) + range(0x3B, 0x3F):
		field.camera.data._world_scripts["movement_types"][type]["facing"] = [2, 1, 3, 4][(type - 0x35 if type < 0x3B else type - 0x3B)]
	return Gen3ObjectEvents.new(field.camera, field.events)


func _copy_trace(objects: Gen3ObjectEvents, type: int, initial: int, direction: int, copy: int, scenario: int) -> PackedStringArray:
	var object := Gen3ObjectEvents.ObjectEvent.new()
	object.active = true
	object.local_id = 1
	object.movement_type = type
	object.initial = Vector2i(12, 12)
	object.current = object.initial
	object.previous = Vector2i(11, 12)
	object.pixel_position = object.current * 16
	object.facing = 4
	object.movement_direction = 4
	object.current_elevation = 3
	object.previous_elevation = 3
	object.movement_range = Vector2i(2, 3)
	object.facing_locked = scenario == 5
	object.current_behavior = [2, 2, 3, 0xD1, 0, 2, 2, 2, 2][scenario]
	objects.objects[0] = object
	objects.camera.grid.blocks.fill(0x3000 | object.current_behavior)
	objects.camera.grid.set_metatile_entry(13, 12, (0x3400 if scenario == 1 else 0x3000) | object.current_behavior)
	var player := Gen3ObjectEvents.ObjectEvent.new()
	player.active = true
	player.local_id = Gen3ObjectEvents.LOCALID_PLAYER
	player.current_elevation = 15
	player.previous_elevation = 15
	player.facing = initial
	player.movement_direction = direction
	player.player_copyable_movement = copy
	player.movement_action = -1 if scenario == 6 else 0
	player.current = Vector2i(25, 25)
	player.previous = player.current
	objects.objects[1] = player
	var lines := PackedStringArray()
	for frame: int in range(1, 35):
		if scenario == 8:
			if frame == 2:
				player.facing = initial % 4 + 1
			if frame in [9, 13]:
				object.frozen = frame == 9
			if frame == 17:
				objects.set_held_movement(object, 2)
			if frame == 22:
				Gen3ObjectEvents.clear_held_movement_if_finished(object)
		objects.step_movements(false, scenario == 7)
		var pixels: Vector2i = object.pixel_position - Vector2i(192, 192)
		lines.append(",".join([type, initial, direction, copy, scenario, frame, object.current.x, object.current.y,
			object.previous.x, object.previous.y, pixels.x, pixels.y, object.jump_y, object.facing,
			object.movement_direction, object.previous_movement_direction, object.direction_sequence_index,
			object.movement_state, object.movement_action, int(object.single_movement_active),
			int(object.held_movement_active), int(object.held_movement_finished), int(object.frozen), int(object.invisible)]))
	return lines


## Mew's rock avoidance and step-counter choices cannot be inferred from the
## normal direction-copy traces, which never enter Faraway Island.
func test_mew_copy_callback_matches_original_escape_decisions() -> void:
	var objects: Gen3ObjectEvents = _copy_objects(RomRegistry.EMERALD)
	objects.camera.group = 26
	objects.camera.number = 57
	objects.camera.grid._flags = {1: true, 2: true, 3: true, 4: true}
	var lines := PackedStringArray()
	for at: Vector2i in [Vector2i(20, 15), Vector2i(22, 17), Vector2i(24, 15), Vector2i(26, 17),
			Vector2i(15, 16), Vector2i(17, 18), Vector2i(19, 19), Vector2i(21, 21)]:
		for dx: int in range(-2, 3):
			for dy: int in range(-2, 3):
				for direction: int in 5:
					for mask: int in 16:
						for steps: int in [0, 1, 8, 9, 65535]:
							lines.append(_mew_trace(objects, at, Vector2i(dx, dy), direction, mask, steps))
	var output: String = "\n".join(lines) + "\n"
	assert_eq(output.sha1_text(), "0139e3695fc37632d1b5fdfef77423fc2f3c99a0")


func _mew_trace(objects: Gen3ObjectEvents, at: Vector2i, delta: Vector2i, direction: int, mask: int, steps: int) -> String:
	var mew := Gen3ObjectEvents.ObjectEvent.new()
	mew.active = true
	mew.local_id = 1
	mew.map_number = 57
	mew.map_group = 26
	mew.graphics_id = 229
	mew.movement_type = 0x3C
	mew.current = at
	mew.previous = at
	mew.pixel_position = at * 16
	mew.facing = 4
	mew.movement_direction = 4
	mew.current_elevation = 3
	mew.previous_elevation = 3
	mew.invisible = true
	objects.objects[0] = mew
	objects.camera.grid.blocks.fill(0x3000)
	for side: int in range(1, 5):
		var cell: Vector2i = at + Gen3FieldCamera.DIRECTIONS[side]
		objects.camera.grid.set_metatile_entry(cell.x, cell.y, 0x3002 if mask & (1 << (side - 1)) else 0x3000)
	var player := Gen3ObjectEvents.ObjectEvent.new()
	player.active = true
	player.local_id = Gen3ObjectEvents.LOCALID_PLAYER
	player.facing = 2
	player.movement_direction = maxi(direction, 1)
	player.player_copyable_movement = 2
	player.movement_action = 0
	player.current_elevation = 15
	player.previous_elevation = 15
	player.previous = at + delta
	player.current = player.previous + Gen3FieldCamera.DIRECTIONS[direction]
	objects.objects[1] = player
	objects.events.var_set(0x403A, steps)
	objects.step_movements()
	var pixels: Vector2i = mew.pixel_position - at * 16
	return ",".join([at.x, at.y, delta.x, delta.y, direction, mask, steps, mew.current.x, mew.current.y,
		mew.previous.x, mew.previous.y, pixels.x, pixels.y, mew.jump_y, mew.facing,
		mew.movement_direction, mew.previous_movement_direction, mew.direction_sequence_index,
		mew.movement_state, mew.movement_action, int(mew.single_movement_active),
		int(mew.held_movement_active), int(mew.held_movement_finished), int(mew.frozen), int(mew.invisible)])


## A missing entry facing yields DIR_NONE; native collision reads outside its
## callback table. Rejecting it centrally keeps copy actions on the same tile.
func test_copy_player_without_entry_direction_refuses_translation() -> void:
	var objects: Gen3ObjectEvents = _copy_objects(RomRegistry.EMERALD)
	_copy_trace(objects, 0x35, 0, 4, 2, 0)
	assert_eq(objects.objects[0].current, Vector2i(12, 12))
	assert_eq(objects.objects[0].previous, Vector2i(12, 12))


## An action already selected finishes without reading the player again.
## Returning early on a missing player stalls it; the frame sweeps retain one.
func test_copy_player_selected_action_finishes_after_player_removal() -> void:
	var objects: Gen3ObjectEvents = _copy_objects(RomRegistry.EMERALD)
	_copy_trace(objects, 0x35, 2, 1, 2, 0)
	objects.objects[1].active = false
	for frame: int in 14:
		objects.step_movements()
	assert_eq(objects.objects[0].previous, objects.objects[0].current)
	assert_eq(objects.objects[0].movement_state, 1)
	assert_false(objects.objects[0].single_movement_active)


## Disguise callbacks spawn before the freeze/hold gate, once per object.
## Moving initialization into autonomous dispatch hides frozen and scripted
## trainers; existing patrol traces never use either disguise movement type.
func test_disguises_spawn_once_even_when_frozen_or_held() -> void:
	for id: StringName in [RomRegistry.RUBY, RomRegistry.SAPPHIRE, RomRegistry.FIRERED,
			RomRegistry.LEAFGREEN, RomRegistry.EMERALD]:
		for type: int in [0x39, 0x3A]:
			for held: bool in [false, true]:
				var objects: Gen3ObjectEvents = _movement_objects(id)
				var template: Dictionary = Gen3ObjectEvents.EMPTY_TEMPLATE.duplicate()
				template.merge({"local_id": 42, "movement_type": type, "x": 5, "y": 5}, true)
				var object: Gen3ObjectEvents.ObjectEvent = objects.objects[objects.spawn(template, 7, 9)]
				object.frozen = true
				if held:
					assert_false(objects.set_held_movement(object, 0))
				var effects: Array = objects.step_movements().filter(
					func(request: Dictionary) -> bool: return request["kind"] == "field_effect")
				assert_eq(effects, [{"kind": "field_effect", "effect_id": type - 0x1D,
					"object_id": 0, "local_id": 42, "map_number": 7, "map_group": 9}])
				assert_eq(object.direction_sequence_index, 1)
				assert_eq(objects.step_movements(), [])
				assert_eq(object.current, Vector2i(12, 12))


## Original ARM reveal/effect/animation callbacks across forty frames catch
## early completion, reordered END handling and effects frozen by held actions.
func test_disguise_reveal_frames_match_each_cartridge_engine() -> void:
	for id: StringName in [RomRegistry.RUBY, RomRegistry.SAPPHIRE, RomRegistry.FIRERED,
			RomRegistry.LEAFGREEN, RomRegistry.EMERALD]:
		var lines := PackedStringArray()
		for type: int in [0x39, 0x3A]:
			var objects: Gen3ObjectEvents = _movement_objects(id)
			var object := Gen3ObjectEvents.ObjectEvent.new()
			object.active = true
			object.movement_type = type
			objects.objects[0] = object
			objects.step_movements()
			assert_false(objects.set_held_movement(object, 0x67 if objects._frlg else 0x59))
			for frame: int in range(1, 41):
				objects.step_movements()
				lines.append(",".join([type, frame, object.direction_sequence_index,
					object.disguise_state, int(object.disguise_ready),
					int(object.held_movement_finished), int(object.disguise_spawned)]))
			Gen3ObjectEvents.clear_held_movement_if_finished(object)
			assert_eq(objects.step_movements(), [])
			assert_false(objects.set_held_movement(object, 0x67 if objects._frlg else 0x59))
			assert_eq(objects.step_movements(), [])
			assert_true(object.held_movement_finished)
		assert_eq(("\n".join(lines) + "\n").sha1_text(), "848252bdb8c21ea508b4818c45b2def911583d3e", str(id))


## A removed trainer's pool slot can be reused before the next sprite callback.
## Dropping effects with the slot leaks the old disguise; frame-only traces
## never remove or replace the linked object.
func test_removed_disguise_stops_before_reused_slot_spawns_its_effect() -> void:
	for outside: bool in [false, true]:
		var objects: Gen3ObjectEvents = _movement_objects(RomRegistry.EMERALD)
		var template: Dictionary = Gen3ObjectEvents.EMPTY_TEMPLATE.duplicate()
		template.merge({"local_id": 42, "movement_type": 0x39}, true)
		objects.spawn(template, 7, 9)
		objects.step_movements()
		if outside:
			objects.camera.pos = Vector2i(100, 100)
			objects.remove_outside_view()
		else:
			objects.remove(42, 7, 9)
		template["local_id"] = 43
		template["movement_type"] = 0x3A
		assert_eq(objects.spawn(template, 7, 9), 0)
		var effects: Array = objects.step_movements().filter(
			func(request: Dictionary) -> bool: return request.has("effect_id"))
		assert_eq(effects, [
			{"kind": "stop_field_effect", "effect_id": 28, "object_id": 0, "local_id": 42, "map_number": 7, "map_group": 9},
			{"kind": "field_effect", "effect_id": 29, "object_id": 0, "local_id": 43, "map_number": 7, "map_group": 9},
		])
		assert_eq(objects.step_movements(), [])


func test_reveal_dispatch_does_not_read_patrol_state_as_disguise_state() -> void:
	for id: StringName in [RomRegistry.RUBY, RomRegistry.FIRERED, RomRegistry.EMERALD]:
		var objects: Gen3ObjectEvents = _movement_objects(id)
		var object := Gen3ObjectEvents.ObjectEvent.new()
		object.active = true
		object.direction_sequence_index = 35
		objects.objects[0] = object
		assert_false(objects.set_held_movement(object, 0x67 if objects._frlg else 0x59))
		objects.step_movements()
		assert_true(object.held_movement_finished)


## The reveal clock alone misses absent OAM, linked-position drift and early palette release.
func test_ash_puff_draws_at_its_cell_and_finishes_from_its_animation() -> void:
	for id: StringName in [RomRegistry.RUBY, RomRegistry.SAPPHIRE, RomRegistry.FIRERED,
			RomRegistry.LEAFGREEN, RomRegistry.EMERALD]:
		var objects: Gen3ObjectEvents = _movement_objects(id)
		var object := Gen3ObjectEvents.ObjectEvent.new()
		object.active = true
		object.local_id = 1
		object.current = Vector2i(12, 12)
		object.previous = object.current
		object.subpriority = 0
		objects.objects[0] = object
		objects.camera.data._world_scripts["ash_template"]["49"]["anims"] = [
			[0x20000, 0x20001, 0x20002, 0x20003, 0x20004, 0xFFFF]]
		var requests: Array = []
		objects.start_effect_sprite(object, 0, 49, -1, false, requests)
		objects.step_movements()
		var oam: Array = objects.sprites.oam(objects, objects.camera.screen_origin())
		assert_eq(oam.size(), 1, str(id))
		if oam.is_empty():
			continue
		var position: Vector2i = objects.camera.sprite_position(object.current) + objects.camera.sprite_coord_offset()
		assert_eq(Vector2i(oam[0]["x"], oam[0]["y"]), Vector2i(position.x & 511, position.y & 255))
		assert_eq(oam[0]["priority"], 2)
		assert_eq(oam[0]["tiles"].size(), 128)
		object.active = false
		object.current += Vector2i(1, 1)
		for frame: int in 10:
			objects.step_movements()
		assert_true(objects.field_effect_active(49), "the END frame remains drawn until the next callback")
		assert_eq(objects.sprites.oam(objects, Vector2i.ZERO), oam, "the puff stays anchored after its trainer leaves")
		objects.step_movements()
		assert_false(objects.field_effect_active(49))
		assert_true(objects.sprites.oam(objects, Vector2i.ZERO).is_empty())
		assert_false(objects.sprites.palette.sprite_tags.has(12), "the last puff releases the shared ash palette")


## A buried trainer's reveal hands off to `trainer_see.c`'s task: the task's
## first run on the next frame, the puff's animCmdIndex 2 on its 13th pass, the
## callback stop after END, and the facing type written to the saved template.
## The task clears the finished flag every frame, so a jump that reran past its
## sixteen frames would index outside the jump table.
func test_buried_trainer_reveal_follows_the_trainer_see_task_clock() -> void:
	for id: StringName in [RomRegistry.RUBY, RomRegistry.FIRERED, RomRegistry.EMERALD]:
		var objects: Gen3ObjectEvents = _movement_objects(id)
		var template: Dictionary = Gen3ObjectEvents.EMPTY_TEMPLATE.duplicate()
		template.merge({"local_id": 42, "movement_type": 0x3F, "x": 5, "y": 5}, true)
		objects.templates = [template.duplicate()]
		var object: Gen3ObjectEvents.ObjectEvent = objects.objects[objects.spawn(template, objects.camera.number, objects.camera.group)]
		var player := Gen3ObjectEvents.ObjectEvent.new()
		player.active = true
		player.current = object.current + Vector2i(-3, 1)
		objects.objects[1] = player
		var see := Gen3TrainerSee.new(objects, null)
		objects.step_movements()
		assert_true(object.fixed_priority, str(id))
		assert_false(object.held_movement_active)
		assert_false(objects.set_held_movement(object, 0x67 if objects._frlg else 0x59))
		var puffs: Array = []
		for frame: int in range(1, 36):
			for request: Dictionary in see.run_tasks() + objects.step_movements():
				if request.get("effect_id", -1) == Gen3ObjectEvents.ASH_PUFF:
					puffs.append([frame, request["kind"], request.get("at", object.current)])
			if frame == 1:
				assert_false(object.held_movement_finished, str(id))
			if frame == 2:
				assert_eq(object.facing, Gen3ObjectEvents.Direction.WEST)
			if frame in [15, 16]:
				assert_eq(object.fixed_priority, frame == 15, "%s frame %d" % [id, frame])
				assert_eq(object.jump_y, 0 if frame == 15 else -4)
			if frame == 31:
				assert_true(object.held_movement_finished)
				assert_eq(object.jump_y, 0)
			if frame == 34:
				assert_eq(object.movement_type, 0x3F)
		assert_eq(puffs, [[3, "field_effect", object.current], [34, "stop_field_effect", object.current]], str(id))
		assert_eq(object.movement_type, 9, str(id))
		assert_eq(int(objects.templates[0]["movement_type"]), 9)
		assert_true(object.held_movement_finished)
		assert_eq(object.current, object.previous)


## A seen trainer's approach follows `trainer_see.c`'s task clock: the icon's
## 60 frames and the callback pass after its END, one normal-pace walk per
## cell short of the player, then the saved template keeps the trainer's new
## facing and cell. Hoenn turns the player to the trainer; FRLG's turn is
## commented out. Script waits and battle setup never see these frames.
func test_trainer_approach_follows_the_trainer_see_task_clock() -> void:
	for id: StringName in [RomRegistry.RUBY, RomRegistry.FIRERED, RomRegistry.EMERALD]:
		var see: Gen3TrainerSee = _trainer_see(id, [[1, 5, 0, 1]])
		var trainer: Gen3ObjectEvents.ObjectEvent = see.objects.objects[1]
		assert_true(see.check_trainers(), str(id))
		assert_eq(see.approaching[0]["radius"], 4)
		var marks: Array = _approach_marks(see, 120)
		assert_eq(marks, [[1, "field_effect", 0], [62, "stop_field_effect", 0], [114, "script_enable", -1]], str(id))
		assert_eq(trainer.current, Vector2i(11, 12))
		assert_eq(trainer.movement_type, 10)
		assert_eq([see.objects.templates[0]["x"], see.objects.templates[0]["y"],
			see.objects.templates[0]["movement_type"]], [4, 5, 10])
		assert_eq(see.avatar.object().facing, 4 if id == RomRegistry.FIRERED else 3, str(id))


## Path checks differ by engine: Emerald starts past the trainer and ignores
## only its out-of-range bit, FRLG also tests the trainer's own cell, and
## Ruby's mask (pret's BUGFIX_TRAINERAPPROACH off) blocks on that bit alone.
## A beaten trainer's flag comes from its `trainerbattle` id.
func test_trainer_sight_keeps_each_engines_path_check() -> void:
	var cases: Dictionary = {"wall": [false, false, true], "own cell": [true, false, true],
		"out of range": [true, true, false], "beaten": [false, false, false]}
	var ids: Array = [RomRegistry.EMERALD, RomRegistry.FIRERED, RomRegistry.RUBY]
	for case: String in cases:
		for index: int in ids.size():
			var see: Gen3TrainerSee = _trainer_see(ids[index], [[1, 5, 0, 1]])
			match case:
				"wall":
					see.objects.camera.grid.set_impassable(10, 12, true)
				"own cell":
					see.objects.camera.grid.set_impassable(8, 12, true)
				"out of range":
					see.objects.objects[1].movement_range = Vector2i(1, 0)
				"beaten":
					see.objects.events.flag_set(Gen3TrainerSee.TRAINER_FLAGS_START + 5)
			assert_eq(see.check_trainers(), cases[case][index], "%s %s" % [case, ids[index]])


## Emerald pairs two seeing trainers only while two Pokémon can battle, and
## its double-battle modes need them; FRLG refuses only TRAINER_BATTLE_DOUBLE
## and takes the first trainer. The second Emerald trainer moves alone.
func test_trainer_check_pairs_emerald_trainers_and_gates_double_battles() -> void:
	var cases: Array = [
		[RomRegistry.EMERALD, 0, true, [1, 2]], [RomRegistry.EMERALD, 0, false, [1]],
		[RomRegistry.EMERALD, 7, false, [2]], [RomRegistry.EMERALD, 7, true, [1]],
		[RomRegistry.FIRERED, 4, false, [2]], [RomRegistry.FIRERED, 7, false, [1]],
		[RomRegistry.RUBY, 4, false, [1]],
	]
	for row: Array in cases:
		var see: Gen3TrainerSee = _trainer_see(row[0], [[1, 5, row[1], 1], [5, 1, 0, 3]])
		assert_true(see.check_trainers(row[2]), str(row))
		assert_eq(see.approaching.map(func(trainer: Dictionary) -> int: return trainer["slot"]), row[3], str(row))
	var pair: Gen3TrainerSee = _trainer_see(RomRegistry.EMERALD, [[1, 5, 0, 1], [5, 1, 0, 3]])
	pair.check_trainers()
	assert_true(pair.prepare_second_trainer())
	assert_eq(pair.approaching_id, 1)
	assert_true(pair.objects.objects[1].frozen)
	assert_false(pair.objects.objects[2].frozen)
	assert_false(pair.prepare_second_trainer())
	assert_eq(pair.approaching_id, 0)


## FRLG scrolls the camera to a trainer more than three cells above: an
## invisible object walks up the remaining cells at fast pace, the icon plays
## there, it walks back and is removed, then the trainer walks without the
## turn the other path gives it. A full object pool hides such a trainer.
func test_firered_trainer_above_the_view_scrolls_the_camera_object() -> void:
	var see: Gen3TrainerSee = _trainer_see(RomRegistry.FIRERED, [[5, 0, 0, 1]])
	see.objects.camera.pos = Vector2i(5, 5)
	var trainer: Gen3ObjectEvents.ObjectEvent = see.objects.objects[1]
	trainer.facing = Gen3ObjectEvents.Direction.SOUTH
	for slot: int in range(2, Gen3ObjectEvents.COUNT):
		see.objects.objects[slot].active = true
	assert_false(see.check_trainers())
	for slot: int in range(2, Gen3ObjectEvents.COUNT):
		see.objects.objects[slot].active = false
	assert_true(see.check_trainers())
	var marks: Array = _approach_marks(see, 185)
	assert_eq(marks, [[1, "camera_follow", 2], [25, "field_effect", 0], [86, "stop_field_effect", 0],
		[111, "camera_follow", 0], [179, "script_enable", -1]])
	assert_null(see.objects.by_identity(Gen3TrainerSee.LOCALID_CAMERA, 0, 0))
	assert_eq(trainer.current, Vector2i(12, 11))
	assert_eq(see.avatar.object().facing, 4)


## A stationary type re-faces from `dirn_to_anim`, which maps a diagonal to
## its south action; offsetting by the facing walked Emerald NPCs west after a
## scripted diagonal step. Corpus traces never reach a diagonal facing here.
func test_stationary_type_after_a_diagonal_walk_faces_south() -> void:
	var objects: Gen3ObjectEvents = _movement_objects(RomRegistry.EMERALD)
	var template: Dictionary = Gen3ObjectEvents.EMPTY_TEMPLATE.duplicate()
	template.merge({"local_id": 3, "movement_type": 8, "x": 5, "y": 5}, true)
	var object: Gen3ObjectEvents.ObjectEvent = objects.objects[objects.spawn(template, 0, 0)]
	objects.step_movements()
	assert_false(objects.set_held_movement(object, 0x8C))
	for frame: int in 20:
		objects.step_movements()
	assert_eq(object.facing, 7)
	var landed: Vector2i = object.current
	Gen3ObjectEvents.clear_held_movement_if_finished(object)
	for frame: int in 40:
		objects.step_movements()
	assert_eq(object.facing, Gen3ObjectEvents.Direction.SOUTH)
	assert_eq(object.current, landed)


## Emerald's `sAnim_GoSouth` cells are images 3, 0, 4, 0. Graphics 0's anims are in
## `sStepAnimTables`, so each step leads with the other foot and a face seeks the
## standing cell; graphics 1's are not, so a step resumes the running cell. A slow
## in-place walk adds a delay frame on odd counts and ends one cell on, not three.
func test_walk_step_anims_alternate_feet_only_on_listed_tables() -> void:
	var objects: Gen3ObjectEvents = _movement_objects(RomRegistry.EMERALD)
	_standard_anims(objects.camera.data)
	var movers: Array[Gen3ObjectEvents.ObjectEvent] = []
	for graphics: int in 2:
		var template: Dictionary = Gen3ObjectEvents.EMPTY_TEMPLATE.duplicate()
		template.merge({"local_id": graphics + 1, "graphics_id": graphics, "x": 5 + graphics * 4, "y": 5}, true)
		movers.append(objects.objects[objects.spawn(template, 0, 0)])
	var images: Array = [[], []]
	for step: int in 3:
		_hold_until_finished(objects, movers, 0x08, images)
	assert_eq(images, [[3, 4, 3], [3, 0, 4]])
	_hold_until_finished(objects, movers, 0x02, [[], []])
	assert_eq([movers[0].anim.anim_num, movers[0].anim.image, movers[1].anim.anim_num], [6, 2, 6])
	_hold_until_finished(objects, movers, 0x19, [[], []])
	assert_eq(movers[0].anim.cmd_index, 3)


func _hold_until_finished(objects: Gen3ObjectEvents, movers: Array[Gen3ObjectEvents.ObjectEvent],
		action: int, first_images: Array) -> void:
	for mover: Gen3ObjectEvents.ObjectEvent in movers:
		Gen3ObjectEvents.clear_held_movement(mover)
		objects.set_held_movement(mover, action)
	objects.step_movements()
	for index: int in movers.size():
		first_images[index].append(movers[index].anim.image)
	while not movers.all(func(mover: Gen3ObjectEvents.ObjectEvent) -> bool: return mover.held_movement_finished):
		objects.step_movements()


## pret's `sAnimTable_Standard` face and go rows; only the first table is listed.
static func _standard_anims(data: GameData) -> void:
	var anims: Array = []
	for cells: Array in [[0], [1], [2], [2 | 1 << 6], [3, 0, 4, 0], [5, 1, 6, 1], [7, 2, 8, 2],
			[7 | 1 << 6, 2 | 1 << 6, 8 | 1 << 6, 2 | 1 << 6]]:
		var duration: int = 16 if cells.size() == 1 else 8
		anims.append(cells.map(func(cell: int) -> int:
			return (cell & 0x3F) | duration << 16 | (cell >> 6) << 22) + [Gen3SpriteAnim.JUMP])
	data._world_scripts["object_graphics"] = [{"inanimate": false, "anims": 0}, {"inanimate": false, "anims": 1}]
	data._world_scripts["sprite_anims"] = {"0": anims, "1": anims}
	data._world_scripts["step_anims"] = {"0": [1, 3, 0, 2]}


## Trainers by [layout x, layout y, trainerbattle mode, trainer type]; the
## player stands at backup (12, 12) facing east and each trainer faces east.
func _trainer_see(id: StringName, trainers: Array) -> Gen3TrainerSee:
	var objects: Gen3ObjectEvents = _movement_objects(id)
	var avatar: Gen3PlayerAvatar = Gen3PlayerAvatar.open(objects, Vector2i(12, 12), 4, 0)
	var instructions: Dictionary = {}
	objects.camera.data._world_scripts["instructions"] = instructions
	for index: int in trainers.size():
		var row: Array = trainers[index]
		var script: int = 0x1000 + index * 8
		instructions[str(script)] = {"bytes": [0x5C, row[2], 5 + index, 0], "next_offset": script + 4}
		var template: Dictionary = Gen3ObjectEvents.EMPTY_TEMPLATE.duplicate()
		template.merge({"local_id": index + 1, "x": row[0], "y": row[1], "trainer_type": row[3],
			"trainer_sight_or_berry_tree_id": 5, "script_offset": script}, true)
		objects.templates.append(template)
		objects.spawn(template, 0, 0)
	return Gen3TrainerSee.new(objects, avatar)


## `[frame, kind, object or effect id]` for each camera, icon and script request.
func _approach_marks(see: Gen3TrainerSee, frames: int) -> Array:
	var marks: Array = []
	var requests: Array = see.start_approach()
	for frame: int in range(1, frames):
		requests.append_array(see.run_tasks())
		requests.append_array(see.objects.step_movements())
		for request: Dictionary in requests:
			if request["kind"] in ["camera_follow", "field_effect", "stop_field_effect", "script_enable"]:
				marks.append([frame, request["kind"], request.get("effect_id", request.get("object_id", -1))])
		requests.clear()
	return marks


## ARM movement and sprite clocks pin stage polling, both sparkle halves,
## natural withering versus picking, and initialization before a freeze gate.
func test_berry_field_frames_match_the_original_callbacks() -> void:
	for id: StringName in [RomRegistry.RUBY, RomRegistry.SAPPHIRE, RomRegistry.EMERALD]:
		var lines := PackedStringArray()
		for stage: int in 6:
			for scenario: int in 6:
				lines.append_array(_berry_field_trace(id, stage, scenario))
		assert_eq(("\n".join(lines) + "\n").sha1_text(), "fcf2d33034088159c3ae0321528d786399d0aa7b", str(id))


func _berry_field_trace(id: StringName, stage: int, scenario: int) -> PackedStringArray:
	var objects: Gen3ObjectEvents = _movement_objects(id)
	objects.camera.data._world_scripts["berries"] = [{"stage_minutes": 180, "min_yield": 2,
		"max_yield": 3, "berry_graphics": [61, 61, 62, 62, 62], "berry_palettes": [3, 4, 4, 4, 4]}]
	_berry_tree_anims(objects.camera.data)
	objects.camera.data._world_scripts["map_effect_templates"] = {"23": _sparkle_template()}
	objects.events.berries.plant(0, 1, stage)
	var object := Gen3ObjectEvents.ObjectEvent.new()
	object.active = true
	object.graphics_id = 61
	object.movement_type = 12
	object.current = Vector2i(12, 12)
	object.previous = object.current
	objects.objects[0] = object
	var lines := PackedStringArray()
	for frame: int in range(1, 401):
		if frame == 81:
			if scenario in [0, 3]:
				objects.events.berries.plant(0, 1, stage % 5 + 1)
			elif scenario in [1, 2]:
				objects.events.berries.remove(0)
				if scenario == 2:
					objects.mark_berry_tree_picked(object.local_id, object.map_number, object.map_group)
		if scenario == 3 and frame in [41, 91]:
			if frame == 41:
				objects.freeze_except_player()
			else:
				objects.unfreeze_all()
		if scenario == 4 and frame == 41:
			objects.set_held_movement(object, 0x14)
		if scenario == 4 and frame == 61:
			Gen3ObjectEvents.clear_held_movement_if_finished(object)
		var effects: Array = objects.step_movements().filter(
			func(request: Dictionary) -> bool: return request["kind"] == "field_effect")
		lines.append(",".join([stage, scenario, frame, object.graphics_id, int(object.invisible),
			int(object.single_movement_active), object.movement_action & 255, object.movement_state,
			1 + int(object.berry_sparkling) * 2 + int(object.berry_just_picked) * 4,
			object.anim.anim_num, object.palette_num, -1 if effects.is_empty() else int(effects[-1]["effect_id"])]))
	return lines


## pret's `sAnimTable_BerryTree` behind both tree graphics: one 32-frame cell, two
## 32s, two 48s, four 32s and four 48s, each closed by `ANIMCMD_END`.
static func _berry_tree_anims(data: GameData) -> void:
	var stages: Array = []
	for cells: Array in [[[0, 32]], [[1, 32], [2, 32]], [[3, 48], [4, 48]],
			[[5, 32], [5, 32], [6, 32], [6, 32]], [[7, 48], [7, 48], [8, 48], [8, 48]]]:
		stages.append(cells.map(func(cell: Array) -> int: return cell[0] | cell[1] << 16) + [Gen3SpriteAnim.END])
	var rows: Array = []
	for index: int in 63:
		rows.append({"inanimate": false, "anims": 0 if index >= 61 else 1})
	data._world_scripts["object_graphics"] = rows
	data._world_scripts["sprite_anims"] = {"0": stages, "1": []}


## Original ARM saves and RNG state cover every watering mask, the tenth
## regrowth, batched expiry and unseen trees; the field trace never ticks time.
func test_berry_sparkle_draws_on_the_tree_cell_one_ahead_until_its_anim_ends() -> void:
	for id: StringName in [RomRegistry.RUBY, RomRegistry.EMERALD]:
		var objects: Gen3ObjectEvents = _movement_objects(id)
		objects.camera.data._world_scripts["map_effect_templates"] = {"23": _sparkle_template()}
		var object := Gen3ObjectEvents.ObjectEvent.new()
		object.active = true
		object.current = Vector2i(12, 12)
		object.priority = 2
		object.subpriority = 100
		objects.objects[0] = object
		var requests: Array = []
		objects.start_effect_sprite(object, 0, Gen3ObjectEvents.FLDEFF_BERRY_TREE_GROWTH_SPARKLE, -1, false, requests)
		assert_eq(requests.map(func(request: Dictionary) -> Vector2i: return request["at"]), [object.current], str(id))
		objects.step_movements()
		var at: Vector2i = objects.camera.sprite_position(object.current) + objects.camera.sprite_coord_offset()
		var oam: Array = objects.sprites.oam(objects, objects.camera.screen_origin())
		assert_eq(oam.map(func(part: Dictionary) -> Array: return [part["x"], part["y"], part["priority"], part["palette"]]),
			[[at.x & 511, (at.y - 4) & 255, 2, 5]], str(id))
		assert_eq(objects.sprites.effects[0]["subpriority"], 99)
		objects.step_movements()
		objects.step_movements()
		assert_true(objects.field_effect_active(Gen3ObjectEvents.FLDEFF_BERRY_TREE_GROWTH_SPARKLE), "END still draws")
		objects.step_movements()
		assert_false(objects.field_effect_active(Gen3ObjectEvents.FLDEFF_BERRY_TREE_GROWTH_SPARKLE), str(id))


static func _sparkle_template() -> Dictionary:
	return {"width": 16, "height": 16, "images": 5, "anims": [[0x10000, 0x10001, 0xFFFF]], "palette_tag": 0xFFFF,
		"palette": 5}


func test_berry_growth_records_match_the_original_engine() -> void:
	var objects: Gen3ObjectEvents = _movement_objects(RomRegistry.EMERALD)
	var rows: Array = []
	for berry: int in 43:
		rows.append({"stage_minutes": 180, "min_yield": 2, "max_yield": 3})
	rows[20] = {"stage_minutes": 180, "min_yield": 2, "max_yield": 6}
	rows[30] = {"stage_minutes": 1080, "min_yield": 1, "max_yield": 2}
	objects.camera.data._world_scripts["berries"] = rows
	var lines := PackedStringArray()
	for berry: int in [1, 21, 31]:
		lines.append_array(_berry_growth_trace(objects.camera.data, berry))
	assert_eq(("\n".join(lines) + "\n").sha1_text(), "6ccde374b62b2c6caf374d3000063a256fe1c8f2")


func _berry_growth_trace(data: GameData, berry: int) -> PackedStringArray:
	var lines := PackedStringArray()
	for scenario: int in 18:
		var trees := Gen3BerryTrees.new(data)
		trees.plant(0, berry, 5 if scenario == 16 else 1, scenario != 17)
		trees.random.value = 0x12345678
		var duration: int = int(trees.record(0)["minutes"]) / (4 if scenario == 16 else 1)
		for turn: int in 101:
			var stage: int = int(trees.record(0)["stage"])
			if scenario < 16 and stage >= 1 and stage <= 4 and scenario & (1 << (stage - 1)):
				trees.water(0)
			var minutes: int = duration if scenario < 16 else int([0, 1, duration - 1, duration,
				duration + 1, duration * 4, duration * 70, duration * 71, -1][turn % 9])
			trees.advance_minutes(minutes)
			var values: Array = [berry, scenario, turn]
			values.append_array(Array(trees._records.slice(0, 6)))
			values.append(trees.random.value)
			lines.append(",".join(values))
	return lines


## Byte stage tables need no word alignment. The world must refuse a bad
## table before caching it; existing graphics cases cover metatiles instead.
func test_berry_tables_keep_byte_aligned_rows_and_refuse_bad_spans() -> void:
	var bytes: PackedByteArray = _dump()
	bytes.resize(0x1400)
	var layout: Dictionary = LAYOUT.duplicate()
	layout.merge({"berry_graphics": 0x1000, "berry_palettes": 0x1100})
	for berry: int in 44:
		bytes.encode_u32(0x1000 + berry * 4, 0x08001201)
		bytes.encode_u32(0x1100 + berry * 4, 0x08001206)
	for value: int in 10:
		bytes[0x1201 + value] = value
	var world: Dictionary = Gen3World.read(RomFile.from_bytes(bytes, RomRegistry.EMERALD), layout)
	assert_false(world.is_empty())
	var data := GameData.new()
	data.generation = RomRegistry.GEN3
	data._sections = {"scripts": true}
	data._world_scripts = world["scripts"]
	var row: Dictionary = data.world_berry(43)
	assert_eq(row, {"stage_minutes": 180, "min_yield": 2, "max_yield": 3,
		"berry_graphics": [0, 1, 2, 3, 4], "berry_palettes": [5, 6, 7, 8, 9]})
	row["berry_graphics"][0] = 99
	assert_eq(data.world_berry(43)["berry_graphics"][0], 0)
	assert_eq(data.world_berry(0), {})
	assert_eq(data.world_berry(44), {"berry_graphics": [0, 1, 2, 3, 4], "berry_palettes": [5, 6, 7, 8, 9]})
	assert_eq(data.world_berry(45), {})
	bytes.encode_u32(0x1100 + 42 * 4, 0x080013FC)
	assert_eq(Gen3World.read(RomFile.from_bytes(bytes, RomRegistry.EMERALD), layout), {})


func test_only_seen_berry_trees_resume_their_saved_growth() -> void:
	var objects: Gen3ObjectEvents = _movement_objects(RomRegistry.EMERALD)
	objects.camera.data._world_scripts["berries"] = [{"stage_minutes": 180, "min_yield": 2, "max_yield": 3}]
	objects.camera.pos = Vector2i(10, 10)
	var positions: Array[Vector2i] = [Vector2i(10, 13), Vector2i(24, 21), Vector2i(9, 13),
		Vector2i(25, 21), Vector2i(10, 12), Vector2i(24, 22), Vector2i(10, 13)]
	for index: int in positions.size():
		var object: Gen3ObjectEvents.ObjectEvent = objects.objects[index]
		object.active = true
		object.movement_type = 12 if index < 6 else 7
		object.current = positions[index]
		object.trainer_range = index
		objects.events.berries.plant(index, 1, 1, false)
	objects.allow_seen_berry_growth()
	objects.events.berries.advance_minutes(180)
	for index: int in positions.size():
		assert_eq(objects.events.berries.record(index)["stage"], 2 if index < 2 else 1)
	objects.events.clear_temp()
	var next_map := Gen3ObjectEvents.new(objects.camera, objects.events)
	assert_same(next_map.events.berries, objects.events.berries)
	assert_eq(next_map.events.berries.record(0)["stage"], 2)


## The original ARM lookup admits ID 44, but larger IDs and zero use CHERI.
## Clamping to the growth-table count changes the reserved row's palette.
func test_berry_graphics_keep_the_cartridge_overread_boundary() -> void:
	for id: StringName in [RomRegistry.RUBY, RomRegistry.SAPPHIRE, RomRegistry.EMERALD]:
		var objects: Gen3ObjectEvents = _movement_objects(id)
		var row: Dictionary = {"stage_minutes": 180, "min_yield": 2, "max_yield": 3,
			"berry_graphics": [61, 61, 62, 62, 62], "berry_palettes": [3, 4, 4, 4, 4]}
		var rows: Array = []
		for berry: int in 43:
			rows.append(row)
		rows.append({"berry_graphics": [61, 61, 62, 62, 62], "berry_palettes": [61, 61, 62, 62, 62]})
		objects.camera.data._world_scripts["berries"] = rows
		for berry: int in [0, 43, 44, 45, 255]:
			for stage: int in range(1, 6):
				objects.events.berries.plant(0, berry, stage)
				var object := Gen3ObjectEvents.ObjectEvent.new()
				object.active = true
				object.movement_type = 12
				objects.objects[0] = object
				objects.step_movements()
				assert_eq(object.graphics_id, 61 if stage < 3 else 62)
				assert_eq(object.palette_num, int(([13, 13, 14, 14, 14] if berry == 44 else [3, 4, 4, 4, 4])[stage - 1]))


## A bridge reflection reads its own tag, even for an ordinary NPC. Spawn-only palette validation missed
## this lookup; disabled bridge loads and the NONE sentinel accept an absent palette. Both palette table
## kinds must terminate inside the dump instead of silently accepting a truncated list.
func test_bridge_reflection_palette_lookup_is_validated_for_every_graphics_table() -> void:
	var bytes := PackedByteArray()
	bytes.resize(512)
	bytes.encode_u32(0x20, 0x08000180)
	bytes.encode_u16(0x24, 0x1100)
	bytes.encode_u16(0x80, 0x1100)
	bytes.encode_u32(0x84, 0x08000120)
	bytes.encode_u16(0x88, Gen3ObjectSprites.PALETTE_TAG_NONE)
	for index: int in 4:
		bytes.encode_u32(0x40 + index * 4, 0x08000100)
		bytes.encode_u16(0x120 + index * 2, 0x1100)
	for slot: int in 10:
		bytes.encode_u16(0x100 + slot * 2, 0x1100)
	var layout: Dictionary = {"object_palettes": 0x20, "object_palette_tags": 0x40,
		"player_reflection_palettes": 0x80, "special_reflection_palettes": 0x80}
	for field: String in ["object_palettes", "player_reflection_palettes", "special_reflection_palettes"]:
		var truncated: Dictionary = layout.duplicate()
		truncated[field] = 0x1F8
		var broken: PackedByteArray = bytes.duplicate()
		if field == "object_palettes":
			broken.encode_u32(0x1F8, 0x08000180)
			broken.encode_u16(0x1FC, 0x1100)
		else:
			broken.encode_u16(0x1F8, 0x1100)
			broken.encode_u32(0x1FC, 0x08000120)
		assert_true(Gen3World._object_palettes(RomFile.from_bytes(broken, RomRegistry.EMERALD),
			truncated, {"object_graphics": []}, {}).is_empty(), field)
	for table: String in ["object_graphics", "mauville_graphics"]:
		var row: Dictionary = {"palette_slot": 2, "reflection_palette_tag": 0x1101,
			"disable_reflection_palette_load": false}
		var graphics: Dictionary = {table: [row]}
		var rom: RomFile = RomFile.from_bytes(bytes, RomRegistry.EMERALD)
		assert_true(Gen3World._object_palettes(rom, layout, graphics, {}).is_empty(), table)
		row["disable_reflection_palette_load"] = true
		assert_false(Gen3World._object_palettes(rom, layout, graphics, {}).is_empty(), table)
		row["disable_reflection_palette_load"] = false
		row["reflection_palette_tag"] = Gen3ObjectSprites.PALETTE_TAG_NONE
		assert_false(Gen3World._object_palettes(rom, layout, graphics, {}).is_empty(), table)
		row["reflection_palette_tag"] = 0x1100
		assert_false(Gen3World._object_palettes(rom, layout, graphics, {}).is_empty(), table)


## Original C terrain readers cover probe order, sprite dimensions and all 512 raw behavior values. The movement
## streams stub ground effects, so changing this scan can leave them green while reflections disappear.
func test_reflection_terrain_matches_each_original_engine() -> void:
	for id: StringName in [RomRegistry.RUBY, RomRegistry.SAPPHIRE, RomRegistry.FIRERED,
			RomRegistry.LEAFGREEN, RomRegistry.EMERALD]:
		var objects: Gen3ObjectEvents = _reflection_objects(id)
		var object: Gen3ObjectEvents.ObjectEvent = objects.objects[0]
		object.current = Vector2i(12, 12)
		object.previous = Vector2i(10, 10)
		var lines := PackedStringArray()
		for size: int in 3:
			object.graphics_id = size
			for behavior: int in 512:
				for probe: int in 5:
					objects.camera.grid.blocks.fill(0)
					var at: Vector2i = [Vector2i(12, 13), Vector2i(10, 11), Vector2i(11, 13),
						Vector2i(12, 16), Vector2i(13, 13)][probe]
					objects.camera.grid.set_metatile_entry(at.x, at.y, behavior)
					if probe == 4:
						objects.camera.grid.set_metatile_entry(11, 13, 0x23 if objects._frlg else 0x20)
						objects.camera.grid.set_metatile_entry(11, 11, 0x10)
						objects.camera.grid.set_metatile_entry(13, 13, 0)
					lines.append("%d|%d|%d|%d" % [size, behavior, probe, objects.nearby_reflection_type(object)])
		for behavior: int in 256:
			lines.append("bridge|%d|%d" % [behavior, objects.sprites._bridge_type(behavior)])
		var expected: String = "81ea147e096f396fe829874ae578b429f6e49f63"
		if objects._frlg:
			expected = "8480181db24f104ad99eebb3cce3099c3669beb1"
		elif id == RomRegistry.EMERALD:
			expected = "49adc2b666be42f8d1177b899be375cb02e1c8c3"
		assert_eq(("\n".join(lines) + "\n").sha1_text(), expected, str(id))


func _reflection_objects(id: StringName) -> Gen3ObjectEvents:
	var objects: Gen3ObjectEvents = _field_objects(id)
	var data: GameData = objects.camera.data
	data._sections["gba_graphics"] = true
	var tiles := PackedByteArray()
	tiles.resize(256)
	tiles.fill(0x21)
	data._world_tilesets = {"sprite_images": {"1": {"bytes": tiles}}, "object_palettes": {}}
	data._world_scripts["sprite_anims"] = {}
	data._world_scripts["object_graphics"] = []
	for size: Vector2i in [Vector2i(16, 32), Vector2i(48, 64), Vector2i(8, 8)]:
		data._world_scripts["object_graphics"].append({"width": size.x, "height": size.y, "anims": 0,
			"oam": {"shape": 2, "size": 2}, "palette_slot": 2, "palette_tag": 0x1102,
			"reflection_palette_tag": 0x110F})
	var tags: Array = []
	var rows: Array = []
	for index: int in 16:
		tags.append(0x1100 + index)
		rows.append([0x1100 + index, index])
		var palette := PackedByteArray()
		palette.resize(32)
		palette.fill(index + 1)
		data._world_tilesets["object_palettes"][str(index)] = {"bytes": palette}
	data._world_scripts["object_palettes"] = {"rows": rows, "tag_sets": [tags, tags],
		"player_reflections": {"4354": [0x1104, 0x1105]}, "special_reflections": {"4354": [0x1108, 0x1109]}}
	var object: Gen3ObjectEvents.ObjectEvent = objects.objects[0]
	object.active = true
	object.local_id = 3
	object.current = Vector2i(12, 12)
	object.previous = object.current
	object.pixel_position = Vector2i(80, 48)
	object.palette_num = 2
	object.anim.tiles = [1, 256]
	object.frozen = true
	return objects


## Drive spawn and held walks through the field model. This protects persistent water/ice type, bridge
## geometry, inverted jump offsets, hide/show and slot reuse, none of which the terrain reader observes.
func test_reflections_follow_ground_lifetime_and_sprite_visibility() -> void:
	for id: StringName in [RomRegistry.RUBY, RomRegistry.SAPPHIRE, RomRegistry.FIRERED,
			RomRegistry.LEAFGREEN, RomRegistry.EMERALD]:
		var objects: Gen3ObjectEvents = _reflection_objects(id)
		var object: Gen3ObjectEvents.ObjectEvent = objects.objects[0]
		objects.camera.grid.set_metatile_entry(12, 13, 0x10)
		objects.camera.grid.set_metatile_entry(12, 12, 0x72)
		object.jump_y = -10
		object.x2 = 3
		objects.step_movements()
		assert_true(object.has_reflection, str(id))
		assert_eq(objects.sprites.reflections.size(), 1)
		assert_eq(objects.sprites.reflections[0]["sprite_slot"], 16)
		var requests: Array = []
		objects.start_effect_sprite(object, 0, Gen3ObjectEvents.FLDEFF_SHADOW, -1, true, requests)
		assert_eq(objects.shadow_sprites()[0]["sprite_slot"], 61, "distortion sprites reserve slots 62 and 63")
		objects.step_movements()
		var entries: Array = objects.sprites.oam(objects, Vector2i.ZERO)
		var reflection: Dictionary = entries[-1]
		assert_eq([reflection["x"], reflection["y"], reflection["priority"], reflection["palette"]],
			[83, 72 + (0 if objects._frlg else 28), 3, 6])
		assert_eq(objects.sprites.palette.unfaded[(Gen3Palette.OBJ_OFFSET + 6 * 16) * 2], 7 if objects._frlg else 16)
		objects.camera.grid.set_metatile_entry(12, 13, 0x23 if objects._frlg else 0x20)
		objects.set_held_movement(object, 0x10 if objects._frlg else 8)
		objects.step_movements()
		assert_false(objects.sprites.reflections[0]["still"], "a continuous reflection keeps its type")
		object.hide_reflection = true
		objects.step_movements()
		assert_eq(objects.sprites.oam(objects, Vector2i.ZERO).size(), 1)
		object.hide_reflection = false
		object.invisible = true
		objects.step_movements()
		assert_true(objects.sprites.oam(objects, Vector2i.ZERO).is_empty())
		object.invisible = false
		object.local_id += 1
		objects.step_movements()
		assert_true(objects.sprites.reflections.is_empty(), "a reused object slot retires its old reflection")
		while not object.held_movement_finished:
			objects.step_movements()
		Gen3ObjectEvents.clear_held_movement(object)
		objects.camera.grid.blocks.fill(0)
		objects.set_held_movement(object, 0x10 if objects._frlg else 8)
		objects.step_movements()
		assert_false(object.has_reflection)
		Gen3ObjectEvents.clear_held_movement(object)
		object.jump_y = -10
		object.anim.h_flip = true
		object.anim.v_flip = true
		objects.camera.grid.set_metatile_entry(object.current.x, object.current.y + 1, 0x23 if objects._frlg else 0x20)
		object.trigger_ground_effects = true
		objects.step_movements()
		reflection = objects.sprites.oam(objects, Vector2i.ZERO)[-1]
		assert_false(reflection.has("matrix"), "ice uses the unscaled sprite")
		assert_eq(reflection["flip"], Vector2i.ONE, "the reflected vertical flip is forced, not toggled")
		object.active = false
		objects.step_movements()
		assert_true(objects.sprites.reflections.is_empty())


## Compile-and-run pins from sprite.c's original affine interpreter, including four complete wave cycles.
## The raster assertion catches a draw path that ignores the matrix or rounds negative coordinates to zero.
func test_water_reflection_matrices_and_affine_pixels_match_the_hardware() -> void:
	var objects: Gen3ObjectEvents = _reflection_objects(RomRegistry.EMERALD)
	objects.camera.grid.set_metatile_entry(12, 13, 0x10)
	var lines := PackedStringArray()
	for frame: int in range(1, 194):
		objects.step_movements()
		var reflection: Dictionary = objects.sprites.oam(objects, Vector2i.ZERO)[-1]
		var matrix: Vector4i = reflection["matrix"]
		lines.append("%d|%d|%d" % [frame, matrix.x, matrix.w])
		objects.objects[0].anim.h_flip = true
		var flipped: Vector4i = objects.sprites.oam(objects, Vector2i.ZERO)[-1]["matrix"]
		assert_eq(flipped, Vector4i(-matrix.x, 0, 0, matrix.w))
		objects.objects[0].anim.h_flip = false
	assert_eq(("\n".join(lines) + "\n").sha1_text(), "146385de541aca2423f975b565b643a122ecbf09")
	var tiles := PackedByteArray()
	tiles.resize(32)
	tiles[0] = 0x21
	tiles[4] = 0x43
	var colors := PackedByteArray()
	colors.resize(32)
	colors.encode_u16(2, 31)
	colors.encode_u16(4, 31 << 5)
	colors.encode_u16(6, 31 << 10)
	var palette := Gen3Palette.new()
	palette.load(colors, Gen3Palette.OBJ_OFFSET)
	var sprite: Dictionary = {"x": 0, "y": 0, "priority": 3, "palette": 0, "tiles": tiles,
		"size": Vector2i(8, 8), "flip": Vector2i.ONE, "matrix": Vector4i(256, 0, 0, -256)}
	var layer: Dictionary = Gen3FieldVram._draw_oam([sprite], Vector2i(8, 8), palette)
	assert_eq([layer["priority"][0], layer["priority"][8], layer["priority"][56], layer["color"][56]],
		[-1, -1, 3, 31 << 10])
	sprite["matrix"] = Vector4i(260, 0, 0, -256)
	layer = Gen3FieldVram._draw_oam([sprite], Vector2i(8, 8), palette)
	assert_eq(layer["priority"][56], -1, "negative fractional source coordinates stay outside the texture")


func test_camera_pixel_steps_keep_background_and_sprite_offsets_aligned() -> void:
	for direction: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		for speed: int in [1, 2, 4, 8]:
			var objects: Gen3ObjectEvents = _field_objects(RomRegistry.EMERALD)
			var camera: Gen3FieldCamera = objects.camera
			camera.pos = Vector2i(5, 5)
			var origin: Vector2i = camera.screen_origin()
			for frame: int in 16 / speed:
				camera.update(direction * speed)
				assert_eq(camera.screen_origin(), origin + direction * speed * (frame + 1))
				assert_eq(camera.sprite_coord_offset(), -direction * speed * (frame + 1) - Vector2i(0, 40))
			assert_eq(camera.pos, Vector2i(5, 5) + direction)
			assert_eq(camera.scroll, Vector2i.ZERO)
			assert_eq(camera.movement_offset, Vector2i.ZERO)


func test_camera_vertical_reversal_keeps_the_cartridge_horizontal_step() -> void:
	var camera: Gen3FieldCamera = _field_objects(RomRegistry.EMERALD).camera
	camera.pos = Vector2i(5, 5)
	camera.update(Vector2i(0, 2))
	assert_eq(camera.update(Vector2i(0, -2)), Vector2i(-1, 0))
	assert_eq(camera.pos, Vector2i(4, 6))
	assert_eq(camera.movement_offset, Vector2i.ZERO)
	assert_eq(camera.pixel_offset, Vector2i.ZERO)
	assert_eq(camera.screen_origin(), Vector2i(80, 120))


## The cartridge clock applies absolute frames even paused, holds relative frames, and distinguishes
## Change from Start. Reflection coverage alone never rotates, pauses or ends an affine sequence.
func test_affine_clock_preserves_transforms_and_pause_boundaries() -> void:
	var anim := Gen3AffineAnim.new()
	anim.anims = [[[512, 256, 64, 0], [128, -64, 1, 2], [Gen3AffineAnim.END, 0]],
		[[0, 0, 0, 1], [Gen3AffineAnim.END, 0]]]
	anim.paused = true
	anim.animate()
	assert_eq(anim.scale, Vector2i(512, 256))
	assert_eq(anim.rotation, 64 << 8)
	anim.animate()
	assert_eq(anim.cmd_index, 0)
	anim.paused = false
	anim.animate()
	assert_eq(anim.scale, Vector2i(640, 192))
	assert_eq(anim.delay, 1)
	anim.paused = true
	anim.animate()
	assert_eq(anim.scale, Vector2i(640, 192))
	assert_eq(anim.delay, 1)
	anim.paused = false
	anim.animate()
	assert_eq(anim.scale, Vector2i(768, 128))
	anim.animate()
	assert_true(anim.ended)
	anim.change(1)
	anim.animate()
	assert_eq(anim.scale, Vector2i(768, 128))
	assert_eq(anim.rotation, 66 << 8)
	anim.start(1)
	anim.animate()
	assert_eq(anim.scale, Vector2i(256, 256))
	assert_eq(anim.rotation, 0)


func test_affine_loops_wrap_signed_scales_and_keep_their_final_frame() -> void:
	var anim := Gen3AffineAnim.new()
	anim.anims = [[[32760, -32768, -1, 0], [Gen3AffineAnim.LOOP, 0], [10, -1, -1, 1],
		[Gen3AffineAnim.LOOP, 2], [Gen3AffineAnim.END, 0]]]
	anim.animate()
	for frame: int in 4:
		anim.animate()
	assert_true(anim.ended)
	assert_eq(anim.scale, Vector2i(-32746, 32765))
	assert_eq(anim.rotation, 252 << 8)
	anim.animate()
	assert_eq(anim.scale, Vector2i(-32746, 32765))
	assert_true(anim.ended)


## VBA-M's compiled BIOS_ObjAffineSet pins every angle, signed reciprocals, zero and overflow.
## The reflection oracle covers only a half turn and cannot catch rotation rounding or off-diagonal signs.
func test_affine_matrices_match_bios_for_all_angles_and_scale_boundaries() -> void:
	var anim := Gen3AffineAnim.new()
	var lines := PackedStringArray()
	for scales: Vector2i in [Vector2i(256, 256), Vector2i(512, -128), Vector2i(0, 1),
		Vector2i(-1, -32768), Vector2i(32767, 255), Vector2i(3, -7)]:
		anim.scale = scales
		for angle: int in 256:
			anim.rotation = (angle << 8) | 255
			var matrix: Vector4i = anim.matrix()
			lines.append("%d|%d|%d|%d|%d|%d|%d" % [scales.x, scales.y, angle,
				matrix.x, matrix.y, matrix.z, matrix.w])
	assert_eq(("\n".join(lines) + "\n").sha256_text(),
		"adb12402c703e6812334f40db67d6f5d8817c4f5064cb0af939f8f5ecb6e0dc8")


func test_affine_import_keeps_padded_frames_and_signed_rotation() -> void:
	var bytes := PackedByteArray()
	bytes.resize(40)
	bytes.encode_u32(0, 0x08000008)
	bytes.encode_u16(8, 512)
	bytes.encode_u16(10, 0xFF00)
	bytes[12] = 0xFF
	bytes[13] = 2
	bytes.encode_u16(16, 0x7FFD)
	bytes.encode_u16(18, 7)
	bytes.encode_u16(24, 0x7FFE)
	var rom: RomFile = RomFile.from_bytes(bytes, RomRegistry.EMERALD)
	var tables: Array = Gen3World._affine_table(rom, 0)
	assert_eq(tables, [[[512, -256, -1, 2], [0x7FFD, 7], [0x7FFE, 0]]])
	var anim := Gen3AffineAnim.new()
	anim.anims = tables
	anim.animate()
	assert_eq(anim.scale, Vector2i(768, 0))
	assert_eq(anim.rotation, 65280)
	bytes.encode_u16(26, 3)
	assert_true(Gen3World._affine_table(RomFile.from_bytes(bytes), 0).is_empty(), "invalid jump refuses the table")
	assert_true(Gen3World._affine_table(RomFile.from_bytes(bytes.slice(0, 23)), 0).is_empty(),
		"truncated command refuses the table")


## Held affine movement must reach OAM and survive a pause; interpreter tests never drive an object.
func test_object_affine_movement_updates_oam_and_retains_the_paused_transform() -> void:
	var objects: Gen3ObjectEvents = _reflection_objects(RomRegistry.EMERALD)
	var object: Gen3ObjectEvents.ObjectEvent = objects.objects[0]
	object.affine.anims = [[[256, 256, 0, 0], [8, 0, 0, 100], [Gen3AffineAnim.END, 0]],
		[[0, 8, 0, 100], [Gen3AffineAnim.END, 0]]]
	objects.set_held_movement(object, 0x5E)
	objects.step_movements()
	assert_true(object.anim.affine)
	assert_eq(object.subsprite_mode, Gen3ObjectSprites.Subsprites.OFF)
	assert_eq(object.affine.scale, Vector2i(256, 256))
	Gen3ObjectEvents.clear_held_movement(object)
	objects.set_held_movement(object, 0x62)
	objects.step_movements()
	objects.step_movements()
	assert_eq(object.affine.scale, Vector2i(272, 256))
	Gen3ObjectEvents.clear_held_movement(object)
	object.frozen = false
	objects.freeze_except_player()
	objects.step_movements()
	assert_eq(object.affine.scale, Vector2i(272, 256))
	var part: Dictionary = objects.sprites.oam(objects, Vector2i.ZERO)[0]
	assert_eq(part["matrix"], Vector4i(240, 0, 0, 256))
	assert_true(part["double_size"])
	objects.unfreeze_all()
	Gen3ObjectEvents.clear_held_movement(object)
	objects.set_held_movement(object, 0x63)
	objects.step_movements()
	assert_eq(object.affine.scale, Vector2i(272, 264), "Change preserves scale from the previous animation")
	Gen3ObjectEvents.clear_held_movement(object)
	objects.set_held_movement(object, 0x5F)
	objects.step_movements()
	assert_false(objects.sprites.oam(objects, Vector2i.ZERO)[0].has("matrix"))


func test_double_size_affine_oam_expands_the_canvas_without_resizing_the_source() -> void:
	var tiles := PackedByteArray()
	tiles.resize(32)
	tiles.fill(0x11)
	var sprite: Dictionary = {"x": 0, "y": 0, "priority": 2, "palette": 0, "tiles": tiles,
		"size": Vector2i(8, 8), "flip": Vector2i.ZERO, "matrix": Vector4i(128, 0, 0, 128), "double_size": true}
	var layer: Dictionary = Gen3FieldVram._draw_oam([sprite], Vector2i(16, 16), Gen3Palette.new())
	assert_eq((layer["priority"] as PackedInt32Array).count(2), 256,
		"a doubled 8x8 texture covers the complete 16x16 OAM canvas")
