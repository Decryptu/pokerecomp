class_name Gen3RegionMapKanto
extends RefCounted # FireRed and LeafGreen's half of [Gen3RegionMapScreen]: the unfolding map, its Sevii pages and the dungeon guide.

const CANCEL := Vector2i(21, 13)
const SWITCH := Vector2i(21, 11)
const SWITCH_FLAGS: Array[int] = [0x845, 0x846] # `FLAG_SYS_SEVII_MAP_123` and `_4567`.
const WINDOW := Rect2i(24, 16, 192, 144) # `sMapWindowDim`.
const NAME_BOX := Rect2i(24, 16, 120, 16)
const SHADE: int = 6
const FOLDED: int = 104 # The left edges' centre while the map is shut; the right ones mirror it.
const EDGE_STEPS: Array[Vector2i] = [Vector2i(6, 8), Vector2i(10, 5), Vector2i(14, 3), Vector2i(17, 2)] # `[last step, pixels]`, then one a frame.
const EDGES: Array[String] = ["edge_top_left", "edge_mid_left", "edge_bottom_left", "edge_top_right", "edge_mid_right", "edge_bottom_right"]
const WHITE: int = 0x7FFF
const GREEN: int = 7
const RED: int = 10
const TANOBY: int = 184
const MONEAN: int = 188
const NO_PREVIEW: int = 138 # Rock Tunnel's picture stands in.
const GUIDE_TINT: int = 66 # Frames until the open picture is tinted, one before its text.
const GUIDE_TEXT: int = 67
const FLY_TICKS := Vector2i(30, 90)
const MENU_ROWS: Array[int] = [6, 6, 4, 3] # `yOffset` by the last row's number.
const MENU_MAPS: Array[String] = ["switch_1", "switch_1", "switch_all", "switch_3"]

var _screen: Gen3RegionMapScreen:
	get:
		return _owner.get_ref()
var _owner: WeakRef # The screen owns this.
var _map: Gen3RegionMap
var _data: GameData
var _events: Gen3EventData
var _assets: Gen3Assets
var _font: Gen3Font
var _colors: PackedInt32Array
var _pictures: Dictionary = {}
var _snap: int = 0
var _shown: bool = false # The map itself, once the edges have moved off it.
var _edge: int = FOLDED
var _edge_steps: int = 0
var _white: int = 0
var _names: bool = false
var _switchable: bool = false
var _menu: int = -1 # The Sevii page the switch menu points at, or -1.
var _menu_alpha: int = 0
var _menu_shade: int = 0
var _menu_from: int = 0
var _guide: int = -1 # The dungeon whose picture is open, or -1.
var _guide_open: int = 0
var _guide_time: int = 0


func _init(screen: Gen3RegionMapScreen, data: GameData, events: Gen3EventData) -> void:
	_owner = weakref(screen)
	_map = screen.map
	_data = data
	_events = events
	_assets = data.gen3_assets(&"region_map")
	_font = Gen3Font.new(data.gen3_assets(&"ui"), &"firered")
	_colors = Gen3Canvas.colors(_assets.bytes("top_palette"), true)
	_colors.resize(16)
	_font.keypad = Gen3Canvas.colors(_assets.bytes("top_palette").slice(0, 32))
	_switchable = screen.mode == &"view" and events.flag_get(SWITCH_FLAGS[0])


func start() -> void:
	_screen.landed()
	if _screen.mode != &"view":
		_shown = true
		_names = true
		_screen.run([_screen.fade_in])
		return
	_edge = FOLDED
	_screen.run([_screen.fade_in, _screen.call_once(_screen.play.bind("card_open")), _unfold, _screen.call_once(_whiten), _clear_white])


func animate() -> void:
	pass


func _unfold() -> bool:
	if _edge == 0:
		return true
	_edge -= _edge_speed()
	return false


