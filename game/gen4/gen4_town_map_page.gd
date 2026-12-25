class_name Gen4TownMapPage
extends Gen4Page

## Sinnoh's map (`town_map/`): the bag's, the one on a Pokémon Center's wall, or the one a town to
## fly to is picked on, which answers with `{map, block}`. The other screen has a button that shows
## it larger, with what is known of the place under the cursor.

enum Mode { ITEM, FLY, WALL }
enum Layer { TEXT, BUTTON, MAP, GROUND }
enum Rest { NONE, MOVING, STOPPED } ## `unk_15_0`: the text follows the cursor once the buttons are let go.
enum Zoom { READY, HELD, DONE, BUSY = 3 }

const ARCHIVE: StringName = &"tmap_gra"
const TEXTS: Dictionary = {&"diamond": 556, &"platinum": 615}
const BLOCK: int = 32 ## Tiles.
const HOME := Vector2i(3, 27) ## Where the cursor is for somebody who is nowhere.
const PLACES := Rect2i(1, 6, 28, 23) ## The blocks the cursor may be on.
const GRID: int = 7
const GRID_AT := Vector2i(25, -34)
const TEXT_ROW: int = 15
const SIGN_ROW: int = 14
const FLIGHTS_ROW: int = 5
const LIT_ROW: int = 8
const FLIGHT_BYTES: int = 20
const BLINK: int = 16
const TRAIL_PACE: int = 26
const NO_TEXT: int = 0xFFFF
const CORONET: int = 207 ## The caves of Mt. Coronet and the Fight Area's gate are blocks the matrix has no map for.
const GATE: int = 560
const CORONET_BLOCKS: Array[Rect2i] = [Rect2i(11, 19, 1, 4), Rect2i(12, 12, 1, 8)]
const GATE_BLOCK := Vector2i(20, 12)
const NAME_AREA := Rect2i(3, 21, 29, 3)
const NAME_AFTER: int = 122 ## Behind the question and its arrow.
const SIGNS: Array[Rect2i] = [Rect2i(9, 3, 21, 4), Rect2i(2, 3, 28, 4)] ## Beside a picture, and alone.
const ABOUT_AREA := Rect2i(1, 8, 28, 14)
const TITLE_AREA := Rect2i(11, 0, 10, 2)
const BUTTON := Rect2i(13, 10, 6, 7)
const BUTTON_TOUCH := Rect2i(104, 80, 48, 56)
const BUTTON_CORNERS: int = 0x12 ## The colours beside the button's picture.
const PRESSED: Array[int] = [1, 2, 1, 0]
const NEAR := Rect2i(8, 80, 240, 224) ## How far the larger map scrolls.
const HIDDEN: Array = [ ## Of each hidden place: on the map, its ground, then both on the larger one; from, to, size.
	[[5, 3, 3, 2, 2, 2], [5, 0, 3, 1, 2, 3], [8, 4, 3, 16, 4, 4], [8, 0, 3, 16, 4, 4]],
	[[0, 3, 6, 2, 2, 2], [0, 0, 6, 1, 2, 3], [0, 4, 8, 16, 4, 4], [0, 0, 8, 16, 4, 4]],
	[[4, 5, 22, 13, 3, 3], [], [8, 8, 48, 42, 5, 6], []],
	[[2, 3, 27, 0, 2, 9], [2, 0, 26, 0, 3, 3], [4, 4, 57, 12, 4, 19], [4, 0, 57, 12, 4, 4]],
]
const CIRCLE: int = 16
const CIRCLE_BELOW: int = 36
const DOWNWARD: int = 2
const UPWARD: int = 4

var state: Gen4State
var mode: Mode
var cursor := HOME
var _texts: PackedStringArray
var _names: PackedStringArray
var _headers: PackedByteArray
var _matrix: Gen4Matrix
var _blocks: Dictionary = {} ## Where to what `tmap_block.dat` says of it.
var _flights: Array[Dictionary] = [] ## `{map, flag, row, block, special, open, sprite}`
var _over: Dictionary = {} ## The one the cursor is on.
var _blink: int = 0
var _trail: Array[Gen4Sprite] = [] ## Where the player came by, the last first.
var _trail_step: int = 0
var _pointer: Gen4Sprite
var _ring: Gen4Sprite ## Around the button as it is pressed.
var _name: Gen4Window
var _signs: Array[Gen4Window] = []
var _about: Gen4Window
var _title: Gen4Window
var _here: int = -1 ## The map under the cursor.
var _was: int = -1
var _near: bool = false ## The larger map is shown.
var _corner := Vector2i.ZERO ## Of the larger map.
var _way := Vector2i.ZERO
var _moving: int = 0 ## Steps left to the next block.
var _moved: bool = false
var _run: int = 0
var _rest: Rest = Rest.NONE
var _zoom: Zoom = Zoom.READY
var _pressing: int = -1
var _shows: bool = false ## Whether what the larger map says has to be written again.
var _said: Dictionary = {}
var _entered: bool = false


