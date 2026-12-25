class_name Gen4Text
extends RefCounted

## pret's `charmap.txt` for the English games: 16-bit codes to a String and back. A control code
## is spelled in braces with its arguments, as `{STRVAR_1 3,0,0}` or `{COLOR 1}`.

const EOS: int = 0xFFFF
const CONTROL: int = 0xFFFE
const TRAINER_NAME: int = 0xF100 ## Nine-bit characters packed fifteen bits a word follow.
const PACKED_END: int = 0x1FF
const NEWLINE: int = 0xE000
const CLEAR: int = 0x25BC ## Waits for a button, then empties the window: `\r` in the String.
const SCROLL: int = 0x25BD ## Waits for a button, then scrolls one line: `\f`.
const KEY_START: int = 0x91BD3
const KEY_STEP: int = 0x493D
const ROW_KEY: int = 0x2FD
const BREAKS: Dictionary = {NEWLINE: "\n", CLEAR: "\r", SCROLL: "\f"}
const CONTROLS: Dictionary = {
	0x0200: "YESNO", 0x0201: "PAUSE", 0x0202: "WAIT", 0x0203: "CURSOR_X", 0x0204: "CURSOR_Y", 0x0205: "ALN_CENTER", 0x0206: "ALN_RIGHT",
	0x0207: "UNK_207", 0x0208: "UNK_208", 0x0602: "UNK_602", 0x0603: "UNK_603", 0xFF00: "COLOR", 0xFF01: "SIZE", 0xFF02: "UNK_FF02",
}
const TEMPLATE_GROUPS: Array[int] = [0x01, 0x03, 0x04, 0x06, 0x34] ## `STRVAR_x`, whose low byte says what kind of name it takes.
const CHARACTERS: Dictionary = { ## The first code of a run, and the run.
	0x0001: "　ぁあぃいぅうぇえぉおかがきぎくぐけげこごさざしじすずせぜそぞただちぢっつづてでとどなにぬねのはばぱひびぴふぶぷへべぺほぼぽまみむめもゃやゅゆょよらりるれろわをんァアィイゥウェエォ",
	0x005B: "オカガキギクグケゲコゴサザシジスズセゼソゾタダチヂッツヅテデトドナニヌネノハバパヒビピフブプヘベペホボポマミムメモャヤュユョヨラリルレロワヲン０１２３４５６７８９ＡＢＣＤＥＦＧＨＩ",
	0x00B5: "ＪＫＬＭＮＯＰＱＲＳＴＵＶＷＸＹＺａｂｃｄｅｆｇｈｉｊｋｌｍｎｏｐｑｒｓｔｕｖｗｘｙｚ",
	0x00E1: "！？、。⋯・／「」『』（）㊚㊛＋－⊗⊘＝ｚ：；．，♤♧♡♢☆◎",
	0x0101: "□△◇＠♫％☼☔☰❄☋♔♕☊⇗⇘☾¥♈♉♊♋♌♍♎♏←↑↓→‣＆0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuv",
	0x015B: "wxyzÀÁÂÃÄÅÆÇÈÉÊËÌÍÎÏÐÑÒÓÔÕÖ×ØÙÚÛÜÝÞßàáâãäåæçèéêëìíîïðñòóôõö÷øùúûüýþÿŒœŞşªº¹²³$¡¿!?,.…·/‘’“",
	0x01B5: "”„《》()♂♀+-*#=&~:;♠♣♥♦★◉●■▲◆@♪%☀☁☂☃☺♚♛☹↗↘☽ ⁴₧₦ ",
	0x01E8: "°_＿",
}

static var _shown: Dictionary = {} ## Code to character, then the other way round.
static var _codes: Dictionary = {}


static func _read_characters() -> void:
	for first: int in CHARACTERS:
		var run: String = CHARACTERS[first]
		for index: int in run.length():
			_shown[first + index] = run[index]
			if not _codes.has(run[index]) or first + index >= 0x120:
				_codes[run[index]] = first + index
	for code: int in BREAKS:
		_shown[code] = BREAKS[code]
		_codes[BREAKS[code]] = code


static func character(code: int) -> String:
	if _shown.is_empty():
		_read_characters()
	return _shown.get(code, "?")


static func code(shown: String) -> int: ## -1 for a character the games have no glyph for.
	if _codes.is_empty():
		_read_characters()
	return _codes.get({"'": "’", "\"": "”"}.get(shown, shown), -1)


## Little-endian codes up to the first end marker.
static func decode(bytes: PackedByteArray) -> String:
	var out: String = ""
	var at: int = 0
	var end: int = bytes.size() - 1
	while at < end:
		var word: int = bytes.decode_u16(at)
		at += 2
		if word == EOS:
			break
		if word == TRAINER_NAME:
			return out + _unpacked_name(bytes, at)
		if word != CONTROL:
			out += character(word)
			continue
		if at + 4 > bytes.size():
			break
		var count: int = bytes.decode_u16(at + 2)
		var values: PackedStringArray = []
		for index: int in count:
			if at + 6 + index * 2 <= bytes.size():
				values.append(str(bytes.decode_u16(at + 4 + index * 2)))
		out += _control(bytes.decode_u16(at), values)
		at += 4 + count * 2
	return out


