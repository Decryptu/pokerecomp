class_name Gen5Script
extends NdsScript
## The commands that the scripts of a zone know, and which `scr_seq` member and text bank a script number belongs to.

const RANGE: int = 10 ## Bytes of a row of `script_ranges`.
const GO_ON: PackedStringArray = ["call", "call_if", "jump_if"]
const STOP: PackedStringArray = ["end", "return", "end_script", "jump"]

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
