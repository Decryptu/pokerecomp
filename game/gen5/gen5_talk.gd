class_name Gen5Talk
extends RefCounted

## What scripts put over the top screen of the page they run on: speech balloons with a tail to
## whoever speaks, plain and system messages, signs, plaques, choices and small windows beside them.

enum Kind { NONE, BALLOON, PLAIN, SYSTEM, SIGN, PLAQUE }
enum Place { AUTO, TOP, BOTTOM, TOP_LEFT, BOTTOM_LEFT, TOP_RIGHT, BOTTOM_RIGHT } ## A script's own numbers.
const TALK_LAYER: int = 1
const SYSTEM_LAYER: int = 2
const TOP_BOX := Rect2i(1, 1, 30, 4)
const BOTTOM_BOX := Rect2i(1, 19, 30, 4)
const TEXT_X: int = 8
const CLOSING: int = 5 ## Steps a balloon stays without its tail.
const SHAKE: int = 8
const SIGN_BOX := Rect2i(2, 19, 28, 4)
const SIGN_HIDDEN: int = 48
const SIGN_PACE: int = 12
const SIGN_ROLL: int = 4
const PLAQUE_MARGIN: int = 4
const NOTE_X: int = 2
const TAIL_COLUMNS: Array[int] = [80, 128, 176] ## The screen's columns that the tail's end is chosen by.
const TAIL_ENDS: Array[Array] = [ ## By the speaker's half of the screen, then column: units right of, above and towards the camera from them.
	[Vector3(0, 16, -8), Vector3(-8, 12, -8), Vector3(8, 12, -8), Vector3(0, 16, -8)],
	[Vector3(0, 12, -8), Vector3(-8, 12, -8), Vector3(8, 12, -8), Vector3(0, 12, 8)],
]
const PURSE_SIZE := Vector2i(9, 2)
const YES_NO: Array[int] = [233, 440] ## The bank, by pair.
const EVENTS: Dictionary[int, StringName] = {3: &"SEQ_SE_KON"}
const WAIT_SOUND: int = 6 ## The text goes on once nothing is heard.
const NOTHING: int = Gen4List.NOTHING
const CANCEL: int = Gen4List.CANCEL

var page: Gen4Page
var speed: int = 1 ## The option's.
var ticks: int = 1 ## Of a text in a step: two on the pages that the games move at every vertical blank.
var text_x: int = TEXT_X
var by_touch: bool = false ## The pen turns pages too.
var system_style: int = 0 ## The colours of the box around a system message.
var auto: bool = false ## Texts go past their own stops, at the middle speed.
var speaker := Vector2(128, 96) ## Where the tail points to on the screen; to be kept up to date while the speaker or the camera moves.
var answer: int = NOTHING ## A choice's, once made; [constant CANCEL] for B.
var left_at := Vector2i.ZERO ## Of the last list: its first row and the cursor's.
var kind: Kind = Kind.NONE
var place: Place = Place.BOTTOM ## Of the window on show, an automatic one decided.
var _box: Gen5Window
var _balloon: Gen5Balloon
var _printer: Gen5Printer
var _text: String = ""
var _font: Gen4Font
var _closing: int = 0
var _shake: int = 0
var _dark: bool = false ## The last window was a system one, whose colours choices take.
var _lines: PackedStringArray = [] ## Of a sign, two a page.
var _page: int = 0
var _roll: int = -1
var _next: Gen5Window ## The sign's next page, rolling in.
var _slide: int = 0
var _marks: int = -1 ## Steps that the arrow of [method wait_advance] has bobbed.
var _dial: int = -1
var _list: Gen5List
var _can_cancel: bool = true
var _helps: Array = []
var _pointed := Callable()
var _windows: Dictionary = {}
var _pens: Dictionary = {} ## Of the windows whose text is still being written.


func _init(over: Gen4Page, options: Dictionary) -> void:
	page = over
	speed = clampi(int(options.get("text_speed", 1)), 0, 2)
	_font = Gen5Font.of(page.data)


