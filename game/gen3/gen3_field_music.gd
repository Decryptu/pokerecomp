class_name Gen3FieldMusic
extends RefCounted # overworld.c's choice of what the field plays, and the scripts' sound commands, on whatever plays them: [Gen3AudioPlayer], or null for silence.

const NONE: int = 0xFFFF # MUS_NONE.
const ROUTE_118: int = 0x7FFF # The map that is half Route 110's and half Route 119's.
const ROUTE_118_SPLIT: int = 24
const MAUVILLE := Vector2i(0, 2)
const DESERT := Vector2i(0, 26)
const SOOTOPOLIS := Vector2i(0, 7)
const WEATHER_SANDSTORM: int = 8
const MAP_TYPE_UNDERWATER: int = 5
const MAP_TYPES_INDOORS: Array[int] = [8, 9]
const FLAG_KEEP_MUSIC: int = 0x4001 # FLAG_DONT_TRANSITION_MUSIC.
const FLAG_WEATHER_CONTROL: Dictionary = {&"ruby": 0x82A, &"emerald": 0x88A}
const LEGENDARY_MAPS: Array[int] = [5, 6, 7, 8, 39, 40, 41, 42, 43] # Of group 0, while the weather is theirs.
const LATE_LEGENDARY_MAPS: Array[int] = [44, 45, 46]
const VAR_SOOTOPOLIS: int = 0x405E
const VAR_SKY_PILLAR: int = 0x40CA
const VAR_MOSSDEEP: int = 0x405D
const VAR_WEATHER_INSTITUTE: int = 0x40B3
const WEATHER_INSTITUTE: Array[Vector2i] = [Vector2i(32, 0), Vector2i(32, 1)]
const SPACE_CENTER: Array[Vector2i] = [Vector2i(14, 9), Vector2i(14, 10)]
const KANTO_QUIET_SECTIONS: Array[int] = [97, 123, 132] # Overworld_MusicCanOverrideMapMusic.
const SONGS: Dictionary = {
	&"ruby": {"surf": 0x16D, "cycling": 0x193, "underwater": 0x19B, "route110": 0x168, "route119": 0x192, "desert": 0x199, "legendary": 0x1BB,
		"mt_chimney": 0x196, "magma": 0x1B9},
	&"firered": {"surf": 0x131, "cycling": 0x11A},
	&"emerald": {"surf": 0x16D, "cycling": 0x193, "underwater": 0x19B, "route110": 0x168, "route119": 0x192, "desert": 0x199, "legendary": 0x1BB,
		"mt_chimney": 0x196, "magma": 0x1B9},
}
const ENCOUNTERS_HOENN: Array[int] = [0x17C, 0x197, 0x17B, 0x1A7, 0x1A0, 0x1A1, 0x1A3, 0x1B9, 0x181, 0x1C1, 0x1C2, 0x1C3, 0x1C5, 0x18D] # By TRAINER_ENCOUNTER_MUSIC_*.
const ENCOUNTERS_KANTO: Array[int] = [0x11D, 0x11C, 0x11C, 0x11B, 0x11D, 0x11D, 0x11B, 0x11B, 0x11D, 0x11C, 0x11D, 0x11D, 0x11D, 0x11D]
const HANDLERS: Dictionary = {
	"sound": &"_sound", "fanfare": &"_fanfare", "cry": &"_cry", "music": &"_music", "playse": &"_playse", "playfanfare": &"_playfanfare",
	"playbgm": &"_playbgm", "fadedefaultbgm": &"_default", "restore_field_music": &"_default", "fadenewbgm": &"_fadenewbgm",
	"fadeoutbgm": &"_fadeoutbgm", "fadeinbgm": &"_fadeinbgm", "playmoncry": &"_playmoncry", "surf_music": &"_surf", "trainer_music": &"_trainer",
	"fade_music": &"_fade", "music_fade": &"_fade", "map_loaded": &"_map_loaded", "field_music": &"_map_loaded", "map_crossed": &"_map_crossed", "leave_map": &"_leave_map",
	"play_song": &"_play_song", "music_in": &"_music_in", "stop_music": &"_stop", "battle_song": &"_battle_song", "stop": &"_stop_sound", "stop_sounds": &"_stop_sounds", "tempo": &"_tempo", "pitch": &"_pitch",
	"restart_music": &"_restart", "pan_sounds": &"_pan_sounds", "sound_volume": &"_volume", "music_volume": &"_music_volume", "song_over": &"_song_over",
}

var audio: Object = null
var field: Gen3FieldScreen
var _engine: StringName
var _songs: Dictionary


func _init(data: GameData, player: Object = null) -> void:
	audio = player
	_engine = Gen3FieldInput.ENGINES[data.id]
	_songs = SONGS[_engine]


func attach(screen: Gen3FieldScreen) -> void: # The field whose maps choose the songs; the pages before it need none.
	field = screen
	screen.sound_playing = playing


func take(row: Dictionary) -> bool: # Plays what [param row] asks for; false when it is nothing heard.
	var handler: StringName = HANDLERS.get(row["kind"], &"")
	if handler == &"":
		return false
	if audio != null:
		call(handler, row)
	return true


