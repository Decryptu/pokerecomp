class_name Gen3ConditionView
extends RefCounted # A condition graph's page: the graph over it, the name and the picture beside it as they come and go, the sheen's sparkles and the party's balls. Its [constant LOOKS] are the PokéNav's, and the one a Pokéblock is given on.

const SPEEDS: Dictionary = {&"ruby": 16, &"emerald": 24} # The picture's.
const AWAY: int = -80
const NAME := Vector2i(104, 8) # On the page, and so scrolled with it; the row's own ink starts a line lower on Emerald.
const LOOKS: Dictionary = { # Each layer's tiles, map, palette, that one's bank and the first tile; how far the page and the box behind the picture are scrolled up; the picture's corner; `waits` where the graph stands still until the next picture comes.
	&"pokenav": {
		&"ruby": {"page": ["tiles", "map", "palette", 2, 0x280], "graph": ["tiles", "graph_map", "graph_palette", 3, 0x280], "back": ["back_tiles", "back_map", "back_palette", 13, 0x100],
			"rise": 0, "back_rise": 0, "picture": Vector2i(6, 72), "waits": false},
		&"emerald": {"page": ["tiles", "map", "palette", 1, 0], "graph": ["graph_tiles", "graph_map", "graph_palette", 3, 0], "rise": 0, "picture": Vector2i(6, 72), "waits": true},
	},
	&"pokeblock": {
		&"ruby": {"page": ["tiles", "map", "palette", 2, 0x280], "graph": ["tiles", "graph_map", "graph_palette", 3, 0x280], "back": ["back_tiles", "back_map", "back_palette", 13, 0x100],
			"rise": 6, "back_rise": 40, "picture": Vector2i(6, 32), "waits": false},
		&"emerald": {"page": ["use_tiles", "use_map", "use_palette", 2, 0x280], "graph": ["use_tiles", "use_graph_map", "graph_palette", 3, 0x280], "back": ["use_back_tiles", "use_back_map", "use_back_palette", 13, 0x100],
			"rise": 0, "back_rise": 34, "picture": Vector2i(6, 38), "waits": false},
	},
}
const SCREEN := Rect2i(0, 0, 30, 32) # As much as scrolling shows.
const WEIGHTS := Vector2(11.0 / 16.0, 4.0 / 16.0) # `BLDALPHA`: the graph's and the page's under it.
const BALLS := Vector2i(218, 0)
const EMPTY_BALL: int = 222
const CANCEL: int = 214
const BALL_STEP: int = 20
const SPARKLES: Array[Vector2i] = [Vector2i(0, -35), Vector2i(20, -28), Vector2i(33, -10), Vector2i(33, 10), Vector2i(20, 28), Vector2i(0, 35), Vector2i(-20, 28), Vector2i(-33, 10), Vector2i(-33, -10), Vector2i(-20, -28)]
const SPARKLE_FRAMES: int = 35
const SPARKLE_HOLD: int = 5
const SPARKLE_STEP: int = 16
const SPARKLE_REST: int = 61

var engine: StringName
var rows: Array[Dictionary] = [] # [Gen3PokenavMons]' rows.
var index: int = 0 # One past the last is CANCEL.
var shown: int = 0 # The row the name and the picture are of.
var pieces: Gen3PokenavMonArt
var assets: Gen3Assets
var overlay: Array = [] # A run of cells over the page's map, and where they go.
var _data: GameData
var _look: Dictionary
var _from: Array[Vector2i] = Gen3ConditionGraph.EMPTY
var _to: Array[Vector2i] = Gen3ConditionGraph.EMPTY
var _step: int = 0
var _drawn: bool = false # The graph waits for its page to be lit.
var _slide: int = AWAY
var _shines: Array[Vector2i] = [] # How many sparkles after the first go round, and for how long they have.
var _moves: Array[Callable] = []


func _init(data: GameData, look: StringName, box: Gen3MenuBox, mons: Gen3PokenavMons) -> void:
	_data = data
	engine = box.engine
	_look = LOOKS[look][engine]
	assets = data.gen3_assets(&"condition")
	pieces = Gen3PokenavMonArt.new(assets, box, mons)


