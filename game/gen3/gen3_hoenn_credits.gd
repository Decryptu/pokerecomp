class_name Gen3HoennCredits
extends Gen3Scene # credits.c in Ruby, Sapphire and Emerald: the ride past the scenery by turns with the caught Pokémon, a page of five lines at a time, then THE END.

enum Page { OPEN, WAIT, PRINT, SHOWN, HOLD, CLEAR, DONE }
enum Ride { SWAY = 0, SETTLE = 1, UP = 2, LOOK = 3, WATCH = 4, DOWN = 5, CHASE = 10, ARRIVE = 20, LEAVE = 30, STILL = 40, AGAIN = 50 }

const DARK_GREEN: int = 0x1967
const LIGHT_GREEN: int = 0x328D
const MUS_CREDITS: int = 455
const MUS_END: int = 456
const LINES: int = 5
const LINE: int = 16
const WHITE_FADE: int = 8
const FAR: int = 272
const GONE: int = -32
const ROAD_Y: int = 46
const VIEW_BASE: int = 34
const GRASS_Y: int = 32
const SLIDE: int = 50 # How long a Pokémon stays, and how soon the next one comes.
const LAST_SLIDE: int = 512
const MON_PLACES: Array[int] = [104, 120, 136]
const MON_Y: int = 36
const MON_PAPERS: Array[int] = [0x53FF, 0x529F, 0x7E94] # RGB(31, 31, 20), RGB(31, 20, 20) and RGB(20, 20, 31).
const SCENES: Array = [ # The sight, its layers' speeds, and where the player and the rival start.
	[&"sea", [0x2000, 0x20, 8], FAR, FAR], [&"sea_dusk", [0x2000, 0x20, 8], 120, FAR], [&"forest_dusk", [0x2000, 0x200, 8], 120, FAR],
	[&"forest_dusk", [0x2000, 0x200, 8], 120, GONE], [&"town_night", [0x2000, 0x200, 8], 88, 152],
]
const PLAYER_POSES: Array = [[[0, 8], [1, 8], [2, 8], [3, 8]], [[0, 4], [1, 4], [2, 4], [3, 4]], [[4, 4], [5, 4], [6, 4]], [[6, 30], [5, 30], [4, 60]]]
const LOOPING: int = 2 # The first two of either's poses go round.
const PLAYER_STATES: Array = [[0, 0], [1, 1], [2, 0], [3, 0], [0, 1], [0, 1]] # The pose, and how fast it falls back.
const ENGINES: Dictionary = { # `changes` are the pages after which the scene does: Pokémon, then the next ride, by turns.
	&"ruby": {"open": 88, "hold": 130, "slides": 68, "changes": [6, 12, 18, 24, 30, 35, 40, 46], "chase": 499, "rights": 256, "title": [1, 2], "text": [1, 2], "top": 76, "once": true},
	&"emerald": {"open": 72, "hold": 115, "slides": 71, "changes": [6, 12, 18, 24, 30, 36, 42, 48], "chase": 584, "rights": 235, "title": [3, 4], "text": [1, 2], "top": 81, "once": false},
}
const RIGHTS: Array = [[7, 2, 21], [9, 23, 20], [11, 43, 23], [13, 66, 12]] # Ruby's copyright lines: the row, the first tile and how many.
const RIGHTS_X: int = 4
const LETTERS: Array = [[0, 3], [1, 7], [2, 11], [2, 16], [3, 20], [4, 24]] # Which of T, H, E, N and D, and its column.
const LETTER_Y: int = 7
const LETTER_BYTES: int = 15
const LETTER_TILE: int = 80
const END_WAIT: int = 7200
const END_QUIET: int = 7144
const END_MUSIC: int = 6840

var _options: Dictionary
var _look: Dictionary
var _assets: Gen3Assets
var _ride: Gen3Ride
var _task: Callable = _wait_fade
var _next: int = -1 # The scene to turn to, or [constant SCENES]' size for Pokémon.
var _scene: int = 0
var _wait: int = 0
var _page: Page = Page.OPEN
var _page_wait: int = 0
var _number: int = 0
var _printed: bool = false
var _lines: Array[PackedByteArray] = []
var _text: Image
var _ending: bool = false
var _road: Ride = Ride.STILL
var _road_wait: int = 0
var _angle: int = 0
var _cue: int = 0 # Frames until the rival sets off, or below 0 once it has.
var _player := {"x": FAR, "state": 0, "pose": 0, "time": 0}
var _rival := {"x": FAR, "state": 0, "pose": 0, "time": 0, "count": 0}
var _wheel: int = 0
var _slides: Array[int] = []
var _shown: int = 0
var _place: int = 0
var _slide_state: int = 0
var _slide_wait: int = 0
var _mons: Array[Dictionary] = []
var _closing: Image


