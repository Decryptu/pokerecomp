class_name Gen3DexArea
extends RefCounted # pokedex_area_screen.c: where a species lives, glowing over the Hoenn map.

const METHODS: Array[StringName] = [&"land", &"water", &"rock_smash", &"old_rod", &"good_rod", &"super_rod"]
const OUTDOORS: int = 0 # The town and route maps' group.
const DUNGEONS: Array[int] = [24, 26]
const MAP_LIMIT: int = 256
const HIDDEN: Array[int] = [360] # Wynaut.
const FEEBAS: int = 349
const FEEBAS_MAP := Vector2i(0, 34)
const LANDMARKS: Dictionary = { # Sections shown only once their flag is set.
	&"ruby": {85: 0x85E, 68: 0x847},
	&"emerald": {85: 0x8BE, 68: 0x8A7, 210: 0x8DD, 199: 0x78, 209: 0x8DE, 202: 0x8DF},
}
const UNLISTED: Dictionary = {&"ruby": [], &"emerald": [203, 204, 205]}
const ALTERING_VARS: Dictionary = {&"firered": 0x4024, &"emerald": 0x403E} # `VAR_ALTERING_CAVE_WILD_SET`.
const CELLS := Vector2i(32, 20)
const FULL: int = 0xFFFF
const FULL_TILE: int = 16
const NEIGHBOURS: Array[Vector3i] = [ # The cell beside a full one and the edge or corner it gains.
	Vector3i(-1, 0, 2), Vector3i(1, 0, 1), Vector3i(0, -1, 8), Vector3i(0, 1, 4), Vector3i(-1, -1, 0x10), Vector3i(1, -1, 0x40), Vector3i(-1, 1, 0x20), Vector3i(1, 1, 0x80),
]
const COVERED: Dictionary = {2: 0x30, 1: 0xC0, 8: 0x50, 4: 0xA0} # An edge hides the corners it runs into.
const ONE_CORNER: Dictionary = {&"ruby": {5: 44, 6: 45, 9: 46, 10: 47}, &"emerald": {5: 45, 6: 44, 9: 46, 10: 47}}
const GLOW_FRAMES: int = 64
const FLASH_FRAMES: int = 13
const FLASHES: int = 4
const MARKER_AT := Vector2i(12, 28)
const UNKNOWN_AT := Vector2i(144, 124)

var sections: Dictionary = {} # Outdoor sections, to glow.
var dungeons: Array[int] = []
var _screen: WeakRef
var _data: GameData
var _events: Gen3EventData
var _assets: Gen3Assets
var _engine: StringName
var _map: Gen3RegionMap
var _picture: Image
var _glow: Image
var _lit := PackedInt32Array() # Pixel, glow colour and map colour of each cell the glow covers.
var _blends: Dictionary = {}
var _flashing: bool = false
var _tick: int = 0
var _count: int = 0
var _low: int = 0
var _high: int = 64


func _init(screen: Gen3DexScreen, species: int) -> void:
	_screen = weakref(screen)
	_data = screen._data
	_events = screen._events
	_engine = screen.engine
	_assets = screen.dex.assets
	_map = Gen3RegionMap.new(_data)
	find(species)
	_picture = _draw_map(screen)
	_glow = _draw_glow()
	_collect_glow()
	_flashing = sections.is_empty() and not dungeons.is_empty()
	_count = 1 if _flashing else 0


func find(species: int) -> void: # `FindMapsWithMon`.
	if species in HIDDEN:
		return
	if species == FEEBAS:
		_add(FEEBAS_MAP)
	for at: Vector2i in homes(_data, _events, species, [OUTDOORS] + DUNGEONS, (_screen.get_ref() as Gen3DexScreen)._options.get("roamers", [])):
		_add(at)


static func homes(data: GameData, events: Gen3EventData, species: int, groups: Array, roamers: Array) -> Array[Vector2i]: # The maps, as group and number, where a species lives or roams.
	var out: Array[Vector2i] = []
	for group: int in groups:
		for number: int in MAP_LIMIT:
			if _lives_at(data, events, species, group, number):
				out.append(Vector2i(group, number))
	for roamer: Dictionary in roamers:
		if int(roamer["species"]) == species:
			out.append(Vector2i(int(roamer["map"][0]), int(roamer["map"][1])))
	return out


