class_name Gen4Journal
extends RefCounted

## The last ten days as the key item of that name keeps them in Sinnoh (`journal.c`). The pages are the cartridge's
## own bytes, under `state.extra.journal`, the newest first. Nothing is written before the player was given it.

enum Place {
	NONE, RESTED, LEFT_LAB, USED_PC, BOUGHT, BOUGHT_MUCH, SOLD, SOLD_MUCH, TRADED, TOO_TOUGH, BEAT_LEADER, BEAT_ELITE, BEAT_CHAMPION, ARRIVED, LEFT_CAVE,
	LEFT_BUILDING, GAME_CORNER, SAFARI, ITEM, CUT, FLY, SURF, STRENGTH, DEFOG, ROCK_SMASH, WATERFALL, ROCK_CLIMB, FLASH, TELEPORT, DIG, SWEET_SCENT,
	UNUSED, MILK_DRINK, SOFTBOILED, DUG, BUILT_BASE, TOWER, FACTORY, CASTLE, HALL, ARCADE,
} ## `LOCATION_EVENT_*`
enum Meeting {
	NONE, SINGLE, DOUBLE, MULTI, MIX, MIX_MULTI, GREETED, TRADED, DREW, FRIEND_TRADE, CHATTED, UNION, MIXED_RECORDS, CONTEST, POFFINS, GTS, BATTLE_ROOM,
	SPIN_TRADE, VIDEOS, RANKINGS, DRESS_UP, BOX_DATA, PLAZA_CHAT, TAP_TOY, PLAZA_GAME, FOOTPRINTS, PROFILES, NEWS, PARADE, WIFI_CLUB,
} ## `ONLINE_EVENT_*`
enum Fate { NONE, CAUGHT, DEFEATED }

const KEY: String = "journal"
const FLAG: int = 0x963 ## `FLAG_JOURNAL_ACQUIRED`
const PAGES: int = 10
const PAGE: int = 112
const SIZE: int = PAGES * PAGE
const PLACES_AT: int = 4
const PLACES: int = 4
const MON_AT: int = 20
const TRAINER_AT: int = 24
const MEETINGS_AT: int = 28
const MEETINGS: int = 2
const MEETING: int = 42
const NAMES: Array[Vector2i] = [Vector2i(2, 8), Vector2i(18, 12)] ## Where in a meeting, and how many letters.
const TEN_MINUTES: Array[Array] = [[], [0, 1, 0, 1, 0, 2], [2, 0, 1, 0, 1, 0]] ## Which of three phrases, by [enum Fate] and the minutes of the play time.
const OVERDUE: int = 2 ## Days.

var state: Gen4State
var bytes: PackedByteArray


func _init(game_state: Gen4State) -> void:
	state = game_state
	bytes = Marshalls.base64_to_raw(String(state.extra.get(KEY, "")))
	bytes.resize(SIZE)


static func today(date: Dictionary = Time.get_datetime_dict_from_system()) -> Array[int]: ## `[year from 2000, month, day, weekday]`
	return [int(date.year) - 2000, int(date.month), int(date.day), int(date.weekday)]


func owned() -> bool: ## Johto has none, and another flag there.
	return Gen4Layout.family(state.game) != &"heartgold" and state.flag(FLAG)


func overdue(date: Array[int]) -> bool: ## `Journal_CheckOpenOnContinue`: nobody played yesterday or today, so the pages are shown first.
	if not owned():
		return false
	var last: Dictionary = page(0)
	var ends: Array = [[date[1], date[2]], [last.month, last.day]]
	if ends == [[12, 31], [1, 1]] or ends == [[1, 1], [12, 31]]:
		return absi(date[0] - int(last.year)) >= OVERDUE
	return date[0] != int(last.year) or absi(_day_of(date[1], date[2], date[0]) - _day_of(last.month, last.day, last.year)) >= OVERDUE


static func _day_of(month: int, day: int, year: int) -> int: ## `DayNumberForDate`, from the year's first.
	if month < 1:
		return day
	return (Time.get_unix_time_from_datetime_dict({"year": 2000 + year, "month": month, "day": day}) - Time.get_unix_time_from_datetime_dict({"year": 2000 + year, "month": 1, "day": 1})) / 86400


func open_day(date: Array[int], map: int) -> void: ## `Journal_GetSavedPage` and the title: another day takes a new page and the oldest goes.
	if not owned():
		return
	var title: int = bytes.decode_u32(0)
	var now: int = date[0] | date[1] << 7 | date[3] << 11 | date[2] << 14
	if title & 0x7FFFF == now:
		return
	if title >> 7 & 0xF != 0:
		var blank := PackedByteArray()
		blank.resize(PAGE)
		bytes = blank + bytes.slice(0, SIZE - PAGE)
	bytes.encode_u32(0, now | map << 19)
	_keep()


func _keep() -> void:
	state.extra[KEY] = Marshalls.raw_to_base64(bytes)


