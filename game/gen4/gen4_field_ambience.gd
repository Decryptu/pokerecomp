class_name Gen4FieldAmbience
extends RefCounted
## What Johto and Kanto sound like (`FieldSystem_ProcessSoundplateAtCoords`): areas of a land block with a noise of
## their own, a stream or a windmill, louder and over quieter music the closer they are to it.

const SIZE: int = 8
const SONG_VOLUMES: Array[int] = [96, 64, 32] ## Far, nearer and next to it.
const SONG_FRAMES: int = 15
const FRAMES: int = 5
const END: int = 10
const SOUNDS: Array[Array] = [ ## The sound, whether it uses the instruments of the map's song, and its volumes: `sSoundplateSounds`, `sSoundplateVolume`.
	[&"SEQ_SE_GS_N_SESERAGI", true, 64, 96, 127], [&"SEQ_SE_GS_N_HUUSHA", false, 46, 96, 127], [&"SEQ_SE_GS_N_UMIBE", false, 46, 96, 127],
	[&"SEQ_SE_GS_N_HASHIRA", true, 64, 96, 127], [&"SEQ_SE_GS_N_UZUSIO", false, 46, 64, 96], [&"SEQ_SE_GS_N_TAKI", false, 64, 96, 108],
	[&"SEQ_SE_GS_N_YOUGAN", true, 46, 96, 108], [&"SEQ_SE_GS_N_KANSEI", false, 46, 96, 127], [&"SEQ_SE_GS_N_KITEKI", false, 46, 96, 127],
	[&"SEQ_SE_GS_KABIGON_IBIKI", true, 46, 96, 127], [&"SEQ_SE_GS_N_MOTER", true, 46, 96, 127], [&"SEQ_SE_GS_N_KANE", true, 46, 72, 108],
	[&"SEQ_SE_GS_KYOUHUU", true, 46, 96, 127], [&"SEQ_SE_GS_N_ENGINE", true, 46, 96, 127], [&"SEQ_SE_GS_N_HUNSUI", false, 64, 96, 127],
	[&"SEQ_SE_GS_DENGEKIBARIA", false, 46, 96, 127],
]
const OVER: Dictionary[StringName, Vector2i] = { ## What is still once a flag is set, and on which map, 0 for all.
	&"SEQ_SE_GS_N_TAKI": Vector2i(0x981, 139), &"SEQ_SE_GS_DENGEKIBARIA": Vector2i(0x9A6, 365), &"SEQ_SE_GS_KABIGON_IBIKI": Vector2i(0xF9, 0),
	&"SEQ_SE_GS_N_MOTER": Vector2i(0xCA, 0),
}

var heard: StringName = &""
var _field: Gen4Field


func _init(field: Gen4Field) -> void:
	_field = field


func forget() -> void: ## Another song, or a battle: the next look begins the sound anew.
	if heard != &"":
		_field.put({"kind": "stop_sound", "id": heard, "frames": 0})
		heard = &""


func listen() -> void:
	if not _field.is_heartgold():
		return
	var plate: PackedByteArray = _plate()
	if plate.is_empty():
		_hush()
		return
	var row: Array = SOUNDS[plate[0]]
	if OVER.has(row[0]) and _field.state.flag(OVER[row[0]].x) and OVER[row[0]].y in [0, _field.map]:
		return
	if heard != row[0]:
		_field.put({"kind": "sound", "id": row[0], "with_song": row[1], "for_ever": true})
		heard = row[0]
	if plate[1] < SONG_VOLUMES.size():
		_field.put({"kind": "move_volume", "volume": SONG_VOLUMES[plate[1]], "frames": SONG_FRAMES})
		_field.put({"kind": "move_volume", "id": heard, "volume": row[2 + plate[1]], "frames": FRAMES})


func _hush() -> void:
	if heard != &"":
		_field.put({"kind": "stop_sound", "id": heard, "frames": END})
		_field.put({"kind": "move_volume", "volume": Gen4Audio.VOLUME_MAX, "frames": SONG_FRAMES})
		heard = &""


func _plate() -> PackedByteArray: ## The last that covers the player's square, for they lie on top of each other.
	var tile: Vector3i = _field.player.body.tile
	var land: Gen4Land = _field.ground.land(tile.x >> 5, tile.z >> 5)
	var out := PackedByteArray()
	if land == null:
		return out
	for at: int in range(0, land.sounds.size() - SIZE + 1, SIZE):
		var row: PackedByteArray = land.sounds.slice(at, at + SIZE)
		if (tile.x & 31) >= row[4] and (tile.z & 31) >= row[5] and (tile.x & 31) <= row[6] and (tile.z & 31) <= row[7] and row[0] < SOUNDS.size():
			out = row
	return out
