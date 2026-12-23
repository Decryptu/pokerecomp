class_name Gen3RouletteView
extends RefCounted # The roulette's picture: the turning wheel, what moves on it, and the betting grid that slides over it.

const FLASHING: Array[int] = [5, 10, 21, 40, 41, 85, 90, 101, 117, 122, 133, 149, 154, 165] # What `sFlashData_Colors` changes.
const FELT: Array[int] = [0, 81] # The backdrop's two entries.
const RED: int = 0x2898 # `InitRouletteTableData`'s `bgColors`.
const GREEN: int = 0x1A6A
const SPRITE_COLORS: int = 256
const LIT: int = 5 # An icon's five colours, by its row.
const ICON_FIRST: Array[int] = [0, 32, 64, 72, 8, 40, 48, 80, 16, 24, 56, 88] # `sAnim_WheelIcons`.
const ICON_RADIUS: int = 40
const ICON_BOX := Rect2i(2, 0, 32, 37) # What the hardware's doubled box leaves of a turned icon.
const GRID := Vector2i(14, 7)
const GRID_SIZE := Vector2i(16, 13)
const HIGHLIGHTS: int = 208
const FRAMES: Dictionary = {"square": [272, Vector2i(3, 3)], "column": [281, Vector2i(3, 13)], "row": [320, Vector2i(16, 3)]}
const BALL_STILL: int = 12
const SHADOW_SIZE := Vector2i(32, 16)
const DIGITS: int = 4

var grid_x: int = 0
var multiplier_x: int = 0
var lit: int = 0 # The selection whose squares are bright.
var outlined: int = 0 # The one inside the blinking rectangle.
var header: int = 0
var cursor: int = 0
var pay_row: int = 0
var balls_left: int = Gen3RouletteBoard.BALLS
var credit: int = 0
var grid_shown: bool = true
var open_slots: Array[int] = [] # The grid's icons, by the wheel's slots.
var covered: Array[int] = [] # The squares under a ball.
var hidden_slots: Array[int] = [] # The wheel's icons already played.
var _scene_ref: WeakRef
var _scene: Gen3CornerGame:
	get: return _scene_ref.get_ref()
var _assets: Gen3Assets
var _board: Gen3RouletteBoard
var _wheel: Gen3RouletteWheel
var _flash: Gen3PaletteFlash
var _turner: Gen3RouletteTurner


func _init(scene: Gen3CornerGame, assets: Gen3Assets, board: Gen3RouletteBoard, wheel: Gen3RouletteWheel) -> void:
	_scene_ref = weakref(scene)
	_assets = assets
	_board = board
	_wheel = wheel
	_flash = Gen3PaletteFlash.new(_palettes())
	_turner = Gen3RouletteTurner.new(assets, wheel)
	show_icons(0)


func _palettes() -> PackedInt32Array: # The backgrounds' colours, then the hub's and the four kinds of icon's.
	var out := PackedInt32Array()
	out.resize(SPRITE_COLORS + 80)
	var wheel: PackedByteArray = _assets.bytes("palettes")
	for index: int in wheel.size() >> 1:
		out[index] = wheel.decode_u16(index * 2)
	for index: int in FELT:
		out[index] = RED if _board.wager == 1 else GREEN
	var sprites: PackedByteArray = _assets.bytes("ball_palette") + _assets.bytes("wheel_icon_palettes")
	for index: int in sprites.size() >> 1:
		out[SPRITE_COLORS + index] = sprites.decode_u16(index * 2)
	return out


func flash() -> Gen3PaletteFlash:
	return _flash


static func icon_colors(selection: int) -> int: # Where a column's kind of icon keeps its palette.
	return SPRITE_COLORS + (selection % Gen3RouletteBoard.ROW) * 16


func show_icons(square: int) -> void: # `ShowHideGridIcons(FALSE, square)`: the open squares', and [param square]'s though it is taken.
	grid_shown = true
	open_slots.assign(range(Gen3RouletteBoard.SLOTS).filter(func(slot: int) -> bool:
		return _board.slot_flag(slot) & _board.hits == 0 or _board.slot_square(slot) == square))


func hide_icons() -> void:
	grid_shown = false


func show_balls(without: int = -1) -> void: # `ShowHideGridBalls(FALSE, without)`.
	covered.assign(range(_board.landed.size()).filter(func(ball: int) -> bool: return ball != without).map(func(ball: int) -> int: return _board.landed[ball]))


