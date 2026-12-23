class_name Gen3DexEntry
extends Gen3DexPage # The Hoenn games' page of one species, its cry and its size, and the page a first catch registers.

const LAYOUTS: Dictionary = {
	&"ruby": {
		"item": 5, "views": ["info", "area", "cry", "size"], "number": Vector2i(104, 24), "name": Vector2i(128, 24), "category": Vector2i(88, 40),
		"height": Vector2i(128, 56), "weight": Vector2i(128, 72), "text": Vector2i(16, 104), "cry": Vector2i(82, 32), "size": 120, "trainer": 0,
	},
	&"emerald": {
		"item": 7, "views": ["area", "cry", "size", ""], "number": Vector2i(96, 25), "name": Vector2i(132, 25), "category": Vector2i(100, 41),
		"height": Vector2i(129, 57), "weight": Vector2i(129, 73), "text": Vector2i(-1, 95), "cry": Vector2i(82, 33), "size": 121, "trainer": 71,
	},
}
const UNKNOWN_CATEGORY: String = "????? POKéMON"
const RUBY_REFERENCE: String = "            ????? POKéMON"
const FOOTPRINT_AT := Vector2i(200, 64)
const FOOTPRINT_COLOR: Dictionary = {&"ruby": 1, &"emerald": 2}
const LIT: int = 2
const DIM: int = 4
const PAGE_MARK: Array[int] = [357, 389] # Ruby's page number, two cells of the map that step to the next tile.
const FLICKER: int = 16
const CENTER := Vector2i(120, 80)
const TRAINER := Vector2i(152, 56)
const MON := Vector2i(88, 56)
const WAVE := Rect2i(0, 96, 240, 56)
const WAVE_MIDDLE: int = 28
const METER_AT := Vector2i(144, 24)
const NEEDLE_CENTER := Vector2i(184, 80)
const NEEDLE_REST: int = 32
const NEEDLE_STEP: int = 5
const ARROW_COLORS: Array[int] = [15 | 21 << 5, 18 | 28 << 5]
const ARROW_INDEX: int = 93

var species: int
var view: String = "info"
var _registered: bool
var _choice: int = 0
var _text_page: int = 0
var _spared: String = "mon" # What stays lit through a fade: `mon`, `bar` or nothing.
var _mon := Gen3DexList.ENTRY
var _area: Gen3DexArea
var _wave: Image
var _wave_y: int = WAVE_MIDDLE
var _playing: bool = false
var _needle := Vector2i(NEEDLE_REST, NEEDLE_REST)
var _layout: Dictionary


func _init(owner: Gen3DexScreen, national: int, registered: bool = false) -> void:
	super(owner)
	species = national
	_layout = LAYOUTS[screen.engine]
	_registered = registered
	if registered:
		_events.set_caught(national)
		_spared = ""
	screen.run([screen.fade_in, screen.call_once(_arrived)])


func _arrived() -> void:
	_spared = ""
	cry(species)


func animate() -> void:
	if view == "cry":
		_step_cry()
	elif view == "area":
		_area.animate()


func idle() -> void:
	if _registered:
		_run_registered()
	elif view == "info":
		_run_info()
	else:
		_run_view()


func _run_registered() -> void:
	if screen.pressed_any([PokeButton.A]) and _text_page + 1 < dex.page_count(species):
		_text_page += 1
		screen.play("pin")
	elif screen.pressed_any([PokeButton.A, PokeButton.B]):
		_spared = "mon"
		screen.run([_center_mon, screen.call_once(screen.finish.bind({"action": "close"}))])


func _center_mon() -> bool:
	screen.fade_out()
	_mon = Vector2i(move_toward(_mon.x, CENTER.x, 2), move_toward(_mon.y, CENTER.y, 1))
	return _mon == CENTER


func _run_info() -> void:
	var move: int = int(PokeButton.DOWN in screen._pressed) - int(PokeButton.UP in screen._pressed)
	var views: Array = _layout["views"]
	var choice: int = clampi(_choice + int(PokeButton.RIGHT in screen._pressed) - int(PokeButton.LEFT in screen._pressed), 0, 3)
	if screen.pressed_any([PokeButton.B]) or (screen.pressed_any([PokeButton.A]) and views[_choice] == ""):
		screen.play("pc_off")
		(screen.list as Gen3DexList).arrive()
		screen.turn(screen.list)
	elif screen.pressed_any([PokeButton.A]):
		_choose(views[_choice])
	elif move != 0 and _next_seen(move) != species:
		_show_next(_next_seen(move))
	elif choice != _choice:
		_choice = choice
		screen.play("dex_page")


