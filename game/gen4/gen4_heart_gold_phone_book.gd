class_name Gen4HeartGoldPhoneBook
extends RefCounted

## Everybody there is to call (`pmtel_book.dat`), what the Pokégear's list shows of them and in which order, and what
## they promised: another battle or a present (`PhoneCallPersistentState_PhoneRematches_*`, kept in `extra.gear`).

enum Kind { ANYBODY, MOTHER, ELM, OAK, KURT, BIKE_SHOP, KENJI, BILL, DAY_CARE_MAN, DAY_CARE_LADY, BUENA, FRIEND, LEADER, BAOBA, IRWIN }
enum Sort { TITLE, ALPHABET, PLACE }
enum Hour { MORNING, DAY, NIGHT } ## `TIMEOFDAY_WILD_*`

const COUNT: int = 75
const NOBODY: int = 0xFF
const MOTHER: int = 0
const ELM: int = 1
const OAK: int = 2
const DAY_CARE_MAN: int = 6
const BUENA: int = 8
const BILL: int = 9
const BIKE_SHOP: int = 15
const KENJI: int = 16
const BAOBA: int = 24
const HEAD: int = 4
const ROW: int = 20
const RANKS: int = 16 ## Where a row has its places in the four orders.
const OWN_TITLES: Vector2i = Vector2i(200, 38) ## The mother's class, which is not said; the message of the one after it.
const TITLES: int = 271
const CLASS_LINE: int = 29
const DAWN: int = 4
const DAY: int = 10
const DUSK: int = 20
const REMATCHES: int = 6 ## Trainers in a row of `table/phone_rematches`.
const SKIPPED: int = 0xFFFF
const REMATCH_FLAGS: int = 0x97B ## With the number of a rematch: how strong a trainer may come by now.

var data: GameData
var _files: Gen4Files
var _book: PackedByteArray


func _init(game_data: GameData) -> void:
	data = game_data
	_files = data.gen4_files()
	_book = _files.member(&"pmtel_book.dat")


static func hour_of(hour: int) -> Hour: ## `GF_RTC_GetTimeOfDayWildParamByHour`
	if hour < DAWN or hour >= DUSK:
		return Hour.NIGHT
	return Hour.MORNING if hour < DAY else Hour.DAY


func _byte(who: int, at: int) -> int:
	return _book[HEAD + who * ROW + at]


func _half(who: int, at: int) -> int:
	return _book.decode_u16(HEAD + who * ROW + at)


func kind(who: int) -> Kind:
	return _byte(who, 1) as Kind


func class_id(who: int) -> int:
	return _byte(who, 3)


func trainer(who: int) -> int:
	return _half(who, 4)


func map(who: int) -> int:
	return _half(who, 6)


func here_script(who: int) -> int: ## What is said when the player calls from the same map.
	return _half(who, 10)


func greeting(who: int) -> int: ## A row of `table/phone_greetings`, or [constant NOBODY].
	return _byte(who, 12)


func weekday(who: int) -> int: ## When another battle suits them.
	return _byte(who, 13)


func hour(who: int) -> int: ## An [enum Hour] of that day.
	return _byte(who, 14)


func group(who: int) -> int: ## Of the three that ring more or less often.
	return _byte(who, 15)


func texts(who: int) -> PackedStringArray:
	return data.gen4_text(_files.member(&"table/phone_texts").decode_u16(who * 2))


func name_of(who: int) -> String: ## `PhoneContact_GetName`
	return texts(who)[0]


func title_of(who: int) -> String: ## `PhoneContact_GetClass`
	var number: int = class_id(who)
	var lines: PackedStringArray = data.gen4_text(TITLES)
	if number == OWN_TITLES.x:
		return ""
	if number > OWN_TITLES.x:
		return lines[OWN_TITLES.y + number - OWN_TITLES.x - 1]
	return Gen4Text.filled(lines[CLASS_LINE], {0: data.gen4_names(&"trainer_classes")[number]})


