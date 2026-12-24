class_name Gen3MapPopup
extends RefCounted # map_name_popup.c: the window that slides in with a map's name, stays, and slides out.

enum State { GONE, PRINTING, ENTERING, RESTING, LEAVING }

const ENGINES: Dictionary = { # How far up it hides and rests, and the frames before it is first drawn.
	&"ruby": {"hidden": 32, "rest": 0, "delay": 0},
	&"firered": {"hidden": 32, "rest": 8, "delay": 1},
	&"emerald": {"hidden": 40, "rest": 0, "delay": 31},
}
const SPEED: int = 2
const REST_FRAMES: int = 121
const HIDE_FLAG: int = 0x4000 # `FLAG_HIDE_MAP_NAME_POPUP`.
const FRONTIER: int = 58 # `MAPSEC_BATTLE_FRONTIER`.
const ROOFTOP: int = 127
const STORE_GROUP: int = 10 # Celadon's department store is this group's first maps.
const STORE_MAPS: int = 7
const THEME_BYTES: int = 960
const THEME_LIMITS := Vector2i(88, 197) # Kanto's sections, which the theme table leaves out.
const UNDERWATER: int = 14 # `WEATHER_UNDERWATER_BUBBLES`.
const PALETTE: int = 3 # Of `gTextWindowPalettes`.
const THEME_CELLS := Vector2i(10, 3)

var state: State = State.GONE
var _data: GameData
var _events: Gen3EventData
var _engine: StringName
var _model: Gen3RegionMap
var _offset: int = 0
var _timer: int = 0
var _map: Array = []
var _text: String = ""
var _again: bool = false
var _picture: Image


func _init(data: GameData, events: Gen3EventData = null) -> void:
	_data = data
	_events = events
	_model = Gen3RegionMap.new(data)
	_engine = _model.engine


func crossed(from: Array, to: Array) -> void: # `LoadMapFromCameraTransition`, for a step over a map connection.
	var sections := Vector2i(_section(from), _section(to))
	if (_engine == &"emerald" and sections == Vector2i(FRONTIER, FRONTIER)) or (_engine == &"firered" and sections.x == sections.y):
		return
	show(to)


func arrived(map: Array, text: String = "") -> void: # `FieldCB_FadeTryShowMapPopup`, for a warp or a continued game; its map load had reset the tasks.
	hide()
	if bool(_data.world_map_header(int(map[0]), int(map[1])).get("show_map_name", false)):
		show(map, text)


func show(map: Array, text: String = "") -> void: # [param text] stands for the section's name: a secret base's owner, a floor of the Battle Pyramid.
	if _events != null and _events.flag_get(HIDE_FLAG):
		return
	_map = map
	_text = text
	if state != State.GONE:
		state = State.LEAVING
		_again = true
		return
	_offset = ENGINES[_engine]["hidden"]
	_print()


func hide() -> void: # At once, as a battle, a menu or a warp does it.
	state = State.GONE
	_again = false


func frame() -> void:
	match state:
		State.PRINTING:
			_timer -= 1
			if _timer <= 0:
				_picture = _render()
				state = State.ENTERING
		State.ENTERING:
			_offset -= SPEED
			if _offset <= int(ENGINES[_engine]["rest"]):
				state = State.RESTING
				_timer = REST_FRAMES
		State.RESTING:
			_timer -= 1
			if _timer <= 0:
				state = State.LEAVING
		State.LEAVING:
			_offset += SPEED
			if _offset >= int(ENGINES[_engine]["hidden"]):
				state = State.GONE
				if _again:
					_print()


func draw(image: Image) -> void:
	if state in [State.ENTERING, State.RESTING, State.LEAVING] and _picture != null:
		image.blend_rect(_picture, Rect2i(Vector2i.ZERO, _picture.get_size()), Vector2i(0, -_offset))


func _print() -> void:
	_again = false
	_timer = ENGINES[_engine]["delay"]
	state = State.PRINTING if _timer > 0 else State.ENTERING
	if state == State.ENTERING:
		_picture = _render()


func _section(map: Array) -> int:
	return int(_data.world_map_header(int(map[0]), int(map[1])).get("region_map_section", _model.none))


func _name() -> Variant: # Text, or the cartridge's own bytes.
	if _text != "":
		return _text
	if _engine == &"firered" and int(_map[0]) == STORE_GROUP and int(_map[1]) < STORE_MAPS:
		return "CELADON DEPT."
	return _model.title(_section(_map))


