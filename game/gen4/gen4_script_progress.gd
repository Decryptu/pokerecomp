class_name Gen4ScriptProgress
extends Gen4ScriptCommands
## The script commands about how far the player is: who walks along, the moves that change a map until it is left
## (`scrcmd_system_flags.c`), and the few machines of Sinnoh that belong to one map only.

enum Switch { OFF, ON, ASK } ## `FIELD_MOVE_FUNC_*`

const UNITS: int = 496 ## The glass cages of the lakes' three Pokémon (`lake_guardian_containment_units.c`).
const TAG_UNITS: int = 0x30
const FREED: int = 0x97D ## `FLAG_FREED_GALACTIC_HQ_POKEMON`
const OPENING: int = 1 ## Its animation, the other turns for ever.
const FLOATER: int = 15 ## Who [method cmd_cmd_338] lifts.
const FLOATER_HEIGHTS: Dictionary[int, int] = {28: 6, 38: 5, 40: 3, 48: 2} ## By its column, in tiles.
const FLOATER_HEIGHT: int = 4
const GIRATINA: int = 487
const PILLAR_OVER: Array[int] = [1, 6] ## Whether the pillar of light has gone out, and whether the lake's three are away.
const RUMBLE: StringName = &"SEQ_SE_DP_FW089"
const RUMBLE_PAUSE: int = 16
const SHAKES: int = 16
const HARD_SHAKES: int = 24
const WIDTH: int = 2
const HARD_WIDTH: int = 4
const FRAMES_A_SHAKE: int = 4


func cmd_get_player_gender(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], state.gender)
	return false


func _answer_flag(variable: int, flag: int) -> bool:
	set_result(variable, state.flag(flag))
	return false


func _set_flag(flag: int, on: bool) -> bool:
	state.set_flag(flag, on)
	return false


func cmd_check_has_partner(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _answer_flag(values[0], Gen4FieldFlags.PARTNER)


func cmd_set_has_partner(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return _set_flag(Gen4FieldFlags.PARTNER, true)


func cmd_clear_has_partner(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return _set_flag(Gen4FieldFlags.PARTNER, false)


func cmd_check_step_flag(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _answer_flag(values[0], Gen4FieldFlags.STEP)


func cmd_set_step_flag(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return _set_flag(Gen4FieldFlags.STEP, true)


func cmd_check_game_completed(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _answer_flag(values[0], Gen4FieldFlags.CLEARED)


func _switch(values: PackedInt32Array, flag: int) -> bool:
	return _answer_flag(values[1], flag) if values[0] == Switch.ASK else _set_flag(flag, values[0] == Switch.ON)


func cmd_do_strength_func(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _switch(values, Gen4FieldFlags.STRENGTH)


func cmd_do_flash_func(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _switch(values, Gen4FieldFlags.FLASH[field.family])


func cmd_do_defog_func(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _switch(values, Gen4FieldFlags.DEFOG[field.family])


func cmd_start_vs_seeker(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var into: int = values[0]
	host.names[0] = str(field.seeker.missing())
	field.run_task(func() -> void: set_result(into, await field.seeker.use()))
	return true


func cmd_get_party_mon_footprint_type(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## `footprint_type.c`
	var mon: Dictionary = (host.helper(Gen4ScriptParty) as Gen4ScriptParty).mon(values[2])
	var table: PackedByteArray = field.files.member(&"table/footprints")
	set_result(values[0], table.decode_u16(int(mon.species) * 4 + 2) != 0 and not (int(mon.species) == GIRATINA and int(mon.form) == 1))
	set_result(values[1], table.decode_u16(int(mon.species) * 4))
	return false


func cmd_cmd_338(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	var who: Gen4Object = field.crowd.find(FLOATER)
	if who != null:
		who.flies = true
		who.position.y = int(FLOATER_HEIGHTS.get(who.tile.x, FLOATER_HEIGHT)) * Gen4FieldGround.TILE
		who.tile.y = who.position.y >> 15
	return false


func cmd_cmd_339(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	var who: Gen4Object = field.crowd.find(FLOATER)
	if who != null:
		who.flies = false
	return false


func cmd_init_lake_guardian_containment_units(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	if field.props.hold(field.ground, [UNITS], TAG_UNITS) and state.flag(FREED):
		field.props.leave_at_end(TAG_UNITS, OPENING)
	return false


func cmd_deactivate_lake_guardian_containment_units(context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	field.props.play(TAG_UNITS, OPENING)
	return context.wait(func() -> bool: return field.props.finished(TAG_UNITS))


func cmd_start_spear_pillar_sequence(context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## `ov6_02243004`. Scripts ask for the end of a scene again and again; here they wait for it.
	var row: Dictionary = {"kind": "pillar", "part": values[0]}
	if values[0] in PILLAR_OVER:
		return ask(context, row, values[1])
	put(row)
	set_result(values[1], 0)
	return true


func cmd_cmd_2fb(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool: ## `sub_0209862C`: Dialga and Palkia are called. The script warps on in the dark.
	field.run_task(func() -> void:
		await field.warps.fade(true)
		await field.ask({"kind": "cinematic", "what": "spear_pillar_cutscene", "part": 0, "leaves": true}))
	return true


func cmd_cmd_29f(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## The ground shakes (`ov6_0223E140.c`).
	field.run_task(_shake.bind(values[0] != 0))
	return true


func _shake(hard: bool) -> void:
	if hard:
		put({"kind": "fade_out_music", "frames": 1, "volume": 0})
		await field.wait(RUMBLE_PAUSE)
		field.sound(RUMBLE)
	var times: int = HARD_SHAKES if hard else SHAKES
	put({"kind": "camera_shake", "across": HARD_WIDTH if hard else WIDTH, "down": 0, "frames": FRAMES_A_SHAKE, "times": times})
	field.sound(&"SEQ_SE_DP_CLIMAX09")
	await field.wait(times * FRAMES_A_SHAKE)
	if hard:
		put({"kind": "stop_sound", "id": RUMBLE})
		await field.wait(RUMBLE_PAUSE)
		put({"kind": "fade_in_music", "frames": RUMBLE_PAUSE, "volume": Gen4ScriptSounds.LOUDEST, "from_silence": true})
		await field.wait(RUMBLE_PAUSE)
