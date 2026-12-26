class_name Gen4SummaryButtons
extends RefCounted

## The ring of buttons on the lower screen of Sinnoh's summary (`subscreen.c`), one for each page.

enum Member { TILES = 2, BACK_COLOURS = 14, BACK_MAP = 15, BACK = 16 }
enum Look { UP, CHOSEN, PRESSED }
const LAYER: int = 0
const BACK_LAYER: int = 1
const SIZE: int = 5 ## Tiles either way.
const ACROSS: int = 30 ## Tiles of the picture.
const PLACES: Dictionary = { ## By page: the place in tiles, then the palette.
	Gen4SummaryRules.Page.INFO: [Vector2i(1, 4), 1], Gen4SummaryRules.Page.MEMO: [Vector2i(2, 10), 1], Gen4SummaryRules.Page.SKILLS: [Vector2i(5, 15), 2],
	Gen4SummaryRules.Page.BATTLE: [Vector2i(10, 18), 3], Gen4SummaryRules.Page.CONDITION: [Vector2i(17, 18), 2],
	Gen4SummaryRules.Page.CONTEST: [Vector2i(22, 15), 3], Gen4SummaryRules.Page.RIBBONS: [Vector2i(25, 10), 4], Gen4SummaryRules.Page.EXIT: [Vector2i(26, 4), 4],
}
const FEWER: Dictionary = { ## Without the three pages of contests.
	Gen4SummaryRules.Page.INFO: [Vector2i(2, 9), 1], Gen4SummaryRules.Page.MEMO: [Vector2i(6, 15), 1], Gen4SummaryRules.Page.SKILLS: [Vector2i(14, 18), 2],
	Gen4SummaryRules.Page.BATTLE: [Vector2i(22, 15), 3], Gen4SummaryRules.Page.EXIT: [Vector2i(26, 9), 4],
}
const FEWER_SCROLL := Vector2i(4, 0)
const HOLD: int = 6 ## Steps from a press to the first look at whether the pen is still there.

var pressed: int = -1 ## The page whose button is on its way down.
var _layer: Gen4Layer
var _places: Dictionary = {}
var _circle: Gen4Sprite
var _steps: int = 0


func _init(data: GameData, surface: Gen4Surface, all: Array[int], shown: bool) -> void:
	var files: Gen4Files = data.gen4_files()
	var back: Gen4Layer = surface.layer(BACK_LAYER)
	surface.colours.load(files, Gen4SummaryMarks.ARCHIVE, Member.BACK_COLOURS)
	back.load_tiles(files, Gen4SummaryMarks.ARCHIVE, Member.BACK)
	back.load_map(files, Gen4SummaryMarks.ARCHIVE, Member.BACK_MAP)
	_layer = surface.layer(LAYER)
	_layer.load_tiles(files, Gen4SummaryMarks.ARCHIVE, Member.TILES)
	surface.sprite_colours.load(files, Gen4PartyPanels.ARCHIVE, Gen4PartyPanels.Member.RIPPLE_COLOURS, 0, 1)
	var first: int = Gen4PartyPanels.RIPPLE[Gen4Layout.family(data.id)]
	_circle = surface.sprite(Gen4Cells.open(files, Gen4PartyPanels.RIPPLE_ARCHIVE, first + 2, first + 1, first), 0, Vector2i.ZERO)
	_circle.speed = 1.0
	_circle.visible = false
	if shown:
		_places = PLACES if Gen4SummaryRules.Page.RIBBONS in all else FEWER
		_layer.scroll = Vector2i.ZERO if _places == PLACES else FEWER_SCROLL
	reset()


func reset() -> void: ## Every button up.
	for page: int in _places:
		_draw(page, Look.UP)


func _draw(page: int, look: Look) -> void:
	var first: int = (page & 1) * SIZE * Look.size() + (page / 2 * SIZE + 1) * ACROSS + look * SIZE + (_places[page][1] << 12)
	_layer.fill(Rect2i(_places[page][0], Vector2i(SIZE, SIZE)), first, ACROSS)


func area(page: int) -> Rect2i: ## On the screen, in pixels.
	return Rect2i((_places[page][0] as Vector2i) * Nds2d.TILE - _layer.scroll, Vector2i(SIZE, SIZE) * Nds2d.TILE)


func press(pad: Gen4Pad) -> bool: ## Whether the pen came down on a button.
	if pad.touched:
		for page: int in _places:
			if area(page).has_point(pad.touch):
				pressed = page
				_steps = 0
				return true
	return false


func start() -> void: ## The step after: the button goes down in a ring of light.
	reset()
	_draw(pressed, Look.PRESSED)
	_circle.position = area(pressed).get_center()
	_circle.visible = true
	_circle.play(0, true)


func step(pad: Gen4Pad, dead: bool) -> bool: ## Whether it came up again. A [param dead] button leads nowhere.
	_steps += 1
	if _steps < HOLD:
		return false
	if _circle.frame == Gen4PartyPanels.RIPPLE_FRAMES:
		_circle.visible = false
	if area(pressed).has_point(pad.touch) and _layer.pixel(pad.touch) != 0:
		return false
	_draw(pressed, Look.UP if dead else Look.CHOSEN)
	pressed = -1
	return true
