class_name Gen3SceneSpecials
extends Gen3Specials # The specials that only put on a show: field_screen_effect.c's orbs, mirage_tower.c, Faraway Island's Mew, FireRed's teleporter, League lights, fossils and discharged VS Seeker. Several may run at once.

const ROWS: Dictionary = {
	"VsSeekerFreezeObjectsAfterChargeComplete": [&"_stop_everyone"],
	"DoOrbEffect": [&"_glow"], "FadeOutOrbEffect": [&"_dim_glow"], "StartDroughtWeatherBlend": [&"_flash"],
	"AnimateTeleporterHousing": [&"_light_teleporter"], "AnimateTeleporterCable": [&"_send_ball"], "DoPokemonLeagueLightingEffect": [&"_light_league"],
	"OpenMuseumFossilPic": [&"_show_fossil"], "CloseMuseumFossilPic": [&"_hide_fossil"],
	"DoMirageTowerCeilingCrumble": [&"_crumble"], "StartMirageTowerShake": [&"_shake_tower"], "StartPlayerDescendMirageTower": [&"_descend"],
	"StartMirageTowerDisintegration": [&"_dissolve_tower"], "StartMirageTowerFossilFallAndSink": [&"_drop_fossil"],
	"SetMewAboveGrass": [&"_raise_mew"], "DestroyMewEmergingGrassSprite": [&"_drop_grass"],
}
const SCREEN := Vector2i(240, 160)
const GLOW_CENTERS: Array[Vector2i] = [Vector2i(104, 80), Vector2i(136, 80), Vector2i(120, 80), Vector2i(120, 80)]
const GLOW_COLORS: Array[int] = [0x1F, 0x7C00] # The red orb's and the blue one's.
const GLOW_RADIUS: int = 160
const GLOW_SPREAD: int = 163 # Two frames to set it up, a pixel a frame, one to clear the lines and one to see that.
const GLOW_BLEND := Vector2i(12, 7)
const GLOW_SHAKE := Vector2i(0, 4)
const FLASH_RISE: int = 6 # Three sixteenths of white a frame, then one less every ten.
const FLASH_FRAMES: int = FLASH_RISE + 16 * 10 + 2
const TELEPORTER_LIGHTS: Array = [[0x2B5, 0x2B7], [0x2B6, 0x2B8], [0x28A, 0x296]] # `METATILE_SeaCottage_Teleporter_*`: the light and the door, by turns, then at rest.
const TELEPORTER_TURNS: int = 13
const CABLE: Array[int] = [0x285, 0x2B4]
const CABLE_BALL: Array[int] = [0x2B9, 0x2BA]
const CABLE_CELLS: int = 4
const CHAMPION := Vector2i(1, 79)
const LEAGUE_COLORS: int = 7 * 16
const LEAGUE_PALETTE: int = 32
const LEAGUE_FLAGS: Dictionary = {"lit": 2, "over": 3, "last": 4, "still": 5} # `FLAG_TEMP_2` and the three after it.
const FOSSILS: Dictionary = {141: "kabutops_fossil", 142: "aerodactyl_fossil"} # The two species the museum shows.
const CRUMBS: Array[Vector3i] = [Vector3i(0, 10, 65), Vector3i(17, 3, 50), Vector3i(-12, 0, 75), Vector3i(10, 15, 90),
	Vector3i(7, 8, 65), Vector3i(-18, 5, 75), Vector3i(22, -10, 55), Vector3i(-24, -4, 65)] # `sCeilingCrumblePositions`: from where, down to what line.
const CRUMBLE_SHAKES: int = 16
const CRUMBLE_DELAY: int = 3
const CRUMBLE_PAN := Vector2i(1, 2)
const TOWER := Vector2i(48, 96)
const TOWER_AT := Vector2i(96, -24)
const TOWER_CELLS := Rect2i(18, 53, 3, 6)
const TOWER_SAND: Array[int] = [0x251, 0x251, 0x251, 0x251, 0x259, 0x121] # What is left of it, a row each.
const TOWER_COLORS: int = 6 * 16
const PULSE_COLOR: int = 27 | 25 << 5 | 16 << 10
const PULSE_FRAMES: int = 6
const PULSE_MOST: int = 11
const ROUTE_111 := Vector2i(0, 26)
const FLAG_TOWER_VISIBLE: int = 0x14E
const FALLING_PLAYER: int = 45
const FALL_SPEED: int = 4
const FOSSIL_SIZE: int = 16
const FOSSIL_X: int = 128
const FOSSIL_GROUND: int = 96
const FOSSIL_COLORS: int = Gen3Palette.OBJ_OFFSET + 3 * 16
const PLAYER_COLORS: int = Gen3Palette.OBJ_OFFSET
const MEW: int = 1 # `LOCALID_FARAWAY_ISLAND_MEW`.
const LONG_GRASS: int = 17 # `FLDEFF_LONG_GRASS`.
const FOUND: int = 0xFFFF

