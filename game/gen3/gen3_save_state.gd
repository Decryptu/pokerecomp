class_name Gen3SaveState
extends RefCounted # What a save holds: the event data, and the field as `SaveObjectEvents`, `SaveMapView` and `gSaveBlock1Ptr` keep it. JSON-safe both ways.

const WARPS: Array[StringName] = [&"location", &"last", &"dynamic", &"escape"]
const SECOND_BLOCK: Array[String] = ["play_time", "options", "dex_seen", "dex_caught", "dex_view", "frontier"]
const OBJECT_NUMBERS: Array[StringName] = [&"graphics_id", &"movement_type", &"trainer_type", &"local_id", &"map_number", &"map_group", &"current_elevation",
	&"previous_elevation", &"trainer_range"]
const OBJECT_SWITCHES: Array[StringName] = [&"facing_locked", &"invisible", &"disable_jump_landing_effect", &"fixed_priority", &"hide_reflection"]
const OBJECT_CELLS: Array[StringName] = [&"initial", &"current", &"movement_range"]


static func capture(field: Gen3FieldScreen) -> Dictionary:
	var host: Gen3ScriptHost = field.host
	var objects: Gen3ObjectEvents = host.objects
	var camera: Gen3FieldCamera = objects.camera
	camera.save_view()
	var view: Array = Array(camera.view)
	camera.view.clear()
	var warps: Dictionary = {}
	for key: StringName in WARPS:
		warps[String(key)] = (host.warps.get(key) as Dictionary).duplicate()
	var people: Array = []
	for slot: int in objects.objects.size():
		if objects.objects[slot].active and slot != host.avatar.object_id:
			people.append(_object_row(objects.objects[slot]))
	return {"events": objects.events.to_row(), "field": {
		"map": [camera.group, camera.number], "at": [camera.pos.x, camera.pos.y], "layout": int(camera.header.get("layout_id", 0)), "view": view,
		"flags": host.avatar.initial_flags(), "player": _object_row(host.avatar.object()), "people": people,
		"templates": objects.templates.duplicate(true), "warps": warps}}


static func restore(data: GameData, row: Dictionary) -> Gen3FieldScreen: # Null for a row this cartridge has no map for.
	var events := Gen3EventData.new(data.id)
	events.from_row(data, row.get("events", {}))
	if not events.continue_warp.is_empty():
		var target: Dictionary = events.continue_warp
		events.continue_warp = {}
		return Gen3NewGame.enter(data, events, target)
	var saved: Dictionary = Gen3Mon.integers(row.get("field", {}))
	if not saved.has("map") or not saved.has("at") or not saved.has("player"):
		return null
	var camera: Gen3FieldCamera = Gen3FieldCamera.open(data, saved["map"][0], saved["map"][1], Vector2i(saved["at"][0], saved["at"][1]))
	if camera == null:
		return null
	_restore_grid(camera, saved)
	var screen := Gen3FieldScreen.new()
	var objects: Gen3ObjectEvents = screen.set_up(camera, events, events.weather)
	objects.templates = saved.get("templates", [])
	var player: Dictionary = saved["player"]
	var avatar := Gen3PlayerAvatar.open(objects, Vector2i(player["current"][0], player["current"][1]), int(player["facing"]), events.gender)
	if avatar == null:
		return null
	avatar.transition(int(saved.get("flags", Gen3PlayerAvatar.Flag.ON_FOOT)))
	avatar.object().current_elevation = player["current_elevation"]
	avatar.object().previous_elevation = player["previous_elevation"]
	avatar.track_camera()
	for person: Dictionary in saved.get("people", []):
		_restore_object(objects, person)
	screen.control(avatar)
	for key: StringName in WARPS:
		screen.host.warps.set(key, saved.get("warps", {}).get(String(key), {}))
	screen.windows.set_flash_level(events.flash_level)
	screen.continue_saved()
	return screen


static func with_progress(row: Dictionary, events: Gen3EventData) -> Dictionary: # [param row] with what `gSaveBlock2` holds now.
	var out: Dictionary = row.duplicate(true)
	var now: Dictionary = events.to_row()
	for key: String in SECOND_BLOCK:
		out["events"][key] = now[key]
	return out


