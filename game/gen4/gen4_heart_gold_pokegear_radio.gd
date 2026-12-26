class_name Gen4HeartGoldPokegearRadio
extends Gen4HeartGoldPokegearCard

## The Pokégear's radio (`src/application/pokegear/radio/`): a dial with its stations here and there, a mark the pen or
## the pad moves over it, and the programme found there. Its song goes on once the Pokégear is put away.

const Rules = preload("res://game/gen4/gen4_heart_gold_radio_rules.gd")
const ARCHIVE: StringName = &"pgradio_gra"
enum Member { SPRITE_COLOURS, CHARACTERS, CELLS, ANIMATIONS, TOP_COLOURS, COLOURS = 10, TILES = 16, MAP = 22, BACK_MAP = 28, TOP_TILES = 34, TOP_MAP = 40 }
const TALK := Rect2i(2, 19, 28, 4)
const HOST := Rect2i(4, 16, 14, 2)
const TITLE := Rect2i(5, 1, 22, 2)
const INK := Vector3i(1, 2, 0)
const TOP_PRIORITIES: Array[int] = [3, 0, 1, 2]
const BUTTONS: Array[Vector2i] = [Vector2i(2, 6), Vector2i(26, 6), Vector2i(2, 14), Vector2i(26, 14)] ## Tiles.
const TOUCHES: Array[Rect2i] = [Rect2i(16, 48, 32, 28), Rect2i(208, 48, 32, 28), Rect2i(16, 112, 32, 28), Rect2i(208, 112, 32, 28)]
const BUTTON := Vector2i(4, 4)
const DARK_BUTTON := Vector2i(0, 24) ## In the map; the lit one stands beside it.
const MIDDLE: Array = [128, 128] ## `SavePokegear_Init`
const PACE: int = 2
const SLIDE: int = 10
const HUSH: int = 6
const FIELD_FADE: int = 4
const WAYS: Dictionary[int, Vector2i] = {PokeButton.LEFT: Vector2i.LEFT, PokeButton.RIGHT: Vector2i.RIGHT, PokeButton.UP: Vector2i.UP, PokeButton.DOWN: Vector2i.DOWN}

var _page: Gen4Page
var _field: Gen4Field
var _air: Rules.Air
var _shows: Gen4HeartGoldRadioShows
var _show: Gen4HeartGoldRadioShow
var _talk: Gen4HeartGoldRadioTalk
var _spot: Vector2i
var _station := Vector2i(Rules.NOBODY, Rules.Strength.NONE)
var _button: int = 3 ## The one lit last.
var _pulled: bool = false
var _tuned: bool = false ## The card is in its place and the programme has begun.
var _field_song: Variant ## What is heard in the field without a radio.
var _map: Dictionary
var _words: Gen4Window
var _host: Gen4Window
var _title: Gen4Window
var _mark: Gen4Sprite


func _init(page: Gen4Page, game_state: Gen4State, with_skin: int, field: Gen4Field) -> void: ## `Radio_Load`, `RadioShow_Create`
	super(page, game_state, with_skin)
	_page = page
	_field = field
	_air = Rules.air_at(field.map, field.header, state)
	_shows = Gen4HeartGoldRadioShows.new(field, func(many: int) -> int: return randi() % many)
	_field_song = field.song_of(field.map)
	if field.player.ride != Gen4FieldPlayer.Ride.BIKE:
		field.music.special = Gen4FieldMusic.NONE
	_ask({"kind": "stop_music", "frames": HUSH})
	var dial: Array = _gear().get("dial", MIDDLE)
	_spot = Vector2i(int(dial[0]), int(dial[1]))
	_open_pictures()


func _gear() -> Dictionary:
	return Gen4HeartGoldPhoneBook.gear(state)


func _open_pictures() -> void: ## `Radio_LoadGraphics`, `Radio_LoadPalettes`, `Radio_InitWindows`
	colour(ARCHIVE, Member.COLOURS + skin, Member.TOP_COLOURS + skin)
	for surface: Gen4Surface in [bottom, top]:
		surface.sprite_colours.load(files, ARCHIVE, Member.SPRITE_COLOURS, SPRITE_ROW, Gen4Palette.ROW - SPRITE_ROW)
	for number: int in range(1, Gen4Surface.LAYERS):
		bottom.set_priority(number, number)
		top.set_priority(number, TOP_PRIORITIES[number])
	for number: int in [2, 3]:
		bottom.layer(number).load_tiles(files, ARCHIVE, Member.TILES + skin)
	bottom.layer(2).load_map(files, ARCHIVE, Member.MAP + skin)
	bottom.layer(3).load_map(files, ARCHIVE, Member.BACK_MAP + skin)
	_map = Nds2d.screen(files.unpacked(ARCHIVE, Member.MAP + skin))
	top.layer(3).load_tiles(files, ARCHIVE, Member.TOP_TILES + skin)
	top.layer(3).load_map(files, ARCHIVE, Member.TOP_MAP + skin)
	_words = _window(top, 2, TALK)
	_host = _window(top, 2, HOST)
	_title = _window(bottom, 1, TITLE)
	_mark = bottom.sprite(Gen4Cells.open(files, ARCHIVE, Member.CHARACTERS, Member.CELLS, Member.ANIMATIONS).one_row(), 0, _spot, 3)
	_mark.row = SPRITE_ROW
	_mark.speed = Gen4Sprite.SPEED


