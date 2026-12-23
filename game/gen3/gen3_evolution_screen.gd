class_name Gen3EvolutionScreen
extends Gen3Scene # evolution_scene.c: the two Pokémon swapping in white, B to stop them, then the moves the new one learns.

enum State { FADE_IN, INTRO, INTRO_CRY, INTRO_JINGLE, DARKEN, SPIRAL, ARC, CYCLE, CIRCLE, SPRAY, RESTORE, EVOLVED_CRY, EVOLVED, LEARN, LEARNED, LEARN_WAIT, REPLACE, END, CANCEL, CANCEL_CRY, CANCELLED }
enum Move { TRYING, FULL, DELETE, ASK, CHOOSE, SUMMARY, FORGET, FORGOT, AND, STOP, REFUSED, RETRY }

const JINGLE: int = 60 # The evolution's opening sound, which the scene plays out before its music.
const CRY: int = 70
const LEARN_PAUSE: int = 0x40
const MIDDLE := Vector2i(120, 64)
const FULL_SIZE: int = 256
const SMALL_SIZE: int = 16
const FIRST_SPEED: int = 8
const LAST_SPEED: int = 128
const DARK_ARROW: int = 64 # `DARK_DOWN_ARROW_OFFSET`: eight tiles along the strip.
const ANIMATED: int = 34 # How long Emerald's second picture stays while the cry plays.
const HIDDEN: Array[int] = [15, 19, 57, 70, 148, 249, 127, 291] # `sHMMoves`.
const ENGINES: Dictionary = { # `ink` is the text, shadow and paper of the battle's message box, `choice` its YES and NO's window.
	&"ruby": {"text": Rect2i(2, 15, 26, 4), "top": Vector2i(0, 0), "ink": [1, 8, 15], "choice": Rect2i(25, 9, 4, 4), "cursor": Vector2i(199, 72), "gray": [0x7FE0, 0x2529, 0x7FFF, 0x675A], "words": Vector2i(200, 72)},
	&"firered": {"text": Rect2i(1, 15, 28, 4), "top": Vector2i(2, 2), "ink": [1, 6, 15], "choice": Rect2i(24, 9, 5, 4), "cursor": Vector2i(192, 72), "gray": [0x2529, 0x2529, 0x7FFF, 0x675A], "words": Vector2i(200, 74)},
	&"emerald": {"text": Rect2i(2, 15, 26, 4), "top": Vector2i(0, 1), "ink": [1, 6, 15], "choice": Rect2i(25, 9, 4, 4), "cursor": Vector2i(200, 72), "words": Vector2i(208, 73)},
}
const SONGS: Dictionary = {
	&"ruby": {"intro": 376, "music": 377, "evolved": 371, "learned": 367, "showers": [140, 183, 102, 202]},
	&"firered": {"intro": 263, "music": 264, "evolved": 259, "learned": 257, "showers": [133, 176, 95, 195]},
	&"emerald": {"intro": 376, "music": 377, "evolved": 371, "learned": 367, "showers": [140, 183, 102, 202]},
}

var open_screen: Callable # `func(name: StringName, options: Dictionary) -> Gen3Screen`: `summary` with `party`, `index`, `mode` "select_move" and `move`, whose result's `slot` is the move to forget. Without it no move is forgotten.
var mon: Dictionary
var target: int
var state: State = State.FADE_IN
var _options: Dictionary
var _assets: Gen3Assets
var _look: Dictionary
var _songs: Dictionary
var _random: Gen3Random
var _before: int
var _dark: bool = false
var _ground := PackedInt32Array()
var _box: Gen3SceneBox
var _speed: int
var _sparkles: Gen3EvolutionSparkles
var _swirl: Gen3EvolutionSwirl
var _wait: int = 0
var _evolved: bool = false
var _doubted: bool = false # FireRed stops an evolution the National Pokédex has not unlocked.
var _sizes: Array[int] = [FULL_SIZE, 0] # The two sprites' scales; 0 hides one.
var _growth: int = 0
var _showing: int = 0
var _animated: int = 0
var _moves: Array = []
var _move: int = 0
var _forgotten: int = 0
var _asking: Move = Move.TRYING
var _yes: Move = Move.SUMMARY
var _no: Move = Move.STOP
var _cursor: int = -1
var _child: Gen3Screen


