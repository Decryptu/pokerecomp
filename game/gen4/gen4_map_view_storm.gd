class_name Gen4MapViewStorm
extends RefCounted

## One weather from its first drop to its last (`UnkStruct_ov5_021DB4B8`), made of the parts its row names. The numbers are Platinum's; Diamond and
## Pearl have the first 23 of them, HeartGold fourteen of its own that [constant HEARTGOLD] translates.

enum Phase { RISING, HOLDING, SINKING, OVER }

const RAIN: int = 2
const SNOW: int = 5
const HEAVY_SNOW: int = 6
const LAMP: int = 31
const LAMP_LIT: int = 32
const HEARTGOLD: Array[int] = [0, RAIN, RAIN, RAIN, HEAVY_SNOW, HEAVY_SNOW, HEAVY_SNOW, 0, 11, 14, 14, LAMP, LAMP_LIT, 30]
const HEARTGOLD_SNOW: int = 0x726F ## The offset of its fog.
const HEARTGOLD_HUSH: int = 30 ## Steps before its rain is heard.
## `[kind, line of the archive's lists, blows harder at times, start, steady, end, at once]`, the last four as [Gen4MapViewShower] takes them.
const FALLS: Dictionary[int, Array] = {
	2: [Gen4MapViewDrops.Kind.RAIN, 0, false, [1, 8, 4, 0, -1, 1, 1], [4, 0, 4, 0, -1, 1, 1], [0, 8, 1, -1], [20, 10, 1]],
	3: [Gen4MapViewDrops.Kind.POUR, 5, false, [1, 15, 10, 0, -3, 2, 1], [10, 0, 10, 0, -3, 2, 1], [0, 15, 3, -3], [20, 5, 1]],
	4: [Gen4MapViewDrops.Kind.POUR, 5, false, [1, 15, 10, 0, -3, 2, 1], [10, 0, 10, 0, -3, 2, 1], [0, 15, 3, -3], [20, 5, 1]],
	5: [Gen4MapViewDrops.Kind.FLAKES, 3, false, [1, 24, 1, 14, -5, 1, 0], [1, 14, 1, 14, -5, 1, 0], [0, 24, 5, -1], [20, 2, 24]],
	6: [Gen4MapViewDrops.Kind.SNOW, 1, false, [1, 30, 6, 3, -5, 2, 1], [6, 3, 6, 3, -5, 2, 1], [0, 30, 5, -3], [20, 2, 3]],
	7: [Gen4MapViewDrops.Kind.BLIZZARD, 9, true, [1, 30, 10, 1, -4, 2, 3], [10, 1, 10, 1, -4, 2, 3], [0, 12, 4, -4], [20, 2, 2]],
	9: [Gen4MapViewDrops.Kind.ASH, 6, false, [1, 12, 1, 6, -1, 4, 0], [1, 6, 1, 6, -1, 4, 0], [0, 12, 1, -1], [20, 2, 16]],
	10: [Gen4MapViewDrops.Kind.SAND, 2, true, [1, 15, 8, 1, -2, 4, 2], [8, 1, 8, 1, -2, 4, 2], [0, 15, 2, -3], [24, 2, 2]],
	11: [Gen4MapViewDrops.Kind.HAIL, 4, false, [2, 16, 20, 2, -2, 4, 2], [20, 2, 20, 2, -2, 4, 2], [0, 16, 6, -10], [20, 10, 1]],
	12: [Gen4MapViewDrops.Kind.ROCKS, 7, false, [1, 35, 4, 15, -2, 5, 1], [1, 4, 15, 15, -2, 5, 1], [0, 35, 2, -3], [16, 2, 1]],
	21: [Gen4MapViewDrops.Kind.SNOW, 1, false, [1, 30, 6, 3, -5, 2, 1], [6, 3, 6, 3, -5, 2, 1], [0, 30, 5, -3], [20, 2, 3]],
	22: [Gen4MapViewDrops.Kind.SAND, 2, false, [1, 15, 8, 1, -2, 4, 2], [8, 1, 8, 1, -2, 4, 2], [0, 15, 2, -3], [24, 2, 2]],
}
const OLDER_FALLS: Dictionary[int, Array] = { ## Where the other games differ from Platinum.
	2: [Gen4MapViewDrops.Kind.RAIN, 0, false, [1, 8, 20, 1, -1, 1, 2], [20, 1, 20, 1, -1, 1, 2], [0, 8, 1, -2], [20, 10, 1]],
	5: [Gen4MapViewDrops.Kind.FLAKES, 3, false, [1, 20, 1, 8, -5, 1, 0], [1, 8, 1, 8, -5, 1, 0], [0, 20, 5, -1], [20, 2, 24]],
}
const FOGS: Dictionary[int, Array] = { ## Slope, offset and colour, then the timing [Gen4MapViewHaze] takes.
	2: [[3, 0x726F, 26, 26, 26], [1, 0, 1, 0]], 3: [[3, 0x6F6F, 26, 26, 26], [1, 0, 1, 0]], 4: [[3, 0x6F6F, 26, 26, 26], [1, 0, 1, 0]],
	5: [[3, 0x726F, 26, 26, 26], [1, 16, 2, 32]], 6: [[3, 0x6D6F, 24, 24, 24], [2, 8, 1, 0]], 7: [[3, 0x6B6F, 24, 24, 24], [1, 16, 1, 20]],
	8: [[5, 0x7A0F, 31, 31, 31], [2, 0, 1, 0]], 9: [[3, 0x6F2F, 20, 20, 14], [1, 0, 1, 9]], 10: [[3, 0x6EEF, 26, 20, 5], [1, 0, 1, 31]],
	11: [[3, 0x716F, 26, 26, 26], [1, 0, 1, 20]], 14: [[6, 0x7555, 31, 31, 31], [1, 0, 1, 0]], 15: [[7, 0x764F, 0, 0, 0], [1, 0, 1, 0]],
	18: [[3, 0x716F, 26, 26, 26], [2, 16, 2, 16]], 19: [[3, 0x658F, 26, 26, 26], [2, 16, 2, 16]], 21: [[3, 0x6F6F, 24, 24, 24], [2, 8, 1, 0]],
	22: [[3, 0x6EEF, 26, 20, 5], [1, 0, 1, 31]], 23: [[3, 0x692F, 31, 31, 31], [1, 0, 1, 0]], 24: [[5, 0x6FAF, 0, 0, 0], [1, 0, 1, 0]],
	25: [[5, 0x6FAF, 0, 0, 0], [1, 0, 1, 0]], 26: [[3, 0x65EF, 2, 2, 6], [0, 0, 0, 0]], 27: [[2, 0x672F, 13, 25, 30], [0, 0, 0, 0]],
	28: [[2, 0x672F, 20, 0, 0], [0, 0, 0, 0]], 29: [[2, 0x672F, 0, 0, 20], [0, 0, 0, 0]], 30: [[1, 0x4B6F, 1, 1, 1], [0, 0, 0, 0]],
}
## `[picture, style, level of 16, steps to get there, drift]`.
const PICTURES: Dictionary[int, Array] = {
	1: [5, Gen4MapViewSky.Style.VEIL, 4, 8], 7: [0, Gen4MapViewSky.Style.SHEET, 16, 1, Gen4MapViewSky.Drift.GUST],
	4: [4, Gen4MapViewSky.Style.FLASH, 16, 1], 8: [6, Gen4MapViewSky.Style.BACK, 16, 30], 9: [3, Gen4MapViewSky.Style.SHEET, 16, 1, Gen4MapViewSky.Drift.ASH],
	10: [1, Gen4MapViewSky.Style.SHEET, 16, 1, Gen4MapViewSky.Drift.SAND], 13: [8, Gen4MapViewSky.Style.BACK, 16, 8],
	14: [6, Gen4MapViewSky.Style.VEIL, 9, 30], 15: [6, Gen4MapViewSky.Style.VEIL, 9, 30], 16: [7, Gen4MapViewSky.Style.SHEET, 16, 1],
	17: [4, Gen4MapViewSky.Style.FLASH, 16, 1], 23: [9, Gen4MapViewSky.Style.VEIL, 7, 8, Gen4MapViewSky.Drift.CLOUDS],
	24: [10, Gen4MapViewSky.Style.CANOPY, 4, 1], 25: [10, Gen4MapViewSky.Style.CANOPY, 6, 1],
}
const BREATHS: Dictionary[int, Vector2i] = {24: Vector2i(1280, 4), 25: Vector2i(1024, 1)}
const DARK: int = 16
const NOISES: Dictionary[int, StringName] = {2: &"SEQ_SE_DP_T_AME", 3: &"SEQ_SE_DP_T_OOAME", 4: &"SEQ_SE_DP_T_OOAME"}
const CANOPY_FOG: Array[int] = [ ## `Unk_ov5_021F8E14`.
	0x38, 0x30, 0x28, 0x20, 0x18, 0x10, 0x08, 0x00, 0x08, 0x08, 0x08, 0x10, 0x18, 0x20, 0x28, 0x30,
	0x38, 0x40, 0x44, 0x48, 0x4C, 0x50, 0x54, 0x58, 0x5C, 0x60, 0x64, 0x68, 0x6C, 0x70, 0x74, 0x78,
]