static func _lives_at(data: GameData, events: Gen3EventData, species: int, group: int, number: int) -> bool: # Only Altering Cave has more than one table, chosen by its var.
	for method: StringName in METHODS:
		var count: int = data.world_encounter_variant_count(method, group, number)
		if count == 0:
			continue
		var variant: int = events.var_get(ALTERING_VARS[Gen3FieldInput.ENGINES[data.id]]) if count > 1 else 0
		for slot: Dictionary in data.world_encounter(method, group, number, variant if variant < count else 0).get("slots", []):
			if int(slot["species"]) == species:
				return true
	return false


func _add(at: Vector2i) -> void:
	var section: int = int(_data.world_map_header(at.x, at.y)["region_map_section"])
	if at.x == OUTDOORS:
		sections[_map.corrected(_events, section)] = true
	elif section < _map.none and section not in UNLISTED[_engine] and section not in dungeons:
		var flag: int = LANDMARKS[_engine].get(section, 0)
		if flag == 0 or _events.flag_get(flag):
			dungeons.append(section)


func animate() -> void: # `DoAreaGlow`: the glow swells for 64 frames, then the markers flash.
	_tick += 1
	if not _flashing:
		if _tick & 1 == 1:
			_low = (_low + 4) & 0x7F
		else:
			_high = (_high + 4) & 0x7F
		if _tick == GLOW_FRAMES:
			_tick = 0
			_flashing = not dungeons.is_empty()
			_count = 1
	elif _tick == FLASH_FRAMES:
		_tick = 0
		_count += 1
		if _count > FLASHES:
			_count = 1
			_flashing = sections.is_empty()


func draw(canvas: Gen3Canvas) -> void:
	canvas.draw(_picture if sections.is_empty() else _blended(), Vector2i.ZERO)
	if _flashing and _count & 1 == 0:
		for section: int in dungeons:
			var area: Rect2i = _map.area(section)
			canvas.draw(_part("marker", 2), area.position * 8 + (area.size - Vector2i.ONE) * 4 + MARKER_AT - Vector2i(8, 8))
	if sections.is_empty() and dungeons.is_empty():
		for index: int in 3:
			canvas.draw(_unknown(index), UNKNOWN_AT + Vector2i(index * 32, 0))


func _part(name: String, columns: int) -> Image:
	return (_screen.get_ref() as Gen3DexScreen).art("area/" + name, func() -> Image:
		return Gen3Canvas.tiles(_assets.bytes(name + "_tiles"), Gen3Canvas.colors(_assets.bytes(name + "_palette")), columns))


func _unknown(index: int) -> Image:
	return (_screen.get_ref() as Gen3DexScreen).art("area/unknown%d" % index, func() -> Image:
		return Gen3Canvas.tiles(_assets.bytes("unknown_tiles"), Gen3Canvas.colors(_assets.bytes("unknown_palette")), 4, index * 16, 16))


func _draw_map(screen: Gen3DexScreen) -> Image: # The map eight pixels lower, to clear the bar, and the player on it.
	var canvas := Gen3Canvas.new()
	var map_assets: Gen3Assets = _data.gen3_assets(&"region_map")
	var picture: Image
	if _assets.has("area_tiles"):
		var palette := PackedInt32Array()
		palette.resize(112)
		palette.append_array(Gen3Canvas.colors(_assets.bytes("area_palette"), true))
		picture = Gen3Canvas.tilemap8(_assets.bytes("area_tiles"), _assets.bytes("area_map"), palette, Vector2i(32, 20), true)
	else:
		picture = Gen3RegionMapScreen.hoenn_picture(map_assets)
	canvas.draw(picture, Vector2i(0, 8))
	var at: Array = screen._options.get("map", [])
	if not at.is_empty():
		var place: Dictionary = _map.place(_events, at, screen._options.get("at", Vector2i.ZERO), screen._options.get("exit", {}))
		var icon: Image = Gen3RegionMapScreen.player_icon(map_assets, clampi(_events.gender, 0, 1))
		canvas.draw(icon, (_map.origin + (place["cell"] as Vector2i)) * 8 + Vector2i(-4, 4))
	return canvas.image


