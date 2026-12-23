class_name Gen3ConditionScreen
extends Gen3PokenavPage # A Pokémon's contest condition as a graph, with its sheen: the party's one after the other, or a search's from [Gen3PokenavMonList]. Options: `rows` and `index` for the latter, with its `category`.

const SPEEDS: Dictionary = {&"ruby": 16, &"emerald": 24} # The picture's.
const AWAY: int = -80
const PICTURE := Vector2i(6, 72)
const NAME: Dictionary = {&"ruby": Vector2i(104, 8), &"emerald": Vector2i(104, 8)} # The row's own ink starts a line lower on Emerald.
const LAYERS: Dictionary = { # Palette banks and first tiles of the page, the graph and what is behind the picture.
	&"ruby": {"page": [2, 0x280], "graph": [3, 0x280], "back": [13, 0x100]},
	&"emerald": {"page": [1, 0], "graph": [3, 0]},
}
const SCREEN := Rect2i(0, 0, 30, 20)
const WEIGHTS := Vector2(11.0 / 16.0, 4.0 / 16.0) # `BLDALPHA`: the graph's and the page's under it.
const BALLS := Vector2i(218, 0)
const EMPTY_BALL: int = 222
const CANCEL: int = 214
const BALL_STEP: int = 20
const MARKS := Vector2i(176, 28)
const MARK_MENU := Vector2i(176, 32)
const SPARKLES: Array[Vector2i] = [Vector2i(0, -35), Vector2i(20, -28), Vector2i(33, -10), Vector2i(33, 10), Vector2i(20, 28), Vector2i(0, 35), Vector2i(-20, 28), Vector2i(-33, 10), Vector2i(-33, -10), Vector2i(-20, -28)]
const SPARKLE_FRAMES: int = 35
const SPARKLE_HOLD: int = 5
const SPARKLE_STEP: int = 16
const SPARKLE_REST: int = 61

var rows: Array[Dictionary] = []
var index: int = 0 # One past the party's last is CANCEL.
var mark_menu: Gen3MarkMenu
var _search: bool = false
var _mons: Gen3PokenavMons
var _pieces: Gen3PokenavMonArt
var _assets: Gen3Assets
var _from: Array[Vector2i] = Gen3ConditionGraph.EMPTY
var _to: Array[Vector2i] = Gen3ConditionGraph.EMPTY
var _step: int = 0
var _drawn: bool = false # The graph waits for the page to be lit.
var _slide: int = AWAY
var _shown: int = 0 # The row the name and the picture are of.
var _sparkle: int = -1


static func for_mode(data: GameData, events: Gen3EventData, options: Dictionary) -> Gen3Screen: # The PokéNav's `condition`: `mode` `party`, or `search` for a `category`.
	return Gen3PokenavMonList.new(data, events, options) if options.get("mode", &"party") == &"search" else Gen3ConditionScreen.new(data, events, options)


func _init(data: GameData, events: Gen3EventData, options: Dictionary = {}) -> void:
	super(data, events, options)
	_search = options.has("rows")
	_assets = data.gen3_assets(&"condition")
	_mons = Gen3PokenavMons.new(data, events)
	_pieces = Gen3PokenavMonArt.new(_assets, box, _mons)
	rows.assign(options["rows"] if _search else _mons.party())
	index = options.get("index", 0)
	_shown = index
	help = "mon" if _search else ("none" if engine == &"ruby" else "")
	titles.assign(["condition", Gen3PokenavMons.CATEGORIES[int(options["category"])] if _search else "party"])
	if _search:
		_title_ticks = TITLE_FRAMES[engine]
	enter([call_once(_morph), _come, call_once(_shine)], [_page, _filled, _back, _picture])


func idle() -> void:
	var way: int = int(PokeButton.DOWN in _held) - int(PokeButton.UP in _held)
	var to: int = clampi(index + way, 0, rows.size() - 1) if _search else posmod(index + way, rows.size() + 1)
	if to != index:
		play("select")
		_go(to)
	elif PokeButton.B in _pressed or (PokeButton.A in _pressed and index == rows.size()):
		_leave()
	elif PokeButton.A in _pressed and _search:
		play("select")
		help = "marking"
		mark_menu = Gen3MarkMenu.new(_data, box, int(rows[index]["mon"].get("markings", 0)))
		run([_read_marks])


