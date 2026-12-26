class_name Gen4HeartGoldPhoneScripts
extends RefCounted

## What a call is about (`phone_scripts_*.c`): the way it is told and, for those told by a table, which row of
## `table/phone_calls`. Choosing may change flags and what was promised, as the cartridge does.

enum Way { PLAIN, LIVELY, VARIED, BILL, MOTHER, OAK, DAY_CARE_LADY, DAY_CARE_MAN, BUENA, BUENA_CALLS, FRIEND, FRIEND_CALLS, KURT, LEADER, LEADER_CALLS, BAOBA }
enum About { ANYTHING, SCRIPT = 2, TRIGGER = 3 } ## `isScriptedCall`
enum When { NEVER = 0, FIGHT = 2, SET_HOUR, CONTEST_DAYS, TAKEOVER, EVER, STILL_WAITS, STILL_HOLDS, NOBODY = 0xFF } ## `PHONECALLGENERIC_*`
enum Change { NOTHING, OTHER_FLAG, FLAG, FIGHT, GIFT, WORD } ## `PHONESCRIPTTYPE_*`

const TOWER_FREED: int = 0xC6
const HIDEOUT_CLEARED: int = 0xCA
const TAKEOVER: int = 0x99B
const CONTEST: int = 0x996
const CLEARED: int = 0x964
const TALKED_TO_MOTHER: int = 0xA7
const RIVAL_NAMED: int = 0x79
const JOHTO_DONE: int = 0x987
const ALL_DONE: int = 0x988
const DAY_CARE_CALLS: int = 0x992
const EVERSTONE: int = 0x11A
const HATCHED: int = 0x983
const TOLD_OF_POKERUS: int = 0x65
const TICKET: int = 0xF2
const VERMILION: int = 0x9B5
const NEWS: int = 0x998 ## The juggler has heard of what the player did last.
const PARK: int = 96 ## `MAP_NATIONAL_PARK`
const CONTEST_DAYS: Array[int] = [2, 4, 6]
const CALLS: int = 6 ## Bytes of a row of `table/phone_calls` and of `table/phone_chances`.
const CHANCES: int = 8 ## Rows of the latter for calling and for being called.
const ELM_WAITS: Dictionary[int, int] = {0xEE: 8, 0x79: 9, 0x9F: 10, 0x70: 11} ## What has not happened yet, the first of them deciding.
const SAFARI_STAGE: int = 0x4057
const SAFARI_STAGES: Dictionary[int, Vector2i] = {142: Vector2i(4, 0), 143: Vector2i(7, 1), 144: Vector2i(7, 1), 145: Vector2i(7, 4), 146: Vector2i(7, 4)} ## The next stage, and how much more may be set up.
const MOST_SAFARI: int = 4
enum { MARSH = 13, RISING = 7, FOG = 3, PLAIN = 2 }
const BADGES: int = 16
const EVENING: int = 17

var who: int
var incoming: bool
var about: int
var asked: int ## The one asked for.
var map: int ## Where the player is.
var hour: Gen4HeartGoldPhoneBook.Hour
var clock_hour: int
var weekday: int
var below: Callable ## Draws a number below another.
var state: Gen4State
var book: Gen4HeartGoldPhoneBook
var _files: Gen4Files


## [param now] is the clock's `{hour, weekday}`, [param random] draws a number below another.
func _init(phone_book: Gen4HeartGoldPhoneBook, game_state: Gen4State, where: int, now: Dictionary, random: Callable) -> void:
	book = phone_book
	state = game_state
	map = where
	clock_hour = int(now["hour"])
	weekday = int(now["weekday"])
	hour = Gen4HeartGoldPhoneBook.hour_of(clock_hour)
	below = random
	if book != null:
		_files = book.data.gen4_files()


func call_from(caller: int, why: int, which: int) -> Vector2i: ## Somebody calls the player.
	return _choose(caller, true, why, which)


func call_to(contact: int) -> Vector2i:
	return _choose(contact, false, About.ANYTHING, 0)


func _choose(contact: int, calls: bool, why: int, which: int) -> Vector2i: ## A [enum Way] and a row.
	who = contact
	incoming = calls
	about = why
	asked = which
	match book.kind(who):
		Gen4HeartGoldPhoneBook.Kind.ANYBODY: return _anybody()
		Gen4HeartGoldPhoneBook.Kind.MOTHER: return _mother()
		Gen4HeartGoldPhoneBook.Kind.ELM: return _plain(_elm())
		Gen4HeartGoldPhoneBook.Kind.OAK: return _oak()
		Gen4HeartGoldPhoneBook.Kind.KURT: return _plain(83) if here() else Vector2i(Way.KURT, 0)
		Gen4HeartGoldPhoneBook.Kind.BIKE_SHOP: return _plain(84 if here() else 85)
		Gen4HeartGoldPhoneBook.Kind.KENJI: return _plain(_kenji())
		Gen4HeartGoldPhoneBook.Kind.BILL: return _plain(93) if incoming else _plain(92) if here() else Vector2i(Way.BILL, 0)
		Gen4HeartGoldPhoneBook.Kind.DAY_CARE_MAN: return _plain(96 if state.flag(DAY_CARE_CALLS) else 95) if incoming else Vector2i(Way.DAY_CARE_MAN, 0)
		Gen4HeartGoldPhoneBook.Kind.DAY_CARE_LADY: return _plain(97) if here() else Vector2i(Way.DAY_CARE_LADY, 0)
	return _choose_late()


