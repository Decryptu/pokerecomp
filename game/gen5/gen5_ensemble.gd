class_name Gen5Ensemble
extends RefCounted
## Unova's songs that change with what the player does: drums that join in while one walks, an instrument heard near its player, voices that a
## place or a street musician adds, caves that bend theirs with the season, and what a bridge sounds like under one's feet.

enum Kind { ROAD = 2, CITY = 3, PLACES = 4, CAVE = 5, VOICES = 7, ZONES = 8 } ## Of the cartridge's list of songs.

const FULL: int = 127
const NEVER: int = -1
const JOINED: int = 1 << 8 | 1 << 9 ## The two tracks of the drums, and of a town's instrument.
const ROAD_STEP: int = 8
const CITY_STEP: int = 2
const RINGS: int = 6 ## A town's instrument is so loud in each, the farthest first.
const CELL: float = 16.0
const CAVE_BENT: int = 0xFCFF
const VOICES: int = 9
const PLACES: int = 16
const PLACE_STEP: int = 16
const PLACE_TURN: int = 32
const PLACE_MASTER_STEP: int = 4

var zone: int = NEVER
var at := Vector3.ZERO ## The player, 16 to a square.
var season: int = 0
var hushed: bool = false ## Somebody talks: what comes from places falls silent.

var _files: Gen4Files
var _kinds: Dictionary[int, int] = {} ## By song.
var _song: int = NEVER
var _kind: int = 0
var _odd: bool = false
var _was_at := Vector3.ZERO
var _road: int = 0
var _towns: Array[Dictionary] = []
var _town: Dictionary = {}
var _town_volume: int = 0
var _town_master: int = 0
var _town_goal: int = 0
var _caves: Dictionary[int, PackedByteArray] = {}
var _cave: int = NEVER
var _zones: Dictionary[int, PackedInt32Array] = {} ## Tracks that come, tracks that go, frames.
var _zone_row := PackedInt32Array()
var _rising: int = 0
var _falling: int = 0
var _zone_frames: int = 0
var _zone_frame: int = 0
var _sets: Array[Dictionary] = []
var _set: Dictionary = {}
var _voices: Array[Dictionary] = []
var _wished: Dictionary = {} ## What [method wish] was told before its song came.
var _choir: int = FULL ## How loud all the voices are, and where that goes.
var _choir_from: int = FULL
var _choir_goal: int = FULL
var _choir_frame: int = 0
var _choir_frames: int = 0
var _places: Dictionary[int, Dictionary] = {} ## By track.
var _place_songs: Dictionary[int, int] = {}
var _place_master: int = FULL
var _ear := Vector3.ZERO
var _faces := Vector3.FORWARD


func _init(files: Gen4Files) -> void:
	_files = files
	var list: PackedByteArray = files.member(&"bgm_info")
	for row: int in list[0] if not list.is_empty() else 0:
		_kinds[list.decode_u16(1 + row * 3)] = list[3 + row * 3]
	for bytes: PackedByteArray in _members(&"iss_city", 40):
		_towns.append(_read_town(bytes))
	for bytes: PackedByteArray in _members(&"iss_dungeon", 28):
		_caves[bytes.decode_u16(0)] = bytes
	for bytes: PackedByteArray in _members(&"iss_zone", 8):
		_zones[bytes.decode_u16(0)] = PackedInt32Array([bytes.decode_u16(2), bytes.decode_u16(4), bytes.decode_u16(6)])
	for bytes: PackedByteArray in _members(&"iss_switch", 25):
		_sets.append(_read_set(bytes))
	for bytes: PackedByteArray in _members(&"iss_3d_sound", 6):
		_place_songs[bytes.decode_u32(0)] = bytes.decode_u16(4)


func _members(archive: StringName, least: int) -> Array[PackedByteArray]:
	var out: Array[PackedByteArray] = []
	for index: int in _files.count(archive) if _files.has(archive) else 0:
		var bytes: PackedByteArray = _files.member(archive, index)
		if bytes.size() >= least:
			out.append(bytes)
	return out


static func _read_town(bytes: PackedByteArray) -> Dictionary:
	var rings: Array[PackedByteArray] = []
	for axis: int in 3:
		rings.append(bytes.slice(16 + RINGS + axis * RINGS, 16 + RINGS * 2 + axis * RINGS))
	return {
		"zone": bytes.decode_u16(0), "center": Vector3(bytes.decode_s32(4), bytes.decode_s32(8), bytes.decode_s32(12)) * CELL + Vector3.ONE * CELL / 2,
		"volumes": bytes.slice(16, 16 + RINGS), "rings": rings,
	}


