extends RefCounted

## A Nintendo DS sound archive (SDAT) with a few sequences, two waves and any instruments.

const TIMER: int = 1190 ## Plays a wave 32 samples long at 440 Hz.
const SINE: int = 0 ## Waves of the one archive of them, which goes by as many numbers as there are banks.
const SHORT: int = 1
const TEMPO: Array[int] = [0xE1, 240, 0] ## A tick of the sequence each step of the driver.
const END: int = 0xFF
const INSTRUMENT: Dictionary = {"kind": 1, "wave": SINE, "slot": 0, "root": 60, "envelope": [127, 127, 127, 127], "pan": 64}


## [param sequences] hold `name`, `code` and what else [method _sequence_row] reads, an empty
## one is a hole; [param banks] lists of instruments, each a Dictionary over [constant INSTRUMENT],
## a [method drums] or a [method keys].
static func sdat(sequences: Array[Dictionary], banks: Array = [[{}]], players: Array = []) -> PackedByteArray:
	var files: Array[PackedByteArray] = []
	var names: Array[PackedByteArray] = []
	var rows: Array[PackedByteArray] = []
	for sequence: Dictionary in sequences:
		names.append((sequence["name"] as String).to_ascii_buffer() + PackedByteArray([0]) if not sequence.is_empty() else PackedByteArray())
		rows.append(_sequence_row(sequence, files.size()) if not sequence.is_empty() else PackedByteArray())
		if not sequence.is_empty():
			files.append(_padded(0x18) + _long(0x1C) + PackedByteArray(sequence["code"]))
	var bank_rows: Array[PackedByteArray] = []
	for bank: Array in banks:
		bank_rows.append(_long(files.size()) + PackedByteArray([0, 0, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF]))
		files.append(_bank(bank))
	var wave_rows: Array[PackedByteArray] = []
	for bank: Array in banks:
		wave_rows.append(_long(files.size()))
	files.append(_listed(0x38, [sine(), wave(0, false, 0, PackedByteArray([64, 64, 64, 64, 64, 64, 64, 64]))], true))
	var player_rows: Array[PackedByteArray] = []
	for player: Array in players:
		player_rows.append(PackedByteArray([player[0], 0, player[1] & 0xFF, player[1] >> 8, 0, 0, 0, 0]))
	var symbols: PackedByteArray = _block([names, [], [], [], []])
	var info: PackedByteArray = _block([rows, [], bank_rows, wave_rows, player_rows])
	return _assembled(symbols, info, files)


static func wave(format: int, loops: bool, start: int, samples: PackedByteArray) -> PackedByteArray: ## An SWAV, [param start] in words.
	var out := PackedByteArray([format, int(loops), 0, 0, TIMER & 0xFF, TIMER >> 8, start, 0])
	return out + _long(samples.size() / 4 - start) + samples


static func sine() -> PackedByteArray: ## A turn of it, sixteen bits, for ever.
	var samples := PackedByteArray()
	samples.resize(64)
	for index: int in 32:
		samples.encode_s16(index * 2, roundi(20000.0 * sin(TAU * index / 32.0)))
	return wave(1, true, 0, samples)


static func drums(first: int, instruments: Array) -> Dictionary:
	return {"drums": PackedByteArray([first, first + instruments.size() - 1]), "of": instruments}


static func keys(ends: Array, instruments: Array) -> Dictionary:
	return {"keys": PackedByteArray(ends + [0, 0, 0, 0, 0, 0, 0, 0]).slice(0, 8), "of": instruments}


static func _sequence_row(sequence: Dictionary, file: int) -> PackedByteArray:
	return _long(file) + PackedByteArray([
		sequence.get("bank", 0), 0, sequence.get("volume", 127), sequence.get("channel_priority", 64),
		sequence.get("player_priority", 64), sequence.get("player", 0), 0, 0,
	])


static func _bank(instruments: Array) -> PackedByteArray:
	var records := PackedByteArray()
	var data := PackedByteArray()
	var start: int = 0x3C + instruments.size() * 4
	for held: Dictionary in instruments:
		var kind: int = 16 if held.has("drums") else 17 if held.has("keys") else held.get("kind", INSTRUMENT["kind"])
		records.append_array(_long(kind | (start + data.size()) << 8))
		if not held.has("of"):
			data.append_array(_instrument(held))
			continue
		data.append_array(held.get("drums", held.get("keys")))
		for inner: Dictionary in held["of"]:
			data.append_array(PackedByteArray([inner.get("kind", INSTRUMENT["kind"]), 0]) + _instrument(inner))
	return _padded(0x38) + _long(instruments.size()) + records + data


static func _instrument(held: Dictionary) -> PackedByteArray:
	var full: Dictionary = held.merged(INSTRUMENT)
	return PackedByteArray([full["wave"], 0, full["slot"], 0, full["root"]] + (full["envelope"] as Array) + [full["pan"]])


static func _long(value: int) -> PackedByteArray:
	return PackedByteArray([value & 0xFF, value >> 8 & 0xFF, value >> 16 & 0xFF, value >> 24 & 0xFF])


static func _padded(size: int) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(size)
	return out


## A count, where each member lies, then the members; an empty one is a hole.
static func _listed(at: int, members: Array, from_file: bool = false) -> PackedByteArray:
	var list: PackedByteArray = _long(members.size())
	var data := PackedByteArray()
	for member: PackedByteArray in members:
		list.append_array(_long(at + 4 + members.size() * 4 + data.size() if not member.is_empty() else 0))
		data.append_array(member)
	return (_padded(at) if from_file else PackedByteArray()) + list + data


static func _block(lists: Array) -> PackedByteArray: ## SYMB's and INFO's shape: eight lists of records.
	var head: PackedByteArray = _padded(8)
	var body := PackedByteArray()
	for index: int in 8:
		head.append_array(_long(0x28 + body.size()))
		if index < lists.size():
			body.append_array(_listed(0x28 + body.size(), lists[index]))
		else:
			body.append_array(_long(0))
	return head + body


static func _assembled(symbols: PackedByteArray, info: PackedByteArray, files: Array[PackedByteArray]) -> PackedByteArray:
	var records: int = 0x40 + symbols.size()
	var table: int = records + info.size()
	var data: int = table + 12 + files.size() * 16
	var rows := PackedByteArray()
	var held := PackedByteArray()
	for file: PackedByteArray in files:
		rows.append_array(_long(data + held.size()) + _long(file.size()) + _padded(8))
		held.append_array(file)
	var head: PackedByteArray = "SDAT".to_ascii_buffer() + _padded(12) + _long(0x40) + _long(symbols.size()) + _long(records) + _long(info.size())
	head.append_array(_long(table) + _long(rows.size() + 12) + _long(data) + _long(held.size()) + _padded(16))
	return head + symbols + info + _padded(8) + _long(files.size()) + rows + held
