class_name Gen3ContestResults
extends Gen3ContestPage # `CB2_StartShowContestResults`: both rounds counted up, the places, and the winner's banner.

const STAT_ENTERED: int = 36
const STAT_WON: int = 37
const MUSIC: int = 446
const ANNOUNCED: int = 120

var board: Gen3ContestBoard
var _counted: int = 0
var _open: int = 0


func _init(game_data: GameData, event_data: Gen3EventData, screen_options: Dictionary = {}) -> void:
	super(game_data, event_data, screen_options)
	board = Gen3ContestBoard.new(data, contest, font, events.random)
	sounds.append({"kind": "music", "id": MUSIC})
	_record()
	_then([_announce, _text_is.bind(Gen3ContestBoard.Slide.AWAY), _wait.bind(21), _say.bind("preliminary"), _text_is.bind(Gen3ContestBoard.Slide.THERE), _count_round.bind(false),
		_text_is.bind(Gen3ContestBoard.Slide.AWAY), _wait.bind(21), _say.bind("second_round"), _text_is.bind(Gen3ContestBoard.Slide.THERE), _count_round.bind(true), _text_is.bind(Gen3ContestBoard.Slide.AWAY),
		_wait.bind(31), board.show_places, _all_placed, _wait.bind(31), board.light_winner, _wait.bind(21), _name_winner, board.present, _open_banner, _picture_is.bind(Gen3ContestBoard.Slide.THERE),
		_wait.bind(121), board.dismiss_picture, _picture_is.bind(Gen3ContestBoard.Slide.AWAY), _close_banner, board.tidy, _await_key, _depart, _nothing])
	fade_in(_run)


func animate() -> void:
	board.frame()


func picture() -> Image:
	var canvas := Gen3Canvas.new()
	canvas.draw(board.stage.picture(), Vector2i.ZERO)
	canvas.fade(fade)
	return canvas.image


func take_sounds() -> Array[Dictionary]:
	var out: Array[Dictionary] = super()
	if board != null:
		out.append_array(board.sounds)
		board.sounds = []
	return out


func finish(answer: Dictionary = {}) -> void:
	super(answer)
	board.close()


func _record() -> void:
	events.increment_stat(STAT_ENTERED)
	if contest.winner() == Gen3Contest.PLAYER:
		events.increment_stat(STAT_WON)
	var winners := Gen3ContestWinners.new(data, events)
	winners.hang(contest)
	contest.portrait = winners.sketch(contest)
	Gen3FanClub.new(events).gain(Gen3FanClub.CONTEST)


func _say(name: String, values: Dictionary = {}, stays: int = -1) -> void:
	board.say(words(name, values), stays)


func _announce() -> void:
	_say("announcing", {}, ANNOUNCED)
	board.start_flashing()


func _text_is(state: Gen3ContestBoard.Slide) -> bool:
	return board.slide == state


func _picture_is(state: Gen3ContestBoard.Slide) -> bool:
	return board.picture_state == state


func _count_round(second: bool) -> bool: # `Task_ShowPreliminaryResults` and `Task_ShowRound2Results`: a point of everyone's at a time.
	if board.flashing or board.growing > 0:
		return false
	if _counted < board.most(second):
		board.count(second, _counted)
		_counted += 1
		return false
	_counted = 0
	board.dismiss()
	return true


func _all_placed() -> bool:
	return board.placed == Gen3Contest.SEATS


func _name_winner() -> void:
	var best: Gen3Contestant = contest.seats[contest.winner()]
	_say("won", {1: best.trainer, 2: best.nickname})


func _open_banner() -> bool:
	_open = mini(_open + 2, Gen3ContestBoard.BANNER)
	board.open_banner(_open)
	return _open == Gen3ContestBoard.BANNER


func _close_banner() -> bool:
	_open = maxi(_open - 2, 0)
	board.open_banner(_open)
	return _open == 0


func _await_key() -> bool:
	return PokeButton.A in pressed


func _depart() -> void:
	for seat: Gen3Contestant in contest.seats:
		events.set_seen(seat.species)
	var own: Gen3Contestant = contest.seats[Gen3Contest.PLAYER]
	Gen3Television.new(data, events).note_contest({"place": own.place, "category": contest.category, "rank": contest.rank, "species": own.species, "nickname": own.nickname})
	leave({})
