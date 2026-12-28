class_name Gen5CallPage
extends Gen5XtransceiverPage

## The calls that the player makes on the sequels' Xtransceiver (`local_tvt_callmode.c`): the list, the ringing, and someone who greets and
## then talks about what they are asked. A script opens the stranger's call without the list.

const TOUCH_ROW: int = 11 ## Of the lower sprites' colours.
const SAID: int = 384 ## Banks: what they all say,
const NAMES: int = 393 ## their names,
const PLACES: int = 394 ## the mother on each place, the Professor on evolution and Cheren on Abilities and types.
const EVOLUTIONS: int = 395
const ABILITIES: int = 396
const TYPES: int = 397
const RATINGS: int = 434 ## A script's bank.
const RINGING := Rect2i(2, 9, 28, 2)
const RINGING_TEXT: int = 2
const RING: StringName = &"SEQ_SE_SYS_71"
const RING_EVERY: int = 80
const RINGS: int = 2
const BEFORE_MENU: int = 15
const TOPICS: Dictionary[Gen5CallBook.Person, Array] = { ## The question, and each answer's message and what follows; the last ends the call.
	Gen5CallBook.Person.PROFESSOR: [14, [9, &"_chat"], [10, &"_tell_evolution"], [11, &"_rate"], [12, &"_part"]],
	Gen5CallBook.Person.RIVAL: [18, [15, &"_chat"], [16, &"_tell_more"], [17, &"_part"]],
	Gen5CallBook.Person.CHEREN: [25, [19, &"_chat"], [20, &"_tell_types"], [21, &"_tell_ability"], [22, &"_part"]],
	Gen5CallBook.Person.BIANCA: [51, [26, &"_chat"], [27, &"_tell_friendship"], [28, &"_tell_effort"], [29, &"_part"]],
	Gen5CallBook.Person.MOTHER: [55, [52, &"_chat"], [53, &"_tell_place"], [54, &"_part"]],
	Gen5CallBook.Person.STRANGER: [0, [56, &"_chat_with_stranger"], [57, &"_part"]],
}
const EFFORT: int = 28 ## Bianca only looks at it for a Champion.
const CHAMPION: int = 0x960
enum Ask { EVOLUTION = 13, TYPES = 23, ABILITY, FRIENDSHIP = 30, EFFORT = 38 }
const RATED: Array[int] = [1, 2] ## How many were seen, or caught once a script or this call set the flag that all were seen.
const ALL_SEEN: int = 141
const GIFT: int = 34 ## The message that there is one, while the flag that it was given is off.
const GIFTS: Dictionary[Gen5Rating.Whole, int] = {Gen5Rating.Whole.SEEN: 136, Gen5Rating.Whole.CAUGHT: 137, Gen5Rating.Whole.NATIONAL: 138}
const TO_A_BOY: int = 78 ## The stranger's messages for him come that far after.
const BADGES_AT: int = 8 ## Calls about the player's Badges and their first Pokémon.
const STARTER_AT: int = 21
const STARTER: int = 0x4030
const STARTER_TYPES: Array[int] = [11, 9, 10]
const SURVEYS: Array[Vector2i] = [ ## The question behind each of the first calls, and the name of its first answer.
	Vector2i(1, 3), Vector2i(25, 91), Vector2i(28, 118), Vector2i(20, 63), Vector2i(7, 15), Vector2i(19, 58), Vector2i(2, 5), Vector2i(12, 30),
]
const LET_US_MEET: int = 244
const SEE_YOU: int = 245
const SMALL_TALK: Array[int] = [223, 233]
const SMALL_TALKS: int = 9

var _book: Gen5CallBook
var _person: Gen5CallBook.Person
var _is_called: bool
var _texts: PackedStringArray
var _names: PackedStringArray
var _by_pen: bool = false
var _has_talked: bool = false ## The stranger, who says the same again.
var _words_of_stranger: int
var _is_over: bool


func _init(field: Gen5Field, by_stranger: bool = false, other_colours: bool = false) -> void:
	super(field, 0, other_colours)
	_is_called = by_stranger
	_book = Gen5CallBook.new(field)
	_texts = data.gen4_text(SAID)
	_names = data.gen4_text(NAMES)


func _tell() -> void:
	if _is_called:
		_person = Gen5CallBook.Person.STRANGER
		_connect_to()
		fade(DARK, 0, FADE)
		await shaded()
		await _converse()
	else:
		await _choose_people()
	leave({}, DARK, FADE)