func _choose_late() -> Vector2i: ## The other half of them.
	match book.kind(who):
		Gen4HeartGoldPhoneBook.Kind.BUENA: return _buena()
		Gen4HeartGoldPhoneBook.Kind.FRIEND: return Vector2i(Way.FRIEND_CALLS, 0) if incoming else _plain(102 - state.gender) if here() else Vector2i(Way.FRIEND, 0)
		Gen4HeartGoldPhoneBook.Kind.LEADER: return Vector2i(Way.LEADER_CALLS if incoming else Way.LEADER, 0)
		Gen4HeartGoldPhoneBook.Kind.BAOBA: return _baoba()
		Gen4HeartGoldPhoneBook.Kind.IRWIN: return _plain(_irwin())
	return _plain(0)


static func _plain(row: int) -> Vector2i:
	return Vector2i(Way.PLAIN, row)


func here() -> bool: ## The player calls somebody from where they are.
	return book.map(who) == map


func on_air() -> bool:
	return airs(clock_hour)


static func airs(hour_now: int) -> bool: ## Buena sits before her microphone (`sub_02095FF8`).
	return hour_now % 3 == 2


# --- Trainers --------------------------------------------------------------------------------------------------

func _anybody() -> Vector2i: ## `PhoneScriptGeneric_GetScriptIdInternal`: the first row that will do, or else the last tried.
	if not incoming and here():
		return _plain(book.here_script(who))
	var rows: PackedByteArray = _files.member(&"table/phone_chances")
	var last := Vector2i.ZERO
	for index: int in CHANCES:
		var at: int = ((who * 2 + int(incoming)) * CHANCES + index) * CALLS
		if rows[at] in [When.NEVER, When.NOBODY]:
			break
		last = Vector2i(rows.decode_u16(at + 2), rows.decode_u16(at + 4))
		if _suits(rows[at], last) and int(below.call(100)) <= rows[at + 1]:
			break
	return last


func _suits(when: int, told: Vector2i) -> bool:
	match when:
		When.FIGHT:
			var free: bool = not Gen4HeartGoldPhoneBook.seeks(state, who) and Gen4HeartGoldPhoneBook.gift(state, who) == 0
			return free and (state.flag(TOWER_FREED) or told.x != Way.PLAIN or changes(told.y).x != Change.FIGHT)
		When.SET_HOUR: return state.flag(TOWER_FREED) and suits_now()
		When.CONTEST_DAYS: return weekday in CONTEST_DAYS
		When.TAKEOVER: return state.flag(TAKEOVER)
		When.STILL_WAITS: return state.flag(TOWER_FREED) and not _at_contest() and Gen4HeartGoldPhoneBook.seeks(state, who)
		When.STILL_HOLDS: return not _at_contest() and Gen4HeartGoldPhoneBook.gift(state, who) != 0
	return true


func suits_now() -> bool: ## It is the day and the hour somebody likes to battle.
	return weekday == book.weekday(who) and hour == book.hour(who)


func _at_contest() -> bool:
	return book.map(who) == PARK and state.flag(CONTEST)


func changes(row: int) -> Vector3i: ## What a row of `table/phone_calls` does beside being told: a [enum Change] and its two numbers.
	var calls: PackedByteArray = _files.member(&"table/phone_calls")
	var bits: int = calls.decode_u16(row * CALLS + 2)
	return Vector3i(bits & 0xF, bits >> 4, calls.decode_u16(row * CALLS + 4))


func line(row: int, gender: int) -> int:
	return _files.member(&"table/phone_calls")[row * CALLS + gender]


# --- Those with a story ----------------------------------------------------------------------------------------

func _mother() -> Vector2i:
	if about == About.SCRIPT:
		state.set_flag(TALKED_TO_MOTHER)
		return Vector2i(Way.MOTHER, 0)
	if here():
		return _plain(23)
	if incoming:
		return _plain(asked)
	if not state.flag(RIVAL_NAMED):
		return _plain(25)
	return Vector2i(Way.MOTHER, 0) if state.flag(TALKED_TO_MOTHER) else _plain(26)


