class_name Gen3FieldScreen
extends RefCounted # `overworld.c`'s field frame around [Gen3ScriptHost]: it answers the requests it can and returns those only a screen above it can: battles, the START menu, sounds.

const SIZE := Vector2i(240, 160)
const SOUND_WAITS: Dictionary = {"waitse": &"effect", "waitfanfare": &"fanfare", "waitmoncry": &"cry", "fadeoutbgm": &"music"}
const FADES: Array[String] = ["fadescreen", "fadescreenspeed", "fadescreenswapbuffers"]
const MAP_SCRIPT_ON_LOAD: int = 1
const MAP_SCRIPT_ON_TRANSITION: int = 3
const MAP_SCRIPT_ON_RESUME: int = 5
const MAP_SCRIPT_ON_RETURN: int = 7
const FLOOR_PALETTE: int = 6
const DOOR_COMMANDS: Array[String] = ["opendoor", "closedoor", "setdooropen", "setdoorclosed"]

var data: GameData
var host: Gen3ScriptHost
var vram: Gen3FieldVram
var weather: Gen3FieldWeather
var doors: Gen3FieldDoor
var warp: Gen3FieldWarp
var message: Gen3FieldMessage
var menu: Gen3FieldMenu
var start_menu: Gen3FieldStartMenu
var windows: Gen3FieldWindows
var sound_playing := Callable() # Given a [constant SOUND_WAITS] value, whether that is still heard; silent without one.
var scene := Callable() # What the field plays by itself, given each frame's requests until it answers true.
var _keys_held: bool = false
var _keys_pressed: bool = false
var _pressed: Array[int] = []
var _waiting: Callable = Callable()
var _kept_colors := PackedByteArray()
var _requests: Array = []


static func open(game: GameData, group: int, number: int, at: Vector2i, direction: int = 1, gender: int = 0,
		flags: int = Gen3PlayerAvatar.Flag.ON_FOOT, forced_weather: int = -1, saved: Gen3EventData = null) -> Gen3FieldScreen: # Standing on layout cell [param at]; null where the player cannot stand.
	var camera: Gen3FieldCamera = Gen3FieldCamera.open(game, group, number, at)
	if camera == null:
		return null
	var screen := Gen3FieldScreen.new()
	var objects: Gen3ObjectEvents = screen.set_up(camera, saved if saved != null else Gen3EventData.new(game.id), forced_weather)
	var avatar := Gen3PlayerAvatar.open(objects, at + Vector2i.ONE * Gen3MapGrid.MAP_OFFSET, direction, gender)
	if avatar == null:
		return null
	avatar.transition(flags)
	avatar.track_camera()
	objects.spawn_in_view()
	screen.control(avatar)
	return screen


func set_up(camera: Gen3FieldCamera, events: Gen3EventData, forced_weather: int = -1) -> Gen3ObjectEvents: # The map's graphics, weather and people, before the player stands among them.
	data = camera.data
	vram = Gen3FieldVram.load(camera.grid.primary, camera.grid.secondary)
	var objects := Gen3ObjectEvents.new(camera, events, vram.palette)
	weather = Gen3FieldWeather.new(data, vram.palette, events)
	objects.sprites.weather = weather
	weather.sprites.camera = camera
	if forced_weather < 0:
		weather.set_saved_from_header(camera.header)
	else:
		weather.set_saved(forced_weather)
	weather.start()
	weather.resume_paused()
	return objects


func control(avatar: Gen3PlayerAvatar) -> void: # The scripts, windows and menus around [param avatar], then FieldCB_FadeTryShowMapPopup's FadeInFromBlack.
	var camera: Gen3FieldCamera = avatar.objects.camera
	var events: Gen3EventData = avatar.objects.events
	host = Gen3ScriptHost.new(avatar)
	host.field_tasks = _run_tasks
	warp = Gen3FieldWarp.new(self)
	message = Gen3FieldMessage.new(data.world_text_box(), host.input.engine, vram.palette)
	menu = Gen3FieldMenu.new(message, host.input.engine)
	start_menu = Gen3FieldStartMenu.new(message, host.input.engine, data.world_start_menu(), host.services.placeholders)
	windows = Gen3FieldWindows.new(data, host.input.engine, vram.palette, events)
	doors = Gen3FieldDoor.new(camera, vram, host.input, events)
	fade_in()


func fade_in() -> void: # FadeInFromBlack.
	vram.palette.reset_fade()
	vram.palette.faded.fill(0)
	weather.fade_screen(Gen3FieldWeather.Fade.FROM_BLACK, 0)


