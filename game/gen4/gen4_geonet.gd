class_name Gen4Geonet
extends RefCounted

## The countries and regions of the GeoNet globe (`geonet_locations.c`), and whom the player met there, in `state.extra[KEY]`:
## `{"country", "region", "abroad", "seen"}`, the last in rows of `[country, region, Met]`.

enum Met { NOBODY, TODAY, BEFORE, SELF }

const KEY: String = "geonet"
const TABLE: StringName = &"table/geonet"
const PLACES: StringName = &"wifi_earth_place"
const COUNTRIES: int = 18 ## The member of [constant PLACES] with the countries' own; the others are a country's regions.
const LISTS_END: int = 0x1A0 ## Where the regions' lists stop and the records that point at them begin.
const RECORDS: int = 19 ## The first is the list of the countries themselves.
const RECORD: int = 12
const NOWHERE: int = 2 ## The kind of a country that is shown by its regions alone.
const JAPAN: int = 103
const REACH: Dictionary = {&"diamond": 0x30} ## How far from the middle a place still answers, in 65536ths of a turn.
const REACH_ELSEWHERE: int = 0x80
const HALF_TURN: int = 0x8000


class Land extends RefCounted:
	var country: int
	var member: int
	var bank: int
	var list: PackedByteArray


class Place extends RefCounted:
	var at: Vector2i ## The globe's two angles with the place in its middle.
	var country: int
	var region: int
	var met: Met


var _data: GameData
var _lands: Array[Land] = []
var _places_from: StringName = PLACES


func _init(data: GameData) -> void:
	_data = data
	_read_lands(data.gen4_files())


func _read_lands(files: Gen4Files) -> void:
	var table: PackedByteArray = files.member(TABLE)
	for index: int in RECORDS:
		var row: int = LISTS_END + index * RECORD
		_lands.append(_land_at(table, row, Gen4Tables.ROWS[&"geonet"][_data.id][1], table.decode_u32(row + 8)))


static func _land_at(table: PackedByteArray, row: int, address: int, count: int) -> Land: ## [param address] is the table's own.
	var from: int = table.decode_u32(row + 4) - address
	var out := Land.new()
	out.country = table[row]
	out.member = table[row + 1]
	out.bank = table.decode_u16(row + 2)
	out.list = table.slice(from, from + count)
	return out


# --- The lists -------------------------------------------------------------------------------------------------

func countries() -> Array: ## `[name, country]`, as the cartridge orders them.
	return _rows(_lands[0])


func regions(country: int) -> Array: ## The same of a country's regions; empty for one that has none.
	var land: Land = _land(country)
	return _rows(land) if land != null else []


func names(country: int, region: int) -> PackedStringArray: ## The country's and the region's, which may be empty.
	var land: Land = _land(country)
	return [_data.gen4_text(_lands[0].bank)[country], _data.gen4_text(land.bank)[region] if land != null and region != 0 else ""]


func _rows(land: Land) -> Array:
	var texts: PackedStringArray = _data.gen4_text(land.bank)
	return Array(land.list).map(func(place: int) -> Array: return [texts[place], place])


func _land(country: int) -> Land:
	for index: int in range(1, _lands.size()):
		if _lands[index].country == country:
			return _lands[index]
	return null


# --- The places ------------------------------------------------------------------------------------------------

func places(state: Gen4State) -> Array[Place]: ## `WiFiEarth_LoadLocationMarkers`
	var seen: Dictionary = {}
	for row: Array in _kept(state).get("seen", []):
		seen[Vector2i(int(row[0]), int(row[1]))] = int(row[2])
	var out: Array[Place] = []
	var file: PackedByteArray = _data.gen4_files().unpacked(_places_from, COUNTRIES)
	for country: int in range(1, file.size() / 6):
		if file.decode_u16(country * 6) != NOWHERE:
			out.append(_place(file, country * 6 + 2, Vector2i(country, 0), seen))
	for index: int in range(1, _lands.size()):
		file = _data.gen4_files().unpacked(_places_from, _lands[index].member)
		for region: int in range(1, file.size() / 4):
			out.append(_place(file, region * 4, Vector2i(_lands[index].country, region), seen))
	return out


static func _place(file: PackedByteArray, at: int, where: Vector2i, seen: Dictionary) -> Place:
	var out := Place.new()
	out.at = Vector2i(file.decode_s16(at), file.decode_s16(at + 2))
	out.country = where.x
	out.region = where.y
	out.met = seen.get(where, Met.NOBODY)
	return out


## The marked place that [param middle] points at, or null: in Diamond and Pearl the last one within reach, later the
## nearest. Across the half turn only HeartGold and SoulSilver find any.
static func pointed_at(among: Array[Place], middle: Vector2i, family: StringName) -> Place:
	var reach: int = REACH.get(family, REACH_ELSEWHERE)
	var turned: int = wrapi(middle.y, -HALF_TURN, HALF_TURN)
	var best: Place = null
	var least: int = reach * 2
	if family != &"heartgold" and (turned + reach >= HALF_TURN or turned - reach < -HALF_TURN):
		return best
	for place: Place in among:
		var away := Vector2i(place.at.x - middle.x, wrapi(place.at.y - turned, -HALF_TURN, HALF_TURN)).abs()
		if place.met == Met.NOBODY or maxi(away.x, away.y) >= reach:
			continue
		if family == &"diamond" or int(away.length()) < least:
			best = place
			least = int(away.length())
	return best


# --- What is kept ----------------------------------------------------------------------------------------------

static func record(state: Gen4State) -> Dictionary:
	return state.extra.get(KEY, {})


func _kept(state: Gen4State) -> Dictionary:
	return record(state)


func own(state: Gen4State) -> Vector2i: ## The player's country and region, 0 for none.
	return Vector2i(int(_kept(state).get("country", 0)), int(_kept(state).get("region", 0)))


func settle(state: Gen4State, country: int, region: int) -> void:
	register(state, country, region)


static func register(state: Gen4State, country: int, region: int) -> void: ## `WiFiHistory_SetCountryAndRegion`: the place given up stays marked.
	var kept: Dictionary = state.extra.get_or_add(KEY, {"country": 0, "region": 0, "abroad": false, "seen": []})
	var others: Array = (kept["seen"] as Array).filter(func(row: Array) -> bool: return int(row[0]) != country or int(row[1]) != region)
	kept["country"] = country
	kept["region"] = region
	kept["seen"] = others + [[country, region, Met.SELF]]
	kept["abroad"] = bool(kept["abroad"]) or country != JAPAN


static func new_day(state: Gen4State) -> void: ## `WiFiHistory_UpdateGeonetCommunicationMap`
	age(record(state).get("seen", []))


static func age(seen: Array) -> void:
	for row: Array in seen:
		if int(row[2]) == Met.TODAY:
			row[2] = Met.BEFORE
