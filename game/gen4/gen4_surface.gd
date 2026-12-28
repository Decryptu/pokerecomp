class_name Gen4Surface
extends Node2D

## One of the two 256 by 192 screens: four backgrounds, sprites, and windows of text laid over the
## background they belong to. Nothing is composed by hand while it is shown: [method flush] sends
## what a step changed, and the renderer draws the rest.

const SIZE := Vector2i(256, 192)
const LAYERS: int = 4
const PLANE: int = 100 ## `z_index` a priority is worth; within one, sprites are over backgrounds and background 0 over 3.
const SPRITES: int = 50
const NEAREST: int = 40
const HALF_DOT := Vector2(0.5, 0.5)
const HALF_DARK := Color(7.9 / 255.0, 7.9 / 255.0, 7.9 / 255.0, 0.5) ## Drawn over a picture, `G2_SetBlendBrightness` of -8 to the last of the five bits.
const HALF_LIGHT := Color(247.2 / 255.0, 247.2 / 255.0, 247.2 / 255.0, 0.5) ## The same of 8.

var colours := Gen4Palette.new() ## The backgrounds'.
var sprite_colours := Gen4Palette.new()
var dress: Array[PackedByteArray] = [] ## See [member Gen4Window.dress], for the windows made from here on.
var backdrop: bool = true ## Whether colour 0 fills what nothing covers; off over a 3D scene.
var scene_light: int = 0: ## `G2_SetBlendBrightness` of the 3D scene behind the layers, as [member brightness].
	set(value):
		if scene_light != value:
			scene_light = value
			queue_redraw()
var drawn_brightness: int = 0 ## The one of the picture that is on the screen by now.
var brightness: int = 0: ## `GX_SetMasterBright`, -16 (black) to 16 (white).
	set(value):
		if brightness != value:
			brightness = value
			_shade.queue_redraw()
var _layers: Array[Gen4Layer] = [null, null, null, null]
var _veil: Veil
var _shade := Node2D.new() ## Over everything, a 3D scene included.
var _covered: Array[Rect2i] = []
var _cover := Color.BLACK
var _behind := Color.BLACK ## Colour 0 as it was last drawn.



class Veil:
	extends Node2D

	var shade: Color = HALF_LIGHT:
		set(value):
			shade = value
			queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, SIZE), shade)

	func paint(canvas: PackedByteArray, _extent: Vector2i, _offset: Vector2i) -> void:
		for at: int in canvas.size():
			if at & 3 != 3:
				canvas[at] = int(lerpf(canvas[at], shade.r8, shade.a))


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_shade.z_index = PLANE * 5
	_shade.draw.connect(_draw_shade)
	add_child(_shade)


func _draw() -> void:
	_behind = colours.colour(0)
	if backdrop:
		draw_rect(Rect2(Vector2.ZERO, SIZE), _behind)
	elif scene_light != 0:
		draw_rect(Rect2(Vector2.ZERO, SIZE), _light(scene_light))


static func _light(sixteenths: int) -> Color:
	return Color(Color.WHITE if sixteenths > 0 else Color.BLACK, absi(sixteenths) / 16.0)


func cover(parts: Array[Rect2i], colour: Color = Color.BLACK) -> void: ## Hides [param parts] of the screen, all that is on it and behind it: a [Gen4Wipe] on its way. None shows it whole again.
	if parts != _covered or colour != _cover:
		_covered = parts
		_cover = colour
		_shade.queue_redraw()


func _draw_shade() -> void:
	drawn_brightness = brightness
	if brightness != 0:
		_shade.draw_rect(Rect2(Vector2.ZERO, SIZE), _light(brightness))
	for part: Rect2i in _covered:
		_shade.draw_rect(Rect2(part), _cover)


func clear() -> void: ## Everything a page put here, for the next one.
	for child: Node in get_children():
		if child != _shade:
			remove_child(child)
			child.queue_free()
	_layers = [null, null, null, null]
	_veil = null
	colours = Gen4Palette.new()
	sprite_colours = Gen4Palette.new()
	queue_redraw()


func layer(number: int) -> Gen4Layer: ## A background, made the first time with its number as its priority.
	if _layers[number] == null:
		var out := Gen4Layer.new()
		out.palette = colours
		out.z_index = plane(number, LAYERS - 1 - number)
		_layers[number] = out
		add_child(out)
	return _layers[number]


func drop(number: int) -> void: ## Background [param number] with its windows; the next [method layer] starts afresh.
	if _layers[number] != null:
		remove_child(_layers[number])
		_layers[number].queue_free()
		_layers[number] = null


## `G2_SetBlendBrightness`, of 8 without a [param shade], on all that is behind background [param priority], where a menu opens.
func veil(on: bool, priority: int = 0, shade: Color = HALF_LIGHT) -> void:
	if _veil == null:
		_veil = Veil.new()
		add_child(_veil)
	_veil.z_index = plane(priority, 0) - 1
	_veil.shade = shade
	_veil.visible = on


static func plane(priority: int, within: int) -> int:
	return (LAYERS - 1 - priority) * PLANE + within * 10


static func depth(priority: int, order: int) -> int: ## A sprite's `z_index`; a lower [param order] is nearer.
	return plane(priority, 0) + SPRITES + maxi(NEAREST - order, NEAREST - SPRITES)


func set_priority(number: int, priority: int) -> void:
	layer(number).z_index = plane(priority, LAYERS - 1 - number)