func _init(game_data: GameData, options: Dictionary) -> void:
	super(game_data)
	_options = options
	_look = ENGINES[engine]
	_assets = data.gen3_assets(&"credits")
	_lines = Gen3CreditsScreen.lines(data)
	_text = Gen3Canvas.new(Gen3Canvas.CLEAR).image
	_slides = slides(options.get("caught", []), int(options.get("starter", 0)), int(_look["slides"]), options.get("random", Gen3Random.new()))
	_show_ride(0)
	_road = Ride.STILL
	fade(0, 16, 0)
	music(MUS_CREDITS)


static func slides(caught: Array, starter: int, count: int, random: Gen3Random) -> Array[int]: # `DeterminePokemonToShow`: the caught ones in any order, over again if too few, and the starter at the end.
	var left: Array = caught.duplicate()
	var out: Array[int] = []
	if left.is_empty():
		left.append(maxi(starter, 1))
	while not left.is_empty() and out.size() < count:
		var at: int = random.next() % left.size()
		out.append(int(left[at]))
		left[at] = left[-1]
		left.pop_back()
	var known: int = out.size()
	while out.size() < count:
		out.append(out[out.size() - known])
	if starter > 0:
		var at: int = out.find(starter)
		if known == count and at >= 0 and at < count - 1:
			out[at] = out[-1]
		out[-1] = starter
	return out


func _step() -> void:
	_run()
	if PokeButton.B in held and bool(_options.get("seen", false)) and _task == _roll:
		_step_fade()
		_run()


func _run() -> void:
	_task.call()
	if finished:
		return
	_step_page()
	if _ride != null:
		_follow_cues()
		_step_road()
		_ride.step(clock, fading())
		_step_cyclists()
	elif _closing == null:
		_step_slides()


func _wait_fade() -> void:
	if not fading():
		_task = _roll


func _roll() -> void: # `Task_CreditsMain`.
	if _ending:
		_road = Ride.LEAVE
		_wait = 256
		_task = _leave
	elif _next >= 0:
		fade(0, 0, 16)
		_task = _turn


func _turn() -> void:
	if fading():
		return
	var to: int = _next
	_next = -1
	if to < SCENES.size():
		_show_ride(to)
	else:
		_ride = null
		_mons.clear()
		_slide_state = 1
	fade(0, 16, 0)
	_task = _wait_fade


func _show_ride(index: int) -> void:
	var row: Array = SCENES[index]
	_scene = index
	_ride = Gen3Ride.new(data.gen3_assets(&"ride"), row[0], row[1], VIEW_BASE)
	_player = {"x": row[2], "state": 0, "pose": 0, "time": 0}
	_rival = {"x": row[3], "state": 0, "pose": 0, "time": 0, "count": 0}
	_road = Ride.SWAY
	_angle = 69 if index == 2 else 0
	_cue = int(_look["chase"]) if index == 3 else 0
	_wheel = 0


func _step_page() -> void: # `Task_UpdatePage`.
	match _page:
		Page.OPEN:
			if not fading():
				_page = Page.WAIT
				_page_wait = int(_look["open"])
				_printed = false
		Page.WAIT:
			if _page_wait > 0:
				_page_wait -= 1
			else:
				_page = Page.PRINT
		Page.PRINT:
			if _task != _roll:
				_printed = false
			elif _number * LINES < _lines.size():
				_print_page()
				_page = Page.SHOWN
			else:
				_page = Page.DONE
		Page.SHOWN:
			if not fading():
				_page_wait = int(_look["hold"])
				_page = Page.HOLD
		Page.HOLD:
			if _page_wait > 0:
				_page_wait -= 1
				return
			_page = Page.CLEAR
			var change: int = _look["changes"].find(_number)
			if change >= 0:
				_next = SCENES.size() if change % 2 == 0 else change / 2 + 1
			else:
				tint(["text"], 0, 0, 16, _green())
		Page.CLEAR:
			if not fading():
				_text = Gen3Canvas.new(Gen3Canvas.CLEAR).image
				_page = Page.PRINT
		Page.DONE:
			_ending = true


func _green() -> int:
	return LIGHT_GREEN if _ride != null else DARK_GREEN


func _print_page() -> void:
	_text = Gen3Canvas.new(Gen3Canvas.CLEAR).image
	var titles: PackedByteArray = _assets.bytes("titles")
	var palettes: PackedInt32Array = colors_of("text_palettes", _assets)
	for index: int in LINES:
		var line: int = _number * LINES + index
		var title: bool = titles[line] != 0
		var colors: PackedInt32Array = palettes.slice(16) if title and engine == &"ruby" else palettes
		var codes: PackedByteArray = _lines[line]
		write(_text, Vector2i((Gen3Canvas.SIZE.x - font.width(codes, Gen3Font.NORMAL)) / 2, int(_look["top"]) + index * LINE), codes, colors, _look["title" if title else "text"])
	_number += 1
	_printed = true
	tint(["text"], 0, 16, 0, _green())


