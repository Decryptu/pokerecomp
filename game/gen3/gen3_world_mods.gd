class_name Gen3WorldMods
extends RefCounted # [Gen2WorldActors] and [Gen2WorldEncounters] over a Generation 3 field: their clock, their pictures, and whoever is met among them.

const SE_SHINY: Dictionary = {&"ruby": 102, &"firered": 95, &"emerald": 102}

var world: Gen3WorldAPI
var actors := Gen2WorldActors.new()
var encounters := Gen2WorldEncounters.new()
var _map := PokeWorldAPI.NO_MAP
var _shining: Dictionary = {} # By entry, for how many frames.
var _between: bool = false # Two passes of the walkers' own, whose step takes twice a person's frames.


func _init(field: Gen3FieldScreen) -> void:
	var host: Gen2ModHost = Gen2ModHost.instance()
	world = Gen3WorldAPI.new(field)
	encounters.set_providers(host.visible_encounter_providers())
	encounters.set_repel_lead_source(world.lead_level)
	actors.set_actors(host.world_actors())
	actors.set_encounters(encounters)
	field.host.bystanders = _pressed
	if encounters.active():
		var random: Gen3Random = field.host.objects.events.random
		world.random_seed = random.next() << 16 | random.next()
		field.host.wilds_in_sight = _met


func frame() -> Array: # After the field's own; answers what is heard of it.
	if not actors.has_actors():
		return []
	world.follow()
	if world.map_id() != _map:
		_map = world.map_id()
		encounters.set_world(world)
		actors.set_world(world)
	_between = not _between
	world.pass_fraction = 0.5 if _between else 0.0
	var out: Array = []
	if not world.field.host.objects.events.controls_locked:
		encounters.advance_frame(not _between)
		out = _sparkles()
		if not _between:
			actors.advance_steps()
	actors.advance_frame()
	world.field.host.objects.sprites.actors = Gen3ActorSprites.rows(world, actors.sprites()) + _stars()
	return out


func _sparkles() -> Array:
	for id: StringName in _shining.keys():
		_shining[id] += 1
		if int(_shining[id]) > Gen3ShinyStars.FRAMES:
			_shining.erase(id)
	var out: Array = []
	for id: StringName in encounters.take_sparkles():
		_shining[id] = 0
		out.append({"kind": "sound", "id": SE_SHINY[world.field.host.input.engine]})
	return out


func _stars() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for entry: Dictionary in encounters.entries() if not _shining.is_empty() else []:
		if _shining.has(entry["id"]):
			out.append_array(Gen3ShinyStars.rows(world, Vector2(entry["cell"]) + Gen2WorldEncounters.step_offset(entry), int(_shining[entry["id"]])))
	return out


func _pressed(at: Vector2i, direction: int) -> bool:
	return actors.interact(at - Gen3WorldAPI.OFFSET, direction - 1)


func _met(at: Vector2i) -> Dictionary: # Who stands on backup cell [param at], as [method Gen3WildEncounter.check] answers it.
	var cell: Vector2i = at - Gen3WorldAPI.OFFSET
	var request: Dictionary = encounters.battle_request_at(cell)
	if request.is_empty():
		return {}
	var values: Dictionary = request["values"]
	return {"species": values["pokemon"], "level": values["level"], "personality": values["personality"], "ivs": values["ivs"], "visible_encounter": request["visible_encounter"],
		"area": String(world.field.host.wild.method_at(world.field.host.objects.camera.grid, at))}
