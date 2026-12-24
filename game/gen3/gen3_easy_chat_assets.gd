class_name Gen3EasyChatAssets
extends RefCounted # Easy chat's words and the lists that order them, by [Gen3Assets].

const LZ: int = 0 # [constant Gen3Assets.LZ].
const TABLE: Dictionary = {
	"window_tiles": [LZ, 0, 0, 0xE99DAC, 0xE99E2C, 0xDCBDD0],
	"window_map": [LZ, 0, 0, 0xE99E74, 0xE99EF4, 0xDCBF10],
	"window_palette": [0x20, 0, 0, 0xE99D8C, 0xE99E0C, 0xDCBDB0],
	"frame_tiles": [LZ, 0xE8EE18, 0xE8EE18, 0x43F81C, 0x43F658, 0x597B54],
	"frame_palette": [[0x40, 0x40, 0x20, 0x20, 0x20], 0xE8F178, 0xE8F178, 0x43F7DC, 0x43F618, 0x597B14],
	"list_palette": [0x20, 0, 0, 0x43F7FC, 0x43F638, 0x597B34],
	"title_palette": [8, 0, 0, 0x43F8E4, 0x43F720, 0x597C1C],
	"text_palette": [[0x20, 0x20, 0xA, 0xA, 0xC], 0x3DBE18, 0x3DBE74, 0x43F8EC, 0x43F728, 0x597C24],
	"list_text_palette": [0x20, 0x3DBE5C, 0x3DBEB8, 0, 0, 0],
	"cursor_tiles": [0x20, 0x3DBBB0, 0x3DBC0C, 0x43F468, 0x43F2A4, 0x5977A0],
	"cursor_palette": [0x20, 0x3DB81C, 0x3DB878, 0x43F428, 0x43F264, 0x597780],
	"arrow_tiles": [0x100, 0x3DB85C, 0x3DB8B8, 0x43F488, 0x43F2C4, 0x5977C0],
	"button_tiles": [0x100, 0x3DB95C, 0x3DB9B8, 0x43F588, 0x43F3C4, 0x5978C0],
	"side_tiles": [LZ, 0, 0, 0xE99F44, 0xE99FC4, 0xDCB88C],
	"side_palette": [0x20, 0xE8F158, 0xE8F158, 0xE99F24, 0xE99FA4, 0xDCB86C],
	"mode_tiles": [LZ, 0xE8EA98, 0xE8EA98, 0xE9A168, 0xE9A1E8, 0xDCBAB0],
	"box_tiles": [LZ, 0, 0, 0xE9BD28, 0xE9BDA8, 0xDCB668],
	"box_tiles_plain": [0x700, 0xE9CF44, 0xE9CF44, 0, 0, 0],
	"box_palette": [0x20, 0x3DB83C, 0x3DB898, 0x43F448, 0x43F284, 0xDCB648],
	"paper_tiles": [0x40, 0xE9AB00, 0xE9AB00, 0, 0, 0],
	"paper_map": [LZ, 0xE9AB60, 0xE9AB60, 0, 0, 0],
	"paper_palette": [0x20, 0xE9AB40, 0xE9AB40, 0, 0, 0],
	"frame_map": [0x500, 0xE945D0, 0xE945D0, 0, 0, 0],
	"list_map": [LZ, 0xE953D0, 0xE953D0, 0, 0, 0],
	"phrase_map": [0x900, 0xE94AD0, 0xE94AD0, 0, 0, 0],
	"interview_tiles": [LZ, 0x3DBA7C, 0x3DBAD8, 0, 0, 0],
	"interview_palette": [0x20, 0x3DBA5C, 0x3DBAB8, 0, 0, 0],
	"phrase_profile": [8, 0x3DB808, 0x3DB864, 0x3EE060, 0x3EDE9C, 0x59E62C],
	"phrase_start": [0xC, 0x3DB810, 0x3DB86C, 0x3EE068, 0x3EDEA4, 0x59E634],
	"phrase_won": [0xC, 0, 0, 0, 0, 0x59E640],
	"phrase_lost": [0xC, 0, 0, 0, 0, 0x59E64C],
	"phrase_song": [0xC, 0x3E5398, 0x3E53F4, 0, 0, 0x59EFE4],
	"phrase_event": [8, 0x3DB694, 0x3DB6F0, 0x43F30C, 0x43F148, 0],
	"phrase_gift": [8, 0, 0, 0x43F314, 0x43F150, 0x597764],
	"phrase_sayings": [0x14, 0x3DB69C, 0x3DB6F8, 0, 0, 0x59776C],
}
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
