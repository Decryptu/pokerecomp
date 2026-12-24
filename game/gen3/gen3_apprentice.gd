class_name Gen3Apprentice
extends Gen3Facility # apprentice.c: whoever stands in the Battle Tower's lobby for Emerald's player to teach, a question a day, and those who have left to fight there.

enum Question { SPEECH, ITEM, MOVE, FIRST } # `QUESTION_ID_*`.
enum Told { FIRST = 1, SPECIES, MOVE, ITEM, SPEECH } # And what the script calls them, `APPRENTICE_QUESTION_*`.
enum Ask { LEVEL, FIRST, SPECIES, MOVES, GIFT, YES_NO = 6 } # `APPRENTICE_ASK_*`.
enum Word { SPECIES, OTHER, SPECIES_AGAIN, MOVE, OTHER_MOVE, ITEM, NAME, SPEECH, LEVEL, FIRST } # `APPRENTICE_BUFF_*`.

const ROWS: Dictionary = {"CallApprenticeFunction": [&"_ask"]}
const FUNCTIONS: Array[StringName] = [&"_tell_met", &"_set_level", &"", &"_shuffle_species", &"_plan", &"_count_answer", &"", &"_offer", &"_speak", &"_replace", &"_agree",
	&"_tell_question", &"_tell_answers", &"_pick_species", &"_look_up", &"_forget", &"_buffer", &"_pick_move", &"_pick_first", &"_open_bag", &"_pick_item", &"_save", &"", &"_dress",
	&"_agree", &"_shift"] # `sApprenticeFunctions`, less the three no script calls.
const MESSAGES: Array = [[0, 4], [1, 4], [2, 4], [3, 4], [208, 2], [209, 2], [64, 2], [65, 2], [176, 2], [177, 2], [96, 5], [240, 2], [99, 5], [97, 5], [98, 5], [241, 2], [100, 5]] # By `APPRENTICE_MSG_*`: the first apprentice's among `apprentice_texts`, and how far on the next one's lies.
const CHALLENGES_AT: int = 272
const FIRST_NUMBER: int = 400 # `TRAINER_RECORD_MIXING_APPRENTICE`.
const KEPT: int = 4
const COUNT: int = 16
const ROW_BYTES: int = 88
const NAME_AT: int = 8 # The second of six, by language.
const OT_ID_AT: int = 48
const CLASS_AT: int = 50
const SPECIES_AT: int = 52
const LOST_AT: int = 74
const SPECIES: int = 10
const TEAM: int = 3
const QUESTIONS: int = 9 # `APPRENTICE_MAX_QUESTIONS`, past the three about whom to bring.
const MACHINES: int = 58
const OPEN_LEVEL: int = 60 # How far their moves are read above level 50.
const TRIES: int = 5
const MOST: int = 255

var speaking: bool = false # Whether the box is still printing, and an A or B just pressed: [Gen3ScriptHost] tells.
var pressed: bool = false
var _awaits: int = 0 # 1 while the script waits for the words alone, 2 for a button after them.
var _words: Array[String] = [] # What the question at hand is about, by [enum Word].


func rows() -> Dictionary:
	return ROWS if engine == &"emerald" else {}


static func saved(from: Gen3EventData) -> Array: # `apprentices`: the last to leave, then up to three before.
	return Gen3Frontier.of(from)["apprentices"]


static func is_one(number: int) -> bool: # Of a Frontier trainer's number.
	return number >= FIRST_NUMBER and number < FIRST_NUMBER + KEPT


static func row(assets: Gen3Assets, id: int) -> PackedByteArray: # `gApprentices`.
	return assets.bytes("apprentices").slice(id * ROW_BYTES, (id + 1) * ROW_BYTES)


static func name_of(game: GameData, id: int) -> String:
	return Gen3Text.decode_fixed(game.id, row(game.gen3_assets(&"battle_tower"), id), NAME_AT, 8)


static func texts(game: GameData) -> Array[String]:
	return Gen3FieldAssets.texts(game, "apprentice_texts")


