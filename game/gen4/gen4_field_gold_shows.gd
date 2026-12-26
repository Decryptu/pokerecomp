class_name Gen4FieldGoldShows
extends RefCounted
## What only HeartGold and SoulSilver show over the map (`overlay_02_02245B80.s`), played by [Gen4FieldShows].

const ARCHIVE: StringName = &"demo_legend"
const ALARM: Array[int] = [13, 14, 12] ## Tiles, map, colours.
const RINGS: int = 2
const GLOW: int = 12 ## Sixteenths of the red light at its brightest.
const WHOLE: int = 31
const LEAVES: Array[int] = [41, 47] ## Six maps each of the two layers,
const LEAVES_TILES: int = 53
const LEAVES_COLOURS: int = 54
const LEAVES_MAPS: int = 6
const LEAVES_EVERY: int = 6 ## a map for so many frames.

var _shows: Gen4FieldShows
var _page: Gen4FieldPage
var _leaves: Array[Gen4Layer] = []


func _init(shows: Gen4FieldShows) -> void:
	_shows = shows
	_page = shows.page


func on_alarm(_row: Dictionary) -> void:
	_shows.play(_ring)


func on_departure(row: Dictionary) -> void:
	_shows.play(Gen4FieldTravelLance.new(_shows).leave.bind(row["object"], row["mount"]))


func on_bug_catch(row: Dictionary) -> void:
	_page.until(func() -> Variant: return null)
	_page.open(Gen4BugCatchPage.new(_page.data, _page.state, row["mon"], row["kept"]), func(result: Dictionary) -> void: _page.answer(result["new"]))


func on_voyage(row: Dictionary) -> void:
	_page.until(func() -> Variant: return null)
	_page.open(Gen4VoyagePage.new(_page.data, row["by"], row["way"], row["hour"], _page.state.gender == 1), func(_result: Dictionary) -> void: _page.answer(true))


func _ring() -> void: ## `ov02_02246330`
	var light := Gen4Layer.new()
	light.palette = Gen4Palette.new()
	light.palette.load(_page.files, ARCHIVE, ALARM[2])
	light.palette.flush()
	light.load_tiles(_page.files, ARCHIVE, ALARM[0])
	light.load_map(_page.files, ARCHIVE, ALARM[1])
	light.z_index = Gen4Surface.plane(0, 0)
	light.add_up(0, WHOLE)
	_page.top.add_child(light)
	_page.sound(&"SEQ_SE_GS_AJITO_SIREN")
	for ring: int in RINGS:
		await _shows.ticked
		for frame: int in GLOW * 2 + 1:
			await _shows.ticked
			var glow: int = GLOW - absi(GLOW - frame)
			light.add_up(glow, WHOLE - glow)
		await _shows.ticked
	while _page.playing(&"effect"):
		await _shows.ticked
	light.queue_free()


func on_leaves(row: Dictionary) -> void:
	if row["on"]:
		_shows.start(_blow)
	else:
		for layer: Gen4Layer in _leaves:
			layer.queue_free()
		_leaves.clear()


func _blow() -> void: ## `Task_LeavesEffect`
	var palette := Gen4Palette.new()
	palette.load(_page.files, ARCHIVE, LEAVES_COLOURS)
	palette.flush()
	for index: int in LEAVES.size():
		var layer := Gen4Layer.new()
		layer.palette = palette
		layer.load_tiles(_page.files, ARCHIVE, LEAVES_TILES)
		layer.z_index = Gen4Surface.plane(index, 2 + index)
		_page.top.add_child(layer)
		_leaves.append(layer)
	var frame: int = 0
	while not _leaves.is_empty():
		for index: int in _leaves.size():
			if frame % LEAVES_EVERY == 0:
				_leaves[index].load_map(_page.files, ARCHIVE, LEAVES[index] + frame / LEAVES_EVERY % LEAVES_MAPS)
				_leaves[index].repaint(Rect2i(0, 0, 32, 32), 0)
			_leaves[index].scroll = Vector2i(posmod(frame if index == 1 else -frame, 256), posmod(-frame, 256))
		frame += 1
		await _shows.ticked
