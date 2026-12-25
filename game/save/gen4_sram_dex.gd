class_name Gen4SramDex
extends RefCounted
## `pokedex.c`'s entry. The row keeps which species were seen and caught; how each was first met, which the
## cartridge also draws, is written for those it did not know.

const LAST: int = 493
const CAUGHT_AT: int = 0x04
const SEEN_AT: int = 0x44
const GENDERS_AT: Array[int] = [0x84, 0xC4]
const HAS_AT: Dictionary = {&"diamond": 0x138, &"platinum": 0x31A, &"heartgold": 0x336} ## `pokedexObtained`, the National one behind it.
const FORMS: Dictionary = { ## The forms in the order they were met, `[offset, bits each]`: Unown, Deoxys, Shellos, Gastrodon, Burmy and Wormadam.
	201: [0x10C, 8], 386: [0x43, 4], 422: [0x108, 1], 423: [0x109, 1], 412: [0x10A, 2], 413: [0x10B, 2],
}
const LATER_FORMS: Dictionary = { ## Rotom, Shaymin and Giratina.
	&"diamond": {}, &"platinum": {479: [0x31C, 3], 492: [0x320, 1], 487: [0x321, 1]}, &"heartgold": {479: [0x338, 3], 492: [0x33C, 1], 487: [0x33D, 1]},
}

var _block: Gen4SramBlock
var _at: int
var _family: StringName


func _init(block: Gen4SramBlock, at: int, family: StringName) -> void:
	_block = block
	_at = at
	_family = family


func run(row: Dictionary, extra: Dictionary) -> void:
	var has: Dictionary = extra.get_or_add("dex", {})
	for key: String in ["obtained", "national"]:
		if not _block.writing or has.has(key):
			_block.switch(has, key, _at + int(HAS_AT[_family]) + int(key == "national"))
	if not _block.writing:
		row["dex_caught"] = range(1, LAST + 1).filter(func(species: int) -> bool: return _bit(CAUGHT_AT, species))
		row["dex_seen"] = range(1, LAST + 1).filter(func(species: int) -> bool: return _bit(SEEN_AT, species))
		return
	for species: int in range(1, LAST + 1):
		var seen: bool = species in row["dex_seen"]
		if seen and not _bit(SEEN_AT, species):
			_meet(species, row)
		_set_bit(SEEN_AT, species, seen)
		_set_bit(CAUGHT_AT, species, species in row["dex_caught"])


func _bit(table: int, species: int) -> bool:
	return _block.bytes[_at + table + (species - 1 >> 3)] >> (species - 1 & 7) & 1 != 0


func _set_bit(table: int, species: int, on: bool) -> void:
	var at: int = _at + table + (species - 1 >> 3)
	var mask: int = 1 << (species - 1 & 7)
	_block.bytes[at] = _block.bytes[at] | mask if on else _block.bytes[at] & ~mask


func _meet(species: int, row: Dictionary) -> void: ## `Pokedex_Encounter`, with the one the player has if there is one.
	var mon: Dictionary = {}
	for held: Array in [row.get("party", [])] + (row.get("boxes", []) as Array):
		for other: Dictionary in held:
			if mon.is_empty() and int(other.get("species", 0)) == species:
				mon = other
	var form: int = int(mon.get("form", 0))
	var gender: int = Gen4Mon.gender_of(_block.data, species, int(mon.get("personality", 0xFF)))
	for table: int in GENDERS_AT:
		_set_bit(table, species, gender == Gen4Mon.GENDER_FEMALE)
	var order: Array = FORMS.get(species, LATER_FORMS[_family].get(species, []))
	if order.is_empty():
		return
	var width: int = order[1]
	var at: int = _at + int(order[0])
	_block.bytes[at] = _block.bytes[at] & ~((1 << width) - 1) | form
	if width == 1: # One form alone is written twice.
		_block.bytes[at] = _block.bytes[at] & ~2 | form << 1
