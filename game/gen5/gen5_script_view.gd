class_name Gen5ScriptView
extends Gen5ScriptCommands
## The commands of the camera, the fades and the things built on the map.

const FADES: Dictionary = { ## Out of the picture, to white, and the quicker kind.
	&"fade_in_black_q": [false, false, true], &"fade_in_black_q_01_a8": [false, false, true], &"fade_out_black_q": [true, false, true],
	&"fade_in_white_q": [false, true, true], &"fade_out_white_q": [true, true, true], &"fade_in_black": [false, false, false],
	&"fade_out_black": [true, false, false], &"fade_in_white": [false, true, false], &"fade_out_white": [true, true, false],
}

var _taken: bool = false
var _ends_black: bool = false


func finish() -> void: ## No script leaves the camera on its own.
	if _taken:
		field.camera.give_back()
	_taken = false
	field.scenes.face = -1


func more() -> Dictionary: ## Commands under names of a list, beside those of the functions.
	var out: Dictionary = {}
	for name: StringName in FADES:
		out[name] = func(_context: Gen5ScriptContext, _values: PackedInt32Array) -> bool:
			field.fade.callv(FADES[name])
			return false
	return out


func cmd_fade_wait(_context: Gen5ScriptContext, _values: PackedInt32Array) -> bool:
	return hold(func() -> bool: return not field.fading())


func do_fade_ex(values: PackedInt32Array) -> void:
	field.fade_screens(values[0], values[1], values[2], values[3])