func _init(game_data: GameData, row: Dictionary, species: int, options: Dictionary = {}) -> void: # Options: `can_stop`, `party` and `index` for the summary, `text_speed`, `frame`, `national_dex` (default true) and `random`, a [Gen3Random].
	super(game_data)
	mon = row
	target = species
	_options = options
	_assets = data.gen3_assets(&"evolution")
	_look = ENGINES[engine]
	_songs = SONGS[engine]
	_random = options.get("random", Gen3Random.new())
	_before = int(mon["species"])
	_doubted = engine == &"firered" and not bool(options.get("national_dex", true)) and target > 151
	_speed = text_speed(options)
	_ground.resize(32)
	_ground.append_array(colors_of("ground_palette", _assets))
	var colors: PackedInt32Array = colors_of("textbox_palette", _assets)
	_box = Gen3SceneBox.plain(self, _look["text"], colors, _look["ink"], {"top": _look["top"], "arrow": _arrows(colors)})
	_sparkles = Gen3EvolutionSparkles.new(self, _assets)
	_swirl = Gen3EvolutionSwirl.new(self, _assets) if _assets.has("swirl_tiles") else null
	fade(0, 16, 0)


func _arrows(colors: PackedInt32Array) -> Array: # `useAlternateDownArrow`'s.
	if engine == &"ruby":
		return Gen3Printer.arrow_frames(data, engine, colors)
	if engine == &"firered":
		var sheet: Image = Gen3Canvas.tiles(data.world_text_box().get("arrow", PackedByteArray()), colors, 16)
		return range(3).map(func(step_index: int) -> Image: return sheet.get_region(Rect2i(DARK_ARROW + step_index * 16, 0, 10, 12)))
	var strip: Image = Gen3Canvas.tiles(_assets.bytes("arrow"), colors, 1)
	return range(3).map(func(shift: int) -> Image: return strip.get_region(Rect2i(0, shift, 8, 16)))


func frame(held_buttons: Array[int], pressed_buttons: Array[int]) -> void:
	if _child == null:
		super(held_buttons, pressed_buttons)
		return
	_child.frame(held_buttons, pressed_buttons)
	sounds.append_array(_child.take_sounds())
	if _child.finished:
		_forget(int(_child.result.get("slot", -1)))
		_child = null
		fade(0, 16, 0)


func _step() -> void:
	_box.frame(PokeButton.A in held or PokeButton.B in held, hit(PokeButton.A) or hit(PokeButton.B))
	_wait = maxi(_wait - 1, 0)
	_animated = maxi(_animated - 1, 0)
	if state <= State.SPRAY:
		_step_scene()
	elif state < State.LEARN:
		_step_evolved()
	elif state <= State.END:
		_step_learning()
	else:
		_step_cancelled()
	_sparkles.step(_random.next)
	if _sparkles.flash:
		tint([&"ground", &"mons", &"sparkles"], 16, 16, 0, WHITE)
	if _swirl != null:
		_swirl.step()
		if _swirl.loaded:
			tints[&"ground"] = [0, WHITE]


func _next(ready: bool = true) -> bool:
	if ready:
		state = (state + 1) as State
	return ready


func _shower(kind: Gen3EvolutionSparkles.Shower) -> void:
	_sparkles.start(kind)
	play(_songs["showers"][kind])


func _step_scene() -> void:
	match state:
		State.FADE_IN: _next()
		State.INTRO:
			if _next(not fading()):
				_say("evolving")
		State.INTRO_CRY:
			if _next(_box.done()):
				_cry(_before)
		State.INTRO_JINGLE:
			if _next(_wait == 0):
				play(_songs["intro"])
				_wait = JINGLE
		State.DARKEN:
			if _next(_wait == 0):
				music(_songs["music"])
				tint([&"ground"], 4, 0, 16, BLACK)
		State.SPIRAL:
			if _next(not fading()):
				if _swirl != null:
					_swirl.start()
				_dark = true
				_shower(Gen3EvolutionSparkles.Shower.SPIRAL)
				tint([&"mons"], 10, 0, 16, WHITE)
		State.ARC:
			if _next(not _sparkles.running):
				_shower(Gen3EvolutionSparkles.Shower.ARC)
		State.CYCLE: _step_cycle()
		State.CIRCLE:
			_shower(Gen3EvolutionSparkles.Shower.CIRCLE)
			_next()
		State.SPRAY:
			if _next(not _sparkles.running):
				_shower(Gen3EvolutionSparkles.Shower.SPRAY)
				tint([&"ground", &"sparkles"], 0, 0, 16, WHITE)