func _fold() -> bool:
	if _edge == FOLDED:
		return true
	_edge += _edge_speed()
	return false


func _edge_speed() -> int:
	_edge_steps += 1
	for step: Vector2i in EDGE_STEPS:
		if _edge_steps <= step.x + 1:
			return step.y
	return 1


func _whiten() -> void:
	_screen.play("gate")
	_shown = true
	_white = 15


func _clear_white() -> bool:
	_white -= 1
	if _white > 2:
		return false
	_white = 0
	_names = true
	return true


func leave() -> void:
	var answer := _screen.call_once(_screen.cancel)
	if _screen.mode != &"view":
		_screen.run([_screen.fade_out, answer])
		return
	_names = false
	_edge_steps = 0
	_screen.run([_blank, _screen.call_once(_start_fold), _fold, _screen.fade_out, answer])


func _blank() -> bool:
	_white += 1
	return _white == 15


func _start_fold() -> void:
	_screen.play("card_flipping")
	_shown = false
	_white = 0


func snap() -> void: # `SnapToIconOrButton`: the player, the switch button, then cancel.
	_snap = (_snap + 1) % 3
	if _snap == 0 and _screen.region != int(_screen.place["region"]):
		_snap = 1
	if _snap == 1 and not _switchable:
		_snap = 2
	_screen.cell = [_screen.place["cell"], SWITCH, CANCEL][_snap]
	_screen.landed()


func dungeon() -> int:
	var found: int = _map.section_at(_screen.cell, _screen.region, true)
	return _map.none if found == Gen3RegionMap.CERULEAN_CAVE and _map.hidden(_events, found) else found


func landed() -> void:
	if _map.hidden(_events, _screen.section):
		_screen.section = _map.none
	if not _names:
		return
	var kind: int = _town_kind(_screen.section)
	var under: int = _map.kind(_events, dungeon(), true)
	if _screen.mode == &"fly" and kind == Gen3RegionMap.Kind.VISITED:
		_screen.play("dex_page")
	elif _screen.section != 99 and (kind >= Gen3RegionMap.Kind.VISITED or under >= Gen3RegionMap.Kind.VISITED):
		_screen.play("dex_scroll")
	if _screen.cell == CANCEL or (_switchable and _screen.cell == SWITCH):
		_screen.play("spit_up")


func _town_kind(section: int) -> int: # Route 4's Pokémon Center is only a place to Fly to.
	return Gen3RegionMap.Kind.NONE if section == 99 and _screen.mode != &"fly" else _map.kind(_events, section)


func choose() -> void:
	if _screen.cell == CANCEL:
		_screen.play("hyper_beam")
		leave()
	elif _switchable and _screen.cell == SWITCH:
		_screen.play("hyper_beam")
		_open_menu()
	elif _screen.mode == &"fly" and _town_kind(_screen.section) == Gen3RegionMap.Kind.VISITED:
		_screen.play("use_item")
		_screen.fly()
	elif _screen.mode == &"view" and _map.kind(_events, dungeon(), true) == Gen3RegionMap.Kind.VISITED:
		_open_guide()


func _open_menu() -> void:
	_menu = _screen.region
	_menu_from = _menu
	_menu_alpha = 0
	_menu_shade = 0
	_names = false
	_screen.run([_menu_step.bind(2, 0), _menu_step.bind(0, 1), _run_menu])


func _menu_step(alpha: int, shade: int) -> bool:
	_menu_alpha = clampi(_menu_alpha + alpha, 0, 16)
	_menu_shade = clampi(_menu_shade + shade, 0, SHADE)
	if alpha != 0:
		return _menu_alpha == (16 if alpha > 0 else 0)
	return _menu_shade == (SHADE if shade > 0 else 0)


func _last_page() -> int:
	return 3 if _events.flag_get(SWITCH_FLAGS[1]) else 1


