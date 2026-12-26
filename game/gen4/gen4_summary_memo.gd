class_name Gen4SummaryMemo
extends RefCounted

## The notes of a summary about where a Pokémon comes from and what it is like (`sub_02092494`,
## HeartGold's `trainer_memo.c`).

enum Kind {
	MET, MET_TRADED, ARRIVED, HATCHED, HATCHED_TRADED, HATCHED_GIFT, HATCHED_GIFT_TRADED, FATEFUL, FATEFUL_TRADED, FATEFUL_HATCHED, FATEFUL_HATCHED_TRADED,
	RANGER_HATCHED, RANGER_HATCHED_TRADED, LINK_HATCHED, LINK_HATCHED_TRADED, MIGRATED, EGG, EGG_TRADED, FATEFUL_EGG, FATEFUL_EGG_TRADED, RANGER_EGG,
}
enum Entry { NATURE = 24, MET = 49, FLAVOR = 65, NO_FLAVOR = 70, CHARACTER = 71, EGG = 101, WATCH = 105 } ## Of the summary's texts.
enum Slot { YEAR, MONTH, DAY, LEVEL, PLACE, EGG_YEAR, EGG_MONTH, EGG_DAY, EGG_PLACE } ## Of a text's words.
enum Line { NATURE = 1, MET = 2, WATCH = 6 }
const EGG_ENTRIES: Array[int] = [Entry.EGG, Entry.EGG + 1, Entry.EGG + 2, Entry.EGG + 2, Entry.EGG + 3] ## By kind, from [constant Kind.EGG].
const EGGS_MET: Array[int] = [Kind.EGG_TRADED, Kind.FATEFUL_EGG_TRADED] ## They tell where the Egg changed hands.
const WATCHES: Array[int] = [5, 10, 40] ## Most cycles left for each of the first three.
const PLACES: Array = [[3000, &"gift_places"], [2000, &"special_places"], [0, &"locations"]] ## The first number of each bank.
const FAR_AWAY: int = 3002 ## For a place no bank has.
const MYSTERY_ZONE: int = 2012 ## For none.
const PAL_PARK: int = 55
const LINK_TRADE: int = 2001
const LINK_TRADE_EGG: int = 2002
const RANGER: int = 3001
const GIVERS: Array[int] = [2000, LINK_TRADE, 2009, 2010, 2011] ## The Day-Care Couple, a trade, the Traveling Man, Riley and Cynthia.
const JOHTO_GIVERS: Array[int] = [2013, 2014] ## Mr. Pokémon and Primo.
const REGIONS: Dictionary = { ## Where one from Pal Park says it is from, by the game it was met in: a `VERSION_*`, or the name of one of ours.
	1: 2005, 2: 2005, 3: 2005, 4: 2003, 5: 2003, 7: 2004, 8: 2004, 15: 2008, "heartgold": 2004, "soulsilver": 2004,
}
const NOWHERE: int = 2007
const STATS: int = 6


static func is_own(state: Gen4State, mon: Dictionary) -> bool:
	return int(mon["ot_id"]) == state.trainer_id and int(mon["ot_gender"]) == state.gender and String(mon["ot_name"]) == state.player_name


static func kind(mon: Dictionary, own: bool, johto: bool = false) -> Kind: ## `DeterminePokemonStatus`
	if bool(mon.get("egg", false)):
		return _egg_kind(mon, own)
	var out: Kind = _met_kind(mon) if int(mon["egg_location"]) == 0 else _hatched_kind(mon, johto)
	return out if own or out in [Kind.MIGRATED, Kind.ARRIVED] else (out + 1) as Kind


static func _met_kind(mon: Dictionary) -> Kind:
	if int(mon["met_location"]) == PAL_PARK:
		return Kind.MIGRATED
	if bool(mon["fateful"]):
		return Kind.FATEFUL
	return Kind.ARRIVED if int(mon["met_location"]) == LINK_TRADE else Kind.MET


static func _hatched_kind(mon: Dictionary, johto: bool) -> Kind:
	var from: int = int(mon["egg_location"])
	if bool(mon["fateful"]):
		return Kind.LINK_HATCHED if from == LINK_TRADE_EGG else Kind.RANGER_HATCHED if from == RANGER else Kind.FATEFUL_HATCHED
	return Kind.HATCHED_GIFT if from in GIVERS or johto and from in JOHTO_GIVERS else Kind.HATCHED