func playing(channel: StringName) -> bool: # A [constant Gen3FieldScreen.SOUND_WAITS] value's wait.
	if audio == null:
		return false
	match channel:
		&"effect": return audio.sound_playing()
		&"fanfare": return audio.fanfare_playing()
		&"cry": return audio.cry_playing()
		&"music": return not audio.music_silent()
		&"map_music": return not audio.music_settled()
	return false


func play_map() -> void: # `Overworld_PlaySpecialMapMusic`.
	if audio == null:
		return
	var song: int = location_song()
	var saved: int = field.host.objects.events.saved_music
	if song != NONE and song != _songs.get("legendary", -1):
		if saved != 0:
			song = saved
		elif int(_header().get("map_type", 0)) == MAP_TYPE_UNDERWATER and _songs.has("underwater"):
			song = _songs["underwater"]
		elif _surfing() and _may_override():
			song = _songs["surf"]
	if song != audio.current_music():
		audio.play_music(song)


func location_song() -> int: # `GetCurrLocationDefaultMusic`.
	var camera: Gen3FieldCamera = field.host.objects.camera
	var map := Vector2i(camera.group, camera.number)
	if _engine != &"firered" and map == DESERT and field.host.objects.events.weather == WEATHER_SANDSTORM:
		return _songs["desert"]
	var song: int = _song_of(map, camera.header)
	if song == ROUTE_118:
		return _songs["route110"] if camera.pos.x < ROUTE_118_SPLIT else _songs["route119"]
	return song


func _destination_song(target: Dictionary, from: Vector2i) -> int: # `GetWarpDestinationMusic`.
	var map := Vector2i(int(target["group"]), int(target["number"]))
	var song: int = _song_of(map, field.data.world_map_header(map.x, map.y))
	if song == ROUTE_118:
		return _songs["route110"] if from == MAUVILLE else _songs["route119"]
	return song


func _song_of(map: Vector2i, header: Dictionary) -> int: # `GetLocationMusic`.
	var events: Gen3EventData = field.host.objects.events
	if _engine == &"emerald" and map == SOOTOPOLIS and events.var_get(VAR_SKY_PILLAR) == 1:
		return NONE
	if _engine != &"firered" and _legendary(map, events):
		return _songs["legendary"]
	if _engine == &"emerald" and map in SPACE_CENTER and events.var_get(VAR_MOSSDEEP) in [1, 2]:
		return _songs["magma"]
	if _engine != &"firered" and map in WEATHER_INSTITUTE and events.var_get(VAR_WEATHER_INSTITUTE) == 0:
		return _songs["mt_chimney"]
	return int(header.get("music", NONE))


func _legendary(map: Vector2i, events: Gen3EventData) -> bool: # `ShouldLegendaryMusicPlayAtLocation`.
	if map.x != 0 or not events.flag_get(FLAG_WEATHER_CONTROL[_engine]):
		return false
	return map.y in LEGENDARY_MAPS or _engine == &"emerald" and map.y in LATE_LEGENDARY_MAPS and events.var_get(VAR_SOOTOPOLIS) >= 4


func _header() -> Dictionary:
	return field.host.objects.camera.header


func _surfing() -> bool:
	return field.host.avatar.flags & Gen3PlayerAvatar.Flag.SURFING != 0


func _may_override() -> bool:
	return _engine != &"firered" or int(_header().get("region_map_section", 0)) not in KANTO_QUIET_SECTIONS


func _map_loaded(_row: Dictionary) -> void:
	if not field.host.objects.events.flag_get(FLAG_KEEP_MUSIC): # The one arrival that sets it plays nothing of its own.
		play_map()


func _leave_map(row: Dictionary) -> void: # `TryFadeOutOldMapMusic`.
	var target: Dictionary = row["destination"]
	var from: Gen3FieldCamera = field.host.objects.camera
	if field.host.objects.events.flag_get(FLAG_KEEP_MUSIC) or _destination_song(target, Vector2i(from.group, from.number)) == audio.current_music():
		return
	var indoors: bool = int(field.data.world_map_header(int(target["group"]), int(target["number"])).get("map_type", 0)) in MAP_TYPES_INDOORS
	audio.fade_out_music(2 if indoors else 4)


func _map_crossed(row: Dictionary) -> void: # `TransitionMapMusic`.
	if field.host.objects.events.flag_get(FLAG_KEEP_MUSIC):
		return
	var left: Dictionary = field.host.warps.last
	var song: int = _destination_song(row, Vector2i(int(left.get("group", -1)), int(left.get("number", -1))))
	var current: int = audio.current_music()
	if song != NONE and song != _songs.get("legendary", -1):
		if current in [_songs["surf"], _songs.get("underwater", -1)] and _engine != &"firered":
			return
		if _surfing() and _may_override():
			song = _songs["surf"]
	if song == current:
		return
	var riding: bool = field.host.avatar.flags & (Gen3PlayerAvatar.Flag.MACH_BIKE | Gen3PlayerAvatar.Flag.ACRO_BIKE) != 0
	if riding:
		audio.fade_new(song, 4, 4)
	else:
		audio.fade_new(song, 8)


