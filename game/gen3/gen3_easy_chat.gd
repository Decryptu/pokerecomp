class_name Gen3EasyChat
extends RefCounted # Easy chat's words by number, `group << 9 | index`: their text, the ones a player may use and the phrases a save keeps.

const NO_WORD: int = Gen3Mailbox.NO_WORD
const GROUPS: int = 22
const LETTERS: int = 27 # "Others", then A to Z.
const INDEX_BITS: int = 9
const INDEX_MASK: int = 0x1FF
const SPECIES_GROUP: int = 0
const EVENTS_GROUP: int = 17
const MOVE_GROUPS: Array[int] = [18, 19]
const TRENDY_GROUP: int = 20
const NATIONAL_GROUP: int = 21
const TRENDY_FLAGS: Dictionary = {&"ruby": 0x806, &"emerald": 0x866} # FireRed never lists the hipster's words.
const TRENDY_WORDS: int = 33
const DEOXYS: int = 386 # The one word of the national group FireRed keeps back until its Pokémon was seen.

var data: GameData
var events: Gen3EventData
var engine: StringName
var _texts: Dictionary = {} # Group to its words.
var _names: PackedStringArray = []


func _init(game_data: GameData, event_data: Gen3EventData = null) -> void:
	data = game_data
	events = event_data
	engine = Gen3FieldInput.ENGINES[data.id]


static func number(group: int, index: int) -> int: # `EC_WORD`.
	return group << INDEX_BITS | index


func text(word: int) -> String: # `CopyEasyChatWord`.
	if word == NO_WORD:
		return ""
	if not known(word):
		return _strings(&"menu", "text_easy_chat_unknown")[0]
	var group: int = word >> INDEX_BITS
	var index: int = word & INDEX_MASK
	if group == SPECIES_GROUP or group == NATIONAL_GROUP:
		return data.species(data.gen3_species_number(index))["name"]
	return data.move(index)["name"] if group in MOVE_GROUPS else _words(group)[index]


func known(word: int) -> bool: # The opposite of `IsEasyChatWordInvalid`.
	var group: int = word >> INDEX_BITS
	if group >= GROUPS:
		return false
	return word & INDEX_MASK in _order(group) if _by_value(group) else word & INDEX_MASK < _words(group).size()


func lines(words: Array, columns: int, rows: int) -> PackedStringArray: # `ConvertEasyChatWordsToString`: every word but a line's last is followed by a space.
	var out: PackedStringArray = []
	for row: int in rows:
		var line: String = ""
		for column: int in columns:
			var at: int = row * columns + column
			if at < words.size() and int(words[at]) != NO_WORD:
				line += text(int(words[at])) + (" " if column < columns - 1 else "")
		out.append(line)
	return out


func group_name(group: int) -> String:
	if _names.is_empty():
		_names = _strings(&"easy_chat", "names")
	return _names[group]


func groups() -> Array[int]: # `SetUnlockedEasyChatGroups`. Ruby always lists the Pokémon seen, though there may be none.
	var out: Array[int] = []
	if engine == &"ruby" or not events.dex_seen.is_empty():
		out.append(SPECIES_GROUP)
	out.append_array(range(SPECIES_GROUP + 1, EVENTS_GROUP))
	for group: int in range(EVENTS_GROUP, GROUPS):
		if _open(group):
			out.append(group)
	return out


func _open(group: int) -> bool: # `IsEasyChatGroupUnlocked`.
	if group == TRENDY_GROUP:
		return TRENDY_FLAGS.has(engine) and events.flag_get(TRENDY_FLAGS[engine])
	if group == NATIONAL_GROUP:
		return events.flag_get(Gen3ScriptServices.NATIONAL_DEX[engine][0])
	return group < EVENTS_GROUP or events.flag_get(Gen3PartySpecials.GAME_CLEAR_FLAG[engine])


func allowed(word: int) -> bool: # `IsEasyChatIndexAndGroupUnlocked`, for a word of an open group.
	var group: int = word >> INDEX_BITS
	var index: int = word & INDEX_MASK
	if group == SPECIES_GROUP:
		return events.dex_seen.has(data.gen3_species_number(index))
	if group == TRENDY_GROUP and engine != &"firered":
		return index in trendy_words(events)
	if _by_value(group):
		var species: int = data.gen3_species_number(index) if group == NATIONAL_GROUP and engine == &"firered" else 0
		return species != DEOXYS or events.dex_seen.has(DEOXYS)
	var used: PackedByteArray = data.gen3_assets(&"easy_chat").bytes("used_%d" % group)
	return used.is_empty() or used[index] != 0


func offered(word: int) -> bool: # `IsEasyChatAnswerUnlocked`.
	return word >> INDEX_BITS in groups() and allowed(word)


func group_words(group: int) -> Array[int]: # In the order the page lists them.
	var out: Array[int] = []
	for index: int in _order(group):
		if allowed(number(group, index)):
			out.append(number(group, index))
	return out


func letter_words(letter: int) -> Array[int]: # `SetUnlockedWordsByAlphabet`: of the same word in several groups, the first the player may use.
	var out: Array[int] = []
	var opened: Array[int] = groups()
	var listed: PackedInt32Array = _halves("letter_%d" % letter)
	var at: int = 0
	while at < listed.size():
		var count: int = 1
		if listed[at] == NO_WORD:
			count = listed[at + 1]
			at += 2
		for word: int in listed.slice(at, at + count):
			if word >> INDEX_BITS in opened and allowed(word):
				out.append(word)
				break
		at += count
	return out


func random_word(group: int) -> int: # `GetRandomEasyChatWordFromGroup`, whether the player may use it or not.
	var at: int = events.random.next()
	return number(group, _order(group)[at % _order(group).size()] if _by_value(group) else at % _words(group).size())


func default_phrase(name: String) -> Array: # The words `phrase_*` of [Gen3EasyChatAssets] keeps, or none.
	return Array(_halves("phrase_" + name))


func differ(one: Array, other: Array) -> bool: # `DidPhraseChange`; Ruby compares how the words read.
	return one.map(text) != other.map(text) if engine == &"ruby" else one != other


static func trendy_words(from: Gen3EventData) -> Array: # The hipster's words he has taught, by index.
	return from.easy_chat.get("trendy", [])


static func _by_value(group: int) -> bool: # Species and moves, whose index is their own number.
	return group in Gen3EasyChatAssets.VALUE_GROUPS


func _order(group: int) -> PackedInt32Array:
	return _halves("order_%d" % group)


func _halves(name: String) -> PackedInt32Array:
	var bytes: PackedByteArray = data.gen3_assets(&"easy_chat").bytes(name)
	var out := PackedInt32Array()
	out.resize(bytes.size() / 2)
	for at: int in out.size():
		out[at] = bytes.decode_u16(at * 2)
	return out


func _words(group: int) -> PackedStringArray:
	if not _texts.has(group):
		_texts[group] = _strings(&"easy_chat", "words_%d" % group)
	return _texts[group]


func _strings(section: StringName, name: String) -> PackedStringArray: # Texts one after the other, each up to its EOS.
	var bytes: PackedByteArray = data.gen3_assets(section).bytes(name)
	var out: PackedStringArray = []
	var at: int = 0
	while at < bytes.size():
		var length: int = maxi(Gen3Text.span(data.id, bytes, at, bytes.size()), 1)
		out.append(Gen3Text.decode_fixed(data.id, bytes, at, length))
		at += length
	return out