func _read_marks() -> bool:
	var did: StringName = mark_menu.step(_pressed)
	if did != &"":
		play("select")
	if did == &"taken":
		rows[index]["mon"]["markings"] = mark_menu.marks
	if did not in [&"taken", &"left"]:
		return false
	mark_menu = null
	help = "mon"
	return true


func _go(to: int) -> void:
	var had: bool = index < rows.size()
	index = to
	_sparkle = -1
	_morph()
	if not had:
		run([call_once(_show), _come, call_once(_shine)])
	elif to == rows.size():
		run([_part, call_once(_show)])
	else:
		run([_turn, call_once(_show), _come, call_once(_shine)])


func _leave() -> void:
	play("select")
	_sparkle = -1
	_morph(false)
	run([_part, call_once(func() -> void: _drawn = false), _dimmed.bind(float(FADE_FULL)), call_once(finish.bind({"action": "close", "index": index}))])


func _morph(shown: bool = true) -> void:
	_drawn = true
	_from = _to
	_to = Gen3ConditionGraph.EMPTY
	if shown and index < rows.size():
		_to = Gen3ConditionGraph.corners(rows[index]["mon"]["contest"], _assets.bytes("lengths"))
	_step = 0


func _show() -> void:
	_shown = index


func _shine() -> void:
	_sparkle = 0 if index < rows.size() else -1


func _grow() -> bool:
	_step = mini(_step + 1, Gen3ConditionGraph.STEPS)
	return _step == Gen3ConditionGraph.STEPS


func _come() -> bool: # `ConditionMenu_UpdateMonEnter`.
	var still: bool = _grow()
	_slide = mini(_slide + int(SPEEDS[engine]), 0)
	return still and _slide == 0


func _part() -> bool: # `ConditionMenu_UpdateMonExit`.
	var still: bool = _grow()
	_slide = maxi(_slide - int(SPEEDS[engine]), AWAY)
	return still and _slide == AWAY


func _turn() -> bool: # The picture leaves for the next one's; Emerald's graph moves once and waits for it.
	if engine == &"ruby" or _step == 0:
		_grow()
	_slide = maxi(_slide - int(SPEEDS[engine]), AWAY)
	return _slide == AWAY


func animate() -> void:
	super()
	if _sparkle >= 0:
		_sparkle += 1


static func sparkles(count: int, tick: int) -> Array[Vector2i]: # Which shine at [param tick], and with which frame: one after the other, and with [constant Gen3ConditionGraph.SPARKLES] all at once between rounds.
	var out: Array[Vector2i] = []
	var full: bool = count == Gen3ConditionGraph.SPARKLES
	var turn: int = count * SPARKLE_STEP + 1 + SPARKLE_FRAMES
	var at: int = (tick + (turn if full else 0)) % (turn + SPARKLE_REST + (SPARKLE_FRAMES if full else 0))
	for which: int in count + 1:
		var since: int = at - turn if full and at >= turn else at - which * SPARKLE_STEP - 1
		if since >= 0 and since < SPARKLE_FRAMES:
			out.append(Vector2i(which, since / SPARKLE_HOLD))
	return out


func paint(canvas: Gen3Canvas) -> void:
	canvas.draw(_page(), Vector2i.ZERO)
	if _drawn and _step > 0:
		Gen3ConditionGraph.draw(canvas, _filled(), Gen3ConditionGraph.between(_from, _to, _step - 1))
	if engine == &"ruby":
		canvas.draw(_back(), Vector2i.ZERO)
	if _shown < rows.size():
		_paint_mon(canvas, rows[_shown])
	if not _search:
		_paint_balls(canvas)


func paint_over(canvas: Gen3Canvas) -> void:
	for sparkle: Vector2i in sparkles(Gen3ConditionGraph.sparkles(int(rows[index]["mon"]["contest"][5])), _sparkle) if _sparkle >= 0 else []:
		canvas.draw(_sprite("sparkle_tiles", "sparkle_palette", Vector2i(16, 16), sparkle.y * 4), PICTURE + Vector2i(24, 24) + SPARKLES[sparkle.x])
	if mark_menu != null:
		mark_menu.draw(canvas, MARK_MENU)


