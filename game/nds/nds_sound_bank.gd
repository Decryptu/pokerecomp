class_name NdsSoundBank
extends RefCounted

## An SBNK's instruments, read as `SND_ReadInstData` does.

enum Kind { NONE, PCM, PSG, NOISE, DIRECT, EMPTY, DRUMS = 16, KEYS = 17 }
enum Note { KIND, WAVE, ARCHIVE, ROOT, ATTACK, DECAY, SUSTAIN, RELEASE, PAN } ## What [method note] answers.

const WAVE_ARCHIVES: int = 4
const LIST: int = 0x38
const ENTRY: int = 12 ## A drum's or a key range's instrument, its kind in the first two bytes.
const KEY_RANGES: int = 8

var _bytes: PackedByteArray
var _archives: PackedInt32Array ## The wave archives an instrument picks from by number.
var _notes: Dictionary = {}


func _init(bytes: PackedByteArray, archives: PackedInt32Array) -> void:
	_bytes = bytes
	_archives = archives


## Empty when the program has no sound for the key.
func note(program: int, key: int) -> PackedInt32Array:
	var index: int = program << 7 | key
	if not _notes.has(index):
		_notes[index] = _find(program, key)
	return _notes[index]


func _find(program: int, key: int) -> PackedInt32Array:
	if program < 0 or _bytes.size() < LIST + 4 or program >= _bytes.decode_u32(LIST):
		return PackedInt32Array()
	if LIST + 8 + program * 4 > _bytes.size():
		return PackedInt32Array()
	var record: int = _bytes.decode_u32(LIST + 4 + program * 4)
	var at: int = (record >> 8) & 0xFFFF
	match record & 0xFF:
		Kind.PCM, Kind.PSG, Kind.NOISE, Kind.DIRECT:
			return _entry(record & 0xFF, at)
		Kind.DRUMS:
			if at + 2 <= _bytes.size() and key >= _bytes[at] and key <= _bytes[at + 1]:
				return _nested(at + 2 + (key - _bytes[at]) * ENTRY)
		Kind.KEYS:
			if at + KEY_RANGES <= _bytes.size():
				for index: int in KEY_RANGES:
					if key <= _bytes[at + index]:
						return _nested(at + KEY_RANGES + index * ENTRY)
	return PackedInt32Array()


func _nested(at: int) -> PackedInt32Array:
	if at < 0 or at + ENTRY > _bytes.size():
		return PackedInt32Array()
	return _entry(_bytes[at], at + 2)


func _entry(kind: int, at: int) -> PackedInt32Array:
	if kind not in [Kind.PCM, Kind.PSG, Kind.NOISE] or at < 0 or at + 10 > _bytes.size():
		return PackedInt32Array()
	var archive: int = _archives[_bytes[at + 2]] if kind == Kind.PCM and _bytes[at + 2] < WAVE_ARCHIVES else NdsSoundArchive.NONE
	return PackedInt32Array([
		kind, _bytes.decode_u16(at), archive, _bytes[at + 4], _bytes[at + 5], _bytes[at + 6], _bytes[at + 7], _bytes[at + 8], _bytes[at + 9],
	])
