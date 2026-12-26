class_name Gen4SramDex
extends RefCounted
## `pokedex.c`'s entry: which species were seen and caught in the row's two lists, and how each was met under
## `extra.dex`, as [Gen4PokedexRecords] keeps it.

const LAST: int = 493
const CAUGHT_AT: int = 0x04
const SEEN_AT: int = 0x44
const GENDERS_AT: Array[int] = [0x84, 0xC4] ## The first one met, then the last.
const SPINDA_AT: int = 0x104
const SWITCHES: Dictionary = {
	&"diamond": {"forms": 0x128, "languages": 0x137, "obtained": 0x138, "national": 0x139}, &"platinum": {"forms": 0x318, "languages": 0x319, "obtained": 0x31A, "national": 0x31B},
	&"heartgold": {"forms": 0x334, "languages": 0x335, "obtained": 0x336, "national": 0x337},
}
const LANGUAGES_AT: Dictionary = {&"diamond": 0x129, &"platinum": 0x128, &"heartgold": 0x144} ## A byte a species.
const MEISTER: Array[int] = [23, 25, 54, 77, 120, 129, 202, 214, 215, 216, 228, 278, 287, 315] ## `GetMeisterSpeciesIdx`: Diamond keeps the languages of these alone.
const ORDERS: Dictionary = { ## The forms in the order they were met: `[where they start, in equal parts, bits each, how many]`.
	201: [[0x10C], 8, 28], 386: [[0x43, 0x83], 4, 4], 422: [[0x108], 1, 2], 423: [[0x109], 1, 2], 412: [[0x10A], 2, 3], 413: [[0x10B], 2, 3],
}
const LATER_ORDERS: Dictionary = {
	&"diamond": {}, &"platinum": {479: [[0x31C], 3, 6], 492: [[0x320], 1, 2], 487: [[0x321], 1, 2]},
	&"heartgold": {479: [[0x338], 3, 6], 492: [[0x33C], 1, 2], 487: [[0x33D], 1, 2], 172: [[0x33E], 2, 3]},
}
const CAUGHT_LETTERS: Array = [[0x128], 8, 28] ## Johto's alone.

var _block: Gen4SramBlock
var _at: int
var _family: StringName
var _orders: Dictionary


func _init(block: Gen4SramBlock, at: int, family: StringName) -> void:
	_block = block
	_at = at
	_family = family
	_orders = ORDERS.merged(LATER_ORDERS[family])


func run(row: Dictionary, extra: Dictionary) -> void:
	var has: Dictionary = extra.get_or_add("dex", {})
	for key: String in SWITCHES[_family]:
		if not _block.writing or has.has(key):
			_block.switch(has, key, _at + int(SWITCHES[_family][key]))
	if not _block.writing:
		_read(row, has)
		return
	_guess(row, extra)
	_write_species(row, has)
	_write_forms(row, has)


func _read(row: Dictionary, has: Dictionary) -> void:
	row["dex_caught"] = range(1, LAST + 1).filter(_bit.bind(CAUGHT_AT))
	row["dex_seen"] = range(1, LAST + 1).filter(_bit.bind(SEEN_AT))
	var genders: Dictionary = has.get_or_add("genders", {})
	var forms: Dictionary = has.get_or_add("met_forms", {})
	var languages: Dictionary = has.get_or_add("met_languages", {})
	for species: int in row["dex_seen"]:
		genders[species] = int(_bit(species, GENDERS_AT[0])) | int(_bit(species, GENDERS_AT[1])) << 1
		if _orders.has(species):
			forms[species] = _order(_orders[species])
	for species: int in row["dex_caught"]:
		var at: int = _languages_at(species)
		if at > 0 and _block.peek(at, 1) != 0:
			languages[species] = _block.peek(at, 1)
	if Gen4PokedexRecords.SPINDA in row["dex_seen"]:
		has["spinda"] = _block.peek(_at + SPINDA_AT, 4)
	has["letters"] = _order(CAUGHT_LETTERS) if _family == &"heartgold" else forms.get(Gen4PokedexRecords.UNOWN, []).duplicate()