var kind: int = 0
var phase: Phase = Phase.RISING
var sounds: Array[Dictionary] = [] ## As a page takes them.
var _parts: Array[Gen4MapViewWeatherPart] = []
var _sky: Gen4MapViewSky
var _noise: StringName = &""
var _hush: int = -1


func _init(view: Gen4MapView, screen: Gen4Surface, number: int) -> void:
	kind = number
	_build(view, screen)


func _build(view: Gen4MapView, screen: Gen4Surface) -> void:
	var gold: bool = view.family == &"heartgold"
	if FALLS.has(kind):
		var row: Array = OLDER_FALLS[kind] if view.family != &"platinum" and OLDER_FALLS.has(kind) else FALLS[kind]
		var drops := Gen4MapViewDrops.new(view.files, view.family, row[0], row[1])
		drops.gusty = row[2]
		_parts.append(Gen4MapViewShower.new(view, screen, drops, _curves(row.slice(3))))
	if FOGS.has(kind):
		var fog := PackedInt32Array(FOGS[kind][0])
		if gold and kind == HEAVY_SNOW:
			fog[1] = HEARTGOLD_SNOW
		_parts.append(Gen4MapViewHaze.new(view, fog, PackedInt32Array(FOGS[kind][1]), PackedByteArray(CANOPY_FOG) if BREATHS.has(kind) else PackedByteArray()))
	if PICTURES.has(kind):
		var row: Array = PICTURES[kind]
		_sky = Gen4MapViewSky.new(view, screen, row[0], row[1], row[2], row[3], row[4] if row.size() > 4 else Gen4MapViewSky.Drift.NONE)
		if BREATHS.has(kind):
			_sky.breathe_from(BREATHS[kind].x, BREATHS[kind].y)
		_parts.append(_sky)
	if kind == DARK:
		_parts.append(Gen4MapViewIris.new(screen))
	if kind in [LAMP, LAMP_LIT]:
		_parts.append(Gen4MapViewLamp.new(view, screen, kind == LAMP_LIT))
	_noise = NOISES.get(kind, &"")
	_hush = HEARTGOLD_HUSH if gold else 1