func _step_cycle() -> void: # `CycleEvolutionMonSprite`, once the arc has run out.
	if _sparkles.running:
		return
	if _growth == 0:
		tints[&"mons"] = [16, WHITE]
		_growth = FIRST_SPEED
		_sizes = [FULL_SIZE, SMALL_SIZE]
		return
	if _doubted or (held == [PokeButton.B] and bool(_options.get("can_stop", true))):
		_sizes = [FULL_SIZE, 0]
		state = State.CANCEL
		if _swirl != null:
			_swirl.running = false
		return
	var settled: bool = _sizes[_showing] == FULL_SIZE and _sizes[1 - _showing] == SMALL_SIZE
	if not settled:
		_sizes[_showing] = mini(_sizes[_showing] + _growth, FULL_SIZE)
		_sizes[1 - _showing] = maxi(_sizes[1 - _showing] - _growth, SMALL_SIZE)
	elif _growth == LAST_SPEED:
		_sizes = [0, FULL_SIZE]
		_next()
	else:
		_growth += 2
		_showing = 1 - _showing


func _step_evolved() -> void:
	match state:
		State.RESTORE:
			if _next(not _sparkles.running and not fading()):
				music(0)
				_restore(BLACK, [&"ground"])
		State.EVOLVED_CRY:
			if _next(not fading()):
				_cry(target)
		State.EVOLVED:
			if _next(_wait == 0):
				_say("evolved")
				music(_songs["evolved"])
				_evolved = true
				Gen3Mon.evolve(data, mon, target)
				_moves = Gen3Mon.moves_at_level(data, target, int(mon["level"]))


func _step_cancelled() -> void:
	match state:
		State.CANCEL:
			music(0)
			_restore(WHITE, [&"ground", &"mons"])
			_next()
		State.CANCEL_CRY:
			if _next(not fading()):
				_cry(_before)
		State.CANCELLED:
			if _wait == 0:
				_say("question" if _doubted and _assets.has("question") else "stopped")
				state = State.LEARN


func _restore(color: int, parts: Array) -> void: # `RestoreBgAfterAnim`: the battle's ground comes back.
	if _swirl != null:
		_swirl.running = false
	_dark = false
	tint(parts, 0, 16, 0, color)


func _cry(species: int) -> void:
	cry(species)
	_wait = CRY
	_animated = ANIMATED


func _say(text: String, move: int = _move) -> void:
	var name_before: String = String(mon["nickname"])
	var new_name: String = String(data.species(target).get("name", ""))
	_box.start(filled(_assets.bytes(text), {0: name_before, 1: String(data.move(move).get("name", "")), 2: name_before, 3: new_name}), _speed)


func _step_learning() -> void:
	match state:
		State.LEARN:
			if _box.done():
				_learn()
		State.LEARNED:
			if _next(_box.done()):
				fanfare(_songs["learned"])
				_say("learned")
				_wait = 0
		State.LEARN_WAIT:
			if _box.done():
				_growth += 1
				if _growth >= LEARN_PAUSE:
					state = State.LEARN
		State.REPLACE: _step_replacing()
		State.END:
			if not fading():
				finish({"evolved": _evolved, "shedinja": _evolved and _sheds()})


func _learn() -> void: # `MonTryLearningNewMove`, until the level's moves run out.
	_growth = 0
	while not _moves.is_empty():
		_move = int(_moves.pop_front())
		if _move in (mon["moves"] as Array).map(func(known: Variant) -> int: return int(known)):
			continue
		if Gen3Mon.add_move(data, mon, _move):
			state = State.LEARNED
		else:
			state = State.REPLACE
			_asking = Move.TRYING
		return
	fade(0, 0, 16)
	state = State.END


func _sheds() -> bool: # `CreateShedinja`, whose party slot is the caller's to find.
	var rows: Array = data.evolutions(_before)
	return not rows.is_empty() and int(rows[0]["method"]) == Gen3Mon.Evolve.NINJASK


func _step_replacing() -> void:
	if _asking == Move.CHOOSE:
		_choose()
		return
	if not _box.done():
		return
	match _asking:
		Move.TRYING, Move.FULL:
			_say("trying" if _asking == Move.TRYING else "full")
			_asking = (_asking + 1) as Move
		Move.DELETE: _ask("delete", Move.SUMMARY, Move.STOP)
		Move.ASK:
			_cursor = 0
			_asking = Move.CHOOSE
		Move.SUMMARY: _open_summary()
		Move.FORGOT:
			_say("forgot", _forgotten)
			_asking = Move.AND
		Move.AND:
			_say("and")
			state = State.LEARNED
		Move.STOP: _ask("stop", Move.REFUSED, Move.TRYING)
		Move.REFUSED:
			_say("refused")
			state = State.LEARN
		Move.RETRY:
			if not fading():
				fade(0, 0, 16)
				_asking = Move.SUMMARY


func _ask(text: String, yes: Move, no: Move) -> void:
	_say(text)
	_yes = yes
	_no = no
	_asking = Move.ASK


