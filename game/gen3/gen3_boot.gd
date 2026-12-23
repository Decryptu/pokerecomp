class_name Gen3Boot
extends Gen3Screen # A cartridge switched on with an empty slot: the opening, the title, the main menu, then the professor. [member result] is the new trainer's `names` and `options`.

var options: Dictionary = {}
var _data: GameData
var _shown: Gen3Screen
var _then: Callable


func _init(data: GameData) -> void:
	_data = data
	options = Gen3EventData.new(data.id).options
	_opening()


func frame(held: Array[int], pressed: Array[int]) -> void:
	if finished:
		return
	var running: Gen3Screen = _shown
	running.frame(held, pressed)
	sounds.append_array(running.take_sounds())
	if running.finished:
		_then.call(running.result)


func picture() -> Image:
	return _shown.picture()


func _show(shown: Gen3Screen, then: Callable) -> void:
	_shown = shown
	_then = then


func _opening() -> void:
	_show(Gen3IntroScreen.new(_data), _title)


func _title(_answer: Dictionary) -> void:
	_show(Gen3TitleScreen.new(_data), _after_title)


func _after_title(answer: Dictionary) -> void:
	if answer.get("action", "") == "start":
		_menu(false)
	else:
		_opening()


func _menu(from_options: bool) -> void:
	_show(Gen3MainMenuScreen.new(_data, {"frame": options["frame"], "from_options": from_options}), _after_menu)


func _after_speech(names: Dictionary) -> void:
	finish({"names": names, "options": options})


func _after_menu(answer: Dictionary) -> void:
	match String(answer.get("action", "")):
		"new_game": _show(Gen3NewGameScreen.new(_data, options), _after_speech)
		"option", "options": _show(Gen3OptionScreen.new(_data, options), _after_options)
		_: _title({})


func _after_options(answer: Dictionary) -> void:
	for key: String in answer:
		if options.has(key):
			options[key] = answer[key]
	_menu(true)
