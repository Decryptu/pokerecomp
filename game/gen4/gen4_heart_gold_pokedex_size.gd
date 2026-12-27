class_name Gen4HeartGoldPokedexSize
extends Gen4HeartGoldPokedexView

## A caught species beside the player (`ov18_021F05E8`, `ov18_021F49F8`): their shadows above, both on the
## [Gen4HeartGoldPokedexScales] below. Any other press weighs them again.

enum Member { SUB_MAP = 89, SUB_TILES = 90, MAIN_MAP = 91, MAIN_TILES = 92 }
enum Line { HEIGHT = 10, WEIGHT = 11, HEIGHT_CHECK = 136, WEIGHT_CHECK = 137, PLAYER_HEIGHT = 138, PLAYER_WEIGHT = 140, SIZE = 143 }
enum Shape { BEAM = 31, PLATE = 32, FOOT = 33 }
const TITLE: Array[int] = [1, 2, 0, 9, 2, 2]
const NAMES: Array[Array] = [[1, 4, 3, 8, 2, 1], [1, 20, 3, 8, 2, 1]]
const HEIGHT_CHECK: Array[int] = [1, 10, 6, 12, 2, 1]
const HEIGHTS: Array[Array] = [[1, 2, 21, 4, 2, 2], [1, 7, 21, 8, 2, 2], [1, 17, 21, 4, 2, 2], [1, 22, 21, 8, 2, 2]]
const WEIGHT_CHECK: Array[int] = [1, 10, 1, 12, 2, 1]
const WEIGHTS: Array[Array] = [[1, 2, 17, 4, 2, 1], [1, 7, 17, 8, 2, 1], [1, 17, 17, 4, 2, 1], [1, 22, 17, 8, 2, 1]]
const PALE := Vector2i(5, 9)
const BRIGHT := Vector2i(15, 5)
const DARK := Vector2i(2, 1)
const FIGURES: Array[int] = [111, 114] ## Of a boy and of a girl.
const FIGURE_CELLS := Vector2i(112, 113)
const HEADS: Array[int] = [105, 109]
const HEAD_CELLS := Vector2i(106, 107)
const PLAYER_COLOURS: Array[int] = [108, 110]
const MON_AT := Vector2i(72, 112)
const PLAYER_AT := Vector2i(184, 112)
const AXIS := Vector2i(128, 104)
const HINGE := Vector2i(0, -4) ## What the beam turns about,
const TURNED := Vector2i(192, 128) ## and the room it takes.
const SCREEN: int = 192

var _scales: Gen4HeartGoldPokedexScales
var _riders: Array[Gen4Sprite] = [] ## The species and the player, below, then above.
var _plates: Array[Gen4Sprite] = []
var _beam: Gen4Sprite


func open() -> void:
	top.background(2, Member.MAIN_TILES, Member.MAIN_MAP, 3)
	top.surface.set_priority(1, 1)
	bottom.background(3, Member.SUB_TILES, Member.SUB_MAP, 3)
	var form: int = Gen4PokedexRecords.first_form(data.id, state, species)
	top.window(TITLE).write(top.font(), top.say(Line.SIZE))
	top.print_in(NAMES[0], Gen4PokedexText.name(data, species), 32)
	top.print_in(NAMES[1], state.player_name, 32)
	top.print_in(HEIGHT_CHECK, top.say(Line.HEIGHT_CHECK), 48)
	bottom.print_in(WEIGHT_CHECK, bottom.say(Line.WEIGHT_CHECK), 48, PALE)
	var girl: int = int(state.gender != 0)
	_write(top, HEIGHTS, DARK, top.say(Line.HEIGHT), Gen4PokedexText.height(data, species, form), top.say(Line.PLAYER_HEIGHT + girl))
	_write(bottom, WEIGHTS, BRIGHT, bottom.say(Line.WEIGHT), Gen4PokedexText.weight(data, species, form), bottom.say(Line.PLAYER_WEIGHT + girl))
	_put_beside(girl)
	_put_on_scales(form, girl)


func _write(art: Gen4HeartGoldPokedexArt, windows: Array[Array], inks: Vector2i, label: String, value: String, players: String) -> void:
	for index: int in 4:
		art.print_in(windows[index], [label, value, label, players][index], [16, 32, 16, 32][index], inks)


