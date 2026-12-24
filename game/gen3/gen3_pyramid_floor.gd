class_name Gen3PyramidFloor
extends RefCounted # A floor of battle_pyramid.c: sixteen squares laid by four random numbers, the way in and the way out, and where trainers and items stand.

enum Places { ANYWHERE, IN_AND_NEAR_ENTRANCE, IN_AND_NEAR_EXIT, NEAR_ENTRANCE, NEAR_EXIT } # `OBJ_POSITIONS_*`.

const SIDE: int = 4 # Squares.
const SQUARE: int = 8 # Cells.
const SQUARES: int = SIDE * SIDE
const FIRST_LAYOUT: int = 362
const FIRST_MAP := Vector2i(25, 44) # `MAP_BATTLE_PYRAMID_SQUARE01`, whose people a square is given.
const EXIT: int = 0x28E # `METATILE_BattlePyramid_*`.
const GROUND: int = 0x28D
const ITEM_BALL: int = 59 # `OBJ_EVENT_GFX_ITEM_BALL`.
const KIND_BYTES: int = 16
const KINDS_AT: int = 5 # Where a kind's eight squares begin.
const TRIES: int = 4 # Of the squares beside one.
const NO_SQUARE: int = 0xFF

var items: int = 0
var trainers: int = 0
var run_odds: int = 0
var squares: Array[int] = []
var entrance: int = 0
var way_out: int = 0
var people: Array[Dictionary] = [] # The map's templates: the trainers, then the items.
var _data: GameData
var _randoms: Array = []
var _kind := PackedByteArray()
var _borders := PackedByteArray()
var _draw: Callable # Who stands at a place, as a graphics id.


func _init(data: GameData, number: int, randoms: Array) -> void:
	var assets: Gen3Assets = data.gen3_assets(&"battle_tower")
	_data = data
	_randoms = randoms.map(func(value: Variant) -> int: return int(value))
	_borders = assets.bytes("pyramid_borders")
	var kind: int = _kind_of(assets, number)
	_kind = assets.bytes("pyramid_floors").slice(kind * KIND_BYTES, (kind + 1) * KIND_BYTES)
	items = _kind[0]
	trainers = _kind[1]
	run_odds = _kind[4]
	_choose_squares()


func _kind_of(assets: Gen3Assets, number: int) -> int: # `GetPyramidFloorTemplateId`.
	var odds: PackedByteArray = assets.bytes("pyramid_floor_odds")
	for at: int in range(assets.bytes("pyramid_floor_starts")[number] * 2, odds.size(), 2):
		if _randoms[3] % 100 < odds[at]:
			return odds[at + 1]
	return 0


static func _signed(low: int, high: int) -> int:
	return ((low | high << 16) ^ 0x80000000) - 0x80000000


func _choose_squares() -> void:
	var bits: int = _signed(_randoms[0], _randoms[1])
	for square: int in SQUARES:
		if square == SQUARES / 2:
			bits = _signed(_randoms[2], _randoms[3]) >> 8
		squares.append(_kind[KINDS_AT + (bits & 7)])
		bits >>= 3
	entrance = _randoms[3] % SQUARES
	way_out = _randoms[0] % SQUARES
	if entrance == way_out:
		entrance = (_randoms[3] + 1) % SQUARES
		way_out = (_randoms[0] + SQUARES - 1) % SQUARES


static func corner(square: int) -> Vector2i:
	return Vector2i(square % SIDE, square / SIDE) * SQUARE


func _blocks(square: int) -> PackedByteArray:
	return _data.world_layout(int(_data.world_layout_row(FIRST_LAYOUT + squares[square])["layout_offset"]))["blocks"]["bytes"]


func way_in() -> Vector2i: # Where the player comes up: what is another floor's way out.
	return _hatch(entrance)


func hatch() -> Vector2i:
	return _hatch(way_out)


func _hatch(square: int) -> Vector2i: # The last cell of a square that leads up.
	var blocks: PackedByteArray = _blocks(square)
	for cell: int in range(SQUARE * SQUARE - 1, -1, -1):
		if blocks.decode_u16(cell * 2) & Gen3MapGrid.METATILE_MASK == EXIT:
			return corner(square) + Vector2i(cell % SQUARE, cell / SQUARE)
	return corner(square)


func lay(grid: Gen3MapGrid) -> void: # `GenerateBattlePyramidFloorLayout`: each square has a way out, and only one keeps it.
	grid.clear(SIDE * SQUARE, SIDE * SQUARE)
	for square: int in SQUARES:
		var blocks: PackedByteArray = _blocks(square)
		var from: Vector2i = corner(square) + Vector2i.ONE * Gen3MapGrid.MAP_OFFSET
		for cell: int in SQUARE * SQUARE:
			var word: int = blocks.decode_u16(cell * 2)
			if word & Gen3MapGrid.METATILE_MASK == EXIT and square != way_out:
				word = word & ~Gen3MapGrid.METATILE_MASK | GROUND
			grid.blocks[(from.y + cell / SQUARE) * grid.width + from.x + cell % SQUARE] = word


