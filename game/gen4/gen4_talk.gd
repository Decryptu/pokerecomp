class_name Gen4Talk
extends RefCounted

## What scripts put over the top screen of the page they run on: the message box, signposts,
## choices, and the money or coins beside them.

const LAYER: int = 3
const BOX := Rect2i(2, 19, 27, 4) ## `FieldMessage_AddWindow`.
const SIGN := Rect2i(9, 19, 20, 4) ## Of a signpost with a picture.
const SIGN_HIDDEN: int = 48 ## Pixels under the screen, crossed [constant SIGN_PACE] a step.
const SIGN_INK := Vector2i(2, 10) ## Of Johto's signposts, in their own palette.
const SIGN_PACE: int = 16
const LIST_ROWS: int = 8 ## `LIST_MENU_MAX_DISPLAY`.
const CHOICE_MARGIN: int = 12
const CHOICE_WAIT: int = 3
const DIAL_PACE: int = 8 ## Steps; sixteen VBlanks.
const MONEY_SIZE := Vector2i(10, 4)
const PLACES: Dictionary[bool, int] = {true: 5, false: 6} ## Of a count, and of a sum.
const CALL_WAITS: Dictionary = {1: &"effect", 2: &"fanfare", 5: &"effect"} ## What a text stops for at its `{WAIT n}`.
const COINS_SIZE := Vector2i(10, 2)
const COUNTS: Dictionary = { ## The menu entries bank's rows, by family.
	&"coins": {&"diamond": 197, &"platinum": 197, &"heartgold": 193}, &"points": {&"diamond": 230, &"platinum": 230, &"heartgold": 220},
}
const MONEY: Dictionary = {&"diamond": [488, 18], &"platinum": [543, 18], &"heartgold": [435, 30]} ## The bank, and the entry before the amount's.
const SAVE_INFO: Dictionary = {&"diamond": 483, &"platinum": 534}
const SAVE_INFO_AREA := Rect2i(1, 1, 13, 10)

var page: Gen4Page
var layer: int = LAYER
var speed: int = 1 ## `Options_TextSpeed`.
var box_style: int = 0
var corners: int = 0 ## [member Gen4Window.corners] of the message box,
var colours := PackedByteArray() ## and its text's palette where it is not the field's.
var menu_colours := PackedByteArray() ## That of YES and NO where they are not in the menus' own.
var answer: int = Gen4List.NOTHING ## A choice's, once made; [constant Gen4List.CANCEL] for B.
var left_at := Vector2i.ZERO ## Of the last list: its first row and the cursor's, for the next time it opens.
var call_sounds: Dictionary = {} ## The row for [member Gen4Page.sounds] that a `{WAIT n}` plays, by its number.
var _box: Gen4Window
var _blink: Gen4IndicatorBlink
var _printer: Gen4Printer
var _sign: bool = false
var _sliding: int = 0 ## 1 as a signpost comes up, -1 as it goes.
var _menu: Gen4Menu
var _list: Gen4List
var _can_cancel: bool = true
var _choice_wait: int = 0
var _helps: Array = [] ## A text for the message box by row, or "".
var _dial: int = -1
var _purses: Dictionary = {}


func _init(over: Gen4Page, options: Dictionary) -> void:
	page = over
	speed = Gen4Printer.SPEEDS[clampi(int(options.get("text_speed", 1)), 0, 2)]
	box_style = int(options.get("frame", 0))


func boxed() -> bool: ## A message box is up, a sign included.
	return _box != null


func open_box() -> void: ## The empty message box, ready for a text.
	if _box == null or _sign:
		close_box()
		_box = page.text_window(page.top, layer, BOX)
		_box.palette.put(Gen4Font.battle_colours(page.data) if colours.is_empty() else colours) # `FieldMessage_LoadTextPalettes`
		_box.corners = corners
		_box.frame(page.data, Gen4Window.Frame.MESSAGE, box_style)
		_blink = Gen4IndicatorBlink.new(_box.palette)
	_printer = null
	_box.fill(Gen4Font.PAPER)


func dim(sixteenths: int) -> void: ## The message box with its text and frame, so much of the way to black; its mark no longer flashes.
	if _box != null:
		if not _box.dimmed():
			_blink.stop()
		_box.dim(sixteenths)


func say(text: String, how: Dictionary = {}) -> void: ## [param how]: `instant`, `delay` in ticks a letter, `font`, `auto` to go past its own stops and `fixed` where a button cannot hurry it.
	if _box == null:
		open_box()
	if _sign and Gen4Layout.family(page.data.id) == &"heartgold":
		_box.colours(SIGN_INK.x, SIGN_INK.y, Gen4Font.PAPER)
	else:
		_box.colours(Gen4Font.INK, Gen4Font.SHADOW, Gen4Font.PAPER)
	_box.arrow(-1)
	_box.fill(Gen4Font.PAPER)
	_printer = Gen4Printer.new(_box, Gen4Font.of(page.data, int(how.get("font", Gen4Font.MESSAGE))), text)
	_printer.speed = int(how.get("delay", speed))
	_printer.auto = bool(how.get("auto", false))
	_printer.hurry = not bool(how.get("fixed", false))
	if bool(how.get("instant", false)):
		_printer.finish()