func on_mon() -> bool:
	return index < rows.size()


func mon() -> Dictionary: # The chosen one.
	return rows[index]["mon"]


func show(row: int) -> void: # Everything of [param row] in its place at once, but its sparkles.
	index = row
	shown = row
	_shines.clear()
	_moves.clear()
	morph()
	_from = _to
	_step = Gen3ConditionGraph.STEPS
	_slide = 0 if on_mon() else AWAY


func enter() -> void: # Queues [method move]'s: the graph grows as the picture comes.
	_moves = [_once(morph), _come, _once(shine)]


func go(to: int) -> void: # Queues the way from this row to another.
	var had: bool = on_mon()
	index = to
	_shines.clear()
	morph()
	if not had:
		_moves = [_once(_change), _come, _once(shine)]
	elif not on_mon():
		_moves = [_part, _once(_change)]
	else:
		_moves = [_turn, _once(_change), _come, _once(shine)]


func leave() -> void:
	_shines.clear()
	morph(false)
	_moves = [_part, _once(func() -> void: _drawn = false)]


func move() -> bool: # One frame of what is queued; true once nothing is left.
	if not _moves.is_empty() and _moves[0].call():
		_moves.pop_front()
	return _moves.is_empty()


static func _once(action: Callable) -> Callable:
	return func() -> bool:
		action.call()
		return true


func morph(whole: bool = true) -> void: # Points the graph at the chosen one's condition, or at nothing.
	_drawn = true
	_from = _to
	_to = Gen3ConditionGraph.corners(mon()["contest"], assets.bytes("lengths")) if whole and on_mon() else Gen3ConditionGraph.EMPTY
	_step = 0


func grow() -> bool: # `ConditionGraph_TryUpdate`; true once it has its shape.
	_step = mini(_step + 1, Gen3ConditionGraph.STEPS)
	return _step == Gen3ConditionGraph.STEPS


func _change() -> void:
	shown = index


func _come() -> bool: # `ConditionMenu_UpdateMonEnter`.
	var still: bool = grow()
	_slide = mini(_slide + int(SPEEDS[engine]), 0)
	return still and _slide == 0


func _part() -> bool: # `ConditionMenu_UpdateMonExit`.
	var still: bool = grow()
	_slide = maxi(_slide - int(SPEEDS[engine]), AWAY)
	return still and _slide == AWAY


func _turn() -> bool: # The picture leaves for the next one's.
	if not _look["waits"] or _step == 0:
		grow()
	_slide = maxi(_slide - int(SPEEDS[engine]), AWAY)
	return _slide == AWAY


func shine() -> void: # Adds the chosen one's sparkles to those that are going round.
	if on_mon():
		_shines.append(Vector2i(Gen3ConditionGraph.sparkles(int(mon()["contest"][5])), 0))


func dull() -> void:
	_shines.clear()


func tick() -> void:
	for each: int in _shines.size():
		_shines[each].y += 1


static func sparkles(count: int, time: int) -> Array[Vector2i]: # Which shine at [param time], and with which frame: one after the other, and with [constant Gen3ConditionGraph.SPARKLES] all at once between rounds.
	var out: Array[Vector2i] = []
	var full: bool = count == Gen3ConditionGraph.SPARKLES
	var turn: int = count * SPARKLE_STEP + 1 + SPARKLE_FRAMES
	var at: int = (time + (turn if full else 0)) % (turn + SPARKLE_REST + (SPARKLE_FRAMES if full else 0))
	for which: int in count + 1:
		var since: int = at - turn if full and at >= turn else at - which * SPARKLE_STEP - 1
		if since >= 0 and since < SPARKLE_FRAMES:
			out.append(Vector2i(which, since / SPARKLE_HOLD))
	return out


func load_all() -> Array[Callable]: # Each makes one of the page's pictures ahead of its first frame.
	return [_page, _filled, _back, _picture]