func fade_out(then: Callable) -> void: # Runs [param then] once the picture is black, which a script may already have seen to.
	if vram.palette.fade_active or vram.palette.faded.count(0) < vram.palette.faded.size():
		weather.fade_screen(Gen3FieldWeather.Fade.TO_BLACK, 0)
	scene = _once_faded.bind(then)


func come_back(then: Callable = Callable()) -> void: # The script and the buttons go on once the field is lit.
	_return()
	host.suspended = true
	scene = _once_faded.bind(then)


func _return() -> void: # `CB2_ReturnToField` from a screen that covered the field: its colours, no window left open, and the map's own scripts.
	vram.palette.reload()
	_close_windows()
	_requests.append_array(_answer(host.run_map_script(MAP_SCRIPT_ON_RESUME)))
	_requests.append_array(_answer(host.run_map_script(MAP_SCRIPT_ON_RETURN)))
	fade_in()


func continue_saved() -> void: # `InitMapFromSavedGame`: the saved view covers what was near the player, ON_LOAD opens the rest of the map's doors.
	var camera: Gen3FieldCamera = host.objects.camera
	Gen3SecretBase.furnish(camera, host.objects.events, false)
	Gen3SecretBase.open_entrance(camera, host.objects.events)
	host.battle_specials.tower.lay(camera.grid)
	light_up()
	_requests.append_array(_answer(host.run_map_script(MAP_SCRIPT_ON_LOAD)))
	Gen3Television.new(data, host.objects.events).light_screens(camera)
	come_back()


func _once_faded(_requests_out: Array, then: Callable) -> bool: # `WaitForWeatherFadeIn`: rain, snow and shade light the map without a palette fade.
	if vram.palette.fade_active or not weather.is_not_fading_in():
		return false
	host.suspended = false
	if then.is_valid():
		then.call()
	return true


func is_dark() -> bool: # Faded out, with nothing on its way to light it again.
	var weather: Gen3FieldWeather = host.objects.sprites.weather
	return weather != null and weather.state == Gen3FieldWeather.PalState.SCREEN_FADING_OUT and not vram.palette.fade_active


func enter(target: Dictionary) -> void: # WarpIntoMap and CB2_LoadMap with nothing seen of the map left behind; the caller lights the new one.
	host.set_destination(target)
	load_warp()


func frame(held: Array[int] = [], pressed: Array[int] = []) -> Array: # One frame: `CB1_Overworld`, then `OverworldBasic` and VBlank's palette transfer. What the field could not answer returns.
	var avatar: Gen3PlayerAvatar = host.avatar
	var previous: Vector2i = avatar.object().pixel_position
	_keys_held = PokeButton.A in held or PokeButton.B in held
	_keys_pressed = PokeButton.A in pressed or PokeButton.B in pressed
	_pressed = pressed
	var out: Array = _answer(host.step(held, pressed))
	out.append_array(_requests)
	_requests.clear()
	var camera: Gen3FieldCamera = host.objects.camera
	if host.avatar == avatar and camera.update(avatar.object().pixel_position - previous) != Vector2i.ZERO:
		host.objects.follow_camera()
	if camera.crossed:
		_cross_connection()
	weather.sprites.animate(camera.sprite_coord_offset())
	vram.palette.update_fade()
	vram.step()
	vram.palette.transfer()
	return out


func picture() -> Image:
	var objects: Gen3ObjectEvents = host.objects
	var origin: Vector2i = objects.camera.screen_origin()
	var overlay: Dictionary = objects.field_move_mon.screen()
	if overlay.is_empty():
		overlay = message.overlay()
	var dark: bool = windows.dark()
	vram.scenery = host.scene_specials.scenery()
	var image: Image = vram.draw_screen(objects.camera.grid, origin, SIZE, objects.sprites.oam(objects, origin), weather.bldalpha,
		{} if dark else overlay)
	if dark:
		windows.shade(image)
		if overlay.has("bg0_map"):
			vram.draw_text(image, overlay)
	windows.follow(menu)
	windows.draw(image)
	host.scene_specials.draw(image)
	if warp.preview != null:
		warp.preview.draw(image)
	return image


func overlay_picture() -> Image: # What lies over the field without the field: its text, windows and the sprites placed on the screen, clear around them, for a view that draws the map itself.
	var objects: Gen3ObjectEvents = host.objects
	var image: Image = Gen3FieldVram.sprites_picture(objects.sprites.loose_oam(), SIZE, vram.palette)
	var overlay: Dictionary = objects.field_move_mon.screen()
	if overlay.is_empty():
		overlay = message.overlay()
	windows.shade(image)
	if overlay.has("bg0_map"):
		vram.draw_text(image, overlay)
	windows.follow(menu)
	windows.draw(image)
	host.scene_specials.draw(image)
	if warp.preview != null:
		warp.preview.draw(image)
	return image


