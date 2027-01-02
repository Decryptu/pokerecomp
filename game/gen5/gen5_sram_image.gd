class_name Gen5SramImage
extends NdsSramImage
## `backup_system.c`'s flash: two copies alike of blocks with their count and CRC, a table of all CRCs and a footer.

const MAGIC: int = 0x31053527
const COPY: Dictionary[StringName, int] = {Gen5Layout.FIRST: 0x24000, Gen5Layout.SECOND: 0x26000}
const PAGE: int = 0x100
const BOXES: Array = [0x3E0, 0xFF0, 0xFF0, 0xFF0, 0xFF0, 0xFF0, 0xFF0, 0xFF0, 0xFF0, 0xFF0, 0xFF0, 0xFF0, 0xFF0,
	0xFF0, 0xFF0, 0xFF0, 0xFF0, 0xFF0, 0xFF0, 0xFF0, 0xFF0, 0xFF0, 0xFF0, 0xFF0, 0xFF0]
const SIZES: Dictionary[StringName, Array] = { ## Of the blocks behind the boxes', which both pairs begin with.
	Gen5Layout.FIRST: [
		0x9C0, 0x534, 0x68, 0x9C, 0x1338, 0x7C4, 0xD54, 0x2C, 0x658, 0xA94, 0x1AC, 0x3EC, 0x5C, 0x1E0, 0xA8, 0x460, 0x1400, 0x2A4, 0x2DC, 0x34C, 0x3EC, 0xF8,
		0x2FC, 0x94, 0x35C, 0x1CC, 0x168, 0xEC, 0x1B0, 0x1C, 0x4D4, 0x34, 0x3C, 0x1AC, 0xB90, 0x9C, 0x850, 0x28, 0x284, 0x10, 0x5C, 0x16C, 0x40, 0xFC,
	],
	Gen5Layout.SECOND: [
		0x9EC, 0x534, 0xB0, 0xA8, 0x1338, 0x7C4, 0xD54, 0x94, 0x658, 0xA94, 0x1AC, 0x3EC, 0x5C, 0x1E0, 0xA8, 0x460, 0x1400, 0x2A4, 0xE0, 0x34C, 0x4E0, 0xF8,
		0x2FC, 0x94, 0x35C, 0x1D4, 0x1E0, 0xF0, 0x1B4, 0x4DC, 0x34, 0x3C, 0x1AC, 0xB90, 0xAC, 0x850, 0x284, 0x10, 0xA8, 0x16C, 0x80, 0xFC, 0x16A8, 0x498, 0x60,
		0xFC, 0x3E4, 0xF0,
	],
}
const NAMES: Dictionary[StringName, Dictionary] = { ## Where the blocks that hold something of a journey are.
	Gen5Layout.FIRST: {
		"storage": 0, "boxes": 1, "bag": 25, "party": 26, "trainer": 27, "place": 28, "unity": 29, "c_gear": 32, "signature": 33, "date": 37, "records": 38,
		"words": 39, "mail": 40, "people": 41, "musical": 42, "city": 43, "events": 45, "gimmick": 48, "battle_box": 49, "daycare": 50, "boulders": 51,
		"misc": 52, "entralink": 53, "shortcuts": 54, "dex": 55, "wild": 56, "subway_play": 57, "subway": 58, "entree": 61, "greetings": 62, "survey": 63,
		"trial_house": 65, "first_team": 66, "met": 68,
	},
	Gen5Layout.SECOND: {
		"storage": 0, "boxes": 1, "bag": 25, "party": 26, "trainer": 27, "place": 28, "unity": 29, "c_gear": 32, "signature": 33, "date": 37, "records": 38,
		"words": 39, "mail": 40, "people": 41, "musical": 42, "city": 43, "events": 45, "gimmick": 48, "battle_box": 49, "daycare": 50, "boulders": 51,
		"misc": 52, "entralink": 53, "dex": 54, "wild": 55, "subway_play": 56, "subway": 57, "entree": 60, "survey": 61, "tower": 62, "trial_house": 63,
		"first_team": 64, "traded": 65, "met": 66, "avenue": 67, "medals": 68, "keys": 69, "funfest": 70, "studio": 71,
	},
}
const OWNERS: Dictionary[StringName, String] = {Gen5Layout.FIRST: "Black or White", Gen5Layout.SECOND: "Black 2 or White 2"}
const MOST_COUNT: int = 0xFFFFFFFF

var _family: StringName
var _copy: int = 0


