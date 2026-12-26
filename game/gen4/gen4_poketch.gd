class_name Gen4Poketch
extends RefCounted
## The Pokétch on Sinnoh's lower screen (`poketch_system.c`, `poketch_graphics.c`): its frame, the buttons at its
## side (two in Platinum, one before it), the cover that shuts while one application takes another's place, and the application itself. Without
## the watch the console's own closed cover is there. It hears the pen only while the player may walk.

enum Stage {
	AWAY, ## Nothing is drawn: a full screen was opened, or the map is being left.
	CLOSED, ## The cover of one who has no watch yet.
	SETTING, STARTING, REVEALING, READY, HIDING, WAITING, COUNTING, LEAVING,
}
enum Look { REST, HALF, DOWN } ## Of a button; `HALF` for one that is not heard.

const ARCHIVE: StringName = &"poketch"
const APPS: Dictionary[int, String] = { ## The class of each, loaded when it is first shown.
	Gen4PoketchRecord.App.DIGITAL_WATCH: "digital_watch",
	Gen4PoketchRecord.App.CALCULATOR: "calculator",
	Gen4PoketchRecord.App.MEMO_PAD: "memo_pad",
	Gen4PoketchRecord.App.PEDOMETER: "pedometer",
	Gen4PoketchRecord.App.PARTY_STATUS: "party_status",
	Gen4PoketchRecord.App.FRIENDSHIP_CHECKER: "friendship_checker",
	Gen4PoketchRecord.App.DOWSING_MACHINE: "dowsing_machine",
	Gen4PoketchRecord.App.BERRY_SEARCHER: "berry_searcher",
	Gen4PoketchRecord.App.DAY_CARE_CHECKER: "day_care_checker",
	Gen4PoketchRecord.App.POKEMON_HISTORY: "pokemon_history",
	Gen4PoketchRecord.App.COUNTER: "counter",
	Gen4PoketchRecord.App.ANALOG_WATCH: "analog_watch",
	Gen4PoketchRecord.App.MARKING_MAP: "marking_map",
	Gen4PoketchRecord.App.LINK_SEARCHER: "link_searcher",
	Gen4PoketchRecord.App.COIN_TOSS: "coin_toss",
	Gen4PoketchRecord.App.MOVE_TESTER: "move_tester",
	Gen4PoketchRecord.App.CALENDAR: "calendar",
	Gen4PoketchRecord.App.DOT_ARTIST: "dot_artist",
	Gen4PoketchRecord.App.ROULETTE: "roulette",
	Gen4PoketchRecord.App.TRAINER_COUNTER: "trainer_counter",
	Gen4PoketchRecord.App.KITCHEN_TIMER: "kitchen_timer",
	Gen4PoketchRecord.App.COLOUR_CHANGER: "colour_changer",
	Gen4PoketchRecord.App.MATCHUP_CHECKER: "matchup_checker",
	Gen4PoketchRecord.App.STOPWATCH: "stopwatch",
	Gen4PoketchRecord.App.ALARM_CLOCK: "alarm_clock",
}
const FRAME: int = 0
const COVER: int = 1
const FRAME_ROW: int = 15
const FIRST_TILE: int = 64
const CLEAR: int = FRAME_ROW << 12 | FIRST_TILE
const SCREEN := Rect2i(2, 2, 24, 20)
const REVEAL: Array[int] = [3, 6, 9, 10] ## Rows from the middle that are free, step by step.
const CONCEAL: Array[int] = [2, 4, 6, 8, 10] ## Rows from either edge that are not.
const LISTENS := Rect2i(16, 16, 191, 159)
## By family: the tile of the cover, how many of them stand side by side in the picture, and the buttons, each with
## the way it turns, the pixels it is pressed on, its place in tiles, its first tile for each [enum Look], and which
## row of its picture is on each of its rows.
const MAKES: Dictionary[StringName, Dictionary] = {
	&"platinum": {"cover": 164, "wide": 32, "buttons": [
		{"way": -1, "zone": Rect2i(224, 32, 31, 64), "at": Vector2i(28, 4), "looks": [8, 12, 16], "rows": [0, 1, 2, 3, 4, 4, 4, 5]},
		{"way": 1, "zone": Rect2i(224, 96, 31, 64), "at": Vector2i(28, 12), "looks": [20, 24, 28], "rows": [0, 1, 2, 2, 2, 3, 4, 5]},
	]},
	&"diamond": {"cover": 152, "wide": 21, "buttons": [
		{"way": 1, "zone": Rect2i(220, 96, 24, 76), "at": Vector2i(27, 11), "looks": [72, 76, 80], "rows": [0, 1, 2, 2, 2, 2, 2, 2, 2, 3, 4]},
	]},
}
const HOLD: int = 7 ## Steps after which the first button counts as let go.
const WAIT: int = 3
const COUNT_FOR: int = 30
const CLOSE_STEPS: int = 3
const DARKEN: int = 2
const LIGHTEN: int = 4
const DIGITS := Vector2i(176, 40)
const DIGITS_ROW: int = 15
const PUSHED: StringName = &"SEQ_SE_DP_DENSI01"
const IDLE: StringName = &"SEQ_SE_DP_DENSI04"

