class_name Gen5Habitats
extends RefCounted
## The Habitat List of Black 2 and White 2: who lives in each zone, how, and in which part of the day.

const ROW: int = 6
const FIRST: int = 10
const ENTRY: int = 28
const WAYS: int = 4
const TIMES: int = 3


static func page(files: Gen4Files, zone: int) -> int: ## Of `pokedex_habitat`, or -1.
	var rows: PackedByteArray = Gen5Tables.of(files, &"habitat_pages")
	for at: int in range(0, rows.size(), ROW):
		if rows.decode_u16(at + 2) == zone:
			return rows[at + 4]
	return -1


static func residents(files: Gen4Files, zone: int, time: int) -> Array[int]: ## The species there in a part of the day: morning, day or night.
	var out: Array[int] = []
	if page(files, zone) < 0:
		return out
	var bytes: PackedByteArray = files.member(&"pokedex_habitat", page(files, zone))
	for index: int in bytes.decode_u16(8):
		var at: int = FIRST + index * ENTRY
		if range(WAYS).any(func(way: int) -> bool: return bytes[at + 2 + way * TIMES + time] != 0):
			out.append(bytes.decode_u16(at))
	return out


static func complete(dex: Gen5Dex, zone: int, time: int, caught: bool) -> bool:
	return residents(dex.files, zone, time).all(func(species: int) -> bool: return dex.has(species, caught))
