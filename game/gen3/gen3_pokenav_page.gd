class_name Gen3PokenavPage
extends Gen3StepScreen # A page the PokéNav opens: it comes out of black under the lifted header, its title sliding in, and goes back into black.

const TITLE_FRAMES: Dictionary = {&"ruby": 16, &"emerald": 12}
const RATES: Dictionary = {&"ruby": 1.5, &"emerald": 2.0} # Sixteenths a frame.
const TITLE_TOP: Dictionary = {&"ruby": [1, 28], &"emerald": [0, 26]} # The title's and the one's below it.
const LIFT: int = 32
const LATE: Array[String] = ["condition", "ribbons"] # Ruby's titles that wait until the page is lit.

var help: String = "" # The button list under the header.
var titles: Array[String] = [] # The sheet of the title, and of the one below it if there is one.
var _art: Gen3PokenavArt
var _dim: float = FADE_FULL
var _title_ticks: int = 0
var _loads: Array[Callable] = []


func _init(data: GameData, events: Gen3EventData, options: Dictionary = {}) -> void:
	super(data, events, options)
	_art = options["art"] if options.has("art") else Gen3PokenavArt.new(data, box)


func enter(then: Array = [], loads: Array[Callable] = []) -> void: # Each of [param loads] makes a picture in a black frame of its own.
	_loads = loads
	run([_loaded, _dimmed.bind(0.0), func() -> bool: return _title_ticks == int(TITLE_FRAMES[engine])] + then)


func _loaded() -> bool:
	if not _loads.is_empty():
		(_loads.pop_front() as Callable).call()
	return _loads.is_empty()


func leave() -> void:
	play("select")
	run([_dimmed.bind(float(FADE_FULL)), call_once(finish.bind({"action": "close"}))])


func _dimmed(to: float) -> bool: # `PokenavFadeScreen`: all but the header.
	_dim = move_toward(_dim, to, RATES[engine])
	return _dim == to


func animate() -> void:
	if _loads.is_empty() and (engine != &"ruby" or _dim == 0.0 or titles.is_empty() or titles[0] not in LATE):
		_title_ticks = mini(_title_ticks + 1, TITLE_FRAMES[engine])


func paint(_canvas: Gen3Canvas) -> void: # The page itself, under its title.
	pass


func paint_over(_canvas: Gen3Canvas) -> void: # What covers the title too.
	pass


func compose() -> Image:
	var canvas := Gen3Canvas.new()
	if _dim < FADE_FULL:
		_compose_page(canvas)
	canvas.draw(_art.header(help), Vector2i(0, -LIFT))
	return canvas.image


func _compose_page(canvas: Gen3Canvas) -> void:
	paint(canvas)
	for index: int in titles.size():
		_art.draw_title(canvas, titles[index], index > 0, float(_title_ticks) / float(TITLE_FRAMES[engine]), TITLE_TOP[engine][index])
	paint_over(canvas)
	canvas.fade(int(_dim))
