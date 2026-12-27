class_name Gen4MapViewMount
extends RefCounted

## What carries the player over water or up a cliff (`surf_mount_renderer.c`, `ov5_021F2850.c`).
## It waits on its square while the player leaps onto it or off it, and else goes where they go.

const LOWEST: float = 1.0
const HIGHEST: float = 4.0
const SWELL: float = 0.25
const SEAT := Vector3(0.0, 7.0, 4.0)
const HEARTGOLD_SEAT := Vector3(0.0, 4.0, 4.0)
const TURNS: Array[float] = [PI, 0.0, -PI / 2.0, PI / 2.0] ## By the way faced.

var over: bool = false
var surf: bool = false
var _view: Gen4MapView
var _person: Gen4MapViewPerson
var _sprite: Gen4ObjectSprite
var _tile: Vector2i
var _seat: Vector3
var _carries: bool = false
var _height: float = LOWEST
var _swell: float = SWELL


func _init(view: Gen4MapView, person: Gen4MapViewPerson, swims: bool, square: Vector2i, at: Vector3) -> void: ## [param at] in DS units.
	_view = view
	_person = person
	surf = swims
	_tile = square
	_seat = HEARTGOLD_SEAT if view.family == &"heartgold" else SEAT
	_sprite = _make_sprite(view, swims)
	_sprite.position = at
	_sprite.rotation.y = TURNS[person.who.facing]
	view.add_child(_sprite)


func _make_sprite(view: Gen4MapView, swims: bool) -> Gen4ObjectSprite:
	return Gen4ObjectSprite.new(view, Gen4MapViewEffect.look(Gen4MapViewEffect.Kind.SURF if swims else Gen4MapViewEffect.Kind.CLIMB))


func drop() -> void:
	_person.seat = Vector3.ZERO
	_sprite.queue_free()


func step(wanted: bool) -> void:
	var who: Gen4Object = _person.who
	var rests: bool = who.jump.y == 0 and not who.walking
	var aboard: bool = Vector2i(who.tile.x, who.tile.z) == _tile
	if wanted and not _carries and aboard and rests:
		_carries = true
		_height = LOWEST
		_swell = SWELL
	elif not wanted:
		over = not aboard and rests
		_carries = false
	_person.seat = Vector3.ZERO
	if not _carries:
		return
	_tile = Vector2i(who.tile.x, who.tile.z)
	if surf:
		_rock()
	_sit()


func _rock() -> void:
	_height += _swell
	if _height >= HIGHEST or _height <= LOWEST:
		_height = clampf(_height, LOWEST, HIGHEST)
		_swell = -_swell


func _sit() -> void:
	_sprite.rotation.y = TURNS[_person.who.facing]
	_sprite.position = _person.stand()
	if surf:
		_person.seat = _seat + Vector3(0.0, _height, 0.0)
		_sprite.position.y += _height - 1.0
