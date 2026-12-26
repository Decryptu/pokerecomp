class_name Gen4DressUpTable
extends RefCounted
## The lower screen while a Pokemon is dressed up (`ov22_02255D44.c`, `ov22_022589E0.c`): the case on the left, the Pokemon
## on the right, and the pen that takes things from one to the other.

signal told(line: String) ## The name of what the pen took, or why it may not be put down.

const Kind := Gen4DressUpPiece.Kind
const Key := Gen4DressUpButtons.Key
const PICTURES: StringName = Gen4DressUpFigure.PICTURES
const TEXTS: Dictionary[StringName, int] = {&"diamond": 337, &"platinum": 385, &"heartgold": 215}
const NAMES: Dictionary[StringName, int] = {&"diamond": 338, &"platinum": 386, &"heartgold": 216}
const BACKDROP_NAMES: Dictionary[StringName, int] = {&"diamond": 340, &"platinum": 388, &"heartgold": 218}
const DONE_TEXT: int = 0
const FULL_TEXT: int = 3

enum Layer { STAGE, FRAME, BACKDROP, LINING }
const USUAL_PRIORITIES := Vector2i(1, 0) ## Of the stage and of the frame around it,
const HELD_PRIORITIES := Vector2i(0, 1) ## and while something is carried from one side to the other.
const CARRIED_IN := Rect2i(10, 18, 236, 125) ## Where it can be seen then.
const FRAMES: int = 121 ## In [constant PICTURES]: tiles and a map for each of the two frames,
const LININGS: int = 129 ## for each of the two linings,
const COLOURS: int = 133
const BACKDROPS: int = 134 ## and for each backdrop tiles, colours and two maps.
const FILES_PER_BACKDROP: int = 4
const SAMPLES: int = 206
const FRAME_ROW: int = 2
const SLIDING_ROW: int = 5
const BACKDROP_ROW: int = 13
const BACKDROP_AT := Vector2i(17, 2) ## Tiles.
const LINING_AT := Vector2i(1, 16)
const SLIDING_AT := Vector2i(1, 0)
const SLIDING_TILE: int = 128
const LINING_STEP: int = 25
const LINING_SCROLLS: Array[int] = [-145, -16] ## In a contest it lies elsewhere, so that the new one leaves and the old one comes.
const STIRS_EVERY: int = 17 ## Steps between a backdrop's two maps.
const FREE_AT := Vector2i(192, 56) ## The Pokemon's middle.
const CONTEST_AT := Vector2i(192, 101)
const FLIGHT: int = 4 ## Steps back to the case.

var up: Gen4DressUp
var tray: Gen4DressUpTray
var buttons: Gen4DressUpButtons
var held: Gen4DressUpPiece
var stage: Gen4Stage
var _page: Gen4Page
var _files: Gen4Files
var _surface: Gen4Surface
var _texts: PackedStringArray
var _names: PackedStringArray
var _backdrop_names: PackedStringArray
var _contest: bool
var _pieces: Array[Gen4DressUpPiece] = []
var _actors: Dictionary[Gen4DressUpPiece, Gen4Actor] = {}
var _colours: Array[Gen4Palette] = [] ## The Pokemon's, then the accessories' rows.
var _offset := Vector2i.ZERO ## Of the pen from the corner of what it holds.
var _taken_at := Vector2i.ZERO
var _taken_from: int = -1 ## The page of the case, or -1 from beside the Pokemon.
var _flights: Array[Array] = [] ## Piece, way a step, end, steps left and page.
var _lining: int = 0
var _asks: bool = false
var _first: bool = false ## Diamond and Pearl.
var _stirs: Vector2i = Vector2i.ZERO ## Steps, and which map.


## [param rank] is a contest's, or -1 at leisure.
func _init(page: Gen4Page, state: Gen4State, mon: Dictionary, rank: int) -> void:
	_page = page
	_files = page.files
	_surface = page.bottom
	_contest = rank >= 0
	var family: StringName = Gen4Layout.family(page.data.id)
	_first = family == &"diamond"
	_texts = page.data.gen4_text(TEXTS[family])
	_names = page.data.gen4_text(NAMES[family])
	_backdrop_names = page.data.gen4_text(BACKDROP_NAMES[family])
	stage = Gen4Stage.on(_surface, USUAL_PRIORITIES.x)
	_set_priorities(USUAL_PRIORITIES)
	_surface.set_priority(Layer.BACKDROP, 2)
	_surface.set_priority(Layer.LINING, 3)
	darken(0)
	show_frame(0)
	_add_mon(mon, rank)
	show_backdrop(0)
	_fill_tray(state)
	lay_lining()
	buttons = Gen4DressUpButtons.new(page, _texts[DONE_TEXT])
	show()


