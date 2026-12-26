class_name Gen4CreditsMemories
extends RefCounted

## Pictures of the journey on the bottom screen in Platinum's credits (`memories.c`), one out of the dark after another.

const ARCHIVE: StringName = Gen4CreditsPage.ARCHIVE
const MAP: int = 37
const TILES: Array[int] = [38, 58] ## Lucas' ten and Dawn's; the colours come ten after.
const COUNT: int = 10
const OFFSETS: Array[Vector2i] = [
	Vector2i(0, 0), Vector2i(-32, -48), Vector2i(-16, -30), Vector2i(-42, -2), Vector2i(-8, -20),
	Vector2i(-50, -16), Vector2i(-40, -34), Vector2i(-16, -1), Vector2i(-44, -15), Vector2i(-30, -30),
]
const LAYER: int = 3
const PRIORITY: int = 2
const FIRST_FADE: int = 24
const FADE: int = 32
const REST: int = 30
const NOT_BEFORE: int = 4815 ## The step before which neither of the two scenes ends.

var _page: Gen4CreditsPage: ## Which owns the scene, so that the scene must not keep it.
	get:
		return _owner.get_ref()
var _owner: WeakRef
var _next: int
var _last: int
var _lasts: int
var _time: int = 0
var _rest: int = 0
var _state: Callable = _begin


func _init(page: Gen4CreditsPage, first: int, count: int, lasts: int) -> void: ## [param lasts] more steps after a picture is asked to go than until the next one is.
	_owner = weakref(page)
	_next = first
	_last = first + count
	_lasts = lasts
	_show_next()


func run() -> bool:
	if bool(_state.call()):
		return true
	_time += 1
	return false


func _show_next() -> void:
	show(_page, LAYER, PRIORITY, MAP, TILES[_page.state.gender] + _next, COUNT, OFFSETS[_next])
	_next += 1


static func show(page: Gen4CreditsPage, number: int, priority: int, map: int, tiles: int, colours_after: int, at: Vector2i) -> void: ## `ECCommon_LoadMemoryImage`
	var colours: PackedByteArray = Nds2d.palette(page.files.unpacked(ARCHIVE, tiles + colours_after))
	for surface: Gen4Surface in [page.top, page.bottom]:
		surface.colours.set_colour(0, Color.BLACK)
	page.bottom.drop(number)
	var layer: Gen4Layer = page.bottom.layer(number)
	page.bottom.set_priority(number, priority)
	layer.palette = Gen4Palette.new(colours.size() / 4)
	layer.palette.put(colours)
	layer.palette.flush()
	layer.load_tiles(page.files, ARCHIVE, tiles)
	layer.load_map(page.files, ARCHIVE, map)
	layer.scroll = at


func _begin() -> bool:
	_page.darken(Gen4CreditsPage.BLACK, Gen4CreditsPage.NORMAL, FIRST_FADE)
	_state = _stay
	return false


func _stay() -> bool:
	if _time > _lasts:
		_page.darken(Gen4CreditsPage.NORMAL, Gen4CreditsPage.BLACK, FADE)
		_time = 0
		_state = _go
	return false


func _go() -> bool:
	if _page.darkened():
		_state = _wait if _next < _last else _end
	return false


func _wait() -> bool:
	_rest += 1
	if _rest > REST:
		_rest = 0
		_show_next()
		_page.darken(Gen4CreditsPage.BLACK, Gen4CreditsPage.NORMAL, FADE)
		_state = _stay
	return false


func _end() -> bool:
	return _page.frames >= NOT_BEFORE


func close() -> void:
	_page.bottom.drop(LAYER)
