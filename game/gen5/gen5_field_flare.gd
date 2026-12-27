class_name Gen5FieldFlare
extends RefCounted
## The sun, or the moon, in one's eyes on the way out into the open in Black 2 and White 2 (`field_goout_effect.c`).

const TABLE: StringName = &"field_goout_effect_data"
const MODELS: StringName = &"field_goout_effect"
const ROW: int = 28 ## Both zones, then which flares by season and part of the day.
const PARTS: Array[int] = [0, 0, 1, 2, 2]
const ANY: int = 9 ## One of the first four.
const FLARES: Array[int] = [32, 37, 12, 27, 47, 42, 17, 22] ## The first of five files: two movements, the model, two more movements.
const MIXED: int = 4
const MODEL: int = 2
const MOVEMENTS: Array[int] = [0, 1, 3, 4]
const AWAY: float = 60.0

var thing: Gen5Thing = null
var asked: bool = false ## By a script, for the next place.
var _field: Gen5Field


func _init(field: Gen5Field) -> void:
	_field = field


func choose(from: int) -> void: ## `FieldLensFlare_DecideForZoneTransit`
	var which: int = _flare(from) if _field.files.has(TABLE) else -1
	thing = null
	if which >= 0:
		var files: Array = range(MOVEMENTS.size() + 1).map(func(index: int) -> Array: return [MODELS, FLARES[which] + index])
		thing = Gen5Thing.from(_field.files, {"files": files}, [MODEL, 0, MODEL, MOVEMENTS.map(func(file: int) -> Array: return [file, 0])])
		thing.shown = asked
		thing.rest()
		_hang()
	asked = false


func _flare(from: int) -> int:
	var weather: int = Gen5ZoneWeather.of(_field, _field.zone)
	var clear: bool = weather == Gen5ZoneWeather.SUNNY or weather == Gen5ZoneWeather.NONE
	if not clear or not _field.header.fly or not Gen5ZoneWeather.fog(_field.files, _field.zone).is_empty():
		return -1
	var rows: PackedByteArray = _field.files.unpacked(TABLE)
	for at: int in range(0, rows.size() - ROW + 1, ROW):
		if rows.decode_u16(at) == _field.zone and rows.decode_u16(at + 2) == from:
			var kind: int = rows.decode_u16(at + 4 + (_field.season() * 3 + PARTS[_field.clock.part()]) * 2)
			return _field.below(MIXED) if kind == ANY else kind - 1
	return -1


func show() -> void:
	if thing != null:
		thing.shown = true


func go() -> void: ## As the screen comes back.
	if thing != null:
		thing.play_all()


func drop() -> void:
	thing = null


func step() -> void:
	if thing == null:
		return
	thing.step()
	_hang()
	if thing.motions.all(func(motion: Gen5Thing.Motion) -> bool: return motion.ended):
		thing = null


func _hang() -> void:
	thing.at = _field.camera.eye + (_field.camera.aim - _field.camera.eye).normalized() * AWAY
