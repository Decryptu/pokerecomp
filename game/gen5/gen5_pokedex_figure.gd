class_name Gen5PokedexFigure
extends RefCounted

## A Pokémon on the page of its forms, in one of its looks: its front and its back, which hold still until
## they are told to move, and then do it twice.

const ROUNDS: int = 2
const DOTS: float = 96.0 / (70.0 * 0.36397) ## That a unit of the scene takes on the screen, 70 of them away under an angle of 40 degrees.
const LEAN: float = 0.25 ## Units for a dot that its middle is beside its feet.

var at: Vector2: ## In units, from the middle of the screen, upwards.
	set(value):
		at = value
		for sprite: Gen5Sprite in _sides.values():
			_put(sprite)
var shade: int = 0: ## Sixteenths of black over it.
	set(value):
		shade = value
		for sprite: Gen5Sprite in _sides.values():
			_dim(sprite)
var _surface: Gen4Surface
var _data: GameData
var _mon: Dictionary
var _back: bool
var _sides: Dictionary[bool, Gen5Sprite] = {} ## By whether it is its back.
var _rounds: Dictionary[bool, int] = {}


func _init(surface: Gen4Surface, data: GameData, mon: Dictionary, back: bool, place: Vector2) -> void:
	_surface = surface
	_data = data
	_mon = mon
	_back = back
	at = place
	_side(back)


func _side(back: bool) -> Gen5Sprite:
	if not _sides.has(back):
		var sprite: Gen5Sprite = Gen5Sprite.on(_surface, Gen5Pics.rig(_data, _mon, back), Vector2i.ZERO)
		sprite.puppet.held = true
		sprite.puppet.ended = _on_round.bind(back)
		sprite.z_index += 1
		sprite.visible = back == _back
		_sides[back] = sprite
		_put(sprite)
		_dim(sprite)
	return _sides[back]


func _put(sprite: Gen5Sprite) -> void: ## Its middle is there, and not its feet.
	var away := Vector2(at.x - sprite.puppet.rig.middle.x * LEAN, -at.y) * DOTS
	sprite.position = (Vector2(128.0, 96.0) + away).ceil()


func _dim(sprite: Gen5Sprite) -> void:
	sprite.palette.dim(0, Gen4Palette.ROW, shade, sprite.puppet.rig.colours)


func turn(back: bool) -> void:
	_back = back
	_side(back)
	for side: bool in _sides:
		_sides[side].visible = side == back


func move() -> void: ## Both sides, so that it goes on if it is turned.
	for back: bool in [false, true]:
		_rounds[back] = 0
		_side(back).puppet.play(0)
		_side(back).puppet.held = false


func stop() -> void:
	for back: bool in _sides:
		_sides[back].puppet.play(0)
		_sides[back].puppet.held = true
		_sides[back].queue_redraw()


func _on_round(back: bool) -> void:
	_rounds[back] += 1
	_sides[back].puppet.held = _rounds[back] >= ROUNDS
	_sides[back].puppet.restart()


func close() -> void:
	for sprite: Gen5Sprite in _sides.values():
		sprite.puppet.ended = Callable()
		Gen4Talk.drop(sprite)
	_sides.clear()
