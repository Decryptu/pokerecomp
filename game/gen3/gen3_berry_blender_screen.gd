class_name Gen3BerryBlenderScreen
extends Gen3MenuScreen # `berry_blender.c` against one to three of the hall's people: option `opponents` says how many. The blocks go into the case, and a finished game may start over.

const NAMES: Dictionary = { # The opponents by how many they are.
	&"ruby": {1: ["mister"], 2: ["mister", "laddie"], 3: ["mister", "laddie", "lassie"]},
	&"emerald": {1: ["mister"], 2: ["dude", "lassie"], 3: ["miss", "laddie", "lassie"]},
}
const FLAG_MASTER_AWAY: int = 0x340 # FLAG_HIDE_LILYCOVE_CONTEST_HALL_BLEND_MASTER, Emerald's.
const VAR_DAILY_BLENDER: int = 0x40E8 # Emerald's.
const STAT_POKEBLOCKS: int = 33
const THROW_FRAMES: int = 62
const FALL_TURNS: int = 0x5800
const FALL_TURN: int = 0x200
const FALL_SCALE: int = 4
const START_DELAY: int = 4 # Frames from the last of START to the arrow's first.
const RANKING_AT: int = 49 # Frames after the arrow stands still,
const RANKING_HELD: int = 71 # and from when A is heard.
const RESULTS_AT: int = 26 # After that A.
const ICONS_GONE: int = 25
const MESSAGE: Dictionary = {&"ruby": Rect2i(1, 15, 28, 4), &"emerald": Rect2i(2, 15, 27, 4)}
const LAYOUTS: Dictionary = { # Where the names stand over the machine, and the two windows' lines by the number of players.
	&"ruby": {"names": [Vector2i(17, 48), Vector2i(185, 48), Vector2i(17, 96), Vector2i(185, 96)], "name_inks": [[1, 8], [2, 8]], "area": Rect2i(5, 3, 20, 14), "title": Rect2i(0, 0, 160, 16),
		"mark": "%d . %s", "rank": Vector2i(4, 40), "rank_step": {2: 24, 3: 24, 4: 16}, "counts": [108, 132, 156], "icons": [Vector2i(140, 52), Vector2i(164, 52), Vector2i(188, 52)],
		"berry": 88, "result": {2: Vector2i(0, 24), 3: Vector2i(0, 24), 4: Vector2i(0, 16)}, "result_step": {2: 24, 3: 16, 4: 16}, "speed": 80, "time": 96, "yes_no": Rect2i(24, 9, 4, 4)},
	&"emerald": {"names": [Vector2i(8, 49), Vector2i(176, 49), Vector2i(8, 97), Vector2i(176, 97)], "name_inks": [[2, 3], [4, 5]], "area": Rect2i(5, 3, 21, 14), "title": Rect2i(0, 1, 168, 16),
		"mark": "%d. %s", "rank": Vector2i(0, 41), "rank_step": {2: 16, 3: 16, 4: 16}, "counts": [96, 128, 160], "icons": [Vector2i(128, 52), Vector2i(160, 52), Vector2i(192, 52)],
		"berry": 84, "result": {2: Vector2i(8, 21), 3: Vector2i(8, 21), 4: Vector2i(8, 17)}, "result_step": {2: 16, 3: 16, 4: 16}, "speed": 81, "time": 97, "yes_no": Rect2i(21, 9, 5, 4)},
}
const NAME_WIDTH: int = 56 # Emerald centres the names in it.

var rules: Gen3BerryBlender
var view: Gen3BerryBlenderView
var berries: Array = [] # What everybody put in, by [method Gen3BerryBlender.berry].
var _players: int
var _master: bool
var _layout: Dictionary
var _step: Callable
var _wait: int = 0
var _names: Image # Null while no name shows.
var _music_at: int = 0 # When the fanfare is over and the hall's music starts again.


func _init(game_data: GameData, event_data: Gen3EventData, screen_options: Dictionary = {}) -> void:
	super(game_data, event_data, screen_options)
	vocabulary = &"berry_blender"
	_players = clampi(int(options.get("opponents", 1)), 1, 3) + 1
	_master = engine == &"emerald" and _players == 2 and not events.flag_get(FLAG_MASTER_AWAY)
	_layout = LAYOUTS[engine]
	view = Gen3BerryBlenderView.new(data)
	_begin()


func _begin() -> void: # `CB2_LoadBerryBlender`.
	rules = null
	windows.clear()
	_names = null
	view.reset()
	fade_in(func() -> void: say(words("start"), _choose_berry, MESSAGE[engine]))