func _elm() -> int:
	if incoming:
		return asked + 2 if about == About.SCRIPT else asked
	if here():
		return 1
	for flag: int in ELM_WAITS:
		if not state.flag(flag):
			return ELM_WAITS[flag]
	var badges: int = state.badge_count()
	var of_egg: int = 12 if not state.flag(HATCHED) else 13
	if badges < 7:
		return 14 + int(below.call(2)) if state.flag(HATCHED) and state.flag(EVERSTONE) else of_egg
	if state.flag(TAKEOVER):
		return 16
	if badges < 8:
		return 17
	if not state.flag(CLEARED):
		return 18
	if not state.flag(TICKET):
		return 19
	return 20 + int(below.call(3 if state.flag(TOLD_OF_POKERUS) else 2)) if state.flag(EVERSTONE) else of_egg


func _oak() -> Vector2i:
	if about == About.SCRIPT:
		return _plain(82)
	if incoming:
		return _plain(68 + clampi(Gen4FieldRecords.count(_files, state.dex_caught, false) / 50, 1, 9))
	if here():
		return _plain(68)
	if state.flag(ALL_DONE):
		return _plain(81)
	if state.flag(JOHTO_DONE) and not has_national():
		return _plain(80)
	return Vector2i(Way.OAK, 0)


func has_national() -> bool:
	return national(state)


static func national(of: Gen4State) -> bool:
	return bool((of.extra.get("dex", {}) as Dictionary).get("national", false))


func _kenji() -> int: ## He trains for some days, then for one is to be fought.
	if here():
		return 86
	var gear: Dictionary = Gen4HeartGoldPhoneBook.gear(state)
	var days: int = int(gear.get("kenji_days", 0))
	if days > 0:
		return 88 if days == 1 else 87
	var ready: bool = bool(gear.get("kenji_ready", false))
	if ready and not Gen4HeartGoldPhoneBook.seeks(state, Gen4HeartGoldPhoneBook.KENJI):
		return 87
	if clock_hour >= EVENING:
		return 91
	if not ready:
		gear["kenji_ready"] = true
		Gen4HeartGoldPhoneBook.seek(state, Gen4HeartGoldPhoneBook.KENJI)
	return 90 if hour == Gen4HeartGoldPhoneBook.Hour.DAY else 89


func _buena() -> Vector2i:
	if state.flag(TAKEOVER):
		return _plain(99)
	if incoming:
		return Vector2i(Way.BUENA_CALLS, 0)
	return _plain(100) if on_air() else _plain(98) if here() else Vector2i(Way.BUENA, 0)


func _baoba() -> Vector2i: ## What may be set up in the Safari Zone grows with his calls.
	if about == About.SCRIPT:
		return _plain(141)
	if not incoming:
		return _plain(140 if here() else 147 + state.variable(SAFARI_STAGE))
	if asked == 0:
		return Vector2i(Way.BAOBA, 0)
	if not SAFARI_STAGES.has(asked):
		return _plain(154)
	var stage: Vector2i = SAFARI_STAGES[asked]
	var safari: Dictionary = state.extra.get_or_add("safari", {})
	safari["unlocked"] = mini(int(safari.get("unlocked", 0)) + stage.y, MOST_SAFARI)
	if stage.y == 1:
		safari["since"] = state.play_seconds / 60
	state.set_variable(SAFARI_STAGE, stage.x)
	return _plain(asked)


func _irwin() -> int:
	if not incoming:
		return 156 if state.flag(TAKEOVER) else 172 + int(below.call(3))
	var news: int = _news() if state.flag(NEWS) else 0
	state.set_flag(NEWS, false)
	if news != 0:
		return news
	if not _badge(PLAIN):
		return 169
	return 170 if state.badge_count() < BADGES else 171


func _news() -> int: ## `ov101_021F42E4`: the last great deed decides; most are told once, by a flag of their own.
	var deeds: Array[Array] = [
		[state.badge_count() >= BADGES, 0x9A4, 168], [_badge(MARSH), 0x9A3, 167], [state.flag(0xF9), 0x9A2, 166], [state.flag(0x87), 0x9A1, 165],
		[state.flag(VERMILION), 0, 164], [state.flag(CLEARED), 0x9A5, 163], [_badge(RISING), 0, 162], [state.flag(TOWER_FREED), 0, 161],
		[state.flag(HIDEOUT_CLEARED), 0x9A0, 160], [state.flag(0x96A), 0x99F, 159], [_badge(FOG), 0, 158], [_badge(PLAIN), 0, 157],
	]
	for deed: Array in deeds:
		if deed[0]:
			var told: int = deed[1]
			if told == 0:
				return deed[2]
			if state.flag(told):
				return 0
			state.set_flag(told)
			return deed[2]
	return 0


func _badge(number: int) -> bool:
	return state.badges >> number & 1 != 0
