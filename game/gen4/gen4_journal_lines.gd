class_name Gen4JournalLines
extends RefCounted

## What a page of the Journal says (`journal_printer.c`). Entries are named by their place in Platinum's bank, of
## which Diamond's lacks what came later.

const Place = Gen4Journal.Place
const Meeting = Gen4Journal.Meeting
const BANKS: Dictionary[StringName, int] = {&"diamond": 322, &"platinum": 366}
const GYMS: Dictionary[StringName, int] = {&"diamond": 331, &"platinum": 378}
const TIMES: Dictionary[StringName, int] = {&"diamond": 550, &"platinum": 608}
const PLAZA_GAMES: int = 651
enum Entry {
	STARTED, DATE, SUNDAY, GOT_THROUGH = 22, DEPARTED, EXITED, CAUGHT = 49, WAS_CAUGHT, CAUGHT_MALE, CAUGHT_FEMALE, WAS_DEFEATED, DEFEATED, DEFEATED_MALE,
	DEFEATED_FEMALE, BATTLED, BEAT_SHORT, BEAT, MET_LONG,
}
const PLACES: Array[int] = [ ## By [enum Gen4Journal.Place].
	0, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 24, 30, 31, 34, 35, 36, 37, 38, 43, 40, 41, 42, 39, 46, 44, 45, 0, 48, 47, 32, 33, 25, 26, 27, 28, 29,
]
const MEETINGS: Array[int] = [ ## By [enum Gen4Journal.Meeting]; a battle's three outcomes follow each other.
	0, 62, 65, 68, 71, 74, 77, 78, 79, 80, 81, 82, 85, 87, 88, 89, 94, 86, 90, 91, 92, 93, 95, 96, 97, 98, 99, 100, 101, 102,
]
const BATTLES: Array[int] = [Meeting.SINGLE, Meeting.DOUBLE, Meeting.MULTI, Meeting.MIX, Meeting.MIX_MULTI, Meeting.UNION]
const LATER: Array[Vector2i] = [Vector2i(94, 4), Vector2i(87, 1), Vector2i(30, 5)] ## From each entry on, as many fewer in Diamond's bank.
const LATEST: Vector2i = Vector2i(Place.BUILT_BASE, Meeting.BATTLE_ROOM) ## The last of either kind that Diamond knows.
const WORKS: Array[int] = [47, 64, 49] ## Places that are left like a building and gone through like a cave.
const EXITED: Array[int] = [90, 92, 93, 95, 96, 97, 98, 100, 102, 105, 80, 107] ## `sMapsInfo`, those with an article of their own.
const TRAINER_LENGTHS: Array[int] = [14, 16, 19] ## The longest names together that each phrase has room for.
const MALE: int = 0
const FEMALE: int = 1

const ROW: int = 16
const MON_ROW: int = 5
const TRAINER_ROW: int = 6
const MEETING_ROW: int = 7

var data: GameData
var state: Gen4State
var family: StringName
var _texts: PackedStringArray


func _init(game_data: GameData, game_state: Gen4State) -> void:
	data = game_data
	state = game_state
	family = Gen4Layout.family(data.id)
	_texts = data.gen4_text(BANKS[family])


func _entry(number: int) -> String:
	if family == &"diamond":
		for later: Vector2i in LATER:
			if number >= later.x:
				number -= later.y
	return _texts[number]


func heading(page: Dictionary) -> Array[String]: ## The date, and the day of the week.
	return [Gen4Text.filled(_entry(Entry.DATE), {0: _name(&"month_names", int(page.month) - 1), 1: str(page.day)}), _entry(Entry.SUNDAY + int(page.week))]


func rows(page: Dictionary) -> Dictionary[int, String]: ## By the line they stand on.
	var out: Dictionary[int, String] = {0: Gen4Text.filled(_entry(Entry.STARTED), {0: _map_name(page.map)})}
	for index: int in page.places.size():
		out[index + 1] = _place(page.places[index])
	if page.mon.fate != Gen4Journal.Fate.NONE:
		out[MON_ROW] = _mon(page.mon)
	if page.trainer.met:
		out[TRAINER_ROW] = _trainer(page.trainer)
	for index: int in page.meetings.size():
		out[MEETING_ROW + index] = _meeting(page.meetings[index])
	return out