func weather_picture() -> Image: # The weather's own sprites, null in fair weather.
	var oam: Array = []
	for entry: Dictionary in weather.sprites.oam_entries(weather.contrast_slot, weather.picture_slot).values():
		if not entry["invisible"]:
			oam.append(entry["part"])
	return null if oam.is_empty() else Gen3FieldVram.sprites_picture(oam, SIZE, vram.palette, weather.bldalpha)


func return_to_start_menu(faded: bool = true) -> void: # CB2_ReturnToFieldWithOpenMenu from a `start_menu_action`'s screen; a declined save never left the field.
	_open_start_menu()
	if faded:
		_return()


func _open_start_menu() -> void:
	start_menu.open(host.objects.events, _beside_menu(), Gen3Mods.start_rows(data, host.objects.events))


func _beside_menu() -> Dictionary: # `ShowSafariBallsWindow` and its kin.
	var input: Gen3FieldInput = host.input
	if not host.objects.events.flag_get(int(input.flags["safari"])):
		return host.battle_specials.tower.floor_note()
	var spacer: String = "  " if input.engine == &"ruby" else "<UNK_SPACER>"
	var padded := func(number: int, digits: int) -> String: return spacer.repeat(digits - str(number).length()) + str(number)
	var values: Dictionary = {"STR_VAR_1": padded.call(input.safari_balls, 2)}
	if input.engine == &"firered":
		values = {"STR_VAR_1": padded.call(input.safari_steps, 3), "STR_VAR_2": str(Gen3FieldInput.SAFARI_STEPS[input.engine]), "STR_VAR_3": values["STR_VAR_1"]}
	return {"text": Gen3Text.expand_placeholders(Gen3FieldAssets.texts(data, "safari_window")[0], values)}


func use_escape_rope() -> bool:
	var requests: Array[Dictionary] = host.use_escape_rope()
	if requests.is_empty():
		return false
	_answer(requests)
	return true


func stands_free() -> bool: # Whether the player could press START: no script, scene, window or warp has the field.
	return not host.objects.events.controls_locked and not host.suspended and not host.warp_pending and not scene.is_valid() and not start_menu.active \
		and not menu.active and not vram.palette.fade_active and host.avatar.tile_state != Gen3PlayerAvatar.Tile.TRANSITION


func pressed_any(buttons: Array[int]) -> bool: # This frame's new buttons, for a [member scene].
	return buttons.any(func(button: int) -> bool: return button in _pressed)


func request(row: Dictionary) -> void: # A task's request for the next [method frame]'s return.
	_requests.append(row)


func load_warp() -> void: # `WarpIntoMap` and `CB2_LoadMap`'s steps: everything the map load resets, around the host's own.
	var palette: Gen3Palette = vram.palette
	palette.reset_fade()
	palette.reload()
	weather.task = Gen3FieldWeather.Task.NONE
	_waiting = Callable()
	_close_windows()
	var loaded: Array[Dictionary] = host.complete_warp()
	var camera: Gen3FieldCamera = host.objects.camera
	vram = Gen3FieldVram.load(camera.grid.primary, camera.grid.secondary, palette)
	doors = Gen3FieldDoor.new(camera, vram, host.input, host.objects.events)
	weather.sprites.camera = camera
	light_up()
	_requests.append_array(_answer(loaded))


func light_up() -> void: # `InitCurrentFlashLevelScanlineEffect`, and the colours the Battle Pyramid gives each of its floors.
	var facility: Gen3Facility = host.battle_specials.tower
	windows.set_flash_level(host.objects.events.flash_level)
	if facility.light() > 0:
		windows.set_radius(facility.light())
	vram.palette.load(facility.floor_colors(), FLOOR_PALETTE * 16)


func _close_windows() -> void: # `InitOverworldBgs`.
	message.hide()
	windows.clear()


func _run_tasks(requests: Array) -> Array:
	var out: Array = _answer(requests)
	if not _waiting.is_null() and _waiting.call():
		_waiting = Callable()
		host.finish_wait()
	warp.step(out)
	_step_scene(out)
	if message.step(_keys_held, _keys_pressed, out):
		host.finish_message()
	var choice: int = menu.step(_pressed, out)
	if choice != Gen3FieldMenu.NOTHING:
		host.choose(choice)
	_step_start_menu(out)
	doors.step()
	if windows.step():
		host.resume()
	weather.run_tasks()
	return out