func light(selection: int) -> void: # `DrawGridBackground`.
	lit = selection
	show_icons(0)


func draw(canvas: Gen3Canvas) -> void:
	canvas.draw(_turner.wheel(_flash.base, _flash.shown), Gen3RouletteWheel.CENTER + _wheel.offset - Vector2i.ONE * Gen3RouletteTurner.REACH)
	_draw_icons(canvas)
	_draw_moving(canvas)
	canvas.draw(_grid(lit), GRID * 8 + Vector2i(grid_x, 0))
	if grid_shown:
		_draw_grid_icons(canvas)
	for square: int in covered:
		_put(canvas, "ball", "ball_palette", BALL_STILL, Vector2i(2, 2), _board.cell(square) * 8 + Vector2i(12 + grid_x, 11))
	if cursor != 0:
		_put(canvas, "cursor", "credit_palette", 0, Vector2i(4, 4), (_board.cell(cursor) + Vector2i(2, 2)) * 8)
	_draw_panel(canvas)
	if outlined != 0:
		_draw_outline(canvas)


func _put(canvas: Gen3Canvas, sheet: String, palette: String, first: int, size: Vector2i, at: Vector2i) -> void: # A sprite of [param size] tiles about [param at].
	canvas.draw(_sprite(sheet, palette, first, size), at - size * 4)


func _sprite(sheet: String, palette: String, first: int, size: Vector2i, flips: bool = false) -> Image:
	return _scene.cached([sheet, palette, first, flips], func() -> Image:
		var image: Image = Gen3Canvas.tiles(_assets.bytes(sheet), Gen3Canvas.colors(_assets.bytes(palette)), size.x, first, size.x * size.y)
		return Gen3Canvas.flipped(image) if flips else image)


func _draw_icons(canvas: Gen3Canvas) -> void:
	for slot: int in Gen3RouletteBoard.SLOTS:
		if slot in hidden_slots:
			continue
		var degrees: int = (_wheel.angle + slot * Gen3RouletteWheel.SLOT + Gen3RouletteWheel.SLOT / 2) % 360
		var square: int = _board.slot_square(slot)
		var from: int = icon_colors(square)
		var first: int = from + 1 + (square / Gen3RouletteBoard.ROW - 1) * LIT
		var bright: bool = _flash.shown[first] != _flash.base[first]
		var image: Image = _turner.icon(ICON_FIRST[slot], degrees, _icon_palette(from, bright), bright)
		var at: Vector2i = Gen3RouletteWheel.CENTER + _wheel.offset + _wheel.around(degrees, ICON_RADIUS) - Vector2i.ONE * Gen3RouletteTurner.ICON_REACH
		canvas.draw(image, at + ICON_BOX.position, ICON_BOX)


func _icon_palette(from: int, bright: bool) -> PackedInt32Array:
	var out := PackedInt32Array([0])
	var source: PackedInt32Array = _flash.shown if bright else _flash.base
	for index: int in range(from + 1, from + 16):
		out.append(Gen3FieldVram.rgba(source[index]))
	return out


func _draw_moving(canvas: Gen3Canvas) -> void: # The balls, and Shroomish or Taillow over them.
	var helper: Gen3RouletteHelper = _wheel.helper
	var middle: Vector2i = Gen3RouletteWheel.CENTER + _wheel.offset
	if helper != null and helper.ball_shadow != null and helper.ball_shadow.shown and not helper.ball_shadow.gone:
		_put(canvas, "shadow", "shadow_palette", 0, Vector2i(2, 2), helper.ball_shadow.at + _wheel.offset)
	for ball: Gen3RoulettePart in _wheel.balls:
		if ball.shown:
			_put(canvas, "ball", "ball_palette", ball.anim.image, Vector2i(2, 2), middle + ball.by)
	if helper == null:
		return
	if helper.shadow.shown and not helper.shadow.gone:
		_draw_shadow(canvas, helper)
	if helper.mon.shown and not helper.mon.gone:
		var image: Image = _sprite("helpers", "taillow_palette" if helper.bird else "shroomish_palette", helper.mon.anim.image, Vector2i(4, 4), helper.bird and helper.mon.anim.anim_num & 1 != 0)
		Gen3Scene.centered(canvas, image, helper.mon.at + helper.mon.by)


