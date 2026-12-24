extends GutTest

const GAMES: Array[StringName] = [RomRegistry.RUBY, RomRegistry.FIRERED, RomRegistry.EMERALD]
const OPEN: int = 2 # The scene's value once its members come and go.

var events: Gen3EventData
var club: Gen3FanClub


func _found(game: StringName) -> void:
	events = Gen3EventData.new(game)
	club = Gen3FanClub.new(events)
	club.found()


func _open_club(game: StringName) -> void:
	_found(game)
	events.var_set(Gen3FanClub.VARS[Gen3FieldInput.ENGINES[game]][2], OPEN)


func test_three_follow_a_champion_and_the_club_is_founded_once() -> void:
	for game: StringName in GAMES:
		_found(game)
		assert_eq(club.count(), 3, game)
		for member: int in Gen3FanClub.FIRST[Gen3FieldInput.ENGINES[game]]:
			assert_true(club.likes(member), game)
		club.leave()
		club.found()
		assert_eq(club.count(), 3, game)


func test_nothing_is_counted_before_the_first_visit() -> void:
	_found(RomRegistry.EMERALD)
	assert_eq([club.gain(Gen3FanClub.CONTEST), club.gain(Gen3FanClub.CONTEST)], [0, 0])


func test_twenty_points_win_a_fan_only_while_there_are_few() -> void:
	for game: StringName in GAMES:
		_open_club(game)
		for contest: int in 12:
			club.gain(Gen3FanClub.CONTEST)
		assert_eq([club.count(), club.gain(Gen3FanClub.CONTEST)], [3, 20], "Three are enough, and the points stay full.")
		var word: int = Gen3FanClub.VARS[Gen3FieldInput.ENGINES[game]][0]
		events.var_set(word, Gen3FanClub.FOUNDED)
		var points: Array = range(10).map(func(_contest: int) -> int: return club.gain(Gen3FanClub.CONTEST))
		assert_eq([points, club.count()], [[2, 4, 6, 8, 10, 12, 14, 16, 18, 0], 1], game)


func test_twelve_hours_away_lose_a_fan_but_never_the_last_few() -> void:
	for game: StringName in GAMES:
		_open_club(game)
		for member: int in club._members():
			events.var_set(Gen3FanClub.VARS[club._engine][0], club._word() | club._bit(member))
		assert_eq(club.count(), 8, game)
		events.play_time["hours"] = 11
		club.leave()
		assert_eq(club.count(), 8, game)
		events.play_time["hours"] = 25
		club.leave()
		assert_eq(club.count(), 6, "Two for a day.")
		events.play_time["hours"] = 200
		club.leave()
		assert_eq(club.count(), Gen3FanClub.FEW - 1, game)
