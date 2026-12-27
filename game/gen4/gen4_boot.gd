class_name Gen4Boot
extends Gen4Page

## A cartridge switched on with an empty slot: its movie and its title in turn, for as long as nobody presses anything,
## then the professor, who fills in the state. The main menu between the two is the launcher's.

var _state: Gen4State


func _init(game_data: GameData, game_state: Gen4State) -> void:
	super(game_data)
	_state = game_state
	_movie()


func _movie() -> void:
	var movie: Gen4MoviePage = Gen4MoviePage.of(data)
	if movie == null:
		_title(true)
	else:
		_blank(movie.top.brightness)
		open(movie, func(answer: Dictionary) -> void: _title(answer["skipped"]))


func _title(at_once: bool) -> void:
	var title: Gen4TitlePage = Gen4TitlePage.of(data)
	_blank(title.top.brightness)
	if not at_once:
		title.enter()
	open(title, _after_title)


func _blank(brightness: int) -> void: ## It shows for a step between two of its pages.
	for surface: Gen4Surface in [top, bottom]:
		surface.brightness = brightness


func _after_title(answer: Dictionary) -> void:
	match answer.get("action"):
		&"start":
			_introduce()
		&"mic_test":
			_blank(DARK)
			open(Gen4MicTestPage.new(data), func(_answer: Dictionary) -> void: _title(true))
		_:
			_movie()


func _introduce() -> void:
	open(Gen4IntroPage.of(data, _state), _after_intro)


func _after_intro(answer: Dictionary) -> void:
	if Gen4Layout.family(data.id) == &"heartgold":
		Gen4Mail.welcome(data, _state)
	finish(answer)
