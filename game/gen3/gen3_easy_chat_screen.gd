class_name Gen3EasyChatScreen
extends Gen3MenuScreen # easy_chat.c's page. Options: `kind` (`EASY_CHAT_TYPE_*`), the `words` it starts from, `person` ([enum Person]), `gender`, the quiz lady's `quiz` and its `author`. The result is `{"words": Array}`, or empty when the player gave up.

enum Person { REPORTER_MALE, REPORTER_FEMALE, BOY, NONE }
enum Kind { PROFILE, START, WON, LOST, MAIL, INTERVIEW, SONG, FAN_CLUB, SHOW, TREND, GABBY, CONTEST, TOWER, SAYING, FAN, QUIZ_ANSWER, QUIZ_QUESTION, QUIZ_SET_QUESTION, QUIZ_SET_ANSWER, APPRENTICE, QUESTIONS }
const NO_WORD: int = Gen3EasyChat.NO_WORD
const KINDS: Dictionary = { # The layout, then the texts of the title, the instructions and the last question.
	Kind.PROFILE: [&"four", "profile", "profile", "profile"], Kind.START: [&"six", "start", "battle", "start"],
	Kind.WON: [&"six", "won", "battle", "won"], Kind.LOST: [&"six", "lost", "battle", "lost"],
	Kind.MAIL: [&"nine", "", "mail", "mail"], Kind.INTERVIEW: [&"talk", "interview", "interview", "answer"],
	Kind.SONG: [&"six", "song", "song", "song"], Kind.FAN_CLUB: [&"one", "interview", "feelings", "answer"],
	Kind.SHOW: [&"one", "interview", "feelings", "answer"], Kind.TREND: [&"two", "trend", "trend", "trend"],
	Kind.GABBY: [&"one", "interview", "feelings", "answer"], Kind.CONTEST: [&"one", "interview", "feelings", "answer"],
	Kind.TOWER: [&"one", "interview", "feelings", "answer"], Kind.SAYING: [&"two", "saying", "saying", "answer"],
	Kind.FAN: [&"one", "fan", "image", "image"], Kind.APPRENTICE: [&"six", "apprentice", "image", "apprentice"],
	Kind.QUESTIONS: [&"four", "questions", "questions", "answer"],
	Kind.QUIZ_ANSWER: [&"answer", "quiz_answer", "quiz_answer", "quiz_answer"], Kind.QUIZ_QUESTION: [&"quiz", "quiz", "quiz", ""],
	Kind.QUIZ_SET_QUESTION: [&"nine", "", "quiz_write", "quiz"], Kind.QUIZ_SET_ANSWER: [&"answer", "quiz_answer", "quiz_pick", "quiz"],
}
const KANTO_QUESTIONS: int = 14 # FireRed's number for the questionnaire.
const LAYOUTS: Dictionary = {&"four": [2, 2, 4], &"six": [2, 3, 6], &"nine": [2, 5, 9], &"two": [2, 1, 2], &"one": [1, 1, 1], &"talk": [2, 2, 4], &"quiz": [2, 5, 9], &"answer": [1, 1, 1]} # Columns, rows, words.
const RUBY_TALK: Array[int] = [1, 4, 4]
const FOOTER: int = 3 # DEL. ALL, CANCEL and OK, then what turns a quiz's page over.
const QUIZ_BACKS: Dictionary = {Kind.QUIZ_ANSWER: Kind.QUIZ_QUESTION, Kind.QUIZ_QUESTION: Kind.QUIZ_ANSWER, Kind.QUIZ_SET_QUESTION: Kind.QUIZ_SET_ANSWER, Kind.QUIZ_SET_ANSWER: Kind.QUIZ_SET_QUESTION}
const QUIZ_PARTS: Dictionary = {Kind.QUIZ_ANSWER: "reply", Kind.QUIZ_QUESTION: "question", Kind.QUIZ_SET_QUESTION: "question", Kind.QUIZ_SET_ANSWER: "answer"} # Of [member Gen3EventData.lilycove_lady].
const SIDE: int = -1 # The column of the three buttons beside the keyboard.
const BUTTONS: int = 3
const LETTERS: Array = [[1, 2, 3, 4, 5, 6, 0], [7, 8, 9, 10, 11, 12], [13, 14, 15, 16, 17, 18, 19], [20, 21, 22, 23, 24, 25, 26]] # `sAlphabetGroupIdMap`.
const LIST_COLUMNS: int = 2
const LIST_ROWS: int = 4
const PLAIN_FAREWELL: Array[int] = [Kind.PROFILE, Kind.START, Kind.WON, Kind.LOST, Kind.SONG] # What Ruby asks twice before throwing away.
const KEPT: Array[int] = [Kind.APPRENTICE, Kind.CONTEST] # What Emerald doesn't let the player leave.
const JOINED: Array[int] = [Kind.PROFILE, Kind.SONG] # Ruby's questions on one line, as are those on an answer.
const MESSAGES: Dictionary = {&"ruby": Rect2i(4, 15, 22, 4), &"firered": Rect2i(4, 15, 22, 4), &"emerald": Rect2i(3, 15, 24, 4)}
const MESSAGE_TOP: Dictionary = {&"ruby": 0, &"firered": 2, &"emerald": 1}
const CHOICES: Dictionary = {&"ruby": Rect2i(24, 9, 5, 4), &"firered": Rect2i(22, 9, 5, 4), &"emerald": Rect2i(22, 9, 5, 4)}

