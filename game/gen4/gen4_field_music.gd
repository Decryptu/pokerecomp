class_name Gen4FieldMusic
extends RefCounted
## Which song a map plays (`field_bgm.c`), as rows for [Gen4Audio]. Songs are numbers or the cartridge's names.

const NONE: int = 0 ## `SEQ_NONE`
const FADE_OUT: int = 40
const CYCLING_ROAD: int = 350 ## Route 206, and its gates.
const CYCLING_GATES: Array[int] = [80, 351]
## Maps whose song a flag changes: `[flag, by day, by night]` (`SystemFlag_GetAltMusicForHeader`).
const OVERRIDES: Dictionary[int, Array] = {
	314: [0x984, &"SEQ_D_LAKE"], 316: [0x984, &"SEQ_D_RYAYHY"], 312: [0x98E, &"SEQ_D_LAKE"], 318: [0x98F, &"SEQ_D_LAKE"], 251: [0x995, &"SEQ_D_SAFARI"],
	422: [0x993, &"SEQ_OPENING2"], 201: [0x988, &"SEQ_ROAD_C_D", &"SEQ_ROAD_C_N"], 256: [0x989, &"SEQ_TOWN03_D", &"SEQ_TOWN03_N"],
	399: [0x98A, &"SEQ_TOWN03_D", &"SEQ_TOWN03_N"], 185: [0x98B, &"SEQ_SILENCE_FIELD"],
}
const HEADQUARTERS: Array[int] = [305, 306, 307, 308, 309, 310, 494, 497]
const HEADQUARTERS_FLAGS: Array[int] = [0x985, 0x986]
const ETERNA_BUILDING: Array[int] = [72, 73, 74, 75]
const ETERNA_BUILDING_FLAG: int = 0x987
const QUIET_SURF: Array[int] = [573, 574, 575, 576, 577, 579, 580, 581, 582, 583] ## The Distortion World.

var playing: Variant = NONE: ## A song of the field's own, which the radio's ends for.
	set(id):
		playing = id
		on_air = false
		for key: String in ["radio", "radio_song"]:
			_memory.erase(key)
var on_air: bool = false ## The radio is heard, left on as the Pokégear was put away.
var special: Variant = NONE ## A script's own (`FieldBGM_SetOverride`).
var night: Callable ## Answers whether it is night.
var radar: bool = false ## A chain is on.
var _fades: int = 0
var _put: Callable
var _state: Gen4State
var _memory: Dictionary ## The field's, where wild Pokémon and scripts ask about the radio.
var _family: StringName
var _eyes := PackedByteArray()
var _changes := PackedByteArray()
var _archive: NdsSoundArchive


func _init(files: Gen4Files, state: Gen4State, family: StringName, put: Callable) -> void:
	_state = state
	_memory = state.extra.get_or_add("field", {})
	_family = family
	_put = put
	_archive = NdsSoundArchive.new(files.member)
	_eyes = files.member(&"table/eye_music")
	_changes = files.member(&"table/music_overrides") if family == &"heartgold" else PackedByteArray()


func step() -> void:
	_fades = maxi(_fades - 1, 0)


func fading() -> bool: ## `Sound_IsFadeActive`
	return _fades > 0


func of_map(number: int, header: Dictionary, player: Vector2i, came_from: int) -> Variant: ## `FieldBGM_GetForMapHeader`
	var dark: bool = night.call()
	var own: Variant = header.night_music if dark else header.day_music
	if _family == &"heartgold":
		for at: int in range(0, _changes.size() - 5, 6):
			if _changes.decode_u16(at) == number and _state.flag(_changes.decode_u16(at + 2)):
				return _changes.decode_u16(at + 4)
		return own
	if number == CYCLING_ROAD and came_from in CYCLING_GATES and player.x >= 299 and player.x <= 306 and player.y in [576, 681]:
		return &"SEQ_BICYCLE"
	return _changed(number, dark, own)


