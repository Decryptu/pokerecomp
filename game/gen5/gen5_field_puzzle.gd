class_name Gen5FieldPuzzle
extends NdsFieldPuzzle
## The machinery of one zone (`GIMMICK_OVERLAY_INFO`): the archive `gimmick_table` names it, and it goes with the zone.
## A script command that no helper knows is asked of the function of the same name here, with its operands, and waits
## for it if it takes time: such functions wait on [signal NdsField.passed], which goes on beside scripts and tasks alike.

const SUBWAY: String = "res://game/gen5/gen5_field_puzzle_subway.gd"
const FILES: Dictionary[StringName, Dictionary] = { ## By family and number; read only in their own zones.
	Gen5Layout.FIRST: {
		32: SUBWAY, 33: SUBWAY, 34: SUBWAY, 35: SUBWAY, 36: SUBWAY, 37: SUBWAY, 38: SUBWAY, 39: SUBWAY, 40: SUBWAY, 51: SUBWAY,
	},
	Gen5Layout.SECOND: {
		7: "res://game/gen5/gen5_field_puzzle_driftveil.gd",
		8: "res://game/gen5/gen5_field_puzzle_driftveil_lift.gd",
		16: SUBWAY, 17: SUBWAY, 18: SUBWAY, 19: SUBWAY, 20: SUBWAY, 21: SUBWAY, 22: SUBWAY, 23: SUBWAY, 24: SUBWAY, 31: SUBWAY,
	},
}
const TILE: float = 16.0
const KEY: String = "gimmick" ## In [member Gen5Field.memory].
const JUMP: int = 0x34 ## `ACTION_COMMAND_JUMP_1`, up.

var field: Gen5Field
var number: int = -1
var things: Array[Gen5Thing] = []


static func number_of(files: Gen4Files, zone: int) -> int:
	var rows: PackedInt32Array = files.member(&"gimmick_table").to_int32_array()
	for at: int in range(0, rows.size() - 1, 2):
		if rows[at] == zone:
			return rows[at + 1]
	return -1


## Null for a zone without. What it kept is there again when a save was made in the same zone.
static func of(on: Gen5Field) -> Gen5FieldPuzzle:
	var which: int = number_of(on.files, on.zone)
	var record: Dictionary = on.memory.get(KEY, {})
	if int(record.get("zone", -1)) != on.zone:
		record = {"zone": on.zone, "kept": {}}
		on.memory[KEY] = record
	if not FILES[on.family].has(which):
		return null
	var out: Gen5FieldPuzzle = load(FILES[on.family][which]).new()
	out.field = on
	out.number = which
	out.kept = record.kept
	return out


func step() -> void:
	for thing: Gen5Thing in things:
		thing.step()


func lay(archive: StringName, index: int = 0) -> void: ## Its models, all at the origin until they are placed.
	var scene: Dictionary = Gen5Scenes.of(field.files, archive, index)
	for row: Array in scene.things:
		things.append(Gen5Thing.from(field.files, scene, row))


func place(index: int, at: Vector3, shown: bool = true) -> Gen5Thing: ## In units.
	things[index].at = at
	things[index].shown = shown
	return things[index]


func body() -> Gen5Actor:
	return field.player.body


func act(action: int) -> void: ## The player does one of their movements to the end.
	while not body().ready():
		await field.passed
	body().order(action)
	while not body().finished():
		await field.passed
	body().drop_action()


func jump_ahead() -> void:
	await act(Gen4ObjectAction.towards(body().facing, JUMP))


## Carries whoever stands on a thing up or down, [param speed] units a frame, below 0 for down.
func carry(thing: Gen5Thing, riders: Array[Gen5Actor], to: float, speed: float) -> void:
	for rider: Gen5Actor in riders:
		rider.flies = true
	while thing.at.y != to:
		thing.at.y = move_toward(thing.at.y, to, absf(speed))
		for rider: Gen5Actor in riders:
			set_height(rider, thing.at.y)
		await field.passed
	for rider: Gen5Actor in riders:
		rider.flies = false


## The camera jumps up and down, [param by] units at first (`DriftveilGym_InitShake` and its like).
func shake(by: float, times: int) -> void:
	for turn: int in times * 2:
		field.camera.nudge.y += by
		by = -by
		await field.go_on(2)
	field.camera.nudge.y = 0.0


func set_height(who: Gen5Actor, units: float) -> void:
	who.stand_at(Vector3i(who.position.x, int(units * Gen4Object.UNIT), who.position.z), false)


func who_stands(x: int, z: int) -> Gen5Actor: ## At any height.
	for who: Gen4Object in field.crowd.list:
		if who.tile.x == x and who.tile.z == z and who.id != Gen4Object.PLAYER:
			return who as Gen5Actor
	return null
