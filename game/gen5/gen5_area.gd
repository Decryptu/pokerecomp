class_name Gen5Area
extends RefCounted
## One record of `area_data`: which props, textures, lights and colours a zone is drawn with. Outdoors each
## season has a record of its own, one after the other.

const ROW: int = 10
const NONE: int = 0xFF
const FIRST_SEASONAL: int = 2
const SEASONS: int = 4
const LAST_SEASONAL: Dictionary[StringName, int] = {&"black": 210, &"black2": 0x11A}

var number: int = 0
var props: int = 0 ## Black and White go by the area's number, whatever its record says.
var textures: int = 0
var moving_textures: int = NONE
var changing_textures: int = NONE
var outside: bool = false
var lights: int = 0
var edges: int = NONE
var actor_colour: int = 0


static func of(files: Gen4Files, area: int, season: int, family: StringName) -> Gen5Area:
	var out := Gen5Area.new()
	var bytes: PackedByteArray = files.member(&"area_data", 0)
	out.number = area + season if area >= FIRST_SEASONAL and area < LAST_SEASONAL[family] else area
	var at: int = out.number * ROW
	if at + ROW > bytes.size():
		return out
	out.props = bytes.decode_u16(at) if family == &"black2" else _bundle(out.number)
	out.textures = bytes.decode_u16(at + 2)
	out.moving_textures = bytes[at + 4]
	out.changing_textures = bytes[at + 5]
	out.outside = bytes[at + 6] != 0
	out.lights = bytes[at + 7]
	out.edges = bytes[at + 8]
	out.actor_colour = bytes[at + 9]
	return out


static func _bundle(area: int) -> int: ## `FIELD_BUILDMODEL_GetArchiveMemberIndex`: one for the four seasons.
	return area - LAST_SEASONAL[&"black"] if area >= LAST_SEASONAL[&"black"] else maxi(area - FIRST_SEASONAL, 0) / SEASONS


static func is_outside(files: Gen4Files, area: int) -> bool:
	var bytes: PackedByteArray = files.member(&"area_data", 0)
	return area * ROW + 6 < bytes.size() and bytes[area * ROW + 6] != 0