func fill(draw: Callable) -> void: # `LoadBattlePyramidObjectEventTemplates`; [param draw] answers who stands at a place.
	_draw = draw
	people.clear()
	for place: int in trainers + items:
		people.append(Gen3ObjectEvents.EMPTY_TEMPLATE.duplicate())
	for kind: int in 2:
		var placed: bool = false
		match int(_kind[3 - kind]):
			Places.IN_AND_NEAR_ENTRANCE: placed = _place_in_and_near(kind == 1, entrance)
			Places.IN_AND_NEAR_EXIT: placed = _place_in_and_near(kind == 1, way_out)
			Places.NEAR_ENTRANCE: placed = _place_near(kind == 1, entrance)
			Places.NEAR_EXIT: placed = _place_near(kind == 1, way_out)
		if not placed:
			_place_anywhere(kind == 1)


func _first(balls: bool) -> int:
	return trainers if balls else 0


func _count(balls: bool) -> int:
	return items if balls else trainers


func _place_anywhere(balls: bool) -> void: # Round the squares whose bit is set, then round the others; whoever finds no room after that is left out.
	var start: int = _randoms[2] % SQUARES
	var square: int = start
	var others: bool = false
	for index: int in _count(balls):
		var over: bool = false
		var suits: bool = false # Once one did, a square without room gives way to the next, whatever its bit.
		while not over:
			suits = suits or (_randoms[3] >> square & 1 != 0) != others
			square = (square + 1) % SQUARES
			if square == start:
				over = others
				others = true
			if suits and not over and _place(balls, square, _first(balls) + index):
				break


func _place_in_and_near(balls: bool, square: int) -> bool: # In the square until it is full, then in those beside it.
	var beside: int = 0
	var placed: int = 0
	var full: bool = false
	for index: int in _count(balls):
		var place: int = _first(balls) + index
		if not full:
			full = not _place(balls, square, place)
			placed += int(not full)
		if full:
			var tried: Vector2i = _place_beside(balls, square, beside, place, 0)
			beside = tried.x
			placed += 1
			if tried.y == TRIES:
				break
	return _count(balls) / 2 <= placed


func _place_near(balls: bool, square: int) -> bool: # The tries that fail count over the whole floor.
	var tried := Vector2i.ZERO
	var placed: int = 0
	for index: int in _count(balls):
		tried = _place_beside(balls, square, tried.x, _first(balls) + index, tried.y)
		placed += 1
		if tried.y == TRIES:
			break
	return _count(balls) / 2 <= placed


func _place_beside(balls: bool, square: int, beside: int, place: int, failed: int) -> Vector2i: # Which neighbour is next, and how many had no room.
	if _place(balls, _neighbour(square, beside), place):
		return Vector2i(_after(square, beside), failed)
	while true:
		beside = _after(square, beside)
		failed += 1
		if failed == TRIES or _place(balls, _neighbour(square, beside), place):
			break
	return Vector2i(beside, failed)


func _neighbour(square: int, beside: int) -> int:
	return _borders[square * TRIES + beside]


func _after(square: int, beside: int) -> int:
	return beside + 1 if beside + 1 < TRIES and _neighbour(square, beside + 1) != NO_SQUARE else 0


func _place(balls: bool, square: int, place: int) -> bool: # `TrySetPyramidObjectEventPositionInSquare`: the first of a square's own that nobody has taken yet.
	var own: Array = _data.world_map_events(FIRST_MAP.x, FIRST_MAP.y + squares[square]).get("objects", [])
	var cells: Array = range(SQUARE * SQUARE)
	if _randoms[0] & 1 != 0:
		cells.reverse()
	for cell: int in cells:
		var at := Vector2i(cell % SQUARE, cell / SQUARE)
		var here: Vector2i = corner(square) + at
		for row: Dictionary in own:
			if Vector2i(int(row["x"]), int(row["y"])) == at and (int(row["graphics_id"]) == ITEM_BALL) == balls and not _taken(here, place):
				_settle(row, here, place)
				return true
	return false


func _taken(at: Vector2i, place: int) -> bool:
	return people.slice(0, place).any(func(row: Dictionary) -> bool: return int(row["x"]) == at.x and int(row["y"]) == at.y)


func _settle(row: Dictionary, at: Vector2i, place: int) -> void:
	people[place] = row.duplicate()
	people[place].merge({"x": at.x, "y": at.y, "local_id": place + 1}, true)
	if int(row["graphics_id"]) != ITEM_BALL:
		people[place]["graphics_id"] = _draw.call(place)