var _tasks: Dictionary = {} # A task's own values by the method that steps it.
var _tower: Image # In VRAM as BG0 while it falls apart.
var _pulse: int = 0
var _grass: Dictionary = {} # `sGrassSpriteId`.


func rows() -> Dictionary:
	return ROWS


func step() -> Array[Dictionary]:
	requests = []
	for method: StringName in _tasks.keys():
		if call(method, _tasks[method]):
			_tasks.erase(method)
	if engine == &"emerald" and _map() == ROUTE_111 and events.flag_get(FLAG_TOWER_VISIBLE) and not _palette().fade_active:
		_step_pulse()
	return requests


func _begin(method: StringName, task: Dictionary, held: bool = true) -> void:
	_tasks[method] = task.merged({"clock": 0})
	waits = held


func _resume() -> bool:
	requests.append({"kind": "script_enable"})
	return true


func _palette() -> Gen3Palette:
	return avatar.objects.sprites.palette


func _map() -> Vector2i:
	return Vector2i(avatar.objects.camera.group, avatar.objects.camera.number)


func _put(cell: Vector2i, metatile: int) -> void: # On the backup map's own cells.
	avatar.objects.camera.grid.set_metatile_id(cell.x, cell.y, metatile | Gen3MapGrid.COLLISION_MASK)


func _step_pulse() -> void: # `gMirageTowerPulseBlendSettings`.
	_pulse += 1
	if _pulse % PULSE_FRAMES == 0:
		_palette().blend(TOWER_COLORS + 1, 15, PULSE_MOST - absi(_pulse / PULSE_FRAMES % (PULSE_MOST * 2) - PULSE_MOST), PULSE_COLOR)


func _stop_everyone() -> void: # Each object ends its step, and the player theirs.
	_begin(&"_step_stopping", {"player": false})


func _step_stopping(task: Dictionary) -> bool:
	if not task["player"] and avatar.tile_state != Gen3PlayerAvatar.Tile.TRANSITION:
		avatar.freeze_for_script()
		task["player"] = true
	for object: Gen3ObjectEvents.ObjectEvent in avatar.objects.objects:
		if object.active and object.local_id <= avatar.objects.templates.size():
			if object.single_movement_active:
				return false
			Gen3ObjectEvents.freeze(object)
	if not task["player"]:
		return false
	avatar.stop_for_script()
	return _resume()


func _raise_mew() -> void: # Out of the grass that hid it, or still there after the battle.
	var mew: Gen3ObjectEvents.ObjectEvent = avatar.objects.by_identity(MEW, _map().y, _map().x)
	if mew == null:
		return
	var stayed: bool = events.var_get(Gen3ScriptHost.VAR_0X8004) == 1
	mew.invisible = false
	mew.fixed_priority = true
	mew.subsprite_mode = Gen3ObjectSprites.Subsprites.IGNORE_PRIORITY
	if stayed or events.var_get(Gen3ScriptHost.VAR_FACING) != Gen3MapGrid.Connection.NORTH:
		mew.subpriority = 1
	if stayed:
		return
	events.var_set(Gen3ObjectEvents.VAR_FARAWAY_ISLAND_STEP_COUNTER, FOUND)
	_grass = avatar.objects.start_sprite(LONG_GRASS, avatar.objects.camera.sprite_position(mew.current) + Vector2i(8, 8), 2, mew.subpriority - 1, requests)
	_grass["lasts"] = 1 << 30


func _drop_grass() -> void:
	avatar.objects.destroy_effect_sprite(_grass)