func printing() -> bool:
	return _printer != null and not _printer.done


func hush() -> void: ## The text stops where it is.
	_printer = null


func sign(kind: int, picture: int) -> void: ## A signpost, still under the screen: [method slide] brings it up.
	close_box()
	_sign = true
	_box = page.text_window(page.top, layer, SIGN if kind < 2 else BOX)
	_box.fill(Gen4Font.PAPER)
	_box.sign_frame(page.data, kind, picture)
	_box.position.y += SIGN_HIDDEN


func slide(up: bool) -> void:
	_sliding = 1 if up else -1


func close_box() -> void:
	_drop(_box)
	_box = null
	_printer = null
	_blink = null
	_sign = false
	_sliding = 0
	_dial = -1


func wait_mark(on: bool) -> void: ## `Window_AddWaitDial`.
	_dial = 0 if on else -1
	if not on and _box != null:
		_box.arrow(-1)


func yes_no(corner := Vector2i(25, 13), wide: int = 6, at: int = 0) -> void:
	_ask()
	_menu = Gen4Menu.yes_no(page.top, page.data, layer, corner, wide)
	if not menu_colours.is_empty():
		_menu.window.palette.put(menu_colours)
	if at != 0:
		_menu.at = at
		_menu.draw()


func choose(rows: Array, how: Dictionary = {}) -> void: ## [param how]: `x`, `y`, `at`, `cancel`, `wide`, `across`; `right` and `bottom` anchor the window by those sides. With `list`, more rows than fit scroll and `helps` are read in the message box.
	_ask()
	_can_cancel = bool(how.get("cancel", true))
	var font: Gen4Font = Gen4Font.of(page.data)
	var letters_only: bool = Gen4Layout.family(page.data.id) == &"heartgold" ## Its menus do not reckon with a second column.
	var widest: int = 0
	for row: Array in rows:
		widest = maxi(widest, font.text_width(row[0]) if letters_only else font.row_width(row[0]))
	var across: int = int(how.get("across", 1))
	var wide: int = int(how.get("wide", 0))
	if wide == 0:
		wide = ceili((widest + CHOICE_MARGIN) * across / 8.0)
	var listed: bool = bool(how.get("list", false))
	var down: int = mini(rows.size(), LIST_ROWS) if listed else ceili(float(rows.size()) / across)
	var corner := Vector2i(int(how.get("x", 1)) - (wide if how.get("right", false) else 0), int(how.get("y", 1)) - (down * 2 if how.get("bottom", false) else 0))
	if not listed:
		_menu = Gen4Menu.open(page.top, page.data, layer, rows, corner, wide, across)
		_menu.at = clampi(int(how.get("at", 0)), 0, rows.size() - 1)
		_menu.draw()
		return
	var window: Gen4Window = page.text_window(page.top, layer, Rect2i(corner, Vector2i(wide, down * 2)))
	window.frame(page.data, Gen4Window.Frame.SYSTEM)
	var top: int = int(how.get("top", 0))
	_list = Gen4List.new(window, font, rows, LIST_ROWS, Vector2i(top, int(how.get("at", 0))))
	_list.pager = Gen4List.Pager.PAD
	_list.cursor_x = 2
	_list.header_x = 1
	_list.first_y = 1
	_list.draw()
	_helps = how.get("helps", [])
	_help()


func _ask() -> void:
	close_choice()
	answer = Gen4List.NOTHING
	_can_cancel = true
	_choice_wait = CHOICE_WAIT


func close_choice() -> void:
	if _menu != null:
		_menu.close()
	if _list != null:
		_drop(_list.window)
	_menu = null
	_list = null
	_helps = []


func purse(kind: StringName, corner: Vector2i, amount: int) -> void: ## `&"coins"`, `&"points"`, or a sum of money: `&"money"`, `&"savings"`, `&"athlete_points"`; the same call again changes the amount.
	var texts: Array = MONEY[Gen4Layout.family(page.data.id)]
	var bank: PackedStringArray = page.data.gen4_text(texts[0])
	var font: Gen4Font = Gen4Font.of(page.data)
	var window: Gen4Window = _purses.get(kind)
	if window == null:
		window = page.text_window(page.top, layer, Rect2i(corner, COINS_SIZE if COUNTS.has(kind) else MONEY_SIZE))
		window.frame(page.data, Gen4Window.Frame.SYSTEM)
		_purses[kind] = window
	window.fill(Gen4Font.PAPER)
	if not COUNTS.has(kind):
		window.write(font, bank[texts[1]])
		window.write_right(font, Gen4Text.filled(bank[texts[1] + 1], {0: Gen4SummaryText.padded(amount, PLACES[false])}), window.tiles.x * Nds2d.TILE, Gen4Font.HEIGHT)
	else:
		var entries: PackedStringArray = page.data.gen4_text(Gen4Records.YES_NO[Gen4Layout.family(page.data.id)][0])
		window.write_right(font, Gen4Text.filled(entries[COUNTS[kind][Gen4Layout.family(page.data.id)]], {0: Gen4SummaryText.padded(amount, PLACES[true])}), window.tiles.x * Nds2d.TILE)