func change_to(song: int) -> void: # `Overworld_ChangeMusicTo`.
	var current: int = audio.current_music()
	if current != song and (_engine == &"firered" or current != _songs["legendary"]):
		audio.fade_new(song, 8)


func _default(_row: Dictionary) -> void: # `Overworld_ChangeMusicToDefault`.
	var song: int = location_song()
	if audio.current_music() != song:
		audio.fade_new(song, 8)


func _stop_sound(row: Dictionary) -> void:
	audio.stop_sound(int(row["id"]) if row.has("id") else int(audio.sound_id(String(row["name"]))))


func _stop_sounds(_row: Dictionary) -> void:
	audio.stop_sounds()


func _restart(row: Dictionary) -> void: # `PlayBGM` of a song by name, or of the map's again.
	audio.restart_music(int(audio.sound_id(String(row["name"]))) if row.has("name") else int(audio.current_music()))


func _pan_sounds(row: Dictionary) -> void:
	if audio.sound_playing():
		audio.pan_sounds(int(row["pan"]))


func _sound(row: Dictionary) -> void:
	var id: int = int(row["id"]) if row.has("id") else int(audio.sound_id(String(row["name"])))
	if id >= 0:
		audio.play_sound(id, int(row.get("pan", 0)))


func _playse(row: Dictionary) -> void:
	audio.play_sound(int(row["operands"][0]))


func _fanfare(row: Dictionary) -> void:
	var id: int = int(row["id"]) if row.has("id") else int(audio.sound_id(String(row["name"])))
	if id >= 0:
		audio.play_fanfare(id)


func _playfanfare(row: Dictionary) -> void:
	audio.play_fanfare(int(row["operands"][0]))


func _cry(row: Dictionary) -> void:
	var options: Dictionary = {"pan": int(row.get("pan", 0))}
	if bool(row.get("no_ducking", false)):
		options["duck"] = Gen3Sound.Duck.NONE
	audio.play_cry(int(row["species"]), int(row.get("mode", Gen3Sound.Cry.NORMAL)), options)


func _playmoncry(row: Dictionary) -> void:
	audio.play_cry(int(row["operands"][0]), int(row["operands"][1]))


func _music(row: Dictionary) -> void:
	if row.has("id"):
		audio.play_music(int(row["id"]))
	elif _songs.has(row["name"]) and (row["name"] != "cycling" or _may_override()):
		change_to(_songs[row["name"]])
		if row.get("saved", false):
			field.host.objects.events.saved_music = _songs[row["name"]]
	elif audio.sound_id(String(row["name"])) >= 0:
		audio.play_music(audio.sound_id(String(row["name"])))


func _surf(_row: Dictionary) -> void:
	if _may_override():
		change_to(_songs["surf"])


func _playbgm(row: Dictionary) -> void:
	audio.play_music(int(row["operands"][0]))


func _fadenewbgm(row: Dictionary) -> void:
	change_to(int(row["operands"][0]))


func _fadeoutbgm(row: Dictionary) -> void:
	audio.fade_out_temporarily(4 * maxi(int(row["operands"][0]), 1))


func _fadeinbgm(row: Dictionary) -> void:
	audio.fade_in(4 * maxi(int(row["operands"][0]), 1))


func _fade(row: Dictionary) -> void:
	audio.fade_out_music(int(row["speed"]))


func _stop(_row: Dictionary) -> void:
	audio.stop_music()


func _tempo(row: Dictionary) -> void:
	audio.set_music_tempo(int(row["scale"]))


func _pitch(row: Dictionary) -> void:
	audio.set_sound_pitch(int(row["pitch"]), bool(row.get("first", false)))


func _volume(row: Dictionary) -> void:
	audio.set_sound_volume(int(row["volume"]))


func _music_volume(row: Dictionary) -> void:
	audio.set_music_volume(int(row["volume"]))


func _song_over(row: Dictionary) -> void: # The bard's: Emerald takes the music up where it was, Ruby from the top.
	audio.fade_out_sound(2)
	if _engine == &"ruby":
		audio.fade_in_new(audio.current_music(), int(row["speed"]))
	else:
		audio.fade_in(int(row["speed"]))


func _play_song(row: Dictionary) -> void:
	audio.play_music(int(row["id"]))


func _music_in(row: Dictionary) -> void: # `FadeInNewBGM`.
	audio.fade_in_new(int(row["id"]), int(row["speed"]))


func _battle_song(row: Dictionary) -> void: # `PlayMapChosenOrBattleBGM`.
	audio.stop_music()
	audio.play_music(int(row["id"]))


func _trainer(row: Dictionary) -> void: # `PlayTrainerEncounterMusic`.
	var kind: int = int(row["song"]) if row.has("song") else int(field.data.trainer_party(int(row["trainer"])).get("encounter_music", 0))
	var songs: Array[int] = ENCOUNTERS_KANTO if _engine == &"firered" else ENCOUNTERS_HOENN
	audio.play_music(songs[kind if kind < songs.size() else 3])
