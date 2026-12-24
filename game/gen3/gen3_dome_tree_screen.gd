class_name Gen3DomeTreeScreen
extends Gen3MenuScreen # `ShowDomeTourneyTree`: the sixteen names of [method Gen3FrontierDome.bracket] and how far each has come, with a card behind every one of them and every match.

const CLOSE: int = 31 # After sixteen trainers and fifteen matches.
const MOVES: Array[int] = [PokeButton.UP, PokeButton.DOWN, PokeButton.LEFT, PokeButton.RIGHT]
const NOWHERE: int = 0xFF
const TILES := Vector2i(32, 32)
const BALLS: int = 20 # The Poké Ball's tiles, then those of the one pointed at.
const CANCEL: int = 8
const EXIT: int = 40
const BUTTON := Vector2i(202, 4)
const TITLE := Rect2i(64, 9, 112, 16)
const NAMES_TOP: int = 24
const NAMES_LEFT: int = 61 # Where the left side's end, and the right side's begin.
const NAMES_RIGHT: int = 179
const NAME_ROW: int = 16
const SPACING: int = 2
const LIT: Array[int] = [14, 13]
const OUT: Array[int] = [11, 13]
const OWN: Array[int] = [3, 4]
const RISE: int = 11 # Where the second layer of lines starts.
const TURN: int = 91 # The row from which it lies over the first.
const FALLING_GAPS: Array[Rect2i] = [Rect2i(152, 42, 3, 8), Rect2i(85, 42, 3, 8), Rect2i(152, 75, 3, 7), Rect2i(85, 75, 3, 7), Rect2i(144, 58, 8, 17), Rect2i(88, 58, 8, 17)]
const RISING_GAPS: Array[Rect2i] = [Rect2i(152, 95, 3, 8), Rect2i(85, 95, 3, 8), Rect2i(152, 127, 3, 8), Rect2i(85, 127, 3, 8), Rect2i(144, 103, 8, 16), Rect2i(88, 103, 8, 16)]
const PAUSE: int = 64 # Before the results can be left.

var bracket: Dictionary
var trainers: Array
var cursor: int = 0
var at: int # The battle to come, counted from 0.
var settled: int # The last round whose losers are out and whose winners have moved on, or -1.
var _still: bool # The results between two rounds, where nothing is chosen.
var _drift: int = 0
var _wait: int = PAUSE
var _art: Gen3Assets
var _colors: PackedInt32Array
var _made: Dictionary = {}


func _init(game_data: GameData, event_data: Gen3EventData, screen_options: Dictionary = {}) -> void:
	super(game_data, event_data, screen_options)
	vocabulary = &"dome"
	bracket = options["bracket"]
	trainers = bracket["trainers"]
	at = int(bracket["battle"])
	_still = options.get("results", false)
	settled = at if options.get("over", false) else at - 2 if _still else at - 1
	_art = data.gen3_assets(&"dome")
	_colors = Gen3Canvas.colors(_art.bytes("palette"))
	fade_in(_announce if _still else _choose)


func animate() -> void:
	_drift += 1


func _announce() -> void: # The round just played.
	settled = at - 1
	_made.erase("tree")
	task(func() -> void:
		_wait -= 1
		if _wait <= 0:
			task(_await_key))


func _await_key() -> void:
	if PokeButton.A in pressed or PokeButton.B in pressed:
		leave({})


func _choose() -> void: # `UpdateTourneyTreeCursor`, which heeds one key at a time.
	var alone: int = pressed[0] if pressed.size() == 1 else 0
	if alone == PokeButton.B or PokeButton.A in pressed:
		sound("select")
		if alone == PokeButton.B or cursor == CLOSE:
			leave({})
		else:
			nest(Gen3DomeCardScreen.new(data, events, {"bracket": bracket, "place": cursor}), _back)
	elif alone in MOVES:
		var to: int = _art.bytes("cursor_moves")[(cursor * 5 + at) * MOVES.size() + MOVES.find(alone)]
		if to != NOWHERE:
			sound("select")
			cursor = to


func _back(answer: Dictionary) -> void:
	cursor = int(answer["place"])
	_drift = 0
	fade_in(_choose)