func save_info(state: Gen4State, place_text: String) -> void: ## `SaveInfoWindow_Draw`: what the slot holds, beside the question. [method close_purse] with `&"save"` takes it away.
	close_purse(&"save")
	var texts: PackedStringArray = page.data.gen4_text(SAVE_INFO[Gen4Layout.family(page.data.id)])
	var font: Gen4Font = Gen4Font.of(page.data)
	var told: int = Gen4FieldRecords.told(page.files, state, Gen4Layout.family(page.data.id))
	var rows: Array = [[texts[1], state.player_name], [texts[2], str(state.badge_count())]]
	if told > 0:
		rows.append([texts[3], str(told)])
	rows.append([texts[4], "%d:%02d" % [state.play_seconds / 3600, state.play_seconds / 60 % 60]])
	var window: Gen4Window = page.text_window(page.top, layer, Rect2i(SAVE_INFO_AREA.position, Vector2i(SAVE_INFO_AREA.size.x, rows.size() * 2 + 2)))
	window.fill(Gen4Font.PAPER)
	window.frame(page.data, Gen4Window.Frame.SYSTEM)
	window.write(font, Gen4Text.filled(texts[0], {0: place_text}))
	for index: int in rows.size():
		window.write(font, rows[index][0], 0, (index + 1) * Gen4Font.HEIGHT)
		window.write_right(font, rows[index][1], window.tiles.x * Nds2d.TILE, (index + 1) * Gen4Font.HEIGHT)
	_purses[&"save"] = window


func note(kind: StringName, area: Rect2i, lines: Array) -> void: ## A small window of its own, [param lines] being `[text, Vector2i]`. [method close_purse] takes it away.
	close_purse(kind)
	var window: Gen4Window = page.text_window(page.top, layer, area)
	window.frame(page.data, Gen4Window.Frame.SYSTEM)
	window.fill(Gen4Font.PAPER)
	for line: Array in lines:
		window.write(Gen4Font.of(page.data), line[0], line[1].x, line[1].y)
	_purses[kind] = window


func close_purse(kind: StringName) -> void:
	_drop(_purses.get(kind))
	_purses.erase(kind)


func busy() -> bool: ## A text is being printed, a signpost moves or a choice is open.
	return _sliding != 0 or _printer != null and not _printer.done or _menu != null or _list != null


func step(pad: Gen4Pad) -> void:
	if _sliding != 0:
		_slide()
	if _blink != null and not _box.dimmed():
		_blink.step()
	if _printer != null and not _printer.done:
		if CALL_WAITS.has(_printer.call) and not call_sounds.is_empty() and page.playing(CALL_WAITS[_printer.call]):
			return
		_printer.step(pad)
		if _printer.pressed:
			page.sound(&"SEQ_SE_DP_SELECT")
		if call_sounds.has(_printer.call):
			page.sounds.append(call_sounds[_printer.call])
	if _dial >= 0 and _box != null:
		if _dial % DIAL_PACE == 0:
			_box.dial(_dial / DIAL_PACE)
		_dial += 1
	if _choice_wait > 0:
		_choice_wait -= 1
	elif _menu != null:
		_decide(_menu.step(pad), false)
	elif _list != null:
		_decide(_list.step(pad), _list.moved)


func _slide() -> void:
	var rest: int = (SIGN if _box.tiles.x == SIGN.size.x else BOX).position.y * Nds2d.TILE
	_box.position.y = clampi(int(_box.position.y) - _sliding * SIGN_PACE, rest, rest + SIGN_HIDDEN)
	if _sliding > 0 and int(_box.position.y) == rest:
		_sliding = 0
	elif _sliding < 0 and int(_box.position.y) == rest + SIGN_HIDDEN:
		close_box()


func _decide(value: int, moved: bool) -> void:
	if moved or _menu != null and _menu.heard and value == Gen4List.NOTHING:
		page.sound(&"SEQ_SE_DP_SELECT")
		_help()
	if value == Gen4List.NOTHING or value == Gen4List.CANCEL and not _can_cancel:
		return
	page.sound(&"SEQ_SE_DP_SELECT")
	answer = value
	if _list != null:
		left_at = Vector2i(_list.top, _list.at)
	close_choice()


func _help() -> void:
	var text: String = _helps[_list.index()] if _list != null and _list.index() < _helps.size() else ""
	if text != "":
		say(text, {"instant": true})


func close() -> void:
	close_choice()
	close_box()
	for kind: StringName in _purses.keys():
		close_purse(kind)


static func _drop(window: Variant) -> void:
	if is_instance_valid(window):
		(window as Node).get_parent().remove_child(window)
		(window as Node).free()
