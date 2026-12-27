class_name Gen4Sprite
extends Node2D

## A sprite that plays one of its [Gen4Cells]' sequences.

const FORWARD: int = 1 ## `NNSG2dAnimationPlayMode`.
const FORWARD_LOOP: int = 2
const REVERSE: int = 3
const REVERSE_LOOP: int = 4
const SPEED: float = 2.0 ## Of every sprite `Sprite_SetAnimateFlag` sets going, a 30 Hz step being two frames.
const CORNER := Vector2(0.5, 0.5) ## The hardware turns and scales the corners of the pixels, not their middles,
const WITHIN := Vector2(0.015625, 0.015625) ## and shows the texel that begins there.
const PARTS := Vector2(256.0, 256.0) ## It steps through a scaled picture in parts of a texel,
const SHORT := Vector2(0.0001, 0.0001) ## and places its middle on a pixel (`DoAffineTransforme_`), whatever a sum of floats is short of.

var cells: Gen4Cells
var palette: Gen4Palette:
	set(value):
		palette = value
		material = value.material(row, parts) if value != null else null
var row: int = 0: ## Added to the palette number of every object in the cell.
	set(value):
		if row != value:
			row = value
			palette = palette
var parts: Vector2i = Gen4Palette.SOLID: ## `GX_OAM_MODE_XLU` under `G2_SetBlendAlpha`: sixteenths of it and of the backgrounds behind it, without the sprites there.
	set(value):
		if parts != value:
			parts = value
			palette = palette
var sequence: int = 0
var frame: int = 0
var playing: bool = true
var speed: float = 0.0 ## What [method step] advances by, `Sprite_SetAnimSpeed`; a sequence's times are counted in it.
var flip_x: bool = false:
	set(value):
		if flip_x != value:
			flip_x = value
			queue_redraw()
var flip_y: bool = false:
	set(value):
		if flip_y != value:
			flip_y = value
			queue_redraw()
var tilt: int = 0: ## In 65536ths of a turn, besides what the sequence turns it by. Unlike [member Node2D.rotation] it picks the texels the hardware does.
	set(value):
		if tilt != value:
			tilt = value
			queue_redraw()
var upright: bool = false ## Its sequence only moves it: what has no affine mode (`Sprite_SetAffineOverwriteMode`) is neither turned nor scaled.
var enlarged := Vector2.ONE: ## `Sprite_SetAffineScale`: unlike [member Node2D.scale] it takes the texels the hardware does.
	set(value):
		if enlarged != value:
			enlarged = value
			queue_redraw()
var about := Vector2.ZERO: ## What stays in its place then.
	set(value):
		if about != value:
			about = value
			queue_redraw()
var _time: float = 0.0
var _backwards: bool = false
var _textures: Dictionary = {}


func show_cells(resource: Gen4Cells, number: int = 0) -> void:
	cells = resource
	_textures.clear()
	sequence = -1
	play(number)


func change_cells(resource: Gen4Cells) -> void: ## Another picture that goes on in the motion of the last.
	cells = resource
	_textures.clear()
	queue_redraw()


func play(number: int, again: bool = false) -> void: ## `Sprite_SetAnim`; the one already playing goes on unless [param again].
	if number == sequence and not again:
		return
	sequence = number
	playing = true
	_time = 0.0
	_backwards = _mode() >= REVERSE
	frame = _frames().size() - 1 if _backwards else 0
	queue_redraw()


func set_frame(number: int) -> void:
	frame = number
	_time = 0.0
	queue_redraw()


func _mode() -> int:
	return int(cells.sequences[sequence]["mode"]) if cells != null and sequence >= 0 and sequence < cells.sequences.size() else FORWARD


func _frames() -> Array:
	return cells.sequences[sequence]["frames"] if cells != null and sequence >= 0 and sequence < cells.sequences.size() else []


func step() -> void:
	if speed != 0.0:
		advance(speed)


func advance(time: float) -> void: ## `Sprite_UpdateAnim`.
	var list: Array = _frames()
	if not playing or list.is_empty():
		return
	_time += time
	var timeless: int = 0 ## Frames without a time in a row, which go by at once; the hardware would never leave a loop of them.
	while playing and _time >= int(list[frame]["time"]) and timeless < list.size():
		_time -= int(list[frame]["time"])
		timeless = timeless + 1 if int(list[frame]["time"]) == 0 else 0
		_next(list.size())


