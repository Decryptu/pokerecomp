class_name Gen4PokedexView
extends RefCounted

## One of the pages on a species, on both screens: what they share.

enum Banner { TEXT = 12, SINNOH = 6, NATIONAL = 24, TILES = 33, MAP = 57 }
const TITLE := Vector2i(16, 0)
const BUTTON_COLOURS: Array[int] = [9, 9, 10, 8] ## `background_sub`'s palettes, by the frame of the button whose background it is.

var asked: int = 0 ## 1 for the next species, -1 for the one before.
var turned: bool = false ## The upper screen shows something else now.
var data: GameData
var state: Gen4State
var order: Gen4PokedexOrder
var top: Gen4PokedexArt
var bottom: Gen4PokedexArt
var page: Gen4Page ## For what it sounds.
var tabs: Gen4PokedexTabs
var label: Array = [] ## Of [method Gen4PokedexArt.label], and the species' picture.
var picture: Gen4Sprite


func _init(owner: Gen4Page, listed: Gen4PokedexOrder, arts: Array[Gen4PokedexArt], shared: Gen4PokedexTabs) -> void:
	page = owner
	data = owner.data
	state = listed.state
	order = listed
	top = arts[0]
	bottom = arts[1]
	tabs = shared


func open_top() -> void: ## Draws the upper screen anew.
	pass


func open_bottom() -> void: ## Draws what is under the tabs.
	pass


func step(_pad: Gen4Pad) -> void:
	pass


func went() -> void: ## To another species, before it is drawn.
	pass


func close() -> void: ## For another page, which keeps the colours.
	for row: int in [4, 5]:
		colour_button(0, row)


func colour_button(frame: int, row: int) -> void:
	bottom.surface.colours.load(bottom.files, Gen4PokedexArt.ARCHIVE, BUTTON_COLOURS[frame], row, 1)


static func open_page(art: Gen4PokedexArt, national: bool, title: String, row: int = 0) -> Gen4Window: ## What every page of a species has: colours, banner and title. Answers the window of its text.
	art.clear()
	var screen: Gen4Surface = art.surface
	screen.colours.load(art.files, Gen4PokedexArt.ARCHIVE, Banner.SINNOH)
	if national:
		screen.colours.load(art.files, Gen4PokedexArt.ARCHIVE, Banner.NATIONAL, 0, 1)
	art.background(3, Banner.TILES, -1, 3)
	art.background(2, Banner.TILES, Banner.MAP, 1)
	screen.set_priority(1, 0)
	var words: Gen4Window = art.words(Banner.TEXT, 0, Vector2i(12, 2))
	words.position = TITLE
	words.write(art.font(), title)
	return art.page_text(1, row)