func _choose() -> void:
	var to: int = 0 if hit(PokeButton.UP) else 1 if hit(PokeButton.DOWN) else _cursor
	if to != _cursor:
		sound("select")
		_cursor = to
	if hit(PokeButton.A) or hit(PokeButton.B):
		sound("select")
		_asking = _yes if _cursor == 0 and hit(PokeButton.A) else _no
		_cursor = -1
		_box.start("", 0)
		if _asking == Move.SUMMARY:
			fade(0, 0, 16)


func _open_summary() -> void: # `ShowSelectMovePokemonSummaryScreen`.
	if fading():
		return
	_asking = Move.STOP
	if open_screen.is_valid():
		_child = open_screen.call(&"summary", {"party": _options.get("party", [mon]), "index": int(_options.get("index", 0)), "mode": "select_move", "move": _move})
	if _child == null:
		fade(0, 16, 0)


func _forget(slot: int) -> void:
	if slot < 0 or slot >= (mon["moves"] as Array).size():
		return
	_forgotten = int(mon["moves"][slot])
	if _forgotten in HIDDEN:
		_say("hm")
		_asking = Move.RETRY
		return
	Gen3Mon.replace_move(data, mon, slot, _move)
	_say("poof")
	_asking = Move.FORGOT


func picture() -> Image:
	if _child != null:
		return _child.picture()
	var canvas := Gen3Canvas.new(Gen3FieldVram.rgba(_assets.bytes("textbox_palette").decode_u16(0)))
	_draw_ground(canvas)
	var spark: int = tints.get(&"sparkles", [0, 0])[0]
	_sparkles.draw(canvas, true, spark)
	for index: int in 2:
		if _sizes[index] > 0:
			_draw_mon(canvas, index)
	_sparkles.draw(canvas, false, spark)
	canvas.draw(_textbox(), Vector2i.ZERO)
	_box.draw(canvas)
	if _cursor >= 0:
		_draw_choice(canvas)
	return shaded(canvas)


func _draw_ground(canvas: Gen3Canvas) -> void: # The flash comes over the black the ground had faded to.
	var faded: Array = tints.get(&"ground", [0, BLACK])
	if _swirl != null and _swirl.running:
		_swirl.draw(canvas)
		canvas.fade(faded[0] if faded[1] == WHITE else 0, WHITE)
		return
	if _dark:
		canvas.fade(16, BLACK)
	elif faded[0] < 16:
		canvas.draw(map_image("ground_map", "ground_tiles", _ground, Vector2i(30, 20), {"assets": _assets, "stride": 32, "from": Vector2i(0, 32)}), Vector2i.ZERO)
	canvas.fade(faded[0], faded[1])


func _draw_mon(canvas: Gen3Canvas, index: int) -> void:
	var species: int = target if index == 1 else _before
	var second: int = 1 if engine == &"emerald" and _animated > 0 else 0
	var row: Dictionary = {"species": species, "personality": mon.get("personality", 0), "ot_id": mon.get("ot_id", 0)}
	var faded: Array = tints.get(&"mons", [0, WHITE])
	var sprite: Image = tinted(["mon", index, second], Gen3Pictures.mon(data, row, false, second), faded[0], faded[1])
	if _sizes[index] != FULL_SIZE:
		var side: int = 64 * 256 / (65536 / _sizes[index])
		sprite = Gen3Canvas.scaled(sprite, Vector2i(side, side))
	centered(canvas, sprite, MIDDLE)


func _textbox() -> Image:
	return map_image("textbox_map", "textbox_tiles", colors_of("textbox_palette", _assets), Vector2i(30, 20), {"assets": _assets, "stride": 32})


func _draw_choice(canvas: Gen3Canvas) -> void: # `HandleBattleWindow` with the battle's own YES and NO.
	var colors: PackedInt32Array = _choice_colors()
	canvas.draw(cached("choice", func() -> Image:
		var window: Rect2i = _look["choice"]
		var out := Gen3Canvas.new(0)
		out.frame(window_frame(int(_options.get("frame", 0))), window, colors[14])
		write(out.image, _look["words"], _assets.bytes("yes_no"), colors, [13, 15])
		return out.image), Vector2i.ZERO)
	var at: Vector2i = _look["cursor"] + Vector2i(0, _cursor * 16)
	if engine == &"ruby":
		canvas.draw(Gen3SceneMenu.outline(self, 32), at)
	else:
		canvas.draw(cached("arrow", func() -> Image: return Gen3Canvas.tiles(_assets.bytes("textbox_tiles"), colors_of("textbox_palette", _assets), 1, 1, 2)), at)


func _choice_colors() -> PackedInt32Array:
	if _assets.has("choice_palette"):
		return colors_of("choice_palette", _assets)
	var out := PackedInt32Array()
	out.resize(12)
	for color: int in _look["gray"]:
		out.append(Gen3FieldVram.rgba(color))
	return out
