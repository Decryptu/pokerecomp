class_name Gen4ScriptPeople
extends Gen4ScriptCommands
## The script commands about whoever stands on the map, the player too (`scrcmd.c`, `unk_0205DFC4.c`).

const INVISIBLE: int = 0x2000 ## `OBJ_EVENT_GFX_INVISIBLE`
const STILL: int = 0 ## `MOVEMENT_TYPE_NONE`
const NAMELESS: Array[int] = [2, 32] ## Whom [method cmd_cmd_331] lifts.
const LIFTED: int = 9

var _state_bits: int = 0


func who(id: int) -> Gen4Object:
	return field.player.body if id == Gen4Object.PLAYER else field.crowd.find(id)


func cmd_apply_movement(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var body: Gen4Object = who(values[0])
	if body != null:
		host.movements.append(Gen4ScriptMovement.new(body, context.bytes, values[1]))
	return false


func cmd_wait_movement(context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return context.wait(func() -> bool: return host.movements.is_empty())


func cmd_lock_all(context: Gen4ScriptContext, _values: PackedInt32Array) -> bool: ## `ScrCmd_LockLastTalked` when somebody was talked to: those in mid step finish it.
	field.crowd.set_paused(true)
	var late: Array[Gen4Object] = []
	var follower: Gen4Object = field.crowd.find(Gen4Object.MATE)
	if follower != null and follower.walking:
		late.append(follower)
	if host.target != null:
		if not field.player.body.finished():
			late.append(field.player.body)
		for body: Gen4Object in [host.target, field.crowd.partner_of(host.target)]:
			if body != null and body.walking and body not in late:
				late.append(body)
	for body: Gen4Object in late:
		body.paused = false
	if late.is_empty():
		return true
	return context.wait(func() -> bool:
		for index: int in range(late.size() - 1, -1, -1):
			if not late[index].walking and late[index].finished():
				late[index].paused = true
				late.remove_at(index)
		return late.is_empty())


func cmd_release_all(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	field.crowd.set_paused(false)
	return true


func cmd_lock_object(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var body: Gen4Object = who(values[0])
	if body != null:
		body.paused = true
	return false


func cmd_release_object(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var body: Gen4Object = who(values[0])
	if body != null:
		body.paused = false
	return false


func _event(id: int) -> Dictionary:
	for row: Dictionary in field.events.objects:
		if row.id == id:
			return row
	return {}


func cmd_add_object(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var row: Dictionary = _event(values[0])
	if not row.is_empty() and who(values[0]) == null:
		field.crowd.add(row, field.map)
	return false


func cmd_remove_object(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var body: Gen4Object = who(values[0])
	if body != null:
		field.crowd.remove(body, true)
	return false


func _set_camera(x: int, z: int) -> void: ## An unseen body the view follows.
	var body := Gen4Object.new()
	body.id = Gen4Object.CAMERA
	body.gfx = INVISIBLE
	body.map = field.map
	body.put(Vector3i(x, field.player.body.tile.y, z), Gen4Object.Way.NORTH)
	body.position.y = field.player.body.position.y
	body.hidden = true
	body.solid = false
	body.no_shadow = true
	field.crowd.adopt(body)
	field.settle(body)


func cmd_add_free_camera(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	_set_camera(values[0], values[1])
	return false


func cmd_restore_camera(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	var body: Gen4Object = field.crowd.find(Gen4Object.CAMERA)
	if body != null:
		field.crowd.remove(body)
	return false


func cmd_add_camera_override_object(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return cmd_add_free_camera(context, values)


func cmd_remove_camera_override_object(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return cmd_restore_camera(context, values)


func cmd_face_player(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	if host.target != null:
		host.target.face(Gen4Object.opposite(field.player.body.facing))
	return false


func cmd_get_player_map_pos(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], field.player.body.tile.x)
	set_result(values[1], field.player.body.tile.z)
	return false


func cmd_get_object_map_pos(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var body: Gen4Object = who(values[0])
	set_result(values[1], body.tile.x if body != null else 0)
	set_result(values[2], body.tile.z if body != null else 0)
	return false


func cmd_get_player_3d_pos(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var tile: Vector3i = field.player.body.tile
	set_result(values[0], tile.x)
	set_result(values[1], tile.y / 2)
	set_result(values[2], tile.z)
	return false


func cmd_get_player_dir(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], field.player.body.facing)
	return false


func cmd_get_object_dir(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var body: Gen4Object = who(values[0])
	set_result(values[1], body.facing if body != null else 0)
	return false


func cmd_move_camera(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	field.player.body.nudge = Vector3i(values[0], values[1], values[2]) * Gen4Object.UNIT
	put({"kind": "camera_shift", "by": field.player.body.nudge})
	return false


func cmd_set_object_flag_is_persistent(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var body: Gen4Object = who(values[0])
	if body != null:
		body.persistent = values[1] != 0
	return false


func cmd_set_object_flag_b(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var body: Gen4Object = who(values[0])
	if body != null:
		body.solid = values[1] != 0
	return false


func cmd_set_movement_type(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var body: Gen4Object = who(values[0])
	if body != null:
		field.crowd.set_movement(body, values[1])
	return false


func cmd_get_movement_type(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var body: Gen4Object = who(values[1])
	set_result(values[0], body.movement if body != null else STILL)
	return false


func cmd_show_object(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _hide(values[0], false)


func cmd_hide_object(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _hide(values[0], true)


func _hide(id: int, on: bool) -> bool:
	var body: Gen4Object = who(id)
	if body != null:
		body.hidden = on
	return false


func cmd_set_object_event_pos(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _change(_event(values[0]), {"x": values[1], "z": values[2]})


func cmd_set_object_event_movement_type(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _change(_event(values[0]), {"movement": values[1]})


func cmd_set_object_event_dir(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _change(_event(values[0]), {"facing": values[1]})


func cmd_set_warp_event_pos(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var rows: Array[Dictionary] = field.events.warps
	return _change(rows[values[0]] if values[0] < rows.size() else {}, {"x": values[1], "z": values[2]})


func cmd_set_bg_event_pos(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var rows: Array[Dictionary] = field.events.signs
	return _change(rows[values[0]] if values[0] < rows.size() else {}, {"x": values[1], "z": values[2]})


func _change(row: Dictionary, to: Dictionary) -> bool:
	if not row.is_empty():
		row.merge(to, true)
	return false


func cmd_set_position(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var body: Gen4Object = who(values[0])
	if body != null:
		body.put(Vector3i(values[1], values[2], values[3]), values[4])
		field.settle(body)
	return false


func cmd_set_object_facing(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var body: Gen4Object = who(values[0])
	if body != null:
		body.face(values[1])
	return false


func cmd_save_objects(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	field.store()
	return false


func cmd_shake_object(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var body: Gen4Object = who(values[0])
	if body != null:
		field.run_task(_shake.bind(body, values[1], values[2], Vector2(values[3], values[4])))
	return true


func _shake(body: Gen4Object, times: int, speed: int, by: Vector2) -> void: ## `Task_ShakeMapObject`
	var degrees: int = 0
	while times > 0:
		var now: Vector2 = by * sin(deg_to_rad(degrees)) * Gen4Object.UNIT
		body.nudge = Vector3i(int(now.x), 0, int(now.y))
		degrees += speed
		if degrees >= 360 or speed == 0:
			degrees = 0
			times -= 1
		await field.ticked
	body.nudge = Vector3i.ZERO


func cmd_flicker_object(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var body: Gen4Object = who(values[0])
	if body != null:
		field.run_task(_flicker.bind(body, values[1], values[2]))
	return true


func _flicker(body: Gen4Object, times: int, delay: int) -> void: ## `Task_FlickerMapObject`
	var hidden: bool = false
	for turn: int in times + 1:
		body.hidden = hidden
		await field.wait(delay + 1)
		hidden = not hidden


func cmd_set_player_height_calculation_enabled(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	field.player.body.flies = values[0] == 0
	return true


func cmd_set_move_code_for_facing_direction(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool: ## A beaten trainer goes on looking the way it was left.
	if host.target != null:
		field.seeker.calm(host.target)
	return false


func cmd_check_player_on_bike(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], field.player.ride == Gen4FieldPlayer.Ride.BIKE)
	return false


func cmd_set_player_bike(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	field.player.change(Gen4FieldPlayer.Ride.BIKE if values[0] == 1 else Gen4FieldPlayer.Ride.WALK)
	field.turn_music(1)
	return false


func cmd_force_bicycling(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	field.player.cycling_road = values[0] != 0
	return false


func cmd_set_player_state(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	_state_bits |= values[0]
	return true


func cmd_change_player_state(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	field.player.dress_as(_state_bits)
	_state_bits = 0
	return false


func cmd_start_player_task(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool: ## Writes in a notebook while the game is saved.
	field.player.put_on(Gen4FieldPlayer.Dress.COSTUME_SAVE if field.player.ride == Gen4FieldPlayer.Ride.COSTUME else Gen4FieldPlayer.Dress.SAVE)
	return true


func cmd_stop_player_task(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	field.player.dress()
	return true


func cmd_change_into_contest_attire(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	field.player.change(Gen4FieldPlayer.Ride.COSTUME)
	return true


func cmd_give_running_shoes(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	field.player.shoes = true
	return false


func cmd_cmd_331(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool: ## Two of the Distortion World's people float.
	for id: int in NAMELESS:
		var body: Gen4Object = who(id)
		if body != null:
			_lift(body, LIFTED)
	return false


func _lift(body: Gen4Object, tiles: int) -> void: ## `ov5_021F7654`
	body.flies = true
	body.tile.y = tiles * 2
	body.position.y = tiles * 16 * Gen4Object.UNIT


func cmd_cmd_332(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	for id: int in NAMELESS:
		var body: Gen4Object = who(id)
		if body != null:
			body.flies = false
	return false


func cmd_cmd_32d(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool: ## Everybody else keeps the player's height.
	for body: Gen4Object in field.crowd.list:
		if body != field.player.body:
			body.flies = true
			body.position.y = field.player.body.position.y
	return false


func cmd_cmd_32e(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	for body: Gen4Object in field.crowd.list:
		if body != field.player.body:
			body.flies = false
	return false