func _choose(wanted: String) -> void:
	if wanted == "info":
		if dex.caught(species):
			_text_page = 1 - _text_page
			screen.play("pin")
	elif wanted == "size" and not dex.caught(species):
		screen.play("failure")
	else:
		screen.play("pin")
		_switch(wanted)


func _next_seen(step: int) -> int: # `TryDoInfoScreenScroll`.
	var list: Gen3DexList = screen.list
	var index: int = list.selected + step
	while index >= 0 and index < list.entries.size():
		if dex.seen(list.entries[index]):
			return list.entries[index]
		index += step
	return species


func _show_next(national: int) -> void:
	var list: Gen3DexList = screen.list
	list.rotation += Gen3DexList.ROW * signi(list.entries.find(national) - list.selected)
	list.selected = list.entries.find(national)
	screen.play("dex_scroll")
	screen.run([screen.fade_out, screen.call_once(set.bind("species", national)), screen.call_once(set.bind("_text_page", 0)), screen.fade_in, screen.call_once(_arrived)])


func _switch(wanted: String) -> void: # The bar stays lit between the pages it leads to.
	_spared = "bar"
	screen.run([screen.fade_out, screen.call_once(_enter.bind(wanted)), screen.fade_in, screen.call_once(set.bind("_spared", ""))])


func _enter(wanted: String) -> void:
	view = wanted
	_text_page = 0
	if view != "info":
		_choice = (_layout["views"] as Array).find(view)
	if view == "area":
		_area = Gen3DexArea.new(screen, species)
	elif view == "cry":
		_wave = null
		_needle = Vector2i(NEEDLE_REST, NEEDLE_REST)


func _run_view() -> void:
	var order: Array[String] = ["area", "cry", "size"]
	var at: int = order.find(view)
	if screen.pressed_any([PokeButton.B]):
		screen.play("pc_off")
		_switch("info")
	elif view == "cry" and screen.pressed_any([PokeButton.A]):
		_playing = true
		cry(species)
	elif screen.pressed_any([PokeButton.LEFT]) and at > 0:
		screen.play("dex_page")
		_switch(order[at - 1])
	elif screen.pressed_any([PokeButton.RIGHT]) and at < 2:
		if order[at + 1] == "size" and not dex.caught(species):
			screen.play("failure")
			return
		screen.play("dex_page")
		_switch(order[at + 1])


func over(canvas: Gen3Canvas) -> void:
	if _spared == "mon":
		canvas.draw(dex.picture(species), _mon - Vector2i(32, 32))
	elif _spared == "bar":
		canvas.draw(_bar(), Vector2i.ZERO)


func compose() -> Image:
	var canvas := Gen3Canvas.new()
	match view:
		"info":
			_draw_info(canvas)
		"area":
			_area.draw(canvas)
		"cry":
			_draw_cry(canvas)
		"size":
			_draw_size(canvas)
	if not _registered:
		canvas.draw(_bar(), Vector2i.ZERO)
	return canvas.image


func _bar() -> Image: # `HighlightScreenSelectBarItem`, and the pages' own bar, whose way back stays lit too.
	var main: bool = view == "info"
	return art("bar/%s/%d/%s" % [main, _choice, screen.palette()], func() -> Image:
		var map_bytes: PackedByteArray = dex.assets.bytes("bar_map" if main else "subbar_map").duplicate()
		var back: int = -1 if main else (0 if screen.engine == &"ruby" else 3)
		for column: int in 30:
			var item: int = (column - 1) / int(_layout["item"])
			var bank: int = LIT if column > 0 and item in [_choice, back] else DIM
			for row: int in 2:
				var at: int = (row * 32 + column) * 2
				map_bytes.encode_u16(at, map_bytes.decode_u16(at) & 0xFFF | bank << 12)
		return Gen3Canvas.tilemap(dex.assets.bytes("tiles"), map_bytes, _palette(), Vector2i(30, 2), {"stride": 32}))


func _palette() -> PackedInt32Array:
	return Gen3Canvas.colors(dex.assets.bytes(screen.palette()))


func _info_map() -> Image: # An unknown page's marks take the plain colours, and a registered one's flicker between both.
	var plain: int = 16 if not dex.caught(species) else 0
	if _registered:
		plain = 8 if screen.clock & FLICKER != 0 else 0
	return art("info/%d/%d/%s" % [plain, _text_page, screen.palette()], func() -> Image:
		var colors: PackedInt32Array = _palette()
		for index: int in range(1, plain):
			colors[48 + index] = colors[index]
		var map_bytes: PackedByteArray = dex.assets.bytes("info_map").duplicate()
		for cell: int in PAGE_MARK if screen.engine == &"ruby" else []:
			map_bytes.encode_u16(cell * 2, map_bytes.decode_u16(cell * 2) + _text_page)
		return Gen3Canvas.tilemap(dex.assets.bytes("tiles"), map_bytes, colors, Vector2i(30, 20), {"stride": 32}))


