class_name Gen3SavePrompt
extends Gen3Scene # start_menu.c's save dialogue over the field: the player's numbers, YES and NO, then the host's own save.

const SE_BOO: int = 22
const SE_SAVE: Dictionary = {&"ruby": 55, &"firered": 48, &"emerald": 55}
const JINGLE: int = 42 # The save sound's length, for which `IsSEPlaying` holds the last message.
const STAY: int = 60 # `SaveStartTimer`.
const YES_NO := Vector2i(21, 9)
const GENDERS: Array = [8, 4] # `TEXT_COLOR_BLUE` and `TEXT_COLOR_RED`; each one's shadow follows it.
const ENGINES: Dictionary = { # `short` is the window's size before the Pokédex and `value` where a row's number ends, or starts on FireRed.
	&"ruby": {"size": Vector2i(12, 10), "short": Vector2i(12, 8), "first": 16, "row": 16, "label": 0, "value": 96, "top": 0},
	&"firered": {"size": Vector2i(14, 9), "short": Vector2i(14, 9), "first": 14, "row": 14, "label": 2, "value": 60, "top": 0},
	&"emerald": {"size": Vector2i(14, 10), "short": Vector2i(14, 8), "first": 17, "row": 16, "label": 0, "value": 112, "top": 1},
}

enum Step { ASK, CONFIRM, WARN, OVERWRITE, SAVING, HOST, RESULT, STAY, CLOSE }

var wants_save: bool = false # The host must save now, then call [method saved].
var _assets: Gen3Assets
var _options: Dictionary
var _info: Dictionary
var _box: Gen3SceneBox
var _menu: Gen3SceneMenu
var _step_now: Step = Step.ASK
var _ok: bool = false
var _wait: int = 0
var _speed: int
var _window: Image


func _init(game_data: GameData, options: Dictionary = {}) -> void: # Options: `backdrop`, the field's [Image]; `save_info` (`player_name`, `gender`, `location`, `badges`, `dex_count`, `play_time`); `has_save`, `different_file`, `frame` and `text_speed`; `ask` for another first line, `before` to call when the save is about to be made, or `question` alone, which starts on NO and answers with `yes`.
	super(game_data)
	help_for = Gen3HelpTopics.Context.SAVE
	_assets = data.gen3_assets(&"main_menu")
	_options = options
	_info = options.get("save_info", {})
	_speed = text_speed(options)
	_box = Gen3SceneBox.dialogue(self)
	if _options.has("question"):
		_start(Gen3Text.encode(String(_options["question"])))
		return
	_window = _draw_info()
	if _options.has("ask"):
		_start(Gen3Text.encode(String(_options["ask"])))
	else:
		_say("save_ask")


func saved(ok: bool) -> void:
	if not wants_save:
		return
	wants_save = false
	_ok = ok
	_say("save_done" if ok else "save_error")
	_step_now = Step.RESULT


func _say(text: String) -> void:
	_start(_assets.bytes(text))


func _start(text: PackedByteArray) -> void:
	_box.start(filled(text, {1: String(_info.get("player_name", ""))}), _speed)


func _step() -> void:
	_box.frame(PokeButton.A in held or PokeButton.B in held, hit(PokeButton.A) or hit(PokeButton.B))
	match _step_now:
		Step.ASK, Step.WARN:
			if _box.done():
				var frame_index: int = int(_options.get("frame", 0)) if engine != &"firered" else -1
				var refuses: bool = _step_now == Step.WARN and engine != &"ruby" and bool(_options.get("different_file", false))
				_menu = Gen3SceneMenu.yes_no(self, YES_NO, {"cursor": 1 if refuses or _options.has("question") else 0, "frame": frame_index})
				_step_now = (_step_now + 1) as Step
		Step.CONFIRM, Step.OVERWRITE: _choose()
		Step.SAVING:
			if _box.done():
				if _options.has("before"):
					(_options["before"] as Callable).call()
				wants_save = true
				_step_now = Step.HOST
		Step.RESULT:
			if _box.done():
				play(int(SE_SAVE[engine]) if _ok else SE_BOO)
				_wait = STAY + (JINGLE if _ok else 0)
				_step_now = Step.STAY
		Step.STAY: _linger()


