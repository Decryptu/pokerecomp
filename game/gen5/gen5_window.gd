class_name Gen5Window
extends Gen4Window

## A window of text with one of Generation 5's frames around it, from the `winframe` archive, and
## the arrow that bobs in its corner while a press is waited for.

enum Edge { TALK, SPIKY, BUMPY, SYSTEM, LIST, SIGN }
const FRAMES: Dictionary[Edge, Vector2i] = { ## The members with the tiles and the colours, as the sequels number them.
	Edge.TALK: Vector2i(5, 0), Edge.SPIKY: Vector2i(5, 0), Edge.BUMPY: Vector2i(5, 0), Edge.SYSTEM: Vector2i(8, 3), Edge.LIST: Vector2i(9, 3),
	Edge.SIGN: Vector2i(6, 1),
}
const EXTRA_MEMBER: int = 7 ## The first pair has one more here.
const BALLOONS: Dictionary[Edge, Array] = { ## Corner, along the top and the side, the tiles next to a corner, and the gap for the tail.
	Edge.TALK: [1, 3, 4, 3, 4, 2], Edge.SPIKY: [9, 6, 7, 10, 11, 8], Edge.BUMPY: [12, 14, 15, 17, 18, 13],
}
const FIRST_BUMPY: Array[int] = [12, 14, 15, 14, 15, 13] ## The first pair has no tiles of its own next to a corner.
const TAIL_FROM: int = 8 ## Columns between the frame's corner and the gap.
const CHECKER: int = 7 ## The member that a fossil or a painting is told of on, and its colours.
const CHECKER_COLOURS: int = 2
const ARROW: int = 11
const CURSOR: Array[String] = ["2222222221", "1222222211", "0122222110", "0012221100", "0001211000", "0000110000"] ## `app_keycursor`
const CURSOR_AT := Vector2i(11, 8)
const CLEAR: int = -1
const DIAL_SIZE := Vector2i(16, 16)
const DIAL_FRAME: int = 17 ## Vertical blanks.
const GLOW := Vector2i(16, 4) ## `G2_SetBlendAlpha`, in sixteenths: how much of the window and of what is behind it.

static var _glowing: Shader

var tail := Vector2i.ZERO: ## Which end the frame opens at for the speaker's tail, -1 or 1 across and down.
	set(value):
		if tail != value:
			tail = value
			if _dressed:
				dress_up(_data, _edge)
var _data: GameData
var _edge: Edge = Edge.TALK
var _dressed: bool = false
var _mark: Image
var _mark_mask: Image
var _marked := Rect2i()
var _under: Image


## [param area] in tiles, over background [param number] of [param screen], in the colours of [param member] of `font`.
static func open(screen: Gen4Surface, data: GameData, number: int, area: Rect2i, member: Gen5Font.Colours = Gen5Font.Colours.TALK) -> Gen5Window:
	var out := Gen5Window.new(area.size)
	out.position = area.position * Nds2d.TILE
	out.palette = Gen4Palette.new(Gen4Palette.ROW)
	out.palette.put(Gen5Font.colours_of(data, member))
	out.z_index = 1
	out._data = data
	screen.layer(number).add_child(out)
	return out


func dress_up(data: GameData, edge: Edge, style: int = 0) -> void: ## [param style] is a row of its colours.
	var files: Gen4Files = data.gen4_files()
	var own := Gen4Palette.new(Gen4Palette.ROW)
	own.load(files, &"winframe", FRAMES[edge].y, 0, 1, style)
	_data = data
	_edge = edge
	_dressed = true
	var characters: PackedByteArray = _characters(FRAMES[edge].x)
	var tile_at: Callable = _balloon_tile if BALLOONS.has(edge) else {Edge.LIST: _list_tile, Edge.SIGN: _sign_tile}.get(edge, box_tile)
	var wide: int = 2 if edge == Edge.SIGN else 1
	if edge == Edge.SIGN:
		palette.put(own.bytes)
	surround(characters, own, tile_at, wide)


func surround(characters: PackedByteArray, own: Gen4Palette, tile_at: Callable, wide: int = 1) -> void: ## [param tile_at] says which goes where.
	unframe()
	_frame = Gen4Picture.new()
	_frame.palette = own
	_frame.show_pixels(_edged(characters, tile_at, wide), Vector2i(-8 * wide, -8))
	add_child(_frame)


