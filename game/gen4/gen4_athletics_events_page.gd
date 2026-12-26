class_name Gen4AthleticsEventsPage
extends Gen4AthleticsPage

## The Best Record Room's screen (overlay 99): the five best scores of each event, alone or linked.

const COLOURS: int = 51 ## Its second row is that of single mode, the third that of link mode.
const PICTURES: int = 55 ## Six tiles by six, ten events in a line; the coloured ones follow the grey ones.
const PICTURE: int = 6
const COLUMNS: int = 5
const CELL := Vector2i(48, 64)
const PICTURE_AT := Vector2i(1, 6) ## In tiles.
const CHOSEN_AT := Vector2i(26, 0)
const CURSOR_AT := Vector2i(32, 72)
const SWITCH_AT := Vector2i(224, 16)
const SWITCH_AREA := Rect2i(192, 0, 64, 33)
const EVENT_AREA := Rect2i(8, 48, 49, 49)
const FIRST: Array[int] = [13, 12, 14, 15] ## Ahead of the Dome's own record.
const FIRST_AT := Vector2i(232, 48)
const ICON_AT := Vector2i(60, 44)
const ICON_STEP := Vector2i(24, 32)
const RANK_STEP: int = 8 ## Each rank stands so much farther to the right.
const SWITCH: int = -1
const RETURN: int = Gen4Athletics.EVENTS
const FASTER: float = 1.5 ## The first's icons.
const RANKS_AT: Array[Array] = [[4, 9, 13, 17, 21], [6, 10, 14, 18, 22]] ## The tile rows of the scores, alone and linked.
enum Piece { TROPHY = 4, CURSOR = 10, CURSOR_TOUCHED, BUTTON, BUTTON_TOUCHED, RIBBON = 16 }
enum Box { TITLE, SWITCH, EVENT, TIMES, RETURN, HEAD, AIM, RANKS, NAMES = 12, FIRSTS = 17, TOTAL }
enum Entry { RETURN, TIMES = 54, TITLES, EVENT = 62, CHOOSE, HEAD, HEADS, LINKED = 75, AIMS, SCORES = 86, NO_SCORES = 96, TOTAL = 106, FIRSTS, NEW_RECORD, SURPASS, SWITCHES }
const WINDOWS: Array[Array] = [
	[1, 0, 1, 21, 2], [1, 25, 1, 6, 2], [1, 0, 20, 24, 2], [1, 0, 22, 24, 2], [1, 25, 21, 6, 2], [5, 1, 0, 26, 2], [5, 1, 2, 22, 2],
	[5, 16, 4, 11, 2], [5, 17, 9, 11, 2], [5, 18, 13, 11, 2], [5, 19, 17, 11, 2], [5, 20, 21, 11, 2],
	[5, 16, 4, 11, 2], [5, 17, 8, 11, 2], [5, 18, 12, 11, 2], [5, 19, 16, 11, 2], [5, 20, 20, 11, 2],
	[5, 17, 6, 3, 2], [5, 20, 6, 6, 2],
]

var _at: int = 0
var _column: int = 0 ## Come back to from the button above and from the one below.
var _linked: bool = false
var _switched: bool = false ## Shown on the next step, as [member _chosen] is.
var _chosen: bool = false
var _pictures: Gen4Layer
var _picture: Gen4Layer
var _cursor: Gen4Sprite
var _first: Gen4Sprite
var _trophies: Array[Gen4Sprite] = []
var _ribbons: Array[Gen4Sprite] = []
var _icons: Array[Gen4Sprite] = []


func _dress() -> void:
	for on: Gen4Surface in [bottom, top]:
		on.colours.load(files, GRAPHICS, COLOURS)
	ground(0, 3, 52, 53)
	ground(1, 0)
	_pictures = ground(2, 0)
	_pictures.load_tiles(files, GRAPHICS, PICTURES, 1)
	ground(4, 3, 52, 54)
	ground(5, 0)
	_picture = ground(6, 0)
	_picture.load_tiles(files, GRAPHICS, PICTURES, 1)
	windows(WINDOWS)
	_open_sprites()
	centre(Box.RETURN, say(Entry.RETURN), Gen4Font.BUTTONS)
	_show_mode()
	_tell()


