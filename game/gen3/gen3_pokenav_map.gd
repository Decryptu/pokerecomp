class_name Gen3PokenavMap
extends RefCounted # The PokéNav's Hoenn map: region_map.c's cursor and zoom, and the panel about the place under it.

enum Event { NONE, ZOOM, LEAVE }

const FULL_FRAMES: int = 4 # Two pixels each over the whole map, then one frame to land.
const NEAR_FRAMES: int = 8 # Two pixels each over the zoomed one, which moves under its cursor.
const ZOOM_FRAMES: int = 16
const NEAR := Vector2i(44, 52) # `scrollX` and `scrollY` keep the first cell this far from the zoomed map's corner.
const FOCUS := Vector2i(56, 72) # The point a zoom leaves in place, where the zoomed cursor stays.
const MARGIN: int = 80 # The map drawn past its edges, for the zoomed view.
const CURSOR_TICKS: int = 20
const LARGE_FRAMES: Array[int] = [0, 1, 2, 1]
const LARGE_TICKS: int = 10
const BLINK: int = 17
const DROP: int = 96 # How far the panel hangs below its place over the whole map.
const DIM: int = 6 # `BlendRegionMap` on the islands the map does not hold.
const OFF_MAP: Array[int] = [200, 201, 211] # Birth Island, Faraway Island and Navel Rock.
const TOWN_CELLS: int = 10
const LANDMARKS: int = 4
const LOOKS: Dictionary = { # `panel`, `name` and `town` place the panel, its text and the city map; `rise` is the panel's half pixels a frame.
	&"ruby": {"panel": Rect2i(14, 4, 15, 13), "name": Vector2i(112, 32), "town": Vector2i(128, 48), "text": Vector2i(112, 128), "rise": 16, "style": Gen3Font.NORMAL, "base": 0x280, "together": false},
	&"emerald": {"panel": Rect2i(17, 4, 12, 13), "name": Vector2i(136, 33), "town": Vector2i(144, 48), "text": Vector2i(136, 128), "rise": 9, "style": Gen3Font.NARROW, "base": 0, "together": true},
}
const KEY_PAUSES: Dictionary = {&"ruby": 121, &"emerald": 120} # The city map's key scrolls a word at a time.
const KEY_STEPS: Dictionary = {&"ruby": [15, 15, 15, 15], &"emerald": [12, 12, 12, 12, 13]}
const KEY_STARTS: Dictionary = {&"ruby": 134, &"emerald": 150} # When it first leaves the first word, which Ruby scrolls in.

var map: Gen3RegionMap
var place: Dictionary
var cell: Vector2i
var section: int
var zoomed: bool = false
var locked: bool = false # On an island off the map: no zoom, no cursor.
var _data: GameData
var _events: Gen3EventData
var _box: Gen3MenuBox
var _look: Dictionary
var _assets: Gen3Assets
var _region: Gen3Assets
var _direction := Vector2i.ZERO
var _moving: int = 0
var _near: bool = false # The zoom a change goes to.
var _zoom: int = 0 # Frames into the map's own change, 0 when it stands.
var _drop: int = DROP * 2 # In half pixels.
var _clock: int = 0
var _pictures: Dictionary = {}
var _view_key := Vector3i(-1, 0, 0)
var _view: Image


func _init(data: GameData, events: Gen3EventData, box: Gen3MenuBox, options: Dictionary) -> void:
	_data = data
	_events = events
	_box = box
	_look = LOOKS[box.engine]
	_assets = data.gen3_assets(&"pokenav")
	_region = data.gen3_assets(&"region_map")
	map = Gen3RegionMap.new(data)
	var here: Array = options.get("map", [])
	place = map.place(events, here, options.get("at", Vector2i.ZERO), options.get("exit", {}))
	locked = box.engine == &"emerald" and here.size() >= 2 and int(data.world_map_header(int(here[0]), int(here[1])).get("region_map_section", -1)) in OFF_MAP
	cell = place["cell"]
	section = place["section"]
	zoomed = bool(events.options.get("map_zoom", false)) and not locked
	_near = zoomed
	_drop = 0 if zoomed else DROP * 2


func step(held: Array[int], pressed: Array[int]) -> Event: # One frame of `DoRegionMapInputCallback`.
	if locked:
		return Event.LEAVE if PokeButton.B in pressed else Event.NONE
	if _moving > 0:
		_moving -= 1
		if _moving == 0:
			cell += _direction
			section = map.section_at(cell)
		return Event.NONE
	if PokeButton.B in pressed:
		return Event.LEAVE
	if PokeButton.A in pressed:
		return Event.ZOOM
	_direction = (cell + Vector2i(
		int(PokeButton.RIGHT in held) - int(PokeButton.LEFT in held), int(PokeButton.DOWN in held) - int(PokeButton.UP in held)
	)).clamp(Vector2i.ZERO, map.size - Vector2i.ONE) - cell
	if _direction != Vector2i.ZERO:
		_moving = NEAR_FRAMES if zoomed else FULL_FRAMES
	return Event.NONE


