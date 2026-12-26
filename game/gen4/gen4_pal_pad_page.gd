class_name Gen4PalPadPage
extends Gen4Page

## The Pal Pad of Diamond, Pearl and Platinum (`overlay55`, `overlay064/ov64_0222DCE0.c`): its menu, the entry of a
## friend's code and the player's own. The friends are [Gen4PalPadRoster]'s, and one of them [Gen4PalPadCard]'s.

enum Choice { ROSTER, REGISTER, OWN, LEAVE }
const ARCHIVE: StringName = &"wifinote"
const SHAPES: Dictionary = { ## Backgrounds, archive members, palette rows, texts and sounds; `own` is where the player's code is told, and how wide; `rest` the steps an empty page is seen for, between two.
	&"platinum": {
		"bank": 675, "back": 0, "plates": 2, "text": 3, "front": 1, "title": 1, "colours": 0, "tiles": 18, "back_map": 12, "low_tiles": 13, "low_map": 14,
		"menu_map": 1, "own_map": 11, "cells": [15, 16, 17], "text_row": 7, "title_ink": Vector2i(15, 2), "title_wide": 24,
		"menu": [Vector3i(20, 40, 208), Vector3i(20, 80, 208), Vector3i(20, 120, 208), Vector3i(24, 160, 208)],
		"decide": &"SEQ_SE_DP_DECIDE", "move": &"SEQ_SE_DP_BUTTON3", "rest": 5, "unmet": 56, "their_code": 55, "delete": 52,
		"full": 53, "confirm": 49, "wrong": 50, "there": 54, "own_title": 46, "own_told": 47, "own_code": 51, "own": [Vector3i(40, 104, 184), Vector3i(72, 64, 120)],
	},
	&"diamond": {
		"bank": 593, "back": 0, "plates": 1, "text": 3, "front": 2, "title": 3, "colours": 3, "tiles": 2, "back_map": 8, "low_tiles": 10, "low_map": 11,
		"menu_map": 4, "own_map": 7, "cells": [9, 1, 0], "text_row": 13, "title_ink": Vector2i(15, 14), "title_wide": 20,
		"menu": [Vector3i(56, 41, 144), Vector3i(56, 81, 144), Vector3i(56, 121, 144), Vector3i(56, 161, 144)],
		"decide": CONFIRM, "move": CONFIRM, "rest": 0, "unmet": 32, "their_code": 31, "delete": 28,
		"full": 29, "confirm": 25, "wrong": 26, "there": 30, "own_title": 22, "own_told": 23, "own_code": 27, "own": [Vector3i(48, 104, 168), Vector3i(72, 64, 112)],
	},
	&"heartgold": {
		"archive": &"a/0/8/5", "bank": 779, "back": 0, "plates": 2, "text": 3, "front": 1, "title": 1, "colours": 5, "tiles": 7, "back_map": 10, "low_tiles": 6, "low_map": 8,
		"menu_map": 11, "own_map": 14, "cells": [1, 2, 3], "text_row": 11, "title_ink": Vector2i(15, 2), "title_wide": 24,
		"menu": [Vector3i(32, 40, 192), Vector3i(32, 80, 192), Vector3i(32, 120, 192), Vector3i(32, 160, 192)],
		"decide": &"SEQ_SE_DP_DECIDE", "move": &"SEQ_SE_DP_BUTTON3", "rest": 5, "unmet": 61, "their_code": 60, "delete": 57,
		"full": 58, "confirm": 55, "wrong": 56, "there": 59, "own_title": 50, "own_told": 53, "own_code": 52, "own": [Vector3i(32, 88, 192), Vector3i(72, 48, 112)],
	},
}
const ROWS: Vector2i = Vector2i(7, 5) ## Of the palette file: for the top screen's backgrounds, and for the bottom one's and the sprites.
const PLATE := Rect2i(2, 4, 28, 4) ## Of the menu, five tiles apart.
const PLATES_APART: int = 5
const MESSAGE := Rect2i(2, 19, 27, 4)
const INK := Vector2i(1, 2)
const GENDER_INKS: Array[Vector2i] = [Vector2i(5, 6), Vector2i(3, 4), INK]
const ARROWS: Array[Vector2i] = [Vector2i(6, 98), Vector2i(249, 98)]
const CIRCLE: int = 16 ## `FADE_TYPE_CIRCLE_OUT`, and `_IN` with it.
const CONFIRM: StringName = &"SEQ_SE_DP_SELECT"

