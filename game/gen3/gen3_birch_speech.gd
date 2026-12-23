class_name Gen3BirchSpeech
extends Gen3Scene # main_menu.c's `Task_NewGameBirchSpeech_Init` and its followers, and Ruby's `Task_NewGameSpeech1` to `33`. Options: `text_speed`. [member result] is `{"player_name", "gender", "rival_name"}`.

const MUS_ROUTE122: int = 374
const BIRCH_WAIT: int = 216
const SHIFT: int = -60 # How far the lit floor moves aside for the player.
const FLOOR_DARK: int = 8 # `sBirchSpeechBgGradientPal`'s last start.
const PAUSE: int = 96
const SHRINK: int = 48
const SHRINK_FALL: int = 0xC000
const BALL_AT := Vector2i(112, 58)
const PLAYER_AT := Vector2i(180, 60)
const PLAYER_LEFT: int = 240
const ENGINES: Dictionary = {
	&"ruby": {"mon": 298, "mon_at": Vector2i(104, 72), "birch": [60, 64], "players": [0, 1], "cry": 32, "floor": 0, "naming": 0, "gender": Rect2i(3, 5, 5, 4), "yes_no": Vector2i(3, 2)},
	&"emerald": {"mon": 270, "mon_at": Vector2i(100, 75), "birch": [60, 60], "players": [71, 72], "cry": 0, "floor": 1, "naming": 5, "gender": Rect2i(3, 5, 6, 4), "yes_no": Vector2i(3, 2)},
}

var player_name: Variant = ""
var gender: int = 0
var _assets: Gen3Assets
var _layout: Dictionary
var _speed: int
var _task: Callable = _begin
var _timer: int = 0
var _box: Gen3SceneBox
var _menu: Gen3SceneMenu
var _naming: Gen3NamingScreen
var _ball: Gen3BallRelease
var _alpha := Gen3Ramp.new() # The sprites', in sixteenths.
var _floor := Gen3Ramp.new()
var _scroll: int = 0
var _birch_y: int = -1 # Below 0 while Birch and the Pokémon are away.
var _mon_out: bool = false
var _player: int = -1 # The gender on show, or none.
var _player_at := PLAYER_AT
var _shrunk: int = 0
var _fall: int = 0
var _only: StringName = &"" # Which half of the picture the fade reaches while the other keeps its colours.


func _init(game_data: GameData, options: Dictionary = {}) -> void:
	super(game_data)
	_assets = data.gen3_assets(&"new_game")
	_layout = ENGINES[engine]
	_speed = text_speed(options)
	_floor.value = FLOOR_DARK
	_box = Gen3SceneBox.dialogue(self)
	_box.visible = false


func frame(held_buttons: Array[int], pressed_buttons: Array[int]) -> void:
	if _naming == null:
		super(held_buttons, pressed_buttons)
		return
	_naming.frame(held_buttons, pressed_buttons)
	sounds.append_array(_naming.take_sounds())
	if _naming.finished:
		var typed: String = _naming.result["name"]
		player_name = typed if typed != "" else player_name
		_naming = null
		_come_back()


func _step() -> void:
	if _box.visible:
		_box.frame(PokeButton.A in held or PokeButton.B in held, hit(PokeButton.A) or hit(PokeButton.B))
	_task.call()
	if _ball != null:
		_step_ball()
	_alpha.tick()
	_floor.tick()


func _say(name: String) -> void:
	_box.start(filled(_assets.bytes(name), {1: player_name}), _speed)


func _wait() -> bool:
	_timer -= 1
	return _timer >= 0


func _begin() -> void:
	fade(0, 16, 0)
	music(MUS_ROUTE122)
	_timer = BIRCH_WAIT
	_task = _show_birch


func _show_birch() -> void:
	if _wait():
		return
	_birch_y = _layout["birch"][0]
	_alpha.start(0, 16, 10)
	_floor.start(FLOOR_DARK, 0, 20, 8)
	_timer = 80
	_task = _welcome


func _welcome() -> void:
	if _alpha.done and not _wait():
		_say("welcome")
		_task = _this_is


func _this_is() -> void:
	if fading() or not _box.done():
		return
	var text: PackedByteArray = _assets.bytes("this_is")
	if engine == &"ruby":
		text = text.slice(0, -1) + PackedByteArray([Gen3Text.EXT_CTRL_CODE, 8, PAUSE, 0xFB, Gen3Text.EOS])
	_box.start(text, _speed)
	_task = _release