func ranks(numbers: Array[int], by: Sort) -> Array[int]:
	var out: Array[int] = []
	for who: int in numbers:
		out.append(_byte(who, RANKS + by))
	return out


static func sorted(numbers: Array[int], ranked: Array[int]) -> Array[int]: ## `PokegearPhone_SortList`: lower ranks first, two alike being turned over as its exchanges do.
	var out: Array[int] = numbers.duplicate()
	var keys: Array[int] = ranked.duplicate()
	for first: int in out.size():
		for other: int in range(out.size() - 1, first, -1):
			if keys[other] < keys[first]:
				var number: int = out[first]
				var key: int = keys[first]
				out[first] = out[other]
				keys[first] = keys[other]
				out[other] = number
				keys[other] = key
	return out


static func moved(numbers: Array[int], from: int, to: int) -> Array[int]:
	var out: Array[int] = numbers.duplicate()
	var who: int = out[from]
	out.remove_at(from)
	out.insert(to, who)
	return out


# --- What was promised -----------------------------------------------------------------------------------------

static func gear(state: Gen4State) -> Dictionary:
	return state.extra.get_or_add("gear", {"cards": 0, "numbers": [], "triggers": {}, "maps": 0})


static func numbers(state: Gen4State) -> Array[int]:
	var out: Array[int] = []
	out.assign((gear(state)["numbers"] as Array).map(func(who: Variant) -> int: return int(who)))
	return out


static func seeks(state: Gen4State, who: int) -> bool: ## Waits for another battle.
	return bool((gear(state).get("rematches", {}) as Dictionary).get(who, false))


static func seek(state: Gen4State, who: int, on: bool = true) -> void:
	var waiting: Dictionary = gear(state).get_or_add("rematches", {})
	if on:
		waiting[who] = true
	else:
		waiting.erase(who)


static func gift(state: Gen4State, who: int) -> int: ## The item somebody holds for the player, or 0.
	return int((gear(state).get("gifts", {}) as Dictionary).get(who, 0))


static func promise(state: Gen4State, who: int, item: int) -> void:
	(gear(state).get_or_add("gifts", {}) as Dictionary)[who] = item


## `PhoneBookTrainerGetRematchInfo`: the trainer somebody who waits comes back as, or 0.
func rematch(state: Gen4State, who: int, now: Hour) -> int:
	if who >= COUNT or not seeks(state, who) or who == KENJI and now != Hour.DAY:
		return 0
	var sets: PackedByteArray = _files.member(&"table/phone_rematches")
	for at: int in range(0, sets.size(), REMATCHES * 2):
		if sets.decode_u16(at) == trainer(who):
			var row: Array[int] = []
			for index: int in REMATCHES:
				row.append(sets.decode_u16(at + index * 2))
			var next: int = next_of(row, func(number: int) -> bool: return Gen4FieldSight.beaten(state, number), state.flag)
			return row[next]
	return 0


func awaits(state: Gen4State, place: int) -> bool: ## `PokegearMap_MapHasPhoneRematchOrGift`: whether an ordinary trainer of map [param place] wants a battle or holds something.
	return numbers(state).any(func(who: int) -> bool:
		return map(who) == place and kind(who) == Kind.ANYBODY and (rematch(state, who, Hour.DAY) != 0 or gift(state, who) != 0))


## `GetIndexOfFirstUnbeatenRematch`, then `CheckUnlockedRematchGroup`. [param beaten] is asked of a trainer, [param flag] of a flag.
static func next_of(row: Array[int], beaten: Callable, flag: Callable) -> int:
	var next: int = row.size() - 1
	for index: int in range(1, row.size()):
		if row[index] == 0:
			next = index - 1
			break
		if row[index] != SKIPPED and not beaten.call(row[index]):
			next = index
			break
	if next == 0 or flag.call(REMATCH_FLAGS + next):
		return next
	for index: int in range(next - 1, 0, -1):
		if row[index] != SKIPPED:
			return index
	return 0