func _choose_berry() -> void:
	nest(Gen3BagScreen.new(data, events, options.merged({"mode": "blender"}, true)), func(answer: Dictionary) -> void:
		windows.clear()
		_put_in(int(answer["item"]))
		fade_in(_go.bind(_throw)))


func _put_in(item: int) -> void:
	berries = [Gen3BerryBlender.berry(data, item)]
	for other: int in Gen3BerryBlender.opponents_berries(berries[0], _players, _master):
		berries.append(Gen3BerryBlender.berry(data, other))
	rules = Gen3BerryBlender.new(engine, _players, events.random, _master)
	rules.struck = func(corner: int, score: int) -> void:
		view.arrow = rules.arrow
		view.strike(corner, score, events.random)


func finish(answer: Dictionary = {}) -> void:
	super(answer)
	_step = Callable()
	if rules != null:
		rules.struck = Callable()


func player_name(player: int) -> String:
	return events.player_name if player == 0 else words("master" if _master else NAMES[engine][_players - 1][player - 1])


func _go(step: Callable) -> void: # Runs [param step] every frame, [member _wait] being 1 on the first.
	_step = step
	_wait = 0
	task(_run)


func _run() -> void:
	_wait += 1
	_step.call()
	view.arrow = rules.arrow
	view.shake = rules.shake
	view.bar = rules.shown
	view.rpm = rules.rpm()
	view.step()
	for heard: Array[Dictionary] in [rules.sounds, view.sounds]:
		sounds.append_array(heard)
		heard.clear()


func _throw() -> void: # One berry after the other.
	var thrown: int = _wait / THROW_FRAMES
	if _wait % THROW_FRAMES == 1:
		view.throw(rules.corner(thrown), int(berries[thrown]["item"]) - Gen3BerryBlender.FIRST_BERRY)
	elif _wait == _players * THROW_FRAMES:
		rules.arrow = (rules.arrow - FALL_TURNS) & 0xFFFF
		_go(_drop)


func _drop() -> void: # The middle falls into the machine.
	if _wait == 1:
		sound("fall")
		view.falling = true
		return
	rules.arrow = (rules.arrow + FALL_TURN) & 0xFFFF
	view.scale += FALL_SCALE
	if view.scale < Gen3BerryBlenderView.LANDED:
		return
	rules.arrow = Gen3BerryBlender.START_AT[_players]
	view.landed = true
	sound("truck_door")
	_names = _draw_names()
	for player: int in _players:
		view.light(rules.corner(player), &"on")
	_go(_land)


func _land() -> void:
	if rules.land(_wait):
		_go(_count_down)


func _count_down() -> void:
	if _wait == 1:
		view.count_down()
	elif not view.counted:
		_wait = 2
	elif _wait == 2 + START_DELAY:
		rules.start()
		sounds.append_array([{"kind": "restart_music", "name": "mus_cycling"}, {"kind": "sound", "name": "berry_blender"}])
		_go(_blend)


func _blend() -> void: # `CB2_PlayBlender`.
	if PokeButton.A in pressed:
		view.light(rules.corner(0), &"flash")
	rules.play(PokeButton.A in pressed)
	if rules.over():
		_go(_stop)


func _stop() -> void:
	if rules.wind_down():
		sounds.append({"kind": "stop", "name": "berry_blender"})
		_go(_rank)


func _rank() -> void: # `PrintBlendingRanking`.
	if _wait == RANKING_AT:
		_open_ranking()
	elif _wait >= RANKING_HELD and PokeButton.A in pressed:
		sound("select")
		_go(_result)


func _open_sheet(title: String) -> Gen3MenuWindow:
	var window: Gen3MenuWindow = open(&"sheet", _layout["area"])
	window.text_centered((_layout["title"] as Rect2i).position, (_layout["title"] as Rect2i).size.x, words(title))
	return window


func _open_ranking() -> void:
	var window: Gen3MenuWindow = _open_sheet("ranking")
	view.icons.assign(_layout["icons"])
	var at: Vector2i = _layout["rank"]
	var places: Array[int] = rules.ranking()
	for place: int in places.size():
		window.text(at, _layout["mark"] % [place + 1, player_name(places[place])])
		for score: int in 3:
			window.text_right(Vector2i(_layout["counts"][score], at.y), str(rules.scores[places[place]][score]))
		at.y += _layout["rank_step"][_players]


func _result() -> void: # `PrintBlendingResults`.
	if _wait == ICONS_GONE:
		view.icons = []
	elif _wait == RESULTS_AT:
		_open_results()
	elif _wait > RESULTS_AT and PokeButton.A in pressed:
		_go(_make)