func _step_scene(out: Array) -> void: # A scene may leave another in its place.
	var running: Callable = scene
	if running.is_valid() and running.call(out) and scene == running:
		scene = Callable()


func _step_start_menu(out: Array) -> void:
	var action: String = start_menu.step(_pressed, out, vram.palette.fade_active)
	match action:
		"": pass
		Gen3FieldStartMenu.FADE: weather.fade_screen(Gen3FieldWeather.Fade.TO_BLACK, 0)
		Gen3FieldStartMenu.CLOSE: host.unfreeze_field()
		_:
			if action == Gen3FieldStartMenu.RETIRE:
				host.unfreeze_field()
			out.append({"kind": "start_menu_action", "action": action})


func _cross_connection() -> void: # New tilesets and the door cells, which are BG tilemap writes the crossing's redraw replaces.
	var camera: Gen3FieldCamera = host.objects.camera
	vram.door_cells.clear()
	var palette: Gen3Palette = vram.palette
	vram = Gen3FieldVram.load(camera.grid.primary, camera.grid.secondary, palette)
	doors = Gen3FieldDoor.new(camera, vram, host.input, host.objects.events)
	light_up()
	_requests.append_array(_answer(host.take_crossing()))


func _answer(requests: Array) -> Array:
	var out: Array = []
	for row: Dictionary in requests:
		if not _answered(row):
			out.append(row)
	return out


func hears(channel: StringName) -> bool: # Whether [param channel] is still sounding.
	return sound_playing.is_valid() and sound_playing.call(channel)


func _answered(row: Dictionary) -> bool:
	var kind: String = row["kind"]
	if kind == "warp":
		_requests.append({"kind": "leave_map", "destination": row["destination"]})
		warp.begin(row, _requests)
	elif kind in SOUND_WAITS:
		var channel: StringName = SOUND_WAITS[kind]
		_waiting = _silent.bind(channel)
		return kind != "fadeoutbgm"
	elif kind in FADES:
		_fade(row)
	elif kind in DOOR_COMMANDS:
		_door(kind, row["operands"])
	elif kind == "message":
		message.show(Gen3Text.encode(row["text"]), row["mode"], int(row["color"]), host.signpost)
		if not message.printing:
			host.finish_message()
	elif kind == "close_message":
		message.hide()
		windows.hide_text()
	elif kind in ["erasebox", "closebraillemessage"]:
		windows.hide_text()
	elif kind == "animateflash":
		windows.animate_flash(int(row["operands"][0]))
	elif windows.command(row):
		_after_window(kind)
	elif kind == "menu":
		menu.open(row)
	elif kind == "start_menu":
		host.freeze_for_menu()
		_open_start_menu()
	elif kind == "waitdooranim":
		_waiting = _doors_still
	elif kind == "waitfieldeffect":
		var effect: int = int(row["operands"][0])
		_waiting = _effect_over.bind(effect)
	else:
		return kind == "redraw_map"
	return true


func _after_window(kind: String) -> void:
	if kind == "hidemonpic":
		host.finish_wait()
	elif kind == "braillemessage" and host.input.engine == &"firered":
		message.open_box()


func _fade(row: Dictionary) -> void: # ScrCmd_fadescreen and its two kin hold on IsPaletteNotActive.
	var operands: Array = row["operands"]
	if row["kind"] == "fadescreenswapbuffers": # `gPaletteDecompressionBuffer` keeps the colours the weather writes over.
		if int(operands[0]) in [Gen3FieldWeather.Fade.FROM_BLACK, Gen3FieldWeather.Fade.FROM_WHITE]:
			vram.palette.unfaded = _kept_colors.duplicate()
		else:
			_kept_colors = vram.palette.unfaded.duplicate()
	weather.fade_screen(int(operands[0]), int(operands[1]) if operands.size() > 1 else 0)
	_waiting = _fade_over


func _silent(channel: StringName) -> bool:
	return not hears(channel)


func _doors_still() -> bool:
	return not doors.running


func _effect_over(effect: int) -> bool:
	return not host.objects.field_effect_active(effect)


func _fade_over() -> bool:
	return not vram.palette.fade_active


func _door(kind: String, operands: Array) -> void:
	var cell: Vector2i = Vector2i(int(operands[0]), int(operands[1])) + Vector2i.ONE * Gen3MapGrid.MAP_OFFSET
	match kind:
		"opendoor":
			_requests.append({"kind": "sound", "name": doors.sound(cell)})
			doors.open(cell)
		"closedoor": doors.close(cell)
		"setdooropen": doors.set_opened(cell)
		"setdoorclosed": doors.set_closed(cell)
