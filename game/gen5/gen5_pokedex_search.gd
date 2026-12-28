class_name Gen5PokedexSearch
extends RefCounted

## What the Pokédex searches for, and the search (`zukan_search_engine.c`): the lists in each order name a
## species once for each of its forms, of which the one that stands for it counts.

enum About { ORDER, NAME, TYPE, COLOUR, SHAPE }
const ARCHIVE: StringName = &"zukan_data"
const INITIALS: int = 1 ## Members,
const SHAPES: int = 2
const ORDERS: Array[int] = [4, 5, 8, 9, 6, 7] ## the lists by number, name, weight and height.
const SORTED_BY: Array[String] = ["number", "name", "weight", "weight", "height", "height"]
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
	for species: int in files.added:
		if national and dex.has(species, false) and _fits(data, dex, species, 0):
			_enter(data, out, species)
	return out


func _enter(data: GameData, list: Array[int], species: int) -> void: ## One that mods add, before the first that comes after it.
	var key: Callable = func(of: int) -> Variant: return data.species(of)[SORTED_BY[chosen[About.ORDER][0]]]
	var falls: bool = not list.is_empty() and key.call(list[0]) > key.call(list[-1])
	var at: int = list.find_custom(func(other: int) -> bool: return key.call(other) < key.call(species) if falls else key.call(other) > key.call(species))
	list.insert(at if at >= 0 else list.size(), species)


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
	return chosen[About.SHAPE].is_empty() or int(files.unpacked(ARCHIVE, SHAPES)[dex.entry_of(species, form)]) == LISTED_SHAPES[chosen[About.SHAPE][0]]
