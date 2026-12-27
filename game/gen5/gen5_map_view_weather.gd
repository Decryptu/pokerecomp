class_name Gen5MapViewWeather
extends Gen4MapViewWeather
## The weather over the field of Unova (`weather.c`): one after another, but for the snows, which go over into each other.

const FALLEN_SNOW: Array[int] = [Gen5ZoneWeather.FLAKES, Gen5ZoneWeather.BLIZZARD, Gen5ZoneWeather.FLUTTER]


func _kind_of(number: int) -> int:
	return number if number <= Gen5MapViewStorm.LIGHTS.size() else 0


func _made(kind: int) -> Gen4MapViewStorm:
	return Gen5MapViewStorm.new(_view, _screen, kind)


func _is_other(kind_now: int) -> bool: ## The fog of the next place.
	return kind_now == 0 and _now != null and (_now as Gen5MapViewStorm).place != Gen5ZoneWeather.fog(_view.files, (_view as Gen5MapView).field().zone)


func _mixes(from: int, to: int) -> bool:
	return from in FALLEN_SNOW and to in FALLEN_SNOW


func _lift_fog() -> void: ## Its parts did.
	pass
