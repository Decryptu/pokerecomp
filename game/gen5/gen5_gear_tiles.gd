class_name Gen5GearTiles
extends Gen5GearView
## The C-Gear of Black and White: a board of tiles, which its owner may paint in the colours of the three connections.

enum Wave { EMPTY, WAITS, COMES, PASSES, GONE }
const NEXT: Dictionary[Wave, Wave] = {Wave.EMPTY: Wave.PASSES, Wave.WAITS: Wave.COMES}
const BOARD: int = 0 ## Backgrounds.
const FRAME: int = 1
const GROUND: int = 2
const PRIORITIES: Array[int] = [2, 1, 3]
const FRAME_MIX := Vector2i(9, 16)
const COLOURS: Array[int] = [13, 6]
const SPRITE_COLOURS: Array[int] = [19, 12]
const BRIGHT_COLOURS: int = 23
const BRIGHT_FROM: int = 11
const TILES: Array[int] = [14, 7] ## Of the first look, each with four more behind.
const FRAME_MAP: int = 1
const GROUND_MAP: int = 2
const SPRITES: Array[int] = [22, 21, 20]
const SPRITE_PLANE: int = 2
const TILE: int = 4 ## Tiles across and down.
const SHEET: int = 32
const PICTURES: Array[int] = [0x18, 0x0C, 0x10, 0x14, 0x18]
const DIM_ROW: int = 6 ## Of the colours, for a tile of no kind; the others are brighter towards the middle.
const LEVELS: int = 5
const TOPS: Array[int] = [6, 4] ## Of the even and the odd columns.
const LAMP_ROWS: int = 5
const LAMP_AT: Array[int] = [15, 7, 11] ## In each of these rows.
const LIT: int = 0x3E ## The rows of the background that are shaded,
const WAITING: int = 0xFBEE ## and those of the sprites while it is off.
const DIGITS: Array[Vector2i] = [Vector2i(1, 0x20), Vector2i(2, 0x26), Vector2i(3, 0x2A), Vector2i(4, 0x2F), Vector2i(5, 0x35)] ## The clock's motions and where they are.
const TOP: int = 0x16
const LOW: int = 0xAA
const BATTERY := Vector2i(6, 0xB2)
const NAME := Vector2i(17, 0x80)
const HELP := Vector2i(37, 0xC6)
const PAINT := Vector2i(14, 0xAE)
const SWITCH := Vector2i(38, 0xDE)
const LOG_FRAME := Vector2i(40, 0x68)
const LOG := Vector2i(39, 0x68)
const RADAR := Vector2i(16, 0x22)
const MARKS: Dictionary[Gen5Gear.Kind, int] = {Gen5Gear.Kind.INFRARED: 8, Gen5Gear.Kind.WIRELESS: 9, Gen5Gear.Kind.ONLINE: 10}
const RIPPLE: int = 10 ## With the kind added, the motion that spreads from tile to tile.
const RIPPLES: int = 16
const LETTERS: int = 18 ## The first of as many that write the name as it starts.
const FAST: float = 2.0
const FLICKERS: Dictionary[StringName, int] = {&"log": 0x1C0, &"radar": 0x200}
const FLICKER: int = 9
const AREAS: Dictionary[StringName, Rect2i] = {
	&"paint": Rect2i(0xA6, 0xA2, 16, 16), &"help": Rect2i(0xBE, 0xA2, 16, 16), &"log": Rect2i(0x40, 0xA2, 80, 16), &"radar": Rect2i(0x1A, 0xA2, 16, 16),
	&"skin": Rect2i(0x60, 0x0E, 64, 16), POWER: Rect2i(0xD6, 0xA2, 16, 16), &"board": Rect2i(0, 0x20, 256, 128),
}
const WISHES: Dictionary[Gen5Gear.Kind, StringName] = {Gen5Gear.Kind.INFRARED: &"infrared", Gen5Gear.Kind.WIRELESS: &"wireless", Gen5Gear.Kind.ONLINE: &"online"}
const COMES: int = 31 * 4 ## Bytes of the first table: when, column, row, pace.
const COMES_LAST: int = 4
const GOES_LAST: int = 126

