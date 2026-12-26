class_name Gen4PageTest
extends Gen4BattleTest

const SEQUENCES: int = 16
const ENTRIES: int = 300 # Of any text bank.


class Desk: # Letters that are clear and six pixels wide.
	extends Cartridge

	func _init(name: StringName) -> void:
		id = name
		directory = "page of %s" % name # Fonts are kept by it.
		var font := PackedByteArray()
		font.resize(16 + 0x200 * 17)
		font.encode_u32(0, 16)
		font.encode_u32(4, 16 + 0x200 * 16)
		font.encode_u32(8, 0x200)
		font[14] = 1
		font[15] = 1
		for index: int in 0x200:
			font[16 + 0x200 * 16 + index] = 6
		members = {&"font": [font, font, font, font, font]}

	func gen4_text(bank: int) -> PackedStringArray:
		return PackedStringArray(range(ENTRIES).map(func(entry: int) -> String: return "%d:%d" % [bank, entry]))


var _pad := Gen4Pad.new()


func _map() -> PackedByteArray: # Of nothing, 64 tiles by 32.
	var out := PackedByteArray()
	out.resize(0x24 + 64 * 32 * 2)
	out.encode_u16(0x18, 512)
	out.encode_u16(0x1A, 256)
	out.encode_u32(0x20, 64 * 32 * 2)
	return out


func _cell() -> PackedByteArray: # One, of one clear tile.
	var out := PackedByteArray()
	out.resize(0x40)
	out.encode_u16(0x18, 1)
	out.encode_u32(0x1C, 0x18)
	out.encode_u16(0x30, 1)
	return out


func _moves() -> PackedByteArray: # Every sequence shows it for a moment.
	var out := PackedByteArray()
	out.resize(0x30 + SEQUENCES * 16 + 16)
	for word: Array in [[0x18, SEQUENCES], [0x1C, 0x18], [0x20, 0x18 + SEQUENCES * 16], [0x24, 0x20 + SEQUENCES * 16], [0x34 + SEQUENCES * 16, 1]]:
		out.encode_u32(word[0], word[1])
	for index: int in SEQUENCES:
		out.encode_u16(0x30 + index * 16, 1)
		out.encode_u32(0x38 + index * 16, 1)
	return out


func _wait(page: Gen4Page, steps: int = 40) -> void:
	for index: int in steps:
		page.advance(_pad.step([] as Array[int]))


func _press(page: Gen4Page, buttons: Array, after: int = 40) -> void:
	for button: int in buttons:
		page.advance(_pad.step([button] as Array[int], [button] as Array[int]))
		_wait(page, after)


func _tap(page: Gen4Page, at: Vector2i, after: int = 40) -> void:
	page.advance(_pad.step([] as Array[int], [] as Array[int], at))
	_wait(page, after)