func _glow() -> void:
	var kind: int = clampi(events.var_get(Gen3ScriptServices.VAR_RESULT), 0, 3)
	_begin(&"_step_glow", {"radius": 1, "at": GLOW_CENTERS[kind], "color": GLOW_COLORS[kind & 1], "blend": GLOW_BLEND, "fading": false})


func _dim_glow() -> void: # The script waits for the light the last special left.
	if not _tasks.has(&"_step_glow"):
		return
	_tasks[&"_step_glow"].merge({"fading": true, "clock": 0}, true)
	avatar.objects.camera.pan = Vector2i.ZERO
	waits = true


func _step_glow(task: Dictionary) -> bool:
	task["clock"] += 1
	if task["fading"]:
		return _fade_glow(task)
	if task["clock"] < GLOW_SPREAD:
		task["radius"] = maxi(task["clock"] / 2 * 2 - 1, 1)
	elif task["clock"] == GLOW_SPREAD:
		_resume()
	elif task["clock"] % 4 == 0:
		avatar.objects.camera.pan = GLOW_SHAKE if task["clock"] % 8 == 0 else -GLOW_SHAKE
	return false


func _fade_glow(task: Dictionary) -> bool: # `UpdateOrbEffectBlend`: the light's share down and the field's up, by turns.
	if task["clock"] % 8 != 0:
		return false
	var blend: Vector2i = task["blend"]
	task["blend"] = Vector2i(maxi(blend.x - 1, 0), blend.y) if task["clock"] % 16 == 8 else Vector2i(blend.x, mini(blend.y + 1, 16))
	return task["blend"] == Vector2i(0, 16) and _resume()


func _flash() -> void: # The sun Groudon brings, over Route 128.
	_begin(&"_step_flash", {})


func _step_flash(task: Dictionary) -> bool:
	task["clock"] += 1
	return task["clock"] == FLASH_FRAMES and _resume()


func _light_teleporter() -> void:
	var right: bool = events.var_get(Gen3ScriptHost.VAR_0X8004) == 0
	_begin(&"_step_teleporter", {"at": avatar.object().current + Vector2i(6 if right else -1, -5)}, false)


func _step_teleporter(task: Dictionary) -> bool:
	var turn: int = task["clock"] / 16
	var over: bool = turn == TELEPORTER_TURNS
	if task["clock"] % 16 == 0:
		var tiles: Array = TELEPORTER_LIGHTS[2 if over else turn & 1]
		_put(task["at"], tiles[0])
		_put(task["at"] + Vector2i(0, 2), tiles[1])
	task["clock"] += 1
	return over


func _send_ball() -> void:
	_begin(&"_step_ball", {"at": avatar.object().current + Vector2i(4, -5)}, false)


func _step_ball(task: Dictionary) -> bool: # Down the cable, a cell every four frames.
	var cell: int = task["clock"] / 4
	if task["clock"] % 4 == 0:
		if cell > 0:
			_put_pair(task["at"] - Vector2i(cell - 1, 0), CABLE)
		if cell < CABLE_CELLS:
			_put_pair(task["at"] - Vector2i(cell, 0), CABLE_BALL)
	task["clock"] += 1
	return cell == CABLE_CELLS


func _put_pair(cell: Vector2i, tiles: Array[int]) -> void:
	_put(cell, tiles[0])
	_put(cell + Vector2i(0, 1), tiles[1])


func _light_league() -> void:
	var name: String = "champion_lights" if _map() == CHAMPION else "league_lights"
	var over: bool = events.flag_get(LEAGUE_FLAGS["over"])
	_begin(&"_dim_league" if over else &"_step_league", {"name": name, "row": 0, "left": 20 if _map() == CHAMPION else 40}, false)
	if not over:
		_paint_league(name, 0)


func _step_league(task: Dictionary) -> bool:
	if _palette().fade_active or not events.flag_get(LEAGUE_FLAGS["lit"]) or events.flag_get(LEAGUE_FLAGS["still"]):
		return false
	task["left"] -= 1
	if task["left"] > 0:
		return false
	var champion: bool = _map() == CHAMPION
	task["row"] = (task["row"] + 1) % (8 if champion else 11)
	task["left"] = (20 if champion else 40) if task["row"] == 0 else (8 if champion else 12)
	_paint_league(task["name"], task["row"])
	return false


