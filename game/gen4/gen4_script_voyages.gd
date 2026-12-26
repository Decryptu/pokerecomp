class_name Gen4ScriptVoyages
extends Gen4ScriptCommands
## The Magnet Train and the S.S. Aqua: a scene of their own, then the map they lead to.

const QUIET: int = 6


func cmd_hg_2d2(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## `sub_020977CC`
	return _leave(Gen4VoyagePage.TRAIN, values)


func cmd_hg_2d3(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## `sub_020979A8`
	return _leave(Gen4VoyagePage.SHIP, values)


func _leave(by: StringName, values: PackedInt32Array) -> bool:
	field.run_task(_sail.bind(by, values[0], Gen4FieldPlaces.place(values[2], Gen4FieldPlaces.NO_WARP, values[3], values[4], values[1])))
	return true


func _sail(by: StringName, way: int, to: Dictionary) -> void:
	field.put({"kind": "fade_out_music", "frames": QUIET, "volume": 0})
	await field.warps.fade(true)
	field.put({"kind": "stop_music"})
	await field.ask({"kind": "voyage", "by": by, "way": way, "hour": field.clock.hour()})
	await field.warps.jump(to)
	field.show_name()
	await field.warps.fade(false)