var chat: Gen3EasyChat
var view: Gen3EasyChatView
var kind: int
var layout: StringName
var columns: int
var rows: int
var phrase: Array[int] = []
var cursor := Vector2i.ZERO # Over the words, with the footer as the last row.
var alphabet: bool = false
var key := Vector2i.ZERO # Over the visible groups or letters; [constant SIDE] is the buttons' column.
var key_scroll: int = 0
var groups: Array[int] = []
var list: Array[int] = [] # The words of the chosen group or letter.
var pick := Vector2i.ZERO
var pick_scroll: int = 0
var pointing: bool = false # Whether the cursor over the words sways.
var asking: bool = false # Whether a question hides Ruby's cursor.
var joined: bool = false # Ruby shows the phrase as it will read while it asks.
var _saved: Array[int] = []
var _then: Callable


func _init(game_data: GameData, event_data: Gen3EventData, screen_options: Dictionary = {}) -> void:
	super(game_data, event_data, screen_options)
	chat = Gen3EasyChat.new(data, events)
	var asked: int = int(options.get("kind", Kind.PROFILE))
	_turn_to(Kind.QUESTIONS if engine == &"firered" and asked == KANTO_QUESTIONS else asked)


func _turn_to(page: int) -> void:
	kind = page
	layout = KINDS[kind][0]
	var shape: Array = RUBY_TALK if layout == &"talk" and engine == &"ruby" else LAYOUTS[layout]
	columns = shape[0]
	rows = shape[1]
	phrase = blank(shape[2])
	var start: Array = Array([options["quiz"][QUIZ_PARTS[kind]]] if layout == &"answer" else options["quiz"][QUIZ_PARTS[kind]]) if QUIZ_PARTS.has(kind) else options.get("words", [])
	for at: int in mini(start.size(), phrase.size()):
		phrase[at] = int(start[at])
	_saved = phrase.duplicate()
	groups = chat.groups()
	cursor = Vector2i.ZERO
	alphabet = false
	view = (Gen3EasyChatRubyView if engine == &"ruby" else Gen3EasyChatView).new(self)
	resume(_back)


static func blank(count: int) -> Array[int]:
	var out: Array[int] = []
	out.resize(count)
	out.fill(NO_WORD)
	return out


static func word_count(of: int) -> int: # How many words a phrase of kind [param of] has, 0 for a kind no page shows.
	return LAYOUTS[KINDS[of][0]][2] if KINDS.has(of) else 0


func animate() -> void:
	view.animate()


func draw(canvas: Gen3Canvas) -> void:
	view.draw(canvas)


func draw_over(canvas: Gen3Canvas) -> void:
	view.draw_over(canvas)


func changed() -> bool:
	return chat.differ(phrase, _saved)


func _play(name: StringName, then: Callable) -> void: # [param then] once the lists have moved.
	view.play(name)
	_after_view(then)


func _after_view(then: Callable) -> void:
	_then = then
	task(_wait_view)


func _wait_view() -> void:
	if not view.busy():
		task(_then)
		_then.call()


func finish(answer: Dictionary = {}) -> void:
	super(answer)
	_then = Callable()


