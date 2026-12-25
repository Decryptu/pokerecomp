class_name Gen4MapViewIris
extends Gen4MapViewWeatherPart

## Sinnoh's dark caves closing in on the player, and Flash opening them again: a window of the
## hardware set line by line to a circle (`ov5_021DB588`). In between, a picture with a hole is there.

const MIDDLE := Vector2i(128, 84)
const WIDE: float = 256.0
const NARROW: float = 32.0
const STEPS: int = 30

var _ring := Node2D.new()
var _radius: float = WIDE
var _at: int = 0
var _opens: bool = false


func _init(screen: Gen4Surface) -> void:
	_ring.z_index = -1
	_ring.visible = false
	_ring.draw.connect(_draw_ring)
	screen.add_child(_ring)


func rise() -> bool:
	return _go_on()


func hold() -> void:
	_ring.visible = false


func leave(_keep_fog: bool) -> void:
	_opens = true
	_at = 0


func sink() -> bool:
	return _go_on()


func _go_on() -> bool:
	var part: float = (WIDE - NARROW) * _at / STEPS
	_radius = NARROW + part if _opens else WIDE - part
	_ring.visible = true
	_ring.queue_redraw()
	if _at >= STEPS:
		return true
	_at += 1
	return false


func _draw_ring() -> void:
	for line: int in Gen4Surface.SIZE.y:
		var off: int = absi(line - MIDDLE.y)
		if line > MIDDLE.y * 2:
			off = line - MIDDLE.y
		var half: int = int(sqrt(_radius * _radius - off * off)) if off < _radius else 0
		var left: int = maxi(MIDDLE.x - half, 0)
		var right: int = mini(left + half * 2, Gen4Surface.SIZE.x - 1) if half > 0 else left
		_ring.draw_rect(Rect2(0, line, left, 1), Color.BLACK)
		if right < Gen4Surface.SIZE.x - 1:
			_ring.draw_rect(Rect2(right, line, Gen4Surface.SIZE.x - right, 1), Color.BLACK)


func drop() -> void:
	_ring.queue_free()
