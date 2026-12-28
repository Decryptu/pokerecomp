class_name Gen5GeonetPage
extends Gen4GeonetPage
## GeoNet in Unova's Pokémon Centers (`geonet.c`): HeartGold's globe and words, moved at every vertical blank.

const TEXT_BANKS: Dictionary[StringName, int] = {Gen5Layout.FIRST: 207, Gen5Layout.SECOND: 414}
const BOX := Rect2i(2, 19, 28, 4)
const OPTIONS := Rect2i(18, 11, 13, 6)
const LISTED := Rect2i(3, 2, 26, 13)
const ANSWERS := Rect2i(24, 13, 7, 4)
const TEXT_AT: int = 12
const ANSWER_AT: int = 14
const VIEW_AT := Vector2i(0, 21)
const QUIT_AT := Vector2i(23, 21)
const BUTTON_WIDTH: int = 9
const VIEW_TOUCH := Rect2i(0, 168, 72, 24)
const QUIT_TOUCH := Rect2i(184, 168, 72, 24)
const DRAG_TOUCH: Array[Rect2i] = [Rect2i(0, 0, 240, 168), Rect2i(72, 168, 112, 24)]
const FAR_HOME: int = 220 ## The United States are looked at from afar.

var _box: Gen5Window
var _quits: Gen5Buttons
var _views: Gen5Buttons
var _blinks: bool = false


func _init(game_data: GameData, game_state: Gen4State) -> void:
	super(game_data, game_state)
	fade(DARK, 0, 3)


func _furnish() -> void:
	_family = &"heartgold"
	_texts = data.gen4_text(TEXT_BANKS[Gen5Layout.family(data.id)])
	_geonet = Gen5Geonet.new(data)
	_menu = OPTIONS
	_decided = Gen5Buttons.CHOSEN
	_spread(&"geonet", BEHIND)
	_box = _window(BOX)


func _window(area: Rect2i) -> Gen5Window:
	var out: Gen5Window = Gen5Window.open(top, data, TEXT_LAYER, area)
	out.dress_up(data, Gen5Window.Edge.SYSTEM)
	out.fill(out.paper)
	return out


func step(pad: Gen4Pad) -> void:
	for tick: int in 2:
		_go_on(pad)
		globe.step()
		pad.hush()
	if _blinks:
		_blinks = _views != null and _views.step(pad) == Gen4List.NOTHING
	elif _views != null:
		_views.pulse()
	bottom.step_sprites()


func leave(answer: Dictionary = {}, to: int = DARK, steps: int = 3, every: int = 1) -> void:
	super(answer, to, steps, every)


# --- The conversation ------------------------------------------------------------------------------------------

func _tell(entry: Say) -> void:
	_box.fill(_box.paper)
	var printer := Gen5Printer.new(_box, Gen5Font.of(data), _texts[entry])
	printer.paged = true
	printer.speed = clampi(int(state.options.get("text_speed", 1)), 0, Gen5Printer.FAST)
	while not printer.done:
		await stepped
		printer.step(_pad)
		if printer.pressed:
			sound(&"SEQ_SE_MESSAGE")


func _agrees(entry: Say) -> bool:
	await _tell(entry)
	var words: PackedStringArray = data.gen4_text(Gen5Talk.YES_NO[int(Gen5Layout.family(data.id) == Gen5Layout.SECOND)])
	var list: Gen5List = _list(ANSWERS, [[words[0], 0], [words[1], Gen4List.CANCEL]])
	list.text_x = ANSWER_AT
	list.line = Gen4Font.HEIGHT
	list.draw()
	return await _answer(list) == 0


func _choose_place(entry: Say, rows: Array) -> int:
	var list: Gen5List = _list(LISTED, rows)
	await _tell(entry)
	return await _answer(list)


func _pick(area: Rect2i, rows: Array) -> int:
	rows[-1][1] = Gen4List.CANCEL
	return await _answer(_list(area, rows))


func _list(area: Rect2i, rows: Array) -> Gen5List:
	var out := Gen5List.new(_window(area), Gen5Font.of(data), rows, ROWS)
	out.line = Gen5List.TALL_LINE
	out.text_x = TEXT_AT
	out.pager = Gen4List.Pager.PAD
	out.draw()
	return out


func _answer(list: Gen5List) -> int:
	var out: int = Gen4List.NOTHING
	while out == Gen4List.NOTHING:
		await stepped
		out = list.step(_pad)
		if list.moved:
			sound(&"SEQ_SE_MESSAGE")
	sound(Gen5Buttons.LEFT if out == Gen4List.CANCEL else Gen5Buttons.CHOSEN)
	_drop(list.window)
	return out


func _tell_place(text: String) -> Gen4Window:
	var out: Gen5Window = _window(PLACE)
	out.write(Gen5Font.of(data), text)
	return out


# --- The globe -------------------------------------------------------------------------------------------------

func _write(text: String) -> void:
	_box.fill(_box.paper)
	_box.write(Gen5Font.of(data), text)


func _button_of(entry: int, at: Vector2i, leaves: bool) -> Gen5Buttons:
	var out := Gen5Buttons.new(bottom, data, TEXT_LAYER, [[_texts[entry], 0, Gen5Buttons.INK, leaves]], at, BUTTON_WIDTH, true)
	out.lit = false
	return out


func _enter(own: Vector2i) -> void:
	globe.enter(_places, own, own.x != 0 and own.x != FAR_HOME)
	_quits = _button_of(QUIT_TEXT[_family], QUIT_AT, true)


func _turn_away() -> void:
	_offer_view(false)
	_box.fill(_box.paper)
	_quits.choose(0)
	sound(_quits.heard)
	while _quits.step(_pad) == Gen4List.NOTHING:
		await stepped
		await stepped
	_quits.close()


func _offer_view(on: bool) -> void:
	if on and _views == null:
		_views = _button_of(VIEW_TEXT, VIEW_AT, false)
	elif not on and _views != null:
		_views.close()
		_views = null


func _read() -> void:
	super()
	if _reading:
		_views.choose(0)
		_blinks = true


func _zoom_sound() -> StringName:
	return &"SEQ_SE_SYS_09" if globe.close_up else &"SEQ_SE_SYS_10"


func _drags(at: Vector2i) -> bool:
	return DRAG_TOUCH.any(func(area: Rect2i) -> bool: return area.has_point(at))


func _button_at(at: Vector2i) -> int:
	if QUIT_TOUCH.has_point(at):
		return PokeButton.B
	return PokeButton.X if VIEW_TOUCH.has_point(at) else -1