## A species new to the image that the records say nothing about was met as the one the player has, if there is one.
func _guess(row: Dictionary, extra: Dictionary) -> void:
	var known := Gen4State.new(_block.data.id)
	known.extra = extra
	for species: int in row["dex_seen"]:
		if not _bit(species, SEEN_AT) and not (extra["dex"].get("genders", {}) as Dictionary).has(species):
			Gen4PokedexRecords.meet(_block.data, known, _held(species, row))


func _held(species: int, row: Dictionary) -> Dictionary:
	for held: Array in [row.get("party", [])] + (row.get("boxes", []) as Array):
		for mon: Dictionary in held:
			if int(mon.get("species", 0)) == species:
				return mon
	return {"species": species}


func _write_species(row: Dictionary, has: Dictionary) -> void:
	var genders: Dictionary = has.get("genders", {})
	var languages: Dictionary = has.get("met_languages", {})
	for species: int in range(1, LAST + 1):
		var caught: bool = species in row["dex_caught"]
		_set_bit(species, SEEN_AT, species in row["dex_seen"])
		_set_bit(species, CAUGHT_AT, caught)
		for turn: int in 2 if genders.has(species) else 0:
			_set_bit(species, GENDERS_AT[turn], int(genders[species]) >> turn & 1 != 0)
		var at: int = _languages_at(species)
		if at > 0 and (languages.has(species) or not caught):
			_block.put(at, 1, int(languages.get(species, 0)))


func _write_forms(row: Dictionary, has: Dictionary) -> void: ## A species that is no longer seen loses its own.
	var forms: Dictionary = has.get("met_forms", {})
	for species: int in _orders:
		if forms.has(species) or not species in row["dex_seen"]:
			_put_order(_orders[species], forms.get(species, []))
	if has.has("spinda"):
		_block.put(_at + SPINDA_AT, 4, int(has["spinda"]))
	if _family == &"heartgold" and (has.has("letters") or not Gen4PokedexRecords.UNOWN in row["dex_caught"]):
		_put_order(CAUGHT_LETTERS, has.get("letters", []))


func _bit(species: int, table: int) -> bool:
	return _block.bytes[_at + table + (species - 1 >> 3)] >> (species - 1 & 7) & 1 != 0


func _set_bit(species: int, table: int, on: bool) -> void:
	var at: int = _at + table + (species - 1 >> 3)
	var mask: int = 1 << (species - 1 & 7)
	_block.bytes[at] = _block.bytes[at] | mask if on else _block.bytes[at] & ~mask


func _languages_at(species: int) -> int: ## 0 for one whose languages the cartridge does not keep.
	var index: int = MEISTER.find(species) if _family == &"diamond" else species
	return _at + int(LANGUAGES_AT[_family]) + index if index >= 0 else 0


func _place(order: Array, index: int) -> Vector2i: ## The byte a form starts in, and at which bit.
	var part: int = int(order[2]) / (order[0] as Array).size()
	var bit: int = index % part * int(order[1])
	return Vector2i(_at + int(order[0][index / part]) + (bit >> 3), bit & 7)


func _order(order: Array) -> Array: ## All ones end it, but for a single bit, where one form alone is written twice.
	var out: Array = []
	var end: int = (1 << int(order[1])) - 1
	for index: int in int(order[2]):
		var place: Vector2i = _place(order, index)
		var form: int = _block.peek(place.x, 2) >> place.y & end
		if form == end and end > 1:
			break
		if form not in out:
			out.append(form)
	return out


func _put_order(order: Array, forms: Array) -> void:
	var end: int = (1 << int(order[1])) - 1
	var none: int = end if end > 1 or forms.is_empty() else int(forms[0])
	for index: int in int(order[2]):
		var place: Vector2i = _place(order, index)
		var form: int = int(forms[index]) if index < forms.size() else none
		_block.put(place.x, 2, _block.peek(place.x, 2) & ~(end << place.y) | (form & end) << place.y)