func draw(canvas: Gen3Canvas) -> void:
	canvas.fill(Rect2i(Vector2i.ZERO, Gen3Canvas.SIZE), Gen3Canvas.colors(_art.bytes("palette").slice(0, 2), true)[0])
	var falling: Array = [_layer("line_down_map"), -(_drift >> 1), FALLING_GAPS, 0]
	var rising: Array = [_layer("line_up_map"), RISE + (_drift >> 1), RISING_GAPS, TURN]
	for layer: Array in [rising, falling]:
		_draw_lines(canvas, layer, Rect2i(0, 0, Gen3Canvas.SIZE.x, TURN))
	for layer: Array in [falling, rising]:
		_draw_lines(canvas, layer, Rect2i(0, TURN, Gen3Canvas.SIZE.x, Gen3Canvas.SIZE.y - TURN))
	canvas.draw(_tree(), Vector2i.ZERO)
	if _still:
		return
	for place: int in CLOSE:
		canvas.draw(_button(BALLS + 4 * int(place == cursor), 2, 4, 0), Vector2i(_art.bytes("ball_places")[place * 2], _art.bytes("ball_places")[place * 2 + 1]) - Vector2i(8, 8))
	canvas.draw(_button((EXIT if options.get("over", false) else CANCEL) - 8 * int(cursor == CLOSE), 4, 8, 1), BUTTON)


func _draw_lines(canvas: Gen3Canvas, layer: Array, rows: Rect2i) -> void: # A layer over the other is cut open where the tree's own lines cross it.
	var band := Gen3Canvas.new(Gen3Canvas.CLEAR)
	band.draw_wrapped(layer[0], Vector2i(0, layer[1]), rows)
	if rows.position.y == layer[3]:
		for gap: Rect2i in layer[2]:
			band.image.fill_rect(gap, Color.TRANSPARENT)
	canvas.draw(band.image, Vector2i.ZERO)


func _layer(map: String) -> Image:
	if not _made.has(map):
		_made[map] = Gen3Canvas.tilemap(_art.bytes("line_tiles"), _art.bytes(map), _colors, TILES)
	return _made[map]


func _button(first: int, columns: int, count: int, bank: int) -> Image:
	if not _made.has(first):
		_made[first] = Gen3Canvas.tiles(_art.bytes("buttons"), Gen3Canvas.colors(_art.bytes("button_palette")), columns, first, count, bank)
	return _made[first]


func _tree() -> Image:
	if not _made.has("tree"):
		_made["tree"] = _draw_tree()
	return _made["tree"]


func _draw_tree() -> Image:
	var map: PackedByteArray = _art.bytes("tree_map").duplicate()
	for rank: int in trainers.size():
		_advance(map, rank, int(trainers[rank]["at"]) - 1 if trainers[rank]["out"] else settled)
	var out: Image = Gen3Canvas.tilemap(_art.bytes("tree_tiles"), map, _colors, TILES)
	var inks: PackedInt32Array = Gen3Canvas.colors(_art.bytes("text_palette"))
	var title: String = words("title")
	font.draw(out, TITLE.position + Vector2i((TITLE.size.x - font.width(title, Gen3Font.SHORT, SPACING)) / 2, 0), title, _pair(inks, LIT), Gen3Font.SHORT, {"spacing": SPACING})
	for place: int in trainers.size():
		var trainer: Dictionary = trainers[Gen3FrontierDome.ORDER[place]]
		var gone: bool = trainer["out"] and int(trainer["at"]) <= settled
		var left: int = NAMES_LEFT - font.width(trainer["name"], Gen3Font.SHORT, SPACING) if place < 8 else NAMES_RIGHT
		font.draw(out, Vector2i(left, NAMES_TOP + place % 8 * NAME_ROW), trainer["name"], _pair(inks, OWN if trainer["player"] else OUT if gone else LIT), Gen3Font.SHORT, {"spacing": SPACING})
	return out


static func _pair(inks: PackedInt32Array, row: Array[int]) -> PackedInt32Array:
	return [inks[row[0]], inks[row[1]]]


func _advance(map: PackedByteArray, rank: int, last: int) -> void: # `DrawTourneyAdvancementLine`: a trainer's way up to round [param last].
	if last < 0:
		return
	var from: int = rank * Gen3DomeAssets.PIECES.reduce(func(sum: int, count: int) -> int: return sum + count, 0)
	for before: int in last:
		from += Gen3DomeAssets.PIECES[before]
	var pieces: PackedByteArray = _art.bytes("line_pieces")
	for piece: int in range(from, from + Gen3DomeAssets.PIECES[last]):
		var cell: int = piece * Gen3DomeAssets.PIECE_BYTES
		map.encode_u16((pieces[cell + 1] * TILES.x + pieces[cell]) * 2, pieces.decode_u16(cell + 2))