static func ring_tile(at: Vector2i, last: Vector2i) -> int: ## `BmpWindow_MakeFrameScreen`: three by three tiles without the middle one.
	var tile: int = _side(at.y, last.y) * 3 + _side(at.x, last.x)
	return tile - int(tile > 4)


func _characters(member: int) -> PackedByteArray:
	var number: int = member + int(member >= EXTRA_MEMBER and Gen5Layout.family(_data.id) == Gen5Layout.FIRST)
	return Nds2d.characters(_data.gen4_files().unpacked(&"winframe", number))["pixels"]


func _edged(characters: PackedByteArray, tile_at: Callable, wide: int) -> Image: ## The tiles around the window, [param wide] at the sides.
	var size: Vector2i = tiles + Vector2i(wide * 2, 2)
	var inside := Rect2i(Vector2i(wide, 1), tiles)
	var layout := PackedInt32Array()
	for index: int in size.x * size.y:
		var at := Vector2i(index % size.x, index / size.x)
		layout.append(CLEAR if inside.has_point(at) else tile_at.call(at, size - Vector2i.ONE))
	return Gen5Window.tiled(characters, layout, size)


static func tiled(characters: PackedByteArray, layout: PackedInt32Array, size: Vector2i) -> Image: ## Map entries drawn into one picture.
	var out := PackedByteArray()
	out.resize(size.x * size.y * Nds2d.TILE_PIXELS)
	for index: int in layout.size():
		var entry: int = layout[index]
		if entry == CLEAR:
			continue
		var from: int = (entry & 0x3FF) * Nds2d.TILE_PIXELS
		if from >= characters.size():
			continue
		var corner: int = (index / size.x * size.x * Nds2d.TILE + index % size.x) * Nds2d.TILE
		for pixel: int in Nds2d.TILE_PIXELS:
			var x: int = pixel % Nds2d.TILE
			var y: int = pixel / Nds2d.TILE
			var source: int = (7 - y if entry & Nds2d.FLIP_Y else y) * Nds2d.TILE + (7 - x if entry & Nds2d.FLIP_X else x)
			out[corner + y * size.x * Nds2d.TILE + x] = characters[from + source]
	return Image.create_from_data(size.x * Nds2d.TILE, size.y * Nds2d.TILE, false, Image.FORMAT_R8, out)


static func _side(at: int, last: int) -> int:
	return 0 if at == 0 else 2 if at == last else 1


static func box_tile(at: Vector2i, last: Vector2i) -> int: ## Three by three tiles, the middle one twice as wide.
	return _side(at.y, last.y) * 3 + _side(at.x, last.x)


static func _list_tile(at: Vector2i, last: Vector2i) -> int:
	return [0, 1, 5, 6, 7, 11, 12, 14, 17][_side(at.y, last.y) * 3 + _side(at.x, last.x)]


static func _sign_tile(at: Vector2i, last: Vector2i) -> int:
	return _side(at.y, last.y) * 6 + (at.x if at.x < 2 else at.x - last.x + 5 if at.x > last.x - 2 else 2)


func _balloon_tile(at: Vector2i, last: Vector2i) -> int:
	var parts: Array = BALLOONS[_edge] if _edge != Edge.BUMPY or Gen5Layout.family(_data.id) == Gen5Layout.SECOND else FIRST_BUMPY
	var flips: int = (Nds2d.FLIP_X if at.x * 2 > last.x else 0) | (Nds2d.FLIP_Y if at.y * 2 > last.y else 0)
	if at.y == 0 or at.y == last.y:
		if at.x == 0 or at.x == last.x:
			return int(parts[0]) | flips
		if _is_tail_gap(at, last):
			return int(parts[5]) | flips & Nds2d.FLIP_Y
		var next: bool = at.x == 1 or at.x == last.x - 1
		return int(parts[3 if next else 1]) | (flips & Nds2d.FLIP_Y if _edge != Edge.SPIKY or not next else flips)
	var near: bool = at.y == 1 or at.y == last.y - 1
	return int(parts[4 if near else 2]) | (flips & Nds2d.FLIP_X if _edge != Edge.SPIKY or not near else flips)


