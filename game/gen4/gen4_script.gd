class_name Gen4Script
extends RefCounted
## How the bytes of a `scr_seq` member are read: the opcodes of a family, their operands, the entry points,
## and which member and message bank a script number belongs to.

const ENTRIES_END: int = 0xFD13
const MOVEMENT_END: int = 0xFE
const WIDTHS: Dictionary = {"b": 1, "h": 2, "v": 2, "d": 2, "w": 4, "o": 4}

## `[first script number, scr_seq member, message bank]`, highest first (ScriptContext_LoadAndOffsetID in
## script_manager.c). A number below the last row belongs to the map itself.
const RANGES: Dictionary = {
	&"platinum": [
		[10490, 499, 541], [10450, 500, 16], [10400, 400, 203], [10300, 1051, 552], [10200, 407, 379], [10150, 1116, 621],
		[10100, 1115, 622], [10000, 409, 381], [9950, 411, 383], [9900, 397, 213], [9800, 212, 217], [9700, 422, 429],
		[9600, 412, 213], [9500, 501, 547], [9400, 426, 432], [9300, 406, 374], [9200, 423, 430], [9100, 0, 11],
		[9000, 213, 221], [8970, 425, 7], [8950, 498, 539], [8900, 424, 431], [8800, 497, 538], [8000, 408, 380],
		[7000, 404, 369], [5000, 1114, 213], [3000, 1114, 213], [2800, 413, 397], [2500, 1, 17], [2000, 211, 213],
	],
	&"diamond": [
		[10300, 977, 496], [10200, 373, 332], [10150, 1042, 562], [10100, 1041, 563], [10000, 375, 334], [9950, 376, 335],
		[9900, 365, 199], [9800, 206, 203], [9700, 387, 378], [9600, 377, 199], [9500, 464, 492], [9400, 391, 381],
		[9300, 372, 329], [9200, 388, 379], [9100, 0, 9], [9000, 207, 207], [8970, 390, 7], [8950, 463, 486],
		[8900, 389, 380], [8800, 462, 485], [8000, 374, 333], [7000, 370, 325], [5000, 1040, 199], [3000, 1040, 199],
		[2800, 378, 350], [2500, 1, 13], [2000, 205, 199],
	],
	&"heartgold": [
		[10490, 263, 433], [10450, 264, 19], [10440, 2, 748], [10400, 151, 246], [10350, 952, 726], [10300, 734, 444],
		[10200, 144, 209], [10150, 955, 732], [10100, 954, 733], [10000, 146, 211], [9950, 148, 666], [9900, 136, 40],
		[9850, 167, 312], [9800, 166, 43], [9700, 163, 266], [9600, 149, 40], [9500, 265, 439], [9300, 143, 204],
		[9200, 164, 267], [9100, 0, 14], [9000, 4, 46], [8900, 165, 268], [8800, 262, 427], [8000, 145, 210],
		[7000, 141, 199], [5000, 953, 40], [3000, 953, 40], [2800, 150, 23], [2500, 1, 20], [2000, 3, 40],
	],
}
const DUMMY: Dictionary = {&"platinum": [402, 355], &"diamond": [369, 317], &"heartgold": [140, 184]} ## Script number 0.

static var _families: Dictionary = {}

var family: StringName
var names := PackedStringArray()
var layouts := PackedStringArray()


static func of(family_name: StringName) -> Gen4Script:
	if not _families.has(family_name):
		_families[family_name] = Gen4Script.new(family_name)
	return _families[family_name]


func _init(family_name: StringName) -> void:
	family = family_name
	for row: String in Gen4ScriptTable.rows(family):
		names.append(row.get_slice(":", 0))
		layouts.append(row.get_slice(":", 1) if row.contains(":") else "")


## The operand kinds of a command once its first operand is known.
func kinds(opcode: int, first: int) -> String:
	var layout: String = layouts[opcode]
	return layout.trim_suffix("*") + extra_operands(names[opcode], first) if layout.ends_with("*") else layout


## The operands that a sub-command adds after its own number.
static func extra_operands(command: String, action: int) -> String:
	var rows: Array = []
	match command:
		"do_strength_func", "do_flash_func", "do_defog_func":
			rows = ["", "", "d"]
		"do_group_connection_action":
			rows = ["vd", "vd", "vv", "vv", "d", "v", "", "d"]
		"call_tv_broadcast":
			rows = ["d", "hdd", "", "vdd", "dd", "vvd", "d"]
		"call_tv_interview":
			rows = ["vdd", "vvv"]
		"mystery_gift_give":
			rows = ["", "d", "d", "d", "", "dd", "dd"]
	return rows[action] if action < rows.size() else ""


## Reads the operands of [param opcode] that start at [param at] into [param values], as they are written,
## `o` operands made absolute. Returns the address after them, or -1 past the end of the member.
func operands(bytes: PackedByteArray, at: int, opcode: int, values: PackedInt32Array) -> int:
	values.clear()
	var layout: String = layouts[opcode]
	if layout.is_empty():
		return at
	if layout.ends_with("*"):
		layout = kinds(opcode, bytes.decode_u16(at) if layout[0] == "h" else bytes[at])
	for kind: String in layout:
		var width: int = WIDTHS[kind]
		if at + width > bytes.size():
			return -1
		match width:
			1:
				values.append(bytes[at])
			2:
				values.append(bytes.decode_u16(at))
			4:
				values.append(bytes.decode_s32(at) + (at + 4 if kind == "o" else 0))
		at += width
	return at


## Where each script of a member starts. A few members leave the end mark out and start the first script there.
static func entries(bytes: PackedByteArray) -> PackedInt32Array:
	var out := PackedInt32Array()
	var at: int = 0
	var limit: int = bytes.size()
	while at + 4 <= limit and bytes.decode_u16(at) != ENTRIES_END:
		out.append(at + 4 + bytes.decode_s32(at))
		at += 4
		limit = mini(limit, out[-1])
	return out


## `[scr_seq member, message bank, entry]` of a script number; a map's own scripts give the map's numbers.
func located(script: int, map: Dictionary) -> PackedInt32Array:
	for range_row: Array in RANGES[family]:
		if script >= int(range_row[0]):
			return PackedInt32Array([range_row[1], range_row[2], script - int(range_row[0])])
	if script > 0:
		return PackedInt32Array([map.get("scripts", 0), map.get("messages", 0), script - 1])
	return PackedInt32Array([DUMMY[family][0], DUMMY[family][1], 0])
