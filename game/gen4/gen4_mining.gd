class_name Gen4Mining
extends RefCounted
## The rules of the wall game in Sinnoh's Underground (`mining.c`): what lies in a wall and under how much dirt, what
## a blow takes off, and what is dug up when the wall holds or comes down. Things are numbered 1 to 5 for small spheres
## (prism, pale, red, blue, green), 6 to 10 for large ones, 11 to 59 for treasures; rocks follow from 60.

enum Struck { DIRT, ROCK, FOUND }

const SIZE := Vector2i(13, 10) ## Squares of 16 pixels.
const FIRM: int = 196 ## What a fresh wall takes.
const PICK_COST: int = 4
const HAMMER_COST: int = 8
const FIRST_ROCK: int = 60
const MOST_THINGS: int = 8 ## Rocks included.
const MOST_TREASURES: int = 4
const FIRST_TIME: int = 3 ## Treasures in the first wall ever, which has no rocks.
const ROCK_TRIES: int = 100

const DIRT: int = 2 ## Layers everywhere.
const HILL: int = 4
const PEAK: int = 6
const HILLS: int = 10
const PEAKS: int = 15
const HILL_SPANS: Array[Vector2i] = [Vector2i(2, 6), Vector2i(1, 7), Vector2i(0, 6), Vector2i(0, 6), Vector2i(0, 6), Vector2i(0, 6), Vector2i(1, 7), Vector2i(2, 6)]
const PEAK_SPANS: Array[Vector2i] = [Vector2i(1, 4), Vector2i(0, 5), Vector2i(0, 5), Vector2i(0, 5), Vector2i(1, 4)]
const DIAGONALS: Array[Vector2i] = [Vector2i(1, 1), Vector2i(-1, -1), Vector2i(-1, 1), Vector2i(1, -1)]

const SHAPES: int = 0x2C0 ## Bytes before the rows.
const ROW: int = 20
const SOLID: int = 0x78 ## An `x` of a shape.

const PLAIN: Array[int] = [1, 2, 6, 7] ## Prism and pale spheres, which are small.
const LARGE_SIZE: int = 10
const SPARED_SIZE: int = 5 ## For a wall that still stands.

var random: Gen4SdkRandom
var strength: int = FIRM
var dirt := PackedByteArray() ## Layers, row by row.
var things: Array[Dictionary] = [] ## `{row, at, dug}`, the treasures first.
var treasures: int = 0 ## How many of them.
var _rows: Array[Dictionary]
var _under := PackedInt32Array() ## Each square's place in [member things], from 1.


func _init(rows: Array[Dictionary], with: Gen4SdkRandom) -> void:
	_rows = rows
	random = with
	dirt.resize(SIZE.x * SIZE.y)
	dirt.fill(DIRT)
	_under.resize(SIZE.x * SIZE.y)


