class_name Gen4MovieDiamondEnd
extends Gen4MovieScene

## The last scene of Diamond's and Pearl's movie (`ov63_021DA0A8`): lightning strikes round Mount Coronet, and then it
## comes near.

const ARCHIVE: StringName = &"op_demo"
const COLOURS: int = 53
const BOLTS: int = 0
const SKY: int = 1
const MOUNTAIN: int = 2
const SHORE: int = 3
const LAYERS: Dictionary[int, Vector4i] = {BOLTS: Vector4i(58, 63, 2, 1), SKY: Vector4i(54, 59, 3, 1), MOUNTAIN: Vector4i(56, 61, 1, 1), SHORE: Vector4i(57, 62, 0, 2)} ## Tiles, map, priority and how many 32 by 32 tiles across and down.
const SKY_ABOVE := Vector2i(55, 60)
const ASIDE: int = 64 ## How far to the right the shore is seen.
const LIGHTNING: Array[int] = [2430, 2515, 2545, 2590]
const LIGHTS: Dictionary[int, Vector2i] = {2: Vector2i(8, 5), 9: Vector2i(7, 4), 16: Vector2i(6, 3), 21: Vector2i(0, 1)} ## So many steps after, which of the file's rows are the first two; the other screen has the second alone.
const NEARS_COUNT: int = 2660
const LEAVES_COUNT: int = 2680
const NEARS: float = 0.25 ## A step, up to
const NEAREST: float = 3.0
const RUSHES: float = 0.5 ## and then
const MIDDLES: Dictionary[int, Vector2i] = {MOUNTAIN: Vector2i(128, 90), SHORE: Vector2i(192, 90)} ## Of the backgrounds, which stay in place

var _near: float = 1.0


func _init(of: Gen4MoviePage) -> void:
	super(of)
	var both: Array[Gen4Surface] = [top, bottom]
	_acts = [[2268, _open], [2275, _fade.bind(false, 120, false, both)], [LEAVES_COUNT, _fade.bind(true, 18, true, both)], [2700, _nothing]]


func _open() -> void:
	page.swapped = true
	for surface: Gen4Surface in [top, bottom]:
		surface.clear()
		surface.brightness = Gen4Page.DARK
		surface.colours.load(page.files, ARCHIVE, COLOURS)
	for number: int in LAYERS:
		var row: Vector4i = LAYERS[number]
		_lay(top, number, ARCHIVE, row.x, row.y, row.z, Vector2i.ONE * row.w)
	var shore: Dictionary = Nds2d.screen(page.files.unpacked(ARCHIVE, LAYERS[SHORE].y)) # Of an affine background, so row by row.
	top.layer(SHORE).copy_map(shore["entries"], shore["width"], Rect2i(Vector2i.ZERO, top.layer(SHORE).size), Vector2i.ZERO)
	_lay(bottom, SKY, ARCHIVE, SKY_ABOVE.x, SKY_ABOVE.y, 0)
	top.layer(BOLTS).visible = false
	top.layer(SHORE).scroll.x = ASIDE


func _nothing() -> void:
	pass


func _move_after() -> void:
	for begun: int in LIGHTNING:
		_strike(page.count - begun)
	if page.count >= LEAVES_COUNT:
		_come(RUSHES)
	elif page.count >= NEARS_COUNT and _near < NEAREST:
		_come(NEARS)


func _strike(since: int) -> void: ## `ov63_021DA5A0`
	if since == 0 or since == 1:
		top.layer(BOLTS).visible = since == 0
	elif LIGHTS.has(since):
		top.colours.load(page.files, ARCHIVE, COLOURS, 0, 1, LIGHTS[since].x)
		for surface: Gen4Surface in [top, bottom]:
			surface.colours.load(page.files, ARCHIVE, COLOURS, 1, 1, LIGHTS[since].y)


func _come(by: float) -> void:
	var inverse: float = NdsFixed.ONE / _near
	var shown: float = NdsFixed.ONE / 16.0 / floorf(inverse / 16.0) # A background's own matrix has four bits less.
	for number: int in MIDDLES:
		var layer: Gen4Layer = top.layer(number)
		layer.scroll.y += 1
		var middle: Vector2 = MIDDLES[number] - layer.scroll
		layer.transform = Transform2D(0.0, Vector2.ONE * shown, 0.0, (middle * floorf(inverse) / NdsFixed.ONE - middle) * shown)
		if _near > 1.0:
			layer.position += Gen4Sprite.CORNER - Gen4Sprite.WITHIN
	_near += by