static func store_in(slot: Gen2SaveData, row: Dictionary) -> void: # The save slot's own heading beside [param row], for the launcher's list.
	var events: Dictionary = row["events"]
	slot.gen3 = row
	slot.player_name = events["player_name"]
	slot.player_id = int(events["trainer_id"]) & 0xFFFF
	slot.gender = int(events["gender"])
	slot.game_time = PokeGameTime.parse(events["play_time"])


static func validate(row: Dictionary, data: GameData) -> Dictionary: # Whether [method restore] can be trusted with [param row].
	var events: Variant = row.get("events")
	var field: Variant = row.get("field")
	if not events is Dictionary or not field is Dictionary:
		return {"ok": false, "message": "the save holds no Generation 3 game"}
	var party: Variant = (events as Dictionary).get("party", [])
	if not party is Array or (party as Array).size() > Gen3ScriptServices.PARTY_SIZE:
		return {"ok": false, "message": "the party cannot contain more than six Pokémon"}
	for mon: Variant in party:
		if not mon is Dictionary or data.species(int((mon as Dictionary).get("species", 0))).is_empty():
			return {"ok": false, "message": "the party holds a Pokémon this cartridge does not have"}
	var map: Variant = (field as Dictionary).get("map", [])
	if not map is Array or (map as Array).size() != 2 or data.world_map_header(int(map[0]), int(map[1])).is_empty():
		return {"ok": false, "message": "the save stands on a map this cartridge does not have"}
	return {"ok": true, "message": ""}


static func _restore_grid(camera: Gen3FieldCamera, saved: Dictionary) -> void: # `InitMapFromSavedGame`'s LoadSavedMapView: the view as the player left it, on a fresh map.
	var layout: int = int(saved.get("layout", 0))
	if layout != 0 and layout != int(camera.header.get("layout_id", 0)):
		camera.grid = Gen3MapGrid.open(camera.data, camera.group, camera.number, camera.grid, layout)
		camera.header["layout_id"] = layout
	var view: Array = saved.get("view", [])
	if view.size() != Gen3FieldCamera.VIEW_WIDTH * Gen3FieldCamera.VIEW_HEIGHT:
		return
	for index: int in view.size():
		var at: int = camera.grid.width * (camera.pos.y + index / Gen3FieldCamera.VIEW_WIDTH) + camera.pos.x + index % Gen3FieldCamera.VIEW_WIDTH
		if at >= 0 and at < camera.grid.blocks.size():
			camera.grid.blocks[at] = view[index]


static func _object_row(object: Gen3ObjectEvents.ObjectEvent) -> Dictionary:
	var row: Dictionary = {"facing": object.facing, "direction": object.movement_direction}
	for key: StringName in OBJECT_NUMBERS + OBJECT_SWITCHES:
		row[String(key)] = object.get(key)
	for key: StringName in OBJECT_CELLS:
		row[String(key)] = [object.get(key).x, object.get(key).y]
	return row


static func _restore_object(objects: Gen3ObjectEvents, row: Dictionary) -> void: # `SpawnObjectEventsOnReturnToField`.
	var template: Dictionary = Gen3ObjectEvents.EMPTY_TEMPLATE.duplicate()
	template.merge({"local_id": row["local_id"], "graphics_id": row["graphics_id"], "movement_type": row["movement_type"], "x": row["initial"][0] - Gen3MapGrid.MAP_OFFSET,
		"y": row["initial"][1] - Gen3MapGrid.MAP_OFFSET, "trainer_type": row["trainer_type"]}, true)
	var slot: int = objects.spawn(template, row["map_number"], row["map_group"])
	if slot < 0:
		return
	var object: Gen3ObjectEvents.ObjectEvent = objects.objects[slot]
	for key: StringName in OBJECT_NUMBERS + OBJECT_SWITCHES:
		object.set(key, row[String(key)])
	object.movement_range = Vector2i(row["movement_range"][0], row["movement_range"][1])
	Gen3ObjectEvents.move_to_map_coords(object, Vector2i(row["current"][0], row["current"][1]))
	object.facing = row["facing"]
	object.movement_direction = row["direction"]
	if not object.inanimate:
		object.anim.start(Gen3ObjectEvents.DIRECTION_ANIM_OFFSETS[object.facing])
