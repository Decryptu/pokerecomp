class_name Gen4GeonetPage
extends Gen4RoutinePage

## The GeoNet globe of the Global Terminal (`wifi_earth.c`, HeartGold's overlay 69): on the upper screen where the player
## says they live, on the lower one the globe. Without a connection nobody else is on it.

enum Say { WELCOME, WHAT, REGISTER, COUNTRY, REGION, SURE }
enum Choice { SEE = 1, REGISTER, EXIT }
const BANKS: Dictionary = {&"diamond": 318, &"platinum": 356, &"heartgold": 186}
const FIRST_CHOICE: int = 10
const PLACE_TEXT: Dictionary = {&"heartgold": 14} ## Where the player's own place is told, and after it what the buttons do.
const PLACE_ELSEWHERE: int = 13
const QUIT_TEXT: Dictionary = {&"heartgold": 16}
const QUIT_ELSEWHERE: int = 12
const VIEW_TEXT: int = 13 ## Of HeartGold's second button.
const TEXT_LAYER: int = 2
const GRID_LAYER: int = 3
const GRID_ROWS: int = 4
const BEHIND: int = 0x4753
const MENU := Rect2i(19, 11, 12, 6)
const LIST := Rect2i(3, 2, 26, 14)
const PLACE := Rect2i(2, 1, 27, 6)
const ROWS: int = 7
const QUIT := Rect2i(25, 21, 6, 2)
const VIEW := Rect2i(1, 21, 6, 2)
const QUIT_AREA: Dictionary = {&"heartgold": Rect2i(192, 160, 65, 25)} ## Where the pen presses it.
const QUIT_AREA_ELSEWHERE := Rect2i(200, 168, 49, 17)
const VIEW_AREA := Rect2i(0, 160, 65, 25)
const BUTTON_COLOURS: Dictionary = {&"heartgold": {1: 0x7FFF, 2: 0x1CE7, 3: 0x4E72, 15: 0x7FFF}} ## Over the text's own.
const BUTTON_COLOURS_ELSEWHERE: Dictionary = {1: 0x4E56, 2: 0x3571, 3: 0x208C, 15: 0x7FFF}
const HOLD: int = 4 ## Steps in which a pen that is lifted has pressed A.
const STEADY: int = 4 ## HeartGold: the pixels it may have moved by.
const FARTHEST_DRAG: int = 0x3F
const DECIDED: StringName = &"SEQ_SE_DP_DECIDE"
const CHOSEN: StringName = &"SEQ_SE_DP_SELECT"
const ZOOMED: Dictionary = {&"platinum": &"SEQ_SE_PL_FTIMER03", &"heartgold": &"SEQ_SE_PL_FTIMER03"}

var state: Gen4State
var talk: Gen4Talk
var globe: Gen4GeonetGlobe
var _family: StringName
var _menu: Rect2i = MENU
var _decided: StringName = DECIDED
var _texts: PackedStringArray
var _geonet: Gen4Geonet
var _places: Array[Gen4Geonet.Place]
var _quit: Gen4Window
var _view: Gen4Window ## HeartGold's button for the nearest place.
var _watching: bool = false
var _reading: bool = false ## A place's name is on the screen.
var _pen: Array[int] = [] ## The buttons the pen stands for on this step.
var _drag := Vector2i.ZERO
var _pen_at := Vector2i.ZERO
var _hold: int = 0


func _init(game_data: GameData, game_state: Gen4State) -> void:
	super(game_data)
	state = game_state
	_furnish()
	fade(DARK, 0)


func _furnish() -> void:
	_family = Gen4Layout.family(data.id)
	_texts = data.gen4_text(BANKS[_family])
	_geonet = Gen4Geonet.new(data)
	_spread(Gen4GeonetGlobe.ARCHIVE, BEHIND)
	_quit = _button(QUIT, QUIT_TEXT.get(_family, QUIT_ELSEWHERE))
	if _family == &"heartgold":
		_view = _button(VIEW, VIEW_TEXT)
	talk = Gen4Talk.new(self, state.options)
	talk.layer = TEXT_LAYER
	talk.colours = Gen4Font.text_colours(data)
	talk.open_box()