func _open_sprites() -> void:
	_cursor = piece(bottom, MARKS, Piece.CURSOR, CURSOR_AT)
	_first = piece(top, FIRST, 0, FIRST_AT)
	for event: int in Gen4Athletics.EVENTS:
		_trophies.append(piece(bottom, MARKS, Piece.TROPHY, _place(event), 0, 1))
		_ribbons.append(piece(bottom, MARKS, Piece.RIBBON, _place(event)))
	for index: int in Gen4Athletics.BEST * Gen4Athletics.TEAM:
		var rank: int = index / Gen4Athletics.TEAM
		var member: int = index % Gen4Athletics.TEAM
		_icons.append(icon(top, ICON_AT + Vector2i(member * ICON_STEP.x + rank * RANK_STEP, rank * ICON_STEP.y), 0, Gen4Athletics.TEAM - member, true))
		_icons[-1].speed = Gen4Sprite.SPEED * (FASTER if rank == 0 else 1.0)


static func _place(event: int) -> Vector2i:
	return CURSOR_AT + Vector2i(event % COLUMNS, event / COLUMNS) * CELL


func _answer(pad: Gen4Pad) -> void:
	if _switched:
		_switched = false
		_switch()
	if _chosen:
		_chosen = false
		_tell()
	if pad.hit(PokeButton.B) or pad.touched_in(RETURN_AREA) or _hear(pad):
		turn_back()


func _hear(pad: Gen4Pad) -> bool: ## Whether A was pressed on the way back.
	var was: int = _at
	if pad.touched:
		if not _touch(pad):
			return false
	else:
		if pad.hit(PokeButton.A):
			if was == RETURN:
				return true
			if was == SWITCH:
				_switched = true
				sound(SOUND)
		_go(pad)
	if _at != was:
		_moved(was)
	return false


func _touch(pad: Gen4Pad) -> bool:
	var to: int = RETURN
	if SWITCH_AREA.has_point(pad.touch):
		to = SWITCH
	for event: int in Gen4Athletics.EVENTS:
		var area := Rect2i(EVENT_AREA.position + Vector2i(event % COLUMNS, event / COLUMNS) * CELL, EVENT_AREA.size)
		if to == RETURN and area.has_point(pad.touch):
			to = event
	if to == RETURN:
		return false
	_at = to
	_switched = to == SWITCH
	_cursor.play(Piece.BUTTON_TOUCHED if to == SWITCH else Piece.CURSOR_TOUCHED)
	sound(SOUND)
	return true


func _go(pad: Gen4Pad) -> void:
	if _at == SWITCH:
		if pad.again(PokeButton.DOWN):
			_at = _column
		return
	if _at == RETURN and pad.again(PokeButton.UP):
		_at = _column + COLUMNS
		return
	if pad.again(PokeButton.RIGHT) and _at != RETURN:
		_at += 1
	elif pad.again(PokeButton.LEFT) and _at != RETURN:
		_at -= 1
	elif pad.again(PokeButton.DOWN):
		_at += COLUMNS
	elif pad.again(PokeButton.UP):
		_at -= COLUMNS
	_at = clampi(_at, SWITCH, RETURN)
	if _at != SWITCH and _at != RETURN:
		_column = _at % COLUMNS


func _moved(was: int) -> void:
	sound(SOUND)
	if _at == SWITCH or _at == RETURN:
		_cursor.position = Vector2(SWITCH_AT if _at == SWITCH else RETURN_AT)
		_cursor.play(Piece.BUTTON)
		return
	_cursor.position = Vector2(_place(_at))
	if _cursor.sequence != Piece.CURSOR_TOUCHED:
		_cursor.play(Piece.CURSOR)
	if was != RETURN or _at != RETURN - 1:
		_hide_icons()
		_chosen = true


func _hide_icons() -> void:
	for each: Gen4Sprite in _icons:
		each.visible = false