## [param where] is [method Gen4FieldPlaces.whereabouts].
func _init(game_data: GameData, game_state: Gen4State, how: Mode, where: Dictionary) -> void:
	super(game_data)
	state = game_state
	mode = how
	_texts = data.gen4_text(TEXTS[Gen4Layout.family(data.id)])
	_names = data.gen4_names(&"locations")
	_headers = files.member(&"table/map_headers")
	_matrix = Gen4Matrix.parse(files.member(&"map_matrix", 0))
	_read_blocks()
	var at: Vector2i = where.get("block", Vector2i.ZERO)
	cursor = at if at != Vector2i.ZERO else HOME
	_corner = cursor * 16 - Vector2i(104, 96)
	_open_screens()
	_open_sprites(where.get("trail", []))
	_scroll()
	_find()
	_write_name(_here)
	_hover(_here)
	if mode == Mode.WALL:
		bottom.brightness = DARK
		wipe(false, CIRCLE, 6, 1, false, _enter, [top] as Array[Gen4Surface])
	else:
		wipe_in_turn(false, top, bottom, Vector2i(CIRCLE, CIRCLE_BELOW), _enter)
	sound(&"SEQ_SE_DP_MEKURU")


func _enter() -> void:
	_entered = true


func _read_blocks() -> void:
	var rows: PackedByteArray = files.member(&"tmap_block.dat")
	var flags: PackedByteArray = files.member(&"tmap_flags.dat")
	for index: int in rows.decode_s32(0):
		var row: PackedInt32Array = []
		for word: int in 11:
			row.append(rows.decode_u16(4 + index * 24 + word * 2))
		var at := Vector2i(row[0], row[1])
		if _blocks.has(at):
			continue
		_blocks[at] = {
			"sign": row[2], "picture": row[3], "hidden": row[10],
			"texts": [[row[4], Vector2i(row[6], row[7]), _known(flags, 4 + index * 4)], [row[5], Vector2i(row[8], row[9]), _known(flags, 6 + index * 4)]],
		}


func _known(flags: PackedByteArray, at: int) -> bool: ## `TOWN_MAP_DESC_FLAG_*`: some things are only said once a place was seen.
	if at + 2 > flags.size() or flags[at] == 0:
		return true
	return state.flag(flags[at + 1] if flags[at] == 2 else Gen4FieldFlags.FLY_POINTS + flags[at + 1])


# --- What is drawn ---------------------------------------------------------------------------------------------

