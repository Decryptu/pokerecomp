class_name Gen3Scene
extends Gen3Screen # What the scenes outside the field share: `ReadKeys`' repeat, the whole-screen palette fade, cached pictures and one-shot text.

const REPEAT_START: int = 40 # `InitKeys`.
const REPEAT_CONTINUE: int = 5
const BLACK: int = 0
const WHITE: int = 0x7FFF
const BAR_END: int = 236
const WHITE_ALPHA: int = 0xFFFF # `RGB_WHITEALPHA`, which fades to the same white.
const SE_WIN_OPEN: int = 6 # The numbers all three engines share.
const SE_BALL: int = 23
const ICON_TILES: int = 16 # keypad_icons.png's tiles a row.

var data: GameData
var engine: StringName
var font: Gen3Font
var ui: Gen3Assets
var shared: Gen3Assets
var clock: int = 0
var held: Array[int] = []
var pressed: Array[int] = []
var repeated: Array[int] = [] # `gMain.newAndRepeatedKeys`.
var shade: int = 0 # The fade's sixteenths as the last frame showed them.
var shade_color: int = BLACK
var tints: Dictionary = {} # `[sixteenths, colour]` by a name the scene gives some of its palettes, which [method tint] fades alone.
var _repeat_start: int = REPEAT_START
var _repeat_left: int = REPEAT_START
var _repeat_held: Array[int] = []
var _fader := Gen3Palette.new()
var _tinted: Array = []
var _images: Dictionary = {}
var _colors: Dictionary = {}


func _init(game_data: GameData) -> void:
	data = game_data
	engine = Gen3FieldInput.ENGINES[data.id]
	ui = data.gen3_assets(&"ui")
	shared = data.gen3_assets(&"scene")
	font = Gen3Font.new(ui, engine)


func frame(held_buttons: Array[int], pressed_buttons: Array[int]) -> void:
	if finished:
		return
	_read_keys(held_buttons, pressed_buttons)
	_step()
	_step_fade()
	clock += 1


func _step() -> void:
	pass


func _read_keys(held_buttons: Array[int], pressed_buttons: Array[int]) -> void:
	held = held_buttons
	pressed = pressed_buttons
	repeated = pressed_buttons
	if not held.is_empty() and held == _repeat_held:
		_repeat_left -= 1
		if _repeat_left == 0:
			repeated = held
			_repeat_left = REPEAT_CONTINUE
	else:
		_repeat_left = _repeat_start
	_repeat_held = held.duplicate()


func hit(button: int) -> bool:
	return button in pressed


func fade(delay: int, from: int, to: int, color: int = BLACK) -> void: # `BeginNormalPaletteFade(PALETTES_ALL)`, on the picture instead of the colours.
	tint([], delay, from, to, color)


func tint(names: Array, delay: int, from: int, to: int, color: int) -> void: # The same fade over the palettes [param names] stand for, or over all of them for none.
	if _fader.begin_fade(0, delay, from, to, color):
		_tinted = names
		if names.is_empty():
			shade_color = color & WHITE
		_show_fade(from)


func _show_fade(level: int) -> void:
	if _tinted.is_empty():
		shade = level
	for part: Variant in _tinted:
		tints[part] = [level, _fader.fade_color]


func fading() -> bool: # `gPaletteFade.active`.
	return _fader.fade_active


func _step_fade() -> void:
	if not _fader.fade_active:
		return
	var level: int = _fader.fade_y
	var on_bg: bool = not _fader.fade_obj_toggle and not _fader.fade_finishing
	if _fader.update_fade() == Gen3Palette.Status.ACTIVE and on_bg:
		_show_fade(level)


func play(id: int) -> void: # `PlaySE`.
	sounds.append({"kind": "sound", "id": id})


func music(id: int) -> void: # `PlayBGM`.
	sounds.append({"kind": "music", "id": id})


func fanfare(id: int) -> void: # `PlayFanfare`.
	sounds.append({"kind": "fanfare", "id": id})