func _init(bytes: PackedByteArray, family: StringName) -> void:
	raw = bytes.duplicate()
	_family = family
	if raw.size() < SIZE:
		refusal = "a Generation 5 cartridge save is 512 KiB"
		return
	for other: StringName in SIZES:
		if other != family and range(COPIES).any(func(copy: int) -> bool: return _is_closed(copy, other)):
			refusal = "it is a save from %s" % OWNERS[other]
			return
	for copy: int in _by_age():
		if _take(copy):
			return
	refusal = "neither of the cartridge's two saves passes its checksums"


static func sizes(family: StringName) -> Array:
	return BOXES + SIZES[family]


static func places(family: StringName) -> Array[int]: ## Where each block starts in a copy, then the table of their CRCs.
	var out: Array[int] = [0]
	for size: int in sizes(family):
		out.append(out[-1] + closed_size(size))
	return out


static func closed_size(size: int) -> int: ## Of a block with its count and CRC, up to the next.
	return (size + 4 + PAGE - 1) / PAGE * PAGE


func place(part: String) -> int: ## The block's number.
	return NAMES[_family][part]


func has(part: String) -> bool:
	return NAMES[_family].has(part)


static func _table_size(family: StringName) -> int: ## Of whole words.
	return (sizes(family).size() + 1) / 2 * 4


static func _footer(copy: int, family: StringName) -> int: ## `{count, size, magic, 0, CRC of the table}`
	return copy * COPY[family] + places(family)[-1] + _table_size(family)


func _is_closed(copy: int, family: StringName) -> bool:
	var end: int = _footer(copy, family)
	var table: PackedByteArray = raw.slice(end - _table_size(family), end)
	return raw.decode_u32(end + 8) == MAGIC and raw.decode_u32(end + 4) == end + 16 - copy * COPY[family] and raw.decode_u16(end + 14) == crc(table, table.size())


func _by_age() -> Array: ## The copies with a sound footer, the latest first.
	var out: Array = range(COPIES).filter(func(copy: int) -> bool: return _is_closed(copy, _family))
	if out.size() == COPIES and _count(1) == (_count(0) + 1) & MOST_COUNT:
		out.reverse()
	return out


func _count(copy: int) -> int:
	return raw.decode_u32(_footer(copy, _family))


func _take(first: int) -> bool: ## All blocks as [param first]'s table wants them, each from either copy.
	var starts: Array[int] = places(_family)
	var wanted: Array = sizes(_family)
	_copy = first
	blocks.clear()
	copies.clear()
	for number: int in wanted.size():
		var sum: int = raw.decode_u16(first * COPY[_family] + starts[-1] + number * 2)
		for copy: int in [first, 1 - first]:
			var at: int = copy * COPY[_family] + starts[number]
			var bytes: PackedByteArray = raw.slice(at, at + int(wanted[number]))
			if raw.decode_u16(at + bytes.size() + 2) == sum and crc(bytes, bytes.size()) == sum:
				blocks.append(bytes)
				copies.append(copy)
				break
		if blocks.size() == number:
			return false
	return true


func write() -> void: ## In both copies, as the cartridge does.
	var starts: Array[int] = places(_family)
	var end: int = _footer(0, _family)
	var count: int = (_count(_copy) + 1) & MOST_COUNT
	var whole: PackedByteArray = raw.slice(_copy * COPY[_family], _copy * COPY[_family] + end + 16)
	var sums := PackedByteArray()
	sums.resize(_table_size(_family))
	for number: int in blocks.size():
		var bytes: PackedByteArray = blocks[number]
		var times: int = raw.decode_u16(copies[number] * COPY[_family] + starts[number] + bytes.size())
		sums.encode_u16(number * 2, crc(bytes, bytes.size()))
		var closed: PackedByteArray = bytes + PackedByteArray([0, 0, sums[number * 2], sums[number * 2 + 1]])
		closed.encode_u16(bytes.size(), (times + 1) & 0xFFFF)
		whole = whole.slice(0, starts[number]) + closed + whole.slice(starts[number] + closed.size())
	whole = whole.slice(0, starts[-1]) + sums + whole.slice(end)
	whole.encode_u32(end, count)
	whole.encode_u32(end + 4, end + 16)
	whole.encode_u32(end + 8, MAGIC)
	whole.encode_u16(end + 14, crc(sums, sums.size()))
	for copy: int in COPIES:
		var at: int = copy * COPY[_family]
		raw = raw.slice(0, at) + whole + raw.slice(at + whole.size())
