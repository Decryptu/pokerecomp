class_name Gen3EggHatchScreen
extends Gen3Scene # egg_hatch.c, FireRed's in daycare.c: the egg shakes, cracks and bursts, then its Pokémon may be named. The caller has hatched [member mon] already.

enum State { FADE_IN, READY, WAIT, HATCH, CRY, HATCHED, QUESTION, ASK, CHOOSE, FADE_OUT }
enum Egg { STILL, SHAKE, CRACK, OPEN, HOLD, BURST, REVEAL }

const EGG_AT := Vector2i(120, 75)
const SHARDS_AT := Vector2i(120, 60)
const SHARD_FALL: int = 100
const SHARD_FLOOR: int = 20
const SHAKES: Dictionary = {Egg.SHAKE: [20, 1, 0, 1, 1], Egg.CRACK: [20, 2, 30, 2, 0], Egg.OPEN: [38, 2, 30, 2, 2]} # Frames, reach, pause before, the picture from the fifteenth frame, shards then.
const EMERGE: Array[int] = [40, 18, 12] # `sAffineAnim_Battler_Emerge`'s first scale, its step and its frames.
const FANFARE: int = 220
const CRY: int = 70
const ANIMATED: int = 34 # How long Emerald's second picture stays while the cry plays.
const ENGINES: Dictionary = { # `tops` is the two messages' first line, `ink` the text, shadow and paper; Ruby's is on the window frame's palette.
	&"ruby": {"text": Rect2i(3, 15, 26, 4), "tops": [0, 0], "ink": [15, 1, 0], "line": 16, "choice": Rect2i(23, 9, 4, 4), "mon_y": 70, "songs": [376, 377, 371], "burst": 113},
	&"firered": {"text": Rect2i(2, 15, 26, 4), "tops": [3, 2], "ink": [5, 6, 15], "line": 15, "choice": Rect2i(21, 9, 6, 4), "mon_y": 70, "songs": [263, 264, 259], "burst": 106},
	&"emerald": {"text": Rect2i(2, 15, 26, 4), "tops": [3, 2], "ink": [5, 6, 15], "line": 16, "choice": Rect2i(21, 9, 5, 4), "mon_y": 75, "songs": [376, 377, 371], "burst": 113},
}

var mon: Dictionary
var state: State = State.FADE_IN
var egg: Egg = Egg.STILL
var _options: Dictionary
var _assets: Gen3Assets
var _look: Dictionary
var _random: Gen3Random
var _boxes: Array[Gen3SceneBox] = []
var _message: int = -1
var _menu: Gen3SceneMenu
var _child: Gen3Screen
var _wait: int = 0
var _timer: int = 0
var _pause: int = 0
var _angle: int = 0
var _cel: int = 0
var _shards: Array[Dictionary] = []
var _thrown: int = 0
var _scale: int = 0
var _rise: int = 0
var _animated: int = 0


func _init(game_data: GameData, row: Dictionary, options: Dictionary = {}) -> void: # Options: `text_speed`, `frame` and `random`, a [Gen3Random].
	super(game_data)
	help_for = Gen3HelpTopics.OFF
	mon = row
	_options = options
	_assets = data.gen3_assets(&"egg_hatch")
	_look = ENGINES[engine]
	_random = options.get("random", Gen3Random.new())
	var colors: PackedInt32Array = colors_of("text_palette", ui) if engine == &"ruby" else colors_of("textbox_palette", data.gen3_assets(&"evolution"))
	for top: int in _look["tops"]:
		_boxes.append(Gen3SceneBox.plain(self, _look["text"], colors, _look["ink"], {"top": Vector2i(0, top), "line": _look["line"]}))
	fade(0, 16, 0)


func frame(held_buttons: Array[int], pressed_buttons: Array[int]) -> void:
	if _child == null:
		super(held_buttons, pressed_buttons)
		return
	_child.frame(held_buttons, pressed_buttons)
	sounds.append_array(_child.take_sounds())
	if _child.finished:
		_finish(String(_child.result.get("name", "")))


func _finish(name: String) -> void:
	if name != "":
		mon["nickname"] = name
	finish({"nickname": String(mon["nickname"])})


func _step() -> void:
	_step_music()
	_wait = maxi(_wait - 1, 0)
	_animated = maxi(_animated - 1, 0)
	_step_state()
	_step_egg()
	for shard: Dictionary in _shards:
		shard["at"] += shard["speed"]
		shard["speed"].y += SHARD_FALL
	_shards = _shards.filter(func(shard: Dictionary) -> bool: return shard["at"].y / 256 <= SHARD_FLOOR or shard["speed"].y <= 0)


func _step_music() -> void: # `Task_EggHatchPlayBGM`.
	match clock:
		1: music(0)
		2: music(_look["songs"][0])
		62: music(_look["songs"][1])


func _step_state() -> void:
	match state:
		State.FADE_IN: state = State.READY
		State.READY:
			if not fading():
				_wait = 31
				state = State.WAIT
		State.WAIT:
			if _wait == 0:
				egg = Egg.SHAKE
				state = State.HATCH
		State.HATCH:
			if egg == Egg.STILL:
				state = State.CRY
				if engine != &"ruby":
					cry(int(mon["species"]))
					_wait = CRY
					_animated = ANIMATED
		State.CRY, State.HATCHED, State.ASK: _step_words()
		State.CHOOSE: _choose()
		State.FADE_OUT:
			if not fading():
				_finish("")


