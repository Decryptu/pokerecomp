class_name Gen5ScriptMaps
extends Gen5ScriptCommands
## The commands that lead to another zone or change the events of this one.

const DOWN: int = 1
const NEXT_ZONE: String = "next_zone" ## Where a new game or the Hall of Fame goes on.
const HERE: int = 0xFFFF


func _go(kind: StringName, to: Dictionary) -> bool: ## The script goes on once they are there (`GameEvent_ChainNext`).
	field.run_task(field.change_zone.bind(kind, to))
	return true


func _to(zone: int, at: Vector3i, facing: int) -> Dictionary:
	return {"zone": zone, "at": at, "facing": _way(facing)}


static func _way(number: int) -> int: ## `ConvDirectionToWarpDirection`: some scripts give a variable's number, which nobody looks up.
	return number if number <= Gen4Object.Way.EAST else Gen4Object.Way.SOUTH


func _on_rail(values: PackedInt32Array) -> Dictionary:
	return {"zone": values[0], "rail": field.rails.from_counted(values[0], values[1], values[2], values[3]), "facing": _way(values[4])}


func cmd_map_change_core(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	return _go(&"plain", _to(values[0], Vector3i(values[1], values[2], values[3]), values[4]))


func cmd_map_change_warp(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	return _go(&"warp", _to(values[0], Vector3i(values[1], 0, values[2]), values[3]))


func cmd_map_change_warp_pad(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	return _go(&"warp_pad", _to(values[0], Vector3i(values[1], 0, values[2]), values[3]))


func cmd_map_change_fake(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	return _go(&"fake", _to(values[0], Vector3i(values[1], 0, values[2]), values[3]))


func cmd_map_change_quicksand(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	return _go(&"quicksand", _to(values[0], Vector3i(values[1], 0, values[2]), DOWN))


func cmd_map_change_union_room(_context: Gen5ScriptContext, _values: PackedInt32Array) -> bool:
	return _go(&"union", {})


func cmd_map_change_rail(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	return _go(&"plain", _on_rail(values))


func cmd_map_change_warp_rail(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	return _go(&"warp", _on_rail(values))


func cmd_map_change_fly_warp(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	return _go(&"warp", field.fly_place(values[0]).merged({"facing": _way(values[1])}, true))


func do_field_set_teleport_zone(values: PackedInt32Array) -> void: ## Where the party goes after a defeat.
	field.story.set_refuge(values[0])


func do_field_set_next_zone(values: PackedInt32Array) -> void:
	state.extra[NEXT_ZONE] = {"zone": values[0], "facing": _way(values[1]), "at": [values[2], values[3], values[4]]}


func do_field_set_next_zone_here(_values: PackedInt32Array) -> void:
	var body: Gen5Actor = field.player.body
	state.extra[NEXT_ZONE] = {"zone": field.zone, "facing": body.facing, "at": [body.grid().x, body.grid().y, body.grid().z]}


func do_map_replace_set_event(values: PackedInt32Array) -> void: ## Some chunks of a matrix have a second face.
	field.set_replaced(values[0], values[1] != 0)
	if values[2] != 0:
		field.reload_matrix()


func get_map_replace_is_event_set(values: PackedInt32Array) -> bool:
	return field.is_replaced(values[0])


func do_obj_init_npc_tile(values: PackedInt32Array) -> void:
	field.events.place_actor(values[0], values[1], Vector3i(signed(values[2]), signed(values[3]), signed(values[4])))


func do_obj_init_warp_tile(values: PackedInt32Array) -> void:
	field.events.place_warp(values[0], Vector3i(signed(values[1]), signed(values[2]), signed(values[3])))


func do_obj_init_point_tile(values: PackedInt32Array) -> void:
	field.events.place_sign(values[0], Vector3i(signed(values[1]), signed(values[3]), signed(values[2])))


func get_rt_get_zone_id(_values: PackedInt32Array) -> int:
	return field.zone


func get_rt_get_text_file(_values: PackedInt32Array) -> int:
	return host.current.bank