func cmd_fade_ex_wait(context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	return cmd_fade_wait(context, values)


func cmd_call_field_fade_out(context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	field.fades.land(true, values[0] != 1, values[1] == 1)
	return cmd_fade_wait(context, values)


func cmd_call_field_fade_in(context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	field.fades.land(false, values[0] != 1, values[1] == 1)
	return cmd_fade_wait(context, values)


func cmd_call_season_banner(_context: Gen5ScriptContext, _values: PackedInt32Array) -> bool:
	field.run_task(field.changes.uncover.bind(Gen5FieldChanges.Look.SEASON, posmod(field.season() - 1, Gen5SeasonCard.SEASONS)))
	return true


func do_call_place_name_display(_values: PackedInt32Array) -> void:
	field.show_name(true)


func cmd_ev_camera_init(_context: Gen5ScriptContext, _values: PackedInt32Array) -> bool:
	_taken = true
	field.camera.take()
	return hold(field.camera.ready)


func do_ev_camera_end(_values: PackedInt32Array) -> void:
	finish()


func do_ev_camera_unbind(_values: PackedInt32Array) -> void:
	field.camera.unbind()


func do_ev_camera_rebind(_values: PackedInt32Array) -> void:
	field.camera.rebind()


func do_ev_camera_move_to(values: PackedInt32Array) -> void:
	field.camera.move_to(values[0], values[1], values[2], Vector3(values[3], values[4], values[5]), values[6])


func do_ev_camera_move_to_common(values: PackedInt32Array) -> void:
	field.camera.move_to_common(values[0], values[1])


func do_ev_camera_return(values: PackedInt32Array) -> void:
	field.camera.go_back(values[0])


func do_ev_camera_move_to_default(values: PackedInt32Array) -> void:
	field.camera.to_default(values[0])


func cmd_ev_camera_wait(_context: Gen5ScriptContext, _values: PackedInt32Array) -> bool:
	return hold(func() -> bool: return not field.camera.moving())


func cmd_ev_camera_shake(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	field.camera.shake(values)
	return hold(func() -> bool: return not field.camera.shaking())


func do_field_set_weather(values: PackedInt32Array) -> void:
	field.set_weather(values[0], values[1] != 0)


func do_castelia_rush_init(_values: PackedInt32Array) -> void:
	field.rush = Gen5CityRush.new(field)


func get_prop_create_prop_by_tile(values: PackedInt32Array) -> int: ## A number for the building of that kind on a square.
	return field.props.find(values[1], values[2], values[3])


func do_prop_release_prop(values: PackedInt32Array) -> void:
	field.props.release(values[0])


func do_prop_audio_visual_anim_play(values: PackedInt32Array) -> void:
	field.props.play(values[0], values[1], Gen5FieldProps.Play.FORWARD, true)


func do_prop_anim_play(values: PackedInt32Array) -> void:
	field.props.play(values[0], values[1], Gen5FieldProps.Play.LOOP)


func do_prop_anim_pause(values: PackedInt32Array) -> void:
	field.props.pause(values[0], true)


func cmd_prop_anim_wait(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	return hold(func() -> bool: return not field.props.playing(values[0]))


func do_prop_anim_play_inv(values: PackedInt32Array) -> void: ## At the last picture of its movement, where it stays.
	field.props.to_end(field.props.find(values[0], values[1], values[2]), 0)


func do_prop_anim_play_loop(values: PackedInt32Array) -> void:
	field.props.play(field.props.find(values[0], values[1], values[2]), 0, Gen5FieldProps.Play.LOOP)


func do_prop_set_visible(values: PackedInt32Array) -> void:
	field.props.show(field.props.find(values[0], values[1], values[2]), values[3] != 0)


func do_prop_change_mdl_id(values: PackedInt32Array) -> void:
	field.props.change_model(field.props.find(values[0], values[1], values[2]), values[3])


func cmd_prop_play_hof_machine_sequence(_context: Gen5ScriptContext, _values: PackedInt32Array) -> bool:
	return play(&"hall_of_fame")


func cmd_pokecen_play_healing_sequence(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	return play(&"heal", {"balls": values[0]})


func cmd_pokecen_pc_open(_context: Gen5ScriptContext, _values: PackedInt32Array) -> bool:
	return play(&"pc_open")


func cmd_pokecen_pc_idle(_context: Gen5ScriptContext, _values: PackedInt32Array) -> bool:
	return play(&"pc_idle")


func cmd_pokecen_pc_close(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	return play(&"pc_close", {"quiet": values[0] != 0})


func play(scene: StringName, more_of_it: Dictionary = {}) -> bool: ## A little scene of the map's own, until it is over.
	field.scenes.start(scene, more_of_it)
	return hold(func() -> bool: return not field.scenes.busy())


func do_call_cut(_values: PackedInt32Array) -> void:
	field.scenes.start(&"cut", {})


func cmd_call_surf(_context: Gen5ScriptContext, _values: PackedInt32Array) -> bool:
	return play(&"surf")


func cmd_call_waterfall(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	return play(&"waterfall", {"squares": values[0]})


func cmd_call_diving(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	return play(&"dive" if values[0] == 0 else &"surface", {"forced": values[0] > 1})


func cmd_play_move_cut_in_effect(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	return play(&"cut_in", {"slot": values[0]})


func cmd_drama_start(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	_ends_black = values[2] != 0
	return play(&"face_up", {"kind": values[0]})


func do_drama_ready_talk_motion(_values: PackedInt32Array) -> void:
	field.scenes.speaks = true


func cmd_drama_end(_context: Gen5ScriptContext, _values: PackedInt32Array) -> bool:
	return play(&"face_away", {"black": _ends_black})


func cmd_call_pass_power_flash(_context: Gen5ScriptContext, _values: PackedInt32Array) -> bool:
	return play(&"power")


func cmd_play_field_effect(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	return play(&"effect", {"number": values[0]})


func cmd_field_effect(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool: ## What shows an item.
	var rows: PackedByteArray = Gen5Tables.of(field.files, &"item_scenes")
	for at: int in range(0, rows.size(), 4):
		if rows.decode_u16(at) == values[0]:
			return play(&"effect", {"number": rows.decode_u16(at + 2)})
	return false


func cmd_play_alder_fly_effect(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	return play(&"fly_away", {"who": field.actor(values[0])})


func do_field_subscreen_disable(_values: PackedInt32Array) -> void:
	field.put({"kind": "lower_screen", "on": false})
