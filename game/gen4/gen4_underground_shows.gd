class_name Gen4UndergroundShows
extends RefCounted
## What [Gen4FieldPage] shows of Sinnoh's Underground: down there the field is on the lower screen, under the pen, and
## [Gen4UndergroundMap] takes the place of the Pokétch.

const COMES_UP: int = 30 ## Frames the upper screen takes, either way.
const LINE_LEADS: int = 3 ## Frames for the line about the one who digs to begin before the screens close.

var _shows: Gen4FieldShows
var _page: Gen4FieldPage
var _map: Gen4UndergroundMap
var _menu: Gen4UndergroundMenu
var _chosen: StringName = &"" ## In the menu.
var _from: StringName = &"" ## Where its cursor stood.
var _arrives: bool = false ## Through the hole: the map opens once the player has landed.


func _init(shows: Gen4FieldShows) -> void:
	_shows = shows
	_page = shows.page


func enter(map: int) -> void: ## Another map is shown.
	_page.swapped = map == Gen4Underground.MAP
	_page.top.dress = []
	_map = null
	if not _page.swapped:
		return
	_page.top.dress = Gen4Underground.dress(_page.files)
	_page.bottom.clear()
	if not _arrives:
		_map = Gen4UndergroundMap.new(_page)


func _tunnels() -> Gen4FieldPuzzleUnderground:
	return _page.field.features.puzzle as Gen4FieldPuzzleUnderground


func step(pad: Gen4Pad) -> void:
	if _map != null and _tunnels() != null:
		_map.step(_tunnels().square(), _tunnels().heard)
	if _menu != null:
		_step_menu(pad)


func on_underground_way(row: Dictionary) -> void:
	_arrives = row["how"] == &"sink"
	_shows.play(Callable(Gen4UndergroundHole.new(_shows), row["how"]))


func on_underground_map(row: Dictionary) -> void:
	_shows.play(_come_up if row["on"] else _go_dark)


func _come_up() -> void:
	_page.bottom.brightness = Gen4Page.DARK
	_map = Gen4UndergroundMap.new(_page)
	await _dim(Gen4Page.DARK, 0)


func _go_dark() -> void:
	await _end_map()
	await _dim(0, Gen4Page.DARK)
	_map = null
	_page.bottom.clear()
	_page.bottom.brightness = 0


func _end_map() -> void:
	_map.end()
	while _map.state != Gen4UndergroundMap.State.OVER:
		await _shows.ticked


func _dim(from: int, to: int) -> void: ## `BrightnessController_StartTransition`, of the upper screen alone.
	for frame: int in COMES_UP:
		await _shows.ticked
		_page.bottom.brightness = from + (to - from) * (frame + 1) / COMES_UP


func on_underground_line(row: Dictionary) -> void:
	if _map != null:
		_map.tell(row["text"])


func on_touch_radar(row: Dictionary) -> void:
	var radar := Gen4UndergroundRadar.new(_shows)
	_shows.play(radar.ring.bind(row["at"], _tunnels().near(radar.square(row["at"]))))


func on_mining(row: Dictionary) -> void:
	_shows.play(_mine.bind(row["wall"]))


func _mine(wall: Gen4Mining) -> void: ## `Mining_GameTask`
	for frame: int in LINE_LEADS:
		await _shows.ticked
	_page.wipe_in_turn(true, _page.bottom, _page.top, Vector2i(Gen4Underground.HALF_CIRCLE, Gen4Underground.CIRCLE))
	await _end_map()
	await _shows.wait_fade()
	_page.open(Gen4MiningPage.new(_page.data, _tunnels().own, wall, _page.state.options))
	await _shows.ticked
	_map = Gen4UndergroundMap.new(_page)
	_page.wipe_in_turn(false, _page.top, _page.bottom, Vector2i(Gen4Underground.CIRCLE, Gen4Underground.HALF_CIRCLE))
	await _shows.wait_fade()


func on_underground_menu(_row: Dictionary) -> void:
	_menu = Gen4UndergroundMenu.new(_page, _page.state, _from)
	_page.until(func() -> Variant: return null if _menu != null else _chosen)


func _step_menu(pad: Gen4Pad) -> void:
	_chosen = _menu.step(pad)
	if _menu.heard != null:
		_page.sound(_menu.heard)
	if _chosen != &"":
		_from = _menu.action()
		_menu.close()
		_menu = null
