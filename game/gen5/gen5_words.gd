class_name Gen5Words
extends RefCounted
## The words of Unova's phrases (`easy_chat_word.c`): lines of thirteen banks, numbered across them.

const BANKS: Dictionary[StringName, Array] = {
	Gen5Layout.FIRST: [284, 286, 287, 285, 149, 150, 151, 152, 153, 154, 155, 148, 156],
	Gen5Layout.SECOND: [486, 488, 489, 487, 162, 163, 164, 165, 166, 167, 168, 161, 169],
}


static func word(data: GameData, number: int) -> String:
	return Gen4Words.of_banks(data, BANKS[Gen5Layout.family(data.id)], number)
