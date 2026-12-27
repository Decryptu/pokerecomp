class_name Gen5FieldMusic
extends RefCounted
## Which song the field plays: the zone's, the one of whatever the player rides, or one that the story puts in its place.

const RIDES: Dictionary[Gen5FieldPlayer.Form, StringName] = {
	Gen5FieldPlayer.Form.BIKE: &"SEQ_BGM_BICYCLE", Gen5FieldPlayer.Form.SURF: &"SEQ_BGM_NAMINORI", Gen5FieldPlayer.Form.DIVE: &"SEQ_BGM_DIVING",
}
const STORIES: Array[Array] = [ ## Of the sequels: a flag, a zone, and what is heard there while it is on.
	[0x97D, 0x3F, &"SEQ_BGM_ERECTRIC_GYM_02"], [0x97E, 0x1B3, &"SEQ_BGM_E_TSURETEKE2"], [0x9F1, 0x1EA, &"SEQ_BGM_JAPARADE"],
	[0x9F2, 0x78, &"SEQ_BGM_E_C08_ICE"], [0x9F9, 0x78, &"SEQ_BGM_SILENCE_FIELD"], [0x9F9, 0x7B, &"SEQ_BGM_SILENCE_FIELD"],
	[0x9FA, 0x22D, &"SEQ_BGM_E_PLASMA"], [0x9FB, 0x25C, &"SEQ_BGM_EV_GIANTHOLE_02"], [0x9FC, 0x25C, &"SEQ_BGM_EV_GIANTHOLE_01"],
	[0x9FE, 0x1BE, &"SEQ_BGM_E_PLASMA"], [0x9FF, 0x76, &"SEQ_BGM_R_F"], [0xA00, 0x228, &"SEQ_BGM_SILENCE_FIELD"],
	[0x9F2, 0x7B, &"SEQ_BGM_E_C08_ICE"], [0x9F2, 0x7C, &"SEQ_BGM_E_C08_ICE"],
]
const MISSION: StringName = &"SEQ_BGM_FES"
const NO_MISSION: Array[int] = [0x1C7, 0x1F6, 0xEA, 0x25C, 0xD5, 0x3F] ## Zones that keep their own song during one,
const NO_MISSION_UNDER: Array[int] = [0x108, 0x228] ## and all that belongs to these.
const MEMORIES: Array[int] = [597, 598, 599, 600, 601, 603, 606, 607] ## The sequels' places as they were two years before.
const CHANGE: int = 60
const MOUNT: int = 30

var playing: Variant = null ## A number or a name.
var mission: bool = false ## A Funfest mission is on.
var _told: Dictionary = {}
var _field: Gen5Field
var _form: Gen5FieldPlayer.Form = Gen5FieldPlayer.Form.WALK


func _init(field: Gen5Field) -> void:
	_field = field


func of_zone(zone: int) -> Variant: ## What one hears there on foot.
	var other: StringName = _story(zone)
	return other if other != &"" else _field.song_of(_field.header_of(zone))


func _story(zone: int) -> StringName: ## `GetZoneBGMOverrideID`, empty for none.
	for row: Array in STORIES if _field.family == Gen5Layout.SECOND else []:
		if row[1] == zone and _field.state.flag(row[0]):
			return row[2]
	return MISSION if mission and zone not in NO_MISSION and zone not in MEMORIES and _field.header_of(zone).parent not in NO_MISSION_UNDER else &""


func wanted(zone: int) -> Variant:
	var form: Gen5FieldPlayer.Form = _field.player.form()
	var rides: bool = RIDES.has(form) and _field.header_of(zone).ride_music and _story(zone) == &""
	return RIDES[form] if rides else of_zone(zone)


func begin(zone: int) -> void: ## The field opens there.
	_play(wanted(zone), 0, 0)


func change_to(zone: int, frames: int = CHANGE) -> void: ## The song goes over into that zone's own, if it is another.
	_play(of_zone(zone), frames, CHANGE if _field.player.form() == Gen5FieldPlayer.Form.BIKE else 0)


func step() -> void: ## The player may have got on something, or off; and what one hears hangs on where they are.
	if _form != _field.player.form():
		_form = _field.player.form()
		_play(wanted(_field.zone), MOUNT, 0)
	_tell_place()


func _tell_place() -> void:
	var at: Vector3 = Vector3(_field.player.body.position) / Gen5Rails.FX
	var row: Dictionary = {"kind": "listener", "zone": _field.zone, "season": _field.season(), "at": at, "ear": _field.camera.eye, "toward": _field.camera.aim}
	if row != _told:
		_told = row
		_field.put(row)


func again() -> void: ## After something else was heard.
	playing = null
	_play(wanted(_field.zone), 0, 0)


func _play(song: Variant, out: int, back: int) -> void:
	if typeof(song) == typeof(playing) and song == playing:
		return
	playing = song
	_field.put({"kind": "music", "id": song, "out": out, "in": back})