## The rows of [param table], whose shapes are pointed at from [param address] on: `{size, shape, weights, thing, tiles, colours}`,
## the size in squares, a shape a byte for each and empty for a full rectangle.
static func read_rows(table: PackedByteArray, address: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for at: int in range(SHAPES, table.size() - ROW + 1, ROW):
		var size: Vector2i = Vector2i(table[at + 12], table[at + 13]) / 2
		var pointer: int = table.decode_u32(at)
		out.append({
			"size": size, "shape": table.slice(pointer - address, pointer - address + size.x * size.y) if pointer != 0 else PackedByteArray(),
			"weights": [table.decode_u16(at + 4), table.decode_u16(at + 6), table.decode_u16(at + 8), table.decode_u16(at + 10)],
			"thing": table[at + 14], "tiles": table.decode_u16(at + 16), "colours": table.decode_u16(at + 18),
		})
	return out


static func odds(game: StringName, trainer_id: int, national: bool) -> int: ## Which of a row's weights counts. Diamond and Pearl find other things; in Platinum an odd Trainer ID finds Diamond's.
	var pearl: bool = game == RomRegistry.PEARL if Gen4Layout.family(game) == &"diamond" else trainer_id % 2 == 0
	return (2 if national else 0) + int(pearl)


## `Mining_GenerateGameLayout`. [param kept_out] is asked whether a thing is not to be found again.
func lay(weighed: int, first_time: bool, kept_out: Callable) -> void:
	treasures = random.below(MOST_TREASURES - 1) + 2
	if first_time:
		treasures = FIRST_TIME
	var weights: Array = _rows.map(func(row: Dictionary) -> int: return int(row.weights[weighed]) if int(row.thing) < FIRST_ROCK else 0)
	var all: int = weights.reduce(func(sum: int, weight: int) -> int: return sum + weight, 0)
	while things.size() < treasures:
		var row: Dictionary = _rows[pick(weights, random.below(all))]
		if not kept_out.call(row.thing) and not _twice(row.thing):
			_try(row)
	if not first_time:
		_lay_rocks()
	_heap(HILLS, HILL_SPANS, HILL)
	_heap(PEAKS, PEAK_SPANS, PEAK)


static func pick(weights: Array, drawn: int) -> int: ## `Mining_PickItem`
	for index: int in weights.size():
		drawn -= int(weights[index])
		if drawn < 0:
			return index
	return 0


func _twice(thing: int) -> bool:
	return Gen4Underground.is_plate(thing) and things.any(func(other: Dictionary) -> bool: return other.row.thing == thing)


func _lay_rocks() -> void:
	var rocks: Array[Dictionary] = _rows.filter(func(row: Dictionary) -> bool: return int(row.thing) >= FIRST_ROCK)
	for attempt: int in ROCK_TRIES:
		_try(rocks[random.below(rocks.size())])


func _try(row: Dictionary) -> void: ## `Mining_TryPlaceObject`
	var x: int = random.below(SIZE.x)
	put(row, Vector2i(x, random.below(SIZE.y)))


func put(row: Dictionary, at: Vector2i) -> void: ## Unless it does not fit there.
	var size: Vector2i = row.size
	if things.size() >= MOST_THINGS or at.x + size.x > SIZE.x or at.y + size.y > SIZE.y:
		return
	var taken: Array[int] = []
	for index: int in size.x * size.y:
		if fills(row, index):
			taken.append((at.y + index / size.x) * SIZE.x + at.x + index % size.x)
	if taken.any(func(square: int) -> bool: return _under[square] != 0):
		return
	things.append({"row": row, "at": at, "dug": false})
	for square: int in taken:
		_under[square] = things.size()


static func fills(row: Dictionary, index: int) -> bool: ## Whether a thing is there on one of the squares of its box.
	var shape: PackedByteArray = row.shape
	return shape.is_empty() or shape[index] == SOLID


## `Mining_RandomizeDirtLayers`. The cartridge draws a hill's row as if it were a peak's, so that none begins higher than five
## rows over the wall, and looks for room for a peak in the shape of a hill.
func _heap(count: int, spans: Array[Vector2i], layers: int) -> void:
	var side: int = spans.size()
	for number: int in count:
		var x: int = random.below(SIZE.x + side) - side
		var y: int = random.below(SIZE.y + side) - PEAK_SPANS.size()
		if layers == PEAK and _squares(Vector2i(x, y), HILL_SPANS, side).any(func(square: int) -> bool: return dirt[square] < HILL):
			continue
		for square: int in _squares(Vector2i(x, y), spans, side):
			dirt[square] = layers


static func _squares(from: Vector2i, spans: Array[Vector2i], side: int) -> Array[int]: ## Those on the wall.
	var out: Array[int] = []
	for row: int in side:
		for column: int in range(spans[row].x, mini(spans[row].y, side)):
			var at := from + Vector2i(column, row)
			if Rect2i(Vector2i.ZERO, SIZE).has_point(at):
				out.append(at.y * SIZE.x + at.x)
	return out


func strike(at: Vector2i, hammer: bool) -> Struck: ## `Mining_RemoveDirt`: rock laid bare swallows the blow.
	strength = maxi(strength - (HAMMER_COST if hammer else PICK_COST), 0)
	_loosen(at, 2)
	var bare: Dictionary = thing_at(at) if dirt[at.y * SIZE.x + at.x] == 0 else {}
	if not bare.is_empty() and int(bare.row.thing) >= FIRST_ROCK:
		return Struck.ROCK
	if hammer:
		for way: Vector2i in DIAGONALS:
			_loosen(at + way, 1)
	for way: Vector2i in Gen4Object.STEPS:
		_loosen(at + way, 2 if hammer else 1)
	return Struck.DIRT if bare.is_empty() else Struck.FOUND


func _loosen(at: Vector2i, layers: int) -> void:
	if Rect2i(Vector2i.ZERO, SIZE).has_point(at):
		var square: int = at.y * SIZE.x + at.x
		dirt[square] = maxi(dirt[square] - layers, 0)


func thing_at(at: Vector2i) -> Dictionary:
	var number: int = _under[at.y * SIZE.x + at.x]
	return things[number - 1] if number > 0 else {}


func newly_dug() -> Array[int]: ## `Mining_AreAllItemsDugUp`: the treasures that nothing covers any more since the last call.
	var out: Array[int] = []
	for index: int in treasures:
		if not things[index].dug and range(_under.size()).all(func(square: int) -> bool: return _under[square] != index + 1 or dirt[square] == 0):
			things[index].dug = true
			out.append(index)
	return out


func cleared() -> bool:
	return things.slice(0, treasures).all(func(thing: Dictionary) -> bool: return thing.dug)


func size_of(thing: int) -> int: ## `Mining_GenerateSizeOfMinedSphere`, 0 for what is not one: the less the wall suffered, the larger.
	if not Gen4Underground.is_sphere(thing):
		return 0
	var out: int = random.below(1 if thing in PLAIN else 4) + 1 + strength / (FIRM / 5)
	return out + (LARGE_SIZE if thing > Gen4Underground.LARGE else 0) + (SPARED_SIZE if strength != 0 else 0)
