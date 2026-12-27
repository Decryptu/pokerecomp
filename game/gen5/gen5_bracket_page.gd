class_name Gen5BracketPage
extends Gen5StoryPage

## The eight of a tournament and who beat whom (`world_tournament_list.c`): an announcer presents them before the first round, then
## tells after each what became of the matches.

enum Layer { WORDS = 0, LINES = 2, BACK = 3 }
enum Below { WORDS, FRONT, BACK }
enum Text { CUP, ENTRANTS, STARTS, NEXT, LAST, ROUND = 5 }

const ARCHIVE: StringName = &"wbt_subscreen"
const TEXTS: int = 406
const BOX := Rect2i(1, 19, 30, 4)
const TITLES: Array[Rect2i] = [Rect2i(2, 4, 28, 2), Rect2i(2, 17, 28, 2)]
const TITLE_ROW: int = 2
const INKS := Vector2i(15, 14)
const PIECES := Vector3i(5, 6, 11)
const PLACES: int = 12 ## The member with where everything is.
const SEATS: int = 8
const COLUMN: int = 4 ## Seats on a side.
const FIRST_MATCHES: int = 4
const PERSON_ROW: int = 6
const PERSON_ANIMATION: int = 1 ## Standing, seen from the front.
const PANEL_AT: int = 8
const PLATE_AT: int = 16
const LINE_AT: int = 32
const NAME_AT: int = 44 ## From the plate, by side.
const NAME_SIZE := Vector2i(8, 2)
const ORDERS := Vector4i(0, 1, 2, 3) ## Panels, names, plates and people, lines.
const COLUMNS: Array[Vector2i] = [Vector2i(-72, 0), Vector2i(220, 148)] ## Where a side's plates are, hidden and shown.
const SLIDE: Array[int] = [2, 4, 6, 8, 9] ## Ninths of the way.
const PANELS := Vector2i(0, 4) ## Sequences, by side:
const BEATEN := Vector2i(1, 5)
const PLATES := Vector2i(2, 6) ## a man's, before a woman's,
const LOSING := Vector2i(12, 13)
const WINNING := Vector2i(15, 16)
const LINES := Vector2i(8, 10) ## and by round, before the one that is drawn already.
const DROPPED: int = 14
const LINE_FRAMES: int = 60
const REMARKS: int = 5 ## For each score.
const WIPE: int = 3
const COMING: StringName = &"SEQ_SE_SW_WBT_06"
const GOING: StringName = &"SEQ_SE_SW_WBT_09"
const DRAWING: StringName = &"SEQ_SE_SW_WBT_05"

var _state: Gen4State
var _row: Dictionary
var _box: Gen5Window
var _places: PackedByteArray
var _cells: Gen4Cells
var _panels: Array[Gen4Sprite] = []
var _plates: Array[Gen4Sprite] = []
var _names: Array[Gen4Sprite] = []
var _lines: Array[Gen4Sprite] = []


## [param row] is `{round 0-2, name, style, entrants, matches}`, as [method Gen5Tournament.tree] makes it.
func _init(game_data: GameData, state: Gen4State, row: Dictionary) -> void:
	super(game_data)
	_state = state
	_row = row


func _tell() -> void:
	_draw_screens()
	_seat_them()
	fade(DARK, 0, WIPE)
	if _row["round"] == 0:
		await _present()
	else:
		await _look_back()
	leave({}, DARK, WIPE)


func _draw_screens() -> void:
	top.colours.load(files, ARCHIVE, 1)
	paint(top, Layer.BACK, ARCHIVE, 4, 9)
	paint(top, Layer.LINES, ARCHIVE, 4, 10)
	bottom.colours.load(files, ARCHIVE, 0)
	paint(bottom, Below.BACK, ARCHIVE, 3, 7)
	paint(bottom, Below.FRONT, ARCHIVE, 3, 8)
	for index: int in TITLES.size():
		var title: Gen4Window = bottom.window(Below.WORDS, TITLES[index], TITLE_ROW)
		title.colours(INKS.x, INKS.y, 0)
		title.write_centred(Gen5Font.of(data), _row[["name", "style"][index]])
	_box = Gen5Window.open(top, data, Layer.WORDS, BOX, Gen5Font.Colours.SYSTEM)
	_box.fill(Gen4Font.PAPER)
	_box.dress_up(data, Gen5Window.Edge.SYSTEM)


