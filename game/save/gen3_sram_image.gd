class_name Gen3SramImage
extends RefCounted # save.c's flash: two slots of fourteen sectors in any rotation, the one with the later counter being the game, and two Hall of Fame sectors.

const SIZE: int = 0x20000
const SECTOR: int = 0x1000
const PAYLOAD: int = 0xF80
const SECTORS: int = 14
const SLOTS: int = 2
const SIGNATURE: int = 0x08012025
const ID_AT: int = 0xFF4
const SUM_AT: int = 0xFF6
const SIGNATURE_AT: int = 0xFF8
const COUNTER_AT: int = 0xFFC
const HALL: int = 28
const HALL_SECTORS: int = 2
const HALL_BYTES: int = 6000
const STORAGE: int = 0x83D0
const BLOCKS: Dictionary = { # `sizeof(struct SaveBlock2)` and `SaveBlock1`; Sapphire's are Ruby's.
	&"ruby": [0x890, 0x3AC0, STORAGE], &"firered": [0xF24, 0x3D68, STORAGE], &"emerald": [0xF2C, 0x3D88, STORAGE],
}
const OWNERS: Dictionary = {&"ruby": "Ruby or Sapphire", &"firered": "FireRed or LeafGreen", &"emerald": "Emerald"}
const MARK_AT: int = 0xAC # FireRed's `unkFlag1`, always 1, and Emerald's `encryptionKey`.
const FIRST_SECTORS: Array[int] = [0, 1, 5] # `SECTOR_ID_*_START`, in the order of [constant BLOCKS].

var raw: PackedByteArray
var blocks: Array[PackedByteArray] = [] # `gSaveBlock2`, `gSaveBlock1` and `gPokemonStorage`.
var slot: int = -1 # Which of the two the blocks came from.
var refusal: String = ""
var _sizes: Array


func _init(bytes: PackedByteArray, engine: StringName) -> void:
	raw = bytes.duplicate()
	_sizes = BLOCKS[engine]
	if raw.size() < SIZE:
		refusal = "a Generation 3 cartridge save is 128 KiB"
		return
	var written: StringName = _written_by()
	if written not in [&"", engine]:
		refusal = "it is a save from %s" % OWNERS[written]
		return
	var counters: Array = range(SLOTS).map(_counter)
	if counters == [-1, -1]:
		refusal = "neither of the cartridge's two saves passes its checksums"
		return
	slot = 0 if counters[1] < 0 or counters[0] >= 0 and not _follows(counters[1], counters[0]) else 1
	for block: int in _sizes.size():
		blocks.append(_joined(block))


static func _follows(later: int, earlier: int) -> bool: # `GetSaveValidStatus`: the counter wraps.
	return earlier == 0xFFFFFFFF if later == 0 else (later > earlier and not (earlier == 0 and later == 0xFFFFFFFF))


func _written_by() -> StringName: # The checksums let a smaller game's save pass for a larger one's. Only Ruby's first sector is blank past its own block.
	for at: int in range(0, SLOTS * SECTORS * SECTOR, SECTOR):
		if raw.decode_u32(at + SIGNATURE_AT) == SIGNATURE and raw.decode_u16(at + ID_AT) == 0:
			if raw.slice(at + int(BLOCKS[&"ruby"][0]), at + PAYLOAD).count(0) == PAYLOAD - int(BLOCKS[&"ruby"][0]):
				return &"ruby"
			return &"firered" if raw.decode_u32(at + MARK_AT) == 1 else &"emerald"
	return &""


func _counter(of_slot: int) -> int: # The slot's save counter, or -1 unless every sector of it is sound.
	var found: Dictionary = {}
	for at: int in _sectors(of_slot):
		var id: int = raw.decode_u16(at + ID_AT)
		if raw.decode_u32(at + SIGNATURE_AT) == SIGNATURE and id < SECTORS and raw.decode_u16(at + SUM_AT) == checksum(raw, at, _length(id)):
			found[id] = raw.decode_u32(at + COUNTER_AT)
	if found.size() != SECTORS:
		return -1
	var expected: int = int(found[0])
	for id: int in SECTORS:
		if int(found[id]) != expected:
			return -1
	return expected


