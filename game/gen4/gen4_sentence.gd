class_name Gen4Sentence
extends RefCounted
## A line of one of the five lists of sentences with words of the player's choice in it (`easy_chat_sentence.c`).

enum Kind { PRE_BATTLE, WIN, LOSS, GENERAL, UNION }

const NONE: int = 0xFFFF
const SIZE: int = 8
const WORDS: int = 2
const LINES: int = 20 ## Of each list.
const BLANK: String = "{STRVAR_"
const BANKS: Dictionary[StringName, Array] = { ## By [enum Kind].
	&"diamond": [397, 399, 395, 396, 398], &"platinum": [448, 450, 446, 447, 449], &"heartgold": [294, 296, 292, 293, 295],
}

var kind: int = NONE
var line: int = 0
var words: Array[int] = [NONE, NONE]


static func create(list: int, entry: int, first: int = NONE, second: int = NONE) -> Gen4Sentence:
	var out := Gen4Sentence.new()
	out.kind = list
	out.line = entry
	out.words = [first, second]
	return out


static func read(bytes: PackedByteArray, at: int) -> Gen4Sentence:
	return Gen4Sentence.new().fill(bytes, at)


func fill(bytes: PackedByteArray, at: int) -> Gen4Sentence:
	kind = bytes.decode_u16(at)
	line = bytes.decode_u16(at + 2)
	words = [bytes.decode_u16(at + 4), bytes.decode_u16(at + 6)]
	return self


func write(bytes: PackedByteArray, at: int) -> void:
	bytes.encode_u16(at, kind)
	bytes.encode_u16(at + 2, line)
	bytes.encode_u16(at + 4, words[0])
	bytes.encode_u16(at + 6, words[1])


func copy() -> Gen4Sentence:
	return create(kind, line, words[0], words[1])


func same(other: Gen4Sentence) -> bool:
	return kind == other.kind and line == other.line and words == other.words


func empty() -> bool:
	return kind == NONE


func _banks(data: GameData) -> Array:
	return BANKS[Gen4Layout.family(data.id)]


func _word(data: GameData, number: int) -> String:
	return Gen4Words.word(data, number)


func template(data: GameData) -> String: ## With its blanks as the texts have them.
	var banks: Array = _banks(data)
	if kind < 0 or kind >= banks.size():
		return ""
	var lines: PackedStringArray = data.gen4_text(banks[kind])
	return lines[line] if line < lines.size() else ""


func blanks(data: GameData) -> int:
	return mini(template(data).count(BLANK), WORDS)


func complete(data: GameData) -> bool:
	return not words.slice(0, blanks(data)).has(NONE)


func text(data: GameData) -> String:
	var said: Dictionary = {}
	for index: int in WORDS:
		if words[index] == NONE:
			break
		said[index] = _word(data, words[index])
	return Gen4Text.filled(template(data), said)
