class_name Gen4SramImage
extends RefCounted
## `savedata.c`'s flash: two copies of two blocks, the game's own and the PC boxes', each closed by a footer of
## counters, size, magic and CRC. Diamond, Pearl and Platinum let the two blocks live in different copies.

enum Block { NORMAL, BOXES }

const SIZE: int = 0x80000
const COPY: int = 0x40000
const COPIES: int = 2
const MAGIC: int = 0x20060623 ## `SECTOR_SIGNATURE`
const BLOCKS: Dictionary = { ## Where each block starts in a copy and its size, footer included: `SaveData.blockInfo` of the running games.
	&"diamond": [[0, 0xC100], [0xC100, 0x121E0]],
	&"platinum": [[0, 0xCF2C], [0xCF2C, 0x121E4]],
	&"heartgold": [[0, 0xF628], [0xF700, 0x12310]],
}
const OWNERS: Dictionary = {&"diamond": "Diamond or Pearl", &"platinum": "Platinum", &"heartgold": "HeartGold or SoulSilver"}
const POLYNOMIAL: int = 0x1021

var raw: PackedByteArray
var blocks: Array[PackedByteArray] = []
var copies: Array[int] = [] ## Which copy each block came from.
var refusal: String = ""
var _family: StringName
var _counters: Array = []
static var _table := PackedInt32Array()


func _init(bytes: PackedByteArray, family: StringName) -> void:
	raw = bytes.duplicate()
	_family = family
	if raw.size() < SIZE:
		refusal = "a Generation 4 cartridge save is 512 KiB"
		return
	for other: StringName in BLOCKS:
		if other != family and range(COPIES).any(func(copy: int) -> bool: return _is_marked(copy, Block.NORMAL, other)):
			refusal = "it is a save from %s" % OWNERS[other]
			return
	var picked: Array = _pick()
	if picked.is_empty():
		refusal = "neither of the cartridge's two saves passes its checksums"
		return
	for block: int in Block.values():
		copies.append(int(picked[block]["copy"]))
		_counters.append((picked[block] as Dictionary).duplicate())
		blocks.append(raw.slice(_start(copies[block], block, family), _end(copies[block], block, family)))


static func crc(bytes: PackedByteArray, length: int) -> int: ## `MATH_CalcCRC16CCITT`
	if _table.is_empty():
		for index: int in 256:
			var value: int = index << 8
			for bit: int in 8:
				value = (value << 1 ^ (POLYNOMIAL if value & 0x8000 else 0)) & 0xFFFF
			_table.append(value)
	var out: int = 0xFFFF
	for at: int in length:
		out = (out << 8 ^ _table[out >> 8 ^ bytes[at]]) & 0xFFFF
	return out


static func footer_size(family: StringName) -> int:
	return 16 if family == &"heartgold" else 20


static func _start(copy: int, block: int, family: StringName) -> int:
	return copy * COPY + int(BLOCKS[family][block][0])


static func _end(copy: int, block: int, family: StringName) -> int:
	return _start(copy, block, family) + int(BLOCKS[family][block][1])


func _is_marked(copy: int, block: int, family: StringName) -> bool:
	var end: int = _end(copy, block, family)
	return raw.decode_u32(end - 8) == MAGIC and raw.decode_u32(end - 12) == int(BLOCKS[family][block][1])


static func _follows(later: int, earlier: int) -> bool: ## `SaveCounterCompare`: a counter wraps.
	if [later, earlier] in [[0, 0xFFFFFFFF], [0xFFFFFFFF, 0]]:
		return later == 0
	return later > earlier


func _sound(block: int) -> Array: ## The footers of the copies that pass, the later first.
	var out: Array = []
	for copy: int in COPIES:
		var end: int = _end(copy, block, _family)
		var length: int = int(BLOCKS[_family][block][1]) - footer_size(_family)
		if _is_marked(copy, block, _family) and raw.decode_u16(end - 2) == crc(raw.slice(_start(copy, block, _family), end), length):
			var first: int = end - footer_size(_family)
			out.append({"copy": copy, "game": raw.decode_u32(first), "block": raw.decode_u32(first + 4) if _family != &"heartgold" else raw.decode_u32(first)})
	if out.size() == COPIES:
		var games: Array = [out[1]["game"], out[0]["game"]]
		if _follows(games[0], games[1]) or games[0] == games[1] and _follows(out[1]["block"], out[0]["block"]):
			out.reverse()
	return out


func _pick() -> Array: ## `SaveData_LoadCheck` and HeartGold's `Save_GetSaveFilesStatus`: a footer for each block, of the same save.
	var normals: Array = _sound(Block.NORMAL)
	var boxes: Array = _sound(Block.BOXES)
	if _family == &"heartgold":
		for one: Dictionary in normals:
			if one in boxes:
				return [one, one]
		return []
	if normals.is_empty() or boxes.is_empty():
		return []
	if normals[0]["game"] == boxes[0]["game"] or normals.size() + boxes.size() == COPIES:
		return [normals[0], boxes[0]]
	if normals.size() == COPIES:
		return [normals[1], boxes[0]]
	return [normals[0], boxes[1]] if boxes[1]["game"] == normals[0]["game"] else []


func write() -> void: ## The blocks as the next full save, each over the copy it did not come from.
	for block: int in Block.values():
		var copy: int = 1 - copies[block]
		var bytes: PackedByteArray = blocks[block]
		var length: int = bytes.size() - footer_size(_family)
		var row: Dictionary = _counters[block]
		row["game"] = (int(row["game"]) + 1) & 0xFFFFFFFF
		row["block"] = (int(row["block"]) + 1) & 0xFFFFFFFF
		row["copy"] = copy
		bytes.encode_u32(length, row["game"])
		if _family != &"heartgold":
			bytes.encode_u32(length + 4, row["block"])
		bytes.encode_u16(bytes.size() - 2, crc(bytes, length))
		blocks[block] = bytes
		copies[block] = copy
		raw = raw.slice(0, _start(copy, block, _family)) + bytes + raw.slice(_end(copy, block, _family))