## A speech balloon: [param edge] is a script's 0 plain, 1 shouted or 2 thought, [param at] one of [enum Place].
## While a balloon is up only its text changes.
func say(text: String, at: Place = Place.AUTO, edge: Gen5Window.Edge = Gen5Window.Edge.TALK) -> void:
	_dark = false
	if kind == Kind.BALLOON and _closing == 0:
		_print(text)
		return
	close_box()
	kind = Kind.BALLOON
	place = at if at != Place.AUTO else Place.BOTTOM if speaker.y < Gen4Surface.SIZE.y / 2.0 else Place.TOP
	var low: bool = place in [Place.BOTTOM, Place.BOTTOM_LEFT, Place.BOTTOM_RIGHT]
	var area: Rect2i = BOTTOM_BOX if low else TOP_BOX
	_box = Gen5Window.open(page.top, page.data, TALK_LAYER, area)
	_box.fill(Gen4Font.PAPER)
	_box.dress_up(page.data, edge)
	_box.visible = false
	_balloon = Gen5Balloon.new()
	_balloon.frame = Rect2(area.grow(1).position * Nds2d.TILE, area.grow(1).size * Nds2d.TILE)
	_balloon.z_index = Gen4Surface.plane(Gen4Surface.LAYERS - 1, 0) + 1
	page.top.add_child(_balloon)
	_point()
	_text = text
	_begin_shake(edge)
	if edge == Gen5Window.Edge.SPIKY:
		page.sound(&"SEQ_SE_SYS_58")


func tell(text: String, low: bool = true, edge: Gen5Window.Edge = Gen5Window.Edge.TALK) -> void: ## The same window without a speaker.
	_dark = false
	if kind != Kind.PLAIN:
		close_box()
		kind = Kind.PLAIN
		place = Place.BOTTOM if low else Place.TOP
		_box = Gen5Window.open(page.top, page.data, TALK_LAYER, BOTTOM_BOX if low else TOP_BOX)
		_box.dress_up(page.data, edge)
		_begin_shake(edge)
	_print(text)


func inform(text: String, at: Place = Place.AUTO, instant: bool = false) -> void: ## A system message, in white on dark.
	_dark = true
	if kind != Kind.SYSTEM:
		var low: bool = at not in [Place.TOP, Place.TOP_LEFT, Place.TOP_RIGHT]
		close_box()
		kind = Kind.SYSTEM
		place = Place.BOTTOM if low else Place.TOP
		_box = Gen5Window.open(page.top, page.data, SYSTEM_LAYER, BOTTOM_BOX if low else TOP_BOX, Gen5Font.Colours.WINDOW)
		_box.dress_up(page.data, Gen5Window.Edge.LIST, system_style)
		_box.glow()
	_print(text)
	if instant:
		_printer.finish()


func sign(text: String, style: int, letters: int = Gen5Font.NORMAL) -> void: ## A signpost: it slides up, turns its pages and goes.
	close_box()
	_dark = false
	kind = Kind.SIGN
	_font = Gen5Font.of(page.data, letters)
	_lines = lines_of(text)
	_page = 0
	_roll = -1
	_box = Gen5Window.open(page.top, page.data, TALK_LAYER, SIGN_BOX)
	_box.dress_up(page.data, Gen5Window.Edge.SIGN, style)
	_write_page(_box, 0)
	_slide = SIGN_HIDDEN
	_place_sign()


func plaque(text: String, corner: Vector2i) -> void: ## What is told of an exhibit, all at once; [method busy] until A or B, and then up until it is closed.
	close_box()
	_dark = false
	kind = Kind.PLAQUE
	var lines: PackedStringArray = lines_of(text)
	var high: int = PLAQUE_MARGIN * 2 + lines.size() * Gen4Font.HEIGHT + (lines.size() - 1) * 2
	_box = Gen5Window.open(page.top, page.data, TALK_LAYER, Rect2i(corner, Vector2i(ceili((_font.text_width(text) + PLAQUE_MARGIN * 2) / 8.0), ceili(high / 8.0))))
	_box.checkered(page.data)
	for index: int in lines.size():
		_box.write(_font, lines[index], PLAQUE_MARGIN, PLAQUE_MARGIN + index * ((_font as Gen5Font).line + 2))
	_marks = 0