func tick() -> void:
	_clock += 1


func start_zoom() -> void:
	_near = not zoomed
	_zoom = 0


func change_zoom() -> bool: # A frame of the change; true when it is over. Ruby moves the panel before the map shrinks and after it grows.
	var together: bool = _look["together"]
	var settled: bool = false
	if together or not _near or zoomed:
		settled = _slide_panel()
	if zoomed == _near:
		return settled
	if together or _near or settled:
		_zoom += 1
	if _zoom == ZOOM_FRAMES:
		_zoom = 0
		zoomed = _near
		_events.options["map_zoom"] = zoomed
	return false


func _slide_panel() -> bool:
	var target: int = 0 if _near else DROP * 2
	_drop = move_toward(_drop, target, _look["rise"])
	return _drop == target


func draw(canvas: Gen3Canvas) -> void:
	canvas.image.blit_rect(_map_view(), Rect2i(Vector2i.ZERO, Gen3Canvas.SIZE), Vector2i.ZERO)
	if locked:
		canvas.fade(DIM)
	var still: bool = _zoom == 0 and not locked
	if still and (not bool(place["cave"]) or _clock / BLINK % 2 == 0):
		canvas.draw(_picture("player"), _player_at())
	_draw_panel(canvas, Vector2i(0, ceili(_drop / 2.0)))
	if still and zoomed:
		canvas.draw(_picture("large_%d" % LARGE_FRAMES[_clock / LARGE_TICKS % LARGE_FRAMES.size()]), FOCUS - Vector2i(16, 16))
	elif still:
		canvas.draw(_picture("cursor_%d" % (_clock / CURSOR_TICKS % 2)), (map.origin + cell) * 8 + _drift() - Vector2i(4, 4))


func _drift() -> Vector2i: # Screen pixels into the step being made.
	if _moving == 0:
		return Vector2i.ZERO
	return _direction * 2 * ((NEAR_FRAMES if zoomed else FULL_FRAMES + 1) - _moving)


func _scroll() -> Vector2i:
	return cell * 8 - NEAR + (_drift() / 2 if zoomed else Vector2i.ZERO)


func _player_at() -> Vector2i:
	var home: Vector2i = place["cell"]
	return home * 16 - Vector2i(40, 42) - _scroll() * 2 if zoomed else (map.origin + home) * 8 - Vector2i(4, 4)


func _map_view() -> Image: # `CalcZoomScrollParams` on the map at twice its size, so half a pixel is exact.
	var near: int = ZOOM_FRAMES - _zoom if zoomed else _zoom
	var key := Vector3i(_scroll().x, _scroll().y, near) if near > 0 else Vector3i.ZERO
	if key != _view_key or _view == null:
		var scroll: Vector2i = _scroll() * near / ZOOM_FRAMES
		var from: Vector2i = (scroll + Vector2i(MARGIN, MARGIN)) * 2 + FOCUS * near / ZOOM_FRAMES
		_view = _picture("map").get_region(Rect2i(from, Gen3Canvas.SIZE * (ZOOM_FRAMES * 2 - near) / ZOOM_FRAMES))
		_view.resize(Gen3Canvas.SIZE.x, Gen3Canvas.SIZE.y, Image.INTERPOLATE_NEAREST)
		_view_key = key
	return _view


func _draw_panel(canvas: Gen3Canvas, drop: Vector2i) -> void:
	var kind: int = map.kind(_events, section)
	var key: String = "panel_%d_%d_%d" % [section, kind, map.part_of(cell)]
	canvas.draw(_picture(key), drop)
	if kind == Gen3RegionMap.Kind.VISITED:
		_draw_key(canvas, (_look["text"] as Vector2i) + drop)


func _draw_key(canvas: Gen3Canvas, at: Vector2i) -> void: # The names of a city map's marks, scrolling by.
	var strip: Image = _picture("key")
	var offset: int = key_offset(_box.engine, _clock)
	if _box.engine == &"ruby":
		canvas.draw_wrapped(strip, Vector2i(offset * 8 - at.x, -at.y), Rect2i(at, Vector2i(120, 8)))
		return
	for part: int in 3:
		canvas.draw(strip, at + Vector2i(part * 32, 0), Rect2i((offset + part * 4) % 61 * 8, 0, 32, 8))


