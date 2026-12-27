class_name Gen5Words
extends RefCounted
## The words of Unova's phrases (`easy_chat_word.c`): lines of thirteen banks, numbered across them.

const BANKS: Dictionary[StringName, Array] = {
	Gen5Layout.FIRST: [284, 286, 287, 285, 149, 150, 151, 152, 153, 154, 155, 148, 156],
	Gen5Layout.SECOND: [486, 488, 489, 487, 162, 163, 164, 165, 166, 167, 168, 161, 169],
}


static func word(data: GameData, number: int) -> String:
	var counts: PackedInt32Array = _counts(data)
	for bank: int in counts.size():
		if number < counts[bank]:
			return data.gen4_text(BANKS[Gen5Layout.family(data.id)][bank])[number]
		number -= counts[bank]
	return ""


static func number(data: GameData, bank: int, line: int) -> int:
	var out: int = line
	for count: int in _counts(data).slice(0, bank):
		out += count
	return out


## How many lines of each bank are words: those of the species go on with other names.
static func _counts(data: GameData) -> PackedInt32Array:
	var table: PackedByteArray = Gen5Tables.of(data.gen4_files(), &"word_counts")
	return PackedInt32Array(range(table.size() / 2).map(func(bank: int) -> int: return table.decode_u16(bank * 2)))
