class_name Gen5Refuges
extends RefCounted
## The places one flies to or wakes in after a defeat, by the numbers the scripts give them, from 1 on.

const ROW: int = 20
const HOME: int = 1
const WAKES: int = 1 ## Its bits.
const DISCOVERED: int = 2


static func count(files: Gen4Files) -> int:
	return Gen5Tables.of(files, &"refuges").size() / ROW


static func row(files: Gen4Files, number: int) -> Dictionary: ## `{flag, bits, zone, at, town}`; the first for a number that is none.
	var bytes: PackedByteArray = Gen5Tables.of(files, &"refuges")
	var at: int = ((number if number >= 1 and number <= count(files) else HOME) - 1) * ROW
	return {
		"flag": bytes.decode_u16(at), "bits": bytes.decode_u16(at + 2), "zone": bytes.decode_u16(at + 4), "at": Vector3i(bytes[at + 6], 0, bytes[at + 7]),
		"town": bytes.decode_u16(at + 8),
	}


static func of_zone(files: Gen4Files, zone: int) -> int: ## The number of the refuge that lies there, or 0.
	for number: int in range(1, count(files) + 1):
		var place: Dictionary = row(files, number)
		if place.zone == zone and place.bits & WAKES != 0:
			return number
	return 0


static func discover(files: Gen4Files, state: Gen4State, zone: int) -> void: ## On coming to a town.
	for number: int in range(1, count(files) + 1):
		var place: Dictionary = row(files, number)
		if place.town == zone and place.bits & DISCOVERED != 0:
			state.set_flag(place.flag)
			return


static func way_to(files: Gen4Files, number: int) -> Dictionary: ## For [method Gen5Field.change_zone].
	var place: Dictionary = row(files, number)
	return {"zone": place.zone, "at": place.at, "facing": Gen4Object.Way.NORTH}
