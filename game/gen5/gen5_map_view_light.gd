class_name Gen5MapViewLight
extends Gen4MapViewLight
## The light of the field (`weather_light.c`): rows that end at an hour of the season, four lights each, the colour of
## the fog and of what lies behind everything. One goes over into the next in two seconds; the weather puts others in
## their place, and lightning turns all of it to one colour for a moment.

const ROW: int = 0x34
const LIGHTS: int = 4
const BLEND: int = 60
const FOG: int = 4 ## Of the colours, after the materials' four, which no model of the field asks for.
const BEHIND: int = 5
const NO_RETURN: int = 0xFFFF

var changed: bool = false ## In the last step.
var _files: Gen4Files
var _hours := PackedByteArray() ## Of the season, by part of the day.
var _rows: Array[Dictionary] = [] ## `{until, ways, colours, others}`, lights that are off have neither way nor colour.
var _now: Dictionary = {}
var _from: Dictionary = {}
var _to: Dictionary = {}
var _frames: int = 0
var _went: int = 0
var _back: int = NO_RETURN ## Frames that it takes from lightning to the light of the hour.
var _own: int = 0
var _pace: int = BLEND ## Steps that the next light takes to come.


static func of(files: Gen4Files, which: int, season: int, archive: StringName = &"lights_field") -> Gen5MapViewLight:
	var out := Gen5MapViewLight.new()
	out._files = files
	out._own = which
	out._hours = Gen5Tables.of(files, &"season_hours").slice(season * Gen5FieldClock.PARTS)
	out._load(archive, which)
	return out


func _load(archive: StringName, which: int) -> void:
	number = which
	_rows.clear()
	_active = -1
	var bytes: PackedByteArray = _files.member(archive, which)
	for at: int in range(0, bytes.size() - ROW + 1, ROW):
		var row: Dictionary = {"until": _hours[bytes.decode_u16(at)] * 3600 + bytes.decode_s16(at + 2) * 60}
		var ways := PackedVector3Array()
		var colours := PackedVector3Array()
		for light: int in LIGHTS:
			var on: bool = bytes[at + 4 + light] != 0
			var way := Vector3(bytes.decode_s16(at + 16 + light * 6), bytes.decode_s16(at + 18 + light * 6), bytes.decode_s16(at + 20 + light * 6))
			ways.append(way.normalized() if on else Vector3.ZERO)
			colours.append(_five(bytes.decode_u16(at + 8 + light * 2)) if on else Vector3.ZERO)
		var others := PackedVector3Array()
		for colour: int in BEHIND + 1:
			others.append(_five(bytes.decode_u16(at + 40 + colour * 2)))
		_rows.append(row.merged({"ways": ways, "colours": colours, "others": others}))


static func _five(colour: int) -> Vector3:
	return Vector3(colour & 31, colour >> 5 & 31, colour >> 10 & 31)


func template_at(seconds: int) -> int:
	for index: int in _rows.size():
		if _rows[index].until > seconds and (index == 0 or _rows[index - 1].until <= seconds):
			return index
	return 0


func colours_at(seconds: int) -> Array[Vector3]: ## The lights' alone.
	var out: Array[Vector3] = []
	if not _rows.is_empty():
		out.assign(Array(_rows[template_at(seconds)]["colours"]))
	return out


func apply(atlases: Array[NdsModelAtlas], seconds: int, again: bool = false) -> void:
	changed = again
	var at: int = template_at(seconds)
	if _rows.is_empty():
		return
	if at != _active and _back == NO_RETURN:
		if _active < 0 and _now.is_empty():
			_now = _rows[at]
			changed = true
		else:
			_go(_rows[at], _pace)
			_pace = BLEND
		_active = at
	_blend(at)
	if not changed:
		return
	for atlas: NdsModelAtlas in atlases:
		light(atlas)


func _go(to: Dictionary, frames: int) -> void:
	_from = _now
	_to = to
	_frames = maxi(frames, 1)
	_went = 0


func _blend(at: int) -> void:
	if _went >= _frames:
		return
	_went += 1
	changed = true
	_now = _to if _went == _frames else {
		"ways": _between(&"ways", true), "colours": _between(&"colours", false), "others": _between(&"others", false)}
	if _went == _frames and _back != NO_RETURN:
		_go(_rows[at], _back)
		_back = NO_RETURN


func _between(part: StringName, turned: bool) -> PackedVector3Array:
	var out := PackedVector3Array()
	var weight: float = float(_went) / _frames
	for index: int in (_from[part] as PackedVector3Array).size():
		var from: Vector3 = _from[part][index]
		var to: Vector3 = _to[part][index]
		if not turned:
			out.append((from + (to - from) * weight).floor())
		else:
			out.append(to if from.is_zero_approx() or to.is_zero_approx() else from.slerp(to, weight))
	return out


func light(atlas: NdsModelAtlas) -> void:
	if _now.is_empty():
		return
	var ways := PackedVector3Array()
	for way: Vector3 in _now.ways:
		ways.append(Vector3(_sent(way.x), _sent(way.y), _sent(way.z)))
	atlas.set_parameter(&"light_ways", ways)
	atlas.set_parameter(&"light_colours", _now.colours)


static func _sent(part: float) -> float: ## `LIGHT_VECTOR` has no room for 1, which turns round: the lights of windows count on it.
	return part if part < 1.0 else -1.0


func fog_colour() -> Color:
	return _colour(FOG)


func behind() -> Color:
	return _colour(BEHIND)


func _colour(which: int) -> Color:
	var five: Vector3 = _now.others[which] / 31.0 if not _now.is_empty() else Vector3.ZERO
	return Color(five.x, five.y, five.z)


func become(which: int, frames: int = BLEND) -> void: ## A weather's own lights, or the area's again below 0.
	_pace = frames
	_load(&"lights_battle" if which >= 0 else &"lights_field", which if which >= 0 else _own)


func strike(colour: int, frames: int, back: int = NO_RETURN) -> void: ## `FieldLight_StartFlash`: all of it to one colour, and back unless told otherwise.
	var all := PackedVector3Array()
	all.resize(BEHIND + 1)
	all.fill(_five(colour))
	_go({"ways": _now.ways, "colours": all.slice(0, LIGHTS), "others": all}, frames)
	_back = back


func is_struck() -> bool: ## Whether lightning still shows.
	return _went < _frames or _back != NO_RETURN


func step_shadow(_seconds: int, _at_once: bool = false) -> bool: ## Shadows look the same at any hour.
	return false