func _step(keys: Array[int]) -> Vector2i: # Up and down come before left and right, one at a time.
	for button: int in [PokeButton.UP, PokeButton.DOWN, PokeButton.LEFT, PokeButton.RIGHT]:
		if button in keys:
			return {PokeButton.UP: Vector2i.UP, PokeButton.DOWN: Vector2i.DOWN, PokeButton.LEFT: Vector2i.LEFT, PokeButton.RIGHT: Vector2i.RIGHT}[button]
	return Vector2i.ZERO


func _message(lines: Array) -> void:
	var window: Gen3MenuWindow = open(&"message", MESSAGES[engine])
	for row: int in lines.size():
		window.text(Vector2i(0, MESSAGE_TOP[engine] + row * 16), lines[row])


func _pair(name: String) -> Array: # A text of two lines.
	return [words("chat_%s_1" % name), words("chat_%s_2" % name)]


func _back() -> void: # To the phrase and its instructions.
	asking = false
	joined = false
	pointing = true
	view.pointed()
	_message(_pair("help_" + KINDS[kind][2]))
	task(_run_question if kind == Kind.QUIZ_QUESTION else _run_phrase)


func _run_question() -> void: # `HandleEasyChatInput_QuizQuestion`.
	if PokeButton.A in pressed:
		_turn_quiz()
	elif PokeButton.B in pressed:
		sound("select")
		_ask_exit()


func _turn_quiz() -> void: # `DoQuizButton`: an answer not yet given is forgotten.
	if kind != Kind.QUIZ_ANSWER:
		_keep_quiz()
	fade_out(_turn_to.bind(QUIZ_BACKS[kind]))


func _keep_quiz() -> void: # `SaveCurrentPhrase`.
	if QUIZ_PARTS.has(kind):
		options["quiz"][QUIZ_PARTS[kind]] = phrase[0] if layout == &"answer" else phrase.duplicate()


func footer() -> int:
	return FOOTER + int(QUIZ_PARTS.has(kind))


func _notice(lines: Array, then: Callable = _back) -> void: # Waits for A or B.
	_ask_lines(lines)
	task(func() -> void:
		if PokeButton.A in pressed or PokeButton.B in pressed:
			sound("select")
			then.call())


func _ask_lines(lines: Array) -> void:
	asking = true
	pointing = false
	view.pointed()
	_message(lines)


func _question(lines: Array, start: int, yes: Callable, no: Callable = _back) -> void:
	_ask_lines(lines)
	choose(&"yes_no", CHOICES[engine], [words("yes"), words("no")], func(index: int) -> void:
		close(&"yes_no")
		(yes if index == 0 else no).call(), {"wrap": false, "cursor": start, "line": 14 if engine == &"firered" else 16})


func _run_phrase() -> void: # `HandleEasyChatInput_Phrase` and `_MainScreenButtons`.
	if PokeButton.A in pressed and cursor == Vector2i(FOOTER, rows):
		_turn_quiz()
	elif PokeButton.A in pressed:
		sound("select")
		if cursor.y < rows:
			_open_keys()
		else:
			[_ask_delete, _ask_exit, _confirm][cursor.x].call()
	elif PokeButton.B in pressed:
		sound("select")
		_ask_exit()
	elif PokeButton.START in pressed:
		sound("select")
		if engine == &"ruby":
			_point(Vector2i(FOOTER - 1, rows))
		else:
			_confirm()
	else:
		var step: Vector2i = _step(repeated if engine == &"ruby" else pressed)
		if step != Vector2i.ZERO:
			sound("select")
			_point(_moved(step))


func _point(at: Vector2i) -> void:
	cursor = at
	view.pointed()


func _moved(step: Vector2i) -> Vector2i:
	var at: Vector2i = cursor + step
	at.y = posmod(at.y, rows + 1)
	var width: int = footer() if at.y == rows else columns
	if step.x != 0:
		at.x = posmod(at.x, width)
	elif engine == &"ruby":
		at.x = mini(at.x, columns - 1)
		if layout == &"one" and at.y == rows:
			at.x = FOOTER - 1
	else:
		at.x = mini(at.x, width - 1)
	if at.y < rows and at.y * columns + at.x >= phrase.size():
		at.x = 0
	return at