var state: Gen4State
var friends: Gen4Friends
var clock := Gen4StorageClock.new()
var pad := Gen4Pad.new() ## This step's.
var shape: Dictionary
var sheet: Gen4Surface ## The screen it is on.
var archive: StringName
var board: Gen4Window ## All that is written on the page itself.
var cells: Gen4Cells
var _texts: PackedStringArray
var _title: Gen4Window
var _box: Gen4Window
var _printers: Array[Gen4Printer] = [null, null] ## The title's and the message's.
var _arrows: Array[Gen4Sprite] = []
var _began: bool = false


static func for_game(game_data: GameData, game_state: Gen4State) -> Gen4PalPadPage:
	match Gen4Layout.family(game_data.id):
		&"diamond": return Gen4PalPadFirst.new(game_data, game_state)
		&"heartgold": return Gen4HeartGoldPalPadPage.new(game_data, game_state)
	return Gen4PalPadPage.new(game_data, game_state)


func _init(game_data: GameData, game_state: Gen4State) -> void:
	super(game_data)
	state = game_state
	friends = Gen4Friends.new(state, family())
	shape = SHAPES[family()]
	sheet = _sheet()
	archive = shape.get("archive", ARCHIVE)
	_texts = data.gen4_text(shape["bank"])
	set_up()
	top.brightness = DARK
	bottom.brightness = DARK


func _sheet() -> Gen4Surface:
	return top


func family() -> StringName:
	return Gen4Layout.family(data.id)


func step(now: Gen4Pad) -> void:
	pad = now
	if _began:
		clock.step()
	else:
		_began = true
		_run()
	for printer: Gen4Printer in _printers:
		if printer != null and not printer.done:
			printer.step(pad)
	sheet.step_sprites()


func close() -> void:
	clock.stop()
	super()


func _run() -> void:
	var at: Choice = Choice.ROSTER
	_open_menu(at)
	await uncover()
	while true:
		at = await _choose(at)
		match at:
			Choice.LEAVE: break
			Choice.REGISTER:
				await _register()
				at = _after(at)
				_mark(at)
			_:
				wipe_page()
				await clock.steps(shape["rest"])
				if at == Choice.ROSTER:
					await _roster()
				else:
					await _own_code()
				await clock.steps(shape["rest"])
				at = _after(at)
				_open_menu(at)
	await cover()
	finish()


func _after(at: Choice) -> Choice: ## Where the menu's cursor is once something was done.
	return at


# --- What the pages share -------------------------------------------------------------------------------------------

func set_up() -> void: ## All but the page itself.
	top.colours.load(files, ARCHIVE, shape["colours"], 0, ROWS.x)
	top.colours.load(files, &"font", Gen4Font.TEXT_COLOURS_ELSEWHERE + 1, shape["text_row"], 1)
	for number: int in [shape["back"], shape["plates"]]:
		top.layer(number).load_tiles(files, ARCHIVE, shape["tiles"])
	top.layer(shape["back"]).load_map(files, ARCHIVE, shape["back_map"])
	top.layer(shape["plates"]).resize(64, 32)
	for place: Array in [["back", 3], ["plates", 2], ["text", 1], ["front", 0]]:
		top.set_priority(shape[place[0]], place[1])
	bottom.colours.load(files, ARCHIVE, shape["colours"], 0, ROWS.y)
	bottom.layer(0).load_tiles(files, ARCHIVE, shape["low_tiles"])
	bottom.layer(0).load_map(files, ARCHIVE, shape["low_map"])
	top.sprite_colours.load(files, ARCHIVE, shape["colours"], 0, ROWS.y)
	cells = Gen4Cells.open(files, ARCHIVE, shape["cells"][0], shape["cells"][1], shape["cells"][2])
	board = add_board()
	_title = top.window(shape["title"], Rect2i(1, 0, shape["title_wide"], 3), shape["text_row"])
	_arrows = []
	for side: int in ARROWS.size():
		var arrow: Gen4Sprite = top.sprite(cells, side, ARROWS[side], 0, 8)
		arrow.speed = Gen4Sprite.SPEED
		_arrows.append(arrow)
	show_arrows(false)