func _add_mon(mon: Dictionary, rank: int) -> void: ## `ov22_022590D4`, `ov22_02256790`
	var picture: Array = Gen4Pics.picture(_page.data, mon, Gen4Pics.Face.FRONT, true)
	var lower: int = Gen4Pics.height(_page.data, mon, Gen4Pics.Face.FRONT, true)
	var image: Image = (picture[0] as Gen4Cells).image(0)
	var body := Gen4DressUpPiece.new(Kind.MON, 0, image.get_data(), image.get_size())
	var rows: Array[PackedByteArray] = [picture[1]]
	rows.append_array(Gen4DressUpFigure.accessory_colours(_files))
	for row: PackedByteArray in rows:
		_colours.append(Gen4Palette.new(Gen4Palette.ROW))
		_colours[-1].put(row)
	body.measure(lower if _contest or _first else -1)
	body.at = (CONTEST_AT + Vector2i(0, lower) if _contest else FREE_AT) - body.size / 2
	up = Gen4DressUp.new(body, Gen4DressUp.CONTEST_MOST[rank] if _contest else Gen4DressUp.FREE_MOST)
	_pieces.append(body)


func _fill_tray(state: Gen4State) -> void: ## `ov22_022567FC`
	var owned: Dictionary = state.extra.get("backdrops", {})
	var backdrops: Array[int] = []
	backdrops.assign(owned.keys())
	backdrops.sort_custom(func(one: int, other: int) -> bool: return int(owned[one]) < int(owned[other]))
	tray = Gen4DressUpTray.new(backdrops)
	var accessories: Dictionary = state.extra.get("accessories", {})
	for id: int in Gen4DressUpTray.LAST_ON_PAGE.back() + 1:
		for copy: int in int(accessories.get(id, 0)):
			_add(Kind.ACCESSORY, id, id + 1)
	for id: int in backdrops:
		_add(Kind.BACKDROP, id, SAMPLES + id)
	tray.settle()


func _add(kind: Kind, id: int, member: int) -> void:
	var source: Dictionary = Nds2d.characters(_files.unpacked(PICTURES, member))
	var piece := Gen4DressUpPiece.new(kind, id, source["pixels"], Vector2i(source["width"], source["height"]) * Nds2d.TILE)
	tray.add(piece)
	_pieces.append(piece)


# --- Backgrounds -----------------------------------------------------------------------------------------------

func show_frame(which: int) -> void: ## `ov22_02256948`
	var layer: Gen4Layer = _surface.layer(Layer.FRAME)
	layer.load_tiles(_files, PICTURES, FRAMES + which * 2)
	_map(layer, FRAMES + which * 2 + 1, Vector2i.ZERO, 0, FRAME_ROW)


func _map(layer: Gen4Layer, member: int, at: Vector2i, first_tile: int, row: int) -> void: ## `ov22_02259ABC`
	var map: Dictionary = Nds2d.screen(_files.unpacked(PICTURES, member))
	var entries: PackedInt32Array = map["entries"]
	for index: int in entries.size():
		layer.put_entry(at.x + index % int(map["width"]), at.y + index / int(map["width"]), (entries[index] & 0xFFF) + first_tile | row << 12)


func show_backdrop(id: int) -> void: ## `ov22_02257C88`
	up.backdrop = id
	var first: int = BACKDROPS + id * FILES_PER_BACKDROP
	_surface.layer(Layer.BACKDROP).load_tiles(_files, PICTURES, first)
	_surface.colours.load(_files, PICTURES, first + 1, BACKDROP_ROW, 1)
	_map(_surface.layer(Layer.BACKDROP), first + 2, BACKDROP_AT, 0, BACKDROP_ROW)


func stir() -> void: ## `ov22_02259838`: the backdrop's two pictures take turns.
	_stirs.x += 1
	if _stirs.x == STIRS_EVERY:
		_show_stirred(1 - _stirs.y)


func lie_still() -> void: ## `ov22_022598A0`
	_show_stirred(0)


func _show_stirred(which: int) -> void:
	_stirs = Vector2i(0, which)
	_map(_surface.layer(Layer.BACKDROP), BACKDROPS + up.backdrop * FILES_PER_BACKDROP + 2 + which, BACKDROP_AT, 0, BACKDROP_ROW)


func lay_lining() -> void: ## `ov22_022568DC`
	var layer: Gen4Layer = _surface.layer(Layer.LINING)
	layer.clear()
	_lay_lining(false)
	if _contest:
		_lay_lining(true)
	layer.scroll = Vector2i(0, LINING_SCROLLS[int(_contest)])


