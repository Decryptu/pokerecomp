class_name RomFile
extends RefCounted

## A cartridge dump held in memory for an import. [method open_verified] refuses
## a dump [RomVerifier] has not accepted, since each layout's offsets belong to one
## dump. Reads are bounds-checked and return zero, so a corrupt stream ends as
## "did not decode" rather than a fault.

## Game Boy banks are 16 KiB; the bank helpers below are Game Boy only.
const BANK_SIZE: int = 0x4000

var path: String = ""
var sha1: String = ""
var id: StringName = &""

var _bytes: PackedByteArray = PackedByteArray()
var _file: FileAccess = null
var _size: int = 0


static func open_verified(rom_path: String) -> RomFile:
	return read_verified(rom_path).get("rom")


static func read_verified(rom_path: String) -> Dictionary:
	var result: Dictionary = RomVerifier.identify(rom_path)
	if result["status"] != RomVerifier.Status.OK:
		return result
	var rom: RomFile = from_file(rom_path, result["id"])
	if rom == null:
		return {"status": RomVerifier.Status.NOT_FOUND, "message": "Could not open the file."}
	rom.sha1 = result["sha1"]
	result["rom"] = rom
	return result


static func from_file(rom_path: String, game_id: StringName = &"") -> RomFile:
	var file: FileAccess = FileAccess.open(rom_path, FileAccess.READ)
	if file == null:
		return null
	var rom := RomFile.new()
	rom.path = rom_path
	rom.id = game_id
	rom._file = file
	rom._size = file.get_length()
	return rom


static func verify_bytes(data: PackedByteArray, source: String) -> Dictionary:
	var result: Dictionary = RomVerifier.identify_bytes(data)
	if result["status"] == RomVerifier.Status.OK:
		var rom: RomFile = from_bytes(data, result["id"])
		rom.path = source
		rom.sha1 = result["sha1"]
		result["rom"] = rom
	return result


static func from_bytes(data: PackedByteArray, game_id: StringName = &"") -> RomFile:
	var rom := RomFile.new()
	rom.id = game_id
	rom._bytes = data
	rom._size = data.size()
	return rom


## A bank and CPU address as a dump offset. Only the low 14 bits of an address
## locate it within a bank, so the fixed and switchable windows both resolve.
static func linear(bank: int, address: int) -> int:
	return bank * BANK_SIZE + (address & 0x3FFF)


## The bank a dump offset falls in, for a pointer that carries no bank.
static func bank_of(offset: int) -> int:
	@warning_ignore("integer_division")
	return offset / BANK_SIZE


## Where a run with no stated length stops, as a Generation 1 `text_far` target.
static func bank_end(bank: int) -> int:
	return (bank + 1) * BANK_SIZE


func size() -> int:
	return _size


func bytes() -> PackedByteArray:
	if _bytes.is_empty() and _file != null and _size > 0:
		_file.seek(0)
		_bytes = _file.get_buffer(_size)
		_file.close()
		_file = null
	return _bytes


func in_bounds(offset: int, length: int = 1) -> bool:
	return offset >= 0 and length >= 0 and offset + length <= _size


func u8(offset: int) -> int:
	if not in_bounds(offset):
		return 0
	if _file != null:
		_file.seek(offset)
		return _file.get_8()
	return _bytes[offset]


func s8(offset: int) -> int:
	return signed_byte(u8(offset))


static func signed_byte(value: int) -> int:
	return value - 0x100 if (value & 0x80) != 0 else value


func u16le(offset: int) -> int:
	if not in_bounds(offset, 2):
		return 0
	if _file != null:
		_file.seek(offset)
		return _file.get_16()
	return _bytes[offset] | (_bytes[offset + 1] << 8)


func s16le(offset: int) -> int:
	var value: int = u16le(offset)
	return value - 0x10000 if (value & 0x8000) != 0 else value


func u32le(offset: int) -> int:
	if not in_bounds(offset, 4):
		return 0
	if _file != null:
		_file.seek(offset)
		return _file.get_32()
	return _bytes[offset] | (_bytes[offset + 1] << 8) | (_bytes[offset + 2] << 16) | (_bytes[offset + 3] << 24)


func slice(offset: int, length: int) -> PackedByteArray:
	if not in_bounds(offset, length) or length == 0:
		return PackedByteArray()
	if _file != null:
		_file.seek(offset)
		return _file.get_buffer(length)
	return _bytes.slice(offset, offset + length)


## A three-byte bank and little-endian address pointer, as { bank, address }.
func far_pointer(offset: int) -> Dictionary:
	return {"bank": u8(offset), "address": u16le(offset + 1)}
