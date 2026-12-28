class_name NdsAdded
extends RefCounted
## What mods add, written as a DS cartridge's own files beside its last ones, so that whoever reads a species or a class of trainers by number finds it there: what a
## row leaves out is a copy of the cartridge species or class it is `like`.

const PIXELS_AT: int = 0x30 ## In a file of characters,
const COLOURS_AT: int = 0x28 ## and in one of colours.
const STEPS: int = 7 ## At most, from a first form to its last evolution.

var _data: GameData
var _files: Gen4Files
var _family: StringName
var _laid: Dictionary = {}
var _origins: Dictionary[int, int] = {} ## What evolves into each species.


func write(data: GameData, files: Gen4Files, overlay: Gen2ContentOverlay, last_species: int) -> void:
	_data = data
	_files = files
	var added: Array[int] = overlay.defined_numbers(Gen2ContentOverlay.KIND_SPECIES)
	for species: int in added + (range(1, last_species + 1) if not added.is_empty() else []):
		for row: Dictionary in data.evolutions(species):
			_origins.get_or_add(int(row["target"]), species)
	for species: int in added:
		_add_species(species, data.species(species))
	for trainer: int in overlay.defined_numbers(Gen2ContentOverlay.KIND_TRAINER):
		_add_trainer(trainer, data.trainer(trainer))
	for name: Array in _laid:
		files.replace(name[0], name[1], _laid[name])
	files.added = added


func _add_species(_species: int, _row: Dictionary) -> void:
	pass


func _add_trainer(_number: int, _row: Dictionary) -> void:
	pass


func _member(archive: StringName, index: int = 0) -> PackedByteArray:
	return _laid[[archive, index]] if _laid.has([archive, index]) else _files.member(archive, index)


func _borrow(archive: StringName, first: int, amount: int, to: int, from: int) -> void: ## All [param amount] files of number [param from], for number [param to].
	for index: int in amount if _files.has(archive) else 0:
		_laid[[archive, first + to * amount + index]] = _borrowed.bind(archive, first + from * amount + index)


static func _borrowed(files: Gen4Files, archive: StringName, index: int) -> PackedByteArray:
	return files.unpacked(archive, index)


func _copy_row(archive: StringName, member: int, size: int, to: int, from: int) -> void:
	var table: PackedByteArray = _member(archive, member)
	if from < 0 or table.size() < (from + 1) * size:
		return
	var row: PackedByteArray = table.slice(from * size, (from + 1) * size)
	table.resize(maxi(table.size(), to * size))
	_laid[[archive, member]] = table.slice(0, to * size) + row + table.slice((to + 1) * size)


func _first(species: int) -> int: ## What it comes from, as an egg has it.
	var out: int = species
	for step: int in STEPS:
		out = _origins.get(out, out)
	return out


static func _has_pictures(row: Dictionary) -> bool:
	return not (row["pics"]["front"] as Dictionary).is_empty() or not (row["pics"]["back"] as Dictionary).is_empty()


static func _filled(file: PackedByteArray, pixels: PackedByteArray, at: int = PIXELS_AT) -> PackedByteArray: ## [param file] with other characters of sixteen colours.
	return file.slice(0, at) + PokeContentArt.packed(pixels) + file.slice(at + pixels.size() / 2)


static func _coloured(file: PackedByteArray, colours: PackedInt32Array, at: int = COLOURS_AT) -> PackedByteArray:
	var out: PackedByteArray = file.duplicate()
	for index: int in colours.size():
		out.encode_u16(at + index * 2, colours[index])
	return out


static func _icon(files: Gen4Files, row: Dictionary, inks: PackedByteArray, model: int) -> PackedByteArray: ## In the file of icon [param model].
	return _filled(files.unpacked(&"poke_icon", model), PokeContentArt.icon(row, inks))


func _bytes(words: Array) -> PackedByteArray:
	var out := PackedByteArray()
	for word: int in words:
		out.append_array([word & 0xFF, word >> 8 & 0xFF])
	return out
