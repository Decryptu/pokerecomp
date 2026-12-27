class_name Gen5Entralink
extends RefCounted
## The way into the Entralink from wherever the C-Gear works, and back (`EventEntralinkWarpIn_Create`,
## `EventEntralinkWarp_CreateOut`), for a player whom nobody visits.

const ZONE: int = 279
const MIDDLE := Vector3i(511 >> 4, 32 >> 4, 584 >> 4)
const BACK: String = "entralink" ## In [member Gen5Field.memory]: where the player came from.
const ENTERS: int = 0x279A
const REFUSED: int = 0x279C
const ACCOMPANIED: int = 0x27A1
const SOUND: StringName = &"SEQ_SE_FLD_131"


static func allows(field: Gen5Field) -> bool: ## `EventEntralinkWarpIn_CheckAllowed`: not where the player would come back into somebody or something.
	var body: Gen5Actor = field.player.body
	if not field.header.entralink or field.player.form() in [Gen5FieldPlayer.Form.SURF, Gen5FieldPlayer.Form.DIVE]:
		return false
	if body.rail:
		return not field.events.people.any(func(row: Dictionary) -> bool: return row.rail and Vector3i(row.line, row.front, row.side) == body.place)
	return field.events.script_at(body.position, false) < 0 and not field.events.people.any(_covers.bind(field))


static func _covers(row: Dictionary, field: Gen5Field) -> bool:
	if row.rail:
		return false
	var size: Vector2i = (field.crowd.looks as Gen5ActorLooks).size_of(field.crowd.graphics(row.gfx))
	return Rect2i(row.x, row.z - size.y + 1, size.x, size.y).has_point(Vector2i(field.player.body.tile.x, field.player.body.tile.z))


static func enter(field: Gen5Field) -> void: ## A task: the C-Gear's button was touched.
	var script: int = REFUSED if not allows(field) else ACCOMPANIED if field.pair.together() else ENTERS
	await field.host.within(script)
	if script != ENTERS:
		return
	field.memory[BACK] = Gen5FieldChanges.pack(field.changes.here())
	await _go(field, {"zone": ZONE, "at": MIDDLE, "facing": Gen4Object.Way.NORTH})


static func leave(field: Gen5Field) -> void: ## Back to where the player was, a task too.
	var to: Dictionary = field.memory.get(BACK, field.fly_place(field.zone))
	field.memory.erase(BACK)
	await _go(field, to)


static func _go(field: Gen5Field, to: Dictionary) -> void:
	var white: bool = field.funfest.running()
	field.crowd.set_paused(true)
	field.put({"kind": "hide_place_name"})
	field.sound(SOUND)
	await field.changes.cover(Gen5FieldChanges.Look.WHITE if white else Gen5FieldChanges.Look.CIRCLE)
	field.changes.arrive(to)
	await field.changes.uncover(Gen5FieldChanges.Look.WHITE if white else Gen5FieldChanges.Look.BLACK)
	field.show_name()
	field.crowd.set_paused(false)
