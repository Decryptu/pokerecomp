class_name Gen4TransitionJohto
extends Gen4TransitionEffect

## HeartGold and SoulSilver's own ways into a battle (overlays 118 and 120): with a wild Pokémon, by
## the ground and by whether it is the stronger, with the Red of Mt. Silver, and behind closing doors.

enum Kind { STRONG_GRASS, GRASS, STRONG_WATER, WATER, STRONG_CAVE, CAVE, DOORS = 45, RED }
const WAVES: Array[int] = [160, 161, 162] ## Palette, tiles and map, here and below.
const BUBBLES: Array[int] = [160, 164, 165]
const DOOR: Array[int] = [166, 167, 168]
const BALL: Array[int] = [10, 12, 11]
const BALL_COLOURS: int = 1
const CELL: int = 32
const ACROSS: int = 8 ## The cells the screen goes dark by.
const DOWN: int = 6
const OPENING: int = 4 ## Frames a cell takes.
const WAVES_LEFT: int = 320 ## Lines the water rises.
const SWAY: int = 0xFFFF * 15 / 360
const FAR: float = 128.0 ## How far a door is from its place when it is out of the picture.
const DOOR_SEAM: int = 384


func play(kind: int) -> void:
	await ticked
	var colour: int = WHITE if kind in [Kind.STRONG_GRASS, Kind.STRONG_WATER, Kind.STRONG_CAVE] else DARK
	match kind:
		Kind.STRONG_GRASS:
			await _close_cells(colour, _rows(true), false)
		Kind.GRASS:
			await _close_cells(colour, _rows(false), false)
		Kind.STRONG_CAVE:
			await _close_cells(colour, _diagonals(true), true)
		Kind.CAVE:
			await _close_cells(colour, _diagonals(false), true)
		Kind.STRONG_WATER, Kind.WATER:
			await _water(colour)
		Kind.DOORS:
			await _doors()
		Kind.RED:
			await _scattered()
	await ticked


static func _rows(rightwards: bool) -> Array[Vector2i]: ## To and fro from the top down, and the same turned round from the bottom up (`ov120_0226032C`, `ov120_022602FC`).
	var out: Array[Vector2i] = []
	for index: int in ACROSS * DOWN / 2:
		var column: int = index % ACROSS if (index / ACROSS % 2 == 0) == rightwards else ACROSS - 1 - index % ACROSS
		var cell: int = index / ACROSS * ACROSS + column
		out.append(Vector2i(cell, ACROSS * DOWN - 1 - cell))
	return out


static func _diagonals(from_top: bool) -> Array[Vector2i]: ## Every other one, and those between at the same time (`ov120_02260314`, `ov120_022602E4`).
	var out: Array[Vector2i] = []
	var even: Array[int] = _along(0)
	var odd: Array[int] = _along(1)
	for index: int in even.size():
		var pair := Vector2i(even[index], odd[index])
		out.append(pair if from_top else Vector2i.ONE * (ACROSS * DOWN - 1) - pair)
	return out


static func _along(first: int) -> Array[int]:
	var out: Array[int] = []
	for sum: int in range(first, ACROSS + DOWN - 1, 2):
		for y: int in DOWN:
			if sum - y >= 0 and sum - y < ACROSS:
				out.append(y * ACROSS + sum - y)
	return out


func _close_cells(colour: int, pairs: Array[Vector2i], both_ways: bool) -> void: ## Two more go dark in each frame, from their middles on.
	await after_flash(colour, colour)
	await ticked
	for frame: int in pairs.size() + OPENING:
		await ticked
		var parts: Array[Rect2i] = []
		for index: int in mini(frame + 1, pairs.size()):
			var wide: int = CELL * mini(frame - index, OPENING) / OPENING
			for cell: int in [pairs[index].x, pairs[index].y]:
				var part := Rect2i(cell % ACROSS * CELL, cell / ACROSS * CELL, CELL, CELL)
				parts.append(part.grow_individual((wide - CELL) / 2, (wide - CELL) / 2 if both_ways else 0, (wide - CELL) / 2, (wide - CELL) / 2 if both_ways else 0))
		curtain.shape(parts)


func _scattered() -> void: ## A ball stays while the screen goes dark around it, a block at a time.
	sprite(BALL, BALL_COLOURS, Vector2(Gen4Surface.SIZE) / 2.0, true, 0, 1, 16)
	await after_flash(DARK, DARK)
	await wait(2)
	var cells: Array = range(ACROSS * DOWN)
	cells.shuffle()
	for cell: int in cells:
		await ticked
		curtain.fill(Rect2i(cell % ACROSS * CELL, cell / ACROSS * CELL, CELL, CELL))
	await ticked


func _water(colour: int) -> void: ## Bubbles rise, and the water after them.
	var nearest: int = Gen4Surface.plane(0, 0) + Gen4Surface.SPRITES
	var bubbles: Gen4Layer = backdrop(BUBBLES, nearest, Vector2i(32, 64))
	var waves: Gen4Layer = backdrop(WAVES, nearest + 1, Vector2i(32, 64))
	await wait(4)
	await after_flash(colour, colour)
	await ticked
	wave(10, 3, false, 400)
	_rise(bubbles, Gen4Tween.curved(0.0, WAVES_LEFT, 8.0, 30), SWAY)
	await wait(11)
	await _rise(waves, Gen4Tween.curved(0.0, WAVES_LEFT, 0.0, 18), 0)
	await ticked


func _rise(what: Gen4Layer, up: Gen4Tween, sway: int) -> void:
	var angle: Array[int] = [0]
	what.visible = true
	await beside([up], func() -> void:
		what.scroll = Vector2i(NdsFixed.sine(angle[0]) * 16 >> NdsFixed.SHIFT, up.value >> NdsFixed.SHIFT)
		angle[0] = (angle[0] + sway) & 0xFFFF)


func _doors() -> void: ## They shut on the field, and open again on nothing.
	var left: Gen4Layer = backdrop(DOOR, Gen4Surface.plane(0, 2), Vector2i(64, 32))
	var right: Gen4Layer = backdrop(DOOR, Gen4Surface.plane(0, 0), Vector2i(64, 32))
	_turn_round(right)
	await after_flash(DARK, DARK)
	await ticked
	var place: Callable = func(off: int) -> void:
		left.scroll.x = off
		right.scroll.x = DOOR_SEAM - off
	place.call(int(FAR))
	left.visible = true
	right.visible = true
	var shut: Gen4Tween = Gen4Tween.curved(FAR, 0.0, 5.0, 18)
	await follow([shut], func() -> void: place.call(shut.value >> NdsFixed.SHIFT))
	await wait(7)
	veil(Color.BLACK)
	await ticked
	var open: Gen4Tween = Gen4Tween.curved(0.0, FAR, 5.0, 18)
	await follow([open], func() -> void: place.call(open.value >> NdsFixed.SHIFT))


## `ov01_021F0500` turns 24 rows of 16 tiles round where the map has 32 in a row: the lower half of
## the door stays as it is.
func _turn_round(door: Gen4Layer) -> void:
	for y: int in DOWN * 2:
		for half: int in 2:
			var row: PackedInt32Array = door.entries.slice(y * door.size.x + half * 16, y * door.size.x + half * 16 + 16)
			for x: int in 16:
				door.put_entry(half * 16 + x, y, row[15 - x] ^ 0x400)
