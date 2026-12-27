class_name Gen4ScriptSafari
extends Gen4ScriptCommands
## The script commands of Johto's Safari Zone (`overlay_03_scrcmds.c`): its games, Baoba's tests, the board that orders the
## areas, and what the player sets up in them.

const BALLS: int = 30
const WANTED: Array[int] = [74, 27] ## The Pokémon each test asks for.
const NOTHING: int = 0xFF
const NAMES: int = 430 ## Texts.
const FIRST_NAME: int = 14
const CHANGED: int = 0x99D ## The flag that says the ground shook.


func _objects() -> Gen4FieldPuzzleJohtoSafari: ## Null outside the zone.
	return field.features.puzzle as Gen4FieldPuzzleJohtoSafari


func cmd_safari_zone_action(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var starts: bool = values[0] == 0
	state.set_flag(Gen4FieldFlags.SAFARI, starts)
	field.memory["safari_balls"] = BALLS if starts else 0
	field.memory["safari_steps"] = 0
	if not starts:
		field.rings.end_safari()
	return false


func cmd_check_safari_zone_challenge_completed(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var gate: int = int(field.header_of(Gen4FieldSafari.MAP).get("label", 0))
	set_result(values[1], state.party.any(func(mon: Dictionary) -> bool:
		return not mon.egg and int(mon.ot_id) == state.trainer_id and int(mon.species) == WANTED[values[0]] and int(mon.met_location) == gate and int(mon.get("egg_location", 0)) == 0))
	return false


func cmd_update_safari_zone_igt(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool: ## Baoba's next call counts from here.
	(state.extra.get_or_add("safari", {}) as Dictionary)["since"] = state.play_seconds / 60
	return false


func cmd_open_safari_customizer(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	field.run_task(func() -> void:
		state.set_flag(CHANGED, bool(await field.ask({"kind": "screen", "screen": "safari_areas"}))))
	return true


func cmd_check_safari_object_room(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], _objects().room() if _objects() != null else Gen4FieldPuzzleJohtoSafari.Room.NONE)
	return false


func cmd_choose_safari_object(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## Which one now stands before the player.
	set_result(values[0], NOTHING)
	var zone: Gen4FieldPuzzleJohtoSafari = _objects()
	if zone == null:
		return false
	field.run_task(func() -> void:
		var row: Dictionary = {"kind": "screen", "screen": "safari_objects", "refused": zone.refusals(), "left": zone.left(), "at": int(field.memory.get("safari_object", 0))}
		var told: Dictionary = await field.ask(row)
		field.memory["safari_object"] = told["at"]
		if int(told["object"]) >= 0:
			zone.put(int(told["object"]))
			set_result(values[0], int(told["object"])))
	return true


func cmd_buffer_safari_object_name(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return (host.helper(Gen4ScriptNames) as Gen4ScriptNames).write(values[0], field.line(NAMES, FIRST_NAME + values[1]))


func cmd_get_safari_object_ahead(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var found: Vector2i = _objects().ahead() if _objects() != null else Vector2i(-1, 0)
	set_result(values[1], maxi(found.x, 0))
	set_result(values[0], found.y if found.x >= 0 else NOTHING)
	return false


func cmd_remove_safari_object(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	if _objects() != null:
		_objects().remove(values[0])
	return false