static func floor_text(number: int) -> String: # `MapNamePopupAppendFloorNum`.
	if number == 0:
		return ""
	return " ROOFTOP" if number == ROOFTOP else " %s%dF" % ["B" if number < 0 else "", absi(number)]


func _render() -> Image:
	match _engine:
		&"firered":
			return _render_firered()
		&"emerald":
			return _render_emerald()
	var box := Gen3MenuBox.new(_data, _engine)
	var canvas := Gen3Canvas.new(Gen3Canvas.CLEAR, Vector2i(112, 32))
	box.window(canvas, Rect2i(1, 1, 12, 2))
	box.font.draw_centered(canvas.image, Rect2i(8, 8, 96, 16), _name(), box.ink)
	return canvas.image


func _render_firered() -> Image: # The window's text starts at the screen's top; its upper border stays above it.
	var number: int = int(_data.world_map_header(int(_map[0]), int(_map[1])).get("floor_number", 0))
	var width: int = 14 if number == 0 else 22 if number == ROOFTOP else 19
	var palette: PackedByteArray = _data.gen3_assets(&"ui").bytes("text_palette").slice(PALETTE * 0x20, (PALETTE + 1) * 0x20)
	var colors: PackedInt32Array = Gen3Canvas.colors(palette, true)
	var canvas := Gen3Canvas.new(Gen3Canvas.CLEAR, Vector2i((width + 2) * 8, 32))
	canvas.frame(Gen3Canvas.tiles(_data.gen3_assets(&"menu").bytes("std_frame"), Gen3Canvas.colors(palette), 9), Rect2i(1, 1, width, 2), colors[1])
	var font := Gen3Font.new(_data.gen3_assets(&"ui"), _engine)
	var suffix: String = floor_text(number)
	var ink := PackedInt32Array([colors[2], colors[3]])
	var x: int = 8 + (width * 8 - font.width(_name()) - font.width(suffix)) / 2
	font.draw(canvas.image, Vector2i(font.draw(canvas.image, Vector2i(x, 10), _name(), ink), 10), suffix, ink)
	return canvas.image


func _render_emerald() -> Image: # `LoadMapNamePopUpWindowBg`.
	var assets: Gen3Assets = _data.gen3_assets(&"region_map")
	var theme: int = assets.bytes("popup_themes")[theme_row(_section(_map))]
	var palette: PackedByteArray = assets.bytes("popup_palettes").slice(theme * 32, theme * 32 + 32)
	if int(_data.world_map_header(int(_map[0]), int(_map[1])).get("weather", 0)) == UNDERWATER:
		palette = assets.bytes("popup_underwater")
	var colors: PackedInt32Array = Gen3Canvas.colors(palette, true)
	var canvas := Gen3Canvas.new(Gen3Canvas.CLEAR, Vector2i(THEME_CELLS.x + 2, THEME_CELLS.y + 2) * 8)
	canvas.draw(Gen3Canvas.tiles(assets.bytes("popup_tiles").slice(theme * THEME_BYTES, (theme + 1) * THEME_BYTES), colors, THEME_CELLS.x), Vector2i(8, 8))
	var edges: Image = Gen3Canvas.tiles(assets.bytes("popup_edges").slice(theme * THEME_BYTES, (theme + 1) * THEME_BYTES), Gen3Canvas.colors(palette), 1)
	var width: int = THEME_CELLS.x + 2
	for index: int in width * 2 + THEME_CELLS.y * 2:
		var side: int = index - width
		var cell := Vector2i(index, 0) if side < 0 else Vector2i(side % 2 * (width - 1), 1 + side / 2) if side < THEME_CELLS.y * 2 else Vector2i(side - THEME_CELLS.y * 2, THEME_CELLS.y + 1)
		canvas.draw(edges, cell * 8, Rect2i(0, index * 8, 8, 8))
	var font := Gen3Font.new(_data.gen3_assets(&"ui"), _engine)
	var x: int = 8 + maxi(font.centered(THEME_CELLS.x * 8, _name(), Gen3Font.NARROW), 0)
	font.draw(canvas.image, Vector2i(x, 11), _name(), PackedInt32Array([colors[2], colors[3]]), Gen3Font.NARROW)
	return canvas.image


static func theme_row(section: int) -> int:
	if section < THEME_LIMITS.x:
		return section
	return section - (THEME_LIMITS.y - THEME_LIMITS.x) if section >= THEME_LIMITS.y else 0
