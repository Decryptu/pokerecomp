class_name Gen5PokedexTabs
extends RefCounted
## The bar under a Pokémon's details in the Pokédex (`zukan_detail_touchbar.c`): the pages' tabs, or a page's own buttons.

enum Page { INFO, AREA, CRY, FORMS }
const TAB: int = 20 ## The first of the tabs among the bar's buttons, one for each [enum Page];
const PLACE: int = 24 ## a place of the map to be looked at, and the button of the forms' page.
const COMPARE: int = 25
const ROW: int = 8 ## Colours of the round buttons, and of the others.
const TAB_ROW: int = 11
const GLOW: int = 2
const TAB_SOUND: StringName = &"SEQ_SE_SELECT3"
const WIDE: int = 32
const DOWN := Vector2i(24, 168)
const UP := Vector2i(0, 168)
const RETURN := Vector2i(232, 168)
const CLOSE := Vector2i(208, 168)
const CHECK := Vector2i(184, 172)
enum Case { ALL, HABITAT }
const PLACES: Dictionary[Case, Dictionary] = { ## Of the tabs there are, by where each is.
	Case.ALL: {Page.INFO: 48, Page.AREA: 80, Page.CRY: 112, Page.FORMS: 144},
	Case.HABITAT: {Page.INFO: 56, Page.CRY: 96, Page.FORMS: 136},
}
const PLACE_AT := Vector2i(56, 168)
const COMPARE_AT := Vector2i(104, 168)

var bar: Gen5TouchBar
var page: Page
var of_pages: bool = true
var _screen: Gen5PokedexScreen
var _case: Case
var _arrows: bool
var _glow: Gen5Blink


func _init(screen: Gen5PokedexScreen, case: Case, arrows: bool) -> void:
	_screen = screen
	_case = case
	_arrows = arrows


func show_pages(at: Page) -> void:
	page = at
	of_pages = true
	var places: Dictionary = {Gen5TouchBar.Round.RETURN: RETURN, Gen5TouchBar.Round.CLOSE: CLOSE}
	if _case != Case.HABITAT:
		places[Gen5TouchBar.Round.CHECK] = CHECK
	_open(places, 3)
	var cells: Gen4Cells = _screen.cells(13, 28, 45)
	for tab: Page in PLACES[_case]:
		_add(TAB + tab, cells, Vector2i(PLACES[_case][tab], 168), Vector3i(tab, tab + 4, tab), WIDE, -1, TAB_SOUND)
	_glow = _screen.blink(_screen.bottom.sprite_colours, 3, Vector2i(1, 3), TAB_ROW + GLOW)
	select(at)


func show_place(visits: bool) -> void: ## [param visits] adds the button to who else lives there.
	of_pages = false
	_open({Gen5TouchBar.Round.RETURN: RETURN}, 6, false)
	if visits:
		_add(PLACE, _screen.cells(16, 30, 47), PLACE_AT, Vector3i(6, 8, 7), 160, PokeButton.A, Gen5PokedexScreen.DECIDED)
		bar.sprite_of(PLACE as Gen5TouchBar.Round).z_index = Gen4Surface.depth(1, 0)


func show_compare() -> void:
	of_pages = false
	_open({Gen5TouchBar.Round.RETURN: RETURN, Gen5TouchBar.Round.RIGHT: Vector2i(192, 168), Gen5TouchBar.Round.LEFT: Vector2i(168, 168)}, 3)
	_add(COMPARE, _screen.cells(13, 28, 45), COMPARE_AT, Vector3i(14, 20, 14), 48, PokeButton.A, Gen5PokedexScreen.DECIDED)


func _open(places: Dictionary, colours: int, species: bool = true) -> void:
	if bar != null:
		bar.close()
	if _arrows and species:
		places[Gen5TouchBar.Round.DOWN] = DOWN
		places[Gen5TouchBar.Round.UP] = UP
	bar = Gen5TouchBar.new(_screen.bottom, _screen.data, ROW, places)
	if places.has(Gen5TouchBar.Round.CHECK):
		bar.cover(Gen5TouchBar.Round.CHECK, Rect2i(184, 168, 24, 24))
	_screen.bottom.sprite_colours.load(_screen.files, Gen5PokedexScreen.ARCHIVE, _screen.member(colours), TAB_ROW, 3)
	_glow = null


func _add(button: int, cells: Gen4Cells, at: Vector2i, looks: Vector3i, wide: int, key: int, noise: StringName) -> void:
	var sprite: Gen4Sprite = _screen.bottom.sprite(cells, looks.x, at)
	sprite.row = TAB_ROW
	bar.add(button as Gen5TouchBar.Round, sprite, looks, wide, key, noise)


func select(at: Page) -> void:
	page = at
	for tab: Page in PLACES[_case]:
		bar.enable((TAB + tab) as Gen5TouchBar.Round, tab != at)
	_light(true)


func _light(on: bool) -> void:
	bar.sprite_of((TAB + page) as Gen5TouchBar.Round).row = TAB_ROW + (GLOW if on else 0)


func glow() -> void: ## At every step.
	if _glow != null:
		_glow.step()


func step(pad: Gen4Pad) -> Gen5TouchBar.Round: ## As [method Gen5TouchBar.step].
	var done: Gen5TouchBar.Round = bar.step(pad)
	if done == Gen5TouchBar.Round.NONE and not bar.pushing():
		_repeat(pad)
	if bar.pushed >= TAB and bar.pushed < PLACE:
		_light(false)
	return done


func _repeat(pad: Gen4Pad) -> void: ## Buttons that are held down.
	for button: Gen5TouchBar.Round in [Gen5TouchBar.Round.UP, Gen5TouchBar.Round.DOWN, Gen5TouchBar.Round.LEFT, Gen5TouchBar.Round.RIGHT]:
		if pad.again(Gen5TouchBar.KEYS[button]):
			var wanted: Gen5TouchBar.Round = button
			if of_pages and button in [Gen5TouchBar.Round.LEFT, Gen5TouchBar.Round.RIGHT]:
				wanted = _beside(1 if button == Gen5TouchBar.Round.RIGHT else -1)
			if bar.is_live(wanted):
				bar.by_pen = false
				bar.push(wanted)
				return


func _beside(way: int) -> Gen5TouchBar.Round:
	var tabs: Array = PLACES[_case].keys()
	return (TAB + int(tabs[posmod(tabs.find(page) + way, tabs.size())])) as Gen5TouchBar.Round