static func _egg_kind(mon: Dictionary, own: bool) -> Kind:
	if not bool(mon["fateful"]):
		return Kind.EGG if own else Kind.EGG_TRADED
	if not own:
		return Kind.FATEFUL_EGG_TRADED
	return Kind.RANGER_EGG if int(mon["egg_location"]) == RANGER else Kind.FATEFUL_EGG


static func character(mon: Dictionary) -> int: ## The entry for the best of its individual values, the first from a stat its personality picks.
	var ivs: Array = mon["ivs"]
	var best: int = int(mon["personality"]) % STATS
	for turn: int in STATS:
		var stat: int = (int(mon["personality"]) + turn) % STATS
		if int(ivs[stat]) > int(ivs[best]):
			best = stat
	return Entry.CHARACTER + best * 5 + int(ivs[best]) % 5


static func flavor(mon: Dictionary) -> int:
	var liked: int = Gen4SummaryRules.liked_flavor(mon)
	return Entry.NO_FLAVOR if liked == Gen4SummaryRules.FLAVORS else Entry.FLAVOR + liked


static func watch(cycles: int) -> int: ## What an Egg does; its friendship counts the cycles it has left.
	for index: int in WATCHES.size():
		if cycles <= WATCHES[index]:
			return Entry.WATCH + index
	return Entry.WATCH + WATCHES.size()


static func character_line(which: Kind) -> int:
	match which:
		Kind.MET, Kind.MET_TRADED, Kind.ARRIVED, Kind.MIGRATED:
			return 6
		Kind.FATEFUL, Kind.FATEFUL_TRADED:
			return 7
		Kind.HATCHED, Kind.HATCHED_TRADED, Kind.HATCHED_GIFT, Kind.HATCHED_GIFT_TRADED:
			return 8
	return 9 ## Which leaves no room for what it likes to eat.


## `[line from 1, entry]` for each text of the notes, in the order they are written. Johto's leave out what it likes to eat.
static func entries(mon: Dictionary, which: Kind, flavors: bool = true) -> Array[Vector2i]:
	if which >= Kind.EGG:
		return [Vector2i(1, EGG_ENTRIES[which - Kind.EGG]), Vector2i(Line.WATCH, watch(int(mon["friendship"])))]
	var line: int = character_line(which)
	var out: Array[Vector2i] = [Vector2i(Line.NATURE, Entry.NATURE + Gen4Mon.nature(mon)), Vector2i(Line.MET, Entry.MET + which), Vector2i(line, character(mon))]
	if flavors and line < 9:
		out.append(Vector2i(line + 1, flavor(mon)))
	return out


## The words of the texts by [enum Slot], ready for [method Gen4Text.filled].
static func words(data: GameData, mon: Dictionary, which: Kind) -> Dictionary:
	var out: Dictionary = {Slot.LEVEL: int(mon["met_level"])}
	var met: int = region(mon["met_game"]) if which == Kind.MIGRATED else int(mon["met_location"])
	_date(data, out, Slot.YEAR, mon["met_date"])
	out[Slot.PLACE] = place(data, met)
	var changed: bool = which in EGGS_MET
	_date(data, out, Slot.EGG_YEAR, mon["met_date" if changed else "egg_date"])
	out[Slot.EGG_PLACE] = place(data, int(mon["met_location" if changed else "egg_location"]))
	return out


static func _date(data: GameData, out: Dictionary, first: int, date: Array) -> void: ## Year, month and day in the three slots from [param first].
	var months: PackedStringArray = data.gen4_names(&"month_names")
	var month: int = int(date[1]) if int(date[1]) in range(1, 13) else 1
	out[first] = "%02d" % (int(date[0]) % 100)
	out[first + 1] = months[month - 1] if month <= months.size() else ""
	out[first + 2] = int(date[2])


static func place(data: GameData, number: int) -> String: ## `StringTemplate_SetMetLocationName`
	if number == 0:
		return place(data, MYSTERY_ZONE)
	for row: Array in PLACES:
		if number >= int(row[0]):
			var names: PackedStringArray = data.gen4_names(row[1])
			if number - int(row[0]) < names.size():
				return names[number - int(row[0])]
			break
	return place(data, FAR_AWAY) if number != FAR_AWAY else ""


static func region(game: Variant) -> int:
	return REGIONS.get(int(game) if game is float else String(game) if game is StringName else game, NOWHERE)
