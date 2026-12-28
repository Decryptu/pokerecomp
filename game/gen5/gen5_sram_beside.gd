class_name Gen5SramBeside
extends RefCounted
## A save that the flash keeps beside the journey's two copies, in one block. The trainer's block marks it as made and knows its count.

enum Which { HALL_OF_FAME = 8 }

const MADE: int = 0xC21E
const MARKS_AT: int = 0x30
const COUNTS_AT: Dictionary[StringName, int] = {Gen5Layout.FIRST: 0x44, Gen5Layout.SECOND: 0x5C}
const PLACES: Dictionary[StringName, Dictionary] = {
	Gen5Layout.FIRST: {Which.HALL_OF_FAME: [0x7C800, 0x7E000]},
	Gen5Layout.SECOND: {Which.HALL_OF_FAME: [0x74000, 0x75800]},
}
const FOOTER: int = 16

var _image: Gen5SramImage
var _trainer: Gen5SramBlock
var _which: Which
var _places: Array
var _size: int
var _count_at: int


func _init(image: Gen5SramImage, trainer: Gen5SramBlock, family: StringName, which: Which, size: int) -> void:
	_image = image
	_trainer = trainer
	_which = which
	_places = PLACES[family][which]
	_size = size
	_count_at = COUNTS_AT[family] + which * 4


func read() -> PackedByteArray: ## Nothing when there is none that holds.
	if _trainer.peek(MARKS_AT + _which * 2, 2) != MADE:
		return PackedByteArray()
	for at: int in _places:
		var bytes: PackedByteArray = _image.raw.slice(at, at + _size)
		var table: int = at + Gen5SramImage.closed_size(_size)
		var sums: PackedByteArray = _image.raw.slice(table, table + 4)
		var sound: bool = _image.raw.decode_u32(table + 12) == Gen5SramImage.MAGIC and _image.raw.decode_u16(table + 18) == NdsSramImage.crc(sums, 4)
		if sound and _image.raw.decode_u32(table + 4) == _trainer.peek(_count_at, 4) and sums.decode_u16(0) == NdsSramImage.crc(bytes, _size):
			return bytes
	return PackedByteArray()


func write(bytes: PackedByteArray) -> void:
	var count: int = (_trainer.peek(_count_at, 4) + 1) & Gen5SramImage.MOST_COUNT
	var end: int = Gen5SramImage.closed_size(_size)
	var whole: PackedByteArray = bytes.duplicate()
	whole.resize(end + 4 + FOOTER)
	whole.encode_u16(_size, count & 0xFFFF)
	whole.encode_u16(_size + 2, NdsSramImage.crc(bytes, _size))
	whole.encode_u16(end, NdsSramImage.crc(bytes, _size))
	whole.encode_u32(end + 4, count)
	whole.encode_u32(end + 8, whole.size())
	whole.encode_u32(end + 12, Gen5SramImage.MAGIC)
	whole.encode_u16(end + 18, NdsSramImage.crc(whole.slice(end, end + 4), 4))
	for at: int in _places:
		_image.raw = _image.raw.slice(0, at) + whole + _image.raw.slice(at + whole.size())
	_trainer.put(MARKS_AT + _which * 2, 2, MADE)
	_trainer.put(_count_at, 4, count)
