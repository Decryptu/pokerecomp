class_name Gen3View
extends RefCounted # A mod's renderers under a Generation 3 slot's own picture: the world's while the field shows, the battle's while a battle does. The slot's picture then leaves their place clear, and without them it is the hardware's.

const GROUND_BANKS := Vector2i(Gen3BattleScene.TERRAIN_BANK * 32, (Gen3BattleScene.TERRAIN_BANK + 3) * 32) # A battle's place in palette RAM, in bytes.
const EVERYWHERE := Rect2(-4096.0, -4096.0, 8192.0, 8192.0)
const FIELD_BANKS := Vector2i(0, Gen3WorldArt.BG_COLORS * 2)

var _display: Gen3Display
var _game: Gen3Game
var _host: Gen2ModHost
var _world: Node = null
var _battle: Node = null
var _list: Gen3WorldDrawList
var _sky := TextureRect.new() # The weather, over the whole of the window.
var _dark := Control.new() # What the slot's picture blacks out, past its edges.
var _open := Rect2() # What it does not, in pixels of its own.
var _art: Gen3WorldArt = null
var _map := PokeWorldAPI.NO_MAP
var _fight: Gen3BattleScreen = null
var _box := Rect2i()


func _init(display: Gen3Display, game: Gen3Game) -> void:
	_display = display
	_game = game
	_game.seen = _glance
	_list = Gen3WorldDrawList.new(game.field)
	_host = Gen2ModHost.instance()
	_host.view_changed.connect(_build)
	_sky.show_behind_parent = true
	_sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sky.stretch_mode = TextureRect.STRETCH_TILE
	_sky.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sky.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	var over := CanvasItemMaterial.new()
	over.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	_sky.material = over
	_display.add_child(_sky)
	_dark.show_behind_parent = true
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dark.draw.connect(_draw_dark)
	_display.add_child(_dark)
	_display.resized.connect(_fit)
	_build()


func close() -> void:
	_game.seen = Callable()
	if _host.view_changed.is_connected(_build):
		_host.view_changed.disconnect(_build)
	if _display.resized.is_connected(_fit):
		_display.resized.disconnect(_fit)
	for node: Node in [_world, _battle, _sky, _dark]:
		Gen2Screen.drop(node)
	_world = null
	_battle = null


func _build(_view: StringName = &"") -> void:
	for node: Node in [_world, _battle]:
		Gen2Screen.drop(node)
	_world = _host.create_world_renderer() if _host.selected_world_renderer() != Gen2ModHost.BUILT_IN_RENDERER else null
	_battle = _host.create_battle_renderer() if _host.selected_battle_renderer() != Gen2ModHost.BUILT_IN_RENDERER else null
	_art = null
	_fight = null
	for node: Node in [_world, _battle]:
		if node is CanvasItem:
			(node as CanvasItem).show_behind_parent = true
			(node as CanvasItem).hide()
			_display.add_child(node)
			_display.move_child(node, 0)
	Gen2ModHost.renderer_set_draw_list(_world, _list)
	Gen2ModHost.renderer_call(_world, "set_time_of_day", [Gen2WorldPalette.TIME_DAY])
	_fit()


func _fit() -> void:
	var drawn := Rect2i(Gen3Display.fit(_display.size))
	for node: Node in [_world, _battle]:
		Gen2ModHost.renderer_call(node, Gen2ModHost.RENDERER_RESIZE_METHOD, [Vector2i(_display.size)])
		Gen2ModHost.renderer_set_screen_rect(node, drawn)
	var scale: float = maxf(drawn.size.x / float(Gen3Canvas.SIZE.x), 0.01)
	_sky.scale = Vector2.ONE * scale
	_sky.position = Vector2(drawn.position) - (Vector2(drawn.position) / (Vector2(Gen3Canvas.SIZE) * scale)).ceil() * Vector2(Gen3Canvas.SIZE) * scale
	_sky.size = (_display.size - _sky.position) / scale


func handles(event: InputEvent) -> bool: # What no button of the game's took.
	if _shows(_battle):
		return Gen2ModHost.renderer_handles_battle_input(_battle, event)
	return _shows(_world) and Gen2ModHost.renderer_handles_input(_world, event)


static func _shows(node: Node) -> bool:
	return node is CanvasItem and (node as CanvasItem).visible


