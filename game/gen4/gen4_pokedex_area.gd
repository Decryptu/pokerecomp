class_name Gen4PokedexArea
extends Gen4PokedexView

## Where a species lives, on the map of Sinnoh (`ov21_021DC9BC.c`), and the sky under it, in which the sun or
## the moon is moved to look at another time of day (`ov21_021DDD2C.c`).

enum Member { WALKED = 30, SPECIAL = 31, MAIN = 33, SUB = 34, MAP = 64, SUB_MAP = 69, MORNING_COLOURS = 15 }
enum Colours { BUTTONS = 11, ICONS = 14 }
const REVEALED: Array[Array] = [[67, Vector2i(11, 8)], [65, Vector2i(13, 8)], [68, Vector2i(25, 16)], [66, Vector2i(28, 7)]] ## The part of the map each hidden place adds.
const SPRING_PATH: int = 2
const PICTURE := Vector2i(40, 120)
const TIME_NAME := Vector2i(8, 32)
const TIME_SIZE := Vector2i(9, 2)
const WORDS_ROW: int = 2
const NOWHERE := Vector2i(160, 96)
const NOWHERE_SIGN: int = 2 ## Among the icons.
const FIELDS := Vector2i(89, 30)
const CAVES := Vector2i(92, 32)
const FEEBAS: int = 349
const FEEBAS_RISE: int = 18 ## The lake it lives in takes the whole of the mountain's mark.
const MARK_ROW: int = 8
const EDGES_SIZE := Vector2i(256, 8)
const BEAT: int = 32 ## Steps in which fields, then caves, come and go.
const WHOLE: int = 16
const SKY_ROW: int = 2
const SKY: Array[Vector2i] = [Vector2i(32, 128), Vector2i(128, 96), Vector2i(224, 128)]
const SKY_RADIUS: float = 32.0
const OUTLINE := Vector2i(32, 32)
const LEFTMOST: int = 24
const RIGHTMOST: int = 246
const HIGHEST: int = 64
const LOWEST: int = 132
const HILL: int = 48 ## How much further down it goes at the sides.
const HILL_FROM: int = 40
const THIRD: int = 85

var time: Gen4PokedexPlaces.Part
var _name: Gen4Window
var _nowhere: Array[CanvasItem] = []
var _marks: Array[Gen4Sprite] = []
var _beat: int = 0
var _light: Gen4Sprite
var _light_at: Vector2i
var _held: Vector2i = Gen4Pad.NO_TOUCH ## Where in the sun the pen is.
var _shades: Array[Vector2i] = [] ## Colours still to come on the way to another time: archive member and row.


static func time_at(hour: int) -> Gen4PokedexPlaces.Part: ## Twilight counts as the day.
	match Gen4MapViewLight.part_of_day(hour):
		0: return Gen4PokedexPlaces.Part.MORNING
		1, 2: return Gen4PokedexPlaces.Part.DAY
	return Gen4PokedexPlaces.Part.NIGHT


func open_top() -> void:
	open_page(top, order.national, Gen4PokedexText.say(data, Gen4PokedexText.Entry.INFO + Gen4PokedexTabs.Tab.AREA))
	time = time_at(int(Time.get_datetime_dict_from_system()["hour"]))
	top.background(3, Member.MAIN, Member.MAP)
	for place: int in REVEALED.size():
		if Gen4FieldFlags.place_revealed(state, place):
			top.put_map(3, REVEALED[place][0], REVEALED[place][1])
	picture = top.picture(order.current(), PICTURE, Gen4PokedexArt.shown_as(data, state, order.current()))
	var text: String = Gen4PokedexText.say(data, Gen4PokedexText.Entry.AREA_UNKNOWN)
	var words: Gen4Window = top.words(Colours.ICONS, WORDS_ROW, Vector2i(16, 2), 30)
	words.position = NOWHERE + Vector2i(-top.font().text_width(text) / 2, -8)
	words.write(top.font(), text)
	_nowhere = [top.sprite(Gen4PokedexArt.SIZE_ICONS, Colours.ICONS, NOWHERE_SIGN, NOWHERE, 31, 1), words]
	_name = top.words(Colours.ICONS, WORDS_ROW, TIME_SIZE)
	_name.position = TIME_NAME
	_show_places()


func _show_places() -> void: ## `PokedexMapDisplay`'s part that changes with the time of day.
	var places := Gen4PokedexPlaces.new(data, order.current(), time, Gen4PokedexRecords.is_national(state), Gen4FieldFlags.place_revealed(state, SPRING_PATH))
	_name.fill(0)
	_name.write_centred(top.font(), Gen4PokedexText.say(data, Gen4PokedexText.Entry.MORNING + time))
	for sign: CanvasItem in _nowhere:
		sign.visible = places.is_empty()
	_draw_fields(places)
	top.remove(_marks)
	_marks.clear()
	var feebas: bool = order.current() == FEEBAS
	for cave: Dictionary in places.caves:
		var shape: int = (4 if feebas else 0) if cave["coronet"] else 2
		var at: Vector2i = CAVES + Vector2i(cave["at"]) * Gen4PokedexPlaces.CELL - Vector2i(0, FEEBAS_RISE if feebas else 0)
		_marks.append(top.sprite(Gen4PokedexArt.DUNGEONS, Colours.ICONS, shape + int(cave["special"]), at, 31))
	_pulse()


