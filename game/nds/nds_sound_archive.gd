class_name NdsSoundArchive
extends RefCounted

## A Nintendo DS sound archive (SDAT). [method split] cuts one into the pack's own archives, so a
## song reads only its sequence, its bank and the samples it plays; an instance reads those back
## through [member _read], which takes an archive's name and a member's index and does not keep
## the object behind it alive.

enum Info { SEQUENCES, BANKS, WAVES, PLAYERS, NAMES } ## The members of [constant INFO].
enum Row { MEMBER, BANK, VOLUME, CHANNEL_PRIORITY, PLAYER_PRIORITY, PLAYER } ## A sequence's.

const INFO: StringName = &"sound_info"
const SEQUENCE: StringName = &"sound_sequence"
const BANK: StringName = &"sound_bank"
const WAVE: StringName = &"sound_wave"
const RECORDING: StringName = &"sound_recording" ## A song that is no sequence, as [NdsSoundRecording] plays it.
const NONE: int = -1
const BANK_ROW: int = 1 + NdsSoundBank.WAVE_ARCHIVES
const PAIR: int = 2 ## A wave archive's first wave and count, or a player's most sequences and channel mask.
const RECORD_KINDS: Array[int] = [0, 2, 3, 4] ## Where INFO lists each: 1 is sequence archives, 5 to 7 groups and streams.
const RECORDING_KIND: int = 7
const COMMANDS_AT: int = 0x18 ## Where an SSEQ says its commands start.
const WAVES_KEPT: int = 8 << 20 ## Bytes of decoded samples; the least recently decoded go first.

var _read: Callable
var _sequences: PackedInt32Array
var _banks: PackedInt32Array
var _wave_archives: PackedInt32Array
var _players: PackedInt32Array
var _ids: Dictionary = {}
var _ids_lock := Mutex.new() ## Names are asked for beside the thread that plays.
var _commands: Dictionary = {}
var _instruments: Dictionary = {}
var _waves: Dictionary = {}
var _waves_size: int = 0


func _init(read: Callable) -> void:
	_read = read
	_sequences = _info(Info.SEQUENCES)
	_banks = _info(Info.BANKS)
	_wave_archives = _info(Info.WAVES)
	_players = _info(Info.PLAYERS)


func sequence_count() -> int:
	return _sequences.size() / Row.size()


func has_sequence(id: int) -> bool:
	return field(id, Row.MEMBER) != NONE and bank_member(field(id, Row.BANK)) != NONE


func field(id: int, row: Row) -> int: ## [constant NONE] for a sequence the archive has not.
	return _sequences[id * Row.size() + row] if id >= 0 and id < sequence_count() else NONE


func bank_member(id: int) -> int:
	return _banks[id * BANK_ROW] if id >= 0 and id * BANK_ROW < _banks.size() else NONE


func most_sequences(player: int) -> int: ## A player holds one at least.
	return maxi(_players[player * PAIR], 1) if player >= 0 and player * PAIR < _players.size() else 1


func channel_mask(player: int) -> int: ## 0 when it leaves its sequences every channel.
	return _players[player * PAIR + 1] if player >= 0 and player * PAIR < _players.size() else 0


## The sequence a symbol such as `SEQ_TITLE01` names, [constant NONE] when there is none.
func id_of(symbol: String) -> int:
	_ids_lock.lock()
	if _ids.is_empty():
		var names: PackedStringArray = symbols()
		for id: int in names.size():
			_ids[names[id]] = id
	_ids_lock.unlock()
	return _ids.get(symbol, NONE) if not symbol.is_empty() else NONE


func symbols() -> PackedStringArray:
	return (_read.call(INFO, Info.NAMES) as PackedByteArray).get_string_from_utf8().split("\n")


func sequence(id: int) -> PackedByteArray: ## Its commands.
	if not _commands.has(id):
		_commands[id] = _read.call(SEQUENCE, field(id, Row.MEMBER))
	return _commands[id]


func bank(id: int) -> NdsSoundBank:
	if not _instruments.has(id):
		_instruments[id] = NdsSoundBank.new(_read.call(BANK, bank_member(id)), _banks.slice(id * BANK_ROW + 1, (id + 1) * BANK_ROW))
	return _instruments[id]


## Null when the wave archive or the wave is missing, as `GetWaveData` answers.
func wave(archive: int, index: int) -> NdsSoundWave:
	var row: int = archive * PAIR
	if archive < 0 or index < 0 or row >= _wave_archives.size() or index >= _wave_archives[row + 1]:
		return null
	var member: int = _wave_archives[row] + index
	if not _waves.has(member):
		_keep(member, NdsSoundWave.decode(_read.call(WAVE, member)))
	return _waves[member]


func wave_bytes(archive: int) -> PackedByteArray: ## The first wave of [param archive], undecoded.
	return _read.call(WAVE, _wave_archives[archive * PAIR]) if archive >= 0 and archive * PAIR < _wave_archives.size() else PackedByteArray()


func recording(id: int) -> PackedByteArray:
	return _read.call(RECORDING, id)


func _keep(member: int, decoded: NdsSoundWave) -> void:
	_waves[member] = decoded
	_waves_size += decoded.size()
	while _waves_size > WAVES_KEPT and _waves.size() > 1:
		var oldest: int = _waves.keys()[0]
		_waves_size -= (_waves[oldest] as NdsSoundWave).size()
		_waves.erase(oldest)


func _info(member: Info) -> PackedInt32Array:
	return (_read.call(INFO, member) as PackedByteArray).to_int32_array()