func _lay_lining(slides: bool) -> void:
	var layer: Gen4Layer = _surface.layer(Layer.LINING)
	layer.load_tiles(_files, PICTURES, LININGS + _lining * 2, SLIDING_TILE if slides else 0)
	_map(layer, LININGS + _lining * 2 + 1, SLIDING_AT if slides else LINING_AT, SLIDING_TILE if slides else 0, SLIDING_ROW if slides else FRAME_ROW)


func _slide_lining(began: bool) -> void: ## `ov22_022583A0`
	var layer: Gen4Layer = _surface.layer(Layer.LINING)
	if began:
		_lining = 1 - _lining
		_lay_lining(true)
	if tray.lining > 0:
		layer.scroll.y -= LINING_STEP
	else:
		_lay_lining(false)
		layer.scroll.y = LINING_SCROLLS[int(_contest)]


func _set_priorities(order: Vector2i) -> void: ## `ov22_02255390`, `ov22_02255360`
	stage.z_index = Gen4Surface.plane(order.x, Gen4Surface.LAYERS - 1)
	stage.window = CARRIED_IN if order == HELD_PRIORITIES else Rect2i(Vector2i.ZERO, Gen4Surface.SIZE)
	_surface.set_priority(Layer.FRAME, order.y)


func darken(sixteenths: int) -> void: ## `BrightnessController_StartTransition` for the frame's background and the lining's.
	var colours: Gen4Palette = _surface.colours
	colours.load(_files, PICTURES, COLOURS, FRAME_ROW, 1)
	if _asks:
		colours.load(_files, Gen4TouchYesNo.ARCHIVE, 0, SLIDING_ROW, 2)
	else:
		colours.load(_files, PICTURES, COLOURS, SLIDING_ROW, 1)
	colours.blend(FRAME_ROW * Gen4Palette.ROW, (SLIDING_ROW + 2 - FRAME_ROW) * Gen4Palette.ROW, Color.BLACK, sixteenths, colours.bytes.duplicate())
	_surface.layer(Layer.LINING).modulate = Color.WHITE * (1.0 - sixteenths / 16.0) + Color(0, 0, 0, 1) # What is written on it.


func ask_over() -> void: ## `ov22_022571D4`: empties the lining's background for a question over all else.
	_asks = true
	var layer: Gen4Layer = _surface.layer(Layer.LINING)
	layer.clear()
	layer.scroll = Vector2i.ZERO
	stage.z_index = Gen4Surface.plane(2, Gen4Surface.LAYERS - 1)
	_surface.set_priority(Layer.FRAME, 1)
	_surface.set_priority(Layer.BACKDROP, 3)
	_surface.set_priority(Layer.LINING, 0)


func ask_no_more() -> void:
	_asks = false
	_set_priorities(USUAL_PRIORITIES)
	_surface.set_priority(Layer.BACKDROP, 2)
	_surface.set_priority(Layer.LINING, 3)
	lay_lining()


func slide_room(by: Vector2i) -> void: ## `ov22_02257098`: the Pokemon and all that is around it, from the next step on,
	for piece: Gen4DressUpPiece in up.on_mon + up.beside:
		piece.at += by


func scroll_room(by: Vector2i) -> void: ## and what is behind it, at once.
	for layer: Layer in [Layer.FRAME, Layer.BACKDROP]:
		_surface.layer(layer).scroll -= by


# --- The pen ---------------------------------------------------------------------------------------------------

func step(pad: Gen4Pad, presses: bool) -> bool: ## Whether the last button was pressed. [param presses] tells whether the pen does anything.
	var done: bool = false
	if presses:
		if pad.touched:
			_take(pad.touch)
		elif pad.touch != Gen4Pad.NO_TOUCH:
			_carry(pad.touch)
		elif pad.lifted:
			_put_down()
		done = _press(buttons.step(pad))
	move()
	return done


func move() -> void: ## What goes on by itself.
	if tray.sliding:
		var before: int = tray.lining
		tray.step()
		if tray.lining > 0 or before > 0:
			_slide_lining(before == 0)
	_fly()
	show()
	buttons.show()


func _press(button: int) -> bool:
	match button:
		Key.NEXT, Key.BACK:
			tray.turn(button == Key.NEXT)
		Key.ACCESSORIES, Key.BACKDROPS:
			var tab: int = button - Key.ACCESSORIES
			if tray.open != tab:
				tray.show(tab)
		Key.DONE:
			return not tray.sliding
	return false


