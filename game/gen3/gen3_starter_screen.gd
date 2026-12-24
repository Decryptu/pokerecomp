class_name Gen3StarterScreen
extends Gen3Scene # starter_choose.c: three balls in Birch's bag, a hand over one, and the Pokémon that comes out.

const BALLS: Array[Vector2i] = [Vector2i(60, 64), Vector2i(120, 88), Vector2i(180, 64)]
const HANDS: Array[Vector2i] = [Vector2i(60, 32), Vector2i(120, 56), Vector2i(180, 32)]
const LABELS: Array[Vector2i] = [Vector2i(0, 9), Vector2i(16, 10), Vector2i(8, 4)]
const LABEL_CELLS := Vector2i(13, 4)
const MIDDLE := Vector2i(120, 64)
const GROWTH: int = 15 # Both affine tables' second row.
const DIM: int = 7
const SHAKE: Array = [[16, 4], [0, 4], [32, 4], [0, 4], [16, 4], [0, 4], [32, 4], [0, 4], [0, 32], [16, 8], [0, 8], [32, 8], [0, 8], [16, 8], [0, 8], [32, 8], [0, 8], [Gen3SpriteAnim.JUMP, 0]]
const ENGINES: Dictionary = { # `label` widens the window that darkens under a name.
	&"ruby": {"yes_no": Vector2i(22, 8), "text": Vector2i(24, 120), "ink": [1, 8, 15], "label": [4, 4]},
	&"emerald": {"yes_no": Vector2i(24, 9), "text": Vector2i(24, 121), "ink": [2, 3, 1], "label": [-4, 4]},
}

enum Step { DRAW, CHOOSE, GROW, ASK, CONFIRM }

var selection: int = 1
var species: Array[int] = []
var _assets: Gen3Assets
var _look: Dictionary
var _frame_index: int
var _step_now: Step = Step.DRAW
var _message: String = "trouble"
var _label: int = -1
var _hand: int = 0
var _grown: int = -1
var _at := Vector2i.ZERO
var _shake: Gen3SpriteAnim = anim([SHAKE])
var _menu: Gen3SceneMenu


func _init(game_data: GameData, options: Dictionary = {}) -> void: # Option: `frame`, the OPTION screen's window.
	super(game_data)
	_assets = data.gen3_assets(&"starter")
	_look = ENGINES[&"ruby" if engine == &"ruby" else &"emerald"]
	_frame_index = int(options.get("frame", 0))
	var table: PackedByteArray = _assets.bytes("starters")
	for index: int in table.size() >> 1:
		species.append(int(Gen3PartySpecials.starter(data, data.gen3_species_number(table.decode_u16(index * 2)))["species"]))
	fade(0, 16, 0)


func _step() -> void:
	match _step_now:
		Step.DRAW:
			_message = "trouble"
			_label = selection
			_step_now = Step.CHOOSE
		Step.CHOOSE: _choose()
		Step.GROW:
			_at.x = move_toward(_at.x, MIDDLE.x, 4)
			_at.y = move_toward(_at.y, MIDDLE.y, 2)
			_grown = mini(_grown + 1, GROWTH)
			if _grown == GROWTH and _at == MIDDLE:
				_step_now = Step.ASK
		Step.ASK:
			_message = "confirm"
			cry(species[selection])
			_menu = Gen3SceneMenu.yes_no(self, _look["yes_no"], {"frame": _frame_index})
			_step_now = Step.CONFIRM
		Step.CONFIRM: _confirm()
	_hand = (_hand + 4) & 255
	_shake.animate()


func _choose() -> void:
	if hit(PokeButton.A):
		_label = -1
		_at = BALLS[selection]
		_grown = 0
		_step_now = Step.GROW
		return
	var by: int = -1 if hit(PokeButton.LEFT) else 1 if hit(PokeButton.RIGHT) else 0
	var to: int = clampi(selection + by, 0, BALLS.size() - 1)
	if to != selection:
		selection = to
		_label = to
		_shake.start(0)


func _confirm() -> void:
	var choice: int = _menu.step()
	if choice == Gen3SceneMenu.NOTHING:
		return
	_menu = null
	if choice == 0:
		finish({"index": selection})
		return
	sound("select")
	_grown = -1
	_step_now = Step.DRAW


