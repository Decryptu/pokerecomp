class_name Gen4HeartGoldTownMapRules
extends RefCounted

## What the map of Johto and Kanto goes by, on the walls, in the Pokégear and for Fly: which place is
## where, which are shown yet, and where one may fly. Squares are the map's own, two rows below the
## region's blocks.

enum Region { KANTO, INDIGO, JOHTO }
const LOWER := Vector2i(0, 2)
const VIEW := Vector2i(24, 17) ## Squares seen at once.
const NEAR_VIEW := Vector2i(12, 8) ## And on the larger map.
const FIRST := Vector2i(1, 1)
const LAST_COLUMNS: Array[int] = [26, 29, 45] ## `sMapXScrollLimits`: Johto, as far as the Indigo Plateau, and all of Kanto.
const LAST_ROW: int = 17
const MARGIN: int = 1 ## The cursor stays off the outer columns, and off the first row.
const KANTO_COLUMN: int = 22
const SILVER := Vector2i(25, 8) ## Mt. Silver, on the far side of the border, by block.
const SILVER_NAME := Vector2i(25, 10)
const INDIGO_COLUMN: int = 28
const INDIGO_ROWS: Array[int] = [6, 9, 10, 11, 12]
const PLACE_BYTES: int = 16
const FLIGHT_BYTES: int = 14
const NO_BLOCKS: int = 0xFF
const ROUTE_26: int = 30
const INDIGO_PLATEAU: int = 58
const CIANWOOD: int = 75
const SS_AQUA: int = 307
const SINJOH_RUINS: int = 521
const PARTS: Dictionary = {SS_AQUA: [307, 308, 309, 310, 311, 328, 329], SINJOH_RUINS: [521, 522, 523]} ## Maps that count as one of the two.
const BIG: int = 9 ## Blocks lit up from which on they reach one square further up and left.

var level: int = 0 ## `mapUnlockLevel`
var inside: int = -1 ## The map the player is on, for the two places only shown to somebody there.
var places: Array[Dictionary] = [] ## `{map, area, text, picture, lit, spot}`, [code]lit[/code] being blocks of the map's file and [code]spot[/code] the dot where a mark of it stands.
var flights: Array[Dictionary] = [] ## `{name, map, flag, area, unseen, corner}`: before it was seen, [code]unseen[/code] of the file lies at [code]corner[/code].


func _init(place_rows: PackedByteArray, flight_rows: PackedByteArray, unlocked: int = 0) -> void:
	level = clampi(unlocked, 0, LAST_COLUMNS.size() - 1)
	for at: int in range(0, place_rows.size() - PLACE_BYTES + 1, PLACE_BYTES):
		places.append(_place(place_rows, at))
	for at: int in range(0, flight_rows.size() - FLIGHT_BYTES + 1, FLIGHT_BYTES):
		flights.append(_flight(flight_rows, at))


static func of(data: GameData, state: Gen4State) -> Gen4HeartGoldTownMapRules:
	var gear: Dictionary = state.extra.get("gear", {})
	return new(Gen4Tables.of(data.gen4_files(), &"gear_places"), Gen4Tables.of(data.gen4_files(), &"gear_flights"), int(gear.get("maps", 0)))


static func _halves(byte: int) -> Vector2i:
	return Vector2i(byte & 0xF, byte >> 4)


static func _place(rows: PackedByteArray, at: int) -> Dictionary:
	var corner := Vector2i(rows[at + 2], rows[at + 3])
	return {
		"map": rows.decode_u16(at), "area": Rect2i(corner, _halves(rows[at + 4])), "spot": corner * Nds2d.TILE + Vector2i.ONE * Nds2d.TILE / 2 + _halves(rows[at + 5]),
		"text": rows[at + 6], "picture": rows[at + 7] - 1, "lit": Rect2i(rows[at + 12], rows[at + 13], rows[at + 14], rows[at + 15]),
	}


static func _flight(rows: PackedByteArray, at: int) -> Dictionary:
	var corner: Vector2i = Vector2i(rows[at + 6], rows[at + 7]) + LOWER
	return {
		"name": rows.decode_u16(at), "map": rows.decode_u16(at + 2), "flag": rows[at + 4], "area": Rect2i(corner, _halves(rows[at + 10])),
		"unseen": Rect2i(Vector2i(rows[at + 8], rows[at + 9]), Vector2i.ZERO if rows[at + 5] == NO_BLOCKS else _halves(rows[at + 11])),
		"corner": corner - _halves(rows[at + 12]),
	}


