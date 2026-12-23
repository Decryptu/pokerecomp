class_name Gen3RenewableItems
extends RefCounted # renewable_hidden_items.c: the hidden items that grow back on some of Kanto's maps; Hoenn's cartridges have no table, so nothing happens there.

const VAR_STEPS: int = 0x4023
const STEPS: int = 1500
const FIRST_FLAG: int = 1000 # `FLAG_HIDDEN_ITEMS_START`.
const NO_ITEM: int = 0xFF
const ROW: int = 28
const SLOTS: int = 8
const SETS: Array = [[90, 4], [60, 12], [0, 20]] # The least roll of a hundred for the rare, uncommon and common items, and where a row keeps them.


static func take_all(data: GameData, events: Gen3EventData) -> void: # `SetAllRenewableItemFlags`.
	var table: PackedByteArray = _table(data)
	for row: int in range(0, table.size(), ROW):
		for kind: Array in SETS:
			for flag: int in _flags(table, row + int(kind[1])):
				events.flag_set(flag)


static func step(events: Gen3EventData) -> void:
	events.var_set(VAR_STEPS, mini(events.var_get(VAR_STEPS) + 1, STEPS))


static func enter(data: GameData, events: Gen3EventData, map: Vector2i) -> void: # `TryRegenerateRenewableHiddenItems`: every map's at once, on entering one of them.
	var table: PackedByteArray = _table(data)
	var rows: Array = range(0, table.size(), ROW)
	if events.var_get(VAR_STEPS) < STEPS or not rows.any(func(row: int) -> bool: return Vector2i(table[row], table[row + 1]) == map):
		return
	events.var_set(VAR_STEPS, 0)
	take_all(data, events)
	for row: int in rows:
		var roll: int = events.random.next() % 100
		var kind: Array = SETS.filter(func(set_row: Array) -> bool: return roll >= int(set_row[0]))[0]
		for flag: int in _flags(table, row + int(kind[1])):
			events.flag_clear(flag)


static func _table(data: GameData) -> PackedByteArray:
	return data.gen3_assets(&"field").bytes("renewable_items")


static func _flags(table: PackedByteArray, at: int) -> Array:
	return Array(table.slice(at, at + SLOTS)).filter(func(id: int) -> bool: return id != NO_ITEM).map(func(id: int) -> int: return FIRST_FLAG + id)
