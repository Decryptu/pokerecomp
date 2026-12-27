class_name Gen5MapViewStorm
extends Gen4MapViewStorm
## One weather of Unova from its first drop to its last, made of the parts that its rows name. Clear weather is one too:
## the fog that some places have of their own.

## `[start, steady, end, at once]` as [Gen4MapViewShower] takes them, by what falls.
const SHOWERS: Dictionary[int, Array] = {
	Gen5MapViewDrops.Kind.RAIN: [[1, 8, 2, 0, -4, 2, 1], [2, 0, 2, 0, -4, 2, 1], [0, 8, 4, -1], [20, 10, 1]],
	Gen5MapViewDrops.Kind.STORM: [[1, 15, 2, 0, -3, 1, 1], [2, 0, 2, 0, -3, 1, 1], [0, 15, 3, -1], [20, 5, 1]],
	Gen5MapViewDrops.Kind.GUSTS: [[1, 4, 1, 1, -4, 1, 1], [1, 1, 1, 1, -4, 1, 1], [0, 4, 4, -1], [20, 5, 1]],
	Gen5MapViewDrops.Kind.FLAKES: [[1, 18, 1, 16, -3, 1, 0], [1, 16, 1, 16, -3, 1, 0], [0, 18, 3, -1], [20, 1, 18]],
	Gen5MapViewDrops.Kind.BLIZZARD: [[1, 6, 1, 2, -2, 2, 1], [1, 2, 1, 2, -2, 2, 1], [0, 3, 1, -1], [20, 2, 2]],
	Gen5MapViewDrops.Kind.FLUTTER: [[0, 8, 1, 1, -4, 2, 1], [1, 1, 1, 1, -4, 2, 1], [0, 8, 4, -1], [20, 10, 1]],
	Gen5MapViewDrops.Kind.GLITTER: [[2, 16, 20, 2, -2, 4, 2], [20, 2, 20, 2, -2, 4, 2], [0, 16, 2, -2], [20, 10, 1]],
	Gen5MapViewDrops.Kind.SAND: [[1, 15, 1, 2, -2, 4, 1], [1, 2, 1, 2, -2, 4, 1], [0, 15, 2, -1], [24, 2, 2]],
}
const FALLING: Dictionary[int, Gen5MapViewDrops.Kind] = {
	Gen5ZoneWeather.FLAKES: Gen5MapViewDrops.Kind.FLAKES, Gen5ZoneWeather.RAIN: Gen5MapViewDrops.Kind.RAIN,
	Gen5ZoneWeather.SANDSTORM: Gen5MapViewDrops.Kind.SAND, Gen5ZoneWeather.OTHER_SANDSTORM: Gen5MapViewDrops.Kind.SAND,
	Gen5ZoneWeather.BLIZZARD: Gen5MapViewDrops.Kind.BLIZZARD, Gen5ZoneWeather.FLUTTER: Gen5MapViewDrops.Kind.FLUTTER,
	Gen5ZoneWeather.THUNDERSTORM: Gen5MapViewDrops.Kind.STORM, Gen5ZoneWeather.GUSTY_RAIN: Gen5MapViewDrops.Kind.GUSTS,
	Gen5ZoneWeather.DIAMOND_DUST: Gen5MapViewDrops.Kind.GLITTER,
}
## Slope, offset, the offset where it is not seen, then the timing of [Gen5MapViewHaze].
const HAZES: Dictionary[int, Array] = {
	Gen5ZoneWeather.FLAKES: [8, 0x7F5F, 0x7FDF, [90, 8, 90, 16]], Gen5ZoneWeather.RAIN: [8, 0x7F5F, 0x7FDF, [90, 1, 50, 1]],
	Gen5ZoneWeather.SANDSTORM: [8, 0x7F5E, 0x7FDF, [90, 1, 90, 31]], Gen5ZoneWeather.OTHER_SANDSTORM: [8, 0x7F5E, 0x7FDF, [90, 1, 90, 31]],
	Gen5ZoneWeather.BLIZZARD: [4, 0x7B18, 0x7FFF, [90, 8, 60, 10]], Gen5ZoneWeather.FLUTTER: [9, 0x7F80, 0x7FDF, [60, 1, 60, 1]],
	Gen5ZoneWeather.THUNDERSTORM: [9, 0x7F80, 0x7FDF, [80, FIRST_STRIKE, 50, 1]], Gen5ZoneWeather.GUSTY_RAIN: [9, 0x7F80, 0x7FDF, [10, 99, 50, 1]],
	Gen5ZoneWeather.DIAMOND_DUST: [8, 0x7F57, 0x7FFF, [90, 1, 120, 100]], Gen5ZoneWeather.HAZE: [9, 0x7F78, 0x7FDF, [90, 1, 60, 1]],
}
const TINT: Array = [8, 0x7F5F, 0x7FDF, [90, 1, 60, 1]] ## Of the Entralink,
const TINTS: Dictionary[int, Vector2i] = {10: Vector2i(1, 0), 24: Vector2i(4, 0x0A08), 26: Vector2i(8, 0x7F6F)} ## but for some of the cameras.
const ZONE_FOG: Array[int] = [160, 1, 80, 1]
const FIRST_STRIKE: int = 175 ## Steps until the one before a storm is over.
## Of `lights_battle`, by weather from the first after clear weather.
const LIGHTS: Array[int] = [8, 7, 9, 8, 8, 6, 0, 8, 1, 4, 2, 9, 5, 3]
const HUMS: Dictionary[int, StringName] = {
	Gen5ZoneWeather.RAIN: &"SEQ_SE_FLD_32", Gen5ZoneWeather.THUNDERSTORM: &"SEQ_SE_FLD_31", Gen5ZoneWeather.SANDSTORM: &"SEQ_SE_FLD_84",
	Gen5ZoneWeather.OTHER_SANDSTORM: &"SEQ_SE_FLD_84", Gen5ZoneWeather.BLIZZARD: &"SEQ_SE_FLD_84", Gen5ZoneWeather.FLUTTER: &"SEQ_SE_FLD_85",
}
const ONLY_COMING: Array[int] = [Gen5ZoneWeather.SANDSTORM, Gen5ZoneWeather.OTHER_SANDSTORM, Gen5ZoneWeather.BLIZZARD, Gen5ZoneWeather.FLUTTER] ## Silent where they are there already.

