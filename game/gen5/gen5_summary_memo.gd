class_name Gen5SummaryMemo
extends RefCounted

## The notes of Unova's summary: a Pokémon's nature, where and when it was met, and what its best
## individual value makes of it; of an Egg, how soon it will hatch (`PokemonStatusInfo_PrintMemo`).

enum Entry {
	MET = 25, TRADED = 27, HATCHED = 29, GIFT_HATCHED = 31, FATEFUL = 33, FATEFUL_HATCHED = 35, ARRIVED = 41, TRAVELLED = 43, FATEFUL_ARRIVED = 45,
	FATEFUL_TRAVELLED = 47, EVENT = 49, OF_N = 53,
} ## The player's own have the first of two, but for the last two.
enum Place { TRANSFER = 30001, TRADE = 30002, KANTO = 30004, JOHTO, HOENN, SINNOH, FAR_AWAY, NOWHERE, EVENT, EVENT_END = 30013, DREAM_RADAR = 30015, GIVERS = 60000 }
const CHARACTER: Dictionary[StringName, int] = {Gen5Layout.FIRST: 53, Gen5Layout.SECOND: 54}
const EGG_AFTER: int = 30 ## From there, the four entries of Eggs, then the four of what they do.
const PLACES: Array = [[60001, &"giver_places"], [40001, &"event_places"], [30001, &"special_places"], [0, &"locations"]] ## The first number of each bank.
const FAR_AWAY: int = 2 ## What a number that names nothing is called.
const FROM_BEFORE: Dictionary = { ## By the game it was met in, a `VERSION_*` or the name of one of ours.
	1: Place.HOENN, 2: Place.HOENN, 3: Place.HOENN, 4: Place.KANTO, 5: Place.KANTO, 7: Place.JOHTO, 8: Place.JOHTO, 10: Place.SINNOH, 11: Place.SINNOH,
	12: Place.SINNOH, 15: Place.FAR_AWAY,
}
const CELEBI: int = 251
const BEASTS: Array[int] = [243, 244, 245]


static func lines(data: GameData, state: Gen4State, mon: Dictionary) -> PackedStringArray: ## One text under another, some of several lines.
	var texts: PackedStringArray = data.gen4_names(&"memo")
	var own: bool = Gen4SummaryMemo.is_own(state, mon)
	var first: int = CHARACTER[Gen5Layout.family(data.id)]
	if bool(mon["egg"]):
		var entry: int = first + EGG_AFTER + 2 * int(bool(mon["fateful"])) + int(not own)
		return [_filled(data, mon, texts[entry]), texts[first + EGG_AFTER + 4 + Gen4SummaryMemo.watch(int(mon["friendship"])) - Gen4SummaryMemo.Entry.WATCH]]
	var met: Vector2i = _met(data, mon, own)
	var character: int = Gen4SummaryMemo.character(mon) - Gen4SummaryMemo.Entry.CHARACTER
	return [texts[int(mon["nature"])], _filled(data, mon, texts[met.x], met.y), texts[first + character]]


static func _met(data: GameData, mon: Dictionary, own: bool) -> Vector2i: ## The entry, and the place it names.
	var place: int = int(mon["met_location"])
	var fateful: bool = bool(mon["fateful"])
	var of_n: bool = bool(mon.get("of_n", false))
	var entry: int = Entry.MET
	if place == Place.TRANSFER:
		place = _origin(mon["met_game"])
		entry = Entry.TRAVELLED if place in [Place.HOENN, Place.KANTO, Place.FAR_AWAY] else Entry.ARRIVED
		entry += Entry.FATEFUL_ARRIVED - Entry.ARRIVED if fateful else 0
	elif place == Place.DREAM_RADAR:
		entry = Entry.ARRIVED
	elif place >= Place.EVENT and place <= Place.EVENT_END and _is_event(mon):
		return Vector2i(Entry.EVENT + place - Place.EVENT, place)
	elif fateful:
		entry = Entry.FATEFUL if int(mon["egg_location"]) == 0 else Entry.FATEFUL_HATCHED
	elif int(mon["egg_location"]) != 0:
		entry = Entry.HATCHED if int(mon["egg_location"]) <= Place.GIVERS else Entry.GIFT_HATCHED
	elif of_n and Gen5Layout.family(data.id) == Gen5Layout.SECOND:
		return Vector2i(Entry.OF_N, place)
	elif place == Place.TRADE:
		entry = Entry.TRADED
	return Vector2i(entry + int(not own and not of_n), place)


static func _origin(game: Variant) -> int: ## One from the Poké Transfer says what region it knew.
	if game is String or game is StringName:
		return Place.JOHTO if String(game) in ["heartgold", "soulsilver"] else Place.SINNOH
	return FROM_BEFORE.get(int(game), Place.NOWHERE)


static func _is_event(mon: Dictionary) -> bool: ## `SpecialTransfers`, for a Celebi and the three beasts.
	var shiny: bool = Gen4Mon.is_shiny(mon)
	var species: int = int(mon["species"])
	return bool(mon["fateful"]) and int(mon["egg_location"]) == 0 and (species == CELEBI and not shiny or species in BEASTS and shiny)


static func _filled(data: GameData, mon: Dictionary, text: String, met: int = -1) -> String:
	var place: int = int(mon["met_location"]) if met < 0 else met
	var words: Dictionary = {3: int(mon["met_level"]), 4: place_name(data, place), 8: place_name(data, int(mon["egg_location"]))}
	for row: Array in [[0, "met_date"], [5, "egg_date"]]:
		var date: Array = mon.get(row[1], [0, 0, 0])
		words[row[0]] = "%02d" % (int(date[0]) % 100)
		words[int(row[0]) + 1] = int(date[1])
		words[int(row[0]) + 2] = int(date[2])
	return Gen4Text.filled(text, words)


static func place_name(data: GameData, number: int) -> String:
	for row: Array in PLACES:
		if number >= int(row[0]):
			var names: PackedStringArray = data.gen4_names(row[1])
			if number - int(row[0]) < names.size():
				return names[number - int(row[0])]
			break
	return data.gen4_names(&"locations")[FAR_AWAY]