func window(number: int, area: Rect2i, row: int = -1) -> Gen4Window: ## [param area] in tiles, over background [param number]. A window without a [param row] of the screen's colours has the text palette of its own.
	var out := Gen4Window.new(area.size)
	out.position = area.position * Nds2d.TILE
	out.row = maxi(row, 0)
	out.palette = colours if row >= 0 else Gen4Palette.new(Gen4Palette.ROW)
	out.z_index = 1
	out.dress = dress
	layer(number).add_child(out)
	return out


func sprite(cells: Gen4Cells, sequence: int, at: Vector2i, priority: int = 0, order: int = 0) -> Gen4Sprite: ## A lower [param order] is nearer.
	var out := Gen4Sprite.new()
	out.palette = sprite_colours
	out.position = at
	out.z_index = depth(priority, order)
	add_child(out)
	out.show_cells(cells, sequence)
	return out


func stretch(number: int, by: Vector2, about: Vector2 = Vector2(SIZE) / 2.0) -> void: ## `Bg_SetAffineParams` without turning: background [param number] and its windows, [param about] staying in place.
	var back: Vector2 = (Vector2.ONE * NdsFixed.ONE / by).round()
	_lay(number, Vector2(back.x, 0.0), Vector2(0.0, back.y), about)


## `BG_AFFINE_UPDATE_SET_ROTATION`, clockwise, with the background's [param about] at [param there] on the screen.
func turn(number: int, degrees: int, about: Vector2 = Vector2(SIZE) / 2.0, there: Vector2 = about) -> void:
	var angle: int = 0xffff * posmod(degrees, 360) / 360
	var side := Vector2(NdsFixed.cosine(angle), NdsFixed.sine(angle))
	_lay(number, side, Vector2(-side.y, side.x), about, there)


func _lay(number: int, across: Vector2, down: Vector2, about: Vector2, there: Vector2 = about) -> void: ## `G2_SetBG3Affine`: from screen to background, the matrix in 4096ths and the registers in 256ths.
	var from: Vector2 = ((about * NdsFixed.ONE - Vector2(across.dot(there), down.dot(there))) / 16.0).floor() + HALF_DOT
	across = (across / 16.0).floor()
	down = (down / 16.0).floor()
	var back := Transform2D(Vector2(across.x, down.x), Vector2(across.y, down.y), from - Vector2(across.dot(HALF_DOT), down.dot(HALF_DOT)))
	layer(number).transform = back.affine_inverse().scaled_local(Vector2.ONE * 256.0) if about != there or across != Vector2(256.0, 0.0) or down != Vector2(0.0, 256.0) else Transform2D.IDENTITY


func step_sprites() -> void:
	for child: Node in get_children():
		if child is Gen4Sprite:
			(child as Gen4Sprite).step()


func flush() -> void:
	if backdrop and colours.colour(0) != _behind:
		queue_redraw()
	colours.flush()
	sprite_colours.flush()
	for child: Node in get_children():
		if child.has_method(&"flush"):
			child.call(&"flush")
		if child is Gen4Layer:
			for window: Node in child.get_children():
				window.call(&"flush")


func picture() -> Image: ## The screen composed in software, for tests and captures without a renderer.
	var canvas := PackedByteArray()
	canvas.resize(SIZE.x * SIZE.y * 4)
	if backdrop:
		for at: int in range(0, canvas.size(), 4):
			canvas.encode_u32(at, colours.bytes.decode_u32(0))
	var shown: Array = get_children().filter(func(child: Node) -> bool: return child.has_method(&"paint") and (child as Node2D).visible)
	var order: Dictionary = {}
	for index: int in shown.size():
		order[shown[index]] = Vector2i((shown[index] as Node2D).z_index, index)
	shown.sort_custom(func(a: Node, b: Node) -> bool: return order[a] < order[b])
	for child: Node in shown:
		if child is Gen4Layer:
			_paint_layer(child, canvas)
		else:
			child.call(&"paint", canvas, SIZE, Vector2i.ZERO)
	if brightness != 0:
		var goal: int = 255 if brightness > 0 else 0
		for at: int in canvas.size():
			if at & 3 != 3:
				canvas[at] += (goal - canvas[at]) * absi(brightness) / 16
	var out: Image = Image.create_from_data(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8, canvas)
	for part: Rect2i in _covered:
		out.fill_rect(part, _cover)
	return out


func _paint_layer(drawn: Gen4Layer, canvas: PackedByteArray) -> void:
	var flat: bool = drawn.transform == Transform2D.IDENTITY
	var onto: PackedByteArray = canvas
	if not flat:
		onto = PackedByteArray()
		onto.resize(canvas.size())
	drawn.paint(onto, SIZE, -Vector2i(drawn.position))
	for child: Node in drawn.get_children():
		if (child as Node2D).visible:
			child.call(&"paint", onto, SIZE, Vector2i.ZERO)
	if flat:
		return
	var back: Transform2D = drawn.transform.affine_inverse()
	for y: int in SIZE.y:
		for x: int in SIZE.x:
			var from := Vector2i((back * Vector2(x + 0.5, y + 0.5)).floor())
			if Rect2i(Vector2i.ZERO, SIZE).has_point(from) and onto[(from.y * SIZE.x + from.x) * 4 + 3] != 0:
				canvas.encode_u32((y * SIZE.x + x) * 4, onto.decode_u32((from.y * SIZE.x + from.x) * 4))
