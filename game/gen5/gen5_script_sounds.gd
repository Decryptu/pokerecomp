class_name Gen5ScriptSounds
extends Gen5ScriptCommands
## The commands about sound. Numbers are the cartridge's sequences.

const LOUDEST: int = 127
const CHANGE_FADES: Array[int] = [90, 60] ## Frames down and up when the zone's own song comes back.
const PUSH_FADES: Array[int] = [0, 6] ## After a jingle.

var _hushed: bool = false
var _pushed: bool = false


func finish() -> void:
	if _hushed:
		field.put({"kind": "music_volume", "volume": LOUDEST, "frames": 0})
	if _pushed:
		field.put({"kind": "pop_music", "out": 0, "in": 0})
	_hushed = false
	_pushed = false


func _wait(frames: int) -> bool:
	var until: int = field.frame + ceili(frames / 2.0) # The cartridge counts sixtieths.
	return hold(func() -> bool: return field.frame >= until)


func do_se_play(values: PackedInt32Array) -> void:
	field.sound(values[0])


func do_se_stop(_values: PackedInt32Array) -> void:
	field.put({"kind": "stop_sounds"})


func cmd_se_wait(_context: Gen5ScriptContext, _values: PackedInt32Array) -> bool:
	return hold(func() -> bool: return not field.sounds(&"effect"))


func do_me_play(values: PackedInt32Array) -> void:
	field.put({"kind": "fanfare", "id": values[0]})


func cmd_me_wait(_context: Gen5ScriptContext, _values: PackedInt32Array) -> bool:
	return hold(func() -> bool: return not field.sounds(&"fanfare"))


func do_cry_play(values: PackedInt32Array) -> void:
	field.put({"kind": "cry", "species": values[0], "form": values[1]})


func do_mon_voice_play(values: PackedInt32Array) -> void: ## With what the player taught a Chatot to say.
	field.put({"kind": "cry", "species": values[0], "form": values[1], "chatter": true})


func cmd_cry_wait(_context: Gen5ScriptContext, _values: PackedInt32Array) -> bool:
	return hold(func() -> bool: return not field.sounds(&"cry"))


func do_bgm_play(values: PackedInt32Array) -> void:
	_song(values[0])


func _song(id: int) -> void:
	field.put({"kind": "stop_ambience"})
	field.put({"kind": "music", "id": id})


func cmd_bgm_play_ex(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	field.put({"kind": "stop_ambience"})
	field.put({"kind": "fade_to_music", "id": values[0], "frames": values[1]})
	return _wait(values[1])


func cmd_bgm_fade_out_all(context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	field.put({"kind": "stop_ambience"})
	return cmd_bgm_fade_out(context, values)


func cmd_bgm_fade_out(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	field.put({"kind": "fade_out_music", "frames": values[0]})
	return _wait(values[0])


func cmd_bgm_fade_out_fixed(_context: Gen5ScriptContext, _values: PackedInt32Array) -> bool:
	return cmd_bgm_fade_out(null, PackedInt32Array([PUSH_FADES[1]]))


func get_bgm_is_playing(_values: PackedInt32Array) -> bool:
	return field.sounds(&"music")


func cmd_bgm_wait(_context: Gen5ScriptContext, _values: PackedInt32Array) -> bool:
	return hold(func() -> bool: return not field.sounds(&"music"))


func do_fade_bgm_volume(values: PackedInt32Array) -> void:
	_hushed = true
	field.put({"kind": "music_volume", "volume": values[0], "frames": values[1]})


func do_restore_bgm_volume(values: PackedInt32Array) -> void:
	_hushed = false
	field.put({"kind": "music_volume", "volume": LOUDEST, "frames": values[0]})


func do_bgm_change_map(_values: PackedInt32Array) -> void: ## The zone's own song again.
	_home(CHANGE_FADES[0])


func do_bgm_change_map_ex(values: PackedInt32Array) -> void:
	_home(values[0])


func _home(down: int) -> void:
	field.put({"kind": "fade_to_music", "id": field.own_song(), "frames": down, "in": CHANGE_FADES[1]})
	field.put({"kind": "ambience"})


func do_bgm_play_push(values: PackedInt32Array) -> void:
	push_song(values[0])


func push_song(id: int) -> void:
	field.put({"kind": "push_music", "id": id})


func do_bgm_push(values: PackedInt32Array) -> void:
	_pushed = true
	field.put({"kind": "push_music", "frames": values[0]})


func cmd_bgm_pop(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	_pushed = false
	field.put({"kind": "pop_music", "out": values[0], "in": values[1]})
	return _wait(values[0])


func do_bgm_ambience_resume(_values: PackedInt32Array) -> void:
	field.put({"kind": "ambience"})


func do_interactive_sound_switch_enable(values: PackedInt32Array) -> void: ## Another voice joins the song, as beside a street musician.
	voice(field, values[0], true)


func do_interactive_sound_switch_disable(values: PackedInt32Array) -> void:
	voice(field, values[0], false)


static func voice(field: Gen5Field, which: int, on: bool) -> void:
	var heard: Dictionary = field.voices
	if on:
		heard[which] = true
	else:
		heard.erase(which)
	field.put({"kind": "song_voice", "voice": which, "on": on})


func get_interactive_sound_switch_query(values: PackedInt32Array) -> bool:
	return (field.voices as Dictionary).has(values[1])
