class_name Gen5SeasonCard
extends RefCounted
## The names of the seasons gone by, one after the other over the top screen, the last of which gives way to the land
## (`EventSeasonBanner_CreateFieldTransition`). A press goes on to the end of each.

enum { COMES, STAYS, GOES }

const SEASONS: int = 4
const TIMES: Array[Vector3i] = [Vector3i(10, 30, 10), Vector3i(10, 60, 20)] ## In steps, for those on the way and for the last.
const WHOLE: int = 16

var done: bool = false
var _page: Gen4Page
var _layer: Gen4Layer
var _season: int
var _last: int
var _part: int = COMES
var _frame: int = 0
var _hurried: bool = false


func _init(page: Gen4Page, from: int, to: int) -> void:
	_page = page
	_season = from
	_last = to
	page.bottom.brightness = Gen4Page.DARK
	_begin()


func _begin() -> void:
	_page.top.drop(Gen5SeasonPage.LAYER)
	_layer = Gen5SeasonPage.paint_card(_page.top, _page.files, _season)
	_page.top.backdrop = true
	_page.top.queue_redraw()
	_part = COMES
	_frame = 0


func step(pad: Gen4Pad) -> void:
	_hurried = _hurried or pad.hit(PokeButton.A)
	_frame += 1
	var ends: bool = _season == _last
	var time: int = TIMES[int(ends)][_part]
	match _part:
		COMES:
			_layer.light = mini(_frame * WHOLE / time - WHOLE, 0)
		GOES when ends:
			var gone: int = mini(_frame * WHOLE / time, WHOLE)
			_layer.add_up(WHOLE - gone, gone)
			_page.bottom.brightness = gone - WHOLE
		GOES:
			_layer.light = maxi(-_frame * WHOLE / time, -WHOLE)
	if _frame > time or _part == STAYS and _hurried:
		_go_on(ends)


func _go_on(ends: bool) -> void:
	_part += 1
	_frame = 0
	if _part == GOES and ends:
		_page.top.backdrop = false
		_page.top.queue_redraw()
	elif _part > GOES:
		if ends:
			_page.top.drop(Gen5SeasonPage.LAYER)
			done = true
		else:
			_season = (_season + 1) % SEASONS
			_begin()