func _write(canvas: Gen3Canvas, at: Vector2i, text: String) -> void:
	screen.box.font.draw(canvas.image, at, text, screen.ink())


func _draw_info(canvas: Gen3Canvas) -> void: # `PrintMonInfo`.
	var emerald: bool = screen.engine == &"emerald"
	var font: Gen3Font = screen.box.font
	var in_national: bool = dex.national_enabled() if _registered else (screen.list as Gen3DexList).national
	canvas.draw(_info_map(), Vector2i.ZERO)
	if _registered:
		var width: int = 240 if emerald else 208
		font.draw_centered(canvas.image, Rect2i(0 if emerald else 16, 0, width, 16), "POKéDEX registration completed.", screen.ink())
	_write(canvas, _layout["number"], ("<EXTRA_SYMBOL 8>" if emerald else "") + "%03d" % dex.number(species, in_national))
	_write(canvas, _layout["name"], dex.species_name(species))
	var known: bool = dex.caught(species)
	var category: String = String(_data.species(species)["dex"]["category"]) + " POKéMON" if known else UNKNOWN_CATEGORY
	var at: Vector2i = _layout["category"]
	_write(canvas, at if emerald else at + Vector2i(font.width(RUBY_REFERENCE) - font.width(category), 0), category)
	if emerald:
		_write(canvas, Vector2i(96, 57), "HT")
		_write(canvas, Vector2i(96, 73), "WT")
	if known:
		dex.draw_height(canvas, _layout["height"], species, font, screen.ink())
		dex.draw_weight(canvas, _layout["weight"], species, font, screen.ink())
		_draw_text(canvas)
		canvas.draw(art("footprint/%d" % species, func() -> Image: return dex.footprint(species, _footprint_color())), FOOTPRINT_AT)
	else:
		_write(canvas, (_layout["height"] as Vector2i) + Vector2i(Gen3Dex.FEET_AT.y, 0), "??'??”")
		_write(canvas, _layout["weight"], "????.? lbs.")
	if _spared != "mon":
		canvas.draw(dex.picture(species), _mon - Vector2i(32, 32))


func _draw_text(canvas: Gen3Canvas) -> void:
	var text: String = dex.page(species, _text_page)
	var at: Vector2i = _layout["text"]
	if at.x < 0:
		at.x = (Gen3Canvas.SIZE.x - screen.box.font.width(text)) / 2
	_write(canvas, at, text)


func _footprint_color() -> int:
	var colors: PackedInt32Array = Gen3Canvas.colors(_data.world_text_box().get("frame_palette", PackedByteArray()), true)
	return colors[FOOTPRINT_COLOR[screen.engine]]


func _draw_size(canvas: Gen3Canvas) -> void:
	canvas.draw(map("tiles", "size_map", screen.palette()), Vector2i.ZERO)
	var text: String = "SIZE COMPARED TO " + _events.player_name
	screen.box.font.draw_centered(canvas.image, Rect2i(0, int(_layout["size"]), 240, 16), text, screen.ink())
	var row: Dictionary = _data.species(species)["dex"]
	var trainer: Image = Gen3Pictures.trainer(_data, int(_layout["trainer"]) + clampi(_events.gender, 0, 1))
	_draw_shadow(canvas, "trainer", trainer, TRAINER, int(row["trainer_scale"]), int(row["trainer_offset"]))
	_draw_shadow(canvas, "mon", dex.picture(species), MON, int(row["pokemon_scale"]), int(row["pokemon_offset"]))


func _draw_shadow(canvas: Gen3Canvas, name: String, picture: Image, center: Vector2i, scale: int, offset: int) -> void:
	var shadow: Image = art("shadow/%s/%d" % [name, species], func() -> Image:
		var colors: PackedInt32Array = Gen3Canvas.colors(dex.assets.bytes("silhouette"))
		var pixels: PackedInt32Array = Gen3Trig.transformed(picture, [scale, 0, 0, scale]).get_data().to_int32_array()
		for index: int in pixels.size():
			pixels[index] = colors[1] if pixels[index] != 0 else 0
		return Image.create_from_data(64, 64, false, Image.FORMAT_RGBA8, pixels.to_byte_array()))
	canvas.draw(shadow, center + Vector2i(-32, offset - 32))


