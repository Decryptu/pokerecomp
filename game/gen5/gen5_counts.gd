class_name Gen5Counts
extends RefCounted
## What the games count about a journey (`GameRecords`), each up to a number of its own.

enum Id { STEPS, SAVES, RIDES = 3, BATTLES, WILD, TRAINERS, CAUGHT, HOOKED, NAMED = 0x1E, STADIUMS = 0x20, FLIGHTS = 0x2A, POWERS = 0x2D,
	FLED_FROM = 0x4F, TOO_LATE, CAUGHT_TODAY = 0x54, TRAINERS_TODAY = 0x56, PHENOMENA = 0x70 }

const KEY: String = "records"
const BY_DAY: Array[Vector2i] = [Vector2i(26, 27), Vector2i(81, 82), Vector2i(83, 84), Vector2i(85, 86), Vector2i(87, 88)] ## The best day's and today's.
const KINDS: Dictionary = { ## From which record on each limit holds.
	Gen5Layout.FIRST: [0, 999999999, 2, 999999, 3, 999999999, 7, 999999, 10, 999999999, 28, 999999, 32, 999999999, 40, 999999, 71, 9999, 91, 65535,
			111, 9999, 118, 65535, 119, 9999, 120, 999, 121, 9999, 123, 6, 124, 9999, 125, 65535, 167, 0],
	Gen5Layout.SECOND: [0, 999999999, 2, 999999, 3, 999999999, 7, 999999, 10, 999999999, 28, 999999, 32, 999999999, 40, 999999, 42, 999999999, 51, 9999,
			52, 999999999, 54, 999999, 71, 9999, 91, 65535, 111, 9999, 118, 65535, 119, 9999, 120, 999, 121, 9999, 123, 6, 124, 9999, 132, 65535, 167, 0],
}
const CLEARED: int = 0x960
const STARTER: int = 0x4030 ## The variable that says which one it was.
const STARTERS: Array[int] = [495, 498, 501]


static func progress(state: Gen4State, data: GameData) -> Dictionary: ## What [method Gen2ModProgress.of_ds] asks of each generation.
	var out: Dictionary = {&"hall_of_fame": state.flag(CLEARED), &"national_dex": (state as Gen5State).has_national_dex(),
		&"starter_species": 0 if state.party.is_empty() else STARTERS[clampi(state.variable(STARTER), 0, 2)], &"step_count": of(state, Id.STEPS)}
	if data != null:
		var regional: Array = Gen5Dex.new(data.gen4_files(), state).regional()
		out[&"regional_caught_count"] = regional.filter(func(species: int) -> bool: return state.dex_caught.has(species)).size()
	return out


static func most(family: StringName, id: int) -> int:
	var kinds: Array = KINDS[family]
	for index: int in range(kinds.size() - 2, -1, -2):
		if id >= int(kinds[index]):
			return kinds[index + 1]
	return 0


static func of(state: Gen4State, id: int) -> int:
	return int((state.extra.get(KEY, {}) as Dictionary).get(str(id), 0))


static func add(family: StringName, state: Gen4State, id: int, value: int = 1) -> void:
	(state.extra.get_or_add(KEY, {}) as Dictionary)[str(id)] = mini(of(state, id) + value, most(family, id))


static func raise(family: StringName, state: Gen4State, id: int, value: int) -> void: ## A record that only a higher one replaces.
	add(family, state, id, maxi(value - of(state, id), 0))


static func tally(field: Gen5Field, id: Id, value: int = 1) -> void:
	add(field.family, field.state, id, value)


static func end_day(family: StringName, state: Gen4State) -> void: ## `RecordFinishDay`
	for pair: Vector2i in BY_DAY:
		raise(family, state, pair.x, of(state, pair.y))
		(state.extra.get(KEY, {}) as Dictionary).erase(str(pair.y))