func _place(number: int) -> Vector2i:
	return Vector2i(_places.decode_s16(number * 4), _places.decode_s16(number * 4 + 2))


func _seat_them() -> void:
	_places = files.unpacked(ARCHIVE, PLACES)
	_cells = Gen4Cells.open(files, ARCHIVE, PIECES.x, PIECES.y, PIECES.z)
	top.sprite_colours.load(files, ARCHIVE, 2, 0, PERSON_ROW)
	var looks := Gen5ActorLooks.new(files)
	var motions := Gen5ActorMotions.new(files, data.id)
	for seat: int in SEATS:
		var who: Dictionary = _row["entrants"][seat]
		var side: int = seat / COLUMN
		_panels.append(_piece(PANELS[side], _place(PANEL_AT + seat), ORDERS.x))
		_plates.append(_piece(PLATES[side] + int(who["female"]), _place(PLATE_AT + seat), ORDERS.z))
		_names.append(top.sprite(Gen5Common.text_cells(Gen5Font.of(data), NAME_SIZE, [[who["name"], 0, 0]], INKS), 0, Vector2i.ZERO, 1, ORDERS.y))
		_names[seat].row = int(who["female"])
		_move(seat, COLUMNS[side].x)
		_seat(seat, looks.of(who["look"]), motions)
	for number: int in (_row["matches"] as Array).size():
		_lines.append(_piece(0, Vector2i.ZERO, ORDERS.w))
		_lines[number].visible = false
	if _row["round"] == 2:
		for number: int in FIRST_MATCHES:
			_beat(_loser(number))
			_show_line(number, true)


func _piece(sequence: int, at: Vector2i, order: int) -> Gen4Sprite:
	var out: Gen4Sprite = top.sprite(_cells, sequence, at, 1, order)
	out.speed = Gen4Sprite.SPEED
	return out


func _seat(seat: int, look: Dictionary, motions: Gen5ActorMotions) -> void:
	var textures: NdsTexture = NdsTexture.open(files.member(&"mmodel", look.model))
	var picture: int = textures.by_place()[motions.of(look.animations)[PERSON_ANIMATION][0] & Gen5ActorMotions.FACE]
	var size: Vector2i = textures.size(picture)
	top.sprite_colours.put(textures.colours(0, textures.format(picture), true), (PERSON_ROW + seat) * Gen4Palette.ROW, Gen4Palette.ROW)
	top.sprite(Gen4Cells.picture(textures.indices(picture), size.x, size.y), 0, _place(seat), 0, ORDERS.z).row = PERSON_ROW + seat


func _move(seat: int, left: int) -> void:
	_plates[seat].position.x = left
	_names[seat].position = _plates[seat].position + Vector2(_place(NAME_AT + seat / COLUMN) + NAME_SIZE * Nds2d.TILE / 2)


func _slide(seats: Array, comes: bool) -> void:
	_box.fill(Gen4Font.PAPER)
	sound(COMING if comes else GOING)
	for ninths: int in SLIDE:
		await stepped
		for seat: int in seats:
			var span: Vector2i = COLUMNS[seat / COLUMN]
			_move(seat, span.x + (span.y - span.x) * (ninths if comes else SLIDE[-1] - ninths) / SLIDE[-1])


func _announce(text: int, words: Array) -> void:
	await read_out(_box, Gen4Text.filled(data.gen4_text(TEXTS)[text], {0: words[0], 1: words[-1]}), int(_state.options.get("text_speed", 1)))


