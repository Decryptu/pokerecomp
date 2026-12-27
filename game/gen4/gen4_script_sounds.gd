class_name Gen4ScriptSounds
extends Gen4ScriptCommands
## The script commands about sound (`scrcmd_sound.c`). Numbers are the cartridge's sequences.

const SEQ_BICYCLE: Dictionary[StringName, StringName] = {&"diamond": &"SEQ_BICYCLE", &"platinum": &"SEQ_PL_BICYCLE", &"heartgold": &"SEQ_PL_BICYCLE"}
const MUSIC_BOX: int = 22 ## `SOUND_SCENE_VILLA_MUSIC_BOX`
const LOUDEST: int = 127

var microphone := NdsMicrophone.new()


func cmd_play_se(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	field.sound(values[0])
	return false


func cmd_stop_se(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	put({"kind": "stop_sound", "id": values[0]})
	return false


func cmd_process_soundplate(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	field.ambience.heard = &""
	field.ambience.listen()
	return false


func cmd_wait_se(context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return context.wait(func() -> bool: return not field.sounds(&"effect"))


func cmd_play_cry(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	put({"kind": "cry", "species": values[0]})
	return false


func cmd_wait_cry(context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return context.wait(func() -> bool: return not field.sounds(&"cry"))


func cmd_play_fanfare(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	put({"kind": "fanfare", "id": values[0]})
	return false


func cmd_wait_fanfare(context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return context.wait(func() -> bool: return not field.sounds(&"fanfare"))


func cmd_play_music(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _play(values[0])


func _play(id: Variant) -> bool:
	put({"kind": "music", "id": id})
	field.music.playing = id
	return false


func cmd_stop_music(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	put({"kind": "stop_music"})
	field.music.playing = Gen4FieldMusic.NONE
	return false


func cmd_play_default_music(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return _play(field.own_song())


func cmd_set_special_bgm(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	field.music.special = values[0]
	return false


func cmd_set_cycling_bgm(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	field.music.special = SEQ_BICYCLE[field.family]
	return false


func cmd_fade_out_bgm(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	put({"kind": "fade_out_music", "frames": values[1], "volume": values[0]})
	return _wait_fade(context, values[1])


func cmd_fade_in_bgm(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	put({"kind": "fade_in_music", "frames": values[0], "volume": LOUDEST, "from_silence": true})
	return _wait_fade(context, values[0])


func _wait_fade(context: Gen4ScriptContext, frames: int) -> bool:
	var until: int = field.frame + frames
	return context.wait(func() -> bool: return field.frame >= until)


func cmd_set_bgm_player_paused(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	put({"kind": "pause_music" if values[1] != 0 else "resume_music"})
	return false


func cmd_set_bgm(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## Makes the field's song ready without starting it.
	put({"kind": "field_music", "id": values[0]})
	return false


func cmd_set_scene_play_bgm_music_box(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	put({"kind": "scene", "scene": MUSIC_BOX, "id": &"SEQ_PL_TOWN02"})
	return true


func cmd_set_field_scene(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	put({"kind": "scene", "scene": Gen4AudioEngine.Scene.FIELD, "id": values[0]})
	field.music.playing = values[0]
	return true


func cmd_get_current_bgm(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], field.music.number_of(field.music.playing))
	return false


func cmd_set_initial_volume_for_sequence(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	put({"kind": "adjust_sound", "id": values[0], "volume": values[1]})
	return false


func cmd_set_player_volume(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	put({"kind": "player_volume", "player": 0, "volume": values[0]})
	return false


func cmd_check_recorded_chatot_cry_is_playable(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], field.state.extra.has(Gen4ChatotCry.KEY))
	return false


func cmd_try_record_chatot_cry(context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## The system may ask the player first.
	microphone.listen(Gen4ChatotCry.RATE, Gen4ChatotCry.SIZE * 2)
	set_result(values[0], microphone.state == NdsMicrophone.State.OPEN)
	if microphone.state != NdsMicrophone.State.ASKING:
		return false
	return context.wait(func() -> bool:
		set_result(values[0], microphone.state == NdsMicrophone.State.OPEN)
		return microphone.state != NdsMicrophone.State.ASKING)


func cmd_stop_recording_chatot_cry(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	microphone.close()
	return true


func cmd_store_recorded_chatot_cry(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	Gen4ChatotCry.store(field.state, microphone.heard)
	return true
