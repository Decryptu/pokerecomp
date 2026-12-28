class_name Gen5WordLists
extends RefCounted
## The words of Unova's phrases that a player has to choose from, by group and by how they begin (`easy_chat_input_data.c`).

enum Group { POKEMON, STATUS, MOVES, TRAINER, LINKING, GREETINGS, VOICES, PEOPLE, LIFE, FEELINGS, TIMES, NUMBERS }

const LETTERS: int = 27 ## The last one is for what begins with none.
const MARK: String = "!" ## Typed for it.
const LETTERS_AT: int = 0x43C ## Pointers of the table,
const GROUPS_AT: int = 0x634 ## whose rows are a function, where the words are and how many.
const GROUP_ROW: int = 12
const LEAST: int = 6 ## Where the first list is.
const END: int = 0xFFFF
const SAME: int = 0xFFFE ## Before a count and that many words written alike, of which one is listed.
const GREETINGS_BANK: int = 6 ## Of [constant Gen5Words.BANKS],
const PICTURES_BANK: int = 11
const FOREIGN: int = 7 ## The first greetings, each of a language that has to be met.
const CLEARED: int = 0x960

var groups: Array[PackedInt32Array] = []
var _data: GameData
var _listed: Dictionary[int, bool] = {}
var _letters: Array[PackedInt32Array] = []


func _init(data: GameData, state: Gen4State, with_pictures: bool) -> void:
	_data = data
	var table: PackedByteArray = Gen5Tables.of(data.gen4_files(), &"word_lists")
	var pointers: Array = range(LETTERS).map(func(letter: int) -> int: return table.decode_u32(LETTERS_AT + letter * 4))
	var base: int = pointers.min() - LEAST
	for group: int in Group.size():
		var known: Callable = _rule(state, group, with_pictures)
		var words := PackedInt32Array()
		for alike: PackedInt32Array in _read(table, table.decode_u32(GROUPS_AT + group * GROUP_ROW + 4) - base):
			if known.call(alike[-1]):
				words.append(alike[-1] if group != Group.NUMBERS else Gen5Sentence.PICTURE + words.size() + 1)
				for number: int in alike:
					_listed[number] = true
		groups.append(words)
	for pointer: int in pointers:
		_letters.append(PackedInt32Array(_read(table, pointer - base).map(func(alike: PackedInt32Array) -> int: return alike[-1])))


func _rule(state: Gen4State, group: Group, with_pictures: bool) -> Callable: ## Whether the player knows a word.
	match group:
		Group.POKEMON:
			return func(number: int) -> bool: return state.dex_seen.has(number)
		Group.MOVES:
			return func(_number: int) -> bool: return state.flag(CLEARED)
		Group.GREETINGS:
			var first: int = Gen5Words.number(_data, GREETINGS_BANK, 0)
			var met: Array = state.extra.get("greetings", [Gen4Words.HELLO])
			return func(number: int) -> bool: return number - first >= FOREIGN or met.any(func(word: Variant) -> bool: return int(word) == number - first)
		Group.NUMBERS:
			return func(_number: int) -> bool: return with_pictures
	return func(_number: int) -> bool: return true


static func _read(table: PackedByteArray, at: int) -> Array[PackedInt32Array]: ## Words, each with those written alike.
	var out: Array[PackedInt32Array] = []
	while table.decode_u16(at) != END:
		var alike := PackedInt32Array()
		var count: int = 1
		if table.decode_u16(at) == SAME:
			count = table.decode_u16(at + 2)
			at += 4
		for index: int in count:
			alike.append(table.decode_u16(at + index * 2))
		out.append(alike)
		at += count * 2
	return out


func found(typed: String) -> PackedInt32Array: ## Those that begin so, whatever stands between their letters.
	if typed.is_empty():
		return []
	var out := PackedInt32Array()
	var pictures: int = Gen5Words.number(_data, PICTURES_BANK, 0)
	for number: int in _letters[LETTERS - 1 if typed[0] == MARK else typed.unicode_at(0) - 65]:
		if _listed.has(number) and (number < pictures if typed[0] == MARK else _plain(Gen5Words.word(_data, number)).begins_with(typed)):
			out.append(number)
	return out


static func _plain(word: String) -> String:
	var out: String = ""
	for letter: String in word.to_upper().replace("É", "E"):
		if letter.to_upper() != letter.to_lower():
			out += letter
	return out
