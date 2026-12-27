class_name Gen4FieldPuzzleUnion
extends Gen4FieldPuzzle
## The Union Room (`union_room.c`, `unk_0205C22C.c`): the player's other saves stand where the leaders of other consoles would.

const MAPS: Dictionary[StringName, int] = {&"diamond": 466, &"platinum": 466, &"heartgold": 2}
const DOOR := Vector2i(8, 14)
const LAST_SEAT: int = 50
const COMES: int = 68 ## `MOVEMENT_ACTION_WARP_IN`
const GOES: int = 67
const WANDERS: int = 3 ## `MOVEMENT_TYPE_WANDER_AROUND`
const SEARCH: int = 45 ## Steps between two that are found.

var peers: Array[Gen4Peer] = []
var _seats: Array[Dictionary] = [] ## The rows of the map's own people, by peer.
var _wait: int = SEARCH


static func door(family: StringName) -> Dictionary:
	return Gen4FieldPlaces.place(MAPS[family], Gen4FieldPlaces.NO_WARP, DOOR.x, DOOR.y, Gen4Object.Way.NORTH)


func enter() -> void:
	peers = field.others()
	for who: Gen4Object in field.crowd.list.duplicate():
		if who != field.player.body and who.id > 0 and who.id <= LAST_SEAT:
			field.crowd.remove(who)
	for index: int in peers.size():
		_seats.append(field.events.object(index + 1).duplicate())


func peer_of(who: Gen4Object) -> Gen4Peer:
	return peers[who.id - 1] if who != null and who.id > 0 and who.id <= peers.size() else null


func leave_all() -> void: ## `sub_0205C2B0`: a talk is over, and everybody is looked for again.
	for who: Gen4Object in _there():
		who.release()
		field.crowd.set_movement(who, 0)
		who.order(GOES)
	_wait = SEARCH


func on_step() -> bool: ## `sub_020545EC`: the panel one came by.
	var back: Dictionary = field.places.recall("special")
	if field.player.body.under != Gen4FieldTiles.WARP_PANEL or back.is_empty():
		return false
	field.run_task(field.warps.step_through.bind(back))
	return true


func step() -> void:
	for who: Gen4Object in _there():
		if who.held and who.finished():
			if who.action == GOES:
				field.crowd.remove(who)
				continue
			who.release()
			field.crowd.set_movement(who, WANDERS)
	if not field.idle():
		return
	_wait -= 1
	if _wait <= 0:
		_wait = SEARCH
		_find_one()


func _there() -> Array[Gen4Object]:
	return field.crowd.list.filter(func(who: Gen4Object) -> bool: return who != field.player.body and who.id > 0 and who.id <= _seats.size())


func _find_one() -> void: ## `sub_0205C6E0`: nobody comes where the player stands.
	var there: Array = _there().map(func(who: Gen4Object) -> int: return who.id)
	for index: int in _seats.size():
		var seat: Dictionary = _seats[index]
		if index + 1 in there or field.player.body.tile.x == int(seat.x) and field.player.body.tile.z == int(seat.z):
			continue
		var row: Dictionary = seat.merged({"gfx": Gen4ScriptNames.chosen_look(peers[index].state), "range_x": 1, "range_z": 1, "facing": Gen4Object.Way.SOUTH}, true)
		field.crowd.add(row, field.map).order(COMES)
		field.sound(&"SEQ_SE_DP_TELE2")
		return
