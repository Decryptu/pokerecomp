class_name Gen4Script
extends NdsScript
## The opcodes of a family, and which `scr_seq` member and message bank a script number belongs to.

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


static func of(family_name: StringName) -> Gen4Script:
	if not _families.has(family_name):
		_families[family_name] = Gen4Script.new(family_name)
	return _families[family_name]


func _init(family_name: StringName) -> void:
	super(Gen4ScriptTable.rows(family_name))
	family = family_name


## The operands that a sub-command adds after its own number.
func extra_operands(command: String, action: int) -> String:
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


## `[scr_seq member, message bank, entry]` of a script number; a map's own scripts give the map's numbers.
func located(script: int, map: Dictionary) -> PackedInt32Array:
	for range_row: Array in RANGES[family]:
		if script >= int(range_row[0]):
			return PackedInt32Array([range_row[1], range_row[2], script - int(range_row[0])])
	if script > 0:
		return PackedInt32Array([map.get("scripts", 0), map.get("messages", 0), script - 1])
	return PackedInt32Array([DUMMY[family][0], DUMMY[family][1], 0])
