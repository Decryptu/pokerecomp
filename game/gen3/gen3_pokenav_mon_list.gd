class_name Gen3PokenavMonList
extends Gen3PokenavPage # The PokéNav's list of Pokémon: a condition search's results with their ranks, or whoever has a ribbon. Options: `category`, from 0, for a search.

const TEXT_X: Dictionary = {&"ruby": 97, &"emerald": 112}
const BOX_AT: Dictionary = {&"ruby": Vector2i(8, 48), &"emerald": Vector2i(8, 49)}
const RANK: Dictionary = {&"ruby": [0, 56], &"emerald": [4, 52]} # Left edge of "No." and right edge of the number.
const TOTAL: Dictionary = {&"ruby": [23, 50], &"emerald": [25, 49]} # Right edges of the two numbers; the stroke follows the first.

var list: Gen3PokenavList
var rows: Array[Dictionary] = []
var _search: bool = false
var _mons: Gen3PokenavMons
var _pieces: Gen3PokenavMonArt
var _assets: Gen3Assets


func _init(data: GameData, events: Gen3EventData, options: Dictionary = {}) -> void:
	super(data, events, options)
	_search = options.has("category")
	_assets = data.gen3_assets(&"condition" if _search else &"ribbons")
	_mons = Gen3PokenavMons.new(data, events)
	_pieces = Gen3PokenavMonArt.new(_assets, box, _mons)
	rows = _mons.search(int(options["category"])) if _search else _mons.winners()
	list = Gen3PokenavList.new(engine, rows.size())
	help = "mons" if _search else "winners"
	titles.assign(["condition", Gen3PokenavMons.CATEGORIES[int(options["category"])]] if _search else ["ribbons"])
	if _search and engine == &"ruby":
		_art.color_marks(_assets.bytes("list_marks"))
	enter([], [_pieces.frame, _seen])


func idle() -> void:
	if list.step(_repeated) != Gen3PokenavList.Moved.NO:
		play("select")
		run([func() -> bool: return list.scroll == 0])
	elif PokeButton.A in _pressed and not rows.is_empty():
		play("select")
		run([_dimmed.bind(float(FADE_FULL)), call_once(_visit)])
	elif PokeButton.B in _pressed:
		leave()


func _visit() -> void:
	var options: Dictionary = _options.merged({"rows": rows, "index": list.selected(), "art": _art}, true)
	var child: Gen3Screen = Gen3ConditionScreen.new(_data, _events, options) if _search else Gen3RibbonScreen.new(_data, _events, options)
	attach(child, func(answer: Dictionary) -> void:
		list.select(int(answer.get("index", list.selected())))
		run([_dimmed.bind(0.0)]))


func animate() -> void:
	super()
	list.tick()


func paint(canvas: Gen3Canvas) -> void:
	var paper: Array = _pieces.look["paper"]
	canvas.fill(Rect2i(Vector2i.ZERO, Gen3Canvas.SIZE), _pieces.color(paper[0], paper[1]))
	for index: int in list.seen():
		canvas.draw(_row(index), Vector2i(TEXT_X[engine], list.y_of(index)))
	canvas.draw(_pieces.frame(), Vector2i.ZERO)
	if list.selected() < rows.size():
		_paint_numbers(canvas, BOX_AT[engine])
	list.draw_marks(canvas, _art)


func _row(index: int) -> Image:
	return _pieces.row(rows[index], "list", -1 if _search else int(rows[index]["value"]))


func _seen() -> void:
	for index: int in list.seen():
		_row(index)


func _paint_numbers(canvas: Gen3Canvas, at: Vector2i) -> void:
	var ink: PackedInt32Array = _pieces.ink(_pieces.look["box"])
	if _search:
		draw_rank(canvas, box.font, _assets.bytes("text_number"), int(rows[list.selected()]["rank"]), ink)
		return
	draw_total(canvas, box.font, at, list.selected() + 1, rows.size(), ink)


static func draw_rank(canvas: Gen3Canvas, font: Gen3Font, words: PackedByteArray, rank: int, ink: PackedInt32Array) -> void: # "No. 12" in the left box.
	font.draw(canvas.image, (BOX_AT[font.engine] as Vector2i) + Vector2i(RANK[font.engine][0], 0), words, ink)
	font.draw_right(canvas.image, (BOX_AT[font.engine] as Vector2i) + Vector2i(RANK[font.engine][1], 0), str(rank), ink)


static func draw_total(canvas: Gen3Canvas, font: Gen3Font, at: Vector2i, place: int, total: int, ink: PackedInt32Array) -> void: # "3/12" there.
	var edges: Array = TOTAL[font.engine]
	font.draw_right(canvas.image, at + Vector2i(edges[0], 0), str(place), ink)
	font.draw(canvas.image, at + Vector2i(int(edges[0]) + int(font.engine == &"ruby"), 0), "/", ink)
	font.draw_right(canvas.image, at + Vector2i(edges[1], 0), str(total), ink)
