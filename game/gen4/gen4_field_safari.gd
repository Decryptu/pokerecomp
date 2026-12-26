class_name Gen4FieldSafari
extends RefCounted
## Johto's Safari Zone (`safari_zone.c`, `unk_02097268.c`): the six areas a game begins with, and who lives in each.

const MATRIX: int = 212
const FIRST_LAND: int = 652 ## The `land_data` members of the twelve areas, in their order.
const ACROSS: int = 3
const AREAS: int = 6
const SETS: int = 10
const SLOTS: int = 10
const HOURS: Array[int] = [0, 1, 1, 2, 2] ## By [enum Gen4FieldClock.Part].
const TIMES: int = 3
const NOBODY: int = 129 ## Who bites where an area has no water of its own.
const NOBODY_LEVEL: int = 5


static func areas(field: Gen4Field) -> PackedByteArray: ## `SafariZone_ResetAreaSetToDefaultSet`, by the number a game begins with.
	var at: int = field.state.trainer_id % SETS * AREAS
	return field.files.member(&"table/safari_sets").slice(at, at + AREAS)


static func lay(field: Gen4Field, layout: Gen4Matrix) -> void: ## `PlaceSafariZoneAreas`
	var chosen: PackedByteArray = areas(field)
	for index: int in AREAS:
		layout.lands[layout.cell(index % ACROSS + 1, index / ACROSS + 1)] = FIRST_LAND + chosen[index]


## `SafariZoneAreaSet_LoadAreaEncounters`: species and level by slot. For each [enum Gen4FieldWild.Kind] a member
## has ten rows for each time of the day, then those that only objects set up in the area would let in.
static func rows(field: Gen4Field, kind: int) -> Array[Vector2i]:
	var tile: Vector3i = field.player.body.tile
	var here: int = (tile.x - Gen4Matrix.BLOCK) / Gen4Matrix.BLOCK + (tile.z - Gen4Matrix.BLOCK) / Gen4Matrix.BLOCK * ACROSS
	var bytes: PackedByteArray = field.files.member(&"a/2/3/0", areas(field)[here if here >= 0 and here < AREAS else 0])
	var out: Array[Vector2i] = []
	if kind != Gen4FieldWild.Kind.GRASS and bytes[Gen4FieldWild.Kind.WATER] == 0:
		out.resize(SLOTS)
		out.fill(Vector2i(NOBODY, NOBODY_LEVEL))
		return out
	var at: int = 8 + HOURS[field.clock.part()] * SLOTS * 4
	for before: int in kind:
		at += (TIMES * SLOTS + (TIMES + 1) * bytes[before]) * 4
	for slot: int in SLOTS:
		out.append(Vector2i(bytes.decode_u16(at + slot * 4), bytes.decode_u16(at + slot * 4 + 2)))
	return out