## Archive name to members, empty for bytes that are no SDAT.
static func split(sdat: PackedByteArray) -> Dictionary:
	if sdat.size() < 0x30 or sdat.slice(0, 4).get_string_from_ascii() != "SDAT":
		return {}
	var cut := Splitter.new(sdat)
	var sequences: PackedInt32Array = cut.sequences()
	var banks: PackedInt32Array = cut.banks()
	var archives: PackedInt32Array = cut.wave_archives()
	var info: Array[PackedByteArray] = [
		sequences.to_byte_array(), banks.to_byte_array(), archives.to_byte_array(), cut.players().to_byte_array(), cut.names().to_utf8_buffer(),
	]
	var out: Dictionary = {INFO: info, SEQUENCE: cut.members[SEQUENCE], BANK: cut.members[BANK], WAVE: cut.members[WAVE]}
	var recordings: Array[PackedByteArray] = cut.recordings()
	if not recordings.is_empty():
		out[RECORDING] = recordings
	return out


class Splitter extends RefCounted:
	var members: Dictionary = {}
	var _bytes: PackedByteArray
	var _placed: Dictionary = {} ## File number to member, for records that share a file.
	var _symbols: int
	var _records: int
	var _files: int

	func _init(sdat: PackedByteArray) -> void:
		_bytes = sdat
		_symbols = sdat.decode_u32(0x10)
		_records = sdat.decode_u32(0x18)
		_files = sdat.decode_u32(0x20) + 0xC
		for archive: StringName in [SEQUENCE, BANK, WAVE]:
			var none: Array[PackedByteArray] = []
			members[archive] = none

	func sequences() -> PackedInt32Array:
		var out := PackedInt32Array()
		for at: int in _list(_records, RECORD_KINDS[Info.SEQUENCES]):
			if at == 0:
				out.append_array([NONE, NONE, 0, 0, 0, 0])
				continue
			var member: int = _place(SEQUENCE, _bytes.decode_u32(at))
			out.append_array([member, _bytes.decode_u16(at + 4), _bytes[at + 6], _bytes[at + 7], _bytes[at + 8], _bytes[at + 9]])
		return out

	func banks() -> PackedInt32Array:
		var out := PackedInt32Array()
		for at: int in _list(_records, RECORD_KINDS[Info.BANKS]):
			out.append(NONE if at == 0 else _place(BANK, _bytes.decode_u32(at)))
			for slot: int in NdsSoundBank.WAVE_ARCHIVES:
				out.append(NONE if at == 0 else _bytes.decode_s16(at + 4 + slot * 2))
		return out

	func wave_archives() -> PackedInt32Array:
		var out := PackedInt32Array()
		var cut: Dictionary = {}
		for at: int in _list(_records, RECORD_KINDS[Info.WAVES]):
			var file: int = _bytes.decode_u32(at) & 0xFFFFFF if at != 0 else NONE
			if not cut.has(file):
				cut[file] = _waves(file) if file != NONE else [0, 0]
			out.append_array(cut[file])
		return out

	func players() -> PackedInt32Array:
		var out := PackedInt32Array()
		for at: int in _list(_records, RECORD_KINDS[Info.PLAYERS]):
			out.append_array([_bytes[at] if at != 0 else 0, _bytes.decode_u16(at + 2) if at != 0 else 0])
		return out

	func recordings() -> Array[PackedByteArray]:
		var out: Array[PackedByteArray] = []
		for at: int in _list(_records, RECORDING_KIND):
			out.append(_file(_bytes.decode_u32(at) & 0xFFFFFF) if at != 0 else PackedByteArray())
		return out

	func names() -> String:
		var out := PackedStringArray()
		if _symbols != 0:
			for at: int in _list(_symbols, RECORD_KINDS[Info.SEQUENCES]):
				var end: int = _bytes.find(0, at) if at > 0 and at < _bytes.size() else -1
				out.append(_bytes.slice(at, end).get_string_from_ascii() if end >= at else "")
		return "\n".join(out)

	func _list(block: int, kind: int) -> PackedInt32Array: ## Where each record of a kind lies, 0 for a hole.
		var list: int = block + _bytes.decode_u32(block + 8 + kind * 4)
		var out: PackedInt32Array = _bytes.slice(list + 4, list + 4 + _bytes.decode_u32(list) * 4).to_int32_array()
		for index: int in out.size():
			if out[index] != 0:
				out[index] += block
		return out

	func _file(number: int) -> PackedByteArray:
		var start: int = _bytes.decode_u32(_files + number * 16)
		return _bytes.slice(start, start + _bytes.decode_u32(_files + number * 16 + 4))

	func _place(archive: StringName, number: int) -> int:
		if not _placed.has(number):
			var file: PackedByteArray = _file(number)
			_placed[number] = members[archive].size()
			members[archive].append(file.slice(file.decode_u32(COMMANDS_AT)) if archive == SEQUENCE else file)
		return _placed[number]

	func _waves(number: int) -> Array[int]: ## An SWAR's waves, one member each.
		var file: PackedByteArray = _file(number)
		var held: Array[PackedByteArray] = members[WAVE]
		var first: int = held.size()
		var count: int = file.decode_u32(0x38)
		for index: int in count:
			var at: int = file.decode_u32(0x3C + index * 4)
			held.append(file.slice(at, at + NdsSoundWave.HEADER + NdsSoundWave.stored_size(file, at)))
		return [first, count]
