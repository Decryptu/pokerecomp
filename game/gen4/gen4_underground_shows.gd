class_name Gen4UndergroundShows
extends RefCounted
## What [Gen4FieldPage] shows of Sinnoh's Underground: down there the field is on the lower screen, under the pen, and
## [Gen4UndergroundMap] takes the place of the Pokétch.

const COMES_UP: int = 30 ## Frames the upper screen takes, either way.
const RECORD := Rect2i(4, 2, 24, 19)
const LINGERS: int = 2 ## Frames that a list is still there when nothing takes its place.
const LINE_LEADS: int = 3 ## Frames for the line about the one who digs to begin before the screens close.

var _shows: Gen4FieldShows
var _page: Gen4FieldPage
var _map: Gen4UndergroundMap
var _menu: Gen4UndergroundMenu
var _chosen: StringName = &"" ## In the menu.
var _picked: Array = [] ## In the list, as the field is told.
var _from: StringName = &"" ## Where its cursor stood.
var _record: Gen4Window
var _list: Gen4UndergroundList
var _left: Gen4UndergroundList ## One that was chosen from, there until what comes of it is.
var _lingers: int = 0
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
		_map.step(_tunnels())
	if _menu != null:
		_step_menu(pad)
	_step_list(pad)
	_step_record(pad)


func on_underground_way(row: Dictionary) -> void:
	_arrives = row["how"] == &"sink"
	match row["how"]:
		&"leave": _shows.play(_leave)
		&"arrive": _shows.play(_wipe.bind(false))
		_: _shows.play(Callable(Gen4UndergroundHole.new(_shows), row["how"]))


func _leave() -> void: ## `SecretBases_MoveToFromSecretBaseTask`, its first half
	_page.sound(&"SEQ_SE_DP_KAIDAN2")
	await _wipe(true)


func _wipe(out: bool) -> void:
	if out:
		_page.wipe_in_turn(true, _page.bottom, _page.top, Vector2i(Gen4Underground.HALF_CIRCLE, Gen4Underground.CIRCLE))
		await _end_map()
	else:
		_page.wipe_in_turn(false, _page.top, _page.bottom, Vector2i(Gen4Underground.CIRCLE, Gen4Underground.HALF_CIRCLE))
	await _shows.wait_fade()


func on_underground_decorate(_row: Dictionary) -> void:
	_drop_left()
	_shows.play(Gen4UndergroundDecorating.new(_shows).run)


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
	await _wipe(true)
	_page.open(Gen4MiningPage.new(_page.data, _tunnels().own, wall, _page.state.options))
	await _shows.ticked
	_map = Gen4UndergroundMap.new(_page)
	await _wipe(false)


func on_underground_trap(row: Dictionary) -> void:
	_shows.play(Gen4UndergroundTrapShow.new(_shows, row).play)


func on_scene_light(row: Dictionary) -> void:
	_page.top.scene_light = row["to"]


func on_underground_list(row: Dictionary) -> void:
	_drop_left()
	_list = Gen4UndergroundList.new(_page, row)
	_page.until(func() -> Variant: return null if _list != null else _picked)


func on_underground_record(row: Dictionary) -> void: ## `UndergroundRecords_ShowTrainerCase`
	_record = _page.text_window(_page.top, Gen4Talk.LAYER, RECORD)
	_record.frame(_page.data, Gen4Window.Frame.FIELD)
	_record.fill(Gen4Font.PAPER)
	for line: Array in row["lines"]:
		_record.write(Gen4Font.of(_page.data), line[0], line[1], line[2])
	_page.sound(&"SEQ_SE_DP_WIN_OPEN")
	_page.until(func() -> Variant: return true if _record == null else null)


func _step_record(pad: Gen4Pad) -> void:
	if _record != null and (pad.hit(PokeButton.A) or pad.hit(PokeButton.B)):
		_record.get_parent().remove_child(_record)
		_record.free()
		_record = null


func _step_list(pad: Gen4Pad) -> void:
	if _left != null:
		_lingers -= 1
		if _lingers == 0:
			_drop_left()
	if _list == null:
		return
	var chosen: int = _list.step(pad)
	if chosen != Gen4List.NOTHING:
		_picked = [chosen, Vector2i(_list.list.top, _list.list.at)]
		_left = _list
		_lingers = -1 if _list.stays(chosen) else LINGERS
		_list = null


func _drop_left() -> void:
	if _left != null:
		_left.close()
		_left = null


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