func _take(pen: Vector2i) -> void: ## `ov22_02258A48`
	var from_room: bool = Gen4DressUp.ROOM.has_point(pen)
	var piece: Gen4DressUpPiece
	if from_room:
		piece = up.find(pen)
		if piece == up.mon and _contest:
			piece = null
	elif Gen4DressUpTray.TRAY.has_point(pen):
		piece = tray.find(pen)
	if piece == null:
		return
	held = piece
	_offset = pen - piece.at
	_taken_at = piece.at
	_taken_from = -1
	if from_room:
		up.lift(piece)
	else:
		_taken_from = tray.shown_page(piece)
		tray.take(piece)
	if piece.kind != Kind.MON:
		piece.depth = 0
	_set_priorities(HELD_PRIORITIES)
	_page.sound(&"SEQ_SE_DP_SYARAAN" if piece.kind == Kind.BACKDROP else &"SEQ_SE_DP_BOX02")
	if piece.kind == Kind.BACKDROP:
		show_backdrop(piece.id)
	if piece.kind != Kind.MON:
		told.emit((_backdrop_names if piece.kind == Kind.BACKDROP else _names)[piece.id])


func _carry(pen: Vector2i) -> void: ## `ov22_02258D4C`
	if held == null:
		return
	if held.kind == Kind.MON:
		up.move_mon(pen - _offset)
	elif held.kind == Kind.ACCESSORY:
		held.at = pen - _offset


func _put_down() -> void: ## `ov22_02258BB8`
	if held == null:
		return
	var piece: Gen4DressUpPiece = held
	held = null
	match piece.kind:
		Kind.MON:
			up.put_mon()
			_page.sound(&"SEQ_SE_DP_BOX02")
			_set_priorities(USUAL_PRIORITIES)
		Kind.BACKDROP:
			_send_back(piece, _taken_at, _taken_from)
		_:
			_put_accessory(piece)


func _put_accessory(piece: Gen4DressUpPiece) -> void:
	var area: Rect2i = piece.area()
	if Gen4DressUp.ROOM.has_point(area.position) and Gen4DressUp.ROOM.has_point(area.end):
		if up.put(piece):
			_page.sound(&"SEQ_SE_DP_BOX01")
			_set_priorities(USUAL_PRIORITIES)
			return
		_page.sound(&"SEQ_SE_DP_HYUN2")
		told.emit(_texts[FULL_TEXT])
		_send_back(piece, _taken_at, maxi(_taken_from, 0))
		return
	var rect: Rect2i = piece.rect()
	var to: Vector2i = piece.at
	if Gen4DressUpTray.TRAY.has_point(rect.position) and Gen4DressUpTray.TRAY.has_point(rect.end):
		_page.sound(&"SEQ_SE_DP_BOX02")
	else:
		_page.sound(&"SEQ_SE_DP_HYUN2")
		to = Gen4DressUpTray.scattered(piece.size) if _taken_from < 0 else _taken_at
	_send_back(piece, to, _taken_from if _taken_from >= 0 else tray.page_of(piece))


func _send_back(piece: Gen4DressUpPiece, to: Vector2i, page: int) -> void: ## `ov22_02258F4C`
	_flights.append([piece, (to - piece.at) / FLIGHT, to, FLIGHT, page])


func _fly() -> void: ## `ov22_02258FC0`
	if tray.sliding:
		return
	for flight: Array in _flights.duplicate():
		var piece: Gen4DressUpPiece = flight[0]
		flight[3] -= 1
		if flight[3] >= 0 and (flight[1] != Vector2i.ZERO or _first):
			piece.at += flight[1]
			continue
		piece.at = flight[2]
		tray.put(piece, flight[4])
		_flights.erase(flight)
		if held == null:
			_set_priorities(USUAL_PRIORITIES)


# --- What is seen ----------------------------------------------------------------------------------------------

func show() -> void:
	for piece: Gen4DressUpPiece in _pieces:
		var actor: Gen4Actor = _actors.get(piece)
		if actor == null:
			if not piece.shown:
				continue
			actor = stage.add(Gen4Actor.new(Gen4Cells.picture(piece.pixels, piece.size.x, piece.size.y), _colours_of(piece)))
			_actors[piece] = actor
		elif not piece.shown:
			stage.remove(actor)
			_actors.erase(piece)
			continue
		actor.position = piece.at + piece.size / 2
		actor.depth = piece.depth


func _colours_of(piece: Gen4DressUpPiece) -> Gen4Palette:
	if piece.kind != Kind.BACKDROP:
		return _colours[0 if piece.kind == Kind.MON else 1 + Gen4DressUpFigure.accessory_row(_files, piece.id)]
	var out := Gen4Palette.new(Gen4Palette.ROW)
	out.put(Nds2d.palette(_files.unpacked(PICTURES, BACKDROPS + piece.id * FILES_PER_BACKDROP + 1)))
	return out
