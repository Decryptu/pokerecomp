class_name Gen5CostumePiece
extends RefCounted

## One of the Musical's props on the screen: lying about, held, worn or on the ring.

const NOWHERE: int = -1
const FLIGHT: int = 10 ## Frames.
const REACH: int = 16

var number: int
var tone: Gen5Wardrobe.Tone = Gen5Wardrobe.Tone.PLAIN
var at := Vector2i.ZERO ## Where it belongs,
var seen := Vector2.ZERO ## and where it is drawn, on its way there.
var from := Vector2i.ZERO
var frames: int = 0 ## Left of its flight.
var depth: float = 0.0 ## The highest is the nearest.
var size: float = 1.0
var least: float = 0.0 ## [member size] at the end of its way back to the ring.
var turn: int = 0
var hung: bool = false ## By the point it is worn at, and not its middle.
var place: int = NOWHERE ## Of [Gen5Musical].


func _init(prop: int) -> void:
	number = prop


func put(spot: Vector2i) -> void:
	at = spot
	seen = spot


func fly(start: Vector2i, spot: Vector2i) -> void:
	from = start
	at = spot
	frames = FLIGHT


func go_on() -> void:
	if frames > 0:
		frames -= 1
		seen = from + (at - from) * (FLIGHT - frames) / FLIGHT


func middle(props: Gen5Wardrobe, spot: Vector2 = seen) -> Vector2:
	return spot - props.offset(number).rotated(turn * Gen5Puppet.TURN) if hung else spot


func near(props: Gen5Wardrobe, spot: Vector2i) -> bool:
	var away: Vector2i = (Vector2i(middle(props, at)) - spot).abs()
	return away.x < REACH and away.y < REACH


func away(props: Gen5Wardrobe, spot: Vector2i) -> int: ## Squared.
	return (Vector2i(middle(props, at)) - spot).length_squared()