func _dim_league(task: Dictionary) -> bool:
	if not events.flag_get(LEAGUE_FLAGS["last"]):
		return false
	_paint_league(task["name"], 8 if _map() == CHAMPION else 11)
	return true


func _paint_league(name: String, row: int) -> void:
	_palette().load(data.gen3_assets(&"field").bytes(name).slice(row * LEAGUE_PALETTE, (row + 1) * LEAGUE_PALETTE), LEAGUE_COLORS)


func _show_fossil() -> int:
	var name: String = FOSSILS.get(events.var_get(Gen3ScriptHost.VAR_0X8004), "")
	if name.is_empty():
		return 0
	var assets: Gen3Assets = data.gen3_assets(&"field")
	requests.append({"kind": "picture", "at": Vector2i(events.var_get(Gen3ScriptHost.VAR_0X8005), events.var_get(0x8006)),
		"image": Gen3Canvas.tiles(assets.bytes(name), Gen3Canvas.colors(assets.bytes(name + "_palette")), 8)})
	return 1


func _hide_fossil() -> int:
	requests.append({"kind": "picture", "at": Vector2i.ZERO, "image": null})
	return 1


func _crumble() -> void:
	_begin(&"_step_crumble", {})
	sound("m_strength")


func _step_crumble(task: Dictionary) -> bool: # The camera's sixteen jolts, while the crumbs fall a pixel a frame.
	task["clock"] += 1
	var shakes: int = task["clock"] / CRUMBLE_DELAY
	if shakes < CRUMBLE_SHAKES:
		avatar.objects.camera.pan = CRUMBLE_PAN * (0 if shakes == 0 else -1 if shakes % 2 == 1 else 1)
		return false
	avatar.objects.camera.pan = Vector2i.ZERO
	return not CRUMBS.any(func(crumb: Vector3i) -> bool: return crumb.y - 3 + task["clock"] <= crumb.z) and _resume()


func _shake_tower() -> void: # `InitMirageTowerShake`: the tower leaves the map for a layer of its own.
	var assets: Gen3Assets = data.gen3_assets(&"field")
	var colors := PackedInt32Array()
	for index: int in 16:
		colors.append(0 if index == 0 else Gen3FieldVram.rgba(_palette().unfaded_color(TOWER_COLORS + index)))
	_tower = Gen3Canvas.tiles(assets.bytes("mirage_tower"), colors, TOWER.x / 8, 1)
	for y: int in TOWER_CELLS.size.y:
		for x: int in TOWER_CELLS.size.x:
			var cell: Vector2i = TOWER_CELLS.position + Vector2i(x, y) + Vector2i.ONE * Gen3MapGrid.MAP_OFFSET
			avatar.objects.camera.grid.set_metatile_id(cell.x, cell.y, TOWER_SAND[y])
	requests.append({"kind": "redraw_map"})
	_begin(&"_step_tower", {"rows": [], "gone": 0, "sunk": 0, "falling": false})
	requests.append({"kind": "script_enable"})


func _dissolve_tower() -> void:
	if _tasks.has(&"_step_tower"):
		_tasks[&"_step_tower"]["falling"] = true
		waits = true


func _step_tower(task: Dictionary) -> bool: # `DoMirageTowerDisintegration`: from its foot up, a pixel of every started row a frame.
	task["clock"] += 1
	if not task["falling"]:
		return false
	var rows_begun: Array = task["rows"]
	if task["clock"] % 2 == 0 and rows_begun.size() < TOWER.y:
		rows_begun.append(_shuffled(TOWER.x))
	for index: int in range(task["gone"], rows_begun.size()):
		_tower.set_pixel(rows_begun[index].pop_back(), TOWER.y - 1 - index, Color.TRANSPARENT)
		if rows_begun[index].is_empty():
			task["gone"] += 1
			task["sunk"] += index % 2
	if task["gone"] < TOWER.y:
		return false
	_tower = null
	return _resume()


func _shuffled(count: int) -> Array:
	var out: Array = range(count)
	for _swap: int in count:
		var first: int = events.random.next() % count
		var second: int = events.random.next() % count
		var kept: int = out[first]
		out[first] = out[second]
		out[second] = kept
	return out


func _descend() -> void:
	_begin(&"_step_descent", {})


