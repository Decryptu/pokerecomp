class_name NdsWorldMods
extends RefCounted
## [Gen2WorldActors] and [Gen2WorldEncounters] over the field of a DS game, as [Gen3WorldMods] is over Generation 3's:
## their clock, which counts sixtieths of a second, their cards on the map, and whoever is met among them.

const FULL_WHITE: int = 16
const PATIENCE: int = 90 ## Steps the map is looked over before anybody is let out on it.
const HOP: Array[int] = [0, 2, 4, 5, 6, 5, 4, 2] ## Pixels, for whoever is given an emote.
const RIGHT_PICTURES: int = 2 ## Of [Gen4IconTexture].

var world: NdsWorldAPI
var actors := Gen2WorldActors.new()
var encounters := Gen2WorldEncounters.new()
var _map: int = -1
var _looked: int = 0
var _bodies: Dictionary[String, Gen4MapViewPerson] = {}


func _init(over: NdsWorldAPI) -> void:
	var host: Gen2ModHost = Gen2ModHost.instance()
	world = over
	encounters.set_providers(host.visible_encounter_providers())
	encounters.set_repel_lead_source(world.lead_level)
	actors.set_actors(host.world_actors())
	actors.set_encounters(encounters)


func _still() -> bool: ## Everybody waits.
	return false


func _shine(_person: Gen4MapViewPerson) -> Dictionary: ## The row of its sound.
	return {}


func _show(_key: String, _row: Dictionary, _white: int) -> void:
	pass


func step() -> Array: ## After the field's own; answers what is heard of it.
	if not actors.has_actors():
		return []
	world.follow()
	if world.map() != _map:
		_map = world.map()
		_looked = 0
		_clear()
	if encounters.active() and world.survey() and _looked < PATIENCE:
		_looked += 1
		return []
	if _looked <= PATIENCE:
		_looked = PATIENCE + 1
		encounters.set_world(world)
		actors.set_world(world)
	for half: int in 2:
		world.pass_fraction = 0.5 * half
		if not _still():
			encounters.advance_frame(half == 0)
			if half == 0:
				actors.advance_steps()
		actors.advance_frame()
	_draw()
	var out: Array = []
	for id: StringName in encounters.take_sparkles():
		for key: String in _bodies:
			if key.ends_with("/" + id):
				out.append(_shine(_bodies[key]))
	return out


func close() -> void:
	_clear()


func _clear() -> void:
	for key: String in _bodies:
		_bodies[key].drop()
	_bodies.clear()


func _draw() -> void:
	var glows: Dictionary[StringName, float] = {}
	for entry: Dictionary in encounters.entries():
		if entry.has("glow"):
			glows[entry["id"]] = entry["glow"]["amount"]
	var shown: Dictionary[String, bool] = {}
	var rows: Array = actors.sprites()
	for index: int in rows.size():
		var row: Dictionary = rows[index]
		var key: String = "%d/%s" % [row["order"], row["id"] if not (row["id"] as StringName).is_empty() else str(index)]
		shown[key] = true
		_show(key, row, roundi(glows.get(row["id"], 0.0) * FULL_WHITE))
	for key: String in _bodies.keys():
		if not shown.has(key):
			_bodies[key].drop()
			_bodies.erase(key)


func _place(who: Gen4Object, row: Dictionary) -> void:
	var at: Vector2 = row["position_cells"]
	var near: int = world.height_of(Vector2i(at.round()))
	var x: int = int(at.x * Gen4FieldGround.TILE) + Gen4FieldGround.TILE / 2
	var z: int = int(at.y * Gen4FieldGround.TILE) + Gen4FieldGround.TILE / 2
	var y: int = world.ground().height(near, x, z)
	who.position = Vector3i(x, near if y == Gen4FieldGround.NO_HEIGHT else y, z)
	who.tile = Vector3i(x >> 16, who.position.y >> 15, z >> 16)
	who.facing = NdsWorldAPI.WAYS[int(row["facing"])]
	var hop: int = HOP[world.steps() % HOP.size()] if int(row["emote"]) != Gen2WorldActors.EMOTE_NONE else int(row["height_offset_pixels"])
	who.jump = Vector3i(0, hop * Gen4Object.UNIT, 0)
	who.no_shadow = world.is_water(Vector2i(who.tile.x, who.tile.z))


func pressed(at: Vector2i, way: int) -> bool: ## Whether an actor on that square answers `A`.
	return actors.interact(at, NdsWorldAPI.WAYS.find(way))