static func note(to: Gen4State, kind: Place, about: int = 0, trainer: int = 0) -> void: ## [param about] is a map, the name of a place, a gym or an item.
	var journal := Gen4Journal.new(to)
	if not journal.owned():
		return
	var rows: Array[int] = journal._rows()
	var row: int = kind | (trainer & 0x3FF) << 6 | (about & 0xFFFF) << 16
	match kind:
		Place.TOO_TOUGH, Place.BEAT_LEADER:
			_drop(rows, func(old: int) -> bool: return old & 0x3F == Place.TOO_TOUGH and old >> 16 == about)
		Place.BEAT_ELITE:
			_drop(rows, func(old: int) -> bool: return old & 0x3F == Place.BEAT_ELITE)
		Place.BEAT_CHAMPION:
			pass
		_:
			if not rows.is_empty() and rows.back() == row:
				return
	rows.append(row)
	rows = rows.slice(-PLACES)
	for index: int in PLACES:
		journal.bytes.encode_u32(PLACES_AT + index * 4, rows[index] if index < rows.size() else 0)
	journal._keep()


func _rows() -> Array[int]:
	var out: Array[int] = []
	for index: int in PLACES:
		var row: int = bytes.decode_u32(PLACES_AT + index * 4)
		if row & 0x3F != Place.NONE:
			out.append(row)
	return out


static func _drop(rows: Array[int], which: Callable) -> void:
	var at: int = rows.find_custom(which)
	if at >= 0:
		rows.remove_at(at)


static func meet(to: Gen4State, fate: Fate, species: int, gender: int, part: int) -> void: ## A wild Pokémon, [param part] being the time of day.
	var journal := Gen4Journal.new(to)
	if journal.owned():
		var phrase: int = TEN_MINUTES[fate][to.play_seconds / 600 % 6]
		journal.bytes.encode_u32(MON_AT, fate | (phrase | part << 2 | gender << 6) << 8 | species << 16)
		journal._keep()


static func battle(to: Gen4State, map: int, trainer: int) -> void: ## Won against a trainer nobody will ask about.
	var journal := Gen4Journal.new(to)
	if journal.owned():
		journal.bytes.encode_u32(TRAINER_AT, 1 | trainer << 1 | map << 16)
		journal._keep()


static func join(to: Gen4State, kind: Meeting, names: Array[String] = [], outcome: int = 0) -> void: ## `JournalEntry_SaveOnlineEvent`; what has no names is told once in a row.
	var journal := Gen4Journal.new(to)
	if not journal.owned():
		return
	var rows: Array[PackedByteArray] = []
	for index: int in MEETINGS:
		var from: int = MEETINGS_AT + index * MEETING
		if journal.bytes[from] != Meeting.NONE:
			rows.append(journal.bytes.slice(from, from + MEETING))
	if names.is_empty() and kind not in [Meeting.CONTEST, Meeting.PLAZA_GAME] and not rows.is_empty() and rows.back()[0] == kind:
		return
	var row := PackedByteArray([kind, outcome])
	for index: int in names.size():
		row.resize(NAMES[index].x)
		row.append_array(Gen4Text.encode(names[index].left(NAMES[index].y - 1)))
	row.resize(MEETING)
	rows.append(row)
	rows = rows.slice(-MEETINGS)
	for index: int in rows.size() * MEETING:
		journal.bytes[MEETINGS_AT + index] = rows[index / MEETING][index % MEETING]
	journal._keep()


func written(number: int) -> bool: ## `JournalController_PageExists`
	return number >= 0 and number < PAGES and bytes.decode_u32(number * PAGE) & 0x7C7FF != 0


func page(number: int) -> Dictionary: ## `{year, month, week, day, map, places, mon, trainer, meetings}`
	var at: int = number * PAGE
	var title: int = bytes.decode_u32(at)
	var out: Dictionary = {
		"year": title & 0x7F, "month": title >> 7 & 0xF, "week": title >> 11 & 7, "day": title >> 14 & 0x1F, "map": title >> 19, "places": [], "meetings": [],
	}
	for index: int in PLACES:
		var row: int = bytes.decode_u32(at + PLACES_AT + index * 4)
		if row & 0x3F == Place.NONE:
			break
		out.places.append({"kind": row & 0x3F, "trainer": row >> 6 & 0x3FF, "about": row >> 16})
	var mon: int = bytes.decode_u32(at + MON_AT)
	out["mon"] = {"fate": mon & 0xFF, "phrase": mon >> 8 & 3, "part": mon >> 10 & 0xF, "gender": mon >> 14 & 3, "species": mon >> 16}
	var trainer: int = bytes.decode_u32(at + TRAINER_AT)
	out["trainer"] = {"met": trainer & 1 == 1, "id": trainer >> 1 & 0x7FFF, "map": trainer >> 16}
	for index: int in MEETINGS:
		var from: int = at + MEETINGS_AT + index * MEETING
		if bytes[from] == Meeting.NONE:
			break
		var names: Array = NAMES.map(func(part: Vector2i) -> String: return Gen4Text.decode(bytes.slice(from + part.x, from + part.x + part.y * 2)))
		out.meetings.append({"kind": bytes[from], "result": bytes[from + 1], "names": names})
	return out
