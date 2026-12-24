class_name Gen3RentalScreen
extends Gen3MenuScreen # battle_factory_screen.c: what the pages that rent and swap the Battle Factory's Pokémon share.

const BALL_Y: int = 64
const ARROW_Y: int = 88
const STILL: int = 0
const ROCKING: int = 1
const BALL_ANIMS: Array = [
	[[0, 30], [Gen3SpriteAnim.END, 0]],
	[[16, 4], [0, 4], [32, 4], [0, 4], [16, 4], [0, 4], [32, 4], [0, 4], [0, 32], [16, 8], [0, 8], [32, 8], [0, 8], [16, 8], [0, 8], [32, 8], [0, 8], [Gen3SpriteAnim.END, 0]],
]
const REST: int = 32
const STRIPS: Array[int] = [1, 1, 4, 4, 8, 8, 16, 16, 32, 32, 64] # A picture's pane is a line that widens, then a shutter that opens.
const SHUTTER: int = 8
const PANE: int = 64
const PANE_Y: int = 32
const SHADE: int = 0xC0000000 # What `BLDALPHA_BLEND(11, 4)` leaves under a black line.
const INFO_AT := Vector2i(2, 125)
const OPTIONS_AT := Vector2i(183, 113)
const CURSOR_AT := Vector2i(176, 112)
const CATEGORY_RIGHT: int = 238
const NAME_RIGHT: int = 238
const NAME_Y: int = 17
const PULSE_STEP: int = 7
const PULSE_DEPTH: int = 6
const PULSE_REST: int = 15
const RED: int = 4 # The text palette's.

var balls: Array[Dictionary] = [] # `x`, whether it is `chosen`, its `anim` and how long it still `rests`.
var info: String = ""
var choices: Array = [] # The names of the open menu's texts.
var row: int = 0
var category: Dictionary = {} # Whose category and name are up.
var named: Dictionary = {}
var pulsing: bool = false
var dimness: int = 0 # How far the name has faded, in sixteenths.
var panes: Array = [] # `[x, mon]` for each picture.
var opened: int = 0 # The panes' frame, from none to [method _pane_frames].
var _opening: int = 0
var _darkening: bool = true
var _resting: int = 0
var _tick: int = 0
var _art: Gen3Assets
var _inks: PackedInt32Array
var _made: Dictionary = {}


func _init(game_data: GameData, event_data: Gen3EventData, screen_options: Dictionary = {}) -> void:
	super(game_data, event_data, screen_options)
	vocabulary = &"rental"
	_art = data.gen3_assets(&"rental")
	_inks = Gen3Canvas.colors(_art.bytes("text_palette"))


func add_ball(x: int, chosen: bool) -> void:
	balls.append({"x": x, "chosen": chosen, "anim": Gen3Scene.anim(BALL_ANIMS), "rests": 0})


func animate() -> void:
	balls.map(_rock)
	if _opening != 0:
		opened = clampi(opened + _opening, 0, _pane_frames())
		if opened == 0 or opened == _pane_frames():
			_opening = 0
	_pulse()


func _rock(ball: Dictionary) -> void: # `SpriteCB_Pokeball`.
	var anim: Gen3SpriteAnim = ball["anim"]
	if not bool(ball["chosen"]):
		anim.start_if_different(STILL)
	elif not anim.ended:
		anim.start_if_different(ROCKING)
	elif int(ball["rests"]) != 0:
		ball["rests"] = int(ball["rests"]) - 1
	elif events.random.next() % 5 == 0:
		anim.start(STILL)
		ball["rests"] = REST
	else:
		anim.start(ROCKING)
	anim.animate()


func _pulse() -> void: # `Select_Task_FadeSpeciesName`.
	if _resting != 0:
		_resting -= 1
		return
	if not pulsing:
		return
	_tick += 1
	if _tick == PULSE_STEP:
		_tick = 0
		dimness += 1 if _darkening else -1
	if dimness >= PULSE_DEPTH:
		_darkening = false
	elif dimness == 0:
		_darkening = true
		_resting = PULSE_REST


func pulse_back() -> void: # A new name comes up out of the dark.
	_tick = 0
	dimness = PULSE_DEPTH
	_darkening = false


static func _pane_frames() -> int:
	return STRIPS.size() + 1 + SHUTTER + 1


func show_panes(shown: Array) -> void:
	panes = shown
	opened = 0
	_opening = 1


func hide_panes() -> void:
	_opening = -1


func moving() -> bool:
	return _opening != 0


func open_choices(names: Array) -> void:
	choices = names
	row = 0


func picked() -> int: # The open menu's row once A picks it, [constant CANCELLED] for B, or -2.
	if PokeButton.A in pressed or PokeButton.B in pressed:
		sound("select")
		return row if PokeButton.A in pressed else CANCELLED
	var step: int = int(PokeButton.DOWN in repeated) - int(PokeButton.UP in repeated)
	if step != 0:
		sound("select")
		row = posmod(row + step, choices.size())
	return -2