func _run_menu() -> bool:
	var row: int = _menu + int(_screen.pressed_any([PokeButton.DOWN])) - int(_screen.pressed_any([PokeButton.UP]))
	if row != _menu and row >= 0 and row <= _last_page():
		_screen.play("bag_cursor")
		_menu = row
	if _screen.pressed_any([PokeButton.A]):
		_screen.play("swift")
	elif _screen.pressed_any([PokeButton.B]):
		_menu = _menu_from
	else:
		_screen.region = _menu
		return false
	_screen.region = _menu
	_screen.run([_menu_step.bind(0, -1), _menu_step.bind(-2, 0), _screen.call_once(_close_menu)])
	return true


func _close_menu() -> void:
	_menu = -1
	_screen.section = _map.section_at(_screen.cell, _screen.region)
	_names = true


func _open_guide() -> void:
	_guide = dungeon()
	_guide_open = 0
	_guide_time = 0
	_names = false
	_screen.run([_guide_step.bind(1), _read_guide, _guide_step.bind(-1), _screen.call_once(_close_guide)])


func _guide_step(step: int) -> bool:
	_guide_open += step
	return _guide_open == (8 if step > 0 else 0)


func _read_guide() -> bool: # `Task_DrawDungeonMapPreviewFlavorText`: the picture, its tint, then the text.
	_guide_time += 1
	if _guide_time < GUIDE_TEXT or not _screen.pressed_any([PokeButton.A, PokeButton.B]):
		return false
	_guide_time = GUIDE_TINT
	return true


func _close_guide() -> void:
	_guide = -1
	_names = true


func compose() -> Image:
	var canvas := Gen3Canvas.new(_colors[15])
	if _screen.mode == &"view":
		_draw_paper(canvas)
	else:
		canvas.draw(_picture("background"), Vector2i.ZERO)
	if not _shown:
		_draw_edges(canvas)
		return canvas.image
	_draw_map(canvas)
	if _white > 0:
		_tint(canvas, WINDOW, _white, WHITE)
	if _names:
		_draw_names(canvas)
	if _menu >= 0:
		_draw_menu(canvas)
	if _guide >= 0:
		_draw_guide(canvas)
	_draw_bar(canvas)
	return canvas.image


func _draw_paper(canvas: Gen3Canvas) -> void:
	if _shown:
		canvas.draw(_picture("paper"), Vector2i.ZERO)
		return
	canvas.fill(Rect2i(Vector2i.ZERO, Gen3Canvas.SIZE), Gen3FieldVram.rgba(0))
	var inside := Rect2i(_edge, 16, 240 - _edge * 2, 144)
	canvas.draw(_picture("paper"), inside.position, inside)


func _draw_edges(canvas: Gen3Canvas) -> void:
	for index: int in EDGES.size():
		var x: int = _edge if index < 3 else 240 - _edge
		canvas.draw(_picture(EDGES[index]), Vector2i(x - 16, 64 * (index % 3) + 8))


func _draw_map(canvas: Gen3Canvas) -> void:
	canvas.draw(_picture("map_%d" % _screen.region), Vector2i.ZERO)
	if _switchable:
		canvas.draw(_picture("switch_button"), Vector2i(192, 112))
	for icon: Vector3i in _icons():
		canvas.draw(_picture("dungeon_%d" % icon.z), Vector2i(icon.x, icon.y))
	if _screen.region == int(_screen.place["region"]):
		_screen._draw_player(canvas)
	if _screen.mode == &"fly":
		var beat: int = int(_screen.clock % FLY_TICKS.y >= FLY_TICKS.x)
		for spot: Vector2i in _landings():
			canvas.draw(_picture("fly_%d" % beat), spot)
	if _menu < 0:
		canvas.draw(_screen._cursor_frame(), _screen._cursor_at())


