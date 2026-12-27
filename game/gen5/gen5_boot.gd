class_name Gen5Boot
extends Gen4Boot
## [Gen4Boot] for Unova: notices and films, the title, the films again when nobody presses anything, then the professor,
## the season and a flight over the town (`EventGameOpening_Callback`).

const FLIGHT: int = 5 ## A scene of [Gen5DemoPage].

var _clock: Gen5FieldClock


func _init(game_data: GameData, game_state: Gen4State) -> void:
	super(game_data, game_state)
	_clock = Gen5FieldClock.new(Gen5Tables.of(files, &"season_hours"))


func _movie() -> void:
	_blank(DARK)
	open(Gen5MoviePage.new(data), func(_answer: Dictionary) -> void: _title(true))


func _title(_at_once: bool) -> void:
	_blank(DARK)
	open(Gen5TitlePage.new(data), _after_title)


func _introduce() -> void:
	_blank(DARK)
	open(Gen5IntroPage.new(data, _state as Gen5State), _show_season)


func _show_season(_answer: Dictionary) -> void:
	_blank(DARK)
	open(Gen5SeasonPage.new(data, _clock.season), _fly)


func _fly(_answer: Dictionary) -> void:
	_blank(DARK)
	open(Gen5DemoPage.new(data, _state as Gen5State, FLIGHT, 0, _clock), finish)