func _step_cry() -> void: # The host's `cry_samples` answers sixteen amplitudes of what is sounding, or none; the trace moves on two columns a frame.
	var hearing: Callable = screen._options.get("cry_samples", Callable())
	var samples: Array = hearing.call() if hearing.is_valid() else []
	_playing = not samples.is_empty()
	if _wave == null:
		_wave = _blank_wave()
	var tile: Image = _blank_wave()
	var next: Image = Image.create_empty(WAVE.size.x, WAVE.size.y, false, Image.FORMAT_RGBA8)
	var shift: int = 2
	next.blit_rect(_wave, Rect2i(shift, 0, WAVE.size.x - shift, WAVE.size.y), Vector2i.ZERO)
	next.blit_rect(tile, Rect2i(screen.clock * shift % 8, 0, shift, WAVE.size.y), Vector2i(WAVE.size.x - shift, 0))
	_wave = next
	for column: int in shift:
		_draw_segment(WAVE.size.x - shift + column, int(samples[screen.clock * shift % 16 + column]) if not samples.is_empty() else 0)
	_step_needle(samples)


func _blank_wave() -> Image:
	return art("wave", func() -> Image:
		var out := Gen3Canvas.new(Gen3Canvas.CLEAR, WAVE.size)
		var tile: Image = Gen3Canvas.tiles(dex.assets.bytes("wave_tile"), Gen3Canvas.colors(dex.assets.bytes("wave_palette"), true), 1, 0, 1)
		out.draw_wrapped(tile, Vector2i.ZERO, Rect2i(Vector2i.ZERO, WAVE.size))
		return out.image)


func _draw_segment(x: int, amplitude: int) -> void: # `DrawWaveformSegment`: a line from the last height to this one.
	var y: int = mini(((amplitude + 127) & 0xFF) * 256 / 1152, WAVE.size.y - 1)
	var colors: PackedInt32Array = Gen3Canvas.colors(dex.assets.bytes("wave_palette"), true)
	var shades: PackedByteArray = dex.assets.bytes("wave_colors")
	for at: int in range(mini(y, _wave_y), maxi(y, _wave_y) + 1):
		_wave.set_pixel(x, at, Color.hex(_hex(colors[shades[(at / 3 - 1) & 15] & 15])))
	_wave_y = y


static func _hex(color: int) -> int: # Canvas order to `Color.hex`'s.
	return (color & 0xFF) << 24 | (color >> 8 & 0xFF) << 16 | (color >> 16 & 0xFF) << 8 | 0xFF


func _step_needle(samples: Array) -> void: # `SpriteCB_CryMeterNeedle`, its target set twice in eight frames.
	if samples.is_empty():
		_needle.y = NEEDLE_REST
	elif screen.clock % 8 in [1, 5]:
		var peak: int = int(samples.max()) if screen.clock % 8 == 1 else int(samples[10])
		_needle.y = clampi(NEEDLE_REST - peak * 208 / 256, -NEEDLE_REST, NEEDLE_REST)
	_needle.x = int(move_toward(_needle.x, _needle.y, NEEDLE_STEP))


func _draw_cry(canvas: Gen3Canvas) -> void:
	if _wave != null:
		canvas.draw(_wave, WAVE.position)
	canvas.draw(art("cry/%s/%s" % [_playing, screen.palette()], func() -> Image:
		var colors: PackedInt32Array = _palette()
		colors[ARROW_INDEX] = Gen3FieldVram.rgba(ARROW_COLORS[int(_playing)])
		return Gen3Canvas.tilemap(dex.assets.bytes("tiles"), dex.assets.bytes("cry_map"), colors, Vector2i(30, 20), {"stride": 32})), Vector2i.ZERO)
	canvas.draw(art("meter", func() -> Image:
		return Gen3Canvas.tilemap(dex.assets.bytes("meter_tiles"), dex.assets.bytes("meter_map"), Gen3Canvas.colors(dex.assets.bytes("meter_palette")), Vector2i(10, 8), {"stride": 10})), METER_AT)
	var needle: Image = art("needle/%d" % _needle.x, func() -> Image:
		return Gen3Trig.turned(Gen3Canvas.tiles(dex.assets.bytes("needle_tiles"), Gen3Canvas.colors(dex.assets.bytes("needle_palette")), 8), -_needle.x))
	canvas.draw(needle, NEEDLE_CENTER - Vector2i(32, 32) + Vector2i(Gen3Trig.sine(_needle.x + 127), Gen3Trig.sine(_needle.x + 191)) * 24 / 256)
	_write(canvas, _layout["cry"], "CRY OF")
	_write(canvas, (_layout["cry"] as Vector2i) + Vector2i(0, 16), dex.species_name(species))
	canvas.draw(dex.picture(species), _mon - Vector2i(32, 32))
