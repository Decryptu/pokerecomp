class_name Gen5Machines
extends RefCounted
## TM01 to TM95 and HM01 to HM06: their items lie in two rows, their moves in one, in the items' order.

const FIRST: int = 328
const FIRST_HIDDEN: int = 420
const LAST_HIDDEN: int = 425
const FIRST_LATE: int = 618 ## TM93
const LAST: int = 620
const ALL: int = 101
const EARLY: int = 98


static func place(item: int) -> int: ## Among their moves, or -1.
	if item >= FIRST and item <= LAST_HIDDEN:
		return item - FIRST
	return item - FIRST_LATE + EARLY if item >= FIRST_LATE and item <= LAST else -1


static func hidden(item: int) -> bool:
	return item >= FIRST_HIDDEN and item <= LAST_HIDDEN


static func move_of(data: GameData, item: int) -> int:
	return data.tmhm_move(place(item) + 1) if place(item) >= 0 else 0


static func teach(data: GameData, species: int, form: int, move: int) -> bool: ## Whether one has the move and the species takes it.
	return range(ALL).any(func(machine: int) -> bool: return data.tmhm_move(machine + 1) == move and Gen5Mon.can_learn_machine(data, species, machine, form))