var _tiles: Dictionary[Vector2i, Dictionary] = {} ## Those that change now.
var _cells: Gen4Cells
var _own: PackedByteArray ## The colours without any shade.
var _sprites_own: PackedByteArray
var _sprites: Dictionary[StringName, Gen4Sprite] = {}
var _digits: Array[Gen4Sprite] = []
var _marks: Dictionary[Gen5Gear.Kind, Gen4Sprite] = {}
var _painting: bool = false
var _ripple_from := Vector2i.ZERO


func _build() -> void:
	var surface: Gen4Surface = page.bottom
	_own = Nds2d.palette(page.files.unpacked(ARCHIVE, COLOURS[_girl]))
	_bright = Nds2d.palette(page.files.unpacked(ARCHIVE, BRIGHT_COLOURS))
	_sprites_own = Nds2d.palette(page.files.unpacked(ARCHIVE, SPRITE_COLOURS[_girl]))
	if not gear.on:
		_own = _darkened(_own, LIT)
		_sprites_own = _darkened(_sprites_own, WAITING)
	surface.colours.put(_own)
	surface.sprite_colours.put(_sprites_own)
	for number: int in PRIORITIES.size():
		surface.set_priority(number, PRIORITIES[number])
	surface.layer(FRAME).mix(FRAME_MIX.x, FRAME_MIX.y)
	_dress()
	_cells = Gen4Cells.open(page.files, ARCHIVE, SPRITES[0], SPRITES[1], SPRITES[2])
	_place_sprites()


func _darkened(colours: PackedByteArray, rows: int) -> PackedByteArray:
	var out := Gen4Palette.new()
	out.put(colours)
	_blend(out, colours, rows, SHADE)
	return out.bytes


func _blend(into: Gen4Palette, from: PackedByteArray, rows: int, sixteenths: int, towards: Color = dark_colour()) -> void:
	for row: int in 16:
		if rows >> row & 1:
			into.blend(row * Gen4Palette.ROW, Gen4Palette.ROW, towards, sixteenths, from)


func _dress() -> void:
	for number: int in PRIORITIES.size():
		page.bottom.layer(number).load_tiles(page.files, ARCHIVE, TILES[_girl] + gear.skin)
	page.bottom.layer(FRAME).load_map(page.files, ARCHIVE, FRAME_MAP)
	page.bottom.layer(GROUND).load_map(page.files, ARCHIVE, GROUND_MAP)
	_draw_board(starts)


func _draw_board(empty: bool = false) -> void:
	for column: int in Gen5Gear.COLUMNS:
		for row: int in Gen5Gear.ROWS:
			if Gen5Gear.has(Vector2i(column, row)):
				_draw_tile(Vector2i(column, row), Gen5Gear.Kind.NONE if empty else gear.kind(Vector2i(column, row)))


static func corner(cell: Vector2i) -> Vector2i: ## In tiles.
	return Vector2i(cell.x * TILE - TILE / 2, cell.y * TILE + TOPS[cell.x % 2])


func _level(cell: Vector2i, kind: Gen5Gear.Kind) -> int: ## How bright it is once it rests, 0 to 4.
	if kind == Gen5Gear.Kind.NONE:
		return 0
	return LEVELS - 1 if gear.on and gear.at(cell) & Gen5Gear.MARKED else LEVELS - 1 - absi(cell.x - Gen5Gear.COLUMNS / 2)


func _colour_row(kind: Gen5Gear.Kind, level: int) -> int:
	return (DIM_ROW if kind == Gen5Gear.Kind.NONE else LEVELS) - level


func _draw_tile(cell: Vector2i, kind: Gen5Gear.Kind) -> void:
	_paint_tile(cell, PICTURES[kind], _colour_row(kind, _level(cell, kind)))