func _icons() -> Array: # `CreateDungeonIcons`: pushed to the corner of a cell that holds a town.
	var key: String = "icons_%d" % _screen.region
	if not _pictures.has(key):
		var out: Array[Vector3i] = []
		for at: int in _map.size.x * _map.size.y:
			var spot := Vector2i(at % _map.size.x, at / _map.size.x)
			var found: int = _map.section_at(spot, _screen.region, true)
			if found == _map.none or (found == Gen3RegionMap.CERULEAN_CAVE and _map.hidden(_events, found)):
				continue
			var above: int = _map.section_at(spot, _screen.region)
			var corner: int = 2 if _town_kind(above) in [Gen3RegionMap.Kind.VISITED, Gen3RegionMap.Kind.UNVISITED] and above != 100 else 0
			var pixel: Vector2i = (_map.origin + spot) * 8 + Vector2i(corner, corner)
			out.append(Vector3i(pixel.x, pixel.y, int(_map.kind(_events, found, true) == Gen3RegionMap.Kind.VISITED)))
		_pictures[key] = out
	return _pictures[key]


func _landings() -> Array:
	var key: String = "landings_%d" % _screen.region
	if not _pictures.has(key):
		var out: Array[Vector2i] = []
		for at: int in _map.size.x * _map.size.y:
			var spot := Vector2i(at % _map.size.x, at / _map.size.x)
			if _town_kind(_map.section_at(spot, _screen.region)) == Gen3RegionMap.Kind.VISITED:
				out.append((_map.origin + spot) * 8 - Vector2i(4, 4))
		_pictures[key] = out
	return _pictures[key]


func _tint(canvas: Gen3Canvas, area: Rect2i, sixteenths: int, color: int = 0) -> void:
	var part := Gen3Canvas.new(Gen3Canvas.CLEAR, Vector2i.ONE)
	part.image = canvas.image.get_region(area)
	part.fade(sixteenths, color)
	canvas.image.blit_rect(part.image, Rect2i(Vector2i.ZERO, area.size), area.position)


func _ink(color: int) -> PackedInt32Array:
	return PackedInt32Array([_colors[color], _colors[2]])


func _draw_names(canvas: Gen3Canvas) -> void: # `DisplayCurrentMapName` and `DisplayCurrentDungeonName`, over the map darkened under them.
	if _screen.section != _map.none:
		_tint(canvas, NAME_BOX, SHADE)
		_font.draw(canvas.image, NAME_BOX.position + Vector2i(2, 2), _map.title(_screen.section), _ink(1))
	var under: int = dungeon()
	if under != _map.none:
		var area := Rect2i(NAME_BOX.position + Vector2i(0, 16), NAME_BOX.size)
		_tint(canvas, area, SHADE)
		var visited: bool = _map.kind(_events, under, true) == Gen3RegionMap.Kind.VISITED
		_font.draw(canvas.image, area.position + Vector2i(12, 2), _map.title(under), _ink(GREEN if visited else RED))


func _draw_bar(canvas: Gen3Canvas) -> void: # `PrintTopBarTextLeft` and `Right`.
	if _white > 0:
		return
	_font.draw(canvas.image, Vector2i(144, 0), "<KEYPAD_ICON 10>PICK" if _menu >= 0 else "<KEYPAD_ICON 12>MOVE", _ink(1), Gen3Font.SMALL)
	_font.draw(canvas.image, Vector2i(192, 0), _bar_text(), _ink(1), Gen3Font.SMALL)


func _bar_text() -> String:
	if _menu >= 0:
		return "<KEYPAD_ICON 0>OK"
	if _guide >= 0 or _screen.cell == CANCEL:
		return "<KEYPAD_ICON 0>CANCEL"
	if _switchable and _screen.cell == SWITCH:
		return "<KEYPAD_ICON 0>SWITCH"
	if _screen.mode == &"fly":
		return "<KEYPAD_ICON 0>OK" if _town_kind(_screen.section) == Gen3RegionMap.Kind.VISITED else ""
	return "<KEYPAD_ICON 0>GUIDE" if _screen.mode == &"view" and _map.kind(_events, dungeon(), true) == Gen3RegionMap.Kind.VISITED else ""


