class_name Gen4PoketchTrainerCounter
extends Gen4PoketchApp
## `trainer_counter`: the chain of the Poké Radar that goes on, and the three longest there were.

const NOW := Vector2i(96, 32)
const NOW_DIGITS := Vector2i(144, 40)
const BEST: Array[Vector2i] = [Vector2i(112, 80), Vector2i(176, 96), Vector2i(48, 104)]
const BEST_DIGITS: Array[Vector2i] = [Vector2i(100, 144), Vector2i(164, 160), Vector2i(36, 168)]
const REACH := Vector2i(24, 18)
const APART: int = 8
const MOST: int = 999
const STILL: int = 4
const MOVING: int = 6
const FIRST_ROW: int = 1
const HOP: int = 16 ## Steps of it, and how high it goes.
const HEIGHT: int = 24

var _digits: Gen4Cells
var _species: int = 0 ## Of the chain that goes on.
var _chain: Array[Gen4Sprite] = []
var _icons: Array[Gen4Sprite] = []
var _best: Array = []
var _hopping: int = 0
var _hop: int = 0


func open() -> void:
	paper(122, 121)
	surface.set_priority(FRONT, 3)
	_digits = cells(125, 123, 124)
	colour_icons(FIRST_ROW)
	_best = watch.field().memory.get("chains", []).duplicate()
	_species = _active()
	_show_active()
	for index: int in BEST.size():
		buttons.add(BEST[index].x - REACH.x, BEST[index].y - REACH.y, BEST[index].x + REACH.x, BEST[index].y + REACH.y)
		if index < _best.size():
			_icons.append(_mon(int(_best[index][0]), BEST[index], index))
			_number(int(_best[index][1]), BEST_DIGITS[index])


func _active() -> int:
	var radar: Gen4FieldRadar = watch.field().encounters.radar
	return radar.species if radar.count > 0 else 0


func _mon(species: int, at: Vector2i, order: int) -> Gen4Sprite:
	return icon(species, 0, false, STILL, at, order, FIRST_ROW)


func _number(value: int, at: Vector2i) -> Array[Gen4Sprite]: ## Without its leading zeros.
	var out: Array[Gen4Sprite] = add_row(_digits, 3, at, APART)
	write(out, mini(value, MOST))
	out[0].visible = value >= 100
	out[1].visible = value >= 10
	return out


func _show_active() -> void:
	for one: Gen4Sprite in _chain:
		remove(one)
	_chain.clear()
	if _species != 0:
		_chain = _number(watch.field().encounters.radar.count, NOW_DIGITS)
		_chain.append(_mon(_species, NOW, 10))


func step() -> void:
	if _active() != _species: ## A chain that only grows is not read again.
		_species = _active()
		_show_active()
	if _hop > 0:
		_hop_on()
	elif buttons.took(Gen4PoketchButtons.Event.TOUCH) and buttons.button < _icons.size():
		_hopping = buttons.button
		cry(int(_best[_hopping][0]))
		_icons[_hopping].play(MOVING)
		_hop_on()


func _hop_on() -> void: ## `Task_PlayCry`
	_hop += 1
	var high: float = ceilf(sin(deg_to_rad(roundf(180.0 / HOP * _hop))) * HEIGHT - 0.5) if _hop < HOP else 0.0
	_icons[_hopping].position = Vector2(BEST[_hopping]) - Vector2(0, high)
	if _hop == HOP:
		_icons[_hopping].play(STILL)
		_hop = 0
