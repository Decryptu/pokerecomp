class_name Gen4Boot
extends Gen4Page

## A cartridge switched on with an empty slot: its title, for as long as nobody presses anything,
## then the professor, who fills in the state. The main menu between the two is the launcher's.

var _state: Gen4State


func _init(game_data: GameData, game_state: Gen4State) -> void:
	super(game_data)
	_state = game_state
	for surface: Gen4Surface in [top, bottom]:
		surface.brightness = DARK
	_title()


func _title() -> void:
	open(Gen4TitlePage.of(data), _after_title)


func _after_title(answer: Dictionary) -> void:
	if answer.get("action") == &"start":
		open(Gen4IntroPage.of(data, _state), _after_intro)
	else:
		_title()


func _after_intro(answer: Dictionary) -> void:
	if Gen4Layout.family(data.id) == &"heartgold":
		Gen4Mail.welcome(data, _state)
	finish(answer)