func picture() -> Image: # The slot's, for this frame.
	var page: Gen3Screen = _game.page()
	if page is Gen3TakeoverPage:
		(page as Gen3TakeoverPage).mount(_display)
	var fighting: bool = _battle != null and page is Gen3BattleScreen and not (page as Gen3BattleScreen).covered() and (page as Gen3BattleScreen).scene.on_own_ground()
	var walking: bool = _world != null and page == null
	_show(_battle, fighting)
	_show(_world, walking)
	_sky.visible = walking
	if fighting:
		return _follow_battle(page)
	_darken(Rect2(Vector2.ZERO, Gen3Canvas.SIZE) if walking and _game.field.windows.dark() else EVERYWHERE, _game.field.windows.darkness())
	return _follow_field() if walking else _game.picture()


func _darken(open: Rect2, color: Color = Color.BLACK) -> void:
	_dark.visible = open != EVERYWHERE
	_dark.modulate = color
	if open != _open:
		_open = open
		_dark.queue_redraw()


func _draw_dark() -> void:
	var drawn: Rect2 = Gen3Display.fit(_dark.size)
	var whole := Rect2(Vector2.ZERO, _dark.size)
	var open: Rect2 = whole.intersection(Rect2(drawn.position + _open.position * drawn.size / Vector2(Gen3Canvas.SIZE), _open.size * drawn.size / Vector2(Gen3Canvas.SIZE)))
	for edge: Rect2 in [Rect2(0.0, 0.0, whole.size.x, open.position.y), Rect2(0.0, open.end.y, whole.size.x, whole.size.y - open.end.y),
			Rect2(0.0, 0.0, open.position.x, whole.size.y), Rect2(open.end.x, 0.0, whole.size.x - open.end.x, whole.size.y)]:
		_dark.draw_rect(edge, Color.WHITE)


static func _show(node: Node, shown: bool) -> void:
	if node is CanvasItem and (node as CanvasItem).visible != shown:
		(node as CanvasItem).visible = shown


func _follow_field() -> Image:
	var world: Gen3WorldAPI = _game.mods.on_map.world
	world.follow()
	if world.art() != _art or world.map_id() != _map:
		_art = world.art()
		_map = world.map_id()
		_world.call("set_world", world, _art)
	_world.call("refresh_animation")
	_tell_tone(_world, _game.field.vram.palette, FIELD_BANKS)
	_tell_box(_world, _game.field.message.box())
	_world.call("refresh")
	var weather: Image = _game.field.weather_picture()
	_sky.texture = Gen2PicImage.refreshed_texture(_sky.texture as ImageTexture, weather) if weather != null else null
	return _game.overlay_picture()


func _follow_battle(battle: Gen3BattleScreen) -> Image:
	if battle != _fight:
		_fight = battle
		_battle.call("set_battle_data", _game.data)
		Gen2ModHost.renderer_call(_battle, Gen2ModHost.RENDERER_WORLD_CONTEXT_METHOD, [_game.mods.on_map.world])
		_battle.call("set_view", battle.scene)
	_tell_tone(_battle, battle.scene.stage.palette, GROUND_BANKS)
	_battle.call("refresh")
	var rows: Vector2i = battle.scene.open_rows()
	var top: float = EVERYWHERE.position.y if rows.x <= 0 else float(rows.x)
	var foot: float = EVERYWHERE.end.y if rows.y >= Gen3Canvas.SIZE.y else float(rows.y)
	_darken(Rect2(EVERYWHERE.position.x, top, EVERYWHERE.size.x, maxf(foot - top, 0.0)))
	return battle.overlay_picture()


func _tell_tone(node: Node, palette: Gen3Palette, bytes: Vector2i) -> void:
	Gen2ModHost.renderer_call(node, Gen2ModHost.RENDERER_TONE_METHOD, Gen3WorldArt.tone(palette.loaded().slice(bytes.x, bytes.y), palette.faded.slice(bytes.x, bytes.y)))


func _tell_box(node: Node, box: Rect2i) -> void:
	if box != _box:
		_box = box
		Gen2ModHost.renderer_set_text_box_rect(node, box)


func _glance() -> Image:
	if not _shows(_world):
		return null
	var shown: Image = _display.get_viewport().get_texture().get_image()
	var drawn: Rect2 = _display.get_global_transform_with_canvas() * Gen3Display.fit(_display.size)
	var area := Rect2i(drawn).intersection(Rect2i(Vector2i.ZERO, shown.get_size())) if shown != null else Rect2i()
	if not area.has_area():
		return null
	var out: Image = shown.get_region(area)
	out.convert(Image.FORMAT_RGBA8)
	out.resize(Gen3Canvas.SIZE.x, Gen3Canvas.SIZE.y, Image.INTERPOLATE_NEAREST)
	return out
