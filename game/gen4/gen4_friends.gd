class_name Gen4Friends
extends RefCounted
## The Pal Pad's list (`wifi_list.c`, `WiFiList`): the player's own account, whom they registered and what was
## played with them. It stays in the cartridge's own bytes, under `state.extra.friends`.

enum Kind { NOBODY, LOGIN, CODE, MET } ## What the account library knows a friend by (`DWC_ACC_FRIENDDATA_*`).
enum Told { NEW, WRONG, KNOWN } ## `ov64_0222E09C`: what becomes of a code.

const KEY: String = "friends"
const MOST: int = 32
const USER: int = 0x40 ## `DWCUserData`
const PROFILE_AT: int = 0x1C
const GAME_AT: int = 0x24
const GAME: int = 0x4144414A ## `ADAJ`, the same in the five games.
const TOKEN: int = 12 ## `DWCFriendData`
const KIND_SHIFT: int = 11
const RECORDS_AT: int = 0x1C0
const RECORD: Dictionary = {&"diamond": 0x30, &"platinum": 0x38, &"heartgold": 0x38}
const LETTERS: int = 8 ## Of either name, the end among them.
const GIVEN_AT: int = 0x10
const FIELDS: Dictionary = { ## Offset and size; Diamond has nothing past the look.
	"group": [0x20, 4], "wins": [0x24, 2], "losses": [0x26, 2], "trades": [0x28, 2], "year": [0x2A, 2], "month": [0x2C, 1], "day": [0x2D, 1],
	"gender": [0x2E, 1], "look": [0x2F, 1], "poffins": [0x30, 2], "plaza_0": [0x32, 2], "plaza_1": [0x34, 2], "plaza_2": [0x36, 2],
}
const UNMET: int = 2 ## The gender of whom the player has not played with.
const CHECK: int = 0x7F
const POLYNOMIAL: int = 7
const DIGITS: int = 12
const STATS: String = "friend_stats" ## Under `state.extra.frontier`: `BattleFrontierStats.wfcStats`.
const STAT_COUNT: int = 32
const ACTIVE: Vector2i = Vector2i(100, 112) ## Of the player's own numbers, those with a bit for each friend: two for each facility.

var bytes: PackedByteArray
var _state: Gen4State
var _size: int


func _init(state: Gen4State, family: StringName) -> void:
	_state = state
	_size = RECORD[family]
	if state.extra.has(KEY):
		bytes = Marshalls.base64_to_raw(String(state.extra[KEY]))
		return
	bytes.resize(length(family))
	for friend: int in MOST:
		_forget(friend)


static func length(family: StringName) -> int:
	return RECORDS_AT + MOST * int(RECORD[family])


static func is_used(from: PackedByteArray) -> bool: ## Somebody is in it, or the player has a code of their own.
	return from.decode_u32(PROFILE_AT) != 0 or range(MOST).any(func(friend: int) -> bool: return from.decode_u32(USER + friend * TOKEN) >> KIND_SHIFT & 3 != Kind.NOBODY)


func keep() -> void:
	_state.extra[KEY] = Marshalls.raw_to_base64(bytes)


func _forget(friend: int) -> void:
	bytes.encode_u16(_record(friend), Gen4Text.EOS)
	bytes.encode_u16(_record(friend) + GIVEN_AT, Gen4Text.EOS)
	bytes[_record(friend) + int(FIELDS["gender"][0])] = UNMET


func _record(friend: int) -> int:
	return RECORDS_AT + friend * _size


func is_known(friend: int) -> bool: ## `DWC_IsValidFriendData`
	return _kind(friend) != Kind.NOBODY


func _kind(friend: int) -> int:
	return bytes.decode_u32(USER + friend * TOKEN) >> KIND_SHIFT & 3


func known() -> Array[int]: ## Their places in the list, which may have holes.
	var out: Array[int] = []
	out.assign(range(MOST).filter(is_known))
	return out


func given(friend: int) -> String: ## The name that the player wrote.
	return Gen4Television.name_in(bytes, _record(friend) + GIVEN_AT, LETTERS)


func own_name(friend: int) -> String: ## And that of the friend's own game, once met.
	return Gen4Television.name_in(bytes, _record(friend), LETTERS)


func rename(friend: int, name: String) -> void:
	Gen4Television.write_name(bytes, _record(friend) + GIVEN_AT, name, LETTERS)
	keep()


func value(friend: int, field: String) -> int:
	var place: Array = FIELDS[field]
	if int(place[0]) >= _size:
		return 0
	var at: int = _record(friend) + int(place[0])
	return bytes[at] if place[1] == 1 else bytes.decode_u16(at) if place[1] == 2 else bytes.decode_u32(at)


func has_met(friend: int) -> bool:
	return value(friend, "gender") != UNMET


