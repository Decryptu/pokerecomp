class_name Gen4HeartGoldPokedexPage
extends Gen4Page

## Johto's Pokédex (`ov18_021E8BF4.c`): a cover, a grid of icons under it with the entry of the one chosen
## above, the pages of its details, and the search, whose finds stand in the same grid.

const COVER_TILES: int = 17
const COVER_MAP: int = 16
const FADE: int = 6
const BLEND: int = 4

var state: Gen4State
var order: Gen4HeartGoldPokedexOrder
var upper: Gen4HeartGoldPokedexArt
var lower: Gen4HeartGoldPokedexArt
var grid: Gen4HeartGoldPokedexGrid
var details: Gen4HeartGoldPokedexDetails ## While they are open.
var finder: Gen4HeartGoldPokedexFinder ## While the search is open.
var language: int = Gen4PokedexRecords.ENGLISH
var block: Vector2i ## Of the map, where the player is.
var _flags: Array[Gen4Sprite] = []


func _init(game_data: GameData, game_state: Gen4State, how: Dictionary = {}) -> void:
	super(game_data)
	state = game_state
	order = Gen4HeartGoldPokedexOrder.new(data, state)
	order.national = order.national and bool(how.get("national", false))
	order.sort()
	order.stand_on(int(how.get("species", 0)))
	block = how.get("block", Vector2i.ZERO)
	upper = Gen4HeartGoldPokedexArt.new(data, top)
	lower = Gen4HeartGoldPokedexArt.new(data, bottom)
	grid = Gen4HeartGoldPokedexGrid.new(data, state, order, lower, sound)
	grid.open()
	open_top()
	fade(DARK, 0, FADE)


func open_top() -> void: ## The entry of the species under the cursor, and the cover as far as it is over it.
	upper.clear()
	_flags.clear()
	var screen: Gen4Surface = upper.surface
	screen.colours.load(files, upper.archive, Gen4HeartGoldPokedexArt.Colours.UPPER)
	if order.filtered and order.at == 0:
		_draw_criteria()
	else:
		_draw_entry()
	var cover: Gen4Layer = screen.layer(0)
	cover.resize(64, 32)
	cover.load_tiles(files, upper.archive, COVER_TILES)
	var map: Dictionary = Nds2d.screen(files.unpacked(upper.archive, COVER_MAP))
	cover.copy_map(map["entries"], 32, Rect2i(0, 0, 32, 24), Vector2i.ZERO)
	_place_cover()


func _draw_criteria() -> void: ## `ov18_021E78AC`
	var board := Gen4HeartGoldPokedexBoard.new(upper)
	board.ball.visible = false
	board.tell_found(order.seen)
	Gen4HeartGoldPokedexCriteria.new(upper, order)


func _draw_entry() -> void:
	upper.surface.set_priority(1, 1)
	var species: int = order.current()
	if not Gen4PokedexRecords.has_language(state, species, language):
		language = Gen4PokedexRecords.ENGLISH
	grid.read_in(language)
	Gen4HeartGoldPokedexEntry.title(upper, Gen4HeartGoldPokedexEntry.Line.INFO)
	if order.at >= order.species.size():
		upper.background(3, Gen4HeartGoldPokedexEntry.Member.TILES, Gen4HeartGoldPokedexEntry.Member.EMPTY_MAP)
	else:
		var shown: Dictionary = Gen4PokedexArt.shown_as(data, state, species) if species != 0 else {}
		Gen4HeartGoldPokedexEntry.draw(upper, species, state.dex_caught.has(species), order.national, shown, language)
		_flags = Gen4HeartGoldPokedexEntry.flags(upper, state, species, language)


func _place_cover() -> void:
	top.layer(0).scroll = Vector2i(grid.cover_at(), 0)
	for flag: Gen4Sprite in _flags:
		flag.visible = grid.cover_at() == Gen4Surface.SIZE.x


func step(pad: Gen4Pad) -> void:
	top.step_sprites()
	bottom.step_sprites()
	if details != null:
		_step_details(pad)
		return
	if finder != null:
		_step_finder(pad)
		return
	grid.step(pad)
	_place_cover()
	if grid.moved:
		open_top()
	if grid.asked != &"":
		_answer(grid.asked)


func _answer(asked: StringName) -> void:
	match asked:
		&"open": grid.uncover()
		&"cover": grid.uncover(false)
		&"cry": sounds.append({"kind": "cry", "species": order.current(), "form": 0, "delay": 0})
		&"quit" when order.filtered: grid.uncover(false)
		&"shut": _close_search()
		&"search": fade(0, DARK, Gen4HeartGoldPokedexFinder.FADE, 1, _open_finder)
		&"quit": leave({"species": order.current(), "national": order.national}, DARK, FADE)
		&"johto", &"national": _turn_over(asked == &"national")
		&"details": fade(0, DARK, FADE, 1, _open_details)
		&"back": _read(-1)
		&"on": _read(1)


func _open_details() -> void:
	details = Gen4HeartGoldPokedexDetails.new(self)
	fade(DARK, 0, FADE)


func _step_details(pad: Gen4Pad) -> void:
	details.step(pad)
	if details.closed:
		details = null
		grid.open(false)
		open_top()
		fade(DARK, 0, FADE)


func _open_finder() -> void:
	if order.filtered:
		order.close()
	finder = Gen4HeartGoldPokedexFinder.new(self)


func _step_finder(pad: Gen4Pad) -> void: ## What was found is on both screens already, a search given up left them dark.
	finder.step(pad)
	if finder.closed:
		var found: bool = finder.found
		finder = null
		grid.open(false, found)
		open_top()
		if not found:
			fade(DARK, 0, Gen4HeartGoldPokedexFinder.FADE)


func _close_search() -> void: ## `PokedexApp_MainSeq_63`: the cover came over it, and goes again.
	order.close()
	grid.open()
	open_top()
	grid.uncover()


func _turn_over(national: bool) -> void: ## `ov18_021EDDA4`
	var species: int = order.current()
	order.national = national
	order.sort()
	order.stand_on(species)
	grid.open()
	open_top()


func _read(way: int) -> void: ## `ov18_021E6D68`: the entry in the next language it is known in.
	var languages: Array[int] = Gen4PokedexText.ORDER
	var at: int = languages.find(language)
	for count: int in languages.size():
		at = posmod(at + way, languages.size())
		if languages[at] == language:
			return
		if languages[at] == Gen4PokedexRecords.ENGLISH or Gen4PokedexRecords.has_language(state, order.current(), languages[at]):
			language = languages[at]
			sound(&"SEQ_SE_GS_ZKN03")
			open_top()
			return
