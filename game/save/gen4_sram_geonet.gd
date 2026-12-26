class_name Gen4SramGeonet
extends RefCounted
## Where the player of a cartridge is on the GeoNet globe and whom they met there (`WiFiHistory`), as [Gen4Geonet] has it.

const SIZE: int = 0xFF8 ## Its own checksum follows, but for Diamond and Pearl.
const FIELDS: Dictionary = {"country": [5, 1], "region": [6, 1]}
const ABROAD_AT: int = 4
const MAP_AT: int = 7
const MAP_SIZE: int = 4080
const COUNTRY: int = 16 ## Bytes of the map, a region having two bits.

var _block: Gen4SramBlock
var _at: int
var _checked: bool


func _init(block: Gen4SramBlock, at: int, family: StringName) -> void:
	_block = block
	_at = at
	_checked = family != &"diamond"


func run(extra: Dictionary) -> void:
	if _block.writing:
		if extra.has(Gen4Geonet.KEY):
			_write(extra[Gen4Geonet.KEY])
		return
	var record: Dictionary = {"abroad": _block.peek(_at + ABROAD_AT, 1) != 0, "seen": _seen()}
	_block.fields(record, FIELDS, _at)
	if int(record["country"]) != 0 or not (record["seen"] as Array).is_empty():
		extra[Gen4Geonet.KEY] = record


func _seen() -> Array:
	var out: Array = []
	for place: int in MAP_SIZE * 4:
		var met: int = _block.bytes[_at + MAP_AT + place / 4] >> place % 4 * 2 & 3
		if met != Gen4Geonet.Met.NOBODY:
			out.append([place / (COUNTRY * 4) + 1, place % (COUNTRY * 4), met])
	return out


func _write(record: Dictionary) -> void:
	_block.fields(record, FIELDS, _at)
	_block.put(_at + ABROAD_AT, 1, int(record["abroad"]))
	for at: int in MAP_SIZE:
		_block.bytes[_at + MAP_AT + at] = 0
	for row: Array in record["seen"]:
		_block.bytes[_at + MAP_AT + (int(row[0]) - 1) * COUNTRY + int(row[1]) / 4] |= int(row[2]) << int(row[1]) % 4 * 2
	if _checked:
		_block.put(_at + SIZE, 2, Gen4SramImage.crc(_block.bytes.slice(_at, _at + SIZE), SIZE))