func _draw_shadow(canvas: Gen3Canvas, helper: Gen3RouletteHelper) -> void:
	var image: Image = _sprite("shadow", "shadow_palette", 4, SHADOW_SIZE / 8)
	if helper.bird:
		var scale: Vector2i = helper.shadow.affine.scale
		if scale != Vector2i(256, 256):
			image = Gen3Canvas.scaled(image, SHADOW_SIZE * scale / 256)
	else:
		image = _scene.thinned("shadow", image, _assets.bytes("shadow_alphas").decode_u16(helper.fade * 2) & 31)
	Gen3Scene.centered(canvas, image, helper.shadow.at)


func _grid(selection: int) -> Image: # BG1 with [param selection]'s squares, and their headers, lit.
	return _scene.cached(["grid", selection], func() -> Image:
		var map: PackedByteArray = _assets.bytes("grid_map")
		var words: PackedByteArray = map.slice(0, HIGHLIGHTS * 2)
		for square: int in _bright(selection):
			var corner: Vector2i = _board.cell(square) - GRID
			for cell: int in 9:
				var from: int = HIGHLIGHTS + _board.highlight(square) * 3 + cell
				words.encode_u16(((corner.y + cell / 3) * GRID_SIZE.x + corner.x + cell % 3) * 2, map.decode_u16(from * 2))
		return _tiles(words, GRID_SIZE))


func _bright(selection: int) -> Array:
	if selection == 0:
		return []
	if selection <= Gen3RouletteBoard.LAST_COLUMN:
		return range(selection, Gen3RouletteBoard.LAST_ROW + selection + 1, Gen3RouletteBoard.ROW)
	return range(selection, selection + Gen3RouletteBoard.ROW) if selection % Gen3RouletteBoard.ROW == 0 else [selection]


func _tiles(words: PackedByteArray, size: Vector2i) -> Image:
	return Gen3Canvas.tilemap(_assets.bytes("grid_tiles"), words, Gen3Canvas.colors(_assets.bytes("palettes")), size)


func _draw_outline(canvas: Gen3Canvas) -> void: # `UpdateGridSelectionRect`, on BG0.
	var whole: bool = outlined <= Gen3RouletteBoard.LAST_COLUMN
	var kind: String = "column" if whole else "row" if outlined % Gen3RouletteBoard.ROW == 0 else "square"
	var image: Image = _scene.cached(["outline", kind], func() -> Image:
		var from: int = FRAMES[kind][0] * 2
		return _tiles(_assets.bytes("grid_map").slice(from), FRAMES[kind][1]))
	canvas.draw(image, _board.cell(outlined) * 8)


func _draw_grid_icons(canvas: Gen3Canvas) -> void:
	for slot: int in open_slots:
		var square: int = _board.slot_square(slot)
		var column: int = square % Gen3RouletteBoard.ROW - 1
		_put(canvas, "grid_icons", "grid_icon_palette", column * 4, Vector2i(2, 2), Vector2i(148 + column * 24 + grid_x, 68 + square / Gen3RouletteBoard.ROW * 24))
	for column: int in Gen3RouletteBoard.LAST_COLUMN:
		_put(canvas, "headers", "grid_icon_palette", column * 32 + (16 if header == column + 1 else 0), Vector2i(4, 4), Vector2i(148 + column * 24 + grid_x, 70))
	for row: int in Gen3RouletteBoard.COLORS:
		_put(canvas, "headers", "grid_icon_palette", 128 + row * 16, Vector2i(4, 4), Vector2i(126 + grid_x, 92 + row * 24))


func _draw_panel(canvas: Gen3Canvas) -> void: # The credit, the balls left and the multiplier.
	_put(canvas, "multiplier", "credit_palette", pay_row * 8, Vector2i(4, 2), Vector2i(120 + multiplier_x, 68))
	var spent: int = 2 if _board.wager == 1 else 0
	for pair: int in Gen3RouletteBoard.BALLS / 2:
		var left: int = clampi(balls_left - pair * 2, 0, 2)
		_put(canvas, "counter", "counter_palette", (0 if left == 2 else spent + 2 - left) * 2, Vector2i(2, 1), Vector2i(192 + pair * 16, 36))
	_put(canvas, "credit", "credit_palette", 0, Vector2i(8, 4), Vector2i(208, 16))
	var digits: String = str(credit)
	for index: int in digits.length():
		_put(canvas, "numbers", "credit_palette", int(digits[index]) * 2, Vector2i(1, 2), Vector2i(196 + (DIGITS - digits.length() + index) * 8, 24))
