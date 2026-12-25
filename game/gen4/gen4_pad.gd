class_name Gen4Pad
extends RefCounted

## One 30 Hz step of the Nintendo DS' twelve buttons and its touch panel, as a page is handed them.

const NO_TOUCH := Vector2i(-1, -1)
const REPEAT_START: int = 8 ## `SetAutorepeat(4, 8)`, in the 30 Hz steps `NitroMain` runs.
const REPEAT_EVERY: int = 4
const ANY: Array[int] = [PokeButton.A, PokeButton.B, PokeButton.X, PokeButton.Y]

var held: Array[int] = [] ## [PokeButton] numbers.
var pressed: Array[int] = []
var repeated: Array[int] = [] ## [member pressed], and a held button again once it has been held long enough.
var touch := NO_TOUCH ## Where the pen is on the bottom screen, in its own pixels.
var touched: bool = false ## The pen came down on this step.
var lifted: bool = false ## The pen left the panel on this step.
var _held_for: int = 0


func step(held_now: Array[int], pressed_now: Array[int] = [], pen: Vector2i = NO_TOUCH) -> Gen4Pad:
	touched = pen != NO_TOUCH and touch == NO_TOUCH
	lifted = pen == NO_TOUCH and touch != NO_TOUCH
	touch = pen
	_held_for = _held_for + 1 if held_now == held and not held_now.is_empty() else 0
	held = held_now
	pressed = pressed_now
	repeated = pressed_now
	if _held_for >= REPEAT_START and (_held_for - REPEAT_START) % REPEAT_EVERY == 0:
		repeated = held_now
	return self


func hit(button: int) -> bool:
	return button in pressed


func confirmed() -> bool: ## Any of A, B, X and Y, or the pen anywhere (`TouchScreen_Tapped`).
	return touched or ANY.any(func(button: int) -> bool: return button in pressed)


func again(button: int) -> bool:
	return button in repeated


func down(button: int) -> bool:
	return button in held


func repeat_every(steps: int) -> void: ## `SetAutorepeat(steps, 8)`, for a page with a pace of its own.
	repeated = held if _held_for >= REPEAT_START and (_held_for - REPEAT_START) % steps == 0 else pressed


func touched_in(area: Rect2i) -> bool: ## A press that starts inside [param area].
	return touched and area.has_point(touch)


func hush() -> void: ## What a page leaves for the one under it: nothing.
	pressed = []
	repeated = []
	touched = false
	lifted = false
