class_name Gen5PokedexPage
extends Gen4SequencePage
## Unova's Pokédex (`zukan.c`), one screen after another. It answers `{"action": &"back" | &"closed"}`.

enum Start { COVER, LIST, SEARCH, INFO, AREA, CRY, FORMS }
const MASCOT: int = 494 ## Unova's number 0, which its list only has once it was met.

var state: Gen4State
var dex: Gen5Dex
var _start: Start
var _season: int
var _listed: Array[int]
var _searched: bool = false
var _search := Gen5PokedexSearch.new()
var _opened: Gen5PokedexTabs.Page = Gen5PokedexTabs.Page.INFO
var _way: StringName = &"back"


## [param how]: `start`, a [enum Start], and the `season` there is.
func _init(game_data: GameData, game_state: Gen4State, how: Dictionary = {}) -> void:
	super(game_data)
	state = game_state
	dex = Gen5Dex.new(files, state)
	_start = how.get("start", Start.COVER)
	_season = how.get("season", 0)
	top.brightness = DARK
	bottom.brightness = DARK
	_list_all()
	_begin_at_a_seen_one()


func _live() -> void:
	var next: Callable = _show_details
	match _start:
		Start.COVER:
			next = _show_cover
		Start.LIST:
			next = _show_list
		Start.SEARCH:
			next = _show_search
		_:
			_opened = (_start - Start.INFO) as Gen5PokedexTabs.Page
	while next.is_valid():
		next = await next.call()
	finish({"action": _way})


func _end(way: StringName) -> Callable:
	_way = way
	return Callable()


func _list_all() -> void: ## Up to the last that was met.
	_searched = false
	_listed = dex.national() if dex.mode() == Gen5Dex.Mode.NATIONAL else dex.regional()
	while not _listed.is_empty() and not dex.has(_listed.back(), false):
		_listed.pop_back()


func _begin_at_a_seen_one() -> void:
	if dex.last() in _listed and dex.has(dex.last(), false):
		return
	for species: int in _listed:
		if dex.has(species, false):
			dex.set_last(species)
			return


func _leave_habitats() -> void:
	if dex.mode() == Gen5Dex.Mode.HABITAT:
		dex.set_mode(Gen5Dex.Mode.REGIONAL)


func _show_cover() -> Callable:
	var told: Dictionary = await visit(Gen5PokedexCover.new(data, state))
	return _show_list if told["to"] == &"open" else _end(told["to"])


func _show_list() -> Callable:
	_leave_habitats()
	var seen: Array[int] = _listed
	if not _searched and dex.mode() == Gen5Dex.Mode.REGIONAL and not dex.has(MASCOT, false):
		seen = _listed.filter(func(species: int) -> bool: return species != MASCOT)
	var told: Dictionary = await visit(Gen5PokedexListPage.new(data, state, seen, _searched))
	match told["to"]:
		&"entry":
			_opened = Gen5PokedexTabs.Page.INFO
			return _show_details
		&"search":
			_list_all()
			return _show_search
		&"list":
			_list_all()
			return _show_list
		&"back" when _searched:
			_list_all()
			return _show_list
	return _end(told["to"])


func _show_search() -> Callable:
	var told: Dictionary = await visit(Gen5PokedexSearchPage.new(data, state, _search))
	if told["to"] == &"closed":
		return _end(&"closed")
	_leave_habitats()
	if told["to"] == &"found":
		_listed = told["found"]
		_searched = true
	return _show_list


func _show_details() -> Callable:
	var page := Gen5PokedexDetailsPage.new(data, state, _listed, maxi(_listed.find(dex.last()), 0), _opened)
	page.season = _season
	var told: Dictionary = await visit(page)
	dex.set_last(told["species"])
	return _show_list if told["to"] == &"back" else _end(&"closed")
