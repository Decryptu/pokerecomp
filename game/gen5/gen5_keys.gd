class_name Gen5Keys
extends RefCounted
## The sequels' Key System (`ui_key_info.c`): keys the story gives, for the difficulty, the city beyond Route 14 and
## what lies behind the Mystery Door. `state.extra.keys` holds `{won, usable, city, chamber}`, `state.extra.difficulty`
## the difficulty.

enum Kind { EASY, CHALLENGE, CITY, IRON, ICEBERG }
enum Difficulty { EASY, NORMAL, CHALLENGE }
enum City { BLACK, WHITE }
enum Chamber { ROCK_PEAK, IRON, ICEBERG }
enum Setting { DIFFICULTY, CITY, CHAMBER }
enum Refusal { NONE, LOCKED, THERE } ## The last one while the player stands in the city or below it.

const RECORD: String = "keys"
const DIFFICULTY: String = "difficulty"
const NEEDED: Dictionary[Setting, Dictionary] = { ## By what is chosen.
	Setting.DIFFICULTY: {Difficulty.EASY: Kind.EASY, Difficulty.CHALLENGE: Kind.CHALLENGE},
	Setting.CITY: {1: Kind.CITY},
	Setting.CHAMBER: {Chamber.IRON: Kind.IRON, Chamber.ICEBERG: Kind.ICEBERG},
}
const CITIES: Array[int] = [0, 424]
const TOWERS: Array[int] = [478, 479, 480, 481, 482, 483, 484, 485, 486, 487, 492, 493]


static func _record(state: Gen4State) -> Dictionary:
	return state.extra.get_or_add(RECORD, {"won": [], "usable": [], "city": 0, "chamber": 0})


static func _has(state: Gen4State, list: String, key: Kind) -> bool:
	return (_record(state)[list] as Array).any(func(one: Variant) -> bool: return int(one) == key)


static func won(state: Gen4State, key: Kind) -> bool: ## It can be sent to another game.
	return _has(state, "won", key)


static func usable(state: Gen4State, key: Kind) -> bool:
	return _has(state, "usable", key)


static func win(state: Gen4State, key: Kind) -> void: ## The city's works only in the other version.
	for list: String in ["won"] if key == Kind.CITY else ["won", "usable"]:
		if not _has(state, list, key):
			(_record(state)[list] as Array).append(key)


static func final_key(id: StringName) -> Kind: ## What finishing the story gives.
	return Kind.CHALLENGE if id == RomRegistry.BLACK2 else Kind.EASY


static func chosen(state: Gen4State, setting: Setting) -> int:
	match setting:
		Setting.DIFFICULTY:
			return int(state.extra.get(DIFFICULTY, Difficulty.NORMAL))
		Setting.CITY:
			return int(_record(state)["city"])
	return int(_record(state)["chamber"])


static func choose(state: Gen4State, setting: Setting, value: int, zone: int, parent: int) -> Refusal: ## [param parent] is the zone's header's.
	var needed: Dictionary = NEEDED[setting]
	if setting == Setting.CITY and value != chosen(state, setting) and (parent in CITIES or zone in TOWERS):
		return Refusal.THERE
	if needed.has(value) and not usable(state, needed[value]):
		return Refusal.LOCKED
	if setting == Setting.DIFFICULTY:
		state.extra[DIFFICULTY] = value
	else:
		_record(state)["city" if setting == Setting.CITY else "chamber"] = value
	return Refusal.NONE


static func city_of(id: StringName) -> City: ## A version's own.
	return City.BLACK if id == RomRegistry.BLACK2 else City.WHITE


static func city(state: Gen4State, id: StringName) -> City: ## The other one when the key says so.
	return (city_of(id) ^ chosen(state, Setting.CITY)) as City


static func level_difference(state: Gen4State, header: Dictionary) -> int: ## `adjustPkmLvForChallengeKeys`: how much higher trainers' Pokémon are.
	return (chosen(state, Setting.DIFFICULTY) - Difficulty.NORMAL) * int(header.get("level_adjust", 0))
