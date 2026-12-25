class_name Gen4PokedexOrder
extends RefCounted

## `pokedex_sort.c`: which species a Pokédex lists and in what order, from the lists of `zukan_data`.

enum Order { NUMBER, ALPHABET, HEAVIEST, LIGHTEST, TALLEST, SMALLEST }
const ARCHIVE: StringName = &"zukan_data"
const NATIONAL: int = 11 ## Its member; the region's follows, then a list for each other [enum Order].
const REGIONAL: int = 12
const FIRST_NAMES: int = 18 ## Three letters each, YZ the last.
const FIRST_TYPE: int = 27
const FIRST_BODY: int = 44
const LETTERS: Array[String] = ["ABC", "DEF", "GHI", "JKL", "MNO", "PQR", "STU", "VWX", "YZ"]

var data: GameData
var state: Gen4State
var national: bool
var order: int = Order.NUMBER
var letters: int = 0 ## Of the search, 0 for none: one of [constant LETTERS], then types and a body, each counted from 1.
var types: Array[int] = [0, 0]
var body: int = 0
var filtered: bool = false
var species: Array[int] = [] ## A row each, 0 for one not met yet.
var at: int = 0
var seen: int = 0
var caught: int = 0


func _init(game_data: GameData, game_state: Gen4State, first: int = 0) -> void:
	data = game_data
	state = game_state
	national = Gen4PokedexRecords.is_national(state)
	sort()
	stand_on(first)


static func members(files: Gen4Files, number: int) -> PackedInt32Array:
	var bytes: PackedByteArray = files.member(ARCHIVE, number)
	var out := PackedInt32Array()
	for index: int in bytes.size() / 2:
		out.append(bytes.decode_u16(index * 2))
	return out


func sort(search: bool = false) -> bool: ## `PokedexSort_Sort`; false, and everything as it was, when a [param search] finds nothing.
	var whole: PackedInt32Array = members(data.gen4_files(), NATIONAL if national else REGIONAL)
	var found: Array[int] = _found(whole)
	if found.is_empty() and search:
		return false
	filtered = search
	species = found if filtered else _with_blanks(whole)
	seen = found.size()
	caught = found.filter(func(number: int) -> bool: return state.dex_caught.has(number)).size()
	at = clampi(at, 0, maxi(species.size() - 1, 0))
	return true


func _found(whole: PackedInt32Array) -> Array[int]:
	var out: Array[int] = []
	out.assign(Array(whole).filter(func(number: int) -> bool: return state.dex_seen.has(number)))
	if order != Order.NUMBER: # By size only what was caught is known.
		var sorted: Array = Array(members(data.gen4_files(), REGIONAL + order))
		out.assign(sorted.filter(func(number: int) -> bool: return number in out and (order == Order.ALPHABET or state.dex_caught.has(number))))
	if letters != 0:
		_keep(out, FIRST_NAMES + letters - 1, false)
	for type: int in types:
		if type != 0:
			_keep(out, FIRST_TYPE + type - 1, true)
	if body != 0:
		_keep(out, FIRST_BODY + body - 1, false)
	return out


func _keep(list: Array[int], number: int, only_caught: bool) -> void:
	var allowed: PackedInt32Array = members(data.gen4_files(), number)
	list.assign(list.filter(func(each: int) -> bool: return each in allowed and (not only_caught or state.dex_caught.has(each))))


func _with_blanks(whole: PackedInt32Array) -> Array[int]: ## Up to the last one seen.
	var out: Array[int] = []
	var last: int = 0
	for number: int in whole:
		out.append(number if state.dex_seen.has(number) else 0)
		if out[-1] != 0:
			last = out.size()
	return out.slice(0, last)


func clear_search() -> void:
	order = Order.NUMBER
	letters = 0
	types = [0, 0]
	body = 0


func current() -> int:
	return species[at] if at < species.size() else 0


func stand_on(number: int) -> void: ## The first one met when [param number] is not listed.
	at = maxi(species.find(number), 0) if number != 0 else 0
	if number == 0 or number not in species:
		at = maxi(species.find_custom(func(each: int) -> bool: return each != 0), 0)


func moved(by: int) -> int: ## Where that many rows on is, no further than the ends.
	return clampi(at + by, 0, maxi(species.size() - 1, 0))


func next_met(by: int) -> int: ## The row of the one before or after that was met, -1 for none.
	var row: int = at + by
	while row >= 0 and row < species.size():
		if species[row] != 0:
			return row
		row += by
	return -1


func number_of(number: int) -> int: ## What the page says it is.
	return Gen4PokedexText.number(data, number, national)
