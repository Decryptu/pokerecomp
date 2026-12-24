class_name Gen3ConditionScreen
extends Gen3PokenavPage # A Pokémon's contest condition as a graph, with its sheen: the party's one after the other, or a search's from [Gen3PokenavMonList]. Options: `rows` and `index` for the latter, with its `category`.

const MARKS := Vector2i(176, 28)
const MARK_MENU := Vector2i(176, 32)

var rows: Array[Dictionary] = []
var index: int: # One past the party's last is CANCEL.
	get:
		return view.index
var view: Gen3ConditionView
var mark_menu: Gen3MarkMenu
var _search: bool = false
var _mons: Gen3PokenavMons


static func for_mode(data: GameData, events: Gen3EventData, options: Dictionary) -> Gen3Screen: # The PokéNav's `condition`: `mode` `party`, or `search` for a `category`.
	return Gen3PokenavMonList.new(data, events, options) if options.get("mode", &"party") == &"search" else Gen3ConditionScreen.new(data, events, options)


func _init(data: GameData, events: Gen3EventData, options: Dictionary = {}) -> void:
	super(data, events, options)
	_search = options.has("rows")
	_mons = Gen3PokenavMons.new(data, events)
	view = Gen3ConditionView.new(data, &"pokenav", box, _mons)
	if _search:
		view.overlay = ["number_map", Gen3PokenavMonArt.BOX]
	rows.assign(options["rows"] if _search else _mons.party())
	view.rows = rows
	view.index = options.get("index", 0)
	view.shown = view.index
	help = "mon" if _search else ("none" if engine == &"ruby" else "")
	titles.assign(["condition", Gen3PokenavMons.CATEGORIES[int(options["category"])] if _search else "party"])
	if _search:
		_title_ticks = TITLE_FRAMES[engine]
	view.enter()
	enter([view.move], view.load_all())


func idle() -> void:
	var way: int = int(PokeButton.DOWN in _held) - int(PokeButton.UP in _held)
	var to: int = clampi(index + way, 0, rows.size() - 1) if _search else posmod(index + way, rows.size() + 1)
	if to != index:
		play("select")
		view.go(to)
		run([view.move])
	elif PokeButton.B in _pressed or (PokeButton.A in _pressed and not view.on_mon()):
		_leave()
	elif PokeButton.A in _pressed and _search:
		play("select")
		help = "marking"
		mark_menu = Gen3MarkMenu.new(_data, box, int(view.mon().get("markings", 0)))
		run([_read_marks])


func _read_marks() -> bool:
	var did: StringName = mark_menu.step(_pressed)
	if did != &"":
		play("select")
	if did == &"taken":
		view.mon()["markings"] = mark_menu.marks
	if did not in [&"taken", &"left"]:
		return false
	mark_menu = null
	help = "mon"
	return true


func _leave() -> void:
	play("select")
	view.leave()
	run([view.move, _dimmed.bind(float(FADE_FULL)), call_once(finish.bind({"action": "close", "index": index}))])


func animate() -> void:
	super()
	view.tick()


func paint(canvas: Gen3Canvas) -> void:
	view.draw(canvas)
	if _search:
		_paint_rank(canvas, rows[view.shown])
	else:
		view.draw_balls(canvas)


func paint_over(canvas: Gen3Canvas) -> void:
	view.draw_sparkles(canvas)
	if mark_menu != null:
		mark_menu.draw(canvas, MARK_MENU)


func _paint_rank(canvas: Gen3Canvas, row: Dictionary) -> void:
	var ink: PackedInt32Array = view.pieces.ink(Gen3PokenavMonArt.INKS[engine]["page"][0])
	var place: Variant = _mons.place(row)
	box.font.draw(canvas.image, Gen3ConditionView.NAME + Vector2i(0, 16 + int(engine == &"emerald")), view.assets.bytes("text_party") if place == null else place, ink)
	Gen3PokenavMonList.draw_rank(canvas, box.font, view.assets.bytes("text_number"), int(row["rank"]), ink)
	var marks: int = int(row["mon"].get("markings", 0))
	canvas.draw(view.pieces.made("marks_%d" % marks, _marks.bind(marks)), MARKS)


func _marks(marks: int) -> Image:
	return Gen3Canvas.tiles(_data.gen3_assets(&"storage").bytes("marks_tiles"), Gen3Canvas.colors(view.assets.bytes("marks_palette")), 4, marks * 4, 4)