func fade_music(speed: int) -> void: # `FadeOutBGM`.
	sounds.append({"kind": "music_fade", "speed": speed})


func cry(species: int) -> void:
	sounds.append({"kind": "cry", "species": species, "mode": 0})


func shaded(canvas: Gen3Canvas) -> Image:
	canvas.fade(shade, shade_color)
	return canvas.image


func cached(key: Variant, make: Callable) -> Image:
	if not _images.has(key):
		_images[key] = make.call()
	return _images[key]


func colors_of(name: String, assets: Gen3Assets = null, opaque: bool = false) -> PackedInt32Array: # One of the section's palettes, decoded once.
	var key: Array = ["colors", name, assets, opaque]
	if not _colors.has(key):
		_colors[key] = Gen3Canvas.colors((assets if assets != null else shared).bytes(name), opaque)
	return _colors[key]


func window_frame(index: int = -1) -> Image: # A menu window's nine tiles: the OPTION screen's frame [param index], or below 0 the engine's own (`LoadStdWindowGfx` on FireRed).
	return cached(["window_frame", index], func() -> Image:
		if index < 0 and shared.has("std_window"):
			return Gen3Canvas.tiles(shared.bytes("std_window"), Gen3Canvas.colors(shared.bytes("window_palettes").slice(0x60, 0x80)), 9)
		var run: PackedByteArray = shared.bytes("frames")
		var at: int = maxi(index, 0) * Gen3SceneAssets.FRAME_BYTES
		if at >= run.size():
			at = 0
		var row: PackedByteArray = run.slice(at, at + Gen3SceneAssets.FRAME_BYTES)
		return Gen3Canvas.tiles(row, Gen3Canvas.colors(row.slice(Gen3SceneAssets.FRAME_TILES)), 9, 0, 9))


func tinted(key: Variant, source: Image, coefficient: int, color: int) -> Image: # `BlendPalette` on a drawn sprite.
	if coefficient <= 0:
		return source
	return cached(["tinted", key, coefficient, color], func() -> Image:
		var paint := Color.hex(0)
		for channel: int in 3:
			paint[channel] = ((color >> (channel * 5)) & 31) / 31.0
		paint.a = coefficient / 16.0
		var over: Image = Image.create_empty(source.get_width(), source.get_height(), false, Image.FORMAT_RGBA8)
		over.fill(paint)
		var out: Image = source.duplicate()
		out.blend_rect_mask(over, source, Rect2i(Vector2i.ZERO, source.get_size()), Vector2i.ZERO)
		return out)


func thinned(key: Variant, source: Image, sixteenths: int) -> Image: # A sprite under `BLDALPHA_BLEND(sixteenths, 16 - sixteenths)`.
	if sixteenths >= 16:
		return source
	return cached(["thinned", key, sixteenths], func() -> Image:
		var bytes: PackedByteArray = source.get_data()
		for at: int in range(3, bytes.size(), 4):
			bytes[at] = bytes[at] * sixteenths >> 4
		return Image.create_from_data(source.get_width(), source.get_height(), false, Image.FORMAT_RGBA8, bytes))


func portrait(species: int) -> Image: # A species' front as `CreateMonPicSprite(species, SHINY_ODDS, 0)` shows it, never shiny.
	return Gen3Pictures.mon(data, {"species": species, "ot_id": 8})


func person(graphics_id: int, sequence: int) -> Gen3SpriteAnim: # One of the field's people on a page of their own, for the page to step.
	var graphics: Dictionary = data.world_object_graphics(graphics_id)
	var out := Gen3SpriteAnim.new()
	out.anims = graphics.get("anims", [])
	out.images = graphics.get("images", [])
	out.start(sequence)
	return out