func _draw_menu(canvas: Gen3Canvas) -> void: # `Task_SwitchMapMenu`: the list blends in, then all but the row it points at darkens.
	canvas.draw(_picture("%s_%d" % [MENU_MAPS[_last_page()], _menu_alpha]), Vector2i.ZERO)
	if _menu_alpha < 16:
		return
	var row := Rect2i(72, 8 * (MENU_ROWS[_last_page()] + 4 * _menu), 96, 32)
	var lit: Image = canvas.image.get_region(row)
	canvas.fade(_menu_shade, 0)
	canvas.image.blit_rect(lit, Rect2i(Vector2i.ZERO, row.size), row.position)
	if _menu_shade == SHADE:
		var beat: int = _screen.clock / Gen3RegionMapScreen.CURSOR_TICKS % 2
		canvas.draw(_picture("left_%d" % beat), Vector2i(72, row.position.y))
		canvas.draw(_picture("right_%d" % beat), Vector2i(136, row.position.y))


func _draw_guide(canvas: Gen3Canvas) -> void: # `UpdateDungeonMapPreview`: the picture grows from the cursor to `(16, 32)-(224, 136)`.
	var spot: Vector2i = _screen.cell * 8 + Vector2i(32, 24)
	var first := Vector2i((16 - spot.x) / 8, (32 - spot.y) / 8)
	var last := Vector2i((224 - spot.x - 8) / 8, (136 - spot.y - 8) / 8)
	var area := Rect2i(spot + first * _guide_open, Vector2i(8, 8) + (last - first) * _guide_open)
	canvas.fade(mini(_guide_open, SHADE), 0)
	var tint: int = clampi(_guide_time - GUIDE_TINT + 5, 0, 5)
	canvas.draw(_picture("preview_%d_%d" % [_guide, tint]), area.position, area)
	if _guide_open < 8 or _guide_time < GUIDE_TEXT:
		return
	var text: PackedByteArray = _assets.bytes("guide_%d" % _guide)
	_font.draw(canvas.image, Vector2i(28, 48), _map.title(_guide) if not text.is_empty() else "No data", _ink(GREEN))
	_font.draw(canvas.image, Vector2i(26, 62), text if not text.is_empty() else "No data", _ink(1))


func _picture(name: String) -> Image:
	if not _pictures.has(name):
		_pictures[name] = _render(name)
	return _pictures[name]


func _render(name: String) -> Image:
	var number: int = int(name.get_slice("_", 1))
	match name.get_slice("_", 0):
		"map":
			var map_name: String = "map_tilemap" if number == 0 else "map_tilemap_%d" % number
			return Gen3Canvas.tilemap(_assets.bytes("map_tiles"), _without_islands(_assets.bytes(map_name), number), _map_palette(), Vector2i(30, 20))
		"background":
			return Gen3Canvas.tilemap(_assets.bytes("background_tiles"), _assets.bytes("background_map"), _map_palette(), Vector2i(30, 20))
		"paper":
			return Gen3Canvas.tilemap(_assets.bytes("edge_tiles"), _assets.bytes("edge_map"), _map_palette(), Vector2i(30, 20))
		"edge":
			return Gen3Canvas.tiles(_assets.bytes(name), Gen3Canvas.colors(_assets.bytes("edge_palette")), 4, 0, 32)
		"switch":
			return _switch_picture(name)
		"left", "right":
			return Gen3Canvas.tiles(_assets.bytes("switch_" + name.get_slice("_", 0)), Gen3Canvas.colors(_assets.bytes("switch_palette")), 4, number * 16, 16)
		"dungeon":
			return Gen3Canvas.tiles(_assets.bytes("dungeon_tiles"), Gen3Canvas.colors(_assets.bytes("misc_palette")), 1, number, 1)
		"fly":
			return Gen3Canvas.tiles(_assets.bytes("fly_tiles"), Gen3Canvas.colors(_assets.bytes("misc_palette")), 2, number * 4, 4)
	return _preview(number, int(name.get_slice("_", 2)))


