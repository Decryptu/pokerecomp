class_name Gen4ReminderPage
extends Gen4RoutinePage

## The moves a Pokémon can be made to remember, or a tutor teaches (`move_reminder.c`). Answers
## `{"learned": bool}`, the Pokémon having been changed.

const ARCHIVE: StringName = &"waza_oshie_gra"
const BANKS: Dictionary = {&"diamond": 586, &"platinum": 645}
const FRAME_LAYER: int = 0
const TEXT_LAYER: int = 1
const PICTURE_LAYER: int = 2
const TEXT_ROW: int = 15
const PLATE_ROW: int = 2
const ROWS: int = 7
const FIRST_Y: int = 32
const LINE: int = 16
const CONTEST_AT: int = 256 ## Where the picture of the contests' half starts.
const CONTEST_TYPES: int = 18
const HEARTS_AT := Vector2i(34, 5)
const HEARTS: int = 6
const EMPTY_HEART: int = 18
const FULL_HEART: int = 14
const YES_NO_AT := Vector2i(23, 13)
const YES_NO_WIDE: int = 7
const NONE: int = 4 ## The place of the move that is not learned.
const REMINDS: int = 11 ## From a tutor's sentences to the reminder's.
enum Say { WHICH, TEACH, GIVE_UP, LEARNED, FULL, POOF, LEARNED_LOUDLY, STOP, NOT_LEARNED, FORGET = 10 }
enum Entry { CLASS = 22, POWER, ACCURACY, PP, BATTLE, APPEAL, CONTEST, POWER_VALUE, ACCURACY_VALUE, PP_VALUE, CANCEL, DASHES }
const PALE := Vector2i(15, 14)
const DARK_INK := Vector2i(1, 2)
const LABELS: Array = [ ## Of the battles' half: the text, where, its colours.
	[Entry.CLASS, Rect2i(1, 0, 6, 2), PALE], [Entry.POWER, Rect2i(1, 2, 6, 2), PALE], [Entry.ACCURACY, Rect2i(1, 4, 8, 2), PALE], [Entry.PP, Rect2i(1, 6, 3, 2), DARK_INK],
]
const TITLE := Rect2i(19, 0, 11, 2)
const APPEAL := Rect2i(2, 2, 12, 2)
const POWER := Rect2i(13, 2, 3, 2)
const ACCURACY := Rect2i(13, 4, 3, 2)
const PP := Rect2i(11, 6, 5, 2)
const BATTLE_TEXT := Rect2i(1, 8, 15, 10)
const CONTEST_TEXT := Rect2i(1, 9, 15, 6)
const NAMES := Rect2i(21, 3, 11, 14)

var state: Gen4State
var talk: Gen4Talk
var _mon: Dictionary
var _moves: Array[int] = []
var _texts: PackedStringArray
var _first_text: int
var _contest: bool = false
var _list: Gen4List
var _shown: Array[Gen4Window] = [] ## About the move under the cursor.
var _plates: Array[Gen4Sprite] = []
var _class: Gen4Sprite
var _selector: Gen4Sprite
var _sides: Array[Gen4Sprite] = []
var _ups: Array[Gen4Sprite] = [] ## The arrows up and down.


## The screen of the game being played, [param reminds] telling the reminder from a tutor.
static func for_game(game_data: GameData, game_state: Gen4State, mon: Dictionary, moves: Array, reminds: bool) -> Gen4Page:
	if Gen4Layout.family(game_data.id) == &"heartgold":
		return Gen4HeartGoldReminderPage.new(game_data, game_state, mon, moves, reminds)
	return Gen4ReminderPage.new(game_data, game_state, mon, moves, reminds)


func _init(game_data: GameData, game_state: Gen4State, mon: Dictionary, moves: Array, reminds: bool) -> void:
	super(game_data)
	state = game_state
	_mon = mon
	_moves.assign(moves)
	_texts = data.gen4_text(BANKS[Gen4Layout.family(data.id)])
	_first_text = REMINDS if reminds else 0
	top.layer(PICTURE_LAYER).resize(64, 32)
	top.layer(PICTURE_LAYER).load_tiles(files, ARCHIVE, 10)
	top.layer(PICTURE_LAYER).load_map(files, ARCHIVE, 11)
	top.colours.load(files, ARCHIVE, 12)
	top.sprite_colours.load(files, ARCHIVE, 9, 0, 2)
	Gen4TypeIcons.load_colours(top.sprite_colours, data, PLATE_ROW)
	talk = Gen4Talk.new(self, state.options)
	talk.layer = FRAME_LAYER
	talk.menu_colours = Gen4Font.battle_colours(data)
	talk.call_sounds = {3: {"kind": "sound", "id": &"SEQ_SE_DP_KON"}, 4: {"kind": "fanfare", "id": &"SEQ_FANFA1"}}
	_open_sprites()
	var rows: Array = _moves.map(func(move: int) -> Array: return [String(data.move(move)["name"]), move])
	_list = Gen4List.new(top.window(TEXT_LAYER, NAMES, TEXT_ROW), Gen4Font.of(data), rows + [[_texts[Entry.CANCEL], Gen4List.CANCEL]], ROWS)
	_list.window.colours(DARK_INK.x, DARK_INK.y, 0)
	_list.text_x = 2
	_list.cursor = ""
	_list.draw()
	_show_half()
	_show_arrows()
	fade(DARK, 0)