func _paint_tile(cell: Vector2i, picture: int, row: int) -> void:
	var at: Vector2i = corner(cell)
	for index: int in TILE * TILE:
		var spot: Vector2i = at + Vector2i(index % TILE, index / TILE)
		if spot.x >= 0 and spot.x < SHEET:
			page.bottom.layer(BOARD).put_entry(spot.x, spot.y, picture + index % TILE + index / TILE * SHEET | row << 12)


func _place_sprites() -> void:
	for digit: Vector2i in DIGITS:
		_digits.append(_put(digit, TOP))
	_sprites = {&"battery": _put(BATTERY, TOP), &"name": _put(NAME, TOP), POWER: _put(SWITCH, LOW)}
	_sprites[&"battery"].set_frame(1)
	if gear.on:
		_sprites.merge({&"help": _put(HELP, LOW), &"paint": _put(PAINT, LOW), &"log_frame": _put(LOG_FRAME, LOW), &"log": _put(LOG, LOW, LOW), &"radar": _put(RADAR, LOW)})
		_show_painting()
		for kind: Gen5Gear.Kind in MARKS:
			_marks[kind] = _put(Vector2i(MARKS[kind], 0), 0)
			_marks[kind].speed = Gen4Sprite.SPEED
		_place_marks(not starts)


func _put(what: Vector2i, y: int, order: int = 0) -> Gen4Sprite:
	var sprite: Gen4Sprite = page.bottom.sprite(_cells, what.x, Vector2i(what.y, y), SPRITE_PLANE, order)
	sprite.visible = not starts
	return sprite


func _place_marks(shown: bool = true) -> void:
	for kind: Gen5Gear.Kind in _marks:
		var cell: Vector2i = gear.marked(kind)
		_marks[kind].visible = shown and cell != Gen5Gear.NOWHERE
		if cell != Gen5Gear.NOWHERE:
			_marks[kind].position = corner(cell) * Nds2d.TILE + Vector2i(16, 15)
			_marks[kind].z_index = Gen4Surface.depth(SPRITE_PLANE, corner(cell).x + TILE)


func _show_painting() -> void:
	var icon: Gen4Sprite = _sprites[&"paint"]
	icon.set_frame(0 if _painting else 1)
	icon.speed = FAST if _painting else 0.0


func _shade() -> void:
	var colours: Gen4Palette = page.bottom.colours
	colours.put(_own)
	_blend(colours, _own, LIT, shaded())
	_shade_sprites(shaded())


func _shade_sprites(level: int) -> void:
	_blend(page.bottom.sprite_colours, _sprites_own, 0xFFFF, level)


func _lights_at() -> int:
	return 0x51


func _light(lamp: int, part: int) -> void:
	for row: int in LAMP_ROWS:
		var at: int = (row + 1) * Gen4Palette.ROW + LAMP_AT[lamp]
		var bright: int = (LAMP_COLOURS + lamp) * Gen4Palette.ROW + BRIGHT_FROM + row
		page.bottom.colours.set_colour(at, between(_colour(_own, at), _colour(_bright, bright), part))


static func _colour(from: PackedByteArray, at: int) -> Color:
	return Color8(from[at * 4], from[at * 4 + 1], from[at * 4 + 2])


func _tick(time: Dictionary) -> void:
	_digits[0].set_frame(int(time["hour"]) / 10)
	_digits[0].visible = int(time["hour"]) >= 10
	_digits[1].set_frame(int(time["hour"]) % 10)
	_digits[2].set_frame(int(time["second"]) & 1)
	_digits[3].set_frame(int(time["minute"]) / 10)
	_digits[4].set_frame(int(time["minute"]) % 10)


# Touches.


func _touch(pad: Gen4Pad) -> void:
	if not pad.touched:
		return
	for name: StringName in AREAS:
		if AREAS[name].has_point(pad.touch) and (gear.on or name == POWER):
			_press(name, pad.touch)
			return