func person_image(graphics_id: int, shown: Gen3SpriteAnim) -> Image: # Nothing before their first step.
	if shown.tiles.is_empty():
		return Gen3Canvas.solid(Vector2i(16, 32), Gen3Canvas.CLEAR)
	var drawn: Image = cached(["person", graphics_id, shown.image], func() -> Image:
		var colors: PackedByteArray = data.world_object_palette(int(data.world_object_graphics(graphics_id)["palette_tag"]))
		return Gen3Canvas.tiles(data.world_sprite_image(int(shown.tiles[0]), int(shown.tiles[1])), Gen3Canvas.colors(colors), 2))
	return cached(["person", graphics_id, shown.image, "flipped"], Gen3Canvas.flipped.bind(drawn)) if shown.h_flip else drawn


static func centered(canvas: Gen3Canvas, sprite: Image, at: Vector2i) -> void: # A sprite's `x` and `y` name its middle.
	canvas.draw(sprite, at - sprite.get_size() / 2)


static func sine(index: int, amplitude: int) -> int: # `Sin`.
	return amplitude * Gen3Trig.SINE[index & 255] >> 8


static func cosine(index: int, amplitude: int) -> int:
	return sine(index + 64, amplitude)


static func brightened(palette: PackedByteArray, index: int, levels: Vector3i) -> PackedByteArray: # `MultiplyInvertedPaletteRGBComponents` on one colour of sixteen.
	var out: PackedByteArray = palette.duplicate()
	var color: int = palette.decode_u16(index * 2)
	var mixed: int = 0
	for channel: int in 3:
		var value: int = (color >> (channel * 5)) & 31
		mixed |= (value + ((31 - value) * levels[channel] >> 4)) << (channel * 5)
	out.encode_u16(index * 2, mixed)
	return out


static func blended(palette: PackedByteArray, coefficient: int, color: int) -> PackedByteArray: # `BlendPalette` on a copy.
	var out: PackedByteArray = palette.duplicate()
	for index: int in palette.size() >> 1:
		out.encode_u16(index * 2, Gen3Palette.blend_color(palette.decode_u16(index * 2), coefficient, color))
	return out


func write(target: Image, at: Vector2i, text: Variant, palette: PackedInt32Array, ink: Array, options: Dictionary = {}) -> int: # `AddTextPrinterParameterized3` at speed 0. [param ink] is the text and shadow indices. Options: `style`, `line` and `cell`, a fixed or least letter width. Returns the x after the text.
	var codes: PackedByteArray = text if text is PackedByteArray else Gen3Text.encode(String(text))
	var pen: Vector2i = at
	var index: int = 0
	var colors: Array = ink.duplicate()
	var style: StringName = options.get("style", Gen3Font.NORMAL)
	while index < codes.size() and codes[index] != Gen3Text.EOS:
		var code: int = codes[index]
		match code:
			Gen3Text.NEWLINE: pen = Vector2i(at.x, pen.y + int(options.get("line", 16)))
			Gen3Text.EXT_CTRL_CODE: pen.x = _control(codes, index + 1, pen.x, at.x, colors)
			0xF8: pen.x += _keypad(target, pen, codes[index + 1], palette)
			_:
				var glyph := PackedInt32Array([palette[colors[0]], palette[colors[1]]])
				var end: int = font.draw(target, pen, PackedByteArray([code]), glyph, style)
				pen.x = maxi(end, pen.x + int(options.get("cell", 0)))
		index += maxi(Gen3Text.unit_width(data.id, codes, index), 1)
	return pen.x


func plain(codes: Variant) -> String: # Encoded text as the save keeps it.
	return Gen3Text.decode_fixed(data.id, codes, 0, codes.size()) if codes is PackedByteArray else String(codes)


func _control(codes: PackedByteArray, at: int, pen: int, left: int, colors: Array) -> int:
	match codes[at]:
		1: colors[0] = codes[at + 1]
		3: colors[1] = codes[at + 1]
		4:
			colors[0] = codes[at + 1]
			colors[1] = codes[at + 3]
		13, 18: return left + codes[at + 1]
		17: return pen + codes[at + 1]
		19: return maxi(pen, left + codes[at + 1])
	return pen


