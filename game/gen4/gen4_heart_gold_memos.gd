class_name Gen4HeartGoldMemos
extends RefCounted

## What the player noted down on the Pokégear's map (`MapMarkingsHeapNode_*`): for each place up to four
## signs and four words of the easy chat, kept in `extra.gear.memos` by the place's map.

enum Kind { SIGN, WORD }
const ROWS: Array[String] = ["signs", "words"] ## By [enum Kind].
const SLOTS: int = 4 ## Of either kind.
const SIGNS: int = 8 ## There are to choose from.
const NONE: int = -1

var _all: Dictionary


func _init(state: Gen4State) -> void:
	_all = Gen4HeartGoldPhoneBook.gear(state).get_or_add("memos", {})


static func bare() -> Dictionary:
	return {"signs": [NONE, NONE, NONE, NONE], "words": [NONE, NONE, NONE, NONE]}


func has(map: int) -> bool:
	return _all.has(map)


func read(map: int, kind: Kind, slot: int) -> int: ## [constant NONE] for an empty one.
	return int(_all[map][ROWS[kind]][slot]) if has(map) else NONE


func write(map: int, kind: Kind, slot: int, value: int) -> void:
	var row: Dictionary = _all.get_or_add(map, bare())
	row[ROWS[kind]][slot] = value


func remove(map: int, kind: Kind, slot: int) -> void: ## A place nothing is left of is forgotten.
	write(map, kind, slot, NONE)
	if ROWS.all(func(row: String) -> bool: return (_all[map][row] as Array).all(func(value: Variant) -> bool: return int(value) == NONE)):
		_all.erase(map)


func swap(map: int, kind: Kind, one: int, other: int) -> void:
	var was: int = read(map, kind, one)
	write(map, kind, one, read(map, kind, other))
	write(map, kind, other, was)
