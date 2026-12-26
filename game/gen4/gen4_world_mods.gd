class_name Gen4WorldMods
extends RefCounted
## [Gen2WorldActors] and [Gen2WorldEncounters] over a Generation 4 field, as [Gen3WorldMods] is over Generation 3's:
## their clock, which counts sixtieths of a second, their cards on the map, and whoever is met among them.

const SHINES: StringName = &"SEQ_SE_DP_KIRAKIRA"
const FULL_WHITE: int = 16
const PATIENCE: int = 90 ## Steps the map is looked over before anybody is let out on it.
const HOP: Array[int] = [0, 2, 4, 5, 6, 5, 4, 2] ## Pixels, for whoever is given an emote.
const RIGHT_PICTURES: int = 2 ## Of [Gen4IconTexture].

var world: Gen4WorldAPI
var actors := Gen2WorldActors.new()
var encounters := Gen2WorldEncounters.new()
var _view: Gen4MapView
var _effects: Gen4MapViewEffects
var _map: int = -1
var _looked: int = 0
var _bodies: Dictionary[String, Gen4MapViewPerson] = {}


func _init(page: Gen4FieldPage) -> void:
	var host: Gen2ModHost = Gen2ModHost.instance()
	_view = page.view
	_effects = page.effects
	world = Gen4WorldAPI.new(page.field)
	encounters.set_providers(host.visible_encounter_providers())
	encounters.set_repel_lead_source(world.lead_level)
	actors.set_actors(host.world_actors())
	actors.set_encounters(encounters)
	page.field.input.bystanders = _pressed
	if encounters.active():
		var random: Gen3Random = page.field.state.random
		world.random_seed = random.next() << 16 | random.next()
		page.field.encounters.in_sight = _met


func step() -> Array: ## After the field's own; answers what is heard of it.
	if not actors.has_actors():
		return []
	world.follow()
	if world.field.map != _map:
		_map = world.field.map
		_looked = 0
		_clear()
	if encounters.active() and world.survey() and _looked < PATIENCE:
		_looked += 1
		return []
	if _looked <= PATIENCE:
		_looked = PATIENCE + 1
		encounters.set_world(world)
		actors.set_world(world)
	var out: Array = []
	for half: int in 2:
		world.pass_fraction = 0.5 * half
		if not world.field.crowd.paused:
			encounters.advance_frame(half == 0)
			if half == 0:
				actors.advance_steps()
		actors.advance_frame()
	_draw()
	for id: StringName in encounters.take_sparkles():
		out.append({"kind": "sound", "id": SHINES})
		for key: String in _bodies:
			if key.ends_with("/" + id):
				_effects.shine(_bodies[key])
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


func _show(key: String, row: Dictionary, white: int) -> void:
	var number: int = (row["sprite"] as Gen2WorldSprite).icon_number
	var graphics: int = number & ~Gen4WorldAPI.SHINY
	var person: Gen4MapViewPerson = _bodies.get(key)
	var who: Gen4Object = person.who if person != null else Gen4Object.new()
	_place(who, row)
	who.gfx = graphics
	who.data[2] = int(number & Gen4WorldAPI.SHINY != 0)
	if person == null:
		person = Gen4MapViewPerson.new(_view, who, graphics)
		_bodies[key] = person
	person.step(graphics, false)
	person.sprite.shiny = who.data[2] != 0
	person.sprite.white = white
	if graphics >= Gen4MapViewSheet.ICONS:
		person.sprite.seek(int(row["frame"]) + (RIGHT_PICTURES if who.facing == Gen4Object.Way.EAST else 0))


func _place(who: Gen4Object, row: Dictionary) -> void:
	var at: Vector2 = row["position_cells"]
	var near: int = world.height_of(Vector2i(at.round()))
	var x: int = int(at.x * Gen4FieldGround.TILE) + Gen4FieldGround.TILE / 2
	var z: int = int(at.y * Gen4FieldGround.TILE) + Gen4FieldGround.TILE / 2
	var y: int = world.field.ground.height(near, x, z)
	who.position = Vector3i(x, near if y == Gen4FieldGround.NO_HEIGHT else y, z)
	who.tile = Vector3i(x >> 16, who.position.y >> 15, z >> 16)
	who.facing = Gen4WorldAPI.WAYS[int(row["facing"])]
	var hop: int = HOP[world.field.frame % HOP.size()] if int(row["emote"]) != Gen2WorldActors.EMOTE_NONE else int(row["height_offset_pixels"])
	who.jump = Vector3i(0, hop * Gen4Object.UNIT, 0)
	who.no_shadow = world.field.ground.tiles.surfable(world.field.ground.behaviour(who.tile.x, who.tile.z))


func _pressed(at: Vector2i, way: int) -> bool:
	return actors.interact(at, Gen4WorldAPI.WAYS.find(way))


func _met(at: Vector2i) -> Dictionary: ## Who stands on that square, `{mon, visible_encounter}`; empty for nobody.
	var request: Dictionary = encounters.battle_request_at(at)
	if request.is_empty():
		return {}
	var values: Dictionary = request["values"]
	var wild: Gen4FieldWild = world.field.encounters.wild
	wild.method = Gen4FieldWild.METHODS[maxi(world.field.encounters.kind_here(), Gen4FieldWild.Kind.GRASS)]
	return {"visible_encounter": request["visible_encounter"],
		"mon": wild.create(int(values["pokemon"]), int(values["level"]), {"personality": values["personality"], "ivs": values["ivs"],
			"form": world.form_of({"species": values["pokemon"], "personality": values["personality"]})})}
