class_name Gen5Text
extends RefCounted

## A Generation 5 message file to Strings and back. Characters are Unicode, each message is
## encrypted by its number, and what Generation 4 also has is spelled as [Gen4Text] spells it,
## so one printer and [method Gen4Text.filled] serve both.

const EOS: int = 0xFFFF
const NEWLINE: int = 0xFFFE
const CONTROL: int = 0xF000
const PACKED: int = 0xF100 ## Nine-bit characters follow, packed with no gap between words.
const PACKED_END: int = 0x1FF
const KEY_STEP: int = 0x2983
const FIRST_KEY: int = 3 ## The key of message 0 is three steps in.
const SCROLL: int = 0xBE00 ## Waits for a button, then scrolls one line.
const CLEAR: int = 0xBE01 ## Waits for a button, then empties the window.
const TEMPLATE_GROUPS: Array[int] = [0x01, 0x02, 0x03, 0x05, 0x06] ## A word or number put in a slot.
const CONTROLS: Dictionary = {
	0xFF00: "COLOR", 0xBD00: "INKS", 0xBD01: "INKS_BACK", 0xBD02: "ALN_CENTER", 0xBD03: "ALN_RIGHT", 0xBD04: "CURSOR_BY", 0xBD05: "CURSOR_X",
	0xBE02: "PAUSE", 0xBE03: "DELAY", 0xBE04: "DELAY_BACK", 0xBE05: "WAIT", 0xBE06: "EVENT", 0xBE07: "EVENT_BACK", 0xBE08: "EMPTY", 0xBE09: "SPEED",
}


static func bank(data: PackedByteArray) -> PackedStringArray:
	var out: PackedStringArray = []
	if data.size() < 16:
		return out
	for index: int in data.decode_u16(2):
		out.append(message(data, index))
	return out


static func message(data: PackedByteArray, index: int) -> String:
	if data.size() < 16 or index < 0 or index >= data.decode_u16(2):
		return ""
	var section: int = data.decode_u32(12)
	var row: int = section + 4 + index * 8
	return decode(words(data, section + data.decode_u32(row), data.decode_u16(row + 4), index))


## Codes of one message, decrypted: the key turns three bits left at each character.
static func words(data: PackedByteArray, from: int, count: int, index: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(count)
	var key: int = (index + FIRST_KEY) * KEY_STEP & 0xFFFF
	for at: int in count:
		out[at] = data.decode_u16(from + at * 2) ^ key
		key = (key << 3 | key >> 13) & 0xFFFF
	return out


static func decode(codes: PackedInt32Array) -> String:
	var out: String = ""
	var at: int = 0
	while at < codes.size():
		var word: int = codes[at]
		at += 1
		if word == EOS:
			break
		if word == PACKED:
			return out + _unpacked(codes, at)
		if word == NEWLINE:
			out += "\n"
		elif word != CONTROL:
			out += char(word)
		elif at + 1 < codes.size():
			var values: PackedStringArray = []
			for value: int in codes.slice(at + 2, at + 2 + codes[at + 1]):
				values.append(str(value))
			out += _control(codes[at], values)
			at += 2 + codes[at + 1]
	return out


static func _control(word: int, values: PackedStringArray) -> String:
	if word == CLEAR:
		return "\r"
	if word == SCROLL:
		return "\f"
	var name: String = CONTROLS.get(word, "")
	if name.is_empty() and word >> 8 in TEMPLATE_GROUPS:
		name = "STRVAR_%X" % (word >> 8)
		values.insert(0, str(word & 0xFF))
	elif name.is_empty():
		name = "CTRL_%04X" % word
	return "{%s}" % name if values.is_empty() else "{%s %s}" % [name, ",".join(values)]


static func _unpacked(codes: PackedInt32Array, at: int) -> String:
	var out: String = ""
	var held: int = 0
	var bits: int = 0
	while at < codes.size():
		held |= codes[at] << bits
		bits += 16
		at += 1
		while bits >= 9:
			if held & PACKED_END == PACKED_END:
				return out
			out += char(held & PACKED_END)
			held >>= 9
			bits -= 9
	return out


## A name as the games keep it in RAM and in a save: UTF-16, ended, filled to [param length] characters.
static func name_bytes(text: String, length: int) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(length * 2)
	out.fill(0xFF)
	for index: int in mini(text.length(), length - 1):
		out.encode_u16(index * 2, text.unicode_at(index))
	return out


static func name_from(bytes: PackedByteArray) -> String:
	var out: String = ""
	for at: int in range(0, bytes.size() - 1, 2):
		var word: int = bytes.decode_u16(at)
		if word == EOS or word == 0:
			break
		out += char(word)
	return out
