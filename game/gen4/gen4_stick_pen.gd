class_name Gen4StickPen
extends RefCounted

## The pen of a pad without a touch panel: the right stick carries it over the bottom screen and a
## press of that stick puts it down.

const DEAD: float = 0.25
const PACE: float = 7.0 ## Pixels a step at the stick's full travel,
const QUICK: float = 16.0 ## and where long strokes are drawn against the clock.
const SHOWN_FOR: int = 60 ## Steps since the stick was last used.

var at := Vector2(Gen4Surface.SIZE) / 2.0
var _shown: int = 0


func step(pace: float = PACE) -> Vector2i: ## Where it touches, or [constant Gen4Pad.NO_TOUCH].
	var tilt := Vector2.ZERO
	var down: bool = false
	for device: int in Input.get_connected_joypads():
		var own := Vector2(Input.get_joy_axis(device, JOY_AXIS_RIGHT_X), Input.get_joy_axis(device, JOY_AXIS_RIGHT_Y))
		if own.length_squared() > tilt.length_squared():
			tilt = own
		down = down or Input.is_joy_button_pressed(device, JOY_BUTTON_RIGHT_STICK)
	return move(tilt, down, pace)


func move(tilt: Vector2, down: bool, pace: float = PACE) -> Vector2i:
	var travel: float = clampf(inverse_lerp(DEAD, 1.0, tilt.length()), 0.0, 1.0)
	at = (at + tilt.normalized() * travel * pace).clamp(Vector2.ZERO, Vector2(Gen4Surface.SIZE - Vector2i.ONE))
	_shown = SHOWN_FOR if down or travel > 0.0 else maxi(_shown - 1, 0)
	return Vector2i(at) if down and _shown > 0 else Gen4Pad.NO_TOUCH


func mark() -> Vector2i: ## Where to show it, or [constant Gen4Pad.NO_TOUCH] once it has been left alone.
	return Vector2i(at) if _shown > 0 else Gen4Pad.NO_TOUCH