static func _control(word: int, values: PackedStringArray) -> String:
	var name: String = CONTROLS.get(word, "")
	if name.is_empty() and word >> 8 in TEMPLATE_GROUPS:
		name = "STRVAR_%X" % (word >> 8)
		values.insert(0, str(word & 0xFF))
	elif name.is_empty():
		name = "CTRL_%04X" % word
	return "{%s}" % name if values.is_empty() else "{%s %s}" % [name, ",".join(values)]


static func _unpacked_name(bytes: PackedByteArray, at: int) -> String:
	var out: String = ""
	var bit: int = 0
	while at + 2 <= bytes.size():
		var word: int = bytes.decode_u16(at) >> bit & PACKED_END
		bit += 9
		if bit >= 15:
			at += 2
			bit -= 15
			if bit > 0 and at + 2 <= bytes.size():
				word |= bytes.decode_u16(at) << 9 - bit & PACKED_END
		if word == PACKED_END:
			break
		out += character(word)
	return out


## A String's codes, with the end marker. A brace run this file did not write is dropped.
static func encode(text: String) -> PackedByteArray:
	var words := PackedInt32Array()
	var at: int = 0
	while at < text.length():
		if text[at] == "{":
			var close: int = text.find("}", at)
			if close > 0:
				words.append_array(_control_words(text.substr(at + 1, close - at - 1)))
				at = close + 1
				continue
		var word: int = code(text[at])
		if word >= 0:
			words.append(word)
		at += 1
	words.append(EOS)
	var out := PackedByteArray()
	out.resize(words.size() * 2)
	for index: int in words.size():
		out.encode_u16(index * 2, words[index])
	return out


static func _control_words(token: String) -> PackedInt32Array:
	var parts: PackedStringArray = token.split(" ", false, 1)
	var values := PackedInt32Array()
	if parts.size() > 1:
		for value: String in parts[1].split(","):
			values.append(int(value))
	var word: int = -1
	if parts[0].begins_with("STRVAR_") and not values.is_empty():
		word = parts[0].trim_prefix("STRVAR_").hex_to_int() << 8 | values[0]
		values.remove_at(0)
	elif parts[0].begins_with("CTRL_"):
		word = parts[0].trim_prefix("CTRL_").hex_to_int()
	else:
		var known: Variant = CONTROLS.find_key(parts[0])
		word = -1 if known == null else int(known)
	return PackedInt32Array() if word < 0 else PackedInt32Array([CONTROL, word, values.size()]) + values


## A message bank's texts. Each row and each character is XORed with a key its number starts.
static func bank(data: PackedByteArray) -> PackedStringArray:
	var out: PackedStringArray = []
	if data.size() < 4:
		return out
	for index: int in data.decode_u16(0):
		out.append(message(data, index))
	return out


static func message(data: PackedByteArray, index: int) -> String:
	if data.size() < 4 or index < 0 or index >= data.decode_u16(0):
		return ""
	var row_key: int = data.decode_u16(2) * ROW_KEY * (index + 1) & 0xFFFF
	row_key |= row_key << 16
	var from: int = data.decode_u32(4 + index * 8) ^ row_key
	var length: int = data.decode_u32(8 + index * 8) ^ row_key
	var words: PackedByteArray = data.slice(from, from + length * 2)
	var key: int = (index + 1) * KEY_START & 0xFFFF
	for at: int in range(0, words.size() - 1, 2):
		words.encode_u16(at, words.decode_u16(at) ^ key)
		key = key + KEY_STEP & 0xFFFF
	return decode(words)


## `StringTemplate_Format`: each `{STRVAR_n kind,slot,...}` becomes the text in that slot.
static func filled(text: String, slots: Dictionary) -> String:
	var at: int = text.find("{STRVAR_")
	while at >= 0:
		var close: int = text.find("}", at)
		var values: PackedStringArray = text.substr(at, close - at).get_slice(" ", 1).split(",")
		var put: String = str(slots.get(int(values[1]) if values.size() > 1 else 0, ""))
		text = text.substr(0, at) + put + text.substr(close + 1)
		at = text.find("{STRVAR_", at + put.length())
	return text


## The text as a list or a launcher shows it, on one line and without control codes.
static func plain(text: String) -> String:
	var out: String = text.replace("\n", " ").replace("\r", " ").replace("\f", " ")
	while out.contains("{"):
		out = out.erase(out.find("{"), maxi(out.find("}") - out.find("{") + 1, 1))
	return out