func _draw_glow() -> Image:
	var marks: Dictionary = {}
	for y: int in _map.size.y:
		for x: int in _map.size.x:
			if sections.has(_map.section_at(Vector2i(x, y))):
				marks[Vector2i(x, y) + _map.origin] = FULL
	for cell: Vector2i in marks.keys():
		for near: Vector3i in NEIGHBOURS if marks[cell] == FULL else []:
			var beside := cell + Vector2i(near.x, near.y)
			if int(marks.get(beside, 0)) != FULL and Rect2i(Vector2i.ZERO, CELLS).has_point(beside):
				marks[beside] = int(marks.get(beside, 0)) | near.z
	var words := PackedByteArray()
	words.resize(CELLS.x * CELLS.y * 2)
	for cell: Vector2i in marks:
		words.encode_u16((cell.y * CELLS.x + cell.x) * 2, glow_tile(marks[cell], _engine))
	return Gen3Canvas.tilemap(_assets.bytes("glow_tiles"), words, Gen3Canvas.colors(_assets.bytes("glow_palette")), CELLS)


static func glow_tile(flags: int, engine: StringName) -> int: # `sAreaGlowTilemapMapping`, which Ruby works out by hand.
	if flags == FULL:
		return FULL_TILE
	for edge: int in COVERED:
		if flags & edge != 0:
			flags &= ~int(COVERED[edge])
	var edges: int = flags & 15
	var corners: int = flags >> 4
	if corners == 0:
		return edges
	match edges:
		0:
			return FULL_TILE + corners
		1:
			return 31 + corners
		2:
			return 34 + (corners >> 2)
		4:
			return 37 + (corners >> 2 & 1) + (corners & 1) * 2
		8:
			return 40 + (corners >> 3 & 1) + (corners >> 1 & 1) * 2
	return ONE_CORNER[engine].get(edges, edges)


func _collect_glow() -> void:
	var glow: PackedInt32Array = _glow.get_data().to_int32_array()
	var under: PackedInt32Array = _picture.get_data().to_int32_array()
	for y: int in range(8, Gen3Canvas.SIZE.y):
		for x: int in Gen3Canvas.SIZE.x:
			var color: int = glow[(y - 8) * _glow.get_width() + x]
			if color != 0:
				_lit.append_array([y * Gen3Canvas.SIZE.x + x, color, under[y * Gen3Canvas.SIZE.x + x]])


func _blended() -> Image: # `BLDALPHA`: glow and map each weighted by its own sine, out of sixteen.
	var top: int = mini(Gen3Trig.sine(_low) >> 4, 16)
	var bottom: int = mini(Gen3Trig.sine(_high) >> 4, 16)
	var key := Vector2i(top, bottom)
	if not _blends.has(key):
		var pixels: PackedInt32Array = _picture.get_data().to_int32_array()
		for index: int in range(0, _lit.size(), 3):
			var red: int = mini((_lit[index + 1] & 0xFF) * top + (_lit[index + 2] & 0xFF) * bottom >> 4, 255)
			var green: int = mini((_lit[index + 1] >> 8 & 0xFF) * top + (_lit[index + 2] >> 8 & 0xFF) * bottom >> 4, 255)
			var blue: int = mini((_lit[index + 1] >> 16 & 0xFF) * top + (_lit[index + 2] >> 16 & 0xFF) * bottom >> 4, 255)
			pixels[_lit[index]] = red | green << 8 | blue << 16 | -0x1000000
		_blends[key] = Image.create_from_data(Gen3Canvas.SIZE.x, Gen3Canvas.SIZE.y, false, Image.FORMAT_RGBA8, pixels.to_byte_array())
	return _blends[key]
