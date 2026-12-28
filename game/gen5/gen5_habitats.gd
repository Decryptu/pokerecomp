class_name Gen5Habitats
extends RefCounted
## The Habitat List of Black 2 and White 2: who lives in each zone, on land, on water and by fishing, and how much of it the player has found.

enum Kind { LAND, WATER, FISHING }
enum Found { NOT_ALL, SEEN, CAUGHT }
enum Mark { NONE, WAITING, CAUGHT, SEEN } ## Of a kind in the list; a stamp is waiting until the player has looked at it.
const KEY: String = "habitats" ## Of [member Gen4State.extra].
const ROW: int = 6
const FIRST: int = 10
const ENTRY: int = 28
const FORMS_AT: int = 14
const SEASONS: int = 4
const WHOLE: int = 3 ## In a zone's row of what was stamped, after its kinds.
const OPENED_BY: Array[int] = [-1, 0x987, 0x985] ## Flags, by [enum Kind].

var dex: Gen5Dex
var _rows: PackedByteArray


func _init(of: Gen5Dex) -> void:
	dex = of
	_rows = Gen5Tables.of(dex.files, &"habitat_pages")


static func complete(of: Gen5Dex, zone: int, kind: Kind, caught: bool) -> bool: ## Whether all who live there were seen, or caught; so is a zone without a page.
	var all := Gen5Habitats.new(of)
	var area: Dictionary = all.of_zone(zone)
	return area.is_empty() or all.found(area, kind) >= (Found.CAUGHT if caught else Found.SEEN)


func record() -> Dictionary: ## `{zone, season, kind, seen_told, caught_told, stamps}`, the last by number of area, `[land, water, fishing, all]`.
	return dex.state.extra.get_or_add(KEY, {})


func area_of(number: int) -> Dictionary:
	var bytes: PackedByteArray = dex.files.member(&"pokedex_habitat", _rows[number * ROW + 4])
	return {"number": number, "zone": _rows.decode_u16(number * ROW + 2), "land": bytes.decode_u16(6), "count": bytes.decode_u16(8), "bytes": bytes}


func of_zone(zone: int) -> Dictionary: ## Empty for none.
	for number: int in _rows.size() / ROW:
		if _rows.decode_u16(number * ROW + 2) == zone:
			return area_of(number)
	return {}


func is_open(area: Dictionary) -> bool: ## Whether the player was there, and can look for some of it.
	return dex.state.flag(_rows.decode_u16(int(area["number"]) * ROW)) and not kinds(area).is_empty()


func open_areas() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for number: int in _rows.size() / ROW:
		var area: Dictionary = area_of(number)
		if is_open(area):
			out.append(area)
	return out


func knows(kind: Kind) -> bool: ## How to look for it.
	return OPENED_BY[kind] < 0 or dex.state.flag(OPENED_BY[kind])


static func has(area: Dictionary, kind: Kind) -> bool:
	return area["bytes"][3 + kind] != 0


func kinds(area: Dictionary) -> Array[int]: ## Those of it that the player knows of.
	var out: Array[int] = []
	out.assign(Kind.values().filter(func(kind: int) -> bool: return has(area, kind) and knows(kind)))
	return out


static func by_season(area: Dictionary, kind: Kind) -> bool:
	return area["bytes"][kind] != 0


static func species_at(area: Dictionary, index: int) -> int:
	return (area["bytes"] as PackedByteArray).decode_u16(FIRST + index * ENTRY)


static func lives(area: Dictionary, index: int, kind: Kind, season: int) -> bool:
	return area["bytes"][FIRST + index * ENTRY + 2 + season * Kind.size() + kind] != 0


static func form_at(area: Dictionary, index: int, kind: Kind, season: int) -> int:
	return area["bytes"][FIRST + index * ENTRY + FORMS_AT + season * Kind.size() + kind]


func residents(area: Dictionary, kind: Kind, season: int) -> Array[int]: ## Their indices.
	var out: Array[int] = []
	out.assign(range(area["count"]).filter(func(index: int) -> bool: return lives(area, index, kind, season)))
	return out


func met(area: Dictionary, kind: Kind, season: int) -> Array[int]: ## The species of theirs that were seen.
	var out: Array[int] = []
	for index: int in residents(area, kind, season):
		if dex.has(species_at(area, index), false):
			out.append(species_at(area, index))
	return out


func found(area: Dictionary, kind: Kind) -> Found:
	var out: Found = Found.CAUGHT
	for index: int in area["count"]:
		if range(SEASONS).any(func(season: int) -> bool: return lives(area, index, kind, season)):
			if not dex.has(species_at(area, index), false):
				return Found.NOT_ALL
			if not dex.has(species_at(area, index), true):
				out = Found.SEEN
	return out


func all_caught(area: Dictionary) -> bool:
	return Kind.values().all(func(kind: int) -> bool: return not has(area, kind) or knows(kind) and found(area, kind) == Found.CAUGHT)


func stamps(area: Dictionary) -> Array:
	return (record().get_or_add("stamps", {}) as Dictionary).get_or_add(str(area["number"]), [0, 0, 0, 0])


func due(area: Dictionary, kind: Kind) -> Found: ## The stamp to give it now.
	return found(area, kind) if int(stamps(area)[kind]) < found(area, kind) else Found.NOT_ALL


func mark(area: Dictionary, kind: Kind) -> Mark:
	if not has(area, kind) or found(area, kind) == Found.NOT_ALL:
		return Mark.NONE
	if int(stamps(area)[kind]) != found(area, kind):
		return Mark.WAITING
	return Mark.CAUGHT if found(area, kind) == Found.CAUGHT else Mark.SEEN
