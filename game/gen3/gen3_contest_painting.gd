class_name Gen3ContestPainting
extends Gen3MenuScreen # `CB2_ContestPainting`: a winner's portrait in its frame, which comes out of a mosaic and goes back into one.

const ARTIST: StringName = &"artist" # Where it hangs: on the easel, in the lobby or in the museum.
const LOBBY: StringName = &"lobby"
const MUSEUM: StringName = &"museum"
const LOBBY_FRAME: int = 5
const TILES := Vector2i(32, 20)
const EASEL_CELL: int = 0x1015
const EASEL := Rect2i(6, 2, 18, 10) # The cells of the frame that the easel keeps,
const EASEL_EDGE := Rect2i(7, 2, 16, 1) # and its top, one cell over and over.
const PORTRAIT := Vector2i(88, 24)
const CAPTION := Rect2i(16, 112, 208, 32) # Emerald's window, whose text is centred.
const GLYPH_HEIGHT: int = 15
const RUBY_CAPTION: Dictionary = {LOBBY: Vector2i(49, 112), MUSEUM: Vector2i(25, 112)}
const BLURRED: int = 30 # Twice the mosaic's size.
const LIGHT_STEPS: int = 32 # `FAST_FADE_IN_FROM_BLACK`: the background and the objects take turns to gain two levels.
const LIGHT_ENDS: int = 37 # `softwareFadeFinishingCounter`.

var portrait: Dictionary
var place: StringName
var _dots: PackedInt32Array
var _map: PackedByteArray
var _border: int
var _blur: int = BLURRED
var _lit: int = 1
var _leaving: bool = false


func _init(game_data: GameData, event_data: Gen3EventData, screen_options: Dictionary = {}) -> void:
	super(game_data, event_data, screen_options)
	vocabulary = &"painting"
	portrait = options["portrait"]
	place = options["place"]
	fade = 0
	var kind: int = int(portrait["category"])
	var category: int = kind if place == LOBBY else kind / Gen3ContestWinners.CAPTIONS
	_border = LOBBY_FRAME if place == LOBBY else category
	var assets: Gen3Assets = data.gen3_assets(&"painting")
	_map = assets.bytes("map_%d" % _border)
	if place == ARTIST:
		_map = _on_easel(_map)
	_dots = Gen3ContestPainter.paint(Gen3Pictures.pixels(data, portrait), Gen3Pictures.palette(data, portrait), category, int(portrait["personality"]), assets.bytes("points"))
	task(_brighten)


static func _on_easel(frame_map: PackedByteArray) -> PackedByteArray: # `LoadContestPaintingFrame`'s bare background and what it copies onto it.
	var out := PackedByteArray()
	out.resize(TILES.x * TILES.y * 2)
	for cell: int in TILES.x * TILES.y:
		var at := Vector2i(cell % TILES.x, cell / TILES.x)
		var from: int = EASEL_EDGE.position.y * TILES.x + EASEL_EDGE.position.x if EASEL_EDGE.has_point(at) else cell
		out.encode_u16(cell * 2, frame_map.decode_u16(from * 2) if EASEL.has_point(at) else EASEL_CELL)
	return out


func animate() -> void:
	if _leaving:
		_blur = mini(_blur + 1, BLURRED)


func _brighten() -> void:
	_blur = maxi(_blur - 1, 0)
	_lit += 1
	if _lit >= LIGHT_ENDS:
		task(_hold)


func _hold() -> void:
	_blur = 0
	if PokeButton.A in pressed or PokeButton.B in pressed:
		_leaving = true
		leave({})


func picture() -> Image:
	var canvas := Gen3Canvas.new()
	var light: int = _light((_lit + 1) / 2)
	canvas.draw(Gen3Canvas.tilemap(data.gen3_assets(&"painting").bytes("tiles_%d" % _border), _map, _shaded(_palette("palettes"), light), Vector2i(Gen3Canvas.SIZE.x / 8, TILES.y), {"stride": TILES.x}), Vector2i.ZERO)
	if place != ARTIST:
		_print_caption(canvas, light)
	canvas.draw(_hung(_light(_lit / 2)), PORTRAIT)
	if _blur > 1:
		canvas.image = Gen3Canvas.mosaic(canvas.image, _blur / 2 + 1)
	canvas.fade(fade)
	return canvas.image


static func _light(steps: int) -> int: # The most a colour's channels may show.
	return Gen3ContestPainter.FULL if steps >= LIGHT_STEPS / 2 else steps * 2


func _palette(name: String) -> PackedInt32Array:
	var bytes: PackedByteArray = data.gen3_assets(&"painting").bytes(name)
	var out := PackedInt32Array()
	for at: int in range(0, bytes.size(), 2):
		out.append(bytes.decode_u16(at) & Gen3ContestPainter.WHITE)
	return out


static func _shaded(halfwords: PackedInt32Array, light: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(halfwords.size())
	for at: int in halfwords.size():
		var color: int = halfwords[at]
		out[at] = Gen3Canvas.CLEAR if color == Gen3ContestPainter.CLEAR else Gen3FieldVram.rgba(mini(color & 31, light) | mini(color >> 5 & 31, light) << 5 | mini(color >> 10 & 31, light) << 10)
	return out


func _hung(light: int) -> Image:
	return Image.create_from_data(Gen3ContestPainter.SIDE, Gen3ContestPainter.SIDE, false, Image.FORMAT_RGBA8, _shaded(_dots, light).to_byte_array())


func _print_caption(canvas: Gen3Canvas, light: int) -> void:
	var assets: Gen3Assets = data.gen3_assets(&"ui") if engine == &"ruby" else data.gen3_assets(&"menu")
	var bytes: PackedByteArray = assets.bytes("text_palette" if engine == &"ruby" else "message_palette")
	var shades := PackedInt32Array()
	for index: int in [metrics["ink"][0], metrics["ink"][1], metrics["paper"]]:
		shades.append(bytes.decode_u16(index * 2))
	shades = _shaded(shades, light)
	var ink: PackedInt32Array = shades.slice(0, 2)
	var text: String = _caption()
	if engine == &"ruby":
		font.draw(canvas.image, RUBY_CAPTION[place], text, ink)
		return
	var at: Vector2i = CAPTION.position + Vector2i((CAPTION.size.x - font.width(text)) / 2, 1)
	for line: String in text.split("\n"): # Each letter brings its own paper to the bare wall.
		canvas.fill(Rect2i(at, Vector2i(font.width(line), GLYPH_HEIGHT)), shades[2])
		font.draw(canvas.image, at, line, ink)
		at.y += font.height()


func _caption() -> String:
	var kind: int = int(portrait["category"])
	if engine == &"ruby":
		if place == MUSEUM:
			return words("around_%d" % (kind * 2)) + portrait["nickname"] + words("around_%d" % (kind * 2 + 1))
		return words("category_%d" % kind) + words("winner") + portrait["trainer"] + words("of") + portrait["nickname"]
	if place == MUSEUM:
		return words("museum_%d" % kind, {1: portrait["nickname"]})
	return words("lobby", {1: "%s %s" % [Gen3ScriptServices.CONTEST_NAMES[kind], words("rank_%d" % int(portrait["rank"]))], 2: portrait["trainer"], 3: portrait["nickname"]})