func _ask_delete() -> void:
	if kind == Kind.SONG:
		_notice([words("chat_song_delete")])
		return
	_question(_pair("delete"), 1, func() -> void:
		phrase.fill(NO_WORD)
		_back())


func _ask_exit() -> void:
	if engine == &"emerald" and kind in KEPT:
		_notice(_pair("cannot_quit"))
		return
	var text: String = "chat_stop_mail" if kind == Kind.MAIL else "chat_quit"
	if engine == &"ruby" and kind == Kind.TREND:
		text = "chat_quit_interview"
	var leaving := func() -> void:
		if kind in [Kind.QUIZ_SET_QUESTION, Kind.QUIZ_SET_ANSWER]:
			_keep_quiz()
		leave({})
	if engine == &"ruby" and kind in PLAIN_FAREWELL:
		_question([words(text)], 1, _question.bind(_pair("no_save"), 1, leaving))
	else:
		_question(_pair("quit_quiz") if kind in [Kind.QUIZ_QUESTION, Kind.QUIZ_ANSWER] else [words(text)], 1, leaving)


func _confirm() -> void:
	match _verdict():
		&"exit": _ask_exit()
		&"empty": _notice([words("chat_empty")])
		&"same": _notice([words("chat_trend_same")])
		&"two": _notice([words("chat_two_words")])
		&"kept": _notice(_pair("cannot_quit"))
		&"write", &"pick": _notice([words("chat_quiz_%s" % _verdict())])
		_: _ask_confirm()


func _verdict() -> StringName: # `TryConfirmWords`: what keeps the phrase from being asked about.
	var none: bool = phrase.all(func(word: int) -> bool: return word == NO_WORD)
	if engine == &"firered":
		return &"exit" if none else &"ask"
	if engine == &"ruby":
		return _ruby_verdict(none)
	if kind == Kind.TREND or kind == Kind.SAYING:
		return &"two" if NO_WORD in phrase else &"ask"
	if kind in KEPT:
		return &"kept" if none else &"ask"
	if kind == Kind.QUIZ_SET_QUESTION:
		return &"write" if none else &"pick" if int(options["quiz"]["answer"]) == NO_WORD else &"ask"
	if kind == Kind.QUIZ_SET_ANSWER:
		return &"pick" if none else &"ask" if (options["quiz"]["question"] as Array).any(func(word: int) -> bool: return word != NO_WORD) else &"write"
	return &"exit" if kind != Kind.QUESTIONS and (none or not changed()) else &"ask"


func _ruby_verdict(none: bool) -> StringName:
	if none:
		return &"empty"
	if kind == Kind.TREND and not changed():
		return &"same"
	if kind == Kind.TREND and NO_WORD in phrase:
		return &"two"
	return &"exit" if kind == Kind.MAIL and not changed() else &"ask"


func _ask_confirm() -> void:
	var lines: Array = [words("chat_ask_" + KINDS[kind][3])] + ([] if KINDS[kind][3] == "quiz" else [words("chat_ask_as_shown")])
	if engine == &"ruby":
		joined = true
		if kind in JOINED or KINDS[kind][3] == "answer":
			lines = [" ".join(PackedStringArray(lines))]
	_question(lines, 0, func() -> void:
		_keep_quiz()
		leave({"words": phrase.duplicate()}), _restore_song if kind == Kind.SONG and changed() else _back)


func _restore_song() -> void:
	joined = false
	_notice(_pair("song"), func() -> void:
		phrase = _saved.duplicate()
		_back())


func _open_keys() -> void:
	key = Vector2i.ZERO
	key_scroll = 0
	pointing = false
	view.pointed()
	close(&"message")
	_play(&"open_keys", _run_keys)


func _close_keys() -> void:
	sound("select")
	_play(&"close_keys", _back)


func _switch_keys() -> void:
	sound("select")
	alphabet = not alphabet
	key = Vector2i.ZERO
	key_scroll = 0
	_play(&"switch_keys", _run_keys)


func _delete_word() -> void:
	if kind == Kind.SONG:
		effect("select" if engine == &"ruby" else "failure")
		return
	sound("select")
	phrase[cursor.y * columns + cursor.x] = NO_WORD


func key_rows() -> int:
	return LETTERS.size() if alphabet else (groups.size() + 1) / LIST_COLUMNS