func _choose_people() -> void:
	var is_dark: bool = true
	while true:
		_name_them()
		var people: Array[Gen5CallBook.Person] = _book.people()
		var names: Array = people.map(func(person: Gen5CallBook.Person) -> String: return Gen4Text.filled(_names[_book.name_of(person)], _screen.words))
		var list := Gen5CallList.new(self, names, _texts, _by_pen)
		if is_dark:
			fade(DARK, 0, FADE)
			is_dark = false
		var chosen: int = await _answer_of(list)
		if chosen == Gen5CallList.LEFT:
			return
		list.close()
		_person = people[chosen]
		await _ring()
		_connect_to()
		sound(HANG_UP)
		await _converse()
		_screen.hang_up()


func _answer_of(menu: RefCounted) -> int: ## Of a list, the topics or the party.
	var out: int = Gen5Buttons.NOTHING
	while out == Gen5Buttons.NOTHING:
		await stepped
		out = menu.step(pad)
		if menu.heard != &"":
			sound(menu.heard)
	_by_pen = menu.by_pen
	return out


static func open_box(page: Gen4Page, text: String) -> Gen5Window: ## For what goes on while its dial turns.
	var window: Gen5Window = Gen5Window.open(page.bottom, page.data, 0, RINGING, Gen5Font.Colours.TALK)
	window.colours(Gen4Font.INK, Gen4Font.SHADOW, Gen4Font.PAPER)
	window.fill(Gen4Font.PAPER)
	window.dress_up(page.data, Gen5Window.Edge.LIST)
	window.write(Gen5Font.of(page.data), text)
	return window


func _ring() -> void:
	var window: Gen5Window = open_box(self, _texts[RINGING_TEXT])
	var steps: int = RING_EVERY / 2
	for index: int in steps * (_book.stage(Gen5CallBook.Stage.RINGS) if _person == Gen5CallBook.Person.STRANGER else RINGS):
		if index % steps == 0:
			sound(RING)
		window.dial(index)
		await stepped
	sounds.append({"kind": "stop_effect", "id": RING})
	Gen4Talk.drop(window)


func _connect_to() -> void:
	var them: Dictionary = {"person": _book.face(_person)}.merged(_book.place(_person))
	if _person == Gen5CallBook.Person.STRANGER:
		them["name"] = _strangers_name()
	_screen.show([them, {"person": 0}.merged(Gen5CallPlace.of(_field, _field.zone))] as Array[Dictionary])


func _converse() -> void:
	_is_over = false
	_has_talked = false
	if _person == Gen5CallBook.Person.STRANGER and _book.stage(Gen5CallBook.Stage.CALL) == Gen5CallBook.Call.SHORT:
		await _tell_line(Gen5CallBook.Line.CHAT)
		_book.add_strangers_call()
	else:
		await _tell_line(Gen5CallBook.Line.GREETING)
		if _person == Gen5CallBook.Person.STRANGER and _book.stage(Gen5CallBook.Stage.CALL) in [Gen5CallBook.Call.SURVEY, Gen5CallBook.Call.WHOLE]:
			await _chat_with_stranger()
		else:
			await _ask()
	await wait(AFTER)
	sound(HANG_UP)


func _ask() -> void:
	var question: int = TOPICS[_person][0] if _person != Gen5CallBook.Person.STRANGER else _to_player(_book.line(_person, Gen5CallBook.Line.EXTRA))
	var topics: Array = TOPICS[_person].slice(1).filter(func(topic: Array) -> bool: return topic[0] != EFFORT or _field.state.flag(CHAMPION))
	var at: int = 0
	_name_them()
	if _person == Gen5CallBook.Person.MOTHER:
		_screen.words[0] = data.gen4_names(&"locations")[int(_field.header["label"])]
	while not _is_over:
		await _say(0, _texts[question])
		await wait(BEFORE_MENU)
		var names: Array = topics.map(func(topic: Array) -> String: return Gen4Text.filled(_texts[topic[0]], _screen.words))
		var menu := Gen5CallTopics.new(bottom, data, 0, names, at, _by_pen)
		at = await _answer_of(menu)
		menu.close()
		await call(topics[at][1])


func _name_them() -> void:
	_screen.words = {0: _field.state.player_name, 1: _field.state.rival_name}


func _tell_line(line: Gen5CallBook.Line) -> void:
	await _say(0, _texts[_to_player(_book.line(_person, line))])


func _to_player(message: int) -> int:
	return message + TO_A_BOY * int(_person == Gen5CallBook.Person.STRANGER and _field.state.gender != 1)


func _chat() -> void:
	await _tell_line(Gen5CallBook.Line.CHAT)


func _tell_more() -> void:
	await _tell_line(Gen5CallBook.Line.EXTRA)


func _part() -> void:
	if _person == Gen5CallBook.Person.STRANGER:
		var is_agreed: bool = _has_talked and _book.meeting() in [Gen5CallBook.Meeting.FIRST, Gen5CallBook.Meeting.AGAIN]
		await _say(0, _texts[_to_player(SEE_YOU if is_agreed else _book.line(_person, Gen5CallBook.Line.BYE))])
		_book.end_strangers_call(_has_talked)
	else:
		await _tell_line(Gen5CallBook.Line.BYE)
	_is_over = true