func _follow_cues() -> void: # `Task_CycleSceneryPalette`'s.
	match _scene:
		0:
			if _number == 2 and _cue == 0:
				_road = Ride.ARRIVE
				_cue = -1
		2:
			if _cue == 0 and _angle & -128 == 640:
				_road = Ride.SETTLE
				_cue = -1
		3:
			_cue -= 1
			if _cue == -1:
				_road = Ride.CHASE


func _step_road() -> void: # `Task_BikeScene`.
	match _road:
		Ride.SWAY: _sway()
		Ride.SETTLE:
			if _ride.rise != 0:
				_sway()
			else:
				_player["state"] = 2
				_angle = 0
				_road = Ride.UP
		Ride.UP:
			if _angle < 64:
				_angle += 1
				_ride.rise = sine(_angle, 20)
			else:
				_road = Ride.LOOK
		Ride.LOOK:
			_player["state"] = 3
			_rival["state"] = 1
			_road_wait = 120
			_road = Ride.WATCH
		Ride.WATCH:
			_road_wait -= 1
			if _road_wait < 0:
				_angle = 64
				_road = Ride.DOWN
		Ride.DOWN:
			if _angle > 0:
				_angle -= 1
				_ride.rise = sine(_angle, 20)
			else:
				_player["state"] = 1
				_road = Ride.AGAIN
		Ride.CHASE: _set_off(_rival, 2)
		Ride.ARRIVE: _set_off(_player, 4)
		Ride.LEAVE:
			_set_off(_player, 5)
			_set_off(_rival, 3)
		Ride.AGAIN: _road = Ride.SWAY


func _set_off(who: Dictionary, state: int) -> void:
	who["state"] = state
	_road = Ride.AGAIN


func _sway() -> void:
	_ride.rise = sine(_angle >> 1 & 127, 12)
	_angle += 1


func _step_cyclists() -> void: # `SpriteCB_Player` and `SpriteCB_Rival`.
	_wheel += 1
	var row: Array = PLAYER_STATES[_player["state"]]
	_pose(_player, row[0])
	if int(row[1]) != 0 and _player["x"] > (120 if _player["state"] == 4 else GONE):
		_player["x"] -= 1
	match int(_rival["state"]):
		1:
			_pose(_rival, 1 if _rival["x"] > 200 else -1)
			_rival["x"] -= 2 if _rival["x"] > GONE else 0
		2:
			_rival["count"] += 1
			_pose(_rival, 0)
			_rival["x"] += 1 if _rival["count"] & 3 == 0 else 0
		3:
			_pose(_rival, 0)
			_rival["x"] -= 1 if _rival["x"] > GONE else 0


func _pose(who: Dictionary, pose: int) -> void:
	if who["pose"] == pose:
		who["time"] += 1
	else:
		who["pose"] = pose
		who["time"] = 0


func _frame_of(who: Dictionary) -> int:
	if who["pose"] < 0:
		return 0
	var rows: Array = PLAYER_POSES[who["pose"]]
	var time: int = who["time"]
	if who["pose"] < LOOPING:
		time %= int(rows[0][1]) * rows.size()
	for row: Array in rows:
		time -= int(row[1])
		if time < 0:
			return row[0]
	return rows[-1][0]


func _step_slides() -> void: # `Task_ShowMons` and `SpriteCB_CreditsMon`.
	match _slide_state:
		1:
			if _place != 0 or _printed:
				_printed = _printed and not bool(_look["once"])
				_slide_state = 2
		2:
			if _shown < _slides.size() and _task == _roll:
				_mons.append({"species": _slides[_shown], "place": _place, "x": MON_PLACES[_place], "y": MON_Y, "size": 16, "state": 0, "count": 0,
					"wait": SLIDE if _shown < _slides.size() - 1 else LAST_SLIDE})
				_shown += 1
				_place = (_place + 1) % MON_PLACES.size()
				_slide_wait = SLIDE
				_slide_state = 3
		3:
			_slide_wait -= 1
			if _slide_wait < 0:
				_slide_state = 1
	for mon: Dictionary in _mons.duplicate():
		_step_mon(mon)


func _step_mon(mon: Dictionary) -> void:
	mon["count"] += 1
	match int(mon["state"]):
		0: mon["state"] = 1
		1:
			if mon["size"] < 256:
				mon["size"] += 8
			else:
				mon["state"] = 2
			var side: int = mon["place"] - 1
			mon["x"] += side * 2
			mon["y"] += 1 if side != 0 and mon["count"] & 3 == 0 else 0
		2:
			mon["wait"] -= 1
			if mon["wait"] < 0:
				mon["wait"] = 16
				mon["state"] = 3
		3:
			mon["wait"] -= 1
			if mon["wait"] < 0:
				_mons.erase(mon)


