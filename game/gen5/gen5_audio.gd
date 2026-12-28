class_name Gen5Audio
extends Gen4Audio

## The Generation 5 games' sound, over [Gen5AudioEngine]: what [Gen4Audio] plays, with songs put aside and taken back, a place's own noises, and songs
## that change with where the player stands. Frames here are sixtieths of a second.

const OWN_HANDLERS: Dictionary = {
	"music": &"_take_song", "push_music": &"_take_push", "pop_music": &"_take_pop", "music_volume": &"_take_songs_volume", "fade_music": &"_take_fade_out",
	"fade_to_music": &"_take_change", "ambience": &"_take_ambience", "stop_ambience": &"_take_stop_ambience", "ambience_volume": &"_take_ambience_volume",
	"song_voice": &"_take_voice", "song_voices": &"_take_voices", "song_tracks": &"_take_tracks",
	"listener": &"_take_listener", "song_place": &"_take_place", "sound": &"_take_effect", "stop_sound": &"_take_stop_effect",
	"cry": &"_take_own_cry", "recording": &"_take_recording", "stop_recording": &"_take_stop_recording",
}


func _open_engine(files: Gen4Files, game: StringName) -> Gen4AudioEngine:
	return Gen5AudioEngine.new(NdsSoundArchive.new(files.member), Gen5Layout.family(game), files)


func _unova() -> Gen5AudioEngine:
	return _engine as Gen5AudioEngine


func take(row: Dictionary) -> bool:
	var handler: StringName = OWN_HANDLERS.get(row.get("kind", ""), &"")
	if handler == &"":
		return super(row)
	call(handler, row)
	return true


func playing(channel: StringName) -> bool:
	match channel:
		&"music":
			return _ask(&"is_song_playing")
		&"fade":
			return _ask(&"is_busy")
		&"recording":
			return _ask(&"is_recording_playing")
	return super(channel)


func _take_song(row: Dictionary) -> void: ## With `out` and `in`, a change that nobody hears when it is the song already.
	if _number(row["id"]) == Gen4AudioEngine.NONE:
		stop_music()
	elif row.has("out") or row.has("in"):
		_ask_for(&"change_music", row["id"], [int(row.get("out", 0)), int(row.get("in", 0))])
	else:
		play_music(row["id"])


func _take_change(row: Dictionary) -> void:
	_ask_for(&"fade_to_music", row["id"], [int(row["frames"]), 0, int(row.get("in", 0))])


func _take_push(row: Dictionary) -> void:
	_do(_unova().push_music.bind(_number(row.get("id", Gen4AudioEngine.NONE)), int(row.get("frames", Gen5AudioEngine.JINGLE_FADES[0]))))


func _take_pop(row: Dictionary) -> void:
	_do(_unova().pop_music.bind(int(row.get("out", 0)), int(row.get("in", 0))))


func _take_recording(row: Dictionary) -> void:
	_do(_unova().play_recording.bind(int(row["id"])))


func _take_stop_recording(row: Dictionary) -> void:
	_do(_unova().stop_recording.bind(int(row.get("frames", 0))))


func _take_songs_volume(row: Dictionary) -> void:
	_do(_unova().fade_songs.bind(int(row["volume"]), int(row.get("frames", 0))))


func _take_ambience(row: Dictionary) -> void: ## Of a place; without an `id`, those that were stopped come back.
	if row.has("id"):
		_ask_for(&"play_ambience", row["id"], [int(row.get("volume", NdsSound.NONE))])
	else:
		_do(_unova().resume_ambience)


func _take_stop_ambience(row: Dictionary) -> void:
	if row.has("id"):
		_ask_for(&"stop_ambience", row["id"])
	else:
		_do(_unova().hold_ambience)


func _take_ambience_volume(row: Dictionary) -> void:
	_ask_for(&"set_ambience_volume", row["id"], [int(row["volume"])])


func _take_voice(row: Dictionary) -> void:
	_do(_unova().ensemble.voice.bind(int(row["voice"]), bool(row["on"])))


func _take_voices(row: Dictionary) -> void: ## Those of a song that may still have to begin.
	_do(_unova().ensemble.wish.bind(row.merged({"song": _number(row["song"])}, true)))


func _take_tracks(row: Dictionary) -> void:
	_do(_unova().set_tracks.bind(int(row["tracks"]), int(row["volume"])))


func _take_listener(row: Dictionary) -> void: ## Where the player stands, 16 to a square, and what the camera sees.
	var ensemble: Gen5Ensemble = _unova().ensemble
	if row.has("zone"):
		_do(ensemble.enter.bind(int(row["zone"]), int(row.get("season", 0))))
	if row.has("at"):
		_do(ensemble.set.bind(&"at", row["at"]))
	if row.has("ear"):
		_do(ensemble.listen.bind(row["ear"], row["toward"]))
	if row.has("hushed"):
		_do(ensemble.set.bind(&"hushed", row["hushed"]))


func _take_place(row: Dictionary) -> void:
	_do(_unova().ensemble.place.bind(int(row["track"]), row["at"], float(row["reach"]), int(row.get("volume", VOLUME_MAX))))


func _take_effect(row: Dictionary) -> void:
	_ask_for(&"play_effect", row["id"], [int(row.get("player", NdsSound.NONE)), int(row.get("pan", 0))])
	if row.has("pitch") or row.has("volume") or row.has("mod_depth"):
		adjust(row["id"], row)


func _take_stop_effect(row: Dictionary) -> void:
	if int(row.get("player", NdsSound.NONE)) >= 0:
		_do(_unova().stop_player.bind(int(row["player"])))
	else:
		super._take_stop_sound(row)


func _take_own_cry(row: Dictionary) -> void:
	var number: int = _data.species_like(row["species"]) if _data != null else int(row["species"])
	_do((_unova().cries as Gen5AudioCries).cry.bind(number, int(row.get("form", 0)), row))