func _draw_fields(places: Gen4PokedexPlaces) -> void:
	var canvas := Image.create_empty(Gen4Surface.SIZE.x, Gen4Surface.SIZE.y, false, Image.FORMAT_R8)
	Gen4PokedexPlaces.draw(canvas, places.special, _edges(Member.SPECIAL), FIELDS)
	Gen4PokedexPlaces.draw(canvas, places.walked, _edges(Member.WALKED), FIELDS)
	var layer: Gen4Layer = top.surface.layer(1)
	layer.put_tiles(Nds2d.image_to_tiles(canvas))
	layer.fill(Rect2i(Vector2i.ZERO, Gen4Surface.SIZE / Nds2d.TILE), MARK_ROW << 12, Gen4Surface.SIZE.x / Nds2d.TILE)


func _edges(member: int) -> Image:
	return Nds2d.tiles_to_image(Nds2d.characters(top.files.unpacked(top.archive, member))["pixels"], EDGES_SIZE.x / Nds2d.TILE)


func _pulse() -> void: ## `ov21_021DDC14`
	var at: int = _beat % BEAT
	var strength: int = at if at < WHOLE else BEAT - at
	var caves: bool = _beat >= BEAT
	top.surface.layer(1).add_up(0 if caves else strength, WHOLE)
	for mark: Gen4Sprite in _marks:
		mark.visible = caves
		mark.modulate.a = float(strength) / WHOLE
	_beat = (_beat + 1) % (BEAT * 2)


# The sky.


func open_bottom() -> void:
	bottom.background(2, Member.SUB, Member.SUB_MAP)
	_light = bottom.sprite(Gen4PokedexArt.TIMES, Colours.BUTTONS, time, SKY[time], 31)
	_light_at = SKY[time]
	_shades = [Vector2i(Member.MORNING_COLOURS + time, 0)]
	_colour_sky()


func step(pad: Gen4Pad) -> void:
	var before: Gen4PokedexPlaces.Part = time
	if pad.touch == Gen4Pad.NO_TOUCH:
		_held = Gen4Pad.NO_TOUCH
		if tabs.body and tabs.by_keys == 2:
			_step_time(int(pad.hit(PokeButton.RIGHT)) - int(pad.hit(PokeButton.LEFT)))
	elif pad.touched_in(Rect2i(Vector2i.ZERO, Gen4Surface.SIZE)) and Vector2(pad.touch - _light_at).length() <= SKY_RADIUS:
		page.sound(&"SEQ_SE_DP_DECIDE")
		_held = pad.touch - _light_at
	elif _held != Gen4Pad.NO_TOUCH:
		_light_at.x = clampi(pad.touch.x - _held.x, LEFTMOST, RIGHTMOST)
		_light_at.y = clampi(pad.touch.y - _held.y, HIGHEST, LOWEST + _slope(_light_at.x))
		time = mini(_light_at.x / THIRD, Gen4PokedexPlaces.Part.NIGHT) as Gen4PokedexPlaces.Part
	if time != before:
		_shades = [
			Vector2i(Member.MORNING_COLOURS + before, 1 if before > time else 2), Vector2i(Member.MORNING_COLOURS + time, 1 if before < time else 2),
			Vector2i(Member.MORNING_COLOURS + time, 0),
		]
		_show_places()
	_light.play(time)
	_light.position = _light_at
	_colour_sky()
	if tabs.body:
		tabs.point(_light_at, OUTLINE)
	_pulse()


func _step_time(way: int) -> void:
	if way != 0:
		time = clampi(time + way, Gen4PokedexPlaces.Part.MORNING, Gen4PokedexPlaces.Part.NIGHT) as Gen4PokedexPlaces.Part
		_light_at = SKY[time]


static func _slope(x: int) -> int: ## `ov21_021DE5DC`
	if x < HILL_FROM or x > Gen4Surface.SIZE.x - HILL_FROM:
		return HILL
	return HILL - int(sin(PI * (x - HILL_FROM) / (Gen4Surface.SIZE.x - HILL_FROM * 2)) * HILL)


func _colour_sky() -> void: ## `ov21_021DE4D4`: another time comes in over three steps.
	if not _shades.is_empty():
		var shade: Vector2i = _shades.pop_front()
		bottom.surface.colours.load(bottom.files, Gen4PokedexArt.ARCHIVE, shade.x, SKY_ROW, 1, shade.y)