func _spread(archive: StringName, behind: int) -> void: ## The grid on both screens and the globe before it.
	_places = _geonet.places(state)
	for surface: Gen4Surface in [top, bottom]:
		surface.layer(GRID_LAYER).load_tiles(files, archive, 5)
		surface.layer(GRID_LAYER).load_map(files, archive, 7)
		surface.colours.load(files, archive, 6, 0, GRID_ROWS)
		surface.set_priority(TEXT_LAYER, 0)
	top.colours.set_colour(0, Gen4Palette.colour_of(behind))
	bottom.colours.set_colour(0, Color.BLACK)
	globe = Gen4GeonetGlobe.over(bottom, files, _family, archive)


func _button(area: Rect2i, entry: int) -> Gen4Window:
	var out: Gen4Window = text_window(bottom, TEXT_LAYER, area)
	var colours: Dictionary = BUTTON_COLOURS.get(_family, BUTTON_COLOURS_ELSEWHERE)
	for index: int in colours:
		out.palette.set_colour(index, Gen4Palette.colour_of(colours[index]))
	out.fill(Gen4Font.PAPER)
	out.write_centred(Gen4Font.of(data, Gen4Font.BUTTONS), Gen4Text.plain(_texts[entry]))
	out.frame(data, Gen4Window.Frame.SYSTEM)
	out.visible = false
	return out


func step(pad: Gen4Pad) -> void:
	if _family == &"heartgold" and not _watching and pad.touched and not pad.hit(PokeButton.A):
		pad.pressed = pad.pressed.duplicate()
		pad.pressed.append(PokeButton.A)
	talk.step(pad)
	_go_on(pad)
	globe.step()


# --- The conversation ------------------------------------------------------------------------------------------

func _run() -> void:
	while fading():
		await stepped
	await _tell(Say.WELCOME)
	while _geonet.own(state).x == 0:
		await _tell(Say.WHAT)
		var rows: Array = Choice.values().map(func(choice: int) -> Array: return [_texts[FIRST_CHOICE + choice - 1], choice])
		var choice: int = await _pick(_menu, rows)
		if choice == Choice.SEE:
			await _watch()
		elif choice != Choice.REGISTER:
			leave()
			return
		elif await _agrees(Say.REGISTER):
			await _register()
	await _watch()
	leave()


func _register() -> void:
	while true:
		var country: int = await _choose_place(Say.COUNTRY, _geonet.countries())
		if country == Gen4List.CANCEL:
			return
		var regions: Array = _geonet.regions(country)
		var region: int = 0
		if not regions.is_empty():
			region = await _choose_place(Say.REGION, regions)
		if region != Gen4List.CANCEL:
			var window: Gen4Window = _tell_place("\n".join(_geonet.names(country, region)))
			if await _agrees(Say.SURE):
				_geonet.settle(state, country, region)
			_drop(window)
			return


func _choose_place(entry: Say, rows: Array) -> int:
	await _tell(entry)
	return await _pick(LIST, rows)


func _tell(entry: Say) -> void: ## `WiFiEarth_ShowMessage`
	talk.say(_texts[entry])
	await stepped
	while talk.printing():
		await stepped
	await stepped


func _agrees(entry: Say) -> bool:
	await _tell(entry)
	talk.yes_no()
	while talk.answer == Gen4List.NOTHING:
		await stepped
	return talk.answer == 1


func _pick(area: Rect2i, rows: Array) -> int: ## `WiFiEarth_CreateListMenu`
	var window: Gen4Window = text_window(top, TEXT_LAYER, area)
	window.frame(data, Gen4Window.Frame.SYSTEM)
	var list := Gen4List.new(window, Gen4Font.of(data), rows, ROWS)
	list.pager = Gen4List.Pager.PAD
	list.draw()
	var picked: int = Gen4List.NOTHING
	while picked == Gen4List.NOTHING:
		await stepped
		picked = list.step(_pad)
		if list.moved or picked != Gen4List.NOTHING:
			sound(CHOSEN)
	_drop(window)
	return picked


func _tell_place(text: String) -> Gen4Window: ## `WiFiEarth_ShowLocationInfo`
	var out: Gen4Window = text_window(top, TEXT_LAYER, PLACE)
	out.frame(data, Gen4Window.Frame.SYSTEM)
	out.fill(Gen4Font.PAPER)
	out.write(Gen4Font.of(data), text)
	return out


static func _drop(window: Gen4Window) -> void:
	window.get_parent().remove_child(window)
	window.free()


# --- The globe -------------------------------------------------------------------------------------------------

