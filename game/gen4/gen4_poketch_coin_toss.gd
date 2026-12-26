class_name Gen4PoketchCoinToss
extends Gen4PoketchApp
## `coin_toss`: a coin that jumps, spins and falls on one of its sides.

enum Face { SPINNING, HEADS, TAILS }
const REST := Vector2i(112, 144)
const RADIUS: int = 24
const ONE: int = 4096 ## The source's numbers have twelve bits behind the point.
const THROWN: int = -43008
const FALLS: int = 2816
const REBOUND: int = 56 ## Hundredths.
const LAST_REBOUND: int = -2 * ONE

var _coin: Gen4Sprite
var _heads: bool = true
var _flying: bool = false
var _height: int = 0
var _speed: int = 0


func open() -> void:
	paper(54, 53)
	_heads = watch.memory.get("heads", true)
	_coin = add(cells(57, 55, 56), Face.HEADS if _heads else Face.TAILS, REST)


func step() -> void:
	if _flying:
		_fly()
		return
	var at: Vector2i = tapped()
	if at != Gen4Pad.NO_TOUCH and (at - REST).length_squared() < RADIUS * RADIUS:
		_heads = randi() % 2 == 1
		_flying = true
		_height = REST.y * ONE
		_speed = THROWN
		sound(&"SEQ_SE_DP_DENSI09")
		_coin.play(Face.SPINNING)
		_fly()


func _fly() -> void: ## `Task_TossCoin`
	_height += _speed
	_speed += FALLS
	if _speed > 0 and _height >= REST.y * ONE:
		_height = REST.y * ONE
		_speed = -(_speed * REBOUND / 100)
		sound(&"SEQ_SE_DP_DENSI10")
		if _speed >= LAST_REBOUND:
			_flying = false
			_coin.play(Face.HEADS if _heads else Face.TAILS)
	_coin.position.y = _height + ONE / 2 >> 12


func close() -> void:
	watch.memory["heads"] = _heads