func step() -> Array[Dictionary]: # `Task_WaitForPrintingMessage`, and `Task_ExecuteFuncAfterButtonPress` after it.
	if _awaits == 0 or speaking or _awaits == 2 and not pressed:
		return []
	_awaits = 0
	return [{"kind": "script_enable"}]


func taught() -> Dictionary: # `playerApprentice`, whom a new game draws and this port the first time anyone asks.
	if (Gen3Frontier.of(events)["apprentice"] as Dictionary).is_empty():
		_replace()
	return Gen3Frontier.of(events)["apprentice"]


func _ask() -> void:
	call(FUNCTIONS[events.var_get(0x8004)])


func _agree() -> void: # `GetShouldCheckApprenticeGone` and `GetShouldApprenticeLeave`.
	events.var_set(0x8004, 1)


func _dress() -> void:
	events.var_set(VAR_PERSON, _person(row(_assets, int(taught()["id"]))[CLASS_AT]))


func _replace() -> void: # `Script_ResetPlayerApprentice`: never the same one twice running.
	var last: Dictionary = saved(events)[0]
	var early: PackedByteArray = _assets.bytes("first_apprentices")
	var id: int = early[events.random.next() % early.size()] if last.is_empty() else events.random.next() % COUNT
	while id == int(last.get("id", COUNT)):
		id = events.random.next() % COUNT
	Gen3Frontier.of(events)["apprentice"] = {"id": id, "level_mode": 0, "answered": 0, "first": 0, "pairs": [], "picked": [0, 0, 0], "questions": [], "speech": []}


func _tell_met() -> void:
	result(int(int(taught()["level_mode"]) != 0))


func _set_level() -> void: # 1 for level 50, 2 for open.
	taught()["level_mode"] = events.var_get(0x8005)


func _shuffled(values: Array, swaps: int) -> Array:
	for swap: int in swaps:
		var first: int = events.random.next() % values.size()
		var second: int = events.random.next() % values.size()
		var held: Variant = values[first]
		values[first] = values[second]
		values[second] = held
	return values


func _shuffle_species() -> void: # Three pairs to choose from; the script offers the later of each first.
	var order: Array = _shuffled(range(SPECIES), 50)
	taught()["pairs"] = range(TEAM).map(func(place: int) -> Array: return [order[place * 2 + 1], order[place * 2]])


func _species(place: int, option: int = -1) -> int: # The one picked of each pair, or [param option] of it.
	var chosen: int = taught()["pairs"][place][option if option >= 0 else int(taught()["picked"][place])]
	return data.gen3_species_number(row(_assets, int(taught()["id"])).decode_u16(SPECIES_AT + chosen * 2))


func _learned(species: int) -> Array:
	var level: int = LEVEL_LIMIT if int(taught()["level_mode"]) == 1 else OPEN_LEVEL
	return data.learnset(species).filter(func(learnt: Dictionary) -> bool: return int(learnt["level"]) <= level).map(func(learnt: Dictionary) -> int: return int(learnt["move"]))


func _plan() -> void: # `SetRandomQuestionData`: the items go round the team, the moves to whoever still has a slot to ask about.
	var team: Array = _shuffled(range(TEAM), 10)
	var order: Array = _shuffled(Array(_assets.bytes("apprentice_questions")), 50)
	var moves: Array = [[], [], []]
	var slots: Array = [[], [], []]
	var questions: Array = []
	for index: int in QUESTIONS:
		var question: Dictionary = {"kind": order[index], "mon": 0, "slot": 0, "changed": 0, "data": 0}
		if order[index] == Question.ITEM:
			question["mon"] = team.pop_front()
		elif order[index] == Question.MOVE:
			var mon: int = _drawn(TEAM, func(place: int) -> bool: return (moves[place] as Array).size() <= TEAM)
			var slot: int = _drawn(Gen3Mon.MOVES, func(place: int) -> bool: return place not in slots[mon])
			slots[mon].append(slot)
			moves[mon].append(_alternate(_species(mon), moves[mon]))
			question.merge({"mon": mon, "slot": slot, "data": moves[mon].back()}, true)
		questions.append(question)
	taught()["questions"] = questions