func _is_tail_gap(at: Vector2i, last: Vector2i) -> bool: ## Two tiles of the balloon's edge open into its tail.
	var gap: int = TAIL_FROM if tail.x < 0 else last.x - TAIL_FROM - 1
	return tail != Vector2i.ZERO and at.y == (0 if tail.y < 0 else last.y) and (at.x == gap or at.x == gap + 1)


func checkered(data: GameData) -> void: ## A plaque: the frame is drawn within the window, and the text over it.
	var files: Gen4Files = data.gen4_files()
	palette.load(files, &"winframe", CHECKER_COLOURS, 0, 1)
	var layout := PackedInt32Array()
	for index: int in tiles.x * tiles.y:
		layout.append(_side(index / tiles.x, tiles.y - 1) * 8 + _side(index % tiles.x, tiles.x - 1))
	_data = data
	show_pixels(Gen5Window.tiled(_characters(CHECKER), layout, tiles))


func arrow(step: int) -> void: ## [param step] rows up from the bottom right corner; -1 takes it away.
	_lift_mark()
	if step >= 0 and _data != null:
		_put_mark(Vector2i(8, 8 + step), func() -> Image: return Nds2d.tiles_to_image(_characters(ARROW), 1, 0, 1))


func cursor(step: int) -> void: ## The same of the pages outside the field, which goes down.
	_lift_mark()
	_put_mark(CURSOR_AT - Vector2i(0, step), _cursor)


func _lift_mark() -> void:
	if _under != null:
		pixels.blit_rect(_under, Rect2i(Vector2i.ZERO, _marked.size), _marked.position)
		_under = null
		touch()


func _put_mark(from_corner: Vector2i, drawn: Callable) -> void:
	if _mark == null:
		_mark = drawn.call()
		_mark_mask = mask(_mark)
	_marked = Rect2i(pixels.get_size() - from_corner, _mark.get_size())
	_under = pixels.get_region(_marked)
	pixels.blit_rect_mask(_mark, _mark_mask, Rect2i(Vector2i.ZERO, _marked.size), _marked.position)
	touch()


static func _cursor() -> Image:
	var dots := PackedByteArray()
	for row: String in CURSOR:
		for dot: String in row:
			dots.append(int(dot))
	return Image.create_from_data(CURSOR[0].length(), CURSOR.size(), false, Image.FORMAT_R8, dots)


func dial(step: int) -> void: ## The turning mark in the same corner; -1 takes it away.
	var corner: Vector2i = pixels.get_size() - DIAL_SIZE
	fill_rect(Rect2i(corner, DIAL_SIZE), paper)
	if step >= 0:
		var turning: Image = Nds2d.tiles_to_image(Nds2d.characters(_data.gen4_files().unpacked(&"time_icon", 0))["pixels"], 2)
		put_image(turning.get_region(Rect2i(Vector2i(0, step * 2 / DIAL_FRAME % 8 * DIAL_SIZE.y), DIAL_SIZE)), corner)


func glow(by: Vector2i = GLOW) -> void: ## What is behind the window shines through it, as through every one on the second background.
	if _glowing == null:
		_glowing = Shader.new()
		_glowing.code = Gen4Palette.INDEXED.replace("render_mode unshaded;", "render_mode unshaded, blend_premul_alpha;\nuniform vec2 glow;").replace(
				"COLOR.a = index == 0 ? 0.0 : COLOR.a;", "COLOR = index == 0 ? vec4(0.0) : vec4(COLOR.rgb * glow.x, 1.0 - glow.y);")
	for picture: Gen4Picture in [self, _frame] if _frame != null else [self]:
		var lit := picture.material as ShaderMaterial
		if lit == null or lit.shader != _glowing:
			lit = ShaderMaterial.new()
			lit.shader = _glowing
			lit.set_shader_parameter(&"colours", picture.palette.texture)
			lit.set_shader_parameter(&"first", picture.row * Gen4Palette.ROW)
			picture.material = lit
		lit.set_shader_parameter(&"glow", Vector2(by.clampi(0, 16)) / 16.0)


func fill(colour: int) -> void:
	_under = null
	super(colour)