func _step_descent(_task: Dictionary) -> bool:
	var falling: Gen3ObjectEvents.ObjectEvent = avatar.objects.by_identity(FALLING_PLAYER, avatar.objects.camera.number, avatar.objects.camera.group)
	if falling == null:
		return _resume()
	falling.jump_y += FALL_SPEED
	return falling.pixel_position.y + falling.jump_y >= avatar.object().pixel_position.y + avatar.object().jump_y and _resume()


func _drop_fossil() -> void:
	var colors := PackedInt32Array()
	for index: int in 16:
		colors.append(0 if index == 0 else Gen3FieldVram.rgba(_palette().faded_color(FOSSIL_COLORS + index)))
	_begin(&"_step_fossil", {"y": -FOSSIL_SIZE, "left": _shuffled(FOSSIL_SIZE * FOSSIL_SIZE),
		"image": Gen3Canvas.tiles(data.gen3_assets(&"field").bytes("mirage_fossil"), colors, 2)})


func _step_fossil(task: Dictionary) -> bool:
	if task["y"] < FOSSIL_GROUND:
		task["y"] += 1
		return false
	for _pixel: int in 2:
		var at: int = task["left"].pop_back()
		(task["image"] as Image).set_pixel(at % FOSSIL_SIZE, at / FOSSIL_SIZE, Color.TRANSPARENT)
	return task["left"].is_empty() and _resume()


func scenery() -> Array: # The picture that stands for BG0 under the people, and where; none for a script's usual one.
	if _tower == null:
		return []
	var task: Dictionary = _tasks[&"_step_tower"]
	return [_tower, TOWER_AT + Vector2i(2 if task["clock"] / 3 % 2 == 0 else -2, task["sunk"])]


func draw(image: Image) -> void: # What lies over the finished field.
	if _tasks.has(&"_step_crumble"):
		_draw_crumbs(image, _tasks[&"_step_crumble"]["clock"])
	if _tasks.has(&"_step_fossil"):
		var fossil: Image = _tasks[&"_step_fossil"]["image"]
		image.blit_rect_mask(fossil, fossil, Rect2i(Vector2i.ZERO, fossil.get_size()), Vector2i(FOSSIL_X, _tasks[&"_step_fossil"]["y"]))
	if _tasks.has(&"_step_glow"):
		_draw_glow(image, _tasks[&"_step_glow"])
	if _tasks.has(&"_step_flash"):
		var clock: int = _tasks[&"_step_flash"]["clock"]
		var white: int = mini(clock * 3, 16) if clock <= FLASH_RISE else maxi(16 - (clock - FLASH_RISE) / 10, 0)
		Gen3Light.mix(image, Gen3Canvas.solid(SCREEN, 0xFFFFFFFF), Vector2i.ZERO, white, 16 - white)


func _draw_crumbs(image: Image, fallen: int) -> void:
	var colors := PackedInt32Array()
	for index: int in 16:
		colors.append(0 if index == 0 else Gen3FieldVram.rgba(_palette().faded_color(PLAYER_COLORS + index)))
	var large: Image = Gen3Canvas.tiles(data.gen3_assets(&"field").bytes("mirage_crumbles"), colors, 2)
	for crumb: Vector3i in CRUMBS:
		var y: int = crumb.y + fallen
		if y <= crumb.z:
			image.blit_rect_mask(large, large, Rect2i(0, 0, 16, 16), Vector2i(crumb.x + SCREEN.x / 2 - 8, y - 8))
		if y - 3 <= crumb.z:
			image.blit_rect_mask(large, large, Rect2i(0, 0, 8, 8), Vector2i(crumb.x + SCREEN.x / 2 - 9, y - 7))


func _draw_glow(image: Image, task: Dictionary) -> void:
	var at: Vector2i = task["at"]
	var disc: Image = Image.create_empty(SCREEN.x, SCREEN.y, false, Image.FORMAT_RGBA8)
	var spans: PackedInt32Array = Gen3FieldWindows.circle(mini(task["radius"], GLOW_RADIUS), at.y)
	for y: int in SCREEN.y:
		if spans[y] >= 0:
			disc.fill_rect(Rect2i(at.x - spans[y], y, spans[y] * 2, 1), PokePalette.from_packed(task["color"]))
	Gen3Light.mix(image, disc, Vector2i.ZERO, task["blend"].x, task["blend"].y)
