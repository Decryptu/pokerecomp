class_name Gen4DiamondCreditsShapes
extends Gen4DiamondCreditsScene

## The Pokémon that were caught, in Diamond and Pearl's credits (`ov84_021D8D0C`): six at a time, dark on bright rounds
## that bob from right to left across the bottom screen.

const PLAIN: int = 34
const STARTERS: Array[int] = [390, 393, 387]
const COUNT: int = 6
const ROUND: int = 53 ## Its cells, with the sequence, the characters and the colours after them.
const ROW: int = 14 ## The colours of a shape; a round's are the next.
const PRIORITY: int = 1
const FADE: int = 32
const APART: int = 101 ## Steps between two that set out.
const LASTS: int = 665 ## After the last has.
const SEED: int = 0x3485
const TICKS: int = 2
const RIGHT: int = 312
const LEFT: int = -56
const HIGHEST: int = 32
const HEIGHTS: int = 128
const SLOWEST: int = 0x666 ## 4096ths of a dot a frame.
const SPEEDS: int = 0x667


class Shape extends RefCounted:
	var number: int ## In the list of those to show.
	var round_sprite: Gen4Sprite
	var mon: Gen4Sprite
	var shown: bool = false
	var _across: int
	var _height: int
	var _speed: int
	var _turn: int
	var _turns: int
	var _swing: int


	func set_out(random: Gen3Random) -> void:
		shown = true
		_across = RIGHT * NdsFixed.ONE
		_height = HIGHEST + random.next() % HEIGHTS
		_speed = SLOWEST + random.next() % SPEEDS
		_turn = 0
		_turns = 2 + random.next() % 2
		_swing = 4 + random.next() % 12
		_place(_height)


	func tick() -> void:
		if not shown:
			return
		_turn = (_turn + _turns) % 360
		_across -= _speed
		_place(_height * NdsFixed.ONE + roundi(sin(deg_to_rad(_turn)) * NdsFixed.ONE) * _swing >> NdsFixed.SHIFT)
		shown = _across >> NdsFixed.SHIFT >= LEFT


	func _place(down: int) -> void:
		for sprite: Gen4Sprite in [round_sprite, mon]:
			sprite.visible = true
			sprite.position = Vector2(_across >> NdsFixed.SHIFT, down)


var _mons: Array[Dictionary]
var _shapes: Array[Shape] = []
var _cells: Gen4Cells
var _random := Gen3Random.new()


func _init(owner: Gen4DiamondCreditsPage, mons: Array[Dictionary]) -> void:
	super(owner)
	_mons = mons
	_random.value = SEED
	_lay(NEAR, PLAIN, PLAIN)
	page.bottom.sprite_colours.load(page.files, ARCHIVE, ROUND + 3, ROW)
	_cells = Gen4Cells.open(page.files, ARCHIVE, ROUND + 2, ROUND, ROUND + 1)
	page.state.random.value = page.state.random.next()


static func caught(data: GameData, state: Gen4State) -> Array[Dictionary]: ## `ov84_021D82B8`: the starters first, whether caught or not, then the others in any order.
	var out: Array[Dictionary] = []
	for species: int in range(1, Gen4FieldRecords.SPECIES + 1):
		if species not in STARTERS and state.dex_caught.has(species):
			out.append(_mon(data, state, species))
	for index: int in out.size() - 1:
		var other: int = state.random.next() % (out.size() - index)
		var kept: Dictionary = out[index]
		out[index] = out[other]
		out[other] = kept
	var first: int = state.random.next() % STARTERS.size()
	for index: int in STARTERS.size():
		out.insert(index, _mon(data, state, STARTERS[(first + index) % STARTERS.size()]))
	return out


static func _mon(data: GameData, state: Gen4State, species: int) -> Dictionary:
	return {
		"species": species, "gender": Gen4PokedexRecords.gender(data, state, species), "personality": state.random.next(),
		"form": Gen4PokedexRecords.first_form(data.id, state, species),
	}


func _send(shape: Shape) -> void:
	shape.mon.show_cells(Gen4Pics.picture(page.data, _mons[shape.number])[0])
	shape.set_out(_random)


func _add() -> void:
	var shape := Shape.new()
	shape.number = _shapes.size() % _mons.size()
	shape.round_sprite = page.bottom.sprite(_cells, 0, Vector2i.ZERO, PRIORITY, 2)
	shape.mon = page.bottom.sprite(_cells, 0, Vector2i.ZERO, PRIORITY, 1)
	shape.mon.row = ROW
	_shapes.append(shape)
	_send(shape)


func move() -> void:
	for shape: Shape in _shapes:
		if not shape.shown:
			shape.number = (shape.number + COUNT) % _mons.size()
			_send(shape)
		for tick: int in TICKS:
			shape.tick()


func run() -> bool:
	match _state:
		0:
			_light_up(FADE)
		1:
			if page.darkened():
				_next()
		2:
			if _time % APART == 0:
				_add()
			_time += 1
			if _shapes.size() == COUNT:
				_next()
		3:
			if _passed(LASTS):
				_go_dark()
		4:
			return page.darkened()
	return false


func close() -> void:
	for shape: Shape in _shapes:
		shape.round_sprite.queue_free()
		shape.mon.queue_free()
	super()