func _leave() -> void: # `Task_CreditsTheEnd1` and what follows it.
	_wait -= 1
	if _wait < 0:
		fade(12, 0, 16)
		_task = _show_rights


func _show_rights() -> void:
	if fading():
		return
	_ride = null
	var rows: Array = RIGHTS if engine == &"ruby" else []
	_closing = _end_map(func(map: PackedByteArray) -> void:
		for row: Array in rows:
			for index: int in int(row[2]):
				map.encode_u16((int(row[0]) * 32 + RIGHTS_X + index) * 2, int(row[1]) + index))
	fade(8, 16, 0)
	_wait = int(_look["rights"])
	_task = _show_end


func _show_end() -> void:
	if _wait > 0:
		_wait -= 1
		if _wait == 0:
			fade(6, 0, 16)
	elif not fading():
		_closing = _end_map(_spell)
		fade(0, 0, 0)
		_wait = END_WAIT
		_task = _hold_end


func _hold_end() -> void:
	if fading():
		return
	if _wait == 0 or not pressed.is_empty():
		fade_music(4)
		fade(WHITE_FADE, 0, 16, WHITE_ALPHA)
		_task = _go
		return
	if _wait == END_QUIET:
		fade_music(8)
	elif _wait == END_MUSIC:
		music(MUS_END)
	_wait -= 1


func _go() -> void:
	if not fading():
		finish({})


func _spell(map: PackedByteArray) -> void: # `DrawTheEnd`.
	var letters: PackedByteArray = _assets.bytes("letters")
	for letter: Array in LETTERS:
		for cell: int in LETTER_BYTES:
			var part: int = letters[int(letter[0]) * LETTER_BYTES + cell]
			var word: int = 1 if part == 0xFF else (part & 63) + LETTER_TILE | (part >> 7) << 11 | (part >> 6 & 1) << 10
			map.encode_u16(((LETTER_Y + cell / 3) * 32 + int(letter[1]) + cell % 3) * 2, word)


func _end_map(fill: Callable) -> Image:
	var map := PackedByteArray()
	map.resize(0x800)
	for cell: int in 0x400:
		map.encode_u16(cell * 2, 1)
	fill.call(map)
	return Gen3Canvas.tilemap(_assets.bytes("end_tiles"), map, colors_of("end_palette", _assets, true), Vector2i(30, 20), {"stride": 32})


func picture() -> Image:
	var canvas := Gen3Canvas.new()
	if _closing != null:
		canvas.draw(_closing, Vector2i.ZERO)
		return shaded(canvas)
	if _ride != null:
		_ride.draw(canvas)
		var male: bool = int(_options.get("gender", 0)) == 0
		_draw_cyclist(canvas, _rival, "may" if male else "brendan", ROAD_Y - (_ride.rise if _rival["state"] == 1 else 0))
		_draw_cyclist(canvas, _player, "brendan" if male else "may", ROAD_Y)
	else:
		var bag: Gen3Assets = data.gen3_assets(&"starter")
		canvas.draw_wrapped(map_image("grass_map", "tiles", colors_of("grass_palette", bag), Vector2i(32, 32), {"assets": bag}), Vector2i(0, GRASS_Y))
		for index: int in range(_mons.size() - 1, -1, -1):
			_draw_mon(canvas, _mons[index])
	var ink: Array = tints.get("text", [0, 0])
	canvas.draw(tinted(["page", _number], _text, ink[0], ink[1]), Vector2i.ZERO)
	return shaded(canvas)


func _draw_cyclist(canvas: Gen3Canvas, who: Dictionary, name: String, y: int) -> void:
	if who["x"] > GONE and who["x"] < FAR:
		_ride.rider(canvas, name, _frame_of(who), _wheel / 8 % 4, Vector2i(who["x"], y))


func _draw_mon(canvas: Gen3Canvas, mon: Dictionary) -> void:
	if mon["state"] == 0:
		return
	var key: Array = ["slide", mon["species"], mon["place"]]
	var whole: Image = cached(key, func() -> Image:
		var card := Gen3Canvas.new(Gen3FieldVram.rgba(MON_PAPERS[mon["place"]]), Vector2i(64, 64))
		card.draw(portrait(mon["species"]), Vector2i.ZERO)
		return card.image)
	if mon["size"] < 256:
		whole = Gen3Canvas.scaled(whole, Vector2i.ONE * maxi(mon["size"] / 4, 1))
	elif mon["state"] == 3:
		whole = thinned(key, whole, mon["wait"])
	centered(canvas, whole, Vector2i(mon["x"], mon["y"]))