func _key_width(row: int) -> int:
	return (LETTERS[row] as Array).size() if alphabet else mini(groups.size() - (row + key_scroll) * LIST_COLUMNS, LIST_COLUMNS)


func _run_keys() -> void: # `HandleEasyChatInput_Keyboard`.
	if PokeButton.B in pressed:
		_close_keys()
	elif PokeButton.A in pressed:
		if key.x == SIDE:
			[_switch_keys, _delete_word, _close_keys][key.y].call()
		else:
			_open_words()
	elif PokeButton.SELECT in pressed:
		_switch_keys()
	else:
		_move_key(_step(repeated))


func _move_key(step: Vector2i) -> void:
	var before: Vector2i = key
	var top: int = key_scroll
	if step.x != 0:
		_move_key_across(step.x)
	elif step.y != 0 and (alphabet or key.x == SIDE):
		key.y = posmod(key.y + step.y, BUTTONS if key.x == SIDE else LETTERS.size())
	elif step.y != 0 and key.y + key_scroll + step.y in range(key_rows()):
		key.y += step.y
		if key.y < 0 or key.y >= LIST_ROWS:
			key.y -= step.y
			key_scroll += step.y
	if key.x != SIDE:
		key.x = mini(key.x, _key_width(key.y) - 1)
	if key == before and key_scroll == top:
		return
	sound("select")
	view.pointed()
	if key_scroll != top:
		view.scroll_to(key_scroll, false)
		_after_view(_run_keys)


func _move_key_across(step: int) -> void: # Past either edge are the buttons, whose rows are one below the keyboard's.
	if key.x == SIDE:
		key.y += 1
		key.x = 0 if step > 0 else _key_width(key.y) - 1
	elif key.x + step in range(_key_width(key.y)):
		key.x += step
	else:
		key = Vector2i(SIDE, maxi(key.y - 1, 0))


func _open_words() -> void:
	list = chat.letter_words(LETTERS[key.y][key.x]) if alphabet else chat.group_words(groups[(key.y + key_scroll) * LIST_COLUMNS + key.x])
	if list.is_empty():
		return
	sound("select")
	pick = Vector2i.ZERO
	pick_scroll = 0
	_play(&"open_words", _run_words)


func _pick_width(row: int) -> int:
	return mini(list.size() - (row + pick_scroll) * LIST_COLUMNS, LIST_COLUMNS)


func pick_most() -> int: # How far the words scroll.
	return maxi((list.size() + 1) / LIST_COLUMNS - LIST_ROWS, 0)


func _run_words() -> void: # `HandleEasyChatInput_WordSelect`.
	if PokeButton.B in pressed:
		sound("select")
		_play(&"return_keys", _run_keys)
	elif PokeButton.A in pressed:
		sound("select")
		phrase[cursor.y * columns + cursor.x] = list[(pick.y + pick_scroll) * LIST_COLUMNS + pick.x]
		_play(&"close_words", _confirm if kind == Kind.SONG and changed() else _back)
	elif PokeButton.START in pressed:
		_page_words(maxi(pick_scroll - LIST_ROWS, 0))
	elif PokeButton.SELECT in pressed:
		_page_words(mini(pick_scroll + LIST_ROWS, pick_most()))
	else:
		_move_pick(_step(repeated))


func _page_words(top: int) -> void:
	if top == pick_scroll:
		return
	sound("select")
	pick_scroll = top
	pick.x = mini(pick.x, _pick_width(pick.y) - 1)
	view.scroll_to(pick_scroll, true)
	_after_view(_run_words)


func _move_pick(step: Vector2i) -> void:
	if step == Vector2i.ZERO:
		return
	var top: int = pick_scroll
	if step.x != 0:
		pick.x = posmod(pick.x + step.x, _pick_width(pick.y))
	elif pick.y + pick_scroll + step.y in range((list.size() + 1) / LIST_COLUMNS):
		pick.y += step.y
		if pick.y < 0 or pick.y >= LIST_ROWS:
			pick.y -= step.y
			pick_scroll += step.y
		pick.x = mini(pick.x, _pick_width(pick.y) - 1)
	else:
		return
	sound("select")
	view.pointed()
	if pick_scroll != top:
		view.scroll_to(pick_scroll, false)
		_after_view(_run_words)