func _choose() -> void:
	var choice: int = _menu.step()
	if choice == Gen3SceneMenu.NOTHING:
		return
	_menu = null
	if choice != 0:
		if choice == Gen3SceneMenu.CANCEL:
			sound("select")
		finish({"saved": false, "cancelled": true})
	elif _options.has("question"):
		finish({"yes": true})
	elif _step_now == Step.CONFIRM and bool(_options.get("has_save", false)):
		_say("save_different" if bool(_options.get("different_file", false)) else "save_exists")
		_step_now = Step.WARN
	else:
		_say("save_saving")
		_step_now = Step.SAVING


func _linger() -> void: # A saved game leaves by itself or on A; an error waits for A.
	_wait = maxi(_wait - 1, 0)
	var asked: bool = PokeButton.A in held
	if _ok and asked and _wait < STAY:
		sound("select")
		finish({"saved": true, "cancelled": false})
	elif _wait == 0 and (_ok or asked):
		finish({"saved": _ok, "cancelled": false})


func _draw_info() -> Image:
	var look: Dictionary = ENGINES[engine]
	var dex: bool = int(_info.get("dex_count", -1)) >= 0
	var size: Vector2i = look["size"] if dex else look["short"]
	var canvas := Gen3Canvas.new(Gen3Canvas.CLEAR, (size + Vector2i(2, 2)) * 8)
	var frlg: bool = engine == &"firered"
	var colors: PackedInt32Array = Gen3Canvas.colors(shared.bytes("window_palettes").slice(0x60, 0x80)) if frlg else colors_of("text_palette", ui)
	canvas.frame(window_frame(-1 if frlg else int(_options.get("frame", 0))), Rect2i(Vector2i.ONE, size), colors[15 if engine == &"ruby" else 1])
	_draw_place(canvas.image, colors)
	var ink: Array = [1, 8] if engine == &"ruby" else [2, 3]
	var bold: int = GENDERS[clampi(int(_info.get("gender", 0)), 0, 1)]
	var value_ink: Array = ink if engine == &"ruby" else [4, 5] if frlg else [bold, bold + 1]
	var style: Dictionary = {"style": Gen3Font.SMALL} if frlg else {}
	var y: int = 8 + int(look["first"])
	for row: Array in _rows(dex):
		write(canvas.image, Vector2i(8 + int(look["label"]), y), _assets.bytes("stat_%s" % row[0]), colors, ink, style)
		var x: int = 8 + int(look["value"]) - (0 if frlg else font.width(row[1]))
		var named: bool = frlg and row[0] == "player"
		write(canvas.image, Vector2i(x, y), row[1], colors, [2, 3] if named else value_ink, {} if named else style)
		y += int(look["row"])
	return canvas.image


func _rows(dex: bool) -> Array:
	var rows: Array = [["player", String(_info.get("player_name", ""))], ["badges", str(int(_info.get("badges", 0)))]]
	if dex:
		rows.append(["pokedex", str(int(_info["dex_count"]))])
	rows.append(["time", played(_info.get("play_time", 0), engine == &"ruby")])
	return rows


func _draw_place(target: Image, colors: PackedInt32Array) -> void:
	var place: String = String(_info.get("location", ""))
	match engine:
		&"ruby": write(target, Vector2i(8, 8), place, colors, [1, 8])
		&"firered": write(target, Vector2i(8 + (112 - font.width(place)) / 2, 8), place, colors, [8, 9])
		_: write(target, Vector2i(8, 9), place, colors, [6, 7])


func picture() -> Image:
	var canvas := Gen3Canvas.new()
	if _options.get("backdrop") is Image:
		canvas.draw(_options["backdrop"], Vector2i.ZERO)
	if _window != null:
		canvas.draw(_window, Vector2i.ZERO)
	_box.draw(canvas)
	if _menu != null:
		_menu.draw(canvas)
	return canvas.image
