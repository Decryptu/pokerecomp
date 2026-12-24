class_name Gen3EasyChatPhrases
extends RefCounted # What `ShowEasyChatScreen` opens for each `VAR_0x8004`, and what it leaves for the script to read.

const Kind := Gen3EasyChatScreen.Kind
const Person := Gen3EasyChatScreen.Person
const KEPT: Dictionary = {Kind.PROFILE: "profile", Kind.START: "start", Kind.WON: "won", Kind.LOST: "lost", Kind.SONG: "song"} # The phrases a save keeps, by their name in [member Gen3EventData.easy_chat].
const KANTO: Array[int] = [Kind.PROFILE, Kind.START, Kind.WON, Kind.LOST, Gen3EasyChatScreen.KANTO_QUESTIONS]
const PEOPLE: Dictionary = {Kind.FAN_CLUB: Person.REPORTER_FEMALE, Kind.SHOW: Person.REPORTER_MALE, Kind.GABBY: Person.REPORTER_FEMALE, Kind.CONTEST: Person.REPORTER_MALE,
	Kind.TOWER: Person.REPORTER_FEMALE, Kind.FAN: Person.BOY}
const VAR_PERSON: int = 0x8006
const PLACED: Array[int] = [Kind.FAN_CLUB, Kind.CONTEST] # Whose answers go one by one to the word `VAR_0x8006` asks for.
const USED_FLAG: Dictionary = {&"ruby": 0x805, &"firered": 0x82D, &"emerald": 0x865} # `FLAG_SYS_CHAT_USED`, FireRed's `FLAG_SYS_SET_TRAINER_CARD_PROFILE`.
const LINE_MOST: int = 18 # Of the words a battle starts with, three to a line; Ruby never measures them.
const MYSTERY_GIFT: int = 2

var data: GameData
var events: Gen3EventData
var chat: Gen3EasyChat
var lady: Gen3LilycoveLady # Who keeps the quiz.


func _init(game_data: GameData, event_data: Gen3EventData, quiz_lady: Gen3LilycoveLady = null) -> void:
	lady = quiz_lady
	data = game_data
	events = event_data
	chat = Gen3EasyChat.new(data, events)


func opens(kind: int) -> bool: # Not what each game's own special passes over.
	if chat.engine == &"firered":
		return kind in KANTO
	return Gen3EasyChatScreen.KINDS.has(kind) and (chat.engine == &"emerald" or kind <= Kind.SAYING)


func phrase(kind: int) -> Array: # Where the player starts from.
	if kind == Kind.TREND:
		return Gen3DewfordTrend.new(data, events).words()
	if kind in PLACED or kind == Kind.INTERVIEW or kind == Kind.TOWER:
		return Gen3Television.new(data, events).words().slice(_place(kind), _place(kind) + Gen3EasyChatScreen.word_count(kind))
	if kind == Kind.APPRENTICE: # Who says what the last one did, until told otherwise.
		return Gen3Apprentice.saved(events)[0].get("speech", [])
	return saved(KEPT[kind]) if KEPT.has(kind) else []


func _place(kind: int) -> int:
	return events.var_get(VAR_PERSON) if kind in PLACED else 0


func _tell_television(kind: int, words: Array) -> void: # The show being made, or Gabby and Ty's tape.
	var tv := Gen3Television.new(data, events)
	if kind == Kind.GABBY:
		tv.record({"quote": words[0]})
		return
	for at: int in words.size():
		if _place(kind) + at < tv.words().size():
			tv.words()[_place(kind) + at] = words[at]


func saved(name: String) -> Array: # The words a new game has until the player writes their own.
	return events.easy_chat.get(name, chat.default_phrase(name)).map(func(word: Variant) -> int: return int(word))


func options(kind: int) -> Dictionary:
	var person: int = events.var_get(VAR_PERSON) if kind == Kind.INTERVIEW else int(PEOPLE.get(kind, Person.NONE))
	var out: Dictionary = {"kind": kind, "words": phrase(kind), "person": person, "gender": events.gender}
	return out.merged({"quiz": lady.lady(), "author": lady.author_name()}) if Gen3EasyChatScreen.QUIZ_PARTS.has(kind) else out


func keep(kind: int, answer: Dictionary, strings: Array[String]) -> void: # `SetSpecialEasyChatResult` and `DidPhraseChange`.
	if Gen3EasyChatScreen.QUIZ_PARTS.has(kind): # The page keeps those itself.
		events.var_set(Gen3ScriptServices.VAR_RESULT, int(not answer.is_empty()))
		return
	var before: Array = phrase(kind)
	var after: Array = answer.get("words", before)
	var count: int = Gen3EasyChatScreen.word_count(kind)
	if before.is_empty():
		before = Gen3EasyChatScreen.blank(maxi(count, after.size()))
	events.var_set(Gen3ScriptServices.VAR_RESULT, int(chat.differ(before, after)))
	if chat.engine == &"ruby" or kind == Kind.PROFILE and (chat.engine == &"firered" or not answer.is_empty()):
		events.flag_set(USED_FLAG[chat.engine])
	if chat.engine == &"firered":
		if kind == Kind.PROFILE or kind == Gen3EasyChatScreen.KANTO_QUESTIONS:
			events.var_set(Gen3ScriptHost.VAR_0X8004, int(after != chat.default_phrase("event" if kind == Kind.PROFILE else "gift")))
	elif not answer.is_empty():
		_answer(kind, after, strings)
	if kind == Kind.SONG and not answer.is_empty(): # Which the bard only keeps once it has been sung.
		events.mauville_man["lyrics"] = after
	elif KEPT.has(kind) and not answer.is_empty():
		events.easy_chat[KEPT[kind]] = after


func _answer(kind: int, words: Array, strings: Array[String]) -> void: # What Hoenn's scripts find in `VAR_0x8004`.
	var value: int = 0
	match kind:
		Kind.PROFILE:
			if chat.engine != &"ruby":
				return
			value = int(words == chat.default_phrase("event"))
		Kind.QUESTIONS: value = MYSTERY_GIFT if words == chat.default_phrase("gift") else 0
		Kind.TREND:
			strings[1] = chat.lines(words, 2, 1)[0]
			value = int(Gen3DewfordTrend.new(data, events).submit(words))
		Kind.SAYING:
			var sayings: Array = chat.default_phrase("sayings")
			for at: int in range(0, sayings.size(), words.size()):
				if sayings.slice(at, at + words.size()) == words:
					value = at / words.size() + 1
					break
			if chat.engine == &"ruby" and Gen3EasyChat.NO_WORD in words:
				events.var_set(Gen3ScriptServices.VAR_RESULT, 0)
		Kind.INTERVIEW, Kind.FAN_CLUB, Kind.GABBY, Kind.CONTEST, Kind.TOWER:
			_tell_television(kind, words)
			return
		Kind.APPRENTICE:
			Gen3Frontier.of(events)["apprentice"]["speech"] = words
			return
		_: return
	events.var_set(Gen3ScriptHost.VAR_0X8004, value)


func message(kind: int) -> String: # `ShowEasyChatProfile`.
	if not kind in [Kind.PROFILE, Kind.START, Kind.WON, Kind.LOST]:
		return ""
	var words: Array = saved(KEPT[kind])
	var columns: int = 2 if kind == Kind.PROFILE else 3
	if words.is_empty():
		return ""
	if kind == Kind.START and chat.engine != &"ruby" and Array(chat.lines(words, 3, 2)).any(func(line: String) -> bool: return line.length() > LINE_MOST):
		columns = 2
	return "\n".join(chat.lines(words, columns, words.size() / columns))
