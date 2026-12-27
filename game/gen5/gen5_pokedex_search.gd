class_name Gen5PokedexSearch
extends RefCounted

## What the Pokédex searches for, and the search (`zukan_search_engine.c`): the lists in each order name a
## species once for each of its forms, of which the one that stands for it counts.

enum About { ORDER, NAME, TYPE, COLOUR, SHAPE }
const ARCHIVE: StringName = &"zukan_data"
const FORMS: int = 0 ## Members: for each entry of `SHAPES` the next one of its species,
const INITIALS: int = 1
const SHAPES: int = 2
const ORDERS: Array[int] = [4, 5, 8, 9, 6, 7] ## and the lists by number, name, weight and height.
const MEASURED: int = 2 ## The first order that only knows what was caught.
const LETTERS: int = 26
const LISTED_SHAPES: Array[int] = [0, 13, 1, 7, 5, 12, 8, 4, 6, 3, 2, 9, 11, 10]
const COUNTS: Array[int] = [6, LETTERS, 17, 10, 14] ## Of what can be chosen for each [enum About].

var chosen: Array[Array] = [] ## For each [enum About], as the lists number it.


func _init() -> void:
	reset()


func reset() -> void:
	chosen = [[0], [], [], [], []]


func choose(key: About, item: int) -> void: ## Once more takes it back. Two types can be asked for.
	var now: Array = chosen[key]
	if item in now and key != About.ORDER:
		now.erase(item)
		return
	now.append(item)
	if now.size() > (2 if key == About.TYPE else 1):
		now.pop_front()


func clear(key: About) -> void:
	chosen[key] = [0] if key == About.ORDER else []


func find(data: GameData, dex: Gen5Dex) -> Array[int]:
	var files: Gen4Files = data.gen4_files()
	var national: bool = dex.mode() == Gen5Dex.Mode.NATIONAL
	var order: int = chosen[About.ORDER][0]
	var entries: PackedByteArray = files.unpacked(ARCHIVE, ORDERS[order])
	var out: Array[int] = []
	for index: int in entries.size() / 2:
		var species: int = entries.decode_u16(index * 2) & 0x3FF
		var form: int = entries.decode_u16(index * 2) >> 10
		if not dex.has(species, false) or not national and dex.place(species) < 0:
			continue
		var shown: int = dex.shown(species)["form"]
		if (form == shown or entries.size() / 2 == Gen5Dex.LAST) and _fits(data, dex, species, shown):
			out.append(species)
	return out


func _fits(data: GameData, dex: Gen5Dex, species: int, form: int) -> bool:
	var files: Gen4Files = data.gen4_files()
	if (int(chosen[About.ORDER][0]) >= MEASURED or not chosen[About.TYPE].is_empty()) and not dex.has(species, true):
		return false
	if not chosen[About.NAME].is_empty() and files.unpacked(ARCHIVE, INITIALS)[species] != int(chosen[About.NAME][0]):
		return false
	var record: Dictionary = Gen4Mon.record(data, species, form)
	var types: Array = record["types"]
	if not chosen[About.TYPE].all(func(type: int) -> bool: return types.any(func(own: int) -> bool: return own == type)):
		return false
	if not chosen[About.COLOUR].is_empty() and int(record["body_color"]) != int(chosen[About.COLOUR][0]):
		return false
	return chosen[About.SHAPE].is_empty() or _shape_of(files, species, form) == LISTED_SHAPES[chosen[About.SHAPE][0]]


static func _shape_of(files: Gen4Files, species: int, form: int) -> int:
	var links: PackedByteArray = files.unpacked(ARCHIVE, FORMS)
	var at: int = species
	for step: int in form:
		at = links.decode_u16(at * 2)
	return files.unpacked(ARCHIVE, SHAPES)[at]
