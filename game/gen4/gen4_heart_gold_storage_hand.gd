class_name Gen4HeartGoldStorageHand
extends RefCounted

## The hand on Johto's box screen. It stands where [Gen4HeartGoldStorageGrid] says, away while the pen
## has the turn, and carries a Pokémon or an item beside the list of boxes.

enum Pose { STILL, OPEN, CLOSED, POINTING = 6 } ## Sequences after the first of the hand's.
const FIRST: int = 8
const REACH: int = 8 ## Pixels it goes down and up by, two a tick.
const REACH_TICKS: int = 4
const GLIDE: int = 4
const ORDER: int = 10
const HELD_ORDER: int = 20
const HELD_DOWN: int = 4 ## What it carries hangs that much lower, an item twice that.

var sprite: Gen4Sprite
var first: int = FIRST: ## A hand of another colour begins elsewhere.
	set(value):
		first = value
		sprite.play(first + _pose)
var held: Gen4Sprite
var _clock: Gen4StorageClock
var _hang: int = HELD_DOWN
var _pose: Pose = Pose.STILL


func _init(surface: Gen4Surface, files: Gen4Files, clock: Gen4StorageClock, cells: Gen4Cells = Gen4Cells.open(files, &"box", Gen4HeartGoldStorageBand.HAND[0], Gen4HeartGoldStorageBand.HAND[1], Gen4HeartGoldStorageBand.HAND[2])) -> void:
	_clock = clock
	sprite = surface.sprite(cells, first, Vector2i.ZERO, 0, ORDER)
	sprite.speed = Gen4Sprite.SPEED


func show_at(spot: Vector2i, pointing: bool = false) -> void:
	sprite.visible = true
	sprite.position = spot
	if held != null:
		held.position = sprite.position + Vector2(0, _hang)
	else:
		_strike(Pose.POINTING if pointing else Pose.STILL)


func _strike(pose: Pose) -> void:
	_pose = pose
	sprite.play(first + pose)


func hide() -> void:
	sprite.visible = held != null


func glide(to: Vector2i) -> void: ## `ov14_021E9F20`, without waiting.
	var from: Vector2 = sprite.position
	if sprite.visible:
		_clock.play(GLIDE, func(tick: int) -> void:
			sprite.position = from.lerp(Vector2(to), float(tick) / GLIDE).floor()
			if held != null:
				held.position = sprite.position + Vector2(0, _hang))


func take(what: Gen4Sprite, item: bool) -> void: ## `ov14_021EA254`
	_hang = HELD_DOWN * 2 if item else HELD_DOWN
	sprite.visible = true
	_strike(Pose.OPEN)
	await _reach(1, null)
	_strike(Pose.CLOSED)
	what.z_index = Gen4Surface.depth(0, HELD_ORDER)
	await _reach(-1, what)
	held = what
	held.position = sprite.position + Vector2(0, _hang)


func let_go() -> Gen4Sprite: ## What it carried stays where it is, for whoever puts it down.
	var out: Gen4Sprite = held
	await _reach(1, held)
	held = null
	_strike(Pose.OPEN)
	await _reach(-1, null)
	_strike(Pose.STILL)
	return out


func open() -> Gen4Sprite: ## Lets go at once.
	var out: Gen4Sprite = held
	held = null
	_strike(Pose.OPEN)
	return out


func hold(what: Gen4Sprite, item: bool = false) -> void: ## At once.
	_hang = HELD_DOWN * 2 if item else HELD_DOWN
	held = what
	held.z_index = Gen4Surface.depth(0, HELD_ORDER)
	held.position = sprite.position + Vector2(0, _hang)
	_strike(Pose.CLOSED)


func _reach(way: int, along: Gen4Sprite) -> void:
	_clock.play(REACH_TICKS, func(_tick: int) -> void:
		sprite.position.y += way * REACH / REACH_TICKS
		if along != null:
			along.position.y += way * REACH / REACH_TICKS)
	await _clock.settled()
