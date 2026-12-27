class_name Gen3SramBlock
extends RefCounted # One struct of a Generation 3 save beside a Dictionary: each method moves a field from the bytes to the row, or back when [member writing].

var bytes: PackedByteArray
var writing: bool
var data: GameData
var key: int = 0 # `encryptionKey`, which hides Emerald's and FireRed's money, coins, bag counts and statistics.


func _init(game: GameData, from: PackedByteArray, write: bool, encryption: int = 0) -> void:
	data = game
	bytes = from
	writing = write
	key = encryption


func number(row: Dictionary, name: String, at: int, size: int = 1, mask: int = 0) -> void:
	if writing:
		put(at, size, int(row.get(name, 0)) ^ mask)
	else:
		row[name] = peek(at, size) ^ (mask & (1 << size * 8) - 1)


func signed(row: Dictionary, name: String, at: int, size: int) -> void:
	number(row, name, at, size)
	if not writing:
		var top: int = 1 << size * 8 - 1
		row[name] = (int(row[name]) ^ top) - top


func bits(row: Dictionary, name: String, at: int, shift: int, width: int = 1, size: int = 4) -> void:
	var mask: int = (1 << width) - 1
	var word: int = peek(at, size)
	if writing:
		put(at, size, word & ~(mask << shift) | (int(row.get(name, 0)) & mask) << shift)
	else:
		row[name] = word >> shift & mask


func switch(row: Dictionary, name: String, at: int, shift: int = 0, size: int = 1) -> void: # [method bits] for a `bool`.
	bits(row, name, at, shift, 1, size)
	if not writing:
		row[name] = row[name] != 0


func numbers(row: Dictionary, name: String, at: int, count: int, size: int = 1) -> void:
	if writing:
		var values: Array = row.get(name, [])
		for index: int in mini(count, values.size()):
			put(at + index * size, size, int(values[index]))
	else:
		row[name] = range(count).map(func(index: int) -> int: return peek(at + index * size, size))


func text(row: Dictionary, name: String, at: int, length: int) -> void: # A name of up to [param length] letters; what follows its end is `$FF`.
	if writing:
		var codes: PackedByteArray = Gen3Text.encode(String(row.get(name, "")))
		for index: int in length:
			bytes[at + index] = codes[index] if index < codes.size() else Gen3Text.EOS
	else:
		row[name] = Gen3Text.decode_fixed(data.id, bytes, at, length)


func species(row: Dictionary, name: String, at: int, size: int = 2) -> void: # The cartridge's own number beside the National one.
	if writing:
		put(at, size, own_id(int(row.get(name, 0))))
	else:
		row[name] = data.gen3_species_number(peek(at, size))


func own_id(number: int) -> int: # Nobody where records name a mod's species.
	return data.gen3_species_id(number) if number < Gen2ContentOverlay.FIRST_GEN3_MOD_NUMBER else 0


func flags(row: Dictionary, at: int, first: int, count: int) -> void: # A set of numbers as one bit each, [param first] in the lowest.
	for index: int in count:
		var mask: int = 1 << (index & 7)
		if writing:
			bytes[at + (index >> 3)] = bytes[at + (index >> 3)] & ~mask | (mask if row.has(first + index) else 0)
		elif bytes[at + (index >> 3)] & mask != 0:
			row[first + index] = true


func peek(at: int, size: int) -> int:
	return bytes[at] if size == 1 else (bytes.decode_u16(at) if size == 2 else bytes.decode_u32(at))


func put(at: int, size: int, value: int) -> void:
	match size:
		1: bytes[at] = value & 0xFF
		2: bytes.encode_u16(at, value & 0xFFFF)
		_: bytes.encode_u32(at, value & 0xFFFFFFFF)
