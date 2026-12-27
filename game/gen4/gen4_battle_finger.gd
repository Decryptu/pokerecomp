class_name Gen4BattleFinger
extends RefCounted

## The finger that plays the catching lesson on the battle's bottom screen (`indicator.c`): it hops
## over a button for two seconds and comes down on it.

const PICTURES: Dictionary = {&"heartgold": [&"a/1/6/4", 0]} ## The archive, and the first of characters, colours, cells and animation.
const PICTURES_ELSEWHERE: Array = [&"ev_pokeselect", 10]
const ROW: int = 15 ## Of the sprites' colours.
const PATIENCE: int = 60 ## Steps before the hop it is in is the last.
const HOP: int = 180 ## Degrees,
const HOP_STEP: int = 10 ## so many a step,
const HOP_HEIGHT: int = 14 ## and pixels.
const DOWN_AT: int = 5 ## Steps after the last hop: it touches, comes back up, and goes.
const UP_AT: int = 8
const GONE_AT: int = 11
const DOWN: int = 8 ## Pixels under its place.
const UP: int = 2

var pressed: bool = false ## For the one step it touches.
var _sprite: Gen4Sprite
var _place := Vector2i.ZERO
var _patience: int = 0
var _degrees: int = 0
var _falling: int = 0


func _init(page: Gen4Page, row: int = ROW) -> void:
	_sprite = page.bottom.sprite(_open(page, row), 0, Vector2i.ZERO)
	_sprite.row = row
	_sprite.speed = 1.0
	_sprite.visible = false


func _open(page: Gen4Page, row: int) -> Gen4Cells:
	var from: Array = PICTURES.get(Gen4Layout.family(page.data.id), PICTURES_ELSEWHERE)
	page.bottom.sprite_colours.load(page.files, from[0], from[1] + 1, row, 1)
	return Gen4Cells.open(page.files, from[0], from[1], from[1] + 2, from[1] + 3)


func show(place: Vector2i) -> void:
	_place = place
	_patience = PATIENCE
	_degrees = 0
	_falling = 0
	_sprite.position = place
	_sprite.visible = true


func step() -> void: ## `SysTask_AnimateIndicator`, after whoever asks whether it has [member pressed].
	pressed = false
	if not _sprite.visible:
		return
	_patience = maxi(_patience - 1, 0)
	if _falling == 0:
		_hop()
	if _falling > 0:
		_fall()
	_sprite.step()


func _hop() -> void:
	_degrees = (_degrees + HOP_STEP) % HOP
	if _degrees == 0 and _patience == 0:
		_falling = 1
		return
	_sprite.position = _place - Vector2i(0, int(sin(deg_to_rad(_degrees)) * HOP_HEIGHT))


func _fall() -> void:
	match _falling:
		DOWN_AT:
			_sprite.position = _place + Vector2i(0, DOWN)
			pressed = true
		UP_AT:
			_sprite.position = _place + Vector2i(0, UP)
		GONE_AT:
			_sprite.visible = false
	_falling += 1