func _bag() -> Image:
	return cached("bag", func() -> Image:
		var colors: PackedInt32Array = colors_of("grass_palette", _assets)
		var canvas := Gen3Canvas.new(Gen3FieldVram.rgba(_assets.bytes("grass_palette").decode_u16(0)))
		for map: String in ["grass_map", "bag_map"]:
			canvas.draw(Gen3Canvas.tilemap(_assets.bytes("tiles"), _assets.bytes(map), colors, Vector2i(30, 20), {"stride": 32}), Vector2i.ZERO)
		return canvas.image)


func _ball(tile: int) -> Image:
	return cached(["ball", tile], func() -> Image:
		return Gen3Canvas.tiles(_assets.bytes("balls"), colors_of("balls_palette", _assets), 4, tile, 16))


func _window() -> Image:
	return cached(["window", _message], func() -> Image:
		var canvas := Gen3Canvas.new(Gen3Canvas.CLEAR)
		var colors: PackedInt32Array = _ink()
		canvas.frame(window_frame(_frame_index), Rect2i(3, 15, 24, 4), colors[_look["ink"][2]])
		write(canvas.image, _look["text"], _assets.bytes(_message), colors, _look["ink"])
		return canvas.image)


func _ink() -> PackedInt32Array:
	if engine == &"ruby":
		return colors_of("text_palette", ui)
	var colors: PackedInt32Array = Gen3Canvas.colors(data.world_text_box().get("frame_palette", PackedByteArray()))
	colors.resize(16)
	return colors


func _draw_label(canvas: Gen3Canvas) -> void:
	var at: Vector2i = LABELS[_label] * 8
	var margins: Array = _look["label"]
	var from: int = maxi(at.x + int(margins[0]), 0)
	canvas.fill(Rect2i(from, at.y, at.x + LABEL_CELLS.x * 8 + int(margins[1]) - from, LABEL_CELLS.y * 8), 0x70000000)
	canvas.draw(cached(["label", _label], _label_text.bind(species[_label])), at)


func _label_text(number: int) -> Image:
	var canvas := Gen3Canvas.new(Gen3Canvas.CLEAR, LABEL_CELLS * 8 + Vector2i(8, 0))
	var kind: String = "%s POKéMON" % String(data.dex_entry(number).get("category", ""))
	var title: String = String(data.species(number).get("name", ""))
	var colors: PackedInt32Array = _ink()
	if engine == &"ruby":
		write(canvas.image, Vector2i(5, 0), kind, colors, [15, 8])
		write(canvas.image, Vector2i(107 - font.width(title), 16), title, colors, [15, 8])
	else:
		write(canvas.image, Vector2i(font.centered(104, kind, Gen3Font.NARROW), 1), kind, colors, [1, 3], {"style": Gen3Font.NARROW})
		write(canvas.image, Vector2i(font.centered(104, title), 17), title, colors, [1, 3])
	return canvas.image


func _draw_grown(canvas: Gen3Canvas) -> void:
	var circle: Image = cached("circle", func() -> Image:
		return Gen3Canvas.tiles(_assets.bytes("circle"), colors_of("circle_palette", _assets), 8, 0, 64))
	var ring: int = 20 * (_grown + 1)
	var body: int = 16 * (_grown + 1)
	centered(canvas, cached(["circle", ring], func() -> Image: return Gen3Trig.sized(circle, Vector2i(ring, ring))), _at)
	var mon: Image = portrait(species[selection])
	centered(canvas, cached(["mon", selection, body], func() -> Image: return Gen3Trig.sized(mon, Vector2i(body, body))), _at)


func picture() -> Image:
	var canvas := Gen3Canvas.new()
	canvas.draw(_bag(), Vector2i.ZERO)
	for index: int in BALLS.size():
		centered(canvas, _ball(maxi(_shake.image, 0) if index == selection else 0), BALLS[index])
	centered(canvas, _ball(48), HANDS[selection] + Vector2i(0, sine(_hand, 8)))
	if _grown >= 0:
		_draw_grown(canvas)
	if _label >= 0:
		_draw_label(canvas)
	canvas.draw(_window(), Vector2i.ZERO)
	if _menu != null:
		_menu.draw(canvas)
	return shaded(canvas)
