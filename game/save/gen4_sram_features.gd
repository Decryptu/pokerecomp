class_name Gen4SramFeatures
extends RefCounted
## What moves on the player's map (`PersistedMapFeatures`, HeartGold's `Gymmick`): a number for the kind, then 32 bytes
## of its own. [Gen4FieldFeatures] keeps the same by name; what only one side has goes back to its beginning.

const SIZE: int = 0x24 ## It ends where the rival's name begins.
const SINNOH: Array[String] = ["", "pastoria", "hearthome", "canalave", "veilstone", "sunyshore", "tram", "lift", "eterna", "distortion", "villa"]
const JOHTO: Array[String] = ["", "ecruteak", "cianwood", "vermilion", "violet", "azalea", "blackthorn", "fuchsia", "viridian", "sinjoh"]
const SET: String = "set" ## Nought before the map has made its choices.
const FIELDS: Dictionary[String, Dictionary] = { ## `{name: [offset, size, how many]}`, one if not said.
	"pastoria": {"pressed": [0, 1]}, "hearthome": {SET: [0, 2], "door": [2, 2], "x": [4, 2], "z": [6, 2]}, "canalave": {"there": [0, 4]},
	"veilstone": {SET: [0, 4]}, "sunyshore": {"turned": [0, 4], "room": [4, 4]}, "tram": {"at": [0, 2]},
	"lift": {"floor": [0, 2], "lift": [2, 2], "unused": [4, 4], "league": [8, 4]}, "eterna": {"clock": [0, 4]},
	"distortion": {"camera": [4, 2, 3], "lifts": [10, 2], "puzzle": [12, 4]},
	"ecruteak": {"out": [0, 1, 4]}, "cianwood": {"shut": [0, 4]}, "vermilion": {"switches": [0, 1, 2], "open": [2, 1, 2]}, "violet": {"up": [0, 4]},
	"azalea": {"carts": [0, 1, 4], "switches": [4, 4]}, "sinjoh": {"choice": [0, 4]},
}
const DIAMOND: Dictionary[String, Dictionary] = {"hearthome": {"up": [0, 1]}, "veilstone": {"moved": [0, 4]}}
const TILES: String = "blackthorn" ## Three of a column, a row and a turn, each in a list of its own.
const WALLS: String = "distortion" ## Its first word: begun, what is hidden and the slab stood on.

var _block: Gen4SramBlock
var _at: int
var _family: StringName


func _init(block: Gen4SramBlock, rival_at: int, family: StringName) -> void:
	_block = block
	_at = rival_at - SIZE
	_family = family


func run(field: Dictionary) -> void:
	var kinds: Array[String] = JOHTO if _family == &"heartgold" else SINNOH
	if _block.writing:
		_write(field.get("features", {}), kinds)
		return
	var kind: int = _block.peek(_at, 4)
	if kind > 0 and kind < kinds.size():
		var kept: Dictionary = {}
		_fields(kinds[kind], kept)
		field["features"] = {"what": kinds[kind], "kept": kept if int(kept.get(SET, 1)) != 0 else {}}


func _write(record: Dictionary, kinds: Array[String]) -> void:
	for at: int in SIZE:
		_block.bytes[_at + at] = 0
	var kind: int = kinds.find(String(record.get("what", "")))
	if kind > 0:
		_block.put(_at, 4, kind)
		_fields(kinds[kind], record["kept"])


func _fields(what: String, kept: Dictionary) -> void:
	if what == TILES:
		_tiles(kept)
	elif what == WALLS and _block.writing:
		_block.put(_at + 4, 4, 0 if kept.get("new", false) else 1 | int(kept.get("hidden", 0)) << 1 | int(kept.get("slab", 0)) << 25)
	var table: Dictionary = DIAMOND.get(what, FIELDS.get(what, {})) if _family == &"diamond" else FIELDS.get(what, {})
	for name: String in table:
		var place: Array = table[name]
		if _block.writing and not kept.has(name):
			continue
		if place.size() > 2:
			_block.numbers(kept, name, _at + 4 + int(place[0]), place[2], place[1])
		else:
			_block.number(kept, name, _at + 4 + int(place[0]), place[1])
	if what == WALLS and not _block.writing:
		kept.erase("camera") # A save has no height for the player, who comes in by the floor.


func _tiles(kept: Dictionary) -> void:
	var lists: Dictionary = {}
	if _block.writing:
		for axis: int in 3:
			lists[str(axis)] = (kept["at"] as Array).map(func(tile: Array) -> int: return int(tile[axis]))
	_block.numbers(lists, "0", _at + 4, 3, 2)
	_block.numbers(lists, "1", _at + 10, 3, 2)
	_block.numbers(lists, "2", _at + 16, 3, 1)
	kept["at"] = range(3).map(func(tile: int) -> Array: return [lists["0"][tile], lists["1"][tile], lists["2"][tile]])
