class_name Gen5FieldMusic
extends RefCounted
## Which song the field plays: the zone's, the one of whatever the player rides, or one that the story puts in its place.

const RIDES: Dictionary[Gen5FieldPlayer.Form, StringName] = {
	Gen5FieldPlayer.Form.BIKE: &"SEQ_BGM_BICYCLE", Gen5FieldPlayer.Form.SURF: &"SEQ_BGM_NAMINORI", Gen5FieldPlayer.Form.DIVE: &"SEQ_BGM_DIVING",
}
const STORIES: Array[Array] = [ ## Of the sequels: a flag, a zone, and what is heard there while it is on.
	[0x97D, 0x3F, &"SEQ_BGM_ERECTRIC_GYM_02"], [0x97E, 0x1B3, &"SEQ_BGM_E_TSURETEKE2"], [0x9F1, 0x1EA, &"SEQ_BGM_JAPARADE"],
	[0x9F2, 0x78, &"SEQ_BGM_E_C08_ICE"], [0x9F9, 0x78, &"SEQ_BGM_SILENCE_FIELD"], [0x9F9, 0x7B, &"SEQ_BGM_SILENCE_FIELD"],
]
const CHANGE: int = 60
const MOUNT: int = 30

var playing: Variant = null ## A number or a name.
var _field: Gen5Field
var _form: Gen5FieldPlayer.Form = Gen5FieldPlayer.Form.WALK


func _init(field: Gen5Field) -> void:
	_field = field


func of_zone(zone: int) -> Variant: ## What one hears there on foot.
	for row: Array in STORIES if _field.family == Gen5Layout.SECOND else []:
		if row[1] == zone and _field.state.flag(row[0]):
			return row[2]
	return _field.song_of(_field.header_of(zone))


func wanted(zone: int) -> Variant:
	var form: Gen5FieldPlayer.Form = _field.player.form()
	return RIDES[form] if RIDES.has(form) and _field.header_of(zone).ride_music else of_zone(zone)


func change_to(zone: int, frames: int = CHANGE) -> void: ## The song goes over into that zone's, if it is another.
	_play(wanted(zone), frames, CHANGE if _field.player.form() == Gen5FieldPlayer.Form.BIKE else 0)


func step() -> void: ## The player may have got on something, or off.
	if _form != _field.player.form():
		_form = _field.player.form()
		_play(wanted(_field.zone), MOUNT, MOUNT)


func again() -> void: ## After something else was heard.
	playing = null
	_play(wanted(_field.zone), 0, 0)


func _play(song: Variant, out: int, back: int) -> void:
	if typeof(song) == typeof(playing) and song == playing:
		return
	playing = song
	_field.put({"kind": "music", "id": song, "out": out, "in": back})