var surface: Gen4Surface
var data: GameData
var state: Gen4State
var record: Gen4PoketchRecord
var app: Gen4PoketchApp
var pad: Gen4Pad
var moved: bool = false ## The player stands on another tile than a step ago.
var stepped: bool = false ## The pedometer counted.
var memory: Dictionary = {} ## `PoketchMemory`: what the shown application left for its own next start, lost when another takes its place.
var ticks: Callable = Time.get_ticks_msec ## The time the timer and the stopwatch measure, in milliseconds.
var touched: bool = false ## The pen went down on the watch and has not left what it touched: the player looks at it.
var _page_ref: WeakRef
var _stage: Stage = Stage.AWAY
var _at: int = 0 ## Steps into the stage.
var _changing: bool = false
var _free: bool = false
var _pressed: Gen4PoketchButtons.Event = Gen4PoketchButtons.Event.NONE ## A `TAP` or a `TIMER` of the two buttons, on this step.
var _way: int = 0 ## Of the button last pressed.
var _again: bool = false ## Another press while the cover shut.
var _looked: Look = Look.REST ## How the button last pressed went down.
var _make: Dictionary ## Of [constant MAKES].
var _covered: int = 0 ## The cover's entry.
var _buttons := Gen4PoketchButtons.new()
var _count: Array[Gen4Sprite] = []
var _tile := Vector3i.ZERO
var _lit: int = -1 ## Steps into the darkness in which the watch takes the cover's place.


func _init(page: Gen4FieldPage) -> void:
	_page_ref = weakref(page)
	surface = page.bottom
	data = page.data
	state = page.state
	record = Gen4PoketchRecord.new(state)
	_make = MAKES[Gen4Layout.family(data.id)]
	for zone: Rect2i in _make.buttons.map(func(button: Dictionary) -> Rect2i: return button.zone) + [LISTENS]:
		_buttons.add(zone.position.x, zone.position.y, zone.end.x, zone.end.y).timers[0] = HOLD if _way == 0 else 0
		_way = 1
	_covered = FRAME_ROW << 12 | (FIRST_TILE + int(_make.cover))


func _page() -> Gen4FieldPage:
	return _page_ref.get_ref()


func step(given: Gen4Pad) -> void:
	pad = given
	_free = _page().stands_free()
	_follow_player()
	_switch_on()
	_pressed = Gen4PoketchButtons.Event.NONE
	if _stage >= Stage.READY and _buttons.step(pad):
		_hear()
	_step_stage()
	if app != null and _stage not in [Stage.STARTING, Stage.LEAVING]:
		app.run()
	stepped = false


func hears() -> bool: ## Whether the application may listen and be heard.
	return _free and not _changing


func calm() -> bool: ## No script, menu or fade: `PoketechSystem_IsRunningTask`, the other way round.
	return _free


func field() -> Gen4Field:
	return _page().field


func sound(id: StringName) -> void:
	_page().sound(id)


func cry(species: int, form: int = 0) -> void:
	_page().sounds.append({"kind": "cry", "species": species, "form": form})


func crying() -> bool:
	return _page().playing(&"cry")


func now() -> Dictionary: ## The clock's `{year, month, day, weekday, hour, minute, second}`.
	return _page().field.clock.now.call()