static func _curves(from: Array) -> Array[PackedInt32Array]:
	var out: Array[PackedInt32Array] = []
	out.assign(from.map(func(curve: Array) -> PackedInt32Array: return PackedInt32Array(curve)))
	return out


func begin(fogged: bool) -> void:
	for part: Gen4MapViewWeatherPart in _parts:
		part.begin(fogged)


func full() -> void:
	for part: Gen4MapViewWeatherPart in _parts:
		part.full()
	phase = Phase.HOLDING


func leave(keep_fog: bool) -> void:
	phase = Phase.SINKING
	for part: Gen4MapViewWeatherPart in _parts:
		part.leave(keep_fog)
	_quiet()


func step() -> void:
	if _noise != &"" and _hush > 0:
		_hush -= 1
		if _hush == 0:
			sounds.append({"kind": "sound", "id": _noise})
	match phase:
		Phase.RISING:
			if _all(&"rise"):
				phase = Phase.HOLDING
		Phase.HOLDING:
			for part: Gen4MapViewWeatherPart in _parts:
				part.hold()
		Phase.SINKING:
			if _all(&"sink") and _all(&"finished"):
				phase = Phase.OVER
	if phase != Phase.OVER:
		for part: Gen4MapViewWeatherPart in _parts:
			part.pass_step()
	if _sky != null:
		for id: StringName in _sky.sounds:
			sounds.append({"kind": "sound", "id": id})
		_sky.sounds.clear()


func _all(asked: StringName) -> bool: ## Every part goes on, whatever the others answer.
	var out: bool = true
	for part: Gen4MapViewWeatherPart in _parts:
		var told: bool = part.call(asked)
		out = out and told
	return out


func _quiet() -> void:
	if _noise != &"" and _hush == 0:
		sounds.append({"kind": "stop_sound", "id": _noise})
	_noise = &""


func drop() -> void:
	_quiet()
	for part: Gen4MapViewWeatherPart in _parts:
		part.drop()
	_parts.clear()