func _press(name: StringName, at: Vector2i) -> void:
	match name:
		&"board":
			_press_board(Vector2i((at.x / Nds2d.TILE + TILE / 2) / TILE, 0), at.y / Nds2d.TILE)
		&"paint":
			_painting = not _painting
			_show_painting()
			page.sound(TOUCHED)
		&"skin":
			gear.skin += 1
			_dress()
			page.sound(TOUCHED)
		_:
			answer(name)


func _press_board(cell: Vector2i, line: int) -> void:
	line -= TOPS[cell.x % 2]
	cell.y = line / TILE
	if line < 0 or not Gen5Gear.has(cell):
		return
	var kind: Gen5Gear.Kind = gear.kind(cell)
	if not _painting:
		if WISHES.has(kind):
			_ripple_from = cell
			answer(WISHES[kind], OPENS)
	elif kind == Gen5Gear.Kind.GREEN or gear.cells(kind).size() > 1:
		gear.put(cell, ((kind + 1) % PICTURES.size()) as Gen5Gear.Kind)
		_place_marks()
		_draw_board()
		page.sound(TOUCHED)


func _show_touch(what: StringName) -> void:
	if WISHES.values().has(what):
		await _ripple(gear.kind(_ripple_from))
	elif FLICKERS.has(what):
		await _flicker(FLICKERS[what])
	else:
		var icon: Gen4Sprite = _sprites[what]
		icon.play(icon.sequence, true)
		icon.speed = FAST
		await _clock.until(icon.finished)


func _flicker(rows: int) -> void: ## In time with the help button's motion.
	var beat: Gen4Sprite = _put(HELP, LOW)
	beat.visible = false
	beat.speed = FAST
	while not beat.finished():
		_shade_sprites(0)
		_blend(page.bottom.sprite_colours, _sprites_own, rows, FLICKER if beat.frame % 2 == 1 else 0, Color.BLACK)
		await _clock.stepped
	Gen4Talk.drop(beat)


func _ripple(kind: Gen5Gear.Kind) -> void: ## From the touched tile over all of its kind; the others only hand it on.
	var board: Array[Vector2i] = []
	var states: Dictionary[Vector2i, Wave] = {}
	for index: int in Gen5Gear.COLUMNS * Gen5Gear.ROWS:
		board.append(Vector2i(index % Gen5Gear.COLUMNS, index / Gen5Gear.COLUMNS))
		states[board[index]] = Wave.WAITS if gear.kind(board[index]) == kind else Wave.EMPTY
	states[_ripple_from] = Wave.COMES
	for step: int in RIPPLES:
		for cell: Vector2i in board:
			if states[cell] == Wave.COMES:
				_spread(cell, kind)
				states[cell] = Wave.PASSES
		for cell: Vector2i in board:
			if states[cell] == Wave.PASSES:
				states[cell] = Wave.GONE
				for beside: Vector2i in neighbours(cell):
					states[beside] = NEXT.get(states[beside], states[beside])
		await _clock.stepped


static func neighbours(cell: Vector2i) -> Array[Vector2i]:
	var lower: int = cell.x % 2
	var out: Array[Vector2i] = [
		cell + Vector2i(0, -1), cell + Vector2i(0, 1), cell + Vector2i(1, lower), cell + Vector2i(1, lower - 1), cell + Vector2i(-1, lower), cell + Vector2i(-1, lower - 1),
	]
	return out.filter(func(beside: Vector2i) -> bool: return Rect2i(0, 0, Gen5Gear.COLUMNS, Gen5Gear.ROWS).has_point(beside))


func _spread(cell: Vector2i, kind: Gen5Gear.Kind) -> void:
	var sprite: Gen4Sprite = page.bottom.sprite(_cells, RIPPLE + kind, corner(cell) * Nds2d.TILE + Vector2i(16, 16), SPRITE_PLANE)
	sprite.speed = Gen4Sprite.SPEED


# How it starts.


