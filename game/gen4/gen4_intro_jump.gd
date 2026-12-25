class_name Gen4IntroJump
extends RefCounted

## The Pokémon out of Rowan's Poké Ball (`RowanIntro_AnimateBuneary`, `ov59_MunchlaxJumpAnimation`):
## its picture on a background of either screen, and where a scroll takes it from step to step.

enum On { BOTTOM, NONE, TOP }
const ROW: Array[int] = [8, 10] ## Of the top screen's colours and the bottom one's.
const LAYER: Array[int] = [2, 1]
const FIRST_TILE: int = 1
const TILES: int = 10
const ONE_COLOUR: int = 0x6A3C ## What it is drawn in until it takes its own colours.
const HIDDEN: int = -104
const OVER: int = 88 ## Scrolled this far it has left the bottom screen.
const HIGHEST: int = 144
const KINDS: Dictionary = { ## The species, its corner on the top screen, steps between the screens, and its hops as `[speed, fall's divisor, sideways]`.
	&"platinum": [427, Vector2i(11, 9), 0, [[3, 3, -2], [3, 3, 4]]],
	&"diamond": [446, Vector2i(11, 11), 30, [[1, 2, 2]]],
}
const BOTTOM_CORNER := Vector2i(11, 7)
const FADE: int = 48 ## Platinum's takes its colours in thirds of a sixteenth, from the first step on.

var species: int
var _family: StringName
var _surfaces: Array[Gen4Surface]
var _colours := PackedByteArray() ## Its own, where either screen has them.


func _init(data: GameData, screens: Array[Gen4Surface]) -> void:
	_family = Gen4Layout.family(data.id)
	_surfaces = screens
	species = KINDS[_family][0]
	var from: Array = Gen4Pics.members(data, species, 0, Gen4Pics.Face.FRONT, false)
	var whole := Image.create_from_data(Gen4Pics.WIDTH * 2, Gen4Pics.HEIGHT, false, Image.FORMAT_R8, Gen4Pics.pixels(data, from[0], from[1]))
	var tiles: PackedByteArray = Nds2d.image_to_tiles(whole.get_region(Rect2i(0, 0, Gen4Pics.WIDTH, Gen4Pics.HEIGHT)))
	var own: PackedByteArray = Nds2d.palette(data.gen4_files().unpacked(from[0], from[2])).slice(0, Gen4Palette.ROW * 4)
	_colours.resize(Gen4Palette.WIDTH * 4)
	for index: int in own.size():
		for row: int in ROW:
			_colours[row * Gen4Palette.ROW * 4 + index] = own[index]
	for index: int in 2:
		var layer: Gen4Layer = screens[index].layer(LAYER[index])
		layer.put_tiles(tiles, FIRST_TILE)
		layer.clear()
		layer.fill(Rect2i(KINDS[_family][1] if index == 0 else BOTTOM_CORNER, Vector2i(TILES, TILES)), FIRST_TILE | ROW[index] << 12, TILES)
	screens[0].set_priority(LAYER[0], 0)


static func path(family: StringName) -> Array: ## `[which screen, the top scroll, the bottom scroll]` a step.
	var out: Array = [[On.BOTTOM, Vector2i(0, HIDDEN), Vector2i.ZERO]]
	var top := Vector2i(0, HIDDEN)
	var bottom := Vector2i.ZERO
	var step: int = 0
	while bottom.y < OVER:
		top.x += 2
		bottom = Vector2i(bottom.x + 2, height(8, 2, step))
		out.append([On.BOTTOM, top, bottom])
		step += 1
	for index: int in int(KINDS[family][2]) + 1:
		out.append([On.NONE, top, bottom])
	out.append([On.TOP, top, bottom])
	var before: int = 0
	step = 0
	while before <= 0 or HIDDEN + height(9, 2, step) > 0:
		before = HIDDEN + height(9, 2, step)
		top = Vector2i(top.x + 1, mini(before >> 1, HIGHEST))
		out.append([On.TOP, top, bottom])
		step += 1
	top.y = 0
	out.append([On.TOP, top, bottom])
	for hop: Array in KINDS[family][3]:
		step = 0
		while step <= 1 or height(hop[0], hop[1], step) > 0:
			top = Vector2i(top.x + int(hop[2]), height(hop[0], hop[1], step))
			out.append([On.TOP, top, bottom])
			step += 1
		top.y = 0
		out.append([On.TOP, top, bottom])
	return out


static func height(speed: int, divisor: int, step: int) -> int:
	return speed * 9 * step - 9 * step * step / divisor


func show(row: Array, step: int) -> void:
	for index: int in 2:
		var layer: Gen4Layer = _surfaces[index].layer(LAYER[index])
		layer.visible = row[0] == (On.TOP if index == 0 else On.BOTTOM)
		layer.scroll = row[1 + index]
		var left: int = maxi(FADE - 1 - step, 0) / 3 if _family == &"platinum" else 16
		_colour(index, left)


func settle() -> void: ## In its own colours, whatever they were.
	_colour(0, 0)


func _colour(index: int, sixteenths: int) -> void:
	var rgba: int = Nds2d.rgba(ONE_COLOUR)
	_surfaces[index].colours.blend(ROW[index] * Gen4Palette.ROW, Gen4Palette.ROW, Color8(rgba & 0xFF, rgba >> 8 & 0xFF, rgba >> 16 & 0xFF), sixteenths, _colours)