func _open_screens() -> void:
	top.colours.load(files, ARCHIVE, 0)
	bottom.colours.load(files, ARCHIVE, 1)
	for screen: Gen4Surface in [top, bottom]:
		screen.colours.put(Gen4Font.text_colours(data), TEXT_ROW * Gen4Palette.ROW)
		for number: int in [Layer.MAP, Layer.GROUND]:
			if screen == bottom:
				screen.layer(number).resize(64, 64)
			screen.layer(number).load_tiles(files, ARCHIVE, 19 if screen == top else 20)
			screen.layer(number).load_map(files, ARCHIVE, (24 if number == Layer.MAP else 22) if screen == top else (26 if number == Layer.MAP else 25))
	top.layer(Layer.MAP).add_up(28, 4)
	if mode != Mode.FLY: ## Without the arrow from the question to the name.
		var ground: Dictionary = Nds2d.screen(files.unpacked(ARCHIVE, 22))
		top.layer(Layer.GROUND).copy_map(ground["entries"], ground["width"], Rect2i(0, 21, 2, 3), Vector2i(16, 21))
	var above: Dictionary = Nds2d.screen(files.unpacked(ARCHIVE, 23))
	var near: Dictionary = Nds2d.screen(files.unpacked(ARCHIVE, 29))
	for place: int in HIDDEN.size():
		if Gen4FieldFlags.place_revealed(state, place):
			for part: int in 4:
				var row: Array = HIDDEN[place][part]
				var from: Dictionary = above if part < 2 else near
				if not row.is_empty():
					(top if part < 2 else bottom).layer(Layer.MAP + part % 2).copy_map(from["entries"], from["width"], Rect2i(row[0], row[1], row[4], row[5]), Vector2i(row[2], row[3]))
	bottom.layer(Layer.BUTTON).load_tiles(files, ARCHIVE, 21)
	bottom.layer(Layer.BUTTON).load_map(files, ARCHIVE, 28)
	_name = top.window(Layer.BUTTON, NAME_AREA, TEXT_ROW)
	_title = bottom.window(Layer.TEXT, TITLE_AREA, TEXT_ROW)
	_about = bottom.window(Layer.TEXT, ABOUT_AREA, SIGN_ROW)
	for area: Rect2i in SIGNS:
		_signs.append(bottom.window(Layer.TEXT, area, SIGN_ROW))
		_signs[-1].visible = false
	for window: Gen4Window in [_name, _title, _about]:
		window.colours(Gen4Font.INK, Gen4Font.SHADOW, 0)


func _open_sprites(trail: Array) -> void:
	top.sprite_colours.load(files, ARCHIVE, 2)
	bottom.sprite_colours.load(files, ARCHIVE, 3)
	_ring = bottom.sprite(Gen4Cells.open(files, ARCHIVE, 4, 5, 6), 0, Vector2i(128, 108))
	_ring.visible = false
	_pointer = _mark(7, cursor, 0, 0)
	_pointer.speed = Gen4Sprite.SPEED
	var player: Gen4Sprite = _mark(10, cursor, 1, 1 - state.gender)
	player.set_frame(state.gender)
	for block: Vector2i in trail:
		if mode != Mode.WALL and block != cursor and not _trail.any(func(dot: Gen4Sprite) -> bool: return Vector2i(dot.position) == _on_grid(block)):
			_trail.append(_mark(13, block, 2, 2))
			_trail[-1].visible = false
	var rows: PackedByteArray = files.member(&"table/town_map_flights")
	for at: int in range(0, rows.size() - FLIGHT_BYTES + 1, FLIGHT_BYTES):
		var place := Vector2i(rows.decode_u32(at + 12), rows.decode_u32(at + 16))
		var flight: Dictionary = {"map": rows.decode_u32(at), "row": FLIGHTS_ROW + rows[at + 9], "special": rows.decode_u16(at + 10), "block": place / GRID}
		flight["open"] = state.flag(Gen4FieldFlags.FLY_POINTS + rows.decode_u32(at + 4))
		flight["sprite"] = _mark(16, Vector2i.ZERO, 10, flight["row"] + 1 if flight["open"] else FLIGHTS_ROW)
		flight["sprite"].position = place + GRID_AT
		flight["sprite"].advance(float(rows[at + 8]))
		flight["sprite"].visible = flight["open"] or not int(flight["special"]) in [1, 2] ## Pal Park and Victory Road.
		_flights.append(flight)


func _mark(member: int, block: Vector2i, order: int, row: int) -> Gen4Sprite:
	var out: Gen4Sprite = top.sprite(Gen4Cells.open(files, ARCHIVE, member, member + 1, member + 2).one_row(), 0, _on_grid(block), Layer.MAP, order)
	out.row = row
	return out


static func _on_grid(block: Vector2i) -> Vector2i:
	return block * GRID + GRID_AT


# --- Steps -----------------------------------------------------------------------------------------------------

func step(pad: Gen4Pad) -> void:
	if _entered:
		_hear(pad)
		_follow()
	_light()
	_walk_trail()
	if _pressing >= 0:
		_press()
	if _shows:
		_shows = false
		_describe(_said)
	top.step_sprites()
	bottom.step_sprites()


func _hear(pad: Gen4Pad) -> void:
	if _zoom <= Zoom.HELD and mode == Mode.FLY and pad.hit(PokeButton.A):
		var flight: Dictionary = _flight_at(_here) if _blocks_here() else {}
		if flight.get("open", false):
			_close({"map": _here, "block": cursor})
	elif _zoom <= Zoom.HELD and pad.hit(PokeButton.B):
		_close({})
	elif _zoom <= Zoom.HELD:
		_steer(pad)


