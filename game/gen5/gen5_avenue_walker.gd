class_name Gen5AvenueWalker
extends RefCounted
## A customer of [Gen5Avenue] on the way from one end of the street to the other (`JoinAvenueWalker`): looks around now and then, and stops
## at the shops that sell what they want when the player is near enough to see it.

enum Act { STEP = 12, WAIT = 0x3F, NOTE = 190 } ## [Gen4ObjectAction]'s numbers; from the first on by way.

const NORTH_END: int = 9
const SOUTH_END: int = 77
const LENGTH: int = SOUTH_END - NORTH_END + 1
const CURIOSITY: int = 7 ## Looks around on the way, for those who do.
const GLANCE: int = 15 ## Frames.
const FRONT: int = 7 ## Squares along a shop.
const SEEN := Vector2i(-20, 7) ## Squares from the player on.

var who: Gen5Actor
var lane: int = 0
var turn: int = 0 ## Its place among those of the lane.
var hurries: bool = false ## The avenue's first customers.
var _left: int = 0
var _way: int = 0
var _pause: int = 0
var _next_look: int = 0
var _interval: int = 0
var _acts: Array[int] = [] ## Below 0 for frames to wait.
var _stops: Array[Vector2i] = [] ## Squares from the north, and the way to the shop.
var _last_stop := Vector2i.ZERO
var _dice: Gen3Random


func _init(body: Gen5Actor, dice: Gen3Random) -> void:
	who = body
	_dice = dice
	rest()


func stop_at(slot: int, way: int) -> void:
	_stops.append(Vector2i(slot + _dice.below(FRONT), way))


func resting() -> bool:
	return _left <= 0


func rest() -> void: ## Out of sight until the next turn.
	who.hidden = true
	who.solid = false
	_left = 0
	_acts.clear()
	who.put_on_grid(Vector3i.ZERO, who.facing)


func start(x: int, way: int, from: int = 0) -> void:
	var end: int = SOUTH_END if way == Gen4Object.Way.NORTH else NORTH_END
	var z: int = from if from in range(NORTH_END, SOUTH_END + 1) else end
	_way = way
	_left = absi((NORTH_END if way == Gen4Object.Way.NORTH else SOUTH_END) - z) + 1
	who.put_on_grid(Vector3i(x, 0, z), way)
	who.hidden = false
	who.solid = true
	var glances: int = _left * CURIOSITY / LENGTH if hurries else 0
	_interval = maxi(1, _left / glances + 2 - _dice.below(5)) if glances > 0 else LENGTH + 1
	_next_look = _left - _interval


func step(player_z: int, blocked: bool) -> void:
	if resting() or who.paused or who.held and not who.release():
		return
	if _pause > 0:
		_pause -= 1
	elif not _acts.is_empty():
		var act: int = _acts.pop_front()
		if act < 0:
			_pause = -act
		else:
			who.order(act)
	else:
		_go_on(player_z, blocked)


func _go_on(player_z: int, blocked: bool) -> void:
	if blocked:
		who.order(Act.WAIT)
	elif _stop_here(player_z):
		_acts = [_last_stop.y, Act.NOTE]
	elif _left == _next_look:
		var side: int = [Gen4Object.Way.EAST, Gen4Object.Way.WEST][_dice.below(2)]
		_next_look -= _interval
		_acts = [side, -GLANCE, Gen4Object.opposite(side), -GLANCE]
	elif _left == 1:
		rest()
	else:
		_left -= 1
		who.order(Act.STEP + _way)


func _stop_here(player_z: int) -> bool:
	var z: int = who.tile.z
	if z <= player_z + SEEN.x or z >= player_z + SEEN.y:
		return false
	for stop: Vector2i in _stops:
		if stop.x == z and stop != _last_stop:
			_last_stop = stop
			return true
	return false