func _follow_player() -> void:
	var tile: Vector3i = _page().field.player.body.tile
	moved = tile != _tile
	_tile = tile


func on_step(_row: Dictionary) -> void:
	if _stage > Stage.CLOSED:
		record.set_steps(record.steps() + 1)
		stepped = true


# --- What is on the lower screen --------------------------------------------------------------------------------

func leave() -> void: ## Its screen is wanted for something else, or the map ends: it starts again after that.
	if app != null:
		app.leave()
	app = null
	_count.clear()
	touched = false
	_go(Stage.AWAY)


func _begin() -> void:
	surface.clear()
	if not record.worn():
		_go(Stage.CLOSED)
		surface.colours.load(data.gen4_files(), ARCHIVE, Gen4ScenePage.Unavailable.COLOURS)
		surface.layer(FRAME).load_tiles(data.gen4_files(), ARCHIVE, Gen4ScenePage.Unavailable.TILES)
		surface.layer(FRAME).load_map(data.gen4_files(), ARCHIVE, Gen4ScenePage.Unavailable.MAP)
		return
	_changing = false
	_go(Stage.SETTING)


func on_poketch(_row: Dictionary) -> void: ## `FieldTask_EnablePoketch`
	_lit = 0
	_page().until(func() -> Variant: return true if _lit < 0 else null)


func _switch_on() -> void:
	if _lit < 0:
		return
	_lit += 1
	if _lit <= DARKEN:
		surface.brightness = Gen4Page.DARK * _lit / DARKEN
	elif _lit == DARKEN + 1:
		_begin()
	else:
		surface.brightness = Gen4Page.DARK * (DARKEN + 1 + LIGHTEN - _lit) / LIGHTEN
		if surface.brightness == 0:
			_lit = -1


func _dress() -> void: ## `PoketchGraphics_SetupBackgroundTask`
	var files: Gen4Files = data.gen4_files()
	for number: int in [FRAME, COVER]:
		surface.layer(number).load_tiles(files, ARCHIVE, 14, FIRST_TILE)
	surface.layer(FRAME).load_map(files, ARCHIVE, 15)
	surface.colours.load(files, ARCHIVE, 13, FRAME_ROW, 1, 1 - state.gender)
	surface.layer(COVER).fill(Rect2i(0, 0, 32, 24), _covered)


func light(on: bool = false) -> void: ## `PoketchGraphics_LoadActivePalette`, or the one of the lit screen.
	var chosen: PackedByteArray = palette(on)
	surface.colours.put(chosen)
	surface.sprite_colours.put(chosen)


func palette(lit: bool = false) -> PackedByteArray: ## The sixteen colours of the screen as it was chosen.
	var all: PackedByteArray = Nds2d.palette(data.gen4_files().unpacked(ARCHIVE, 0))
	var first: int = (record.colour() * 2 + int(lit)) * Gen4Palette.ROW * 4
	return all.slice(first, first + Gen4Palette.ROW * 4)


# --- From one application to the next ---------------------------------------------------------------------------

func _go(to: Stage) -> void:
	_stage = to
	_at = 0


func _step_stage() -> void:
	_at += 1
	match _stage:
		Stage.AWAY: _begin()
		Stage.SETTING:
			_dress()
			_go(Stage.STARTING)
		Stage.STARTING: _start_app()
		Stage.REVEALING: _reveal()
		Stage.READY:
			if _free and _asked():
				_changing = true
				_again = false
				_go(Stage.HIDING)
				_conceal()
		Stage.HIDING: _conceal()
		Stage.WAITING: _wait()
		Stage.COUNTING: _count_on()
		Stage.LEAVING:
			if _at == CLOSE_STEPS:
				app.leave()
				app = null
				memory = {}
				_go(Stage.STARTING)


func _start_app() -> void: ## Made on one step, drawn on the next and seen on the third.
	if _at == 1:
		light()
		app = (load("res://game/gen4/gen4_poketch_%s.gd" % APPS[record.app()]) as GDScript).new()
		app.start(self)
	elif _at > 3:
		_go(Stage.REVEALING)
		_reveal()


func _reveal() -> void:
	if _at < REVEAL.size():
		var rows: int = REVEAL[_at]
		surface.layer(COVER).fill(Rect2i(SCREEN.position.x, 12 - rows, SCREEN.size.x, rows * 2), CLEAR)
	elif _at > REVEAL.size():
		_changing = false
		_go(Stage.READY)