func note(number: int, text: String, corner: Vector2i, area := Vector2i.ZERO) -> void: ## One of the numbered windows, as large as its text or being written.
	close_window(number)
	var size := Vector2i(ceili((_font.text_width(text) + NOTE_X) / 8.0), text.split("\n").size() * 2) if area == Vector2i.ZERO else area
	corner.x = mini(corner.x, 31 - size.x)
	var out: Gen5Window = Gen5Window.open(page.top, page.data, TALK_LAYER, Rect2i(corner, size))
	out.fill(Gen4Font.PAPER)
	out.dress_up(page.data, Gen5Window.Edge.TALK)
	_windows[number] = out
	if area == Vector2i.ZERO:
		out.write(_font, text, NOTE_X)
	else:
		_pens[number] = _pen(out, text, Vector2i(NOTE_X, 0))


func panel(key: Variant, area: Rect2i, text: String, dark: bool = _dark) -> Gen5Window: ## A small box, such as the money's; the same call again changes the text.
	var out: Gen5Window = _windows.get(key)
	if out == null:
		out = _boxed(area, dark)
		_windows[key] = out
	out.fill(Gen4Font.PAPER)
	out.write(_font, text)
	return out


func close_window(key: Variant) -> void:
	Gen4Talk.drop(_windows.get(key))
	_windows.erase(key)
	_pens.erase(key)


func close_notes() -> void: ## The numbered windows.
	for key: Variant in _windows.keys():
		if key is int:
			close_window(key)


func yes_no(at: int = 0) -> void: ## Answers 0 for yes and 1 for no, [constant CANCEL] for B.
	_ask_yes_no(at, Gen5List.YES_NO, Gen5List.YES_NO_FIRST, Gen5List.LINE)


func confirm(high: int) -> void: ## The same as the shops ask it (`ShopUI_CreateConfirmDialog`).
	_ask_yes_no(0, Rect2i(Vector2i(Gen5List.YES_NO.position.x, high), Gen5List.YES_NO.size), 0, Gen5List.CONFIRM_LINE)


func _ask_yes_no(at: int, area: Rect2i, first_y: int, line: int) -> void:
	var texts: PackedStringArray = page.data.gen4_text(YES_NO[int(Gen5Layout.family(page.data.id) == Gen5Layout.SECOND)])
	_ask([[texts[0], 0], [texts[1], 1]], area, Vector2i(0, at))
	_list.first_y = first_y
	_list.line = line
	_list.draw()


## [param rows] are `[text, value]`. [param how]: `x`, `y`, `right` when `x` is the right side, `at` the row to begin on,
## `cancel`, `area` in place of what the rows take, `line` its height, `helps`, a text by row that the system message shows, and
## `pointed`, called with the value that the cursor comes to.
func choose(rows: Array, how: Dictionary = {}) -> void:
	var line: int = how.get("line", Gen5List.TALL_LINE if how.get("tall", false) else Gen5List.LINE)
	var size := Vector2i(Gen5List.width_of(_font, rows), Gen5List.height_of(rows.size(), line))
	var corner := Vector2i(int(how.get("x", 1)) - (size.x if how.get("right", false) else 0), int(how.get("y", 1)))
	var at: int = clampi(int(how.get("at", 0)), 0, rows.size() - 1)
	var from: int = clampi(at - Gen5List.ROWS + 1, 0, maxi(rows.size() - Gen5List.ROWS, 0))
	_ask(rows, how.get("area", Rect2i(corner, size)), Vector2i(from, at - from))
	_list.line = line
	_list.pager = Gen4List.Pager.PAD
	_can_cancel = bool(how.get("cancel", true))
	_helps = how.get("helps", [])
	_pointed = how.get("pointed", Callable())
	_list.draw()
	_help()


func _ask(rows: Array, area: Rect2i, from: Vector2i) -> void:
	close_choice()
	answer = NOTHING
	_can_cancel = true
	_list = Gen5List.new(_boxed(area), _font, rows, Gen5List.ROWS, from)
	_list.wait = Gen5List.SHOWN_AFTER


func _boxed(area: Rect2i, dark: bool = _dark) -> Gen5Window:
	var letters: Gen5Font.Colours = Gen5Font.Colours.WINDOW if dark else Gen5Font.Colours.TALK
	var out: Gen5Window = Gen5Window.open(page.top, page.data, SYSTEM_LAYER if dark else TALK_LAYER, area, letters)
	out.dress_up(page.data, Gen5Window.Edge.SYSTEM)
	if dark:
		out.glow()
	return out


func close_choice() -> void:
	if _list != null:
		Gen4Talk.drop(_list.window)
	_list = null
	_helps = []
	_pointed = Callable()


