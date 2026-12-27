class_name Gen5BattleLists
extends RefCounted

## The battle engine's own lists of moves, items, abilities and conditions (`battle_tables.c`).

const LISTS: Dictionary = { ## Where each starts in the table `battle_lists`, how many it has, and their size.
	&"baton_pass": [0, 14, 2], &"skill_swap": [0xA4, 3, 2], &"escape_items": [0xAA, 3, 2], &"pledges": [0xB0, 3, 2], &"delayed": [0xB6, 3, 2],
	&"drives": [0xBC, 4, 2], &"pressure": [0xC4, 5, 2], &"mimic": [0xCE, 6, 2], &"encore": [0xDA, 6, 2], &"role_play": [0xE6, 8, 2],
	&"reactive_items": [0xF6, 9, 2], &"dusk_grounds": [0x108, 10, 2], &"me_first": [0x11C, 10, 2], &"uncallable": [0x130, 11, 2],
	&"sleep_talk": [0x146, 11, 2], &"stat_effects": [0x15C, 12, 2], &"mental_herb": [0x174, 6, 4], &"plates": [0x18C, 16, 2], &"copycat": [0x1AC, 20, 2],
	&"assist": [0x1D4, 20, 2], &"metronome": [0x1FC, 41, 2], &"mold_breaker": [0x250, 55, 2], &"turn_end": [0x2C0, 35, 4],
}
const CURES: int = 0x1C ## Then a row for each of 17 conditions: it, and what is said when it ends or an item ends it.
const CURE_ROWS: int = 17

var cure_texts: Dictionary = {}

var _lists: Dictionary = {}


func _init(files: Gen4Files) -> void:
	var table: PackedByteArray = Gen5Tables.of(files, &"battle_lists")
	for name: StringName in LISTS:
		var row: Array = LISTS[name]
		var out := PackedInt32Array()
		for index: int in row[1]:
			var at: int = int(row[0]) + index * int(row[2])
			out.append(table.decode_u16(at) if row[2] == 2 else table.decode_u32(at))
		_lists[name] = out
	for row: int in CURE_ROWS:
		var at: int = CURES + row * 8
		cure_texts[table.decode_u32(at)] = [table.decode_s16(at + 4), table.decode_s16(at + 6)]


func has(name: StringName, value: int) -> bool:
	return (_lists[name] as PackedInt32Array).has(value)


func of(name: StringName) -> PackedInt32Array:
	return _lists[name]


func can_be_copied(ability: int) -> bool: ## By Trace and Entrainment.
	return ability == Gen5Names.Ability.WONDER_GUARD or not has(&"role_play", ability)
