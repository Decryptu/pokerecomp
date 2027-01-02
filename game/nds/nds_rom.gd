class_name NdsRom
extends RefCounted

## A Nintendo DS dump's header, file system and code modules, over a verified [RomFile].

const TITLE_SIZE: int = 12
const CODE_AT: int = 0x0C
const REVISION_AT: int = 0x1E
const ARM9_AT: int = 0x20 ## Offset, entry, RAM address, size.
const NAMES_AT: int = 0x40 ## FNT offset and size, FAT offset and size.
const OVERLAYS_AT: int = 0x50
const HEADER_CRC_AT: int = 0x15E
const OVERLAY_ROW: int = 32
const ROOT: int = 0xF000
const ARM9: int = -1 ## The module number [method at] takes for the ARM9 binary itself.

var rom: RomFile
var title: String = ""
var game_code: String = ""
var revision: int = 0
var files: Dictionary = {} ## Path to file id.
var _files_at: int = 0
var _files_size: int = 0
var _modules: Dictionary = {}


static func open(from: RomFile) -> NdsRom:
	var out := NdsRom.new()
	out.rom = from
	out.title = from.slice(0, TITLE_SIZE).get_string_from_ascii()
	out.game_code = from.slice(CODE_AT, 4).get_string_from_ascii()
	out.revision = from.u8(REVISION_AT)
	out._files_at = from.u32le(NAMES_AT + 8)
	out._files_size = from.u32le(NAMES_AT + 12)
	return out


func describe() -> String:
	return "%s (%s) revision %d" % [title, game_code, revision]


## `SVC_GetCRC16` over the header, from 0xFFFF.
func header_checksum() -> int:
	var crc: int = 0xFFFF
	for byte: int in rom.slice(0, HEADER_CRC_AT):
		crc ^= byte
		for bit: int in 8:
			crc = crc >> 1 ^ 0xA001 if crc & 1 != 0 else crc >> 1
	return crc


func checksum_holds() -> bool:
	return header_checksum() == rom.u16le(HEADER_CRC_AT)


func read_names() -> void:
	files = {}
	var fnt: PackedByteArray = rom.slice(rom.u32le(NAMES_AT), rom.u32le(NAMES_AT + 4))
	_read_directory(fnt, ROOT, "", {})


func _read_directory(fnt: PackedByteArray, number: int, path: String, seen: Dictionary) -> void:
	if seen.has(number):
		return
	seen[number] = true
	var row: int = (number & 0xFFF) * 8
	if row + 8 > fnt.size():
		return
	var at: int = fnt.decode_u32(row)
	var id: int = fnt.decode_u16(row + 4)
	while at < fnt.size():
		var head: int = fnt[at]
		if head == 0:
			break
		var length: int = head & 0x7F
		if at + 1 + length > fnt.size():
			break
		var name: String = path + fnt.slice(at + 1, at + 1 + length).get_string_from_ascii()
		at += length + 1
		if head & 0x80 != 0:
			if at + 2 > fnt.size():
				break
			_read_directory(fnt, fnt.decode_u16(at), name + "/", seen)
			at += 2
		else:
			files[name] = id
			id += 1


func file(path: String) -> PackedByteArray:
	return file_by_id(int(files[path])) if files.has(path) else PackedByteArray()


func file_by_id(id: int) -> PackedByteArray:
	if id < 0 or id * 8 + 8 > _files_size:
		return PackedByteArray()
	var from: int = rom.u32le(_files_at + id * 8)
	var to: int = rom.u32le(_files_at + id * 8 + 4)
	return rom.slice(from, to - from) if to >= from else PackedByteArray()


## A code module unpacked, as `{base, bytes}`; [constant ARM9] or an overlay's number.
func module(number: int) -> Dictionary:
	if _modules.has(number):
		return _modules[number]
	var out: Dictionary = {}
	if number == ARM9:
		out = {"base": rom.u32le(ARM9_AT + 8), "bytes": NdsCompression.module(
			rom.slice(rom.u32le(ARM9_AT), rom.u32le(ARM9_AT + 12))
		)}
	else:
		var row: int = rom.u32le(OVERLAYS_AT) + number * OVERLAY_ROW
		var data: PackedByteArray = file_by_id(rom.u32le(row + 24))
		out = {"base": rom.u32le(row + 4), "bytes": NdsCompression.module(data) if rom.u32le(row + 28) >> 24 & 1 != 0 else data}
	_modules[number] = out
	return out


## [param size] bytes at a module's RAM [param address]; empty outside it.
func at(number: int, address: int, size: int) -> PackedByteArray:
	var from: Dictionary = module(number)
	var offset: int = address - int(from["base"])
	var bytes: PackedByteArray = from["bytes"]
	return bytes.slice(offset, offset + size) if offset >= 0 and offset + size <= bytes.size() else PackedByteArray()