func _open() -> void:
	await _clock.until(seen)
	var letters: Array[Gen4Sprite] = []
	for index: int in LETTERS:
		letters.append(page.bottom.sprite(_cells, LETTERS + index, Vector2i(128, 96), SPRITE_PLANE))
		letters[index].speed = FAST
	await _clock.until(func() -> bool: return letters.all(func(letter: Gen4Sprite) -> bool: return letter.finished()))
	for step: int in 8:
		_shade_sprites(step / 2 * 2)
		await _clock.stepped
	for letter: Gen4Sprite in letters:
		Gen4Talk.drop(letter)
	_shade_sprites(16)
	await _flash_tiles()
	await _clock.steps(8)
	_draw_board(true)
	await _clock.steps(8)
	for sprite: Gen4Sprite in _digits + _sprites.values():
		sprite.visible = true
	_tick(now.call())
	comes = true
	await _bring_tiles()
	starts = false


func _flash_tiles() -> void:
	var rows: PackedByteArray = Gen5Tables.of(page.files, &"gear_tiles").slice(COMES)
	for step: int in GOES_LAST + 1:
		_start_tiles(rows, step, func(cell: Vector2i) -> Dictionary: return {"kind": Gen5Gear.Kind.GREEN, "stop": 0, "tick": 0, "cell": cell})
		_step_tiles()
		await _clock.stepped
	while _step_tiles():
		await _clock.stepped


func _bring_tiles() -> void:
	for cell: Vector2i in _all_cells():
		_begin_tile({"kind": Gen5Gear.Kind.GREEN, "stop": LEVELS - 1, "tick": 0, "cell": cell, "pace": 2})
	while _step_tiles():
		await _clock.stepped
	var rows: PackedByteArray = Gen5Tables.of(page.files, &"gear_tiles").slice(0, COMES)
	for step: int in COMES_LAST + 1:
		_start_tiles(rows, step, _coming_tile)
		_step_tiles()
		await _clock.stepped
	_place_marks()
	var level: int = 16
	while _step_tiles() or level > 0:
		level = maxi(level - 1, 0)
		_shade_sprites(ceili(level / 2.0) * 2)
		await _clock.stepped


func _all_cells() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for column: int in Gen5Gear.COLUMNS:
		for row: int in Gen5Gear.ROWS:
			if Gen5Gear.has(Vector2i(column, row)):
				out.append(Vector2i(column, row))
	return out


func _coming_tile(cell: Vector2i) -> Dictionary:
	var kind: Gen5Gear.Kind = gear.kind(cell)
	return {"kind": kind, "stop": _level(cell, kind), "tick": -1, "cell": cell}


func _start_tiles(rows: PackedByteArray, step: int, made: Callable) -> void:
	for at: int in range(0, rows.size() - 3, 4):
		if rows[at] == step:
			_begin_tile((made.call(Vector2i(rows[at + 1], rows[at + 2])) as Dictionary).merged({"pace": rows[at + 3]}))


func _begin_tile(tile: Dictionary) -> void: ## It grows brighter and then fades to where it stops; a tick below 0 is one that only fades.
	var fades: bool = tile["tick"] < 0
	if fades:
		tile["tick"] = int(tile["pace"]) * LEVELS
	_tiles[tile["cell"]] = tile
	_paint_tile(tile["cell"], PICTURES[tile["kind"]], _colour_row(tile["kind"], LEVELS - 1 if fades else 0))


func _step_tiles() -> bool: ## Whether any still changes.
	for cell: Vector2i in _tiles.keys():
		var tile: Dictionary = _tiles[cell]
		tile["tick"] += 1
		var level: int = int(tile["tick"]) / int(tile["pace"])
		if level >= LEVELS:
			level = LEVELS * 2 - 1 - level
			if level <= int(tile["stop"]):
				_tiles.erase(cell)
		_paint_tile(cell, PICTURES[tile["kind"]], _colour_row(tile["kind"], level))
	return not _tiles.is_empty()