func _put_beside(girl: int) -> void:
	var how: Vector2 = Gen4PokedexMeasures.place(data.gen4_files(), species, Gen4PokedexMeasures.Who.PLAYER, girl != 0)
	var figure: Gen4Cells = Gen4PokedexMeasures.figure(top.cells([FIGURES[girl], FIGURE_CELLS.x, FIGURE_CELLS.y] as Array[int]), 0, how.y)
	var player: Gen4Sprite = top.surface.sprite(figure, 0, PLAYER_AT + Vector2i(0, int(how.x)), 1)
	player.palette = top.colours(PLAYER_COLOURS[girl])
	how = Gen4PokedexMeasures.place(data.gen4_files(), species, Gen4PokedexMeasures.Who.MON, girl != 0)
	var at: Vector2i = MON_AT + Vector2i(0, int(how.x))
	var pace: int = NdsFixed.over(NdsFixed.ONE, roundi(how.y * NdsFixed.ONE))
	Gen4PokedexMeasures.shade(top.picture(species, at, Gen4PokedexArt.shown_as(data, state, species), 10, 2), _laid(at.x, pace), _laid(at.y, pace), 16)


func _laid(middle: int, pace: int) -> PackedInt32Array: ## `ov18_021F6AB0`: the shadow is a background made smaller, whose dot 128 comes to [param middle].
	var half: int = Gen4PokedexMeasures.SIDE / 2
	return PackedInt32Array(range(middle - half, middle + half).map(func(dot: int) -> int: return ((128 * NdsFixed.ONE - middle * pace >> 4) + dot * (pace >> 4) >> 8) - 128 + half))


func _put_on_scales(form: int, girl: int) -> void:
	_riders.clear()
	for art: Gen4HeartGoldPokedexArt in [bottom, top]:
		var icon: Gen4Sprite = art.icon(species, form, Vector2i.ZERO)
		icon.playing = false
		_riders.append_array([icon, art.sprite([HEADS[girl], HEAD_CELLS.x, HEAD_CELLS.y] as Array[int], PLAYER_COLOURS[girl], 0, Vector2i.ZERO)] as Array[Gen4Sprite])
	bottom.button(Shape.FOOT, AXIS, 10, 1)
	_plates = [bottom.button(Shape.PLATE, AXIS, 12, 1), bottom.button(Shape.PLATE, AXIS, 12, 1)]
	_beam = bottom.button(Shape.BEAM, AXIS, 15, 1)
	_scales = Gen4HeartGoldPokedexScales.new(Gen4PokedexMeasures.weight(data.gen4_files(), species) - Gen4HeartGoldPokedexScales.PLAYER_WEIGHTS[girl])
	_sound.call(&"SEQ_SE_GS_RAKKA01")
	_stand()


func _stand() -> void:
	_beam.show_cells(_turned(bottom.cells(Gen4HeartGoldPokedexArt.BUTTONS).one_row(), _scales.angle))
	for side: int in 2:
		_plates[side].position = AXIS + _scales.end_of(side)
		_riders[side].position = AXIS + _scales.on(side)
		_riders[side + 2].position = AXIS + _scales.on(side) + Vector2i(0, SCREEN)
		_riders[side + 2].visible = _scales.end_of(side).y - _scales.on(side).y > AXIS.y


func _turned(cells: Gen4Cells, angle: int) -> Gen4Cells: ## The beam: the hardware turns each object about its own middle, which goes round the hinge.
	if Shape.BEAM >= cells.sequences.size():
		return cells
	var cell: int = cells.sequences[Shape.BEAM]["frames"][0]["cell"]
	var image: Image = cells.image(cell)
	var sine: int = NdsFixed.sine(angle)
	var cosine: int = NdsFixed.cosine(angle)
	var out: Image = Image.create_empty(TURNED.x, TURNED.y, false, image.get_format())
	for object: Dictionary in cells.cells[cell]:
		var size: Vector2i = object["size"]
		var middle: Vector2i = Vector2i(object["x"], object["y"]) + size / 2
		var arm: Vector2i = middle - HINGE
		var to: Vector2i = TURNED / 2 + HINGE + Vector2i(arm.x * cosine - arm.y * sine >> NdsFixed.SHIFT, arm.x * sine + arm.y * cosine >> NdsFixed.SHIFT)
		var way: int = -1 if object["flip_x"] else 1
		for y: int in range(-size.y, size.y):
			for x: int in range(-size.x, size.x):
				var from := Vector2i((way * cosine >> 4) * x + (way * sine >> 4) * y >> 8, (-sine >> 4) * x + (cosine >> 4) * y >> 8)
				if Rect2i(-size / 2, size).has_point(from):
					var dot: Color = image.get_pixelv(middle - cells.offset(cell) + Vector2i(from.x if way > 0 else -1 - from.x, from.y))
					if dot.r > 0.0:
						out.set_pixelv(to + Vector2i(x, y), dot)
	return Gen4Cells.picture(out.get_data(), TURNED.x, TURNED.y)


func step(pad: Gen4Pad) -> void:
	if not _scales.settled():
		var heard: int = _scales.step()
		if heard != 0:
			_sound.call(heard)
		_stand()
	if pad.hit(PokeButton.A) or pad.touched:
		chosen(pad.touched)
		asked = &"again"