func _open_sprites() -> void:
	var arrows: Gen4Cells = Gen4Cells.open(files, ARCHIVE, 5, 4, 3)
	for side: int in 2:
		_sides.append(top.sprite(arrows, side, Vector2i([146, 246][side], 8), 2))
	var vertical: Gen4Cells = Gen4Cells.open(files, ARCHIVE, 8, 7, 6)
	for way: int in 2:
		_ups.append(top.sprite(vertical, way, Vector2i(196, [20, 140][way]), 2))
	_selector = top.sprite(Gen4Cells.open(files, ARCHIVE, 2, 1, 0), 0, Vector2i(196, FIRST_Y), 1)
	_class = top.sprite(Gen4TypeIcons.class_of_move(data, 0), 0, Vector2i(116, 8), 2)
	for row: int in ROWS:
		_plates.append(top.sprite(Gen4TypeIcons.type(data, 0), 0, Vector2i(152, FIRST_Y + LINE * row), 2, 1))


func step(pad: Gen4Pad) -> void:
	talk.step(pad)
	_go_on(pad)
	top.step_sprites()


# --- The conversation ------------------------------------------------------------------------------------------

func _run() -> void:
	while fading():
		await stepped
	while true:
		var move: int = await _pick()
		if move == Gen4List.CANCEL:
			if await _agrees(Say.GIVE_UP):
				break
			continue
		var known: int = (_mon["moves"] as Array).size()
		if known >= NONE:
			await _replace(move)
			return
		if await _agrees(Say.TEACH, move):
			await _say(Say.LEARNED, move)
			_learn(known, move)
			return
	leave({"learned": false})


func _replace(move: int) -> void: ## Until a known move is given up for [param move], or it is.
	while true:
		if await _agrees(Say.FULL, move):
			var slot: int = await _choose_old(move)
			while slot < NONE and not await _agrees(Say.FORGET, slot):
				slot = await _choose_old(move)
			if slot < NONE:
				await _say(Say.POOF, _mon["moves"][slot])
				await _say(Say.LEARNED_LOUDLY, move)
				_learn(slot, move)
				return
		if await _agrees(Say.STOP, move):
			await _say(Say.NOT_LEARNED, move)
			leave({"learned": false})
			return


func _learn(slot: int, move: int) -> void:
	if slot == (_mon["moves"] as Array).size():
		for key: String in ["moves", "pp", "pp_ups"]:
			_mon[key].append(0)
	Gen4Mon.replace_move(data, _mon, slot, move)
	leave({"learned": true})


func _pick() -> int:
	talk.say(_sentence(Say.WHICH), {"instant": true})
	_mark(true)
	while true:
		await stepped
		if _pad.hit(PokeButton.LEFT) or _pad.hit(PokeButton.RIGHT):
			sound(&"SEQ_SE_DP_DECIDE")
			_contest = not _contest
			_show_half()
			continue
		var chosen: int = _list.step(_pad)
		if _list.moved:
			sound(&"SEQ_SE_DP_DECIDE")
			_show_move()
			_mark(true)
		_show_arrows()
		if chosen != Gen4List.NOTHING:
			sound(&"SEQ_SE_DP_DECIDE")
			_mark(false)
			return chosen
	return Gen4List.CANCEL


func _choose_old(move: int) -> int:
	fade(0, DARK)
	await stepped
	while fading():
		await stepped
	var answer: Array[int] = []
	open(Gen4SummaryPage.open_for(data, state, {"list": [_mon], "locked": true, "move": move, "contests": true}), func(result: Dictionary) -> void: answer.append(int(result.get("slot", NONE))))
	while answer.is_empty():
		await stepped
	_show_sides(false)
	bottom.colours.load(files, Gen4SummaryMarks.ARCHIVE, Gen4SummaryButtons.Member.BACK_COLOURS, 0, 1) # The page sets none of its own there, and the summary's stays.
	fade(DARK, 0)
	while fading():
		await stepped
	return answer[0] if answer[0] >= 0 else NONE


