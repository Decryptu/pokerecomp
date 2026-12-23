class_name Gen3EasyChatAssets
extends RefCounted # Easy chat's words and the lists that order them, by [Gen3Assets].

const TABLE: Dictionary = {}
const GROUPS: Array[int] = [0x3DE0FC, 0x3DE158, 0x3ECF44, 0x3ECD80, 0x59D004] # `gEasyChatGroups`; Ruby's `gEasyChatGroupWords`, whose sizes and orders are tables of their own.
const RUBY_SIZES: Array[int] = [0x3DF016, 0x3DF072]
const RUBY_ORDERS: Array[int] = [0x3DFE30, 0x3DFE8C]
const NAMES: Array[int] = [0x3DFE88, 0x3DFEE4, 0x3EE008, 0x3EDE44, 0x59E5D4]
const LETTERS: Array[int] = [0x3DEFDE, 0x3DF03A, 0x3EDF30, 0x3EDD6C, 0x59E46C] # `gEasyChatWordsByLetterPointers`; Ruby's `gEasyChatWordsByLetter`, places in the list below.
const RUBY_LETTER_WORDS: Array[int] = [0x3DE154, 0x3DE1B0]
const GROUP_COUNT: int = 22
const LETTER_COUNT: int = 27
const VALUE_GROUPS: Array[int] = [0, 18, 19, 21] # Species and moves, by number.
const WORD_LIMIT: int = 0x40
const ALTERNATIVES: int = 0xFFFF # Before the count of words of which a letter's list shows the first the player may use.
const RUBY_ALTERNATIVES: int = 0xFEFF


static func extra(rom: RomFile, game: int, put: Callable) -> String:
	var names := PackedByteArray()
	for group: int in GROUP_COUNT:
		var failed: String = _ruby_group(rom, game, group, put) if game < RUBY_SIZES.size() else _group(rom, game, group, put)
		if not failed.is_empty():
			return failed
		names.append_array(_text(rom, _pointer(rom, NAMES[game] + group * 4)))
	put.call("names", names, NAMES[game])
	for letter: int in LETTER_COUNT:
		if game < RUBY_SIZES.size():
			put.call("letter_%d" % letter, _ruby_letter(rom, game, letter), LETTERS[game])
		else:
			var row: int = LETTERS[game] + letter * 8
			put.call("letter_%d" % letter, rom.slice(_pointer(rom, row), rom.u32le(row + 4) * 2), row)
	return ""


static func _group(rom: RomFile, game: int, group: int, put: Callable) -> String: # Pointer, words, words in use; a word is its text, the number of the word shown in its place and whether it is in use.
	var row: int = GROUPS[game] + group * 8
	var at: int = _pointer(rom, row)
	var count: int = rom.u16le(row + 4)
	if at < 0 or count == 0:
		return "Easy chat group %d is not at 0x%X." % [group, row]
	if group in VALUE_GROUPS:
		put.call("order_%d" % group, rom.slice(at, count * 2), at)
		return ""
	var texts := PackedByteArray()
	var order := PackedByteArray()
	var used := PackedByteArray()
	for word: int in count:
		texts.append_array(_text(rom, _pointer(rom, at + word * 12)))
		order.append_array(rom.slice(at + word * 12 + 4, 2))
		used.append(rom.u16le(at + word * 12 + 8))
	put.call("words_%d" % group, texts, at)
	put.call("order_%d" % group, order, at)
	put.call("used_%d" % group, used, at)
	return ""


static func _ruby_group(rom: RomFile, game: int, group: int, put: Callable) -> String:
	var at: int = _pointer(rom, GROUPS[game] + group * 4)
	var order: int = _pointer(rom, RUBY_ORDERS[game] + group * 4)
	var count: int = rom.bytes()[RUBY_SIZES[game] + group]
	if at < 0 or order < 0 or count == 0:
		return "Easy chat group %d is not at 0x%X." % [group, GROUPS[game]]
	put.call("order_%d" % group, rom.slice(order, count * 2), order)
	if group in VALUE_GROUPS:
		return ""
	var texts := PackedByteArray()
	for word: int in count:
		texts.append_array(_text(rom, at + texts.size()))
	put.call("words_%d" % group, texts, at)
	return ""


static func _ruby_letter(rom: RomFile, game: int, letter: int) -> PackedByteArray:
	var out := PackedByteArray()
	for at: int in range(rom.u16le(LETTERS[game] + letter * 2), rom.u16le(LETTERS[game] + letter * 2 + 2)):
		var word: int = rom.u16le(RUBY_LETTER_WORDS[game] + at * 2)
		for value: int in ([ALTERNATIVES, word & 0xFF] if word > RUBY_ALTERNATIVES else [word]):
			out.append_array([value & 0xFF, value >> 8])
	return out


static func _pointer(rom: RomFile, at: int) -> int:
	return Gen3Layout.rom_offset(rom.u32le(at))


static func _text(rom: RomFile, at: int) -> PackedByteArray:
	return rom.slice(at, maxi(Gen3Text.span(rom.id, rom.bytes(), at, WORD_LIMIT), 0))