func _changed(number: int, dark: bool, own: Variant) -> Variant:
	if number in HEADQUARTERS:
		if number == HEADQUARTERS[0] and _state.flag(HEADQUARTERS_FLAGS[1]):
			return &"SEQ_D_AGITO"
		if _state.flag(HEADQUARTERS_FLAGS[0]):
			return &"SEQ_CITY07_N" if dark else &"SEQ_CITY07_D"
	if number in ETERNA_BUILDING and _state.flag(ETERNA_BUILDING_FLAG):
		return &"SEQ_CITY04_N" if dark else &"SEQ_CITY04_D"
	var row: Array = OVERRIDES.get(number, [])
	if row.is_empty() or not _state.flag(row[0]):
		return own
	return row[-1] if dark else row[1]


## What is really heard there: surfing and the radar have songs of their own, and scripts may set another.
func ride_bicycle(on: bool) -> void: ## Its song, or the map's again.
	special = NONE if not on else &"SEQ_GS_BICYCLE" if _family == &"heartgold" else &"SEQ_BICYCLE"


func effective(number: int, own: Variant, ride: int) -> Variant: ## `FieldBGM_GetEffective`
	if ride == Gen4FieldPlayer.Ride.SURF:
		if _family == &"heartgold" and not _state.flag(Gen4FieldFlags.NO_SURF_SONG):
			return &"SEQ_GS_NAMINORI"
		if _family != &"heartgold" and number not in QUIET_SURF:
			return &"SEQ_NAMINORI"
	if radar and _family != &"heartgold":
		return &"SEQ_KUSAGASA"
	return own if special is int and special == NONE else special


func leave_for(id: Variant, frames: int = FADE_OUT) -> void: ## `FieldBGM_TryFadeIn`: hushes the song unless the next map has the same.
	if not same(id, playing):
		_put.call({"kind": "fade_out_music", "frames": frames})
		_fades = frames


func resume(id: Variant, own: Variant) -> bool: ## `FieldBGM_PlayEffectiveForMapHeader`: what a page left alone goes on, the radio's song too; whether it begins again.
	if not on_air and same(playing, NONE):
		return play(id, own)
	_put.call({"kind": "field_music", "id": own})
	_put.call({"kind": "scene", "scene": Gen4AudioEngine.Scene.FIELD, "id": id})
	return false


func play(id: Variant, own: Variant) -> bool: ## `FieldBGM_PlayForMapHeader`; whether it is another than before.
	var other: bool = not same(id, playing)
	_put.call({"kind": "field_music", "id": own})
	if not fading(): # The field is entered anew, or the scene would keep the song of the map before.
		_put.call({"kind": "scene", "scene": Gen4AudioEngine.Scene.NONE})
	_put.call({"kind": "scene", "scene": Gen4AudioEngine.Scene.FIELD, "id": id})
	playing = id
	return other


func turn_to(id: Variant, frames: int, on_bike: bool) -> void: ## `FieldBGM_TryFadeOut`
	if same(id, playing):
		return
	_put.call({"kind": "fade_to_music", "id": id, "frames": frames, "fade_in": 30 if on_bike else 0})
	playing = id


func tune_in(id: StringName) -> void: ## `SndRadio_StartSeq`: a song of the radio's, which the next change of map or song ends.
	playing = NONE
	on_air = true
	var song: int = Gen4HeartGoldRadioRules.SONGS.get(id, Gen4HeartGoldRadioRules.Song.NONE)
	_memory["radio_song"] = song
	_memory["radio"] = Gen4HeartGoldRadioRules.HELP.get(song, "")


func number_of(id: Variant) -> int:
	return _archive.id_of(id) if id is String or id is StringName else int(id)


func same(one: Variant, other: Variant) -> bool:
	return typeof(one) == typeof(other) and one == other or number_of(one) == number_of(other)


func eyes(trainer_class: int, region: int = 0) -> Variant: ## `FieldBGM_GetEyesMeetForTrainer`; HeartGold's region 1 is Kanto.
	var size: int = 6 if _family == &"heartgold" else 4
	for at: int in range(0, _eyes.size() - size + 1, size):
		if _eyes.decode_u16(at) == trainer_class:
			return _eyes.decode_u16(at + 2 + (region * 2 if size == 6 else 0))
	return &"SEQ_GS_EYE_J_SHOUNEN" if size == 6 else &"SEQ_EYE_KID"