func own_code() -> int: ## `DWC_CreateFriendKey`: 0 for who never went online.
	var profile: int = bytes.decode_u32(PROFILE_AT)
	return code_of(profile) if profile != 0 else 0


func code(friend: int) -> int: ## `DWC_GetFriendKey`: only of those not met yet, whom nothing else is known of.
	var at: int = USER + friend * TOKEN
	return bytes.decode_u32(at + 8) << 32 | bytes.decode_u32(at + 4) if _kind(friend) == Kind.CODE else 0


static func code_of(profile: int) -> int: ## The profile's number under seven bits of a check on it and on the game.
	var mixed := PackedByteArray()
	mixed.resize(8)
	mixed.encode_u32(0, profile)
	mixed.encode_u32(4, GAME)
	var check: int = 0
	for byte: int in mixed:
		check ^= byte
		for bit: int in 8:
			check = (check << 1 ^ (POLYNOMIAL if check & 0x80 else 0)) & 0xFF
	return (check & CHECK) << 32 | profile


static func is_code(number: int) -> bool: ## `DWC_CheckFriendKey`
	var profile: int = number & 0xFFFFFFFF
	return profile != 0 and number == code_of(profile) and profile >> 31 == 0


static func groups_of(number: int) -> PackedStringArray: ## As it is written, four figures at a time.
	var figures: String = str(number).pad_zeros(DIGITS)
	return PackedStringArray([figures.substr(0, 4), figures.substr(4, 4), figures.substr(8, 4)])


func judge(number: int) -> Told: ## The player's own code is as wrong as one of nobody.
	if not is_code(number) or number == own_code():
		return Told.WRONG
	return Told.KNOWN if known().any(func(friend: int) -> bool: return _profile(friend) == number & 0xFFFFFFFF) else Told.NEW


func _profile(friend: int) -> int: ## `DWC_IsEqualFriendData` looks at the login's number only where there is no other.
	return bytes.decode_u32(USER + friend * TOKEN + 4)


func register(number: int, name: String) -> Told:
	var told: Told = judge(number)
	var free: int = range(MOST).filter(func(friend: int) -> bool: return not is_known(friend)).front() if known().size() < MOST else -1
	if told != Told.NEW or free < 0:
		return told
	var at: int = USER + free * TOKEN
	bytes.encode_u32(at, Kind.CODE << KIND_SHIFT)
	bytes.encode_u32(at + 4, number & 0xFFFFFFFF)
	bytes.encode_u32(at + 8, number >> 32)
	bytes[_record(free) + int(FIELDS["gender"][0])] = UNMET
	rename(free, name)
	return told


func remove(friend: int) -> void: ## `sub_0202AFD4`: those after move up, their Battle Frontier numbers too.
	bytes = _closed(bytes, USER, TOKEN, friend)
	bytes = _closed(bytes, RECORDS_AT, _size, friend)
	_forget(MOST - 1)
	keep()
	var memory: Dictionary = _state.extra.get("frontier", {})
	if memory.has(STATS):
		memory[STATS] = Marshalls.raw_to_base64(_closed(Marshalls.base64_to_raw(String(memory[STATS])), 0, STAT_COUNT * 2, friend))
	var own: Array = memory.get("stats", [])
	for index: int in range(ACTIVE.x, mini(ACTIVE.y, own.size()), 2):
		var flags: int = int(own[index]) | int(own[index + 1]) << 16
		var before: int = flags & (1 << friend) - 1
		var last: int = flags & 1 << MOST - 1
		flags = before | flags >> friend + 1 << friend | last
		own[index] = flags & 0xFFFF
		own[index + 1] = flags >> 16 & 0xFFFF


static func _closed(from: PackedByteArray, at: int, size: int, gone: int) -> PackedByteArray:
	var empty := PackedByteArray()
	empty.resize(size)
	return from.slice(0, at + gone * size) + from.slice(at + (gone + 1) * size, at + MOST * size) + empty + from.slice(at + MOST * size)


func stat(friend: int, index: int) -> int: ## One of the friend's own numbers at the Battle Frontier.
	var kept := Marshalls.base64_to_raw(String((_state.extra.get("frontier", {}) as Dictionary).get(STATS, "")))
	var at: int = (friend * STAT_COUNT + index) * 2
	return kept.decode_u16(at) if at + 1 < kept.size() else 0


func is_active(friend: int, facility: int) -> bool: ## Whether a round with them rests there; the facilities count as the pairs do.
	var own: Array = (_state.extra.get("frontier", {}) as Dictionary).get("stats", [])
	var index: int = ACTIVE.x + facility * 2 + friend / 16
	return index < own.size() and int(own[index]) >> friend % 16 & 1 != 0