static func _read_set(bytes: PackedByteArray) -> Dictionary:
	var tracks := PackedInt32Array()
	for voice: int in VOICES:
		tracks.append(bytes.decode_u16(4 + voice * 2))
	var zones := PackedInt32Array()
	for index: int in mini(bytes[24], (bytes.size() - 25) / 2):
		zones.append(bytes.decode_u16(25 + index * 2))
	return {"song": bytes.decode_u32(0), "tracks": tracks, "frames": bytes.decode_u16(22), "zones": zones}


func enter(new_zone: int, with_season: int) -> void:
	season = with_season
	if zone == new_zone:
		return
	zone = new_zone
	_places.clear()
	match _kind:
		Kind.CITY:
			_change_town()
		Kind.ZONES:
			_change_zone()
		Kind.VOICES:
			if zone not in (_set.get("zones", PackedInt32Array()) as PackedInt32Array):
				_kind = 0


func voice(which: int, on: bool) -> void:
	if _kind == Kind.VOICES and which < _voices.size() and _voices[which]["on"] != on:
		_voices[which] = {"on": on, "frame": 0}


## The voices that a song has from the start, `{song, on, volume, frames}`: kept until it is heard
## (`InteractiveSoundSwitch_RequestSwitchMuteStateChange`), and the volume of them all goes there in so many frames.
func wish(wished: Dictionary) -> void:
	if _kind != Kind.VOICES or wished["song"] != _song:
		_wished = wished
		return
	_wished = {}
	for which: int in wished["on"]:
		_voices[which] = {"on": wished["on"][which], "frame": maxi(int(_set["frames"]) - 1, 0)}
	if wished.has("volume"):
		_choir_from = _choir
		_choir_goal = wished["volume"]
		_choir_frame = 0
		_choir_frames = wished["frames"]


func is_voice_on(which: int) -> bool:
	return _kind == Kind.VOICES and which < _voices.size() and bool(_voices[which]["on"])


## Something at [param where] sounds track [param track] of the song, up to [param reach] away.
func place(track: int, where: Vector3, reach: float, volume: int) -> void:
	var held: Dictionary = _places.get_or_add(track, {"reach": reach, "volume": volume, "heard": 0, "pan": 0})
	held["at"] = where


func listen(from: Vector3, toward: Vector3) -> void: ## The camera and what it looks at.
	_ear = from
	_faces = toward - from


func frame(song: int, sound: Gen5AudioEngine) -> void: ## Once a sixtieth of a second.
	_odd = not _odd
	if song != _song:
		_song = song
		_take_up(sound)
	match _kind:
		Kind.ROAD:
			if _odd:
				_step_road(sound)
		Kind.CITY:
			if _odd:
				_step_town(sound)
		Kind.PLACES:
			if _odd:
				_step_places(sound)
		Kind.CAVE:
			_step_cave(sound)
		Kind.VOICES:
			_step_voices(sound)
		Kind.ZONES:
			_step_zones(sound)


func _take_up(sound: Gen5AudioEngine) -> void:
	_kind = _kinds.get(_song, 0)
	match _kind:
		Kind.ROAD:
			_road = 0
			sound.set_tracks(JOINED, 0)
		Kind.CITY:
			_town = {}
			_town_volume = 0
			_town_master = 0
			sound.set_tracks(JOINED, 0)
			_change_town()
		Kind.PLACES:
			sound.set_tracks(_place_songs.get(_song, 0), 0)
		Kind.CAVE:
			_cave = NEVER
		Kind.VOICES:
			_take_up_voices(sound)
		Kind.ZONES:
			_zone_row = _zones.get(zone, PackedInt32Array())
			_kind = Kind.ZONES if not _zone_row.is_empty() else 0
			if _kind != 0:
				_fade_zone(_zone_row[0], _zone_row[1], 1)


func _step_road(sound: Gen5AudioEngine) -> void:
	var goal: int = 0 if at == _was_at else FULL
	_was_at = at
	if _road != goal:
		_road = move_toward(_road, goal, ROAD_STEP)
		sound.set_tracks(JOINED, _road)


func _change_town() -> void:
	var had: bool = not _town.is_empty()
	var found: Array[Dictionary] = _towns.filter(func(row: Dictionary) -> bool: return row["zone"] == zone)
	if had and not found.is_empty(): # From one straight into another, the instrument stays as it is.
		_kind = 0
		return
	if found.is_empty():
		_town_goal = 0
		return
	_town = found[0]
	_town_master = 0
	_town_goal = FULL


func _step_town(sound: Gen5AudioEngine) -> void:
	var volume: int = _town_volume
	if not _town.is_empty() and _town["zone"] == zone:
		volume = _heard_in_town()
	var master: int = move_toward(_town_master, _town_goal, CITY_STEP)
	if volume != _town_volume or master != _town_master:
		_town_volume = volume
		_town_master = master
		sound.set_tracks(JOINED, volume * master / FULL)
	if master == 0 and _town_goal == 0:
		_town = {}


