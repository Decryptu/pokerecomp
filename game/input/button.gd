class_name PokeButton
extends RefCounted

## The buttons the hardware had. Every screen speaks this vocabulary and
## nothing else; what a device does to produce one is [PokeInputActions]'
## business, and which device the player is holding is [PokeInputDevice]'s.

const NONE: int = 0
const UP: int = 1
const DOWN: int = 2
const LEFT: int = 3
const RIGHT: int = 4
const A: int = 5
const B: int = 6
const START: int = 7
const SELECT: int = 8
const L: int = 9
const R: int = 10
const X: int = 11
const Y: int = 12

## Source order: the d-pad, then the face buttons, then START and SELECT. Remap
## UI and touch layouts both list buttons in this order.
const ALL: Array[int] = [UP, DOWN, LEFT, RIGHT, A, B, START, SELECT]
const ADVANCE: Array[int] = [UP, DOWN, LEFT, RIGHT, A, B, START, SELECT, L, R] # The Game Boy Advance's ten; [constant ALL] is what the first two generations answer.
const DUAL: Array[int] = [UP, DOWN, LEFT, RIGHT, A, B, START, SELECT, L, R, X, Y] # The Nintendo DS' twelve.
const DIRECTIONS: Array[int] = [UP, DOWN, LEFT, RIGHT]

const ACTIONS: Dictionary = {
	UP: &"gen2_up",
	DOWN: &"gen2_down",
	LEFT: &"gen2_left",
	RIGHT: &"gen2_right",
	A: &"gen2_a",
	B: &"gen2_b",
	START: &"gen2_start",
	SELECT: &"gen2_select",
	L: &"gen2_l",
	R: &"gen2_r",
	X: &"gen2_x",
	Y: &"gen2_y",
}

const LABELS: Dictionary = {
	UP: "Up",
	DOWN: "Down",
	LEFT: "Left",
	RIGHT: "Right",
	A: "A",
	B: "B",
	START: "START",
	SELECT: "SELECT",
	L: "L",
	R: "R",
	X: "X",
	Y: "Y",
}

## Godot's own navigation actions, one per direction. The engine moves a focus
## ring on these and nothing else, so a screen built out of [Control]s and a
## screen built out of tiles are driven by two vocabularies that have to agree.
const UI_ACTIONS: Dictionary = {
	UP: &"ui_up",
	DOWN: &"ui_down",
	LEFT: &"ui_left",
	RIGHT: &"ui_right",
}

const VECTORS: Dictionary = {
	UP: Vector2i.UP,
	DOWN: Vector2i.DOWN,
	LEFT: Vector2i.LEFT,
	RIGHT: Vector2i.RIGHT,
}


static func action(button: int) -> StringName:
	return ACTIONS.get(button, &"")


static func from_action(name: StringName) -> int:
	for button: int in DUAL:
		if ACTIONS[button] == name:
			return button
	return NONE


static func label(button: int) -> String:
	return LABELS.get(button, "")


static func is_direction(button: int) -> bool:
	return DIRECTIONS.has(button)


static func vector(button: int) -> Vector2i:
	return VECTORS.get(button, Vector2i.ZERO)


static func from_vector(direction: Vector2i) -> int:
	for button: int in DIRECTIONS:
		if VECTORS[button] == direction:
			return button
	return NONE


## The button an event has just pressed, or [constant NONE]. Echo is refused:
## a held key repeats at the operating system's rate, which is not the rate the
## hardware walked at. Continuous input is read with [method held] instead.
static func pressed_in(event: InputEvent, among: Array[int] = ALL) -> int:
	for button: int in among:
		if event.is_action_pressed(ACTIONS[button]):
			return button
	return NONE


## The direction an event presses, counting Godot's own `ui_*` family beside the
## cartridge's four. A focus ring moves on `ui_up`, a menu on `gen2_up`, and the
## same key, pad button and stick produce both, so anything that reads a
## direction off an event has to answer for either. [constant PokeButton.NONE]
## when the event presses none of the eight.
static func direction_in(event: InputEvent) -> int:
	for button: int in DIRECTIONS:
		if event.is_action_pressed(ACTIONS[button], true) \
			or event.is_action_pressed(UI_ACTIONS[button], true):
			return button
	return NONE


static func released_in(event: InputEvent) -> int:
	for button: int in ALL:
		if event.is_action_released(ACTIONS[button]):
			return button
	return NONE


static func held(button: int) -> bool:
	return Input.is_action_pressed(ACTIONS.get(button, &""))


## Whether a printing text should run at one letter a frame. `PrintLetterDelay`
## reads `hJoyDown` and answers a HELD A or B with a single `DelayFrame`
## (`home/print_text.asm`), so this is the whole of what a button does to text
## that is still appearing, and it is a hold rather than a press.
static func text_accelerating() -> bool:
	return held(A) or held(B)