func wait_advance() -> void: ## The arrow bobs until A or B, with nothing left to print.
	if _box != null:
		_marks = 0


func wait_mark(on: bool) -> void: ## The turning dial in the message's corner, while something takes its time.
	_dial = 0 if on and _box != null else -1
	if not on and _box != null:
		_box.dial(-1)


func close_box(at_once: bool = true) -> void: ## [param at_once] not, a balloon takes its few steps to go.
	if kind == Kind.BALLOON and not at_once and _closing == 0:
		_closing = CLOSING
		_printer = null
		Gen4Talk.drop(_balloon)
		_balloon = null
		return
	wait_mark(false)
	if _next != null:
		_next.free()
	for node: Variant in [_box, _balloon]:
		Gen4Talk.drop(node)
	_box = null
	_balloon = null
	_next = null
	_printer = null
	_font = Gen5Font.of(page.data)
	_closing = 0
	_marks = -1
	_shake = 0
	kind = Kind.NONE


func close() -> void:
	close_choice()
	close_box()
	for key: Variant in _windows.keys():
		close_window(key)


## Where a balloon's tail ends, from a speaker seen at [param spot]: sixteenths of a square, turned with the camera.
static func tail_end(at: Place, spot: Vector2) -> Vector3:
	match at:
		Place.TOP_LEFT, Place.BOTTOM_LEFT:
			return TAIL_ENDS[int(at == Place.BOTTOM_LEFT)][1]
		Place.TOP_RIGHT, Place.BOTTOM_RIGHT:
			return TAIL_ENDS[int(at == Place.BOTTOM_RIGHT)][2]
	var column: int = TAIL_COLUMNS.filter(func(from: int) -> bool: return spot.x >= from).size()
	return TAIL_ENDS[int(spot.y >= Gen4Surface.SIZE.y / 2.0)][column] if Rect2(Vector2.ZERO, Gen4Surface.SIZE).has_point(spot) else Vector3.ZERO


static func lines_of(text: String) -> PackedStringArray:
	return text.replace("\r\n", "\n").replace("\f\n", "\n").replace("\r", "\n").replace("\f", "\n").split("\n")


func boxed() -> bool:
	return _box != null


func printing() -> bool:
	return _printer != null and not _printer.done or kind == Kind.BALLOON and _printer == null and _closing == 0


func waiting() -> bool: ## The text has stopped for a button.
	return _printer != null and not _printer.done and _printer.waiting()


func busy() -> bool: ## Something opens, prints, closes or waits for a button.
	return printing() or _closing > 0 or kind == Kind.SIGN or _marks >= 0 or _list != null


func step(pad: Gen4Pad) -> void:
	for pen: Gen5Printer in _pens.values():
		pen.step(pad)
	if _dial >= 0:
		_box.dial(_dial)
		_dial += 1
	if _closing > 0:
		_closing -= 1
		if _closing == 0:
			close_box()
	elif kind == Kind.BALLOON:
		_point()
	if kind == Kind.SIGN:
		_step_sign(pad)
	elif _printer != null and not _printer.done:
		_step_text(pad)
	elif _marks >= 0:
		_step_mark(pad)
	elif _list != null:
		_step_choice(pad)
	elif kind == Kind.BALLOON and _printer == null and _closing == 0:
		_grow()


func _grow() -> void:
	if _balloon.grown < Gen5Balloon.STEPS:
		_balloon.grown += 1
		return
	_balloon.opened = true
	_box.visible = true
	_print(_text)


func _point() -> void: ## Which end the tail leaves by, unless the script says so.
	if _balloon == null:
		return
	var left: bool = place in [Place.TOP_LEFT, Place.BOTTOM_LEFT] or place in [Place.TOP, Place.BOTTOM] and speaker.x < Gen4Surface.SIZE.x / 2.0
	_box.tail = Vector2i(-1 if left else 1, -1 if place in [Place.BOTTOM, Place.BOTTOM_LEFT, Place.BOTTOM_RIGHT] else 1)
	_balloon.side = _box.tail
	_balloon.tip = speaker


func _print(text: String) -> void:
	_marks = -1
	_box.arrow(-1)
	_box.fill(Gen4Font.PAPER)
	_box.colours(Gen4Font.INK, Gen4Font.SHADOW, Gen4Font.PAPER)
	_printer = _pen(_box, text, Vector2i(text_x, 0))