func draw(canvas: Gen3Canvas) -> void:
	var rise: int = _look["rise"]
	canvas.draw(_page(), Vector2i(0, -rise))
	if _drawn and _step > 0:
		Gen3ConditionGraph.draw(canvas, _filled(), Gen3ConditionGraph.between(_from, _to, _step - 1), rise)
	if _look.has("back"):
		canvas.draw(_back(), Vector2i(0, -int(_look["back_rise"])))
	if shown < rows.size():
		canvas.draw(pieces.row(rows[shown], "page"), NAME - Vector2i(0, rise))
		if _slide > AWAY:
			canvas.draw(_picture(), (_look["picture"] as Vector2i) + Vector2i(_slide, 0))


func draw_sparkles(canvas: Gen3Canvas) -> void:
	for shine_row: Vector2i in _shines:
		for sparkle: Vector2i in sparkles(shine_row.x, shine_row.y):
			canvas.draw(sprite("sparkle_tiles", "sparkle_palette", Vector2i(16, 16), sparkle.y * 4), (_look["picture"] as Vector2i) + Vector2i(24, 24) + SPARKLES[sparkle.x])


func draw_balls(canvas: Gen3Canvas) -> void:
	for slot: int in Gen3Mon.PARTY_SIZE:
		var at: int = BALLS.y + slot * BALL_STEP
		if slot < rows.size():
			canvas.draw(sprite("ball_tiles", "ball_palette", Vector2i(16, 16), 0 if slot == index else 4), Vector2i(BALLS.x, at))
		else:
			canvas.draw(sprite("empty_tiles", "ball_palette", Vector2i(8, 8), 0), Vector2i(EMPTY_BALL, at))
	canvas.draw(sprite("cancel_tiles", "ball_palette", Vector2i(32, 16), 0, int(on_mon())), Vector2i(CANCEL, BALLS.y + Gen3Mon.PARTY_SIZE * BALL_STEP))


func sprite(tiles: String, palette: String, size: Vector2i, first: int, bank: int = 0) -> Image:
	return pieces.made("%s_%d_%d" % [tiles, first, bank], func() -> Image:
		return Gen3Canvas.tiles(assets.bytes(tiles), Gen3Canvas.colors(assets.bytes(palette)), size.x / 8, first, size.x * size.y / 64, bank))


func _layer(name: String, area: Rect2i = SCREEN, alpha: float = 1.0, dark: bool = false) -> Image:
	var layer: Array = _look[name]
	var colors: PackedInt32Array = Gen3Canvas.colors(assets.bytes(layer[2]))
	if alpha < 1.0:
		for entry: int in range(1, colors.size()):
			colors[entry] = (0 if dark else colors[entry] & 0xFFFFFF) | roundi(alpha * 255.0) << 24
	var cells: PackedByteArray = assets.bytes(layer[1])
	if name == "page" and not overlay.is_empty():
		cells = pieces.with_box(cells, overlay[0], overlay[1])
	return Gen3Canvas.tilemap(assets.bytes(layer[0]), cells, colors, area.size, {"stride": 32, "bank": layer[3], "base": layer[4], "from": area.position})


func _page() -> Image:
	return pieces.made("page", _layer.bind("page"))


func _back() -> Image: # The box behind the picture.
	return pieces.made("back", _layer.bind("back")) if _look.has("back") else null


func _picture() -> Image:
	return Gen3Pictures.mon(_data, rows[shown]["mon"]) if shown < rows.size() else null


func _filled() -> Image: # The page as it looks through the graph.
	return pieces.made("filled", _fill)


func _fill() -> Image:
	var area: Rect2i = Gen3ConditionGraph.AREA
	var canvas := Gen3Canvas.new(Gen3Canvas.CLEAR, area.size * 8)
	canvas.draw(_page(), Vector2i.ZERO, Rect2i(area.position * 8, area.size * 8))
	canvas.draw(_layer("graph", area, 1.0 - WEIGHTS.y / (1.0 - WEIGHTS.x), true), Vector2i.ZERO)
	canvas.draw(_layer("graph", area, WEIGHTS.x), Vector2i.ZERO)
	return canvas.image