func _watch() -> void: ## Until it is left.
	var own: Vector2i = _geonet.own(state)
	var told: Gen4Window = null
	if own.x != 0:
		var names: PackedStringArray = _geonet.names(own.x, own.y)
		told = _tell_place(Gen4Text.filled(_texts[PLACE_TEXT.get(_family, PLACE_ELSEWHERE)], {0: names[0], 1: names[1]}))
	_enter(own)
	_watching = true
	_hint()
	await stepped
	while not _hears_quit():
		await _look_round()
		await stepped
	_watching = false
	await _turn_away()
	if told != null:
		_drop(told)
	else:
		globe.shown = false


func _enter(own: Vector2i) -> void:
	globe.enter(_places, own)
	_quit.visible = true


func _turn_away() -> void:
	_quit.visible = false
	_offer_view(false)
	sound(_decided)
	talk.open_box()


func _offer_view(on: bool) -> void:
	if _view != null:
		_view.visible = on


func _hears_quit() -> bool: ## The first thing on each step.
	_feel_pen()
	_offer_view(_pointed_at() != null)
	return _pressed(PokeButton.B)


func _look_round() -> void:
	if _pressed(PokeButton.X) and not _reading:
		_read()
		return
	if _reading and (_pressed(PokeButton.X) or _pad.hit(PokeButton.A)):
		_hint()
		return
	var zooms: bool = _pressed(PokeButton.A)
	var ways: Array[int] = PokeButton.DIRECTIONS.filter(func(way: int) -> bool: return _pad.down(way) or way in _pen)
	if _reading and (zooms or not ways.is_empty()):
		_hint()
	if not zooms:
		globe.turn(ways, _drag)
		return
	globe.close_up = not globe.close_up
	sound(_zoom_sound())
	await stepped
	while not globe.zoom():
		await stepped


func _zoom_sound() -> StringName:
	return ZOOMED.get(_family, _decided)


func _pressed(button: int) -> bool:
	return _pad.hit(button) or button in _pen


func _pointed_at() -> Gen4Geonet.Place:
	return Gen4Geonet.pointed_at(_places, globe.angles, _family)


func _read() -> void: ## `WiFiEarth_ShowNearestMarker`
	var place: Gen4Geonet.Place = _pointed_at()
	if place != null:
		_write("\n".join(_geonet.names(place.country, place.region)))
		if _family != &"diamond":
			globe.angles = place.at
		_reading = true
		sound(_decided)


func _hint() -> void:
	_reading = false
	_write(_texts[PLACE_TEXT.get(_family, PLACE_ELSEWHERE) + 1])


func _write(text: String) -> void: ## All at once.
	talk.say(text, {"instant": true})


## `WiFiEarth_UpdateTouchInput`: a button, a drag, or for a short touch A. The globe follows the pen one pixel short to the
## left and up (`^ -1`), and one pixel that way turns it as far as a key does.
func _feel_pen() -> void:
	_pen = []
	var button: int = _button_at(_pad.touch)
	if _pad.touched:
		if button >= 0:
			_pen = [button]
			return
		_drag = Vector2i.ZERO
		_pen_at = _pad.touch
		_hold = HOLD
	if not _drags(_pad.touch):
		if _hold > 0 and (_family != &"heartgold" or maxi(_drag.x, _drag.y) < STEADY):
			_pen = [PokeButton.A]
		_drag = Vector2i.ZERO
		_hold = 0
		return
	_hold = maxi(_hold - 1, 0)
	if button >= 0 and _family == &"heartgold":
		return
	var moved: Vector2i = _pad.touch - _pen_at
	_pen_at = _pad.touch
	if moved.x != 0:
		_pen.append(PokeButton.RIGHT if moved.x < 0 else PokeButton.LEFT)
	if moved.y != 0:
		_pen.append(PokeButton.DOWN if moved.y < 0 else PokeButton.UP)
	_drag = Vector2i(_length(moved.x), _length(moved.y))


func _drags(at: Vector2i) -> bool: ## Where a pen that is down turns the globe.
	return at != Gen4Pad.NO_TOUCH


static func _length(moved: int) -> int:
	return (moved if moved >= 0 else ~moved) & FARTHEST_DRAG


func _button_at(at: Vector2i) -> int: ## The button that lies there, or -1.
	if (QUIT_AREA.get(_family, QUIT_AREA_ELSEWHERE) as Rect2i).has_point(at):
		return PokeButton.B
	return PokeButton.X if _family == &"heartgold" and VIEW_AREA.has_point(at) else -1