func _paint_mon(canvas: Gen3Canvas, row: Dictionary) -> void:
	canvas.draw(_pieces.row(row, "page"), NAME[engine])
	if _slide > AWAY:
		canvas.draw(_picture(), PICTURE + Vector2i(_slide, 0))
	if not _search:
		return
	var ink: PackedInt32Array = _pieces.ink(Gen3PokenavMonArt.INKS[engine]["page"][0])
	var line: int = int(engine == &"emerald")
	var place: Variant = _mons.place(row)
	box.font.draw(canvas.image, (NAME[engine] as Vector2i) + Vector2i(0, 16 + line), _assets.bytes("text_party") if place == null else place, ink)
	Gen3PokenavMonList.draw_rank(canvas, box.font, _assets.bytes("text_number"), int(row["rank"]), ink)
	var marks: int = int(row["mon"].get("markings", 0))
	canvas.draw(_pieces.made("marks_%d" % marks, _marks.bind(marks)), MARKS)


func _marks(marks: int) -> Image:
	return Gen3Canvas.tiles(_data.gen3_assets(&"storage").bytes("marks_tiles"), Gen3Canvas.colors(_assets.bytes("marks_palette")), 4, marks * 4, 4)


func _paint_balls(canvas: Gen3Canvas) -> void:
	for slot: int in Gen3Mon.PARTY_SIZE:
		var at: int = BALLS.y + slot * BALL_STEP
		if slot < rows.size():
			canvas.draw(_sprite("ball_tiles", "ball_palette", Vector2i(16, 16), 0 if slot == index else 4), Vector2i(BALLS.x, at))
		else:
			canvas.draw(_sprite("empty_tiles", "ball_palette", Vector2i(8, 8), 0), Vector2i(EMPTY_BALL, at))
	canvas.draw(_sprite("cancel_tiles", "ball_palette", Vector2i(32, 16), 0, 0 if index == rows.size() else 1), Vector2i(CANCEL, BALLS.y + Gen3Mon.PARTY_SIZE * BALL_STEP))


func _sprite(tiles: String, palette: String, size: Vector2i, first: int, bank: int = 0) -> Image:
	return _pieces.made("%s_%d_%d" % [tiles, first, bank], func() -> Image:
		return Gen3Canvas.tiles(_assets.bytes(tiles), Gen3Canvas.colors(_assets.bytes(palette)), size.x / 8, first, size.x * size.y / 64, bank))


func _layer(tiles: String, map: String, palette: String, name: String, area: Rect2i = SCREEN, alpha: float = 1.0, dark: bool = false) -> Image:
	var colors: PackedInt32Array = Gen3Canvas.colors(_assets.bytes(palette))
	if alpha < 1.0:
		for entry: int in range(1, colors.size()):
			colors[entry] = (0 if dark else colors[entry] & 0xFFFFFF) | roundi(alpha * 255.0) << 24
	var cells: PackedByteArray = _pieces.with_box(_assets.bytes(map), "number_map") if map == "map" and _search else _assets.bytes(map)
	var layer: Array = LAYERS[engine][name]
	return Gen3Canvas.tilemap(_assets.bytes(tiles), cells, colors, area.size, {"stride": 32, "bank": layer[0], "base": layer[1], "from": area.position})


func _page() -> Image:
	return _pieces.made("page", _layer.bind("tiles", "map", "palette", "page"))


func _back() -> Image: # Ruby's box behind the picture.
	return _pieces.made("back", _layer.bind("back_tiles", "back_map", "back_palette", "back")) if engine == &"ruby" else null


func _picture() -> Image:
	return Gen3Pictures.mon(_data, rows[_shown]["mon"]) if _shown < rows.size() else null


func _filled() -> Image: # The page as it looks through the graph.
	return _pieces.made("filled", _fill)


func _fill() -> Image:
	var area: Rect2i = Gen3ConditionGraph.AREA
	var canvas := Gen3Canvas.new(Gen3Canvas.CLEAR, area.size * 8)
	canvas.draw(_page(), Vector2i.ZERO, Rect2i(area.position * 8, area.size * 8))
	var tiles: String = "tiles" if engine == &"ruby" else "graph_tiles"
	canvas.draw(_layer(tiles, "graph_map", "graph_palette", "graph", area, 1.0 - WEIGHTS.y / (1.0 - WEIGHTS.x), true), Vector2i.ZERO)
	canvas.draw(_layer(tiles, "graph_map", "graph_palette", "graph", area, WEIGHTS.x), Vector2i.ZERO)
	return canvas.image