func _switch_picture(name: String) -> Image:
	if name != "switch_button":
		var palette: PackedInt32Array = _map_palette()
		var alpha: int = int(name.get_slice("_", 2)) * 255 / 16
		for index: int in palette.size():
			palette[index] = palette[index] & 0xFFFFFF | alpha << 24
		return Gen3Canvas.tilemap(_assets.bytes("switch_tiles"), _assets.bytes("switch_map_" + name.get_slice("_", 1)), palette, Vector2i(30, 20))
	var out := Gen3Canvas.new(Gen3Canvas.CLEAR, Vector2i(24, 24))
	for row: int in 3:
		out.draw(Gen3Canvas.tiles(_assets.bytes("map_tiles"), _map_palette(), 3, 0xF0 + row * 16, 3, 3), Vector2i(0, row * 8))
	return out.image


func _map_palette() -> PackedInt32Array: # `TintMapEdgesPalette` darkens bank 2 but for its last colour.
	var bytes: PackedByteArray = _assets.bytes("map_palette").duplicate()
	for index: int in 15 if bytes.size() >= 0x60 else 0:
		var word: int = bytes.decode_u16((32 + index) * 2)
		var out: int = 0
		for channel: int in 3:
			out |= ((((word >> channel * 5 & 31) << 8) / 100 * 95) >> 8) << channel * 5
		bytes.encode_u16((32 + index) * 2, out)
	return Gen3Canvas.colors(bytes)


func _without_islands(map: PackedByteArray, number: int) -> PackedByteArray: # `BufferRegionMapBg` paves over Navel Rock and Birth Island until they are known.
	var hole: Rect2i = {2: Rect2i(13, 11, 3, 2), 3: Rect2i(21, 16, 3, 3)}.get(number, Rect2i())
	if not hole.has_area() or _events.flag_get(0x8B5 if number == 2 else 0x8C2):
		return map
	var out: PackedByteArray = map.duplicate()
	for y: int in hole.size.y:
		for x: int in hole.size.x:
			out.encode_u16(((hole.position.y + y) * 30 + hole.position.x + x) * 2, 3)
	return out


func _preview(section: int, tint: int) -> Image: # A dungeon's picture, its colours pulled [param tint] steps toward sepia.
	var shown: int = MONEAN if section == TANOBY else section
	if not _assets.has("preview_tiles_%d" % shown):
		shown = NO_PREVIEW
	var palette := PackedInt32Array()
	palette.resize(13 * 16)
	palette.append_array(Gen3Canvas.colors(_toned(_assets.bytes("preview_palette_%d" % shown), tint)))
	return Gen3Canvas.tilemap(_assets.bytes("preview_tiles_%d" % shown), _assets.bytes("preview_map_%d" % shown), palette, Vector2i(30, 20), {"stride": 32})


static func _toned(bytes: PackedByteArray, tint: int) -> PackedByteArray: # `TintPalette_CustomTone`.
	if tint == 0:
		return bytes
	var tone: Array[int] = [0x133 - 6 * tint, 0x100 - 5 * tint, 0xF0 - 5 * tint]
	var out: PackedByteArray = bytes.duplicate()
	for index: int in bytes.size() / 2:
		var word: int = bytes.decode_u16(index * 2)
		var gray: int = ((word & 31) * 76 + (word >> 5 & 31) * 151 + (word >> 10 & 31) * 29) >> 8
		var mixed: int = 0
		for channel: int in 3:
			mixed |= mini(tone[channel] * gray >> 8, 31) << channel * 5
		out.encode_u16(index * 2, mixed)
	return out