func _tell_place() -> void:
	await _say(0, data.gen4_text(PLACES)[int(_field.header["label"])])


func _tell_evolution() -> void:
	await _about_one(Ask.EVOLUTION, func(mon: Dictionary) -> Array: return [data.gen4_text(EVOLUTIONS)[Gen5CallAdvice.evolution(data, int(mon["species"]))]])


func _tell_types() -> void:
	await _about_one(Ask.TYPES, func(mon: Dictionary) -> Array: return [data.gen4_text(TYPES)[Gen5CallAdvice.types.callv(Gen5Mon.types(data, mon))]])


func _tell_ability() -> void:
	await _about_one(Ask.ABILITY, func(mon: Dictionary) -> Array: return [data.gen4_text(ABILITIES)[int(mon["ability"])]])


func _tell_friendship() -> void:
	await _about_one(Ask.FRIENDSHIP, func(mon: Dictionary) -> Array: return [_texts[Gen5CallAdvice.friendship(int(mon["friendship"]))]])


func _tell_effort() -> void:
	await _about_one(Ask.EFFORT, func(mon: Dictionary) -> Array:
		var full: int = Gen5CallAdvice.about_full(mon["evs"])
		var out: Array = [_texts[Gen5CallAdvice.effort(mon["evs"])]]
		if full != 0:
			var names: Array[int] = Gen5CallAdvice.full_stats(mon["evs"])
			out.append(Gen4Text.filled(_texts[full], {0: _texts[names[0]], 1: _texts[names[-1]]}))
		return out)


func _about_one(question: Ask, lines_of: Callable) -> void: ## Of the party, until the player has enough.
	var party: Gen5CallParty
	while true:
		await _say(0, _texts[question])
		await wait(BEFORE_MENU)
		if party == null:
			party = Gen5CallParty.new(self, _field.state.party, _by_pen)
		party.attend(true)
		var chosen: int = await _answer_of(party)
		if chosen == Gen5CallParty.LEFT:
			party.close()
			return
		party.attend(false)
		_name_them()
		_screen.words[1] = _field.state.party[chosen]["nickname"]
		for line: String in lines_of.call(_field.state.party[chosen]):
			await _say(0, line)


func _rate() -> void:
	var lines: PackedStringArray = data.gen4_text(GameData.GEN5_SCRIPT_TEXTS + RATINGS)
	var is_seen: bool = _field.state.flag(ALL_SEEN)
	var rating: Array = Gen5Rating.of(data.id, _field.dex, Gen5Rating.Whole.CAUGHT if is_seen else Gen5Rating.Whole.SEEN)
	if Gen5Rating.complete(_field.dex, Gen5Rating.Whole.SEEN):
		_field.state.set_flag(ALL_SEEN)
	_screen.words[0] = rating[1]
	_screen.say(0, lines[RATED[int(is_seen)]])
	while _screen.talk.printing():
		await stepped
	sounds.append({"kind": "fanfare", "id": rating[2]})
	while playing(&"fanfare"):
		await stepped
	while _screen.talk.busy():
		await stepped
	_screen.quiet()
	_name_them()
	await _say(0, lines[rating[0]])
	if GIFTS.keys().any(func(whole: Gen5Rating.Whole) -> bool: return not _field.state.flag(GIFTS[whole]) and Gen5Rating.complete(_field.dex, whole)):
		await _say(0, lines[GIFT])


func _chat_with_stranger() -> void:
	_book.forget_meeting()
	if not _has_talked:
		_words_of_stranger = _strangers_words()
	await _say(0, _texts[_to_player(_words_of_stranger)])
	_has_talked = true
	await _part()


func _strangers_words() -> int:
	var calls: int = _book.count(_person)
	var out: int = _book.line(_person, Gen5CallBook.Line.CHAT)
	_name_them()
	if calls < SURVEYS.size():
		var answer: int = int(((_field.state.extra.get("survey", {}) as Dictionary).get("own", {}) as Dictionary).get(str(SURVEYS[calls].x), 0))
		if answer == 0:
			return out + 1
		_screen.words[1] = data.gen4_names(&"survey_answers")[SURVEYS[calls].y + answer - 1]
	elif calls == BADGES_AT:
		_screen.words[1] = _field.state.badge_count()
	elif calls == STARTER_AT:
		_screen.words[1] = data.gen4_names(&"type_names")[STARTER_TYPES[clampi(_field.state.variable(STARTER), 0, 2)]]
	if _book.meeting() == Gen5CallBook.Meeting.AGAIN:
		return LET_US_MEET
	return SMALL_TALK.pick_random() + randi() % SMALL_TALKS if _book.stage(Gen5CallBook.Stage.CALL) == Gen5CallBook.Call.RANDOM else out
