class_name Gen5TownMap
extends RefCounted
## Unova's map and the places on it (`tmap_data`), for the Town Map and for the Pokédex.

enum {
	ZONE, RADIUS, X, Y, CURSOR_X, CURSOR_Y, FROM_X, FROM_Y, TO_X, TO_Y, REACH, KIND, FLY, WARP_X, WARP_Z, ARRIVED, FLAG, TEXT,
	LANDMARKS, LOOK = 24, AREA_X, AREA_Y, FIELDS,
}
enum Kind { CITY, ROUTE, LANDMARK, FACILITY, TOWN, TOWER }
const PICTURES: StringName = &"tmap_gra"
const SPRITES := Vector3i(8, 12, 19) ## Tiles, cells and motions.
const SPRITE_COLOURS: int = 2
const GROUND := Vector2i(7, 16) ## Tiles and map of what is behind the roads,
const ROADS := Vector2i(5, 17) ## and of the roads.
const NOWHERE: int = -1
const NONE: int = 0xFFFF
const LIBERTY_PASS: int = 0xF000 ## Flags that are none of the events'.
const TOWER_VISITED: int = 0xF001
const FRIGATE_THERE: int = 0xF002
const FRIGATE: int = 552
const FRIGATE_AT: Array[int] = [191, 463, 230, FRIGATE] ## By variable [constant FRIGATE_PLACE].
const FRIGATE_PLACE: int = 0x4044
const TREEHOLLOW: int = 478
const CITY_GATES: Array[int] = [294, 295]
const SIZE := Vector2i(248, 168)
const TOP: int = 8
const PACE: float = 3.0

var count: int
var _rows: PackedByteArray
var _data: GameData
var _state: Gen4State


func _init(data: GameData, state: Gen4State) -> void:
	_data = data
	_state = state
	_rows = data.gen4_files().unpacked(&"tmap_data", 0)
	count = _rows.size() / (FIELDS * 2)


static func draw(screen: Gen4Surface, files: Gen4Files, roads: int, ground: int) -> void: ## On two of its backgrounds.
	var colours := Gen4Palette.new()
	colours.load(files, PICTURES, 0)
	colours.flush()
	for one: Array in [[roads, ROADS], [ground, GROUND]]:
		var layer: Gen4Layer = screen.layer(one[0])
		layer.palette = colours
		layer.load_tiles(files, PICTURES, one[1].x)
		layer.load_map(files, PICTURES, one[1].y)


static func cells(files: Gen4Files) -> Gen4Cells:
	return Gen4Cells.open(files, PICTURES, SPRITES.x, SPRITES.y, SPRITES.z)


func value(place: int, field: int) -> int:
	return _rows.decode_u16((place * FIELDS + field) * 2)


func point(place: int, across: int = X) -> Vector2i: ## [param across] is the field of its x.
	return Vector2i(value(place, across), value(place, across + 1))


func name_of(place: int) -> String:
	return _data.world_map_header(0, value(place, ZONE))["name"]


func flag(number: int) -> bool:
	match number:
		LIBERTY_PASS:
			return (_state.extra.get("one_time", {}) as Dictionary).has("1")
		TOWER_VISITED:
			return not ((_state.extra.get("unity", {}) as Dictionary).get("countries", []) as Array).is_empty()
		FRIGATE_THERE:
			return _state.variable(FRIGATE_PLACE) == 3
	return _state.flag(number)


func hidden(place: int) -> bool:
	return value(place, FLAG) != NONE and not flag(value(place, FLAG))


func look_of(place: int) -> int: ## Of the mark on a place that is not on the map from the first, or -1.
	if value(place, FLAG) == NONE or hidden(place):
		return -1
	return 14 if value(place, KIND) == Kind.TOWN else 16


func of_zone(zone: int) -> int:
	for place: int in count:
		if value(place, ZONE) == zone:
			return place
	return NOWHERE


func zone_shown(zone: int) -> int: ## `TownMap_GetMapZone`
	var parent: int = int(_data.world_map_header(0, zone).get("parent", zone))
	if Gen5Layout.family(_data.id) == Gen5Layout.FIRST:
		return parent
	if parent == FRIGATE:
		return FRIGATE_AT[clampi(_state.variable(FRIGATE_PLACE), 0, 3)]
	if parent == Gen5Grottoes.ZONE:
		var entrances: PackedByteArray = Gen5Tables.of(_data.gen4_files(), &"grotto_entrances")
		var grotto: int = int((_state.extra.get("field", {}) as Dictionary).get("grotto", 0))
		return int(_data.world_map_header(0, entrances.decode_u16(grotto * 16))["parent"])
	if parent == TREEHOLLOW or parent in Gen5Keys.CITIES or parent in CITY_GATES:
		return city()
	return parent


func city() -> int: ## The zone of the one beyond Route 14, which the other version does not have.
	if Gen5Layout.family(_data.id) == Gen5Layout.SECOND:
		return Gen5Keys.CITIES[Gen5Keys.city(_state, _data.id)]
	return Gen5Keys.CITIES[int(_data.id == RomRegistry.WHITE)]


func here() -> int: ## Where the player is.
	return of_zone(zone_shown(int(_state.place.get("map", 0))))


func _away(place: int, spot: Vector2) -> float: ## From the line it is, whose ends are flat.
	var from: Vector2 = point(place, FROM_X)
	var along: Vector2 = Vector2(point(place, TO_X)) - from
	var part: float = along.dot(spot - from) / along.length_squared()
	return (from + along * part).distance_to(spot) if part >= 0.0 and part <= 1.0 else INF


func touches(place: int, spot: Vector2) -> bool:
	return _away(place, spot) <= value(place, REACH)


func at(spot: Vector2) -> int: ## The nearest of the places that [param spot] touches.
	var found: int = NOWHERE
	var least: float = INF
	for place: int in count:
		if touches(place, spot) and _away(place, spot) < least and not hidden(place):
			found = place
			least = _away(place, spot)
	return found


func near(spot: Vector2, within: float) -> int: ## The nearest place whose point for the cursor is that close.
	var found: int = NOWHERE
	var least: float = INF
	for place: int in count:
		var away: float = spot.distance_to(point(place, CURSOR_X))
		if away < within and away < least and not hidden(place):
			found = place
			least = away
	return found


static func held(pad: Gen4Pad) -> Vector2i:
	return Vector2i(int(pad.down(PokeButton.RIGHT)) - int(pad.down(PokeButton.LEFT)), int(pad.down(PokeButton.DOWN)) - int(pad.down(PokeButton.UP)))


static func walk(from: Vector2i, way: Vector2i, drawn: Vector2) -> Vector2i: ## A step of the cursor, which a place draws to itself by [param drawn].
	var pull: Vector2 = drawn if drawn.length() <= 1.0 else drawn.normalized()
	var by: Vector2 = pull + Vector2(way).normalized() * PACE
	return (from + Vector2i(_dots(by.x), _dots(by.y))).clamp(Vector2i(0, TOP), SIZE)


static func _dots(by: float) -> int: ## One at the least.
	return int(signf(by)) if absf(by) < 1.0 else floori(by)