func _release() -> void:
	if _box.printer.state == Gen3Printer.State.PAUSE and _ball == null and not _mon_out:
		_ball = Gen3BallRelease.new(self, _mon_picture(), BALL_AT, _layout["mon_at"])
	if _box.done():
		_say("inhabited")
		_task = _and_you


func _step_ball() -> void:
	_ball.step()
	var cue: int = _layout["cry"]
	if _ball.clock == cue or cue == 0 and _ball.done and not _mon_out:
		cry(_layout["mon"])
	_only = &"back"
	shade = _ball.white
	shade_color = WHITE
	if _ball.done:
		_mon_out = true
		_only = &""
		_ball = null


func _and_you() -> void:
	if _box.done():
		_say("and_you")
		_task = _leave


func _leave() -> void:
	if _box.done():
		_fade_out()
		_timer = 64
		_task = _slide_away


func _fade_out() -> void:
	_alpha.start(16, 0, 2)
	_floor.start(0, FLOOR_DARK, 1, 8)


func _fade_in() -> void:
	_alpha.start(0, 16, 2)
	_floor.start(FLOOR_DARK, 0, 1, 8)


func _slide_away() -> void:
	if _scroll != SHIFT:
		_scroll -= 2
	else:
		_task = _show_player


func _show_player() -> void:
	if not _alpha.done:
		return
	_birch_y = -1
	if _wait():
		return
	_player = 0
	_player_at = PLAYER_AT
	_fade_in()
	_task = _player_shown


func _player_shown() -> void:
	if _alpha.done:
		_task = _ask_gender


func _ask_gender() -> void:
	_say("gender_question")
	_task = _open_gender_menu


func _open_gender_menu() -> void:
	if _box.done():
		_menu = Gen3SceneMenu.new(self, _layout["gender"], [_assets.bytes("boy"), _assets.bytes("girl")], {"frame": 0})
		_task = _choose_gender


func _choose_gender() -> void:
	var choice: int = _menu.step()
	if choice >= 0:
		gender = choice
		_menu = null
		_say("name_question")
		_task = _ask_name
	elif _menu.cursor != _player:
		_alpha.start(16, 0)
		_task = _swap_player


func _swap_player() -> void:
	if not _alpha.done:
		_player_at.x += 4
		return
	_player = _menu.cursor
	_player_at.x = PLAYER_LEFT
	_alpha.start(0, 16)
	_task = _slide_in


func _slide_in() -> void:
	if _player_at.x > PLAYER_AT.x:
		_player_at.x -= 4
	elif _alpha.done:
		_task = _choose_gender


func _names() -> Array[PackedByteArray]:
	var out: Array[PackedByteArray] = []
	var row: String = "female_%d" if gender == 1 else "male_%d"
	while _assets.has(row % out.size()):
		out.append(_assets.bytes(row % out.size()))
	return out


func _ask_name() -> void:
	if not _box.done():
		return
	if engine == &"ruby":
		_menu = Gen3SceneMenu.new(self, Rect2i(3, 2, 9, 10), _names(), {"frame": 0, "wrap": true})
		_task = _choose_name
	elif hit(PokeButton.A) or hit(PokeButton.B):
		fade(0, 0, 16)
		var names: Array[PackedByteArray] = _names()
		player_name = names[randi() % names.size()] if not names.is_empty() else PackedByteArray()
		_task = _open_naming


func _choose_name() -> void: # Ruby's `CreateNameMenu`.
	var choice: int = _menu.step()
	if choice == Gen3SceneMenu.NOTHING:
		return
	if choice == 0:
		player_name = _names()[1]
		fade(0, 0, 16)
		_task = _open_naming
		return
	_menu = null
	if choice > 0:
		player_name = _names()[choice]
		_task = _confirm
	else:
		sound("select")
		_task = _ask_gender


func _open_naming() -> void:
	if fading():
		return
	_menu = null
	_naming = Gen3NamingScreen.new(data, {"kind": "player", "gender": gender})


func _come_back() -> void:
	_box.visible = false
	_scroll = SHIFT
	_floor.value = _layout["floor"]
	_player_at = PLAYER_AT
	_timer = _layout["naming"]
	fade(0, 16, 0)
	_task = _confirm


