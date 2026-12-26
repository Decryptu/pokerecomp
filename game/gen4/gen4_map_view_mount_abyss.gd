class_name Gen4MapViewMountAbyss
extends Gen4MapViewMount

## The surfed Pokémon in the Distortion World, where it may swim upside down and climb a waterfall
## (`dist_world_surf_mount_renderer.c`).

const AROUND: float = 20.0 ## From the player's middle, in DS units.
const MIDDLE := Vector3(0.0, 8.0, 0.0)
const BELOW: float = 270.0 ## Degrees about the player.
const ABOVE: float = 90.0
const UPRIGHT := Vector3(0.25, 6.0, -5.0)
const HANGING := Vector3(0.0, 0.0, 6.0)
const CEILING: float = 180.0 ## What a player is tilted by there.
const WAITS_UNDER: float = 40.0 ## Such a one, until they have leapt onto it.

var ride: Dictionary = {} ## A row of [method Gen4FieldPuzzleDistortionMount.step] while it is on the waterfall.


func _init(view: Gen4MapView, person: Gen4MapViewPerson, swims: bool, square: Vector2i, at: Vector3) -> void:
	super(view, person, swims, square, at + Vector3(0.0, WAITS_UNDER if is_equal_approx(person.who.tilt, CEILING) else 0.0, 0.0))
	_turn(_angles())


func _angles() -> Vector3: ## `sFixedRotAngles`
	var way: float = rad_to_deg(TURNS[_person.who.facing])
	return Vector3(CEILING, -way, 0.0) if is_equal_approx(_person.who.tilt, CEILING) else Vector3(0.0, way, 0.0)


func _turn(angles: Vector3) -> void: ## `MTX_Rot33Angles`
	_sprite.basis = Basis(Vector3.UP, deg_to_rad(angles.y)) * Basis(Vector3.RIGHT, deg_to_rad(angles.x))


func _sit() -> void:
	var hangs: bool = is_equal_approx(_person.who.tilt, CEILING)
	var orbit: float = ABOVE if hangs else BELOW
	var at: Vector3 = HANGING if hangs else UPRIGHT
	var bob := Vector3(0.0, _height, 0.0)
	if not ride.is_empty():
		orbit = ride.orbit
		at = Vector3(0.0, 0.0, ride.south)
		bob = Vector3(ride.bob, 0.0, 0.0) if ride.bob != 0.0 else bob
	_turn(_angles() if ride.is_empty() else ride.angles as Vector3)
	_person.seat = bob
	_sprite.position = _person.stand() + MIDDLE + at + bob + Vector3(cos(deg_to_rad(orbit)), sin(deg_to_rad(orbit)), 0.0) * AROUND