func _pen(window: Gen5Window, text: String, at: Vector2i) -> Gen5Printer:
	var out := Gen5Printer.new(window, _font, text, at)
	out.by_touch = by_touch
	out.auto = auto
	out.ticks = ticks
	out.speed = 1 if auto else speed
	return out


func _step_text(pad: Gen4Pad) -> void:
	if _printer.call == WAIT_SOUND and [&"effect", &"fanfare", &"cry"].any(page.playing):
		return
	_printer.step(pad)
	if _printer.pressed:
		page.sound(&"SEQ_SE_MESSAGE")
	if EVENTS.has(_printer.call):
		page.sound(EVENTS[_printer.call])
	if _shake != 0:
		page.top.layer(TALK_LAYER).position.y = -_shake
		_shake = -(mini(_shake + 2, 0) if _shake < 0 else _shake)
		if _printer.done or _shake == 0:
			_shake = 0
			page.top.layer(TALK_LAYER).position.y = 0


func _begin_shake(edge: Gen5Window.Edge) -> void:
	_shake = SHAKE if edge == Gen5Window.Edge.SPIKY else 0


func _step_mark(pad: Gen4Pad) -> void:
	if pad.hit(PokeButton.A) or pad.hit(PokeButton.B):
		_marks = -1
		if kind != Kind.PLAQUE:
			page.sound(&"SEQ_SE_MESSAGE")
		return
	_marks += 1
	_box.arrow(_marks / Gen5Printer.ARROW_PACE % Gen5Printer.ARROW_PLACES)


func _step_sign(pad: Gen4Pad) -> void:
	var last: bool = (_page + 1) * 2 >= _lines.size()
	if _roll >= 0:
		_roll = mini(_roll + SIGN_ROLL, SIGN_BOX.size.y * Nds2d.TILE)
		_box.scroll(SIGN_ROLL)
		_box.pixels.blit_rect(_next.pixels, Rect2i(0, 0, _next.pixels.get_width(), _roll), Vector2i(0, _next.pixels.get_height() - _roll))
		if _roll == SIGN_BOX.size.y * Nds2d.TILE:
			_roll = -1
	elif _slide > 0 and _page >= 0:
		_slide = maxi(_slide - SIGN_PACE, 0)
		_place_sign()
	elif _page < 0:
		_slide += SIGN_PACE
		_place_sign()
		if _slide >= SIGN_HIDDEN:
			close_box()
	elif last:
		if [PokeButton.A, PokeButton.B, PokeButton.UP, PokeButton.DOWN, PokeButton.LEFT, PokeButton.RIGHT].any(pad.hit):
			_page = -1
	elif pad.hit(PokeButton.A) or pad.hit(PokeButton.B):
		page.sound(&"SEQ_SE_MESSAGE")
		_marks = -1
		_box.arrow(-1)
		_page += 1
		_roll = 0
		if _next == null:
			_next = Gen5Window.new(SIGN_BOX.size)
		_write_page(_next, _page)
	else:
		_marks += 1
		_box.arrow(_marks / Gen5Printer.ARROW_PACE % Gen5Printer.ARROW_PLACES)


func _place_sign() -> void:
	_box.position.y = SIGN_BOX.position.y * Nds2d.TILE + _slide


func _write_page(window: Gen5Window, number: int) -> void:
	window.fill(Gen4Font.PAPER)
	for row: int in 2:
		if number * 2 + row < _lines.size():
			window.write(_font, _lines[number * 2 + row], 1, 1 + row * ((_font as Gen5Font).line + 1))


func _step_choice(pad: Gen4Pad) -> void:
	var value: int = _list.step(pad)
	if _list.moved:
		page.sound(&"SEQ_SE_SELECT1")
		_help()
	if value == NOTHING or value == CANCEL and not _can_cancel:
		return
	page.sound(&"SEQ_SE_CANCEL1" if value == CANCEL else &"SEQ_SE_DECIDE1")
	answer = value
	left_at = Vector2i(_list.top, _list.at)
	close_choice()


func _help() -> void:
	if _pointed.is_valid():
		_pointed.call(_list.rows[_list.index()][1])
	var text: String = _helps[_list.index()] if _list.index() < _helps.size() else ""
	if text != "" and kind == Kind.SYSTEM:
		inform(text, place, true)