func summary(party: Array, index: int, then: Callable) -> void: # [param then] gets the place of the last one looked at.
	nest(Gen3SummaryScreen.new(data, events, {"party": party, "index": index, "locked": true, "frame": setting("frame"), "text_speed": setting("text_speed")}), func(answer: Dictionary) -> void:
		resume(then.bind(int(answer.get("index", index)))))


func _drawn(name: String, columns: int, first: int = 0, count: int = -1, palette: String = "button_palette") -> Image:
	var key: Array = [name, first, palette]
	if not _made.has(key):
		_made[key] = Gen3Canvas.tiles(_art.bytes(name), Gen3Canvas.colors(_art.bytes(palette)), columns, first, count)
	return _made[key]


func _back() -> Image:
	if not _made.has("back"):
		_made["back"] = Gen3Canvas.tilemap(_art.bytes("tiles"), _art.bytes("map"), Gen3Canvas.colors(_art.bytes("palette")), Vector2i(30, 20), {"stride": 32})
	return _made["back"]


func _pane() -> Image:
	if not _made.has("pane"):
		var palette := PackedInt32Array()
		palette.resize(32)
		palette.append_array(Gen3Canvas.colors(_art.bytes("pane_palette")))
		palette.resize(48)
		var pane: Image = Gen3Canvas.glow(Gen3Canvas.tilemap(_art.bytes("pane_tiles"), _art.bytes("pane_map"), palette, Vector2i(8, 8)), 11, 4)
		pane.convert(Image.FORMAT_RGBA8)
		_made["pane"] = pane
	return _made["pane"]


func print_text(canvas: Gen3Canvas, at: Vector2i, text: Variant, right: bool = false) -> void: # `AddTextPrinterParameterized`: white on its own black.
	var width: int = font.width(text)
	var from: Vector2i = at - Vector2i(width if right else 0, 0)
	canvas.fill(Rect2i(from, Vector2i(width, 15)), Gen3FieldVram.rgba(0)) # The windows end there.
	font.draw(canvas.image, from, text, pair(_inks, [2, 3]))


func text_of(name: String) -> PackedByteArray:
	return _art.bytes("text_%s" % name)


func draw(canvas: Gen3Canvas) -> void:
	canvas.draw(_back(), Vector2i.ZERO)
	for ball: Dictionary in balls:
		canvas.draw(_drawn("balls", 4, maxi((ball["anim"] as Gen3SpriteAnim).image, 0), 16, "chosen_ball_palette" if bool(ball["chosen"]) else "ball_palette"), Vector2i(int(ball["x"]) - 16, BALL_Y - 16))


func centered_arrow(canvas: Gen3Canvas, x: int) -> void:
	canvas.draw(_drawn("arrow", 2), Vector2i(x - 8, ARROW_Y - 8))


func draw_page(canvas: Gen3Canvas, title: String) -> void: # What lies over the balls.
	_draw_panes(canvas)
	print_text(canvas, Vector2i(2, 17), text_of(title))
	if not category.is_empty():
		print_text(canvas, Vector2i(CATEGORY_RIGHT, 1), "%s POKéMON" % String(data.dex_entry(int(category["species"])).get("category", "")), true)
	if not named.is_empty():
		_draw_name(canvas)
	if not info.is_empty():
		print_text(canvas, INFO_AT, text_of(info))
	if not choices.is_empty():
		canvas.draw(_drawn("cursor_left", 4), CURSOR_AT + Vector2i(0, row * 16))
		canvas.draw(_drawn("cursor_right", 4), CURSOR_AT + Vector2i(32, row * 16))
	for index: int in choices.size():
		font.draw(canvas.image, OPTIONS_AT + Vector2i(0, index * 16), text_of(choices[index]), pair(_inks, [2, 0]))


func _draw_name(canvas: Gen3Canvas) -> void:
	var title: String = String(data.species(int(named["species"])).get("name", ""))
	var ink: int = Gen3FieldVram.rgba(Gen3Palette.blend_color(_art.bytes("text_palette").decode_u16(RED * 2), dimness, 0))
	font.draw(canvas.image, Vector2i(NAME_RIGHT - font.width(title), NAME_Y), title, PackedInt32Array([ink, 0]))


func _draw_panes(canvas: Gen3Canvas) -> void:
	if opened == 0:
		return
	var tall: int = mini((opened - STRIPS.size() - 1) * SHUTTER, PANE)
	for pane: Array in panes:
		if opened <= STRIPS.size():
			var wide: int = STRIPS[opened - 1]
			canvas.fill(Rect2i(int(pane[0]) + (PANE - wide) / 2, BALL_Y, wide, 1), SHADE)
		elif tall > 0:
			canvas.draw(_pane(), Vector2i(int(pane[0]), PANE_Y + (PANE - tall) / 2), Rect2i(0, (PANE - tall) / 2, PANE, tall))
		if opened == _pane_frames():
			canvas.draw(Gen3Pictures.mon(data, pane[1]), Vector2i(int(pane[0]), PANE_Y))