static func key_offset(engine: StringName, ticks: int) -> int: # In tiles: each run of steps, then a pause.
	var start: int = KEY_STARTS[engine]
	if engine == &"emerald" and ticks < start:
		return 0
	var steps: Array = KEY_STEPS[engine]
	var pause: int = KEY_PAUSES[engine]
	var width: int = steps.reduce(func(sum: int, run: int) -> int: return sum + run, 0)
	var left: int = posmod(ticks - start, width + pause * steps.size())
	var offset: int = 0
	for run: int in steps:
		if left < run + pause:
			return (offset + mini(left, run)) % width
		left -= run + pause
		offset += run
	return 0


func _picture(name: String) -> Image:
	if not _pictures.has(name):
		_pictures[name] = _render(name)
	return _pictures[name]


func _render(name: String) -> Image:
	match name.get_slice("_", 0):
		"map":
			var wide: Image = Gen3RegionMapScreen.hoenn_picture(_region, MARGIN)
			return Gen3Canvas.scaled(wide, wide.get_size() * 2)
		"player":
			return Gen3RegionMapScreen.player_icon(_region, clampi(_events.gender, 0, 1))
		"large":
			return Gen3Canvas.tiles(_region.bytes("cursor_large"), Gen3Canvas.colors(_region.bytes("cursor_palette")), 4, int(name.get_slice("_", 1)) * 16, 16)
		"panel":
			return _panel(int(name.get_slice("_", 2)), int(name.get_slice("_", 3)))
		"key":
			return _key_strip()
	return Gen3Canvas.tiles(_region.bytes("cursor_tiles"), Gen3Canvas.colors(_region.bytes("cursor_palette")), 2, int(name.get_slice("_", 1)) * 4, 4)


func _town_colors() -> PackedInt32Array:
	return Gen3Canvas.colors(_assets.bytes("town_palette"))


func _key_strip() -> Image:
	if _assets.has("town_text_tiles"):
		return Gen3Canvas.tiles(_assets.bytes("town_text_tiles"), _town_colors(), 64)
	return Gen3Canvas.tilemap(_assets.bytes("town_tiles"), _assets.bytes("town_text_map"), _town_colors(), Vector2i(60, 1), {"base": _look["base"], "bank": 3})


func _panel(kind: int, part: int) -> Image: # `UpdateMapSecInfoWindow`: the name, then a city's map or a route's landmarks.
	var canvas := Gen3Canvas.new(Gen3Canvas.CLEAR)
	var own: PackedInt32Array = Gen3Canvas.colors(_assets.bytes("info_palette"), true) if _assets.has("info_palette") else PackedInt32Array()
	var ink: PackedInt32Array = _box.ink if own.is_empty() else PackedInt32Array([own[2], own[3]])
	_box.window(canvas, _look["panel"], 0 if own.is_empty() else own[1])
	if kind == Gen3RegionMap.Kind.NONE:
		return canvas.image
	var at: Vector2i = _look["name"]
	_box.font.draw(canvas.image, at, map.title(section), ink, _look["style"])
	if kind == Gen3RegionMap.Kind.VISITED and _assets.has("city_%d_%d" % [section, part]):
		var town: Image = Gen3Canvas.tilemap(
			_assets.bytes("town_tiles"), _assets.bytes("city_%d_%d" % [section, part]), _town_colors(), Vector2i(TOWN_CELLS, TOWN_CELLS), {"base": _look["base"], "bank": 3}
		)
		canvas.draw(town, _look["town"])
	elif kind in [Gen3RegionMap.Kind.ROUTE, Gen3RegionMap.Kind.FRONTIER]:
		for line: PackedByteArray in landmarks(_assets, _events, section, part).slice(0, LANDMARKS):
			at.y += 16
			_box.font.draw(canvas.image, at, line, ink, _look["style"])
	return canvas.image


static func landmarks(assets: Gen3Assets, events: Gen3EventData, place_section: int, part: int) -> Array[PackedByteArray]: # `GetLandmarkName`: those with no flag, or whose flag is set.
	var out: Array[PackedByteArray] = []
	var run: PackedByteArray = assets.bytes("landmark_%d_%d" % [place_section, part])
	var at: int = 0
	while at + 2 < run.size():
		var flag: int = run.decode_u16(at)
		var end: int = run.find(Gen3Text.EOS, at + 2) + 1
		if end == 0:
			break
		if flag == 0xFFFF or events.flag_get(flag):
			out.append(run.slice(at + 2, end))
		at = end
	return out
