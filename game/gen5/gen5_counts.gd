class_name Gen5Counts
extends RefCounted
## What the games count about a journey (`GameRecords`), each up to a number of its own.

const KEY: String = "records"
const KINDS: Dictionary = { ## From which record on each limit holds.
	Gen5Layout.FIRST: [0, 999999999, 2, 999999, 3, 999999999, 7, 999999, 10, 999999999, 28, 999999, 32, 999999999, 40, 999999, 71, 9999, 91, 65535,
			111, 9999, 118, 65535, 119, 9999, 120, 999, 121, 9999, 123, 6, 124, 9999, 125, 65535, 167, 0],
	Gen5Layout.SECOND: [0, 999999999, 2, 999999, 3, 999999999, 7, 999999, 10, 999999999, 28, 999999, 32, 999999999, 40, 999999, 42, 999999999, 51, 9999,
			52, 999999999, 54, 999999, 71, 9999, 91, 65535, 111, 9999, 118, 65535, 119, 9999, 120, 999, 121, 9999, 123, 6, 124, 9999, 132, 65535, 167, 0],
}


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