func _agrees(sentence: Say, about: int = 0) -> bool: ## [param about]: the move, or for [constant Say.FORGET] the place of the one it takes.
	talk.say(_sentence(sentence, _mon["moves"][about] if sentence == Say.FORGET else about))
	await _quiet()
	talk.answer = Gen4List.NOTHING
	talk.yes_no(YES_NO_AT, YES_NO_WIDE)
	while talk.answer == Gen4List.NOTHING:
		await stepped
	return talk.answer == 1


func _say(sentence: Say, move: int) -> void:
	talk.say(_sentence(sentence, move))
	await _quiet()


func _quiet() -> void:
	await stepped
	while talk.printing():
		await stepped


func _sentence(number: Say, move: int = 0) -> String:
	var name_of: String = String(data.move(move)["name"]) if move != 0 else ""
	return Gen4Text.filled(_texts[_first_text + number], {0: name_of if number == Say.FORGET else String(_mon["nickname"]), 1: name_of})


# --- The picture -----------------------------------------------------------------------------------------------

func _mark(on: bool) -> void: ## The choice, bright while it can move.
	_selector.position.y = FIRST_Y + LINE * _list.at
	_selector.row = 0 if on else 1
	if on:
		_show_sides(true)
	else:
		for arrow: Gen4Sprite in _ups:
			arrow.visible = false


func _show_sides(on: bool) -> void: ## `MoveReminder_DrawSideArrows`: they stay through the questions until an old move was looked for.
	for arrow: Gen4Sprite in _sides:
		arrow.visible = on


func _show_arrows() -> void:
	_ups[0].visible = _list.top > 0
	_ups[1].visible = _list.top + ROWS < _list.rows.size()


func _show_half() -> void:
	top.layer(PICTURE_LAYER).scroll.x = CONTEST_AT if _contest else 0
	_show_move()


func _show_move() -> void:
	for window: Gen4Window in _shown:
		window.free()
	_shown = []
	for row: int in ROWS:
		var index: int = _list.top + row
		_plates[row].visible = index < _moves.size()
		if index < _moves.size():
			var shown: Dictionary = data.move(_moves[index])
			var type: int = int(shown["contest_type"]) + CONTEST_TYPES if _contest else int(shown["type"])
			_plates[row].show_cells(Gen4TypeIcons.type(data, type))
			_plates[row].row = PLATE_ROW + Gen4TypeIcons.row_of(data, type)
	_write(TITLE, _texts[Entry.CONTEST if _contest else Entry.BATTLE], PALE, true)
	var move: int = _list.value()
	_class.visible = not _contest and move != Gen4List.CANCEL
	if _contest:
		_show_appeal(move)
	elif move != Gen4List.CANCEL:
		_show_battle(data.move(move))


func _show_battle(move: Dictionary) -> void:
	for row: Array in LABELS:
		_write(row[1], _texts[row[0]], row[2])
	_write(POWER, _number(int(move["power"]), 2), DARK_INK, true)
	_write(ACCURACY, _number(int(move["accuracy"]), 1), DARK_INK, true)
	_write(PP, "%d/%d" % [move["pp"], move["pp"]], DARK_INK, true)
	_write(BATTLE_TEXT, String(move["description"]), DARK_INK)
	_class.show_cells(Gen4TypeIcons.class_of_move(data, int(move["class"])))
	_class.row = PLATE_ROW + Gen4TypeIcons.CLASS_ROWS[int(move["class"])]


func _show_appeal(move: int) -> void:
	var full: int = 0
	if move != Gen4List.CANCEL:
		var effect: int = int(data.move(move)["contest_effect"])
		full = Gen4SummaryRules.hearts(files, effect)
		_write(APPEAL, _texts[Entry.APPEAL], PALE, true)
		_write(CONTEST_TEXT, Gen4SummaryRules.contest_text(data, effect), DARK_INK)
	for heart: int in HEARTS:
		var tile: int = FULL_HEART if heart < full else EMPTY_HEART
		for part: int in 4:
			var at: Vector2i = HEARTS_AT + Vector2i(heart * 2 + part % 2, part / 2)
			var layer: Gen4Layer = top.layer(PICTURE_LAYER)
			layer.put_entry(at.x, at.y, layer.entries[at.y * layer.size.x + at.x] & 0xF000 | tile + part % 2 + part / 2 * 32)


func _number(value: int, least: int) -> String:
	return Gen4SummaryText.padded(value, 3) if value >= least else _texts[Entry.DASHES]


func _write(area: Rect2i, text: String, ink: Vector2i, centred: bool = false) -> void:
	var window: Gen4Window = top.window(TEXT_LAYER, area, TEXT_ROW)
	window.colours(ink.x, ink.y, 0)
	if centred:
		window.write_centred(Gen4Font.of(data), text)
	else:
		window.write(Gen4Font.of(data), text)
	_shown.append(window)