func _next(count: int) -> void:
	var mode: int = _mode()
	var loop: int = int(cells.sequences[sequence]["loop"])
	var after: int = frame + (-1 if _backwards else 1)
	if after >= loop and after < count and after >= 0:
		frame = after
	elif mode == FORWARD_LOOP:
		frame = loop
		_time = 0.0 # `NNS_G2dResetAnimCtrlState`: what was left of the step is lost.
	elif mode == REVERSE and _backwards or mode == REVERSE_LOOP:
		_backwards = not _backwards
		frame = clampi(frame + (-1 if _backwards else 1), loop, count - 1)
	else:
		playing = false
	queue_redraw()


func finished() -> bool:
	return not playing


func moved() -> Vector2i: ## By what its motion shows it from its place.
	return Vector2i(_current()["x"], _current()["y"])


func middle() -> Vector2: ## Of its picture, from its place.
	var now: Dictionary = _current()
	var image: Image = cells.image(now["cell"])
	return Vector2(now["x"], now["y"]) + (Vector2(cells.offset(now["cell"])) + image.get_size() / 2.0 if image != null else Vector2.ZERO)


func _current() -> Dictionary:
	var list: Array = _frames()
	return list[clampi(frame, 0, list.size() - 1)] if not list.is_empty() else {"cell": maxi(sequence, 0), "x": 0, "y": 0, "turn": 0, "scale_x": 1.0, "scale_y": 1.0}


func _draw() -> void:
	if cells == null:
		return
	var now: Dictionary = _current()
	var cell: int = now["cell"]
	if not _textures.has(cell):
		var image: Image = cells.image(cell)
		_textures[cell] = ImageTexture.create_from_image(image) if image != null else null
	if _textures[cell] == null:
		return
	var size := Vector2(float(now["scale_x"]) * (-1.0 if flip_x else 1.0), float(now["scale_y"]) * (-1.0 if flip_y else 1.0))
	var angle: int = int(now["turn"]) + tilt
	if upright:
		size = size.sign()
		angle = 0
	var turned: bool = angle != 0 or size.abs() != Vector2.ONE
	if angle == 0 and (enlarged != Vector2.ONE or turned):
		var by := Vector2(now["x"], now["y"])
		_draw_enlarged(cell, by, size.sign(), about if not turned else by, enlarged * size.abs())
		return
	draw_set_transform(Vector2(now["x"], now["y"]) + (CORNER if turned else Vector2.ZERO), angle * TAU / 65536.0, size)
	draw_texture(_textures[cell], Vector2(cells.offset(cell)) - (WITHIN if turned else Vector2.ZERO))


func _draw_enlarged(cell: int, by: Vector2, flips: Vector2, still: Vector2, times: Vector2) -> void: ## Each object of the cell is scaled about its own middle.
	for object: Rect2i in cells.objects(cell):
		var way: Vector2 = Vector2(object.size.sign()) * flips # A mirrored one steps through its texels backwards.
		var size: Vector2 = PARTS / (((PARTS * 16.0 / times).round() * way / 16.0).floor() * way)
		object.size = object.size.abs()
		var own: Vector2 = (Vector2(object.position) + object.size / 2.0) * flips
		draw_set_transform((still + (by + own - still) * times + SHORT).floor() - own * size + CORNER - WITHIN / 8.0 * way, 0.0, size * flips)
		draw_texture_rect_region(_textures[cell], object, Rect2i(object.position - cells.offset(cell), object.size))


func flush() -> void: ## For one with colours of its own.
	if palette != null:
		palette.flush()


func paint(canvas: PackedByteArray, extent: Vector2i, offset: Vector2i) -> void: ## Without turning or scaling.
	if cells == null or palette == null or modulate.a == 0.0 or scale == Vector2.ZERO:
		return
	var now: Dictionary = _current()
	var image: Image = cells.image(now["cell"])
	if image == null:
		return
	var corner: Vector2i = cells.offset(now["cell"])
	corner = Vector2i(-corner.x - image.get_width() if flip_x else corner.x, -corner.y - image.get_height() if flip_y else corner.y)
	Gen4Picture.paint_indices(canvas, extent, image, palette, row * Gen4Palette.ROW, offset + Vector2i(position) + Vector2i(now["x"], now["y"]) + corner, flip_x, flip_y, parts)