func _keypad(target: Image, at: Vector2i, icon: int, palette: PackedInt32Array) -> int: # `DrawKeypadIcon`.
	var row: int = icon * 4
	var table: PackedByteArray = shared.bytes("keypad_icons")
	if row + 4 > table.size():
		return 0
	var tile: int = table.decode_u16(row)
	var sheet: Image = cached(["keypad", palette], func() -> Image: return Gen3Canvas.tiles(shared.bytes("keypad_tiles"), palette, ICON_TILES))
	target.blend_rect(sheet, Rect2i(tile % ICON_TILES * 8, tile / ICON_TILES * 8, table[row + 2], table[row + 3]), at)
	return table[row + 2]


static func filled(text: PackedByteArray, buffers: Dictionary) -> PackedByteArray: # `StringExpandPlaceholders`: [param buffers] is encoded or plain text by placeholder id; one it lacks prints nothing.
	var out := PackedByteArray()
	var index: int = 0
	while index < text.size():
		if text[index] == Gen3Text.PLACEHOLDER and index + 1 < text.size():
			var value: Variant = buffers.get(text[index + 1], PackedByteArray())
			var codes: PackedByteArray = value if value is PackedByteArray else Gen3Text.encode(String(value))
			var end: int = codes.find(Gen3Text.EOS)
			out.append_array(codes if end < 0 else codes.slice(0, end))
			index += 2
		else:
			out.append(text[index])
			index += 1
	return out


static func anim(sequences: Array) -> Gen3SpriteAnim: # Each sequence is `[image, duration]` rows, or `[Gen3SpriteAnim.JUMP, command]`.
	var out := Gen3SpriteAnim.new()
	for sequence: Array in sequences:
		out.anims.append(sequence.map(func(row: Array) -> int: return int(row[0]) | int(row[1]) << 16))
	return out


static func played(time: Variant, spaced: bool = false) -> String: # `FormatPlayTime`, from `{hours, minutes}` or a count of seconds; Ruby spaces its colon.
	var seconds: int = int(time.get("hours", 0)) * 3600 + int(time.get("minutes", 0)) * 60 if time is Dictionary else int(time)
	return ("%d : %02d" if spaced else "%d:%02d") % [seconds / 3600, seconds / 60 % 60]


func text_speed(options: Dictionary) -> int: # A letter's frames, by the OPTION screen's TEXT SPEED.
	return int(Gen3Printer.SPEEDS[engine][clampi(int(options.get("text_speed", 1)), 0, 2)])


func map_image(name: String, tiles: String, palettes: PackedInt32Array, size: Vector2i, options: Dictionary = {}) -> Image: # One of this scene's text BGs, drawn once.
	return cached([name, tiles, options], func() -> Image:
		var assets: Gen3Assets = options.get("assets", shared)
		return Gen3Canvas.tilemap(assets.bytes(tiles), assets.bytes(name), palettes, size, options))


func battle_box() -> Image: # `gBattleTextboxTilemap`, the battle's empty message box.
	var assets: Gen3Assets = data.gen3_assets(&"evolution")
	return map_image("textbox_map", "textbox_tiles", colors_of("textbox_palette", assets), Vector2i(30, 20), {"assets": assets, "stride": 32})


func top_bar(title: PackedByteArray, words: PackedByteArray, colors: PackedInt32Array) -> Image: # `TopBarWindowPrintTwoStrings`, `HofPCTopBar_PrintPair` on Emerald.
	var canvas := Gen3Canvas.new(0, Vector2i(Gen3Canvas.SIZE.x, 16))
	canvas.fill(Rect2i(0, 0, 240, 16), colors[15])
	write(canvas.image, Vector2i(4, 1), title, colors, [1, 2], {"style": Gen3Font.NARROW if engine == &"firered" else Gen3Font.NORMAL})
	var right := Gen3Canvas.new(0)
	var width: int = write(right.image, Vector2i.ZERO, words, colors, [1, 2], {"style": Gen3Font.SMALL})
	canvas.draw(right.image, Vector2i(BAR_END - width, 1))
	return canvas.image