func _close(answer: Dictionary) -> void:
	_entered = false
	sound(&"SEQ_SE_DP_DECIDE")
	sound(&"SEQ_SE_DP_MEKURU2")
	if mode == Mode.WALL:
		wipe(true, CIRCLE, 6, 1, false, finish.bind(answer), [top] as Array[Gen4Surface])
	else:
		wipe_in_turn(true, bottom, top, Vector2i(CIRCLE_BELOW, CIRCLE), finish.bind(answer))


func _steer(pad: Gen4Pad) -> void:
	var held := Vector2i(int(pad.down(PokeButton.RIGHT)) - int(pad.down(PokeButton.LEFT)), int(pad.down(PokeButton.DOWN)) - int(pad.down(PokeButton.UP)))
	if _moving == 0 and _touch(pad):
		return
	if held == Vector2i.ZERO:
		if _rest == Rest.MOVING:
			_rest = Rest.STOPPED
	elif _moving == 0:
		var to: Vector2i = (cursor + held).clamp(PLACES.position, PLACES.end - Vector2i.ONE)
		_way = to - cursor
		cursor = to
		_moving = 3
		_run = _run + 1 if _moved else 0
		_moved = false
		_rest = Rest.MOVING


func _follow() -> void: ## `TownMap_UpdateBottomScreen`
	if _moved:
		if _rest == Rest.STOPPED:
			_write_name(_here)
			_hover(_here)
			_tell(_blocks_here())
			_moved = false
			_run = 0
			_rest = Rest.NONE
	elif _run == 1:
		_tell({})
	if _moving == 0:
		return
	var pace: int = 5
	if _moving == 3:
		pace = 6
		_pointer.position = _on_grid(cursor)
		_pointer.advance(1.0)
		_find()
		_write_name(_here)
	_moving -= 1
	_corner += _way * pace
	_scroll()
	if _moving == 0:
		_moved = true
		if _was != _here:
			_hover(-1)


func _scroll() -> void:
	for number: int in [Layer.MAP, Layer.GROUND]:
		bottom.layer(number).scroll = _corner.clamp(NEAR.position, NEAR.end)


func _find() -> void:
	_was = _here
	_here = _matrix.header(cursor.x, cursor.y, 0)


func _blocks_here() -> Dictionary: ## What is known of the place, nothing while it is hidden.
	var out: Dictionary = _blocks.get(cursor, {})
	if out.is_empty() or int(out["hidden"]) == 0:
		return out
	for place: int in HIDDEN.size():
		if int(out["hidden"]) >> place & 1 != 0 and Gen4FieldFlags.place_revealed(state, place):
			return out
	return {}


func _flight_at(map: int) -> Dictionary: ## The League has two and Route 221 is long, so those are looked for by their block.
	for flight: Dictionary in _flights:
		if flight["map"] == map and (flight["special"] == 0 or flight["block"] == cursor):
			return flight
	return {}


func _hover(map: int) -> void: ## `TownMap_UpdateHoveredFlyLocation`
	var flight: Dictionary = _flight_at(map)
	if not flight.get("open", false):
		flight = {}
	elif _over.is_empty():
		_blink = 0
	if not _over.is_empty() and flight != _over:
		_over["sprite"].row = _over["row"] + 1
	_over = flight


func _light() -> void:
	if _over.is_empty() or mode != Mode.FLY:
		return
	_over["sprite"].row = _over["row"] + (LIT_ROW - FLIGHTS_ROW if _blink < BLINK else 1)
	_blink = (_blink + 1) % (BLINK * 2)


func _walk_trail() -> void: ## One place after the other, the oldest first.
	if _trail.is_empty():
		return
	if _trail_step % TRAIL_PACE == 0:
		var now: int = _trail.size() - 1 - _trail_step / TRAIL_PACE % _trail.size()
		for index: int in _trail.size():
			_trail[index].visible = index == now
	_trail_step += 1


# --- The larger map --------------------------------------------------------------------------------------------

func _touch(pad: Gen4Pad) -> bool:
	if mode == Mode.WALL:
		return false
	if pad.touch == Gen4Pad.NO_TOUCH:
		if _zoom == Zoom.HELD:
			_zoom = Zoom.READY
	elif pad.touched and _zoom == Zoom.READY and _pressed(pad.touch):
		_zoom = Zoom.BUSY
		_pressing = 0
		return true
	return false