func _drawn(count: int, fits: Callable) -> int:
	var value: int = events.random.next() % count
	while not fits.call(value):
		value = events.random.next() % count
	return value


func _alternate(species: int, asked: Array) -> int: # `GetRandomAlternateMove`: one it has forgotten by its level or a machine's, preferably a sound one.
	var learned: Array = _learned(species)
	var older: int = maxi(learned.size() - Gen3Mon.MOVES, 0)
	var own: Array = learned.slice(older)
	var tried: Array = asked
	var move: int = 0
	var tries: int = 0
	while tries < TRIES:
		if events.random.next() % 2 == 0 or older == 0:
			var at: int = _drawn(MACHINES, func(number: int) -> bool: return Gen3Mon.can_learn_machine(data, species, number) and data.tmhm_move(number + 1) not in own)
			move = data.tmhm_move(at + 1)
		else:
			move = learned[_drawn(older, func(number: int) -> bool: return learned[number] not in own)]
		if move in tried:
			continue
		if _assets.bytes("apprentice_moves")[move] != 0:
			break
		tried = asked + [move]
		tries += 1
	return move


func _moves(mon: int, questions: Array) -> Array: # Its newest four, the newest first, with what it was told to use in answer to [param questions].
	var out: Array = _learned(_species(mon)).slice(-Gen3Mon.MOVES)
	out.reverse()
	out.resize(Gen3Mon.MOVES)
	for question: Dictionary in _heeded(questions, Question.MOVE, mon):
		out[int(question["slot"])] = int(question["data"])
	return out.map(func(move: Variant) -> int: return int(move) if move != null else 0)


static func _heeded(questions: Array, kind: Question, mon: int = -1) -> Array: # The answers that changed something, about [param mon] or anyone.
	return questions.filter(func(question: Dictionary) -> bool: return int(question["kind"]) == kind and int(question["changed"]) != 0 and (mon < 0 or int(question["mon"]) == mon))


func _answered() -> Array:
	return (taught()["questions"] as Array).slice(0, maxi(int(taught()["answered"]) - TEAM, 0))


func _question() -> Dictionary: # `CURRENT_QUESTION_NUM`'s; the words to win with come last of all.
	var at: int = int(taught()["answered"]) - TEAM
	var questions: Array = taught()["questions"]
	return questions[at] if at >= 0 and at < questions.size() else {"kind": Question.SPEECH, "mon": 0, "slot": 0, "changed": 0, "data": 0}


func _tell_question() -> void: # `ApprenticeGetQuestion`.
	result(Told.SPECIES if int(taught()["answered"]) < TEAM else [Told.SPEECH, Told.ITEM, Told.MOVE, Told.FIRST][int(_question()["kind"])])


func _count_answer() -> void:
	taught()["answered"] = int(taught()["answered"]) + 1


func _tell_answers() -> void:
	result(int(taught()["answered"]))


func _look_up() -> void: # `InitQuestionData`.
	var question: Dictionary = _question()
	_words.assign(["", "", "", "", ""])
	if events.var_get(0x8005) == Told.SPECIES and int(taught()["answered"]) < TEAM:
		for option: int in 2:
			_words[option] = species_name(_species(int(taught()["answered"]), option))
	elif int(question["kind"]) in [Question.MOVE, Question.ITEM]:
		_words[Word.SPECIES] = species_name(_species(int(question["mon"])))
	_words[Word.SPECIES_AGAIN] = _words[Word.SPECIES]
	if int(question["kind"]) == Question.MOVE:
		_words[Word.MOVE] = _move_name(_moves(int(question["mon"]), _answered())[int(question["slot"])])
		_words[Word.OTHER_MOVE] = _move_name(int(question["data"]))


func _move_name(move: int) -> String:
	return String(data.move(move).get("name", ""))


