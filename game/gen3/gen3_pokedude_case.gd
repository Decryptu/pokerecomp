class_name Gen3PokedudeCase
extends Gen3BagScreen # `tm_case.c`'s `Task_Pokedude_Run`: the Poké Dude walks up and down his TM CASE, the rest of it darkened behind what he talks about.

const WAIT: int = 102
const WALK: Array[int] = [PokeButton.DOWN, PokeButton.DOWN, PokeButton.DOWN, PokeButton.UP, PokeButton.UP, PokeButton.UP]
const DIM: int = 6 # Sixteenths of black.
const DIM_FRAMES: int = 24 # Two of them a level, with four more before each.
const LIGHT_FRAMES: int = 8
const FADE_END: int = 4 # What a fade takes to be over once it has arrived.
const REMARKS: Array[String] = ["pokedude_types", "pokedude_words"] # After his first walk, then his second.

var _said_to: int = 0 # How many of them he has made.
var _timer: int = 0
var _step: int = 0


func _init(game_data: GameData, event_data: Gen3EventData, screen_options: Dictionary = {}) -> void:
	super(game_data, event_data, screen_options)
	_speech = Gen3Font.MALE


func browse() -> void:
	_timer += 1
	if _said_to == 0 and _step == 0 and _timer <= DIM_FRAMES + FADE_END:
		view.shaded = true
		view.dim = mini(_timer / (DIM_FRAMES / 4) * 2, DIM)
		view.words_dim = view.dim
		return
	if _said_to == 1:
		view.words_dim = maxi(DIM - _timer / (LIGHT_FRAMES / 4) * 2, 0)
	var walked: int = _timer - (DIM_FRAMES + FADE_END if _said_to == 0 else LIGHT_FRAMES + FADE_END)
	if walked <= 0 or walked % WAIT != 0:
		return
	if _step < WALK.size():
		repeated.assign([WALK[_step]])
		_step_list()
		_step += 1
	else:
		_remark()


func _remark() -> void:
	view.shaded = true
	say(words(REMARKS[_said_to]), task.bind(_answered), AREAS[engine]["message"])


func _answered() -> void:
	if PokeButton.A not in pressed:
		return
	_said_to += 1
	if _said_to == REMARKS.size():
		leave({"action": "cancel"})
		return
	close(&"message")
	view.shaded = false
	_timer = 0
	_step = 0
	task(browse)