func _step_words() -> void: # From the cry to the nickname question.
	match state:
		State.CRY:
			if _wait == 0:
				_say(0, "hatched", 0)
				fanfare(_look["songs"][2])
				_wait = FANFARE
				state = State.HATCHED
		State.HATCHED:
			if _wait == 0:
				_say(1, "question", text_speed(_options) if engine == &"ruby" else 1)
				state = State.ASK
		State.ASK:
			_boxes[1].frame(PokeButton.A in held or PokeButton.B in held, hit(PokeButton.A) or hit(PokeButton.B))
			if _boxes[1].done():
				_menu = Gen3SceneMenu.new(self, _look["choice"], ["YES", "NO"], {"frame": int(_options.get("frame", 0))}.merged({"top": 2, "row": 14} if engine == &"firered" else {}))
				state = State.CHOOSE


func _say(message: int, text: String, speed: int) -> void:
	_message = message
	_boxes[message].start(filled(_assets.bytes(text), {2: String(mon["nickname"])}), speed)


func _choose() -> void:
	var answer: int = _menu.step()
	if answer == 0:
		_child = Gen3NamingScreen.new(data, {"kind": "pokemon", "mon": mon})
	elif answer != Gen3SceneMenu.NOTHING:
		_menu = null
		fade(0, 0, 16)
		state = State.FADE_OUT


func _step_egg() -> void:
	match egg:
		Egg.SHAKE, Egg.CRACK, Egg.OPEN: _shake(SHAKES[egg])
		Egg.HOLD:
			_timer += 1
			if _timer > 50:
				_next_egg()
		Egg.BURST:
			if _timer == 0:
				fade(-1, 0, 16, WHITE)
			if _timer < 4:
				for count: int in 4:
					_throw_shard()
			_timer += 1
			if not fading():
				play(_look["burst"])
				_next_egg()
		Egg.REVEAL: _reveal()


func _next_egg() -> void:
	egg = (egg + 1) as Egg
	_timer = 0
	_pause = 0


func _shake(row: Array) -> void:
	_pause += 1
	if _pause <= int(row[2]):
		return
	_timer += 1
	if _timer > int(row[0]):
		_next_egg()
		return
	_angle = (_angle + 20) & 0xFF
	if _timer == 15:
		play(SE_BALL)
		_cel = row[3]
		for count: int in row[4]:
			_throw_shard()
	elif _timer == 30:
		play(SE_BALL)


func _throw_shard() -> void: # `CreateRandomEggShardSprite`.
	var speeds: PackedByteArray = _assets.bytes("shard_speeds")
	var at: int = _thrown * 4
	_thrown += 1
	_shards.append({"at": Vector2i.ZERO, "speed": Vector2i(speeds.decode_s16(at), speeds.decode_s16(at + 2)), "cel": _random.next() % 4})


func _reveal() -> void:
	_scale = EMERGE[0] + EMERGE[1] * mini(_timer, EMERGE[2])
	if _timer == 8:
		fade(-1, 16, 0, WHITE)
	if _timer <= 9:
		_rise += 1
	if _timer > 40:
		egg = Egg.STILL
	_timer += 1


func picture() -> Image:
	if _child != null:
		return _child.picture()
	var canvas := Gen3Canvas.new(Gen3FieldVram.rgba(data.gen3_assets(&"evolution").bytes("textbox_palette").decode_u16(0)))
	canvas.draw(cached("platform", _platform), Vector2i.ZERO)
	if _scale > 0:
		_draw_mon(canvas)
	for shard: Dictionary in _shards:
		centered(canvas, _tile("shards", shard["cel"], 1), SHARDS_AT + shard["at"] / 256)
	if _scale == 0:
		var reach: int = 1 if egg == Egg.SHAKE else 2
		centered(canvas, _tile("egg", _cel, 4), EGG_AT + Vector2i(sine(_angle, reach), 0))
	canvas.draw(battle_box(), Vector2i.ZERO)
	if _message >= 0:
		_boxes[_message].draw(canvas)
	if _menu != null:
		_menu.draw(canvas)
	return shaded(canvas)


func _platform() -> Image:
	var colors := PackedInt32Array()
	colors.resize(16)
	colors.append_array(colors_of("platform_palette", _assets))
	return Gen3Canvas.tilemap(_assets.bytes("platform_tiles"), _assets.bytes("platform_map"), colors, Vector2i(30, 20), {"stride": 32})


func _tile(name: String, cel: int, side: int) -> Image:
	return cached([name, cel], func() -> Image: return Gen3Canvas.tiles(_assets.bytes(name), colors_of("egg_palette", _assets), side, cel * side * side, side * side))


func _draw_mon(canvas: Gen3Canvas) -> void:
	var species: int = int(mon["species"])
	var second: int = 1 if engine == &"emerald" and _animated > 0 else 0
	var sprite: Image = cached(["mon", second], func() -> Image: return Gen3Pictures.mon(data, mon, false, second))
	if _scale < 256:
		sprite = Gen3Canvas.scaled(sprite, Vector2i(64, 64) * _scale / 256)
	var sunk: int = 0 if engine == &"emerald" else _assets.bytes("front_places")[data.gen3_species_id(species) * 4 + 1]
	centered(canvas, sprite, Vector2i(EGG_AT.x, int(_look["mon_y"]) - _rise + sunk))