func _window(surface: Gen4Surface, layer: int, area: Rect2i) -> Gen4Window:
	var out: Gen4Window = surface.window(layer, area, 0)
	out.colours(INK.x, INK.y, INK.z)
	return out


func slide(left: int) -> void: ## `Radio_RunScriptWindowSlide`
	for number: int in range(1, Gen4Surface.LAYERS):
		top.layer(number).position.y = left * SLIDE


func close() -> void: ## `Radio_VideoUnload`: the field's song comes back for one that is not worth keeping.
	_gear()["dial"] = [_spot.x, _spot.y]
	if _talk == null or _talk.in_jingle or _show.stays:
		_page.sounds.append({"kind": "fade_to_music", "id": _field_song, "frames": FIELD_FADE})
		_field.music.playing = _field_song
	_mark.queue_free()
	super()


func _ask(row: Dictionary) -> void:
	_page.sounds.append(row)
	if row["kind"] == "music":
		_field.music.tune_in(row["id"])
	else:
		_field.music.playing = Gen4FieldMusic.NONE


# --- The dial --------------------------------------------------------------------------------------------------

func touch(pad: Gen4Pad) -> bool: ## `Radio_HandleTouchInput`
	if _pulled:
		_pulled = pad.touch != Gen4Pad.NO_TOUCH
		if _pulled and Rules.within(pad.touch, Rules.DIAL, Rules.DIAL_RADIUS):
			_move_to(pad.touch)
		return true
	if not pad.touched:
		return false
	var button: int = TOUCHES.find_custom(pad.touched_in)
	if button >= 0:
		_choose(button)
		return true
	_pulled = Rules.within(pad.touch, Rules.DIAL, Rules.DIAL_RADIUS) and Rules.within(pad.touch, _spot, Rules.GRAB)
	if _pulled:
		_draw_button(_button, false)
		_move_to(pad.touch)
	return _pulled


func press(pad: Gen4Pad) -> bool: ## `Radio_HandleKeyInput`
	if pad.hit(PokeButton.B):
		return true
	if pad.hit(PokeButton.A):
		_choose((_button + 1) % BUTTONS.size())
		return false
	var by := Vector2i.ZERO
	for button: int in WAYS:
		if pad.down(button):
			by += WAYS[button] * PACE
	if by == Vector2i.ZERO:
		return false
	var spot: Vector2i = _spot
	for part: Vector2i in [Vector2i(by.x, 0), Vector2i(0, by.y)]:
		if Rules.within(spot + part, Rules.DIAL, Rules.DIAL_RADIUS):
			spot += part
	_draw_button(_button, false)
	_move_to(spot)
	return false


func _choose(button: int) -> void: ## `Radio_SnapCursorToChannelHitbox`: straight to one of the four, whether anybody is heard there or not.
	_draw_button(_button, false)
	_draw_button(button, true)
	_button = button
	heard.append(CURSOR)
	_move_to(Rules.FOUR[button][0])


func _draw_button(button: int, lit: bool) -> void: ## `Radio_ToggleChannelSelectionButtons`
	var from: Vector2i = DARK_BUTTON + Vector2i(BUTTON.x * int(lit), 0)
	bottom.layer(2).copy_map(_map["entries"], _map["width"], Rect2i(from, BUTTON), BUTTONS[button])


func _move_to(spot: Vector2i) -> void:
	_spot = spot
	_mark.position = spot
	_tune()


func _tune() -> void: ## `Radio_CoordsToStation`
	var found: Vector2i = Rules.tuned(_air, _spot)
	var other: bool = found.x != _station.x
	_station = found
	if other:
		_close_show()
		if found.x != Rules.NOBODY:
			_begin(_shows.show_of(found.x))
		else:
			_ask({"kind": "stop_music"})
	elif _talk != null:
		_talk.noisy = found.y == Rules.Strength.STATIC


# --- The programme ---------------------------------------------------------------------------------------------

func step(_pad: Gen4Pad) -> void: ## `Radio_Run`
	if not _tuned:
		_tuned = true
		_tune()
	elif _talk != null:
		_talk.step()
		if _talk.over:
			_begin(_shows.commercial(_station.x) if _show.closing != "" else _shows.show_of(_station.x))
	if _talk != null:
		for row: Dictionary in _talk.asked:
			_ask(row)
		_talk.asked.clear()


func _begin(show: Gen4HeartGoldRadioShow) -> void: ## `RadioShow_BeginSegment`
	_show = show
	var weekday: Callable = func() -> int: return int(_field.clock.now.call()["weekday"])
	_talk = Gen4HeartGoldRadioTalk.new(show, _words, Gen4Font.of(data, 0), weekday, _page.playing.bind(&"song"))
	_talk.noisy = _station.y == Rules.Strength.STATIC
	_title.fill(0)
	_host.fill(0)
	_title.write(Gen4Font.of(data, 0), show.title, 0, 0)
	_host.write(Gen4Font.of(data, 0), show.host, 0, 0)


func _close_show() -> void: ## `Radio_CloseStation`
	_talk = null
	_show = null
	for window: Gen4Window in [_words, _title, _host]:
		window.fill(0)
