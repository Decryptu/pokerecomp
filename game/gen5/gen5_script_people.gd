class_name Gen5ScriptPeople
extends Gen5ScriptCommands
## The commands about whoever stands on the map: the player, the zone's own people and those a script brings.

const SELF: int = 0xF1 ## Whoever the script belongs to.
const TURN: int = 28 ## The action of stepping on the spot in eight frames, first of four.
const WAYS: int = 4


func who(id: int) -> Gen5Actor:
	return host.target if id == SELF else field.actor(id)


func do_actor_command_exec(values: PackedInt32Array) -> void:
	var body: Gen5Actor = who(values[0])
	if body != null:
		field.run_moves(body, host.current.bytes, values[1])


func cmd_actor_command_wait(_context: Gen5ScriptContext, _values: PackedInt32Array) -> bool:
	return hold(field.moves_done)


func do_actor_walk_route(values: PackedInt32Array) -> void:
	var body: Gen5Actor = who(values[0])
	if body != null:
		field.run_moves(body, Gen5WalkRoute.of(field, body, Vector2i(values[1], values[2]), values[3], values[4], values[5] == 0), 0)


func cmd_actors_pause_all(_context: Gen5ScriptContext, _values: PackedInt32Array) -> bool: ## Who is between two squares arrives first.
	field.crowd.set_paused(true)
	var late: Array = []
	var follower: Variant = field.actor(0xF2)
	if follower != null and follower.walking:
		late.append(follower)
	if host.target != null:
		if not field.player.body.finished():
			late.append(field.player.body)
		for body: Variant in [host.target, field.crowd.partner_of(host.target)]:
			if body != null and body.walking and body not in late:
				late.append(body)
	for body: Variant in late:
		body.paused = false
	return late.is_empty() or hold(func() -> bool:
		for body: Variant in late.duplicate():
			if body.finished() and not body.walking:
				body.paused = true
				late.erase(body)
		return late.is_empty())


func do_actors_unpause_all(_values: PackedInt32Array) -> void:
	field.crowd.set_paused(false)


func do_actor_set_eye_to_eye(_values: PackedInt32Array) -> void:
	if host.target != null:
		host.target.face(Gen4Object.opposite(field.player.body.facing))


func get_actor_get_move_code(values: PackedInt32Array) -> int:
	var body: Gen5Actor = field.actor(values[1])
	return body.movement if body != null else 0


func do_actor_set_move_code(values: PackedInt32Array) -> void:
	var body: Gen5Actor = field.actor(values[0])
	if body != null:
		field.crowd.set_movement(body, values[1])


func get_actor_get_tile(values: PackedInt32Array) -> Array:
	return _square(field.actor(values[0]))


func get_player_get_tile(_values: PackedInt32Array) -> Array:
	return _square(field.player.body)


func _square(body: Variant) -> Array:
	return [body.tile.x, body.tile.z] if body != null else [0, 0]


func get_player_get_direction(_values: PackedInt32Array) -> int:
	return field.player.body.facing


func do_actor_new(values: PackedInt32Array) -> void:
	var body: Variant = field.crowd.spawn(values[0], values[1], values[2], values[3], values[4], values[5])
	if body != null:
		body.paused = true


func do_actor_add(values: PackedInt32Array) -> void:
	var body: Variant = field.crowd.add_from_zone(values[0])
	if body != null:
		body.paused = true


func do_actor_delete(values: PackedInt32Array) -> void:
	var body: Gen5Actor = field.actor(values[0])
	if body != null:
		field.crowd.remove(body)


func do_actor_set_tile(values: PackedInt32Array) -> void:
	var body: Gen5Actor = field.actor(values[0])
	if body != null:
		body.put_on_grid(Vector3i(signed(values[1]), signed(values[2]), signed(values[3])), values[4])


func get_actor_get_spawn_flag(values: PackedInt32Array) -> Variant:
	var body: Gen5Actor = field.actor(values[0])
	return body.flag if body != null else []


func get_actor_get_user_param(values: PackedInt32Array) -> Variant:
	var body: Gen5Actor = field.actor(values[0])
	return body.data[values[1]] if body != null and values[1] < body.data.size() else []