func _switch() -> void: ## The other mode, no event chosen in it yet.
	_linked = not _linked
	_show_mode()
	for on: Gen4Surface in [bottom, top]:
		on.colours.load(files, GRAPHICS, COLOURS, 1, 1, 1 + int(_linked))
	for number: int in range(Box.AIM, WINDOWS.size()):
		wipe_window(number)
	for rank: int in Gen4Athletics.BEST:
		_windows[Box.RANKS + rank].position.y = RANKS_AT[int(_linked)][rank] * Nds2d.TILE
	wipe_window(Box.TIMES)
	_hide_icons()
	_picture.clear()
	_first.visible = false
	put(Box.EVENT, say(Entry.CHOOSE), 1, 1)
	put(Box.HEAD, say(Entry.HEAD), 0, 1)


func _show_mode() -> void:
	put(Box.TITLE, say(Entry.TITLES + int(_linked)), 1)
	centre(Box.SWITCH, say(Entry.SWITCHES + int(_linked)), Gen4Font.BUTTONS)
	for event: int in Gen4Athletics.EVENTS:
		_draw_event(_pictures, event, PICTURE_AT + Vector2i(event % COLUMNS, event / COLUMNS) * CELL / Nds2d.TILE)
		_trophies[event].visible = not _linked and athletics.has_trophy(event)
		_ribbons[event].visible = not _linked and athletics.leads(event)


func _draw_event(on: Gen4Layer, event: int, at: Vector2i) -> void:
	var line: int = Gen4Athletics.EVENTS * PICTURE
	var first: int = 1 + event * PICTURE + (line * PICTURE if _linked or athletics.leads(event) else 0)
	for tile: int in PICTURE * PICTURE:
		on.put_entry(at.x + tile % PICTURE, at.y + tile / PICTURE, first + tile % PICTURE + tile / PICTURE * line)


func _tell() -> void: ## Of the event under the cursor.
	var rows: Array = athletics.rows(_at, true) if _linked else athletics.standings(_at)
	_draw_event(_picture, _at, CHOSEN_AT)
	put(Box.EVENT, say(Entry.EVENT, {0: event_name(_at)}), 1, 1)
	put(Box.HEAD, say(Entry.HEADS + _at), 0, 1)
	put(Box.TIMES, say(Entry.TIMES, {0: padded(athletics.times(_at, _linked), 7)}), 1)
	for rank: int in Gen4Athletics.BEST:
		var text: String = _score(int(rows[rank]["score"])) if rank < rows.size() else say(Entry.NO_SCORES + _at)
		put(Box.RANKS + rank, text, 0, int(rank == 0 and not _linked))
	if _linked:
		_tell_linked(rows)
	else:
		_tell_single()
	_show_icons(rows)
	_first.visible = not _linked and athletics.leads(_at)


func _score(score: int) -> String:
	var parts := Vector2i(score, 0)
	if _at == Gen4Athletics.HURDLES:
		parts = Vector2i(score / 30, score % 30 * 10 / 30)
	elif _at == Gen4Athletics.RELAY:
		parts = Vector2i(score >> 10, (score & 0x3FF) * 10 >> 10)
	return say(Entry.SCORES + _at, {0: padded(parts.x, 3), 1: str(parts.y)})


func _tell_linked(rows: Array) -> void:
	put(Box.AIM, say(Entry.LINKED))
	for rank: int in Gen4Athletics.BEST:
		put(Box.NAMES + rank, String(rows[rank].get("name", "")) if rank < rows.size() else "", 0, 1)


func _tell_single() -> void:
	var leads: bool = athletics.leads(_at)
	put(Box.FIRSTS, say(Entry.FIRSTS, {0: padded(athletics.firsts(_at), 3)}) if leads else "")
	put(Box.TOTAL, say(Entry.TOTAL) if leads else "")
	var record: bool = leads
	if athletics.reached_goals():
		record = athletics.has_trophy(_at)
	if record:
		put(Box.AIM, say(Entry.NEW_RECORD, {0: athletics.state.player_name}))
	else:
		put(Box.AIM, say(Entry.AIMS + _at if athletics.reached_goals() else Entry.SURPASS))


func _show_icons(rows: Array) -> void:
	for index: int in mini(rows.size(), Gen4Athletics.BEST) * Gen4Athletics.TEAM:
		var mon: Array = rows[index / Gen4Athletics.TEAM]["mons"][index % Gen4Athletics.TEAM]
		if int(mon[0]) != 0:
			change_icon(_icons[index], int(mon[0]), int(mon[1]))