func _pressed(at: Vector2i) -> bool:
	return _near or BUTTON_TOUCH.has_point(at) and BUTTON_CORNERS >> bottom.layer(Layer.BUTTON).pixel(at) & 1 == 0


func _press() -> void: ## The button goes in and out before the screen changes.
	var screens: Array[Gen4Surface] = [bottom]
	var frame: int = _pressing
	_pressing += 1
	if _near:
		_pressing = -1
		sound(&"SEQ_SE_DP_MEKURU3")
		wipe(true, DOWNWARD, 8, 1, false, _turn.bind(false), screens)
	elif frame == 0:
		_ring.visible = true
		_ring.speed = 1.0
		_ring.play(0, true)
		_ring.set_frame(1)
		sound(&"SEQ_SE_DP_BUTTON9")
	elif frame < 10:
		if frame % 2 == 0:
			_draw_button(PRESSED[frame / 2 - 1])
	else:
		_pressing = -1
		_ring.visible = false
		_ring.speed = 0.0
		wipe(true, DOWNWARD, 8, 1, false, _turn.bind(true), screens)


func _draw_button(look: int) -> void:
	var looks: Dictionary = Nds2d.screen(files.unpacked(ARCHIVE, 27))
	bottom.layer(Layer.BUTTON).copy_map(looks["entries"], looks["width"], Rect2i(look * BUTTON.size.x, 0, BUTTON.size.x, BUTTON.size.y), BUTTON.position)


func _turn(near: bool) -> void: ## Behind the dark.
	_near = near
	bottom.layer(Layer.BUTTON).clear()
	_title.fill(0)
	if near:
		var looks: Dictionary = Nds2d.screen(files.unpacked(ARCHIVE, 27))
		bottom.layer(Layer.BUTTON).copy_map(looks["entries"], looks["width"], Rect2i(0, 7, 12, 2), Vector2i(10, 0))
		_title.write_centred(Gen4Font.of(data), _texts[1])
		_find()
		_write_name(_here)
		_hover(_here)
		_tell(_blocks_here())
	else:
		bottom.layer(Layer.BUTTON).load_map(files, ARCHIVE, 28)
		_describe({})
	wipe(false, UPWARD, 8, 1, false, func() -> void: _zoom = Zoom.HELD, [bottom] as Array[Gen4Surface])


# --- Words -----------------------------------------------------------------------------------------------------

func _name_of(map: int) -> String:
	if map == 0:
		if CORONET_BLOCKS.any(func(blocks: Rect2i) -> bool: return blocks.has_point(cursor)):
			map = CORONET
		elif cursor == GATE_BLOCK and Gen4Layout.family(data.id) == &"platinum":
			map = GATE
	return _names[Gen4MapHeader.parse(data.id, _headers, map)["label"]]


func _write_name(map: int) -> void:
	var font: Gen4Font = Gen4Font.of(data)
	_name.fill(0)
	if not _blocks_here().is_empty():
		var text: String = _name_of(map)
		_name.write(font, text, NAME_AFTER if mode == Mode.FLY else (Gen4Surface.SIZE.x - 48 - font.text_width(text)) / 2, 6)
	if mode == Mode.FLY:
		_name.write(font, _texts[0], 0, 6)


func _tell(about: Dictionary) -> void:
	if _near:
		_shows = true
		_said = about


func _describe(about: Dictionary) -> void: ## A signpost with the name, and what there is to say.
	_about.fill(0)
	for post: Gen4Window in _signs:
		post.visible = false
		post.unframe()
	if about.is_empty():
		return
	var kind: int = about["sign"]
	var post: Gen4Window = _signs[0 if kind < 2 else 1]
	bottom.colours.load(files, &"field_board", 1, SIGN_ROW, 1, kind)
	for text: Array in about["texts"]:
		if text[0] != NO_TEXT and text[2]:
			_about.write(Gen4Font.of(data), _texts[text[0]], text[1].x, text[1].y)
	post.visible = true
	post.sign_frame(data, kind, about["picture"])
	post.fill(Gen4Font.PAPER)
	post.write(Gen4Font.of(data, Gen4Font.MESSAGE), _name_of(_here))
