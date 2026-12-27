class_name Gen5Dex
extends RefCounted
## What the Pokédex holds, over [member Gen4State.dex_seen] and [member Gen4State.dex_caught].

const LAST: int = 649
const NOWHERE: int = 0xFFFF

var files: Gen4Files
var state: Gen4State
var _regional: Array[int] = []


func _init(from: Gen4Files, saved: Gen4State) -> void:
	files = from
	state = saved


func has(number: int, caught: bool) -> bool:
	return (state.dex_caught if caught else state.dex_seen).has(number)


func national() -> Array[int]:
	var out: Array[int] = []
	out.assign(range(1, LAST + 1))
	return out


func regional() -> Array[int]: ## In the order of the region's own numbers.
	if _regional.is_empty():
		var numbers: PackedByteArray = files.member(&"personal", files.count(&"personal") - 1)
		var places: Dictionary[int, int] = {}
		for species: int in range(1, mini(LAST + 1, numbers.size() / 2)):
			if numbers.decode_u16(species * 2) != NOWHERE:
				places[species] = numbers.decode_u16(species * 2)
		_regional.assign(places.keys())
		_regional.sort_custom(func(one: int, other: int) -> bool: return places[one] < places[other])
	return _regional


func place(species: int) -> int: ## Its number in the region, -1 for none.
	var numbers: PackedByteArray = files.member(&"personal", files.count(&"personal") - 1)
	var number: int = numbers.decode_u16(species * 2) if species * 2 + 1 < numbers.size() else NOWHERE
	return -1 if number == NOWHERE else number


func see(species: int) -> void:
	state.dex_seen[species] = true


func own(species: int) -> void:
	see(species)
	state.dex_caught[species] = true


func count(caught: bool) -> int:
	return (state.dex_caught if caught else state.dex_seen).size()
