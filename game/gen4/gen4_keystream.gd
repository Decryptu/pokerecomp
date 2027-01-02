class_name Gen4Keystream
extends RefCounted

## The cartridge scrambles its texts and its pictures of Pokémon and trainers: each 16-bit word is XORed with a key that every
## word moves on by the same rule. There are only 65,536 keys, all in one round, so a run of them is a slice of that round. The
## import undoes it once: scrambled bytes cannot be packed any shorter.

const ROUND: int = 1 << 16
const PICTURE_AT: int = 0x30
const PICTURE: int = Gen4Pics.PIXELS / 2
const TEXT_START: int = 0x91BD3
const TEXT_ROW: int = 0x2FD
const PICTURES: Dictionary = { ## By family and archive: the first member, how many further each next one is, and whether they are scrambled from the end.
	&"diamond": {&"pokegra": [0, 1, true], &"otherpoke": [0, 1, true], &"trfgra": [0, 2, true]},
	&"platinum": {&"pokegra": [0, 1, false], &"otherpoke": [0, 1, false], &"dp_pokegra": [0, 1, true], &"dp_otherpoke": [0, 1, true], &"trfgra": [4, 5, false]},
	&"heartgold": {&"pokegra": [0, 1, false], &"otherpoke": [0, 1, false], &"dp_pokegra": [0, 1, true], &"dp_otherpoke": [0, 1, true], &"trfgra": [4, 5, true]},
}

var _places := PackedInt32Array() ## Of each key in the round.
var _onward := PackedByteArray() ## The round twice, and the same from its end.
var _backward := PackedByteArray()


func _init(times: int, plus: int) -> void:
	_places.resize(ROUND)
	_onward.resize(ROUND * 2)
	_backward.resize(ROUND * 2)
	var key: int = 0
	for index: int in ROUND:
		_places[key] = index
		_onward.encode_u16(index * 2, key)
		_backward.encode_u16((ROUND - 1 - index) * 2, key)
		key = key * times + plus & ROUND - 1
	_onward.append_array(_onward)
	_backward.append_array(_backward)


static func undone(id: StringName, archive: StringName, members: Array[PackedByteArray]) -> Array[PackedByteArray]:
	if archive == &"msg":
		members.assign(members.map(of_texts().texts))
	var pictures: Array = PICTURES[Gen4Layout.family(id)].get(archive, [])
	if not pictures.is_empty():
		var stream: Gen4Keystream = of_pictures()
		for index: int in range(pictures[0], members.size(), pictures[1]):
			members[index] = stream.picture(members[index], pictures[2])
	return members


static var _pictures: Gen4Keystream
static var _texts: Gen4Keystream


static func of_pictures() -> Gen4Keystream: ## `PokemonSprite_DecryptPt`
	if _pictures == null:
		_pictures = Gen4Keystream.new(0x41C64E6D, 0x6073)
	return _pictures


static func of_texts() -> Gen4Keystream: ## `MessageLoader_DecodeString`
	if _texts == null:
		_texts = Gen4Keystream.new(1, 0x493D)
	return _texts


func keys(first: int, words: int, backwards: bool = false) -> PackedByteArray: ## With [param backwards], [param first] is the last word's.
	var from: int = posmod(-_places[first] - words, ROUND) if backwards else _places[first]
	return (_backward if backwards else _onward).slice(from * 2, (from + words) * 2)


static func crossed(bytes: PackedByteArray, with: PackedByteArray) -> PackedByteArray:
	var long: int = bytes.size() + 7 & ~7
	var padded: PackedByteArray = bytes.duplicate()
	padded.resize(long)
	with.resize(long)
	var out: PackedInt64Array = padded.to_int64_array()
	var other: PackedInt64Array = with.to_int64_array()
	for index: int in out.size():
		out[index] ^= other[index]
	return out.to_byte_array().slice(0, bytes.size())


func picture(file: PackedByteArray, backwards: bool) -> PackedByteArray: ## Begun at its own first word or, as `DecryptDP`, at its last.
	if file.size() < PICTURE_AT + PICTURE or file.decode_u32(0) != 0x4E434752: # RGCN: the others are colours.
		return file
	var first: int = file.decode_u16(PICTURE_AT + (PICTURE - 2 if backwards else 0))
	return file.slice(0, PICTURE_AT) + crossed(file.slice(PICTURE_AT, PICTURE_AT + PICTURE), keys(first, PICTURE / 2, backwards)) + file.slice(PICTURE_AT + PICTURE)


func texts(bank: PackedByteArray) -> PackedByteArray: ## Its rows, each with a key of its own, then the words of each, which follow one another.
	if bank.size() < 4:
		return bank
	var count: int = bank.decode_u16(0)
	var out: PackedByteArray = bank.duplicate()
	for index: int in count:
		var key: int = bank.decode_u16(2) * TEXT_ROW * (index + 1) & ROUND - 1
		key |= key << 16
		var at: int = 4 + index * 8
		out.encode_u32(at, bank.decode_u32(at) ^ key)
		out.encode_u32(at + 4, bank.decode_u32(at + 4) ^ key)
	var stream := PackedByteArray()
	stream.resize(out.decode_u32(4) if count > 0 else 0)
	stream.fill(0)
	for index: int in count:
		stream.append_array(keys((index + 1) * TEXT_START & ROUND - 1, out.decode_u32(8 + index * 8)))
	return crossed(out, stream)
