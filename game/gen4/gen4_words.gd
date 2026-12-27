class_name Gen4Words
extends RefCounted
## The words of the easy chat system and which of them a player has to choose from (`easy_chat_word_list.c`): the
## Pokémon seen, the moves once the game was cleared, and the greetings and the tough words that were taught.

enum Group { POKEMON, POKEMON_2, MOVES, MOVES_2, STATUS, TRAINER, PEOPLE, GREETINGS, LIFESTYLE, FEELINGS, TOUGH, UNION }

const NONE: int = 0xFFFF
const LETTERS: int = 27 ## The last one is for what begins with none.
const LETTERS_AT: int = 0x358
const GROUPS_AT: int = 0x6E4
const GROUP_ROW: int = 12 ## A function, where the words are, and how many.
const SAME: int = 0xFFFE ## Before a count and that many words written alike, of which one is listed.
const BANKS: Dictionary[StringName, Array] = { ## Whose lines, one after the other, are the words; those of the moves and abilities in capitals (`easy_chat_words.c`).
	&"diamond": [362, 589, 565, 553, 388, 389, 390, 391, 392, 393, 394], &"platinum": [412, 648, 624, 611, 439, 440, 441, 442, 443, 444, 445],
	&"heartgold": [237, 751, 735, 721, 285, 286, 287, 288, 289, 290, 291],
}
const GREETING_BANK: int = 6 ## Of [constant BANKS].
const TOUGH_BANK: int = 9
const TOUGH_WORDS: int = 32
const FOREIGN: int = 6 ## Greetings, each of a language, that have to be taught.
const LANGUAGES: Array[int] = [1, 2, 3, 4, 5, 7] ## Of the first greetings, in order.
const HELLO: int = 1 ## The one an English game begins with.

var groups: Array[PackedInt32Array] = []
var letters: Array[PackedInt32Array] = []
var _data: GameData
var _listed: Dictionary = {}


static func word(data: GameData, number: int) -> String: ## `EasyChatWord_ToString`
	return of_banks(data, BANKS[Gen4Layout.family(data.id)], number)


static func of_banks(data: GameData, banks: Array, number: int) -> String:
	for bank: int in banks if number != NONE else []:
		var lines: PackedStringArray = data.gen4_text(bank)
		if number < lines.size():
			return lines[number]
		number -= lines.size()
	return ""


static func first_of(data: GameData, bank: int) -> int: ## `EasyChatWord_FromBankAndEntry`, of its first entry.
	var out: int = 0
	for before: int in bank:
		out += data.gen4_text(BANKS[Gen4Layout.family(data.id)][before]).size()
	return out


static func of_group(data: GameData, group: Group) -> PackedInt32Array: ## Every word, known or not.
	var table: PackedByteArray = Gen4Tables.of(data.gen4_files(), &"easy_chat_words")
	var row: int = GROUPS_AT + group * GROUP_ROW
	var from: int = _offset(table, row + 4)
	return PackedInt32Array(range(table.decode_u32(row + 8)).map(func(index: int) -> int: return table.decode_u16(from + index * 2)))


static func alike(data: GameData, number: int) -> PackedInt32Array: ## The words written as this one is, itself among them (`GetDuplicateWordNum`).
	var shown: String = word(data, number)
	var out := PackedInt32Array()
	var first: int = 0
	for bank: int in BANKS[Gen4Layout.family(data.id)]:
		var lines: PackedStringArray = data.gen4_text(bank)
		for index: int in lines.size():
			if lines[index] == shown:
				out.append(first + index)
		first += lines.size()
	return out


static func _offset(table: PackedByteArray, at: int) -> int:
	return table.decode_u32(at) - table.decode_u32(LETTERS_AT + (LETTERS - 1) * 4)


func _init(data: GameData, state: Gen4State) -> void:
	_data = data
	var table: PackedByteArray = Gen4Tables.of(data.gen4_files(), &"easy_chat_words")
	for group: int in Group.size():
		var known := PackedInt32Array()
		for number: int in of_group(data, group):
			if _known(state, group, number):
				known.append(number)
				_listed[number] = true
		groups.append(known)
	for letter: int in LETTERS:
		letters.append(_letter(table, _offset(table, LETTERS_AT + letter * 4)))


func _known(state: Gen4State, group: Group, number: int) -> bool:
	match group:
		Group.POKEMON, Group.POKEMON_2:
			return state.dex_seen.has(number)
		Group.MOVES, Group.MOVES_2:
			return state.flag(Gen4FieldFlags.CLEARED)
		Group.TOUGH:
			return _taught(state, "tough_words", [], number - first_of(_data, TOUGH_BANK))
		Group.GREETINGS:
			var greeting: int = number - first_of(_data, GREETING_BANK)
			return greeting < 0 or greeting >= FOREIGN or _taught(state, "greetings", [HELLO], greeting)
	return true


static func teach_greeting(state: Gen4State, language: int) -> void: ## `EasyChatWords_UnlockGreeting`: whoever is met says it in their own [param language].
	var word: int = LANGUAGES.find(language)
	if word >= 0 and not _taught(state, "greetings", [HELLO], word):
		state.extra["greetings"] = (state.extra.get("greetings", [HELLO]) as Array) + [word]


static func _taught(state: Gen4State, kind: String, from_start: Array, word_of_kind: int) -> bool:
	return (state.extra.get(kind, from_start) as Array).any(func(taught: Variant) -> bool: return int(taught) == word_of_kind)


func _letter(table: PackedByteArray, at: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	while table.decode_u16(at) != NONE:
		var alike: int = 1
		if table.decode_u16(at) == SAME:
			alike = table.decode_u16(at + 2)
			at += 4
		for index: int in alike:
			if _listed.has(table.decode_u16(at + index * 2)):
				out.append(table.decode_u16(at + index * 2))
				break
		at += alike * 2
	return out
