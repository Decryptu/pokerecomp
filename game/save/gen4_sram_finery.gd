class_name Gen4SramFinery
extends RefCounted
## What a cartridge keeps to show off with: Poffins, what a contest leaves, the photos of Johto, and seals for Poké Balls.

const POFFIN_SIZE: int = 8

var _block: Gen4SramBlock
var _entries: Dictionary


func _init(block: Gen4SramBlock, entries: Dictionary) -> void:
	_block = block
	_entries = entries


func run(extra: Dictionary) -> void:
	if _entries.has("poffins"):
		_poffins(extra, _entries["poffins"])
	if _entries.has("clips"):
		Gen4SramClips.new(_block, _entries["clips"]).run(extra)
	if _entries.has("album"):
		Gen4SramPhotos.new(_block, _entries["album"]).run(extra)
	if _entries.has("seals"):
		_seals(extra, _entries["seals"])


func _poffins(extra: Dictionary, at: int) -> void: ## Each its type, five flavours and smoothness, a byte apiece.
	if not _block.writing:
		var kept: Array = []
		for slot: int in Gen4Poffins.MOST:
			var row: PackedByteArray = _block.bytes.slice(at + slot * POFFIN_SIZE, at + (slot + 1) * POFFIN_SIZE)
			if row[0] < Gen4Poffins.Type.NONE:
				kept.append({"type": row[0], "flavors": Array(row.slice(1, 1 + Gen4Poffins.FLAVORS)), "smoothness": row[1 + Gen4Poffins.FLAVORS]})
		extra[Gen4Poffins.KEY] = kept
		return
	var poffins: Array = extra.get(Gen4Poffins.KEY, [])
	for slot: int in Gen4Poffins.MOST:
		var row: Array = [Gen4Poffins.Type.NONE, 0, 0, 0, 0, 0, 0]
		if slot < poffins.size():
			row = [poffins[slot]["type"]] + Gen4Poffins.attributes(poffins[slot])
		for index: int in row.size():
			_block.put(at + slot * POFFIN_SIZE + index, 1, int(row[index]))


func _seals(extra: Dictionary, at: int) -> void: ## The twelve capsules, then how many of each seal lie in the case.
	var size: int = Gen4Seals.PLACES * Gen4Seals.SEAL
	var counts: int = at + Gen4Seals.CAPSULES * size
	if not _block.writing:
		extra[Gen4Seals.CAPSULES_KEY] = range(Gen4Seals.CAPSULES).map(func(index: int) -> Array: return Array(_block.bytes.slice(at + index * size, at + (index + 1) * size)))
		var case: Dictionary = {}
		for seal: int in range(1, Gen4Seals.KINDS + 1):
			if _block.bytes[counts + seal - 1] > 0:
				case[seal] = _block.bytes[counts + seal - 1]
		extra[Gen4Seals.KEY] = case
		return
	var capsules: Array = extra.get(Gen4Seals.CAPSULES_KEY, [])
	for index: int in Gen4Seals.CAPSULES:
		var capsule: Array = capsules[index] if index < capsules.size() else Gen4Seals.bare()
		for byte: int in size:
			_block.put(at + index * size + byte, 1, int(capsule[byte]))
	for seal: int in range(1, Gen4Seals.KINDS + 1):
		_block.put(counts + seal - 1, 1, int((extra.get(Gen4Seals.KEY, {}) as Dictionary).get(seal, 0)))
