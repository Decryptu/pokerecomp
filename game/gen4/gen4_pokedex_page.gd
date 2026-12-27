class_name Gen4PokedexPage
extends Gen4Page

## The Pokédex, opened with [method for_game], and Sinnoh's own (`pokedex_main.c`): the list, and the pages of
## the species chosen in it. The regional and the national one are the same list, turned over.

const STEPS: int = 4 ## Of every change between two pages.
const LIST_PICTURE := Gen4PokedexList.PICTURE

var state: Gen4State
var order: Gen4PokedexOrder
var arts: Array[Gen4PokedexArt] = []
var list: Gen4PokedexList
var tabs: Gen4PokedexTabs
var view: Gen4PokedexView ## The species' page shown, or null under the list.
var search: Gen4PokedexSearch ## While something is looked for.
var _then := Callable() ## What waits for the list's shutter.
var _slide: Array = [] ## Steps left, and where picture and label come from.


## [param how] is what the page answered when it was last closed, `{species, national}`, or nothing.
static func for_game(game_data: GameData, game_state: Gen4State, how: Dictionary = {}) -> Gen4Page:
	if Gen4Layout.family(game_data.id) == &"heartgold":
		return Gen4HeartGoldPokedexPage.new(game_data, game_state, how)
	return Gen4PokedexPage.new(game_data, game_state, how)


func _init(game_data: GameData, game_state: Gen4State, how: Dictionary = {}) -> void:
	super(game_data)
	state = game_state
	order = Gen4PokedexOrder.new(data, state)
	if order.national and not bool(how.get("national", true)):
		order.national = false
		order.sort()
	order.stand_on(int(how.get("species", 0)))
	arts = [Gen4PokedexArt.new(data, top), Gen4PokedexArt.new(data, bottom)]
	list = Gen4PokedexList.new(data, state, order, arts[0], arts[1], sound)
	tabs = Gen4PokedexTabs.new(arts[1], order, state)
	list.open()
	fade(DARK, 0, STEPS)


func step(pad: Gen4Pad) -> void:
	top.step_sprites()
	bottom.step_sprites()
	if view != null:
		_step_view(pad)
		return
	if search != null:
		_step_search(pad)
		return
	list.step(pad)
	if _then.is_valid() and not list.busy():
		var then: Callable = _then
		_then = Callable()
		then.call()
	elif not _then.is_valid() and not list.busy():
		_answer(list.asked)


func _answer(asked: StringName) -> void: ## What the list was asked for.
	match asked:
		&"open": _shut(_open_species, [bottom])
		&"search": _shut(_open_search, [top, bottom])
		&"switch": _shut(_turn_over, [top, bottom])
		&"first": _shut(_jump.bind(1), [], true)
		&"last": _shut(_jump.bind(-1), [], true)
		&"quit": _quit()


func _shut(then: Callable, darkened: Array[Gen4Surface], within: bool = false) -> void: ## The list closes, then [param then].
	list.asked = &""
	list.close(within)
	_then = then
	if not darkened.is_empty():
		fade(0, DARK, STEPS, 1, Callable(), darkened)


func _quit() -> void:
	if order.filtered:
		_shut(_leave_results, [top, bottom])
		return
	list.asked = &""
	list.close()
	leave({"species": order.current(), "national": order.national}, DARK, STEPS)


func _jump(way: int) -> void: ## `ov21_021D5C9C`: to the first or the last one met.
	order.at = 0 if way > 0 else order.species.size() - 1
	if order.current() == 0:
		order.at = maxi(order.next_met(way), 0)
	list.open(true)


func _turn_over() -> void:
	order.national = not order.national
	order.sort()
	order.at = 0
	_reopen()


func _leave_results() -> void:
	var species: int = order.current()
	order.clear_search()
	order.sort()
	order.stand_on(species)
	_reopen()


func _reopen() -> void:
	list.open()
	fade(DARK, 0, STEPS)


# The pages of a species.


func _open_species() -> void:
	_show(Gen4PokedexTabs.Tab.INFO)
	_slide = [STEPS, LIST_PICTURE, Gen4PokedexList.PLACES[Gen4PokedexList.MIDDLE + 1]]
	_slide_in()
	_cry()
	fade(DARK, 0, STEPS, 1, Callable(), [bottom])


func _slide_in() -> void: ## Picture and name move from the list to their places on the page.
	var done: float = 1.0 - float(_slide[0]) / STEPS
	view.picture.position = Vector2(_slide[1]).lerp(Gen4PokedexInfo.PICTURE, done).floor()
	arts[0].move_label(view.label, Vector2i(Vector2(_slide[2]).lerp(Gen4PokedexArt.LABEL, done)))
	_slide[0] = int(_slide[0]) - 1
	if int(_slide[0]) < 0:
		_slide = []


func _show(tab: int) -> void:
	var fresh: bool = view == null
	if not fresh:
		view.close()
	view = _made(tab)
	tabs.open(tab, fresh)
	view.open_top()
	view.open_bottom()


func _made(tab: int) -> Gen4PokedexView:
	match tab:
		Gen4PokedexTabs.Tab.AREA: return Gen4PokedexArea.new(self, order, arts, tabs)
		Gen4PokedexTabs.Tab.CRY: return Gen4PokedexCry.new(self, order, arts, tabs)
		Gen4PokedexTabs.Tab.SIZE: return Gen4PokedexSize.new(self, order, arts, tabs)
		Gen4PokedexTabs.Tab.FORMS: return Gen4PokedexForms.new(self, order, arts, tabs)
	return Gen4PokedexInfo.new(self, order, arts, tabs)


func _open_search() -> void:
	search = Gen4PokedexSearch.new(self, order, arts)
	search.open()
	fade(DARK, 0, STEPS)


func _step_search(pad: Gen4Pad) -> void:
	search.step(pad)
	if search.asked == &"found":
		search = null
		list.open(false, true)
		fade(DARK, 0, STEPS, 1, Callable(), [bottom])
	elif search.asked == &"close":
		search.asked = &""
		fade(0, DARK, STEPS, 1, _leave_search)


func _leave_search() -> void:
	search = null
	_leave_results()
	fade(DARK, 0, STEPS)


func _cry() -> void:
	sounds.append({"kind": "cry", "species": order.current(), "form": 0, "delay": 0})


func _step_view(pad: Gen4Pad) -> void:
	if not _slide.is_empty():
		_slide_in()
	tabs.step(pad)
	if tabs.asked == Gen4PokedexTabs.Tab.BACK:
		sound(&"SEQ_SE_DP_DECIDE")
		fade(0, DARK, STEPS, 1, _to_list)
	elif tabs.asked >= 0:
		sound(&"SEQ_SE_DP_DENSI06")
		fade(0, DARK, STEPS, 1, _turn_to.bind(tabs.asked))
	elif tabs.refused:
		sound(&"SEQ_SE_DP_DECIDE")
	else:
		view.step(pad)
		if view.asked != 0:
			_go(view.asked)
		elif view.turned:
			view.open_top()


func _turn_to(tab: int) -> void:
	_show(tab)
	fade(DARK, 0, STEPS)


func _go(way: int) -> void: ## To the species before or after, as far as they were met.
	var to: int = order.next_met(way)
	if to < 0:
		return
	order.at = to
	sound(&"SEQ_SE_DP_DENSI06")
	view.went()
	view.open_top()
	_cry()


func _to_list() -> void:
	view.close()
	view = null
	_reopen()