static func region_of(block: Vector2i) -> Region: ## `Pokegear_RegionFromCoords`
	if block.x < KANTO_COLUMN or block == SILVER:
		return Region.JOHTO
	return Region.INDIGO if block.x == INDIGO_COLUMN and block.y in INDIGO_ROWS else Region.KANTO


func last_column() -> int:
	return LAST_COLUMNS[level]


func corner_about(square: Vector2i, view: Vector2i) -> Vector2i: ## The first square seen when the map opens on [param square] (`ov101_021E9530`).
	return _within(square - Vector2i(view.x / 2 - 1, view.y / 2), view)


func _within(corner: Vector2i, view: Vector2i) -> Vector2i:
	return corner.clamp(FIRST, Vector2i(last_column(), LAST_ROW) - view + Vector2i.ONE)


func moved(square: Vector2i, way: Vector2i) -> Vector2i: ## `ov101_021EB654`
	return (square + way).clamp(FIRST + Vector2i.ONE * MARGIN, Vector2i(last_column() - MARGIN, LAST_ROW))


static func followed(corner: Vector2i, square: Vector2i, view: Vector2i) -> Vector2i: ## The first square seen once the cursor is on [param square].
	return corner.clamp(square - view + Vector2i(1 + MARGIN, 1), square - Vector2i.ONE * MARGIN)


func dragged(corner: Vector2i, by: Vector2i, square: Vector2i, view: Vector2i) -> Vector2i: ## `ov101_021EBF98`: the map pulled [param by] squares, as far as the cursor stays on it.
	return followed(_within(corner - by, view), square, view)


static func under(corner: Vector2i, spot: Vector2i, view: Vector2i) -> Vector2i: ## `ov101_021EC980`: the square [param spot] squares into the view.
	return corner + spot.clamp(Vector2i.ONE * MARGIN, view - Vector2i(1 + MARGIN, 1))


func hidden(map: int) -> bool: ## `PokegearMap_ShouldLocationBeHidden`
	return PARTS.has(map) and not is_on(map)


func is_on(place: int) -> bool: ## Whether the player is on one of the two.
	return inside in PARTS[place]


func place_at(square: Vector2i) -> Dictionary: ## `ov101_021EA794`: empty where there is none, or none shown yet.
	if level == 0 and square.x >= KANTO_COLUMN and square != SILVER_NAME:
		return {}
	for place: Dictionary in places:
		if (place["area"] as Rect2i).has_point(square):
			return {} if hidden(int(place["map"])) else place
	return {}


func place_of(map: int) -> Dictionary:
	for place: Dictionary in places:
		if int(place["map"]) == map:
			return {} if hidden(map) else place
	return {}


static func notable(place: Dictionary) -> bool: ## `ov101_021EA6C4`: whether the player may note something down there.
	return not place.is_empty() and not PARTS.has(int(place["map"]))


func blocks_of(map: int) -> Array[Rect2i]: ## Two for each part of a place: blocks of the file, and the squares they light up.
	var out: Array[Rect2i] = []
	for place: Dictionary in places:
		if int(place["map"]) == map:
			var from: Rect2i = place["lit"]
			var to: Vector2i = (place["area"] as Rect2i).position
			out.append(from)
			out.append(Rect2i(to - Vector2i.ONE if from.get_area() >= BIG else to, from.size))
	return out


func flight_at(square: Vector2i, seen: Callable) -> int: ## `ov101_021EA81C`: which of [member flights] is there, if [param seen] knows its flag; else -1.
	for index: int in flights.size():
		if (flights[index]["area"] as Rect2i).has_point(square) and seen.call(int(flights[index]["flag"])):
			return index
	return -1


func reachable(index: int, from: Region) -> bool: ## `ov101_021EA804`: nobody flies from one region to the other but by way of the Indigo Plateau.
	var to: Dictionary = flights[index]
	if int(to["map"]) in [INDIGO_PLATEAU, ROUTE_26] or from == Region.INDIGO:
		return true
	return region_of((to["area"] as Rect2i).position - LOWER) == from


func unseen(seen: Callable) -> Array[Dictionary]: ## Flights whose place still has its grey blocks. Cianwood's are the Safari Zone's too, and not among them.
	var out: Array[Dictionary] = []
	for flight: Dictionary in flights:
		var kanto: bool = region_of((flight["area"] as Rect2i).position - LOWER) == Region.KANTO
		if int(flight["name"]) != CIANWOOD and (flight["unseen"] as Rect2i).has_area() and not (kanto and level < LAST_COLUMNS.size() - 1) and not seen.call(int(flight["flag"])):
			out.append(flight)
	return out


func cianwood_flag() -> int:
	for flight: Dictionary in flights:
		if int(flight["name"]) == CIANWOOD:
			return int(flight["flag"])
	return 0
