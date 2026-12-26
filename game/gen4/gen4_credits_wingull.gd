class_name Gen4CreditsWingull
extends Gen4CreditsFlyer

## One of the two of Platinum's credits by day (`ECDayScene_AnimateWingull`): curves in, circles about until the scene is
## nearly over, and curves out.

const BOTH: Array[Dictionary] = [
	{
		"wait": 90, "at": Vector2i(-86, 112), "in": Vector2i(160, 32), "in_speed": 9984, "slows": 70, "slowing": 512, "slowest": 6144,
		"about": Vector2i(-24, 7), "speed": Vector2i(6912, 30720), "out": Vector2i(160, 60), "out_speed": 12288, "rise": 128, "swell": 0.0, "turn": 80, "for": 30,
	},
	{
		"wait": 100, "at": Vector2i(350, 106), "in": Vector2i(-160, -48), "in_speed": 9216, "slows": 80, "slowing": 64, "slowest": 6144,
		"about": Vector2i(24, 6), "speed": Vector2i(7424, 28672), "out": Vector2i(-160, -52), "out_speed": 10240, "rise": 128, "swell": 0.0, "turn": 70, "for": 35,
	},
]
const LEAVES: int = 5970
const EASE: int = 20
const QUARTER: int = 90 * NdsFixed.ONE
enum { IN, ABOUT, OUT, GONE }

var _way: int = IN
var _off := Vector2i.ZERO
var _speed: int
var _turns := Vector2i.ZERO ## How far round the circle, across and down.
var _pace: Vector2i


func _init(from: Dictionary, shown: Gen4Sprite) -> void:
	super(from, shown)
	_speed = row["in_speed"]
	_pace = row["speed"]
	_off = _arc(row["in"], 0, false)
	_show(_off)


static func _arc(size: Vector2i, degrees: int, out: bool) -> Vector2i:
	var parts := Vector2i(cosine(degrees), sine(degrees)) if out else Vector2i(sine(degrees), cosine(degrees))
	return Vector2i(size.x * parts.x, size.y * parts.y)


func _move(frames: int) -> void:
	match _way:
		IN:
			_come()
		ABOUT:
			_circle(frames)
		OUT:
			_angle += _speed
			_off = _arc(row["out"], _angle, true)
			if _angle >= QUARTER * 2:
				_way = GONE
	at.y -= int(row["rise"])
	_rock()
	_show(_off)


func _come() -> void:
	if _angle > int(row["slows"]) * NdsFixed.ONE:
		_speed = maxi(_speed - int(row["slowing"]), row["slowest"])
	_angle = mini(_angle + _speed, QUARTER)
	_off = _arc(row["in"], _angle, false)
	if _angle == QUARTER:
		at += _off
		_off = Vector2i.ZERO
		_way = ABOUT


func _circle(frames: int) -> void:
	_turns += _pace
	_turns = Vector2i(_turns.x % CIRCLE, _turns.y % CIRCLE)
	_off = Vector2i(sine(_turns.x), sine(_turns.y)) * (row["about"] as Vector2i)
	if frames < LEAVES:
		return
	var full: Vector2i = row["speed"]
	_pace -= full / EASE
	if _pace.x <= full.x / EASE:
		_way = OUT
		at += _off - Vector2i((row["out"] as Vector2i).x * NdsFixed.ONE, 0)
		_off = _arc(row["out"], 0, true)
		_angle = 0
		_speed = row["out_speed"]
