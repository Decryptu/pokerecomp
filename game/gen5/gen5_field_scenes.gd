class_name Gen5FieldScenes
extends RefCounted
## The little scenes a script lets the map play: Surf, a waterfall, the healing machine. The page hears of each in a row `scene`; how long
## one takes and where it leaves the player is told here, so that a story goes on without any page.

const BALL_EVERY: int = 15 ## Frames of the healing machine (`event_pokemon_center.c`), the last its fanfare's.
const BALLS_REST: int = 10
const HEALED: int = 0x514
const LONG: Dictionary[StringName, int] = { ## Those that only show something.
	&"hall_of_fame": 180, &"pc_open": 12, &"pc_idle": 1, &"pc_close": 12, &"cut_in": 70, &"dive": 32, &"surface": 32,
}

var _field: Gen5Field
var _going: int = 0


func _init(field: Gen5Field) -> void:
	_field = field


func busy() -> bool:
	return _going > 0


func start(scene: StringName, how: Dictionary) -> void:
	_field.put({"kind": "scene", "scene": scene}.merged(how))
	_going += 1
	match scene:
		&"heal":
			await _heal(how.balls)
		&"surf":
			await _field.mount.get_on()
		&"waterfall":
			await _field.mount.take_fall()
		_:
			await _field.go_on(LONG.get(scene, 0))
	_going -= 1


func _heal(balls: int) -> void:
	await _field.go_on(BALL_EVERY * maxi(balls - 1, 0) + 1 + BALLS_REST)
	_field.put({"kind": "fanfare", "id": HEALED})
	await _field.go_on(1)
	while _field.sounds(&"fanfare"):
		await _field.passed