func _open_results() -> void:
	var window: Gen3MenuWindow = _open_sheet("results")
	var at: Vector2i = _layout["result"][_players]
	var places: Array[int] = rules.ranking()
	for place: int in places.size():
		window.text(at, _layout["mark"] % [place + 1, player_name(places[place])])
		window.text(Vector2i(_layout["berry"], at.y), String(berries[places[place]]["name"]) + words("berry"))
		at.y += _layout["result_step"][_players]
	var seconds: int = rules.time / 60
	window.text(Vector2i(0, _layout["speed"]), words("max_speed"))
	window.text(Vector2i(0, _layout["time"]), words("time"))
	if engine == &"ruby":
		_write_parts(window, _layout["speed"], [[121, str(rules.max_rpm / 100), " . "], [142, "%02d" % (rules.max_rpm % 100), words("rpm")]])
		_write_parts(window, _layout["time"], [[102, "%02d" % (seconds / 60), words("min")], [136, "%02d" % (seconds % 60), words("sec")]])
	else:
		window.text_right(Vector2i(168, _layout["speed"]), speed_text(self, rules.max_rpm))
		window.text_right(Vector2i(168, _layout["time"]), "%02d%s%02d%s" % [seconds / 60, words("min"), seconds % 60, words("sec")])


static func _write_parts(window: Gen3MenuWindow, y: int, parts: Array) -> void: # Ruby's numbers, each up to a column and with something after it.
	for part: Array in parts:
		window.text_right(Vector2i(part[0], y), part[1])
		window.text(Vector2i(part[0], y), part[2])


static func speed_text(screen: Gen3MenuScreen, speed: int) -> String: # Emerald's way of writing one.
	return "%d.%02d%s" % [speed / 100, speed % 100, screen.words("rpm")]


func _make() -> void: # The block goes into the case as its message starts.
	close(&"sheet")
	if engine == &"ruby":
		_names = null
	else:
		events.var_set(VAR_DAILY_BLENDER, events.var_get(VAR_DAILY_BLENDER) + 1)
	var blocks := Gen3Pokeblocks.new(data, events)
	var block: Array = Gen3BerryBlender.block(berries, rules.max_rpm, events.random)
	fanfare("level_up")
	_music_at = clock + LEVEL_UP_FRAMES
	events.bag.remove(int(berries[0]["item"]), 1)
	blocks.add(block)
	say("%s%s\n%s%d%s%d%s<PROMPT_CLEAR>" % [blocks.title(block[Gen3Pokeblocks.COLOR]), words("was_made"), words("level_is"), Gen3Pokeblocks.level(block), words("feel_is"), Gen3Pokeblocks.feel(block), words("period")],
		_ask_again, MESSAGE[engine])


func _ask_again() -> void:
	var records: Array[int] = events.blender_records
	records[_players - 2] = maxi(records[_players - 2], rules.max_rpm)
	events.increment_stat(STAT_POKEBLOCKS)
	say(words("again"), func() -> void:
		choose(&"yes_no", _layout["yes_no"], [words("yes"), words("no")], _answer, {"wrap": false}), MESSAGE[engine])


func _answer(index: int) -> void:
	if engine == &"emerald":
		close(&"yes_no")
	if index != 0:
		_end(false)
	elif events.bag.contents(&"berries").is_empty():
		say(words("out_of_berries"), _end.bind(false), MESSAGE[engine])
	elif Gen3Pokeblocks.new(data, events).first_free() < 0:
		say(words("case_full"), _end.bind(false), MESSAGE[engine])
	else:
		_end(true)


func _end(again: bool) -> void:
	fade_out(func() -> void:
		if _music_at > 0:
			_restore_music()
		if again:
			_begin()
		else:
			finish({}))


func _restore_music() -> void:
	_music_at = 0
	sounds.append({"kind": "restart_music"})


func animate() -> void:
	if _music_at > 0 and clock > _music_at:
		_restore_music()


func draw(canvas: Gen3Canvas) -> void:
	view.draw(canvas)
	if _names != null:
		canvas.draw(_names, -view.shake)


func draw_over(canvas: Gen3Canvas) -> void:
	view.draw_over(canvas)


func _draw_names() -> Image: # The player's own in red.
	var image: Image = Gen3Canvas.new(Gen3Canvas.CLEAR).image
	for player: int in _players:
		var name: String = player_name(player)
		var at: Vector2i = _layout["names"][rules.corner(player)]
		if engine == &"emerald":
			at.x += (NAME_WIDTH - font.width(name)) / 2
		font.draw(image, at, name, pair(colors(&"menu" if engine == &"emerald" else &"text"), _layout["name_inks"][int(player == 0)]))
	return image