func _conceal() -> void:
	_again = _again or _at > 0 and _asked()
	if _at < CONCEAL.size():
		var rows: int = CONCEAL[_at]
		for from: int in [SCREEN.position.y, SCREEN.end.y - rows]:
			surface.layer(COVER).fill(Rect2i(SCREEN.position.x, from, SCREEN.size.x, rows), _covered)
	elif _at > CONCEAL.size():
		record.turn(_way)
		_go(Stage.WAITING)
		if _again:
			_show_count()


func _wait() -> void:
	if _asked():
		_show_count()
	elif _at > WAIT:
		_go(Stage.LEAVING)


func _show_count() -> void: ## The number of the application the cover hides, while the player goes on looking for one.
	_go(Stage.COUNTING)
	var own: PackedByteArray = palette()
	for pair: Vector2i in [Vector2i(1, 4), Vector2i(8, 15)]:
		var kept: int = own.decode_u32(pair.x * 4)
		own.encode_u32(pair.x * 4, own.decode_u32(pair.y * 4))
		own.encode_u32(pair.y * 4, kept)
	surface.sprite_colours.put(own, DIGITS_ROW * Gen4Palette.ROW)
	if _make == MAKES[&"diamond"]: ## A slip there: one colour of the frame becomes the watch's.
		surface.colours.put(palette(), FRAME_ROW * Gen4Palette.ROW + 1, 1, 1)
	var look: Gen4Cells = Gen4Cells.open(data.gen4_files(), ARCHIVE, 2, 3, 4)
	for index: int in 2:
		_count.append(surface.sprite(look, 0, DIGITS + Vector2i(index * 16, 0)))
		_count[index].row = DIGITS_ROW
	Gen4PoketchApp.write(_count, record.app() + 1)


func _count_on() -> void:
	if _asked():
		record.turn(_way)
		Gen4PoketchApp.write(_count, record.app() + 1)
		_at = 0
	elif _at > COUNT_FOR:
		for one: Gen4Sprite in _count:
			one.queue_free()
		_count.clear()
		_go(Stage.LEAVING)


# --- The pen ----------------------------------------------------------------------------------------------------

func _asked() -> bool:
	return _pressed != Gen4PoketchButtons.Event.NONE


func _hear() -> void: ## `PoketchSystem_OnButtonEvent`
	touched = _free and (touched if _buttons.pen == Gen4PoketchButtons.Pen.SAME else _buttons.pen == Gen4PoketchButtons.Pen.DOWN)
	var which: int = _buttons.button
	if which == _make.buttons.size():
		if not _free and _buttons.pen == Gen4PoketchButtons.Pen.DOWN:
			sound(Gen4PoketchApp.REFUSED)
		return
	var event: Gen4PoketchButtons.Event = _buttons.event
	if _buttons.pen == Gen4PoketchButtons.Pen.UP:
		_draw_button(which, Look.REST)
	elif _buttons.pen == Gen4PoketchButtons.Pen.DOWN:
		_looked = Look.DOWN if _free and not _starting() else Look.HALF
		_draw_button(which, _looked)
		sound(PUSHED if _looked == Look.DOWN else IDLE)
	if event == Gen4PoketchButtons.Event.TIMER:
		_buttons.spend(0)
	if event == Gen4PoketchButtons.Event.TIMER or _looked == Look.DOWN and event in [Gen4PoketchButtons.Event.TAP, Gen4PoketchButtons.Event.DRAG]:
		_pressed = event
		_way = _make.buttons[which].way


func _starting() -> bool:
	return _changing and _stage in [Stage.STARTING, Stage.REVEALING]


func _draw_button(which: int, look: Look) -> void: ## `PoketchGraphics_GeneratePoketchButtonSprite`
	var button: Dictionary = _make.buttons[which]
	for y: int in button.rows.size():
		var tile: int = FIRST_TILE + int(button.looks[look]) + int(button.rows[y]) * int(_make.wide)
		surface.layer(FRAME).fill(Rect2i(button.at + Vector2i(0, y), Vector2i(4, 1)), FRAME_ROW << 12 | tile, 1)