func _forget() -> void:
	_words.clear()


func _buffer() -> void: # `ApprenticeBufferString`.
	var asked: int = events.var_get(0x8006)
	var text: String = ""
	match asked:
		Word.ITEM: text = String(data.item(int(_question()["data"])).get("name", ""))
		Word.NAME: text = name_of(data, int(taught()["id"]))
		Word.SPEECH: text = _sentence(saved(events)[0]["speech"])
		Word.LEVEL: text = _levels()[int(taught()["level_mode"]) - 1]
		Word.FIRST: text = species_name(_species(int(taught()["first"])))
		_: text = _words[asked]
	services.strings[events.var_get(0x8005)] = text


func _levels() -> Array[String]:
	return Gen3FieldAssets.texts(data, "level_modes")


func _speak() -> void: # `Script_PrintApprenticeMessage`.
	var at: Array = MESSAGES[events.var_get(0x8006)]
	say(texts(data)[int(at[0]) + int(taught()["id"]) * int(at[1])])
	_awaits = 2 if events.var_get(0x8005) != 0 else 1
	waits = true


func _offer() -> void: # `CreateApprenticeMenu`, which B does not leave.
	var choices: Array = []
	var corner := Vector2i(18, 8)
	match events.var_get(0x8005):
		Ask.LEVEL: choices = _levels()
		Ask.FIRST:
			choices = range(TEAM).map(func(place: int) -> String: return species_name(_species(place)))
			corner.y = 6
		Ask.SPECIES: choices = _words.slice(Word.SPECIES, Word.OTHER + 1)
		Ask.MOVES:
			choices = _words.slice(Word.MOVE, Word.OTHER_MOVE + 1)
			corner.x = 17
		Ask.GIFT: choices = Gen3FieldAssets.texts(data, "apprentice_gift")
		Ask.YES_NO:
			choices = ["YES", "NO"]
			corner.x = 20
	menu(choices, Rect2i(corner, Vector2i.ZERO), {"ignore_b": true})


func _pick_species() -> void:
	if events.var_get(0x8005) != 0:
		taught()["picked"][events.var_get(0x8006)] = 1


func _pick_move() -> void:
	_question()["changed"] = int(events.var_get(0x8005) != 0)


func _pick_first() -> void:
	taught()["first"] = events.var_get(0x8005)


func _open_bag() -> void:
	screen("ApprenticeOpenBagMenu")


func _pick_item() -> void: # `TrySetApprenticeHeldItem`: no two may hold the same.
	var item: int = events.var_get(0x8005)
	var fresh: bool = _heeded(_answered(), Question.ITEM).all(func(question: Dictionary) -> bool: return int(question["data"]) != item)
	_question().merge({"changed": int(fresh), "data": item}, true)
	result(int(fresh))


func _shift() -> void: # `ShiftSavedApprentices`: the last to leave makes room, where there is none in the place of the oldest.
	var kept: Array = saved(events)
	if (kept[0] as Dictionary).is_empty():
		return
	var place: int = 1
	for other: int in range(2, KEPT):
		if int(kept[other].get("number", 0)) < int(kept[place].get("number", 0)):
			place = other
	kept[place] = kept[0].duplicate(true)


func _save() -> void: # `SaveApprentice`, whose words the player has just chosen; whoever is to go first leads the team.
	var asked: Array = _answered()
	var team: Array = []
	for place: int in TEAM:
		var mon: int = (int(taught()["first"]) + place) % TEAM
		var gifts: Array = _heeded(asked, Question.ITEM, mon)
		team.append({"species": _species(mon), "item": 0 if gifts.is_empty() else int(gifts.back()["data"]), "moves": _moves(mon, asked)})
	saved(events)[0] = {"id": taught()["id"], "level_mode": taught()["level_mode"], "questions": asked.size(), "number": mini(int(saved(events)[0].get("number", 0)) + 1, MOST),
		"player": events.player_name, "speech": taught()["speech"], "party": team}
