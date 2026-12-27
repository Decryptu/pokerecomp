class_name Gen5Actors
extends Gen4Objects
## Everybody in the zone, and what scripts make them do.

const FOLLOWER: int = 0xF2

var events := Gen5Events.new()
var zone: int = -1
var _moves: Array[Gen4ScriptMovement] = []


func _actions_of(family: StringName) -> Gen4ObjectAction:
	return Gen5ActorAction.new(ground, notes, family)


func enter_zone(number: int, there: Gen5Events) -> void: ## Lets go of the last zone's people and brings in those whose flag is off.
	zone = number
	events = there
	_moves.clear()
	for who: Gen4Object in list.duplicate():
		if who != player and not who.persistent:
			list.erase(who)
	for row: Dictionary in events.people:
		if find(row.id) == null and not _state.flag(row.flag):
			_add_row(row)


func _add_row(row: Dictionary) -> Gen5Actor:
	var out: Gen5Actor = Gen5Actor.from_row(row, zone)
	out.gfx = graphics(out.gfx)
	adopt(out)
	return out


func add_from_zone(uid: int) -> Gen5Actor: ## `SpawnZoneNPCByUID`: null when its flag keeps it away.
	var row: Dictionary = events.person(uid)
	if row.is_empty() or _state.flag(row.flag):
		return null
	var out: Gen5Actor = _add_row(row)
	out.paused = true
	return out


func spawn(x: int, z: int, way: int, uid: int, model: int, move_code: int) -> Gen5Actor: ## `CreateNewActorByParam`
	var out := Gen5Actor.new()
	out.id = uid
	out.map = zone
	out.gfx = graphics(model)
	out.movement = move_code
	out.first_way = way
	out.first = Vector3i(x, 0, z)
	out.put_on_grid(out.first, way)
	out.lost = true
	adopt(out)
	out.paused = true
	return out


func remove(who: Gen4Object, for_good: bool = false) -> void:
	super(who, for_good)
	for index: int in range(_moves.size() - 1, -1, -1):
		if _moves[index].who == who:
			_moves.remove_at(index)


func follower() -> Gen4Object: ## Whoever walks behind the player.
	for who: Gen4Object in list:
		if who.id == FOLLOWER or who.movement in FOLLOWS:
			return who
	return null


func run_moves(who: Gen4Object, bytes: PackedByteArray, from: int) -> void: ## A script's list of actions and how often.
	_moves.append(Gen4ScriptMovement.new(who, bytes, from))


func moves_done() -> bool:
	return _moves.is_empty()


func step_moves() -> void: ## Before [method step], as the lists tell their people what to do next.
	for index: int in range(_moves.size() - 1, -1, -1):
		if _moves[index].ended:
			_moves[index].who.release()
			_moves.remove_at(index)
	for one: Gen4ScriptMovement in _moves:
		one.step()


func _step(who: Gen4Object) -> void:
	var glide: Gen5ActorGlide = (who as Gen5Actor).glide
	if glide == null:
		super(who)
		return
	glide.step()
	if glide.landed:
		_effect(who, "dust", {})
		notes.append({"kind": "sound", "id": Gen5ActorGlide.SOUND_LAND})
	if glide.over:
		(who as Gen5Actor).glide = null