func _name(names: StringName, index: int) -> String:
	if Gen4Pics.is_added(index):
		return Gen4Records.species_name(data, index) if names == &"species_names" else String(data.trainer(index).get("name", ""))
	var all: PackedStringArray = data.gen4_names(names)
	return all[index] if index >= 0 and index < all.size() else ""


func _map_name(map: int) -> String:
	return _name(&"locations", int(data.world_map_header(0, map).get("label", 0)))


func _place(row: Dictionary) -> String:
	var kind: int = row.kind
	var about: int = row.about
	if kind >= PLACES.size() or family == &"diamond" and kind > LATEST.x:
		return ""
	var number: int = PLACES[kind]
	var words: Dictionary = {0: _map_name(about)}
	match kind:
		Place.TOO_TOUGH, Place.BEAT_LEADER:
			words = {0: data.gen4_text(GYMS[family])[about], 1: _name(&"trainer_names", row.trainer)}
		Place.BEAT_ELITE, Place.BEAT_CHAMPION:
			words[0] = _name(&"trainer_names", row.trainer)
		Place.LEFT_CAVE:
			words[0] = _name(&"locations", about)
			number = Entry.DEPARTED if about in WORKS else Entry.GOT_THROUGH
		Place.LEFT_BUILDING:
			words[0] = _name(&"locations", about)
			number = Entry.EXITED if about in EXITED else Entry.DEPARTED
		Place.ITEM:
			words[0] = Gen4Records.item_text(data, about, &"item_names")
	return Gen4Text.filled(_entry(number), words)


func _mon(row: Dictionary) -> String:
	var numbers: Array = [Entry.CAUGHT, Entry.WAS_CAUGHT, Entry.CAUGHT_MALE, Entry.CAUGHT_FEMALE]
	if row.fate == Gen4Journal.Fate.DEFEATED:
		numbers = [Entry.WAS_DEFEATED, Entry.DEFEATED, Entry.DEFEATED_MALE, Entry.DEFEATED_FEMALE]
	var which: int = row.phrase
	if which > 1:
		which = {MALE: 2, FEMALE: 3}.get(row.gender, 0)
	return Gen4Text.filled(_entry(numbers[which]), {0: _name(&"species_names", row.species), 1: data.gen4_text(TIMES[family])[row.part]})


func _trainer(row: Dictionary) -> String:
	var place: String = _map_name(row.map)
	var who: Dictionary = Gen4BattleSetup.trainer(data, {"rival_name": state.rival_name}, row.id)
	var name: String = who.get("name", "")
	var rival: bool = int(who.get("class", 0)) in Gen4BattleSetup.RIVAL_CLASSES[family]
	var length: int = place.length() + (name.length() if rival else _stored_length(row.id))
	var number: int = Entry.BATTLED
	for longest: int in TRAINER_LENGTHS:
		number += int(length > longest)
	return Gen4Text.filled(_entry(number), {0: place, 1: name})


func _stored_length(trainer: int) -> int: ## Most trainers' names are packed, and the games count the codes, not the letters.
	var bank: PackedByteArray = data.gen4_files().member(&"msg", Gen4Records.bank_number(data.id, &"trainer_names"))
	return bank.decode_u32(8 + trainer * 8) - 1 if trainer >= 0 and bank.size() >= 4 and trainer < bank.decode_u16(0) else 0


func _meeting(row: Dictionary) -> String:
	var kind: int = row.kind
	if kind >= MEETINGS.size() or family == &"diamond" and kind > LATEST.y:
		return ""
	var number: int = MEETINGS[kind]
	var words: Dictionary = {0: row.names[0], 1: row.names[1]}
	if kind in BATTLES:
		number += int(row.result) >> 2 & 0x1F
	match kind:
		Meeting.FRIEND_TRADE: words[0] = row.names[1]
		Meeting.CONTEST: words[0] = str(row.result)
		Meeting.PLAZA_GAME: words[0] = data.gen4_text(PLAZA_GAMES)[row.result]
	return Gen4Text.filled(_entry(number), words)