func _confirm() -> void:
	if not _wait():
		_say("so_its")
		_task = _open_confirm


func _open_confirm() -> void:
	if _box.done():
		_menu = Gen3SceneMenu.yes_no(self, _layout["yes_no"], {"frame": 0})
		_task = _answer_confirm


func _answer_confirm() -> void:
	var choice: int = _menu.step()
	if choice == Gen3SceneMenu.NOTHING:
		return
	_menu = null
	if choice == Gen3SceneMenu.CANCEL:
		sound("select")
	if choice == 0:
		_fade_out()
	_task = _slide_back if choice == 0 else _ask_gender


func _slide_back() -> void:
	if _scroll != 0:
		_scroll += 2
	else:
		_task = _birch_returns


func _birch_returns() -> void:
	if not _alpha.done:
		return
	_player = -1
	_birch_y = _layout["birch"][1]
	_fade_in()
	_say("okay")
	_task = _farewell


func _farewell() -> void:
	if _alpha.done and _box.done():
		_fade_out()
		_timer = 64
		_task = _ready


func _ready() -> void:
	if not _alpha.done:
		return
	_birch_y = -1
	if _wait():
		return
	_player = gender
	_player_at = Vector2i(120, 60)
	_fade_in()
	_say("ready")
	_task = _start_shrink


func _start_shrink() -> void:
	if _alpha.done and _box.done():
		_only = &"back"
		fade(0, 0, 16)
		fade_music(4)
		_task = _shrink


func _shrink() -> void:
	if _shrunk < SHRINK:
		_shrunk += 1
		_fall += SHRINK_FALL
	elif not fading():
		_box.visible = false
		_floor.value = -1
		_only = &"sprites"
		fade(0, 0, 16, WHITE_ALPHA)
		_task = _leave_scene


func _leave_scene() -> void:
	if not fading():
		finish({"player_name": plain(player_name), "gender": gender, "rival_name": ""})


func _mon_picture() -> Image:
	return Gen3Pictures.mon(data, {"species": _layout["mon"]})


func _stage(level: int) -> Image: # `sBirchSpeechBgMap`, its first eight colours [param level] into the gradient.
	return cached(["stage", level], func() -> Image:
		var palette: PackedByteArray = _assets.bytes("stage_palettes").duplicate()
		var gradient: PackedByteArray = _assets.bytes("stage_gradient")
		for index: int in 8:
			palette.encode_u16((index + 1) * 2, gradient.decode_u16((level + index) * 2))
		return Gen3Canvas.tilemap(_assets.bytes("stage_tiles"), _assets.bytes("stage_map"), Gen3Canvas.colors(palette), Vector2i(32, 20)))


func picture() -> Image:
	if _naming != null:
		return _naming.picture()
	var canvas := Gen3Canvas.new()
	if _floor.value >= 0:
		canvas.draw_wrapped(_stage(_floor.value), Vector2i(_scroll, 0))
	_box.draw(canvas)
	if _menu != null:
		_menu.draw(canvas)
	if _only == &"back":
		canvas.fade(shade, shade_color)
	_draw_people(canvas)
	return canvas.image if _only != &"" else shaded(canvas)


func _draw_people(canvas: Gen3Canvas) -> void:
	if _birch_y >= 0:
		var birch: Image = cached("birch", func() -> Image: return Gen3Canvas.tiles(_assets.bytes("birch"), colors_of("birch_palette", _assets), 8))
		centered(canvas, thinned("birch", birch, _alpha.value), Vector2i(136, _birch_y))
		if _mon_out:
			centered(canvas, thinned("mon", _mon_picture(), _alpha.value), _layout["mon_at"])
	if _ball != null:
		_ball.draw(canvas)
	if _player < 0:
		return
	var player: Image = Gen3Pictures.trainer(data, _layout["players"][_player])
	if _only == &"sprites":
		player = tinted(["player", _player], player, shade, WHITE)
	else:
		player = thinned(["player", _player], player, _alpha.value)
	if _shrunk > 0:
		player = Gen3Canvas.scaled(player, Vector2i.ONE * ((256 - 2 * _shrunk) * 64 >> 8))
	centered(canvas, player, _player_at + Vector2i(0, _fall >> 16))