var place: Dictionary = {} ## The fog of the place, for clear weather.
var _hum: StringName = &"" ## Heard now.


func _build(view: Gen4MapView, screen: Gen4Surface) -> void:
	var haze: Gen5MapViewHaze = _haze(view as Gen5MapView)
	if haze != null:
		_parts.append(haze)
	match kind:
		Gen5ZoneWeather.OTHER_SANDSTORM:
			_parts.append(Gen5MapViewVeil.new(view, 43, Gen5MapViewVeil.Drift.SAND))
		Gen5ZoneWeather.BLIZZARD:
			_parts.append(Gen5MapViewVeil.new(view, 42, Gen5MapViewVeil.Drift.SNOW))
		Gen5ZoneWeather.THUNDERSTORM:
			_parts.append(Gen5MapViewLightning.new(view, sounds))
			_parts.append(Gen5MapViewVeil.new(view, 41, Gen5MapViewVeil.Drift.RAIN, FIRST_STRIKE + 48))
	if not FALLING.has(kind):
		return
	var drops := Gen5MapViewDrops.new(view.files, FALLING[kind])
	if kind == Gen5ZoneWeather.GUSTY_RAIN:
		var near := Gen5MapViewVeil.new(view, 40, Gen5MapViewVeil.Drift.GUSTS)
		var far := Gen5MapViewVeil.new(view, 39, Gen5MapViewVeil.Drift.GUSTS)
		drops.gusts = Gen5MapViewGusts.new(self, haze, near, far)
		_parts.append_array([near, far, drops.gusts])
	var shower := Gen4MapViewShower.new(view, screen, drops, _curves(SHOWERS[FALLING[kind]]))
	shower.wait = {Gen5ZoneWeather.THUNDERSTORM: FIRST_STRIKE, Gen5ZoneWeather.GUSTY_RAIN: Gen5MapViewGusts.START_AT}.get(kind, 0)
	_parts.append(shower)


func _haze(view: Gen5MapView) -> Gen5MapViewHaze:
	if kind == Gen5ZoneWeather.SUNNY:
		place = Gen5ZoneWeather.fog(view.files, view.field().zone)
		return Gen5MapViewHaze.new(view, Vector2i(place.slope, place.offset), 0x7FFF, PackedInt32Array(ZONE_FOG)) if not place.is_empty() else null
	if kind > LIGHTS.size():
		return null
	var row: Array = HAZES.get(kind, TINT)
	var to: Vector2i = TINTS.get(view.field().camera.setup, Vector2i(row[0], row[1])) if not HAZES.has(kind) else Vector2i(row[0], row[1])
	var early: bool = kind in [Gen5ZoneWeather.THUNDERSTORM, Gen5ZoneWeather.GUSTY_RAIN]
	return Gen5MapViewHaze.new(view, to, row[2], PackedInt32Array(row[3]), LIGHTS[kind - 1], 1 if early else -1)


func begin(fogged: bool) -> void:
	super(fogged)
	_noise = HUMS.get(kind, &"")
	_hush = FIRST_STRIKE + 48 if kind == Gen5ZoneWeather.THUNDERSTORM else 1


func full() -> void:
	super()
	if kind not in ONLY_COMING and HUMS.has(kind):
		hum(HUMS[kind])
	elif kind == Gen5ZoneWeather.GUSTY_RAIN:
		hum(Gen5MapViewGusts.SOUND_RAIN)


func step() -> void:
	if _noise != &"":
		_hush -= 1
		if _hush <= 0:
			hum(_noise)
			_noise = &""
	super()


func hum(id: StringName) -> void: ## One at a time.
	_quiet()
	_hum = id
	sounds.append({"kind": "ambience", "id": id})


func _quiet() -> void:
	if _hum != &"":
		sounds.append({"kind": "stop_ambience", "id": _hum})
	_hum = &""
	_noise = &""