func do_set_actor_zone_delete_off(values: PackedInt32Array) -> void: ## Goes along to the next zone.
	var body: Gen5Actor = field.actor(values[0])
	if body != null:
		body.persistent = true


func get_actor_find_by_tile(values: PackedInt32Array) -> Array:
	return _found(field.crowd.at(Vector3i(values[2], values[3], values[4])))


func get_player_get_actor_in_front(_values: PackedInt32Array) -> Array:
	return _found(field.crowd.at(field.player.body.ahead(field.player.body.facing)))


func _found(body: Variant) -> Array: ## Who, and whether there is somebody: nobody leaves the first alone.
	return [body.id, 1] if body != null else [null, 0]


func cmd_actor_jump_to_tile(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	return _until_arrived(who(values[0]), func(body: Variant) -> void: field.leap(body, Vector3(values[1], values[2], values[3])))


func cmd_actor_move_linear(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	return _until_arrived(who(values[0]), func(body: Variant) -> void: field.slide(body, Vector3(values[1], values[2], values[3]), values[4]))


func _until_arrived(body: Variant, move: Callable) -> bool:
	if body == null:
		return false
	move.call(body)
	return hold(func() -> bool: return body.finished())


func do_player_move_to_y_async(values: PackedInt32Array) -> void:
	field.lift(field.player.body, values[2] if values[3] != 0 else -values[2], -values[1] if values[0] != 0 else values[1], true)


func do_player_move_to_y_async_again(values: PackedInt32Array) -> void:
	do_player_move_to_y_async(values)


func do_actor_move_to_height(values: PackedInt32Array) -> void:
	var body: Gen5Actor = field.actor(values[0])
	if body != null:
		field.lift(body, signed(values[1]), values[2], true)


func do_actor_hold_position(values: PackedInt32Array) -> void:
	var body: Gen5Actor = field.actor(values[0])
	if body != null:
		body.held = true


func do_actor_fall_down_to_xz(values: PackedInt32Array) -> void:
	var body: Gen5Actor = field.actor(values[0])
	if body != null:
		body.put_on_grid(Vector3i(values[1], 0, values[2]), values[3])
		body.no_ground = false
		field.fall(body, 40, 250.0)


func do_actor_play_teleport_sequence(values: PackedInt32Array) -> void:
	var body: Gen5Actor = field.actor(values[0])
	if body != null:
		field.sound(&"SEQ_SE_FLD_05")
		field.spin_away(body, 24, 150.0)


func cmd_player_turn_by_trigger(_context: Gen5ScriptContext, _values: PackedInt32Array) -> bool: ## Towards the event of the square underfoot.
	for way: int in WAYS:
		if field.events.trigger_at(field.player.body.grid(), way):
			if field.player.body.facing == way:
				break
			var turn := PackedByteArray([TURN + way, 0, 1, 0, Gen5Script.MOVEMENT_END, 0, 0, 0])
			field.run_moves(field.player.body, turn, 0)
			return hold(field.moves_done)
	return false


func cmd_player_set_special_sequence(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	field.player.special(values[0])
	return field.player.form_ready() or hold(field.player.form_ready)


func get_player_get_ex_state(_values: PackedInt32Array) -> int:
	return field.player.form()


func get_check_player_form_model(_values: PackedInt32Array) -> bool:
	return field.player.custom_form()


func get_player_get_rail_position(_values: PackedInt32Array) -> Array:
	return _rail(field.player.body)


func get_actor_get_rail_position(values: PackedInt32Array) -> Array:
	return _rail(field.actor(values[0]))


func _rail(body: Variant) -> Array:
	if body == null:
		return []
	var place: Vector3i = field.rails.counted(body)
	return [place.x, place.y, place.z]


func do_player_set_rail_position(values: PackedInt32Array) -> void:
	field.put_on_rail(field.player.body, field.rails.from_counted(field.zone, values[0], values[1], values[2]))


func do_actor_set_rail_position(values: PackedInt32Array) -> void:
	field.put_on_rail(field.actor(values[0]), field.rails.from_counted(field.zone, values[1], values[2], values[3]))


func cmd_actor_play_rail_slipdown(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	return _until_arrived(field.actor(values[0]), field.slip_down)