func _name_of(seat: int) -> String:
	return _row["entrants"][seat]["name"]


func _own_seat() -> int:
	return maxi((_row["entrants"] as Array).find_custom(func(who: Dictionary) -> bool: return who["player"]), 0)


func _pair(number: int) -> Array: ## Who met in a match.
	var first: int = (number - FIRST_MATCHES) * 2
	return [number * 2, number * 2 + 1] if number < FIRST_MATCHES else [_winner(first), _winner(first + 1)]


func _winner(number: int) -> int:
	return _pair(number)[int(not _row["matches"][number]["first_won"])]


func _loser(number: int) -> int:
	return _pair(number)[int(_row["matches"][number]["first_won"])]


func _present() -> void:
	var cup: Array = [_row["name"], _row["style"]]
	var pair: int = _own_seat() / 2
	await _announce(Text.CUP, cup)
	await _slide(range(SEATS), true)
	await _announce(Text.ENTRANTS, cup)
	await _slide(range(SEATS).filter(func(seat: int) -> bool: return seat / 2 != pair), false)
	await _announce(Text.STARTS, cup)


func _look_back() -> void:
	var is_second: bool = _row["round"] == 2
	var remarks: Array = range(REMARKS)
	remarks.shuffle()
	for number: int in range(FIRST_MATCHES, FIRST_MATCHES + 2) if is_second else range(FIRST_MATCHES):
		var pair: Array = _pair(number)
		await _slide(pair, true)
		await _announce(Text.ROUND + int(is_second), pair.map(_name_of))
		await _announce(int(_row["matches"][number]["message"]) + int(remarks.pop_back()), [_name_of(_winner(number))])
		await _slide(pair, false)
		await _settle(number)
	await _slide([_winner(FIRST_MATCHES), _winner(FIRST_MATCHES + 1)] if is_second else _pair(FIRST_MATCHES + _own_seat() / COLUMN), true)
	await _announce(Text.LAST if is_second else Text.NEXT, [_row["name"], _row["style"]])


func _settle(number: int) -> void: ## The loser goes grey, and the winner's line grows.
	var loser: int = _loser(number)
	var winner: int = _winner(number)
	_panels[loser].play(LOSING[loser / COLUMN])
	await stepped
	while not _panels[loser].finished():
		await stepped
	_beat(loser)
	_show_line(number, false)
	if number >= FIRST_MATCHES:
		_lines[(number - FIRST_MATCHES) * 2 + int(_row["matches"][number]["first_won"])].play(DROPPED)
	_panels[winner].play(WINNING[winner / COLUMN])
	sound(DRAWING)
	var left: int = LINE_FRAMES / 2
	while not _lines[number].finished():
		await stepped
		left -= 1
	_show_line(number, true)
	_panels[winner].play(PANELS[winner / COLUMN])
	sounds.append({"kind": "stop_sound", "id": DRAWING})
	await wait(left * 2)


func _beat(seat: int) -> void:
	_panels[seat].play(BEATEN[seat / COLUMN])
	for index: int in range((PERSON_ROW + seat) * Gen4Palette.ROW, (PERSON_ROW + seat + 1) * Gen4Palette.ROW):
		var colour: Color = top.sprite_colours.colour(index)
		if colour.a > 0.0:
			top.sprite_colours.set_colour(index, Gen4Palette.colour_of(((colour.r8 >> 3) + (colour.g8 >> 3) + (colour.b8 >> 3)) / 3 * 0x421))


func _show_line(number: int, is_drawn: bool) -> void:
	var is_second: bool = not _row["matches"][number]["first_won"]
	var line: Gen4Sprite = _lines[number]
	line.position = _place(LINE_AT + number * 2 + int(is_second))
	line.flip_x = number in [2, 3, 5]
	line.flip_y = is_second
	line.visible = true
	line.play(LINES[number / FIRST_MATCHES] + int(is_drawn), true)