static func _sectors(of_slot: int) -> Array:
	return range(of_slot * SECTORS * SECTOR, (of_slot + 1) * SECTORS * SECTOR, SECTOR)


static func _block_of(id: int) -> int:
	return 0 if id < FIRST_SECTORS[1] else (1 if id < FIRST_SECTORS[2] else 2)


func _length(id: int) -> int: # `SAVEBLOCK_CHUNK`.
	var block: int = _block_of(id)
	return clampi(int(_sizes[block]) - (id - FIRST_SECTORS[block]) * PAYLOAD, 0, PAYLOAD)


static func checksum(bytes: PackedByteArray, from: int, length: int) -> int: # `CalculateChecksum`.
	var sum: int = 0
	for at: int in range(from, from + length / 4 * 4, 4):
		sum += bytes.decode_u32(at)
	sum &= 0xFFFFFFFF
	return ((sum >> 16) + sum) & 0xFFFF


func _joined(block: int) -> PackedByteArray:
	var out := PackedByteArray()
	var parts: Dictionary = {}
	for at: int in _sectors(slot):
		parts[raw.decode_u16(at + ID_AT)] = at
	var id: int = FIRST_SECTORS[block]
	while out.size() < int(_sizes[block]):
		out.append_array(raw.slice(parts[id], parts[id] + _length(id)))
		id += 1
	return out


func hall_of_fame() -> PackedByteArray: # Empty without one.
	for index: int in HALL_SECTORS:
		var at: int = (HALL + index) * SECTOR
		if raw.decode_u32(at + SIGNATURE_AT) != SIGNATURE or raw.decode_u16(at + ID_AT) != checksum(raw, at, PAYLOAD):
			return PackedByteArray()
	return raw.slice(HALL * SECTOR, HALL * SECTOR + PAYLOAD) + raw.slice((HALL + 1) * SECTOR, (HALL + 1) * SECTOR + PAYLOAD)


func write(hall: PackedByteArray) -> void: # The blocks as the next save over the older slot, whose sectors turn by one; an empty [param hall] leaves the cartridge's.
	var first: Array = _sectors(slot)
	var place: int = 0
	var counter: int = 0
	for index: int in SECTORS:
		if raw.decode_u16(first[index] + ID_AT) == 0:
			place = index
			counter = (raw.decode_u32(first[index] + COUNTER_AT) + 1) & 0xFFFFFFFF
	slot = 1 - slot
	for id: int in SECTORS:
		var at: int = (slot * SECTORS + (place + 1 + id) % SECTORS) * SECTOR
		var block: int = _block_of(id)
		var from: int = (id - FIRST_SECTORS[block]) * PAYLOAD
		_put(at, blocks[block].slice(from, from + _length(id)))
		raw.encode_u16(at + ID_AT, id)
		raw.encode_u16(at + SUM_AT, checksum(raw, at, _length(id)))
		raw.encode_u32(at + SIGNATURE_AT, SIGNATURE)
		raw.encode_u32(at + COUNTER_AT, counter)
	for index: int in HALL_SECTORS if not hall.is_empty() else 0:
		var at: int = (HALL + index) * SECTOR
		_put(at, hall.slice(index * PAYLOAD, (index + 1) * PAYLOAD))
		raw.encode_u16(at + ID_AT, checksum(raw, at, PAYLOAD))
		raw.encode_u32(at + SIGNATURE_AT, SIGNATURE)


func _put(at: int, payload: PackedByteArray) -> void:
	for index: int in SECTOR:
		raw[at + index] = payload[index] if index < payload.size() else 0
