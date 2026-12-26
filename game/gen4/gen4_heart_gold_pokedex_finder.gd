class_name Gen4HeartGoldPokedexFinder
extends RefCounted

## Johto's search from page to page (`PokedexApp_MainSeq_21`, `_26` and `_27`), until it is given up or has
## found something.

const FADE: int = 8

var closed: bool = false
var found: bool = false
var view: Gen4HeartGoldPokedexQuery
var _page: Gen4HeartGoldPokedexPage


func _init(page: Gen4HeartGoldPokedexPage) -> void:
	_page = page
	_open(Gen4HeartGoldPokedexSearch.new(page))


func _open(next: Gen4HeartGoldPokedexQuery) -> void:
	for index: int in 2:
		var art: Gen4HeartGoldPokedexArt = [_page.lower, _page.upper][index]
		art.clear()
		art.surface.colours.load(_page.files, art.archive, [Gen4HeartGoldPokedexArt.Colours.TOUCH, Gen4HeartGoldPokedexArt.Colours.UPPER][index])
	view = next
	view.open()
	_page.fade(Gen4Page.DARK, 0, FADE)


func step(pad: Gen4Pad) -> void:
	if view.lit():
		return
	view.step(pad)
	var asked: StringName = view.asked
	view.asked = &""
	match asked:
		&"choose": _leave_for(_page_of.bind((view as Gen4HeartGoldPokedexSearch).chosen_item))
		&"form": _leave_for(Gen4HeartGoldPokedexSearch.new.bind(_page, view.from_item))
		&"grid": _page.fade(0, Gen4Page.DARK, FADE, 1, func() -> void: closed = true)
		&"results":
			found = true
			closed = true


func _leave_for(make: Callable) -> void:
	_page.fade(0, Gen4Page.DARK, FADE, 1, func() -> void: _open(make.call()))


func _page_of(item: int) -> Gen4HeartGoldPokedexQuery:
	var out: Gen4HeartGoldPokedexQuery
	if item in [Gen4HeartGoldPokedexSearch.Item.HEIGHT, Gen4HeartGoldPokedexSearch.Item.WEIGHT]:
		out = Gen4HeartGoldPokedexRange.new(_page, item == Gen4HeartGoldPokedexSearch.Item.WEIGHT)
	else:
		out = Gen4HeartGoldPokedexChoice.new(_page, item)
	out.from_item = item
	return out
