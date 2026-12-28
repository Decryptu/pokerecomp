class_name Gen5Script
extends NdsScript
## The commands that the scripts of a zone know, and which `scr_seq` member and text bank a script number belongs to.

const RANGE: int = 10 ## Bytes of a row of `script_ranges`.
const ZONE_ROW: int = 6 ## Bytes of a row of an `init_scripts` member.
const NONE: int = 0xFFFF
enum When { SCENE = 1, ZONE_INIT = 2, COME_BACK = 3, ZONE_LOAD = 4 }

static var _known: Dictionary = {}

var family: StringName


static func of(family_name: StringName, zone: int) -> Gen5Script:
	var plugin: int = Gen5ScriptTable.plugin(family_name, zone)
	var key: String = "%s %d" % [family_name, plugin]
	if not _known.has(key):
		_known[key] = Gen5Script.new(family_name, plugin)
	return _known[key]


func _init(family_name: StringName, plugin: int) -> void:
	super(Gen5ScriptTable.commands(family_name, plugin))
	family = family_name


## `[scr_seq member, text bank, entry]` of a script number; a zone's own scripts count from one.
static func located(files: Gen4Files, script: int, zone: Dictionary) -> PackedInt32Array:
	var rows: PackedByteArray = Gen5Tables.of(files, &"script_ranges")
	for at: int in range(0, rows.size(), RANGE):
		if script >= rows.decode_u16(at):
			return PackedInt32Array([rows.decode_u16(at + 4), rows.decode_u16(at + 8), script - rows.decode_u16(at)])
	return PackedInt32Array([zone.get("scripts", 0), zone.get("messages", 0), script - 1])


static func zone_scripts(bytes: PackedByteArray, when: When) -> PackedInt32Array: ## Those of an `init_scripts` member for that moment.
	var out := PackedInt32Array()
	var at: int = 0
	while at + ZONE_ROW <= bytes.size() and bytes.decode_u16(at) != 0:
		if bytes.decode_u16(at) == when:
			out.append(bytes.decode_u16(at + 2))
		at += ZONE_ROW
	return out


## The scene that a variable's value starts, or NONE: rows of a variable, a value and a script.
static func scene_script(bytes: PackedByteArray, variable: Callable) -> int:
	for row: PackedInt32Array in scenes(bytes):
		if variable.call(row[0]) == row[1]:
			return row[2]
	return NONE


static func scenes(bytes: PackedByteArray) -> Array[PackedInt32Array]:
	var out: Array[PackedInt32Array] = []
	var at: int = _row(bytes, When.SCENE)
	if at < 0 or bytes.decode_u32(at + 2) == 0:
		return out
	at += ZONE_ROW + bytes.decode_u32(at + 2)
	while at + ZONE_ROW <= bytes.size() and bytes.decode_u16(at) != 0:
		out.append(PackedInt32Array([bytes.decode_u16(at), bytes.decode_u16(at + 2), bytes.decode_u16(at + 4)]))
		at += ZONE_ROW
	return out


static func _row(bytes: PackedByteArray, when: When) -> int:
	var at: int = 0
	while at + ZONE_ROW <= bytes.size() and bytes.decode_u16(at) != 0:
		if bytes.decode_u16(at) == when:
			return at
		at += ZONE_ROW
	return -1