func add_board(column: int = 0) -> Gen4Window:
	var out: Gen4Window = sheet.window(shape["text"], Rect2i(column, 0, 32, 24), shape["text_row"])
	out.colours(INK.x, INK.y, 0)
	out.fill(0)
	return out


func show_map(member: int, column: int = 0) -> void:
	var map: Dictionary = pieces(member)
	sheet.layer(shape["plates"]).copy_map(map["entries"], map["width"], Rect2i(0, 0, map["width"], int(map["height"])), Vector2i(column, 0))


func pieces(member: int) -> Dictionary:
	return Nds2d.screen(files.unpacked(archive, member))


func text(entry: int, slots: Dictionary = {}) -> String:
	return Gen4Text.filled(_texts[entry], slots)


func in_code(number: int, name: String = "") -> Dictionary: ## The slots of a text with a friend's code.
	var groups: PackedStringArray = Gen4Friends.groups_of(number)
	return {0: name, 1: groups[0], 2: groups[1], 3: groups[2]}


func write(words: String, place: Vector3i, inks: Vector2i = INK) -> void: ## In the middle of as many pixels as [param place] has for its `z`.
	var font: Gen4Font = letters()
	board.colours(inks.x, inks.y, 0)
	board.write(font, words, place.x + (place.z - font.text_width(words)) / 2, place.y)


func letters() -> Gen4Font: ## What the plates are written in.
	return Gen4Font.of(data)


func inks_of(friend: int) -> Vector2i: ## A boy's name is blue, a girl's red, and that of who was not met grey.
	return GENDER_INKS[mini(friends.value(friend, "gender"), Gen4Friends.UNMET)]


func look_class(friend: int) -> int: ## The trainers' class of the look they went by (`Appearance_GetData`).
	var looks: Array = Gen4ScriptNames.LOOKS[mini(friends.value(friend, "gender"), 1)]
	var look: int = friends.value(friend, "look")
	return Gen4ScriptNames.LOOK_CLASSES[look if look in looks else int(looks[0])]


func portrait(friend: int) -> Array: ## As [method Gen4Pics.trainer] answers.
	return Gen4Pics.trainer(data, look_class(friend))


func dated(friend: int) -> Dictionary: ## The slots of a text with the day of the last meeting.
	var months: PackedStringArray = data.gen4_text(Gen4TrainerCasePage.MONTHS[family()])
	return {0: friends.value(friend, "year"), 1: months[clampi(friends.value(friend, "month") - 1, 0, months.size() - 1)], 2: friends.value(friend, "day")}


func title(entry: int, slots: Dictionary = {}) -> void: ## A letter on each step.
	_title.fill(0)
	var inks: Vector2i = shape["title_ink"]
	_title.colours(inks.x, inks.y, 0)
	_printers[0] = Gen4Printer.new(_title, Gen4Font.of(data, Gen4Font.MESSAGE), text(entry, slots), Vector2i(0, 4))
	_printers[0].hurry = false


func wipe_page() -> void: ## Nothing but the backdrop is left.
	_printers[0] = null
	_title.fill(0)
	board.fill(0)
	sheet.layer(shape["plates"]).clear()


func show_arrows(on: bool) -> void:
	for arrow: Gen4Sprite in _arrows:
		arrow.visible = on


func hold_arrows(still: bool) -> void:
	for arrow: Gen4Sprite in _arrows:
		arrow.playing = not still


func say(entry: int, slots: Dictionary = {}, at_once: bool = false) -> void: ## Until all of it is there.
	hush()
	_box = sheet.window(shape["front"], MESSAGE, shape["text_row"])
	_box.frame(data, Gen4Window.Frame.MESSAGE, state.options["frame"])
	_box.fill(Gen4Font.PAPER)
	var printer := Gen4Printer.new(_box, Gen4Font.of(data, Gen4Font.MESSAGE), text(entry, slots))
	printer.speed = Gen4Printer.SPEEDS[state.options["text_speed"]]
	if at_once:
		printer.finish()
	_printers[1] = printer
	await clock.until(func() -> bool: return printer.done)


func hush() -> void:
	_printers[1] = null
	if _box != null:
		_box.get_parent().remove_child(_box)
		_box.queue_free()
		_box = null


