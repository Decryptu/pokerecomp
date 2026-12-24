class_name Gen3RouletteOffer
extends Gen3CornerGame # What a roulette table says over the lit field: its wager, and whether to play (`PlayRoulette`).

const WINDOWS: Dictionary = {&"ruby": Rect2i(1, 15, 28, 4), &"emerald": Rect2i(2, 15, 27, 4)}
const YES_NO := Vector2i(21, 9)
const REFUSAL: int = 61 # Ruby's refusal closes by itself.

var _assets: Gen3Assets
var _choice: int
var _wager: int
var _backdrop: Image
var _text: String = ""
var _menu: Gen3SceneMenu


func _init(game_data: GameData, event_data: Gen3EventData, options: Dictionary = {}) -> void: # Option: `backdrop`, the field's [Image].
	super(game_data, event_data, options)
	_assets = data.gen3_assets(&"roulette")
	_choice = events.var_get(Gen3ScriptHost.VAR_0X8004)
	_wager = Gen3RouletteBoard.wager_of(_assets, _choice)
	_backdrop = options.get("backdrop")
	_to(&"_greet")


func _step() -> void:
	call(_step_now)


func _greet() -> void: # `Task_PrintRouletteEntryMsg`.
	if events.bag.coins < _wager:
		_text = "too_poor"
		_to(&"_refuse")
	elif _choice & Gen3RouletteBoard.SPECIAL_RATE != 0 and _choice & 1 != 0:
		_text = "special_rate"
		_to(&"_announce")
	else:
		_text = "offer"
		_to(&"_ask")


func _announce() -> void:
	if hit(PokeButton.A) or hit(PokeButton.B):
		if engine == &"ruby":
			sound("select")
		_text = "offer"
		_to(&"_ask")


func _ask() -> void:
	_menu = Gen3SceneMenu.yes_no(self, YES_NO, {"frame": _frame_index})
	_to(&"_answer")


func _answer() -> void:
	var choice: int = _menu.step()
	if choice == Gen3SceneMenu.CANCEL:
		sound("select")
	if choice != Gen3SceneMenu.NOTHING:
		finish({"plays": choice == 0})


func _refuse() -> void:
	_wait += 1
	if hit(PokeButton.A) or hit(PokeButton.B) or (engine == &"ruby" and _wait >= REFUSAL):
		events.var_set(Gen3ScriptHost.VAR_0X8004, 1)
		finish({"plays": false})


func picture() -> Image:
	var canvas := Gen3Canvas.new()
	if _backdrop != null:
		canvas.draw(_backdrop, Vector2i.ZERO)
	if not _text.is_empty():
		notice(canvas, filled(_assets.bytes(_text), {STR_VAR_1: str(_wager)}), WINDOWS[engine])
	if _menu != null:
		_menu.draw(canvas)
	return canvas.image