func _heard_in_town() -> int:
	var out: int = 1
	var away: Vector3 = ((at.floor()) - (_town["center"] as Vector3)).abs()
	for axis: int in 3:
		out *= _ring_volume(_town["rings"][axis], _town["volumes"], int(away[axis]))
	return out / (FULL * FULL)


static func _ring_volume(rings: PackedByteArray, volumes: PackedByteArray, away: int) -> int:
	var ring: int = 0
	for index: int in RINGS:
		if rings[index] * int(CELL) <= away:
			ring = index
			break
	if ring == 0:
		return volumes[0]
	var near: int = rings[ring] * int(CELL)
	var far: int = rings[ring - 1] * int(CELL)
	return volumes[ring] + (volumes[ring - 1] - volumes[ring]) * (away - near) / maxi(far - near, 1)


func _step_cave(sound: Gen5AudioEngine) -> void:
	if _cave == zone:
		return
	_cave = zone
	if _caves.has(zone):
		var row: PackedByteArray = _caves[zone]
		sound.bend_song({"tempo": row.decode_u16(12 + season * 2), "pan": 0})
		sound.bend_song({"pitch": row.decode_s16(4 + season * 2), "tracks": CAVE_BENT})


func _change_zone() -> void:
	var row: PackedInt32Array = _zones.get(zone, PackedInt32Array())
	if row.is_empty():
		return
	_fade_zone(_zone_row[1] & row[0], _zone_row[0] & row[1], row[2])
	_zone_row = row


func _fade_zone(rising: int, falling: int, frames: int) -> void:
	_rising = rising
	_falling = falling
	_zone_frames = frames
	_zone_frame = 0


func _step_zones(sound: Gen5AudioEngine) -> void:
	if _zone_frame >= _zone_frames:
		return
	_zone_frame += 1
	var part: float = float(_zone_frame) / _zone_frames
	if _rising != 0:
		sound.set_tracks(_rising, int(FULL * part))
	if _falling != 0:
		sound.set_tracks(_falling, int(FULL * (1.0 - part)))


func _take_up_voices(sound: Gen5AudioEngine) -> void:
	var found: Array[Dictionary] = _sets.filter(func(row: Dictionary) -> bool: return row["song"] == _song)
	if found.is_empty():
		_kind = 0
		return
	_set = found[0]
	_voices.clear()
	for which: int in VOICES:
		_voices.append({"on": which == 0, "frame": _set["frames"]})
		sound.set_tracks(_set["tracks"][which], FULL if which == 0 else 0)
	_choir = FULL
	_choir_frames = 0
	if not _wished.is_empty():
		wish(_wished)


func _step_voices(sound: Gen5AudioEngine) -> void:
	var frames: int = _set["frames"]
	var swells: bool = _choir_frame < _choir_frames
	if swells:
		_choir_frame += 1
		_choir = _choir_from + (_choir_goal - _choir_from) * _choir_frame / _choir_frames
	for which: int in _voices.size():
		var row: Dictionary = _voices[which]
		if row["frame"] >= frames and not swells:
			continue
		row["frame"] = mini(row["frame"] + 1, frames)
		var part: int = FULL * int(row["frame"]) / maxi(frames, 1)
		sound.set_tracks(_set["tracks"][which], (part if row["on"] else FULL - part) * _choir / FULL)


func _step_places(sound: Gen5AudioEngine) -> void:
	_place_master = move_toward(_place_master, 0 if hushed else FULL, PLACE_MASTER_STEP)
	for track: int in _places:
		var row: Dictionary = _places[track]
		var away: Vector3 = (row["at"] as Vector3) - _ear
		var volume: int = int(int(row["volume"]) * maxf(1.0 - away.length() / float(row["reach"]), 0.0))
		row["heard"] = move_toward(row["heard"], volume, PLACE_STEP)
		row["pan"] = move_toward(row["pan"], _side_of(away), PLACE_TURN)
		sound.set_tracks(1 << track, _place_master * int(row["heard"]) / FULL)
		sound.bend_song({"tracks": 1 << track, "pan": row["pan"]})


func _side_of(away: Vector3) -> int: ## -128 on the left to 127, whatever its height.
	var forward: Vector3 = _faces.normalized()
	var right: Vector3 = forward.cross(Vector3.UP).normalized()
	var up: Vector3 = right.cross(forward).normalized()
	return clampi(int(128.0 * right.dot((away - up * away.dot(up)).normalized())), -128, FULL)