func agree(_on_no: bool = false) -> bool: ## YES or NO, over the message.
	var menu: Gen4Menu = Gen4Menu.yes_no(sheet, data, shape["front"])
	menu.colour_from(sheet, shape["text_row"])
	var answer: int = Gen4Menu.NOTHING
	while answer == Gen4Menu.NOTHING:
		await clock.stepped
		answer = menu.step(pad)
		if menu.heard:
			sound(CONFIRM)
	menu.close()
	return answer == 1


func cover() -> void:
	wipe(true, CIRCLE)
	await _still()


func uncover() -> void:
	wipe(false, CIRCLE)
	await _still()


func _still() -> void:
	while fading():
		await clock.stepped


func visit(page: Gen4Page) -> Dictionary: ## Another page over this one, and what it answers.
	var answers: Array[Dictionary] = []
	open(page, func(answer: Dictionary) -> void: answers.append(answer))
	while answers.is_empty():
		await clock.stepped
	return answers[0]


func away() -> void: ## Before another page: everything is made anew after it.
	await cover()
	_printers = [null, null]
	_box = null
	top.clear()
	bottom.clear()


# --- The menu -------------------------------------------------------------------------------------------------------

func _open_menu(at: Choice) -> void:
	title(0)
	show_map(shape["menu_map"])
	for choice: int in Choice.size():
		write(text(choice + 1, {0: state.player_name}), shape["menu"][choice])
	_mark(at)


func _mark(at: Choice) -> void:
	for choice: int in Choice.size():
		sheet.layer(shape["plates"]).repaint(Rect2i(PLATE.position + Vector2i(0, choice * PLATES_APART), PLATE.size), int(choice == at))


func _choose(at: Choice) -> Choice:
	while true:
		await clock.stepped
		if pad.hit(PokeButton.A) or pad.hit(PokeButton.B):
			sound(shape["decide"])
			return at if pad.hit(PokeButton.A) else Choice.LEAVE
		var way: int = int(pad.again(PokeButton.DOWN)) - int(pad.again(PokeButton.UP))
		var next: int = clampi(at + way, 0, Choice.size() - 1)
		if next != at:
			at = next as Choice
			sound(shape["move"])
			_mark(at)
	return at


func _refuse(entry: int, slots: Dictionary = {}) -> void:
	await say(entry, slots)
	await clock.until(_passes)
	hush()


func _passes() -> bool: ## What a message that refuses something is left by.
	return pad.hit(PokeButton.A)


func _register() -> void: ## A name first, then the code.
	if friends.known().size() == Gen4Friends.MOST:
		await _refuse(shape["full"])
		return
	await away()
	var name: String = (await visit(Gen4NamingPage.new(data, state, Gen4NamingPage.Kind.FRIEND))).get("name", "")
	var number: int = await _ask_code() if name != "" else -1
	set_up()
	_open_menu(Choice.REGISTER)
	await uncover()
	if number < 0:
		return
	await say(shape["confirm"], in_code(number, name))
	var told: Gen4Friends.Told = friends.register(number, name) if await agree() else Gen4Friends.Told.NEW
	match told:
		Gen4Friends.Told.WRONG: await _refuse(shape["wrong"], in_code(number, name))
		Gen4Friends.Told.KNOWN: await _refuse(shape["there"], in_code(number, name))
		_: hush()


func _ask_code() -> int:
	return int((await visit(Gen4CodePage.new(data, state))).get("code", -1))


func _roster() -> void:
	await Gen4PalPadRoster.new(self).run()


# --- The player's own code --------------------------------------------------------------------------------------------

func _own_code() -> void:
	_tell_own_code()
	await clock.until(func() -> bool: return pad.hit(PokeButton.A) or pad.hit(PokeButton.B))
	sound(shape["decide"])
	wipe_page()


func _tell_own_code() -> void: ## Who never went online has none, and is told so.
	var number: int = friends.own_code()
	title(shape["own_title"], {0: state.player_name})
	show_map(shape["own_map"])
	var told: String = text(int(shape["own_told"]) + int(number == 0))
	var place: Vector3i = shape["own"][0]
	var wide: int = 0
	for line: String in told.split("\n"):
		wide = maxi(wide, Gen4Font.of(data).text_width(line))
	board.colours(INK.x, INK.y, 0)
	board.write(Gen4Font.of(data), told, place.x + (place.z - wide) / 2, place.y)
	if number != 0:
		write(text(shape["own_code"], in_code(number)), shape["own"][1])
