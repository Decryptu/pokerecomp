class_name Gen5ScriptMemories
extends Gen5ScriptCommands
## What the scripts of the sequels ask of the journey that the Memory Link brought (`script_command_download_data.c`).

enum Asked { JOINED, AS_GOOD } ## Of the Musical: whether its props are taken, and whether one's own shows have won as many points.


func _link() -> Gen5MemoryLink:
	return Gen5MemoryLink.new(state)


func get_memory_link_check_flag(values: PackedInt32Array) -> int:
	return int(_link().has_flag(values[0]))


func get_memory_link_get_var(values: PackedInt32Array) -> int:
	return int(_link().record["vars"][values[0]])


func get_memory_link_is_player_linked(values: PackedInt32Array) -> int:
	return int(not _link().player(values[0]).is_empty())


func do_word_memory_link_player_name(values: PackedInt32Array) -> void:
	host.names[values[1]] = _link().player(values[0]).get("name", "")


func get_memory_link_check_musical(values: PackedInt32Array) -> int:
	if values[0] == Asked.JOINED:
		return int(_link().joined())
	return int(int(_link().record["total"]) <= int(_musical().record["total"]))


func get_memory_link_add_musical_props(_values: PackedInt32Array) -> int:
	return int(_link().join_props(_musical()))


func _musical() -> Gen5Musical:
	return (host.helper(Gen5ScriptMusical) as Gen5ScriptMusical).musical()
