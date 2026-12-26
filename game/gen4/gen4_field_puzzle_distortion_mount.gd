class_name Gen4FieldPuzzleDistortionMount
extends RefCounted
## How the surfed Pokémon turns while it carries the player up or down the great waterfall: the numbers of
## `EventCmdCascadeUp` and `EventCmdCascadeDown` in `ov9_02249960.c`. [Gen4MapViewMountAbyss] draws it so.

## By [enum Ride]: its angles in degrees, where it is about the player, and how far south, in DS units; how much of each
## the first turn and the last one add; and how far south it is once it has turned.
const RIDES: Array[Dictionary] = [
	{
		"angles": Vector3(0, 90, 0), "orbit": 270.0, "south": -7.0, "falls": -7.0,
		"first": [Vector3(-90, 180, 0), 110.0, 0.0], "last": [Vector3(90, 0, 0), 70.0, -4.0],
	},
	{
		"angles": Vector3(180, 90, 0), "orbit": 90.0, "south": 6.0, "falls": 10.0,
		"first": [Vector3(-90, 180, 0), -70.0, 4.0], "last": [Vector3(-90, 0, 0), -110.0, -7.0],
	},
]
enum Ride { UP, DOWN }

var south: float = 0.0
var _field: Gen4Field
var _ride: Dictionary
var _angles := Vector3.ZERO
var _orbit: float = 0.0
var _turn: Array = []
var _steps: int = 1
var _left: int = 0


func _init(field: Gen4Field, ride: Ride) -> void:
	_field = field
	_ride = RIDES[ride]
	_angles = _ride.angles
	_orbit = _ride.orbit
	south = _ride.south


func turn(last: bool, steps: int) -> void:
	_turn = _ride.last if last else _ride.first
	_steps = steps
	_left = steps


func step(bob: float) -> void: ## [param bob] in DS units, away from the fall; it bobs by itself while it turns.
	if _left > 0:
		_left -= 1
		_angles += _turn[0] / _steps
		_orbit += _turn[1] / _steps
		south += _turn[2] / _steps
	_field.put({"kind": "mount", "angles": _angles, "orbit": _orbit, "south": south, "bob": bob})
	if _left == 0 and is_same(_turn, _ride.first):
		_turn = []
		south = _ride.falls


func leave() -> void:
	_field.put({"kind": "mount"})
