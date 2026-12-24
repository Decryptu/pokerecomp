class_name Gen3ContestScreen
extends Gen3ContestPage # `CB2_StartContest`: five rounds of appeals before the judge.

const FANFARE_TOO_BAD: int = 391
const SE_ENCORE: int = 223
const SE_ICON_CLEARED: int = 100
const QUIET: int = Gen3Contestant.SILENT

var scene: Gen3ContestScene
var summary: Gen3SummaryFacts
var choice: int = 0 # `playerMoveChoice`.
var who: Gen3Contestant # Whoever is appealing.
var _turn: int = 0
var _later: bool = false # The second half of a move of two turns.
var _printer_running: Gen3Printer
var _goes_on: bool = true


func _init(game_data: GameData, event_data: Gen3EventData, screen_options: Dictionary = {}) -> void:
	super(game_data, event_data, screen_options)
	contest.begin()
	summary = Gen3SummaryFacts.new(data, events)
	scene = Gen3ContestScene.new(data, contest)
	scene.hang_curtain()
	scene.drop_curtain(false)
	_printer_running = Gen3Printer.new(font, scene.talk.get_size(), scene.ink, [1, Gen3ContestScene.TEXT_SHADOW, 0], {"top": Vector2i(0, 0 if engine == &"ruby" else 1)})
	_printer_running.image = scene.talk
	_then([_wait.bind(61), _raise_first, scene.rise, scene.strike_curtain, _open_round])
	fade_in(_run)


func animate() -> void:
	scene.frame()


func picture() -> Image:
	var canvas := Gen3Canvas.new()
	canvas.draw(scene.picture(), Vector2i.ZERO)
	canvas.fade(fade)
	return canvas.image


func take_sounds() -> Array[Dictionary]:
	var out: Array[Dictionary] = super()
	if scene != null:
		out.append_array(scene.sounds)
		scene.sounds = []
	return out


func finish(answer: Dictionary = {}) -> void:
	super(answer)
	scene.close()


func _settled(what: StringName) -> bool:
	return not scene.is_busy(what)


func _print(name: String, about: Gen3Contestant = null, more: Dictionary = {}) -> void: # `Contest_StartTextPrinter`.
	var values: Dictionary = {"NAME_END": contest.appeal_number + 1, 1: contest.appeal_number + 1}
	if about != null:
		values = {1: about.nickname, 2: String(data.move(about.move).get("name", ""))}
	_say(words(name, values.merged(more, true)), Gen3Printer.SPEEDS[engine][setting("text_speed")])


func _say(message: String, speed: int = 0) -> void:
	scene.clear_talk()
	_printer_running.start(message, speed)


func _printed() -> bool: # `Contest_RunTextPrinters`.
	if _printer_running.frame(PokeButton.A in held or PokeButton.B in held, PokeButton.A in pressed or PokeButton.B in pressed):
		sound("select")
	return _printer_running.done()


func _raise_first() -> void:
	scene.sound(Gen3ContestScene.SE_CURTAIN_RISE)


func _open_round() -> void: # The interface comes before the curtain again, and the applause meter with it.
	scene.show_boxes(true)
	scene.slide_meter(true)
	_then([_settled.bind(&"meter"), _ask_move, _printed, _await_menu])


func _player() -> Gen3Contestant:
	return contest.seats[Gen3Contest.PLAYER]


func _ask_move() -> void: # `Task_DisplayAppealNumberText`.
	_print("barred" if _player().out() else "which_move")


func _await_menu() -> bool: # `Task_TryShowMoveSelectScreen`.
	if not PokeButton.A in pressed and pressed != [PokeButton.B]:
		return false
	sound("select")
	if _player().out():
		_choose()
		return true
	scene.show_page(true)
	scene.draw_moves(summary, choice)
	_then([_pick_move])
	return true


func _pick_move() -> bool: # `Task_HandleMoveSelectInput`.
	if PokeButton.A in pressed:
		sound("select")
		_choose()
		return true
	if repeated == [PokeButton.B]:
		sound("select")
		scene.show_page(false)
		_say(words("which_move", {"NAME_END": contest.appeal_number + 1, 1: contest.appeal_number + 1}))
		_then([_await_menu])
		return true
	var known: int = _player().moves.filter(func(move: int) -> bool: return move != 0).size()
	var step: int = int(repeated == [PokeButton.DOWN]) - int(repeated == [PokeButton.UP])
	if step != 0:
		choice = posmod(choice + step, known)
		scene.draw_moves(summary, choice)
		if known > 1:
			sound("select")
	return false


func _choose() -> void: # `GetAllChosenMoves` and `Task_HideMoveSelectScreen`.
	contest.choose(choice)
	scene.clear_talk()
	scene.show_page(false)
	_then([_wait.bind(6), _clear_stage, _settled.bind(&"meter"), _settled.bind(&"spin"), _wait.bind(20), _start_turns])


func _clear_stage() -> void:
	scene.slide_meter(false)
	scene.spin_sliders(Gen3ContestScene.VANISH)


func _start_turns() -> void:
	_turn = 0
	_then([_take_turn])


func _take_turn() -> void: # `Task_DoAppeals`.
	who = contest.at(_turn)
	contest.appeal(who)
	if who.out():
		_print("watching", who)
		_then([_printed, _wait.bind(30), _end_turn])
		return
	scene.clear_talk()
	scene.bring_in(who)
	scene.blink(who)
	_then([_settled.bind(&"star"), _settled.bind(&"box"), _announce])


func _announce() -> void:
	if who.nervous:
		scene.watch(who)
		_print("nervous", who)
		_then([_printed, _leave_stage])
		return
	_print("appealed", who)
	_later = false
	_then([_printed, _perform])


func _perform() -> void:
	scene.perform(who, int(_later))
	var again: bool = who.move in Gen3ContestScene.TWO_TURNS and not _later
	_later = again
	var after: Array[Callable] = [_performed]
	after.append_array([_wait.bind(31), _perform] if again else [_react])
	_then(after)


func _performed() -> bool:
	return not scene.vm.active


func _react() -> void:
	if not who.watched:
		scene.watch(who)
	scene.unnerved()
	_then([_tell_effect])


func _tell_effect() -> void: # What the move did to whoever made it, then to the rest once they have nothing of their own to say.
	var said: int = who.says
	if said != QUIET:
		who.says = QUIET
	elif who.adds != QUIET and not contest.seats.any(func(seat: Gen3Contestant) -> bool: return seat != who and seat.says != QUIET):
		said = who.adds
		who.adds = QUIET
	if said == QUIET:
		_then([_judge_order])
	else:
		_print_effect(who, said)
		_then([_printed, _tell_effect])


func _print_effect(seat: Gen3Contestant, said: int) -> void: # `PrintAppealMoveResultText`.
	_print("appeal_%d" % said, seat, {3: words("condition_%d" % contest.category_of(who.move))})


func _judge_order() -> void:
	if who.turn_judged != 0:
		scene.judge([Gen3ContestScene.Mark.FIRST, Gen3ContestScene.Mark.FOURTH, Gen3ContestScene.Mark.ANY][who.turn_judged - 1])
	_then([_settled.bind(&"bubble"), scene.next_turns.bind(true), _fill_own, _settled.bind(&"hearts"), _judge_condition])


func _fill_own() -> void:
	scene.fill_hearts(who, 0, who.appeal)


func _judge_condition() -> void:
	if who.mood == Gen3Contestant.Mood.GAINED:
		scene.judge(Gen3ContestScene.Mark.STAR)
	_then([_settled.bind(&"bubble"), _show_condition.bind(who), _show_status, _tell_others])


func _show_condition(seat: Gen3Contestant) -> void:
	if scene.stars(seat):
		_then([_wait.bind(21)])


func _show_status() -> void:
	if scene.status(who):
		scene.sound(Gen3ContestScene.SE_ICON)


func _tell_others() -> void: # `APPEALSTATE_UPDATE_OPPONENT`.
	for turn: int in Gen3Contest.SEATS:
		var seat: Gen3Contestant = contest.at(turn)
		if seat != who and seat.says != QUIET:
			_print_effect(seat, seat.says)
			seat.says = QUIET
			_then([_printed, _jam.bind(seat), _settled.bind(&"hearts"), _show_condition.bind(seat), _show_other.bind(seat), _tell_others])
			return
	scene.statuses()
	_then([_wait.bind(11), _tell_rest, _printed, _judge_combo])


func _jam(seat: Gen3Contestant) -> void:
	scene.fill_hearts(seat, seat.appeal + seat.jam, -seat.jam)


func _show_other(seat: Gen3Contestant) -> void:
	scene.sound(Gen3ContestScene.SE_ICON if scene.status(seat) else SE_ICON_CLEARED)
	if seat.unwatched:
		seat.watched = false
		scene.watch(seat)
		seat.unwatched = false


func _tell_rest() -> void:
	if who.skipped != 0 or who.skipping:
		_print("out_next", who)


func _judge_combo() -> void:
	if not who.combo_move:
		_then([_judge_repeat])
		return
	_print("combo" if who.combo_done else "expects", who)
	scene.judge(Gen3ContestScene.Mark.TWO_SHOUTS if who.combo_done else Gen3ContestScene.Mark.SHOUT)
	_then([_settled.bind(&"bubble"), scene.watch.bind(who), _printed, _wait.bind(51), _reward_combo, _settled.bind(&"hearts"), _judge_repeat])


func _reward_combo() -> void:
	if not who.watched:
		_give(who.combo_bonus)


func _give(points: int) -> void:
	scene.fill_hearts(who, who.appeal, points)
	who.appeal += points


func _judge_repeat() -> void:
	if not who.repeated:
		_then([_stir_crowd])
		return
	_print("repeated", who)
	scene.judge(Gen3ContestScene.Mark.SWIRL)
	_then([_settled.bind(&"bubble"), _printed, _give.bind(-who.repeat_jam), _settled.bind(&"hearts"), scene.clear_talk, _stir_crowd])


func _stir_crowd() -> void: # `APPEALSTATE_UPDATE_CROWD`.
	if contest.ignored(who):
		_print("crowd_watches", who, {3: contest.seats[contest.freezer].nickname})
		_then([_printed, _print.bind("move_ignored", who), _printed, scene.clear_talk, _leave_stage])
		return
	var change: int = contest.applaud(who)
	scene.clear_talk()
	if change == 0:
		_then([_leave_stage])
		return
	var about: Dictionary = {3: String(data.move(who.move)["name"]) if who.excites else words("condition_%d" % contest.category_of(who.move))}
	if change < 0:
		_print("went_badly", who, about)
		_then([_sour, _printed, scene.show_applause, _settled.bind(&"applause"), _wait.bind(30), scene.light.bind(false, true), _clear_words, _leave_stage])
	else:
		_print("went_great" if contest.applause < Gen3Contest.FULL_CROWD else "crowd_going", who, about)
		_then([_printed, scene.light.bind(true), _cheer, _settled.bind(&"applause"), _wait.bind(30), _give.bind(contest.crowd_bonus), _settled.bind(&"hearts"), _settled.bind(&"audience"),
			scene.light.bind(true, true), _clear_words, _leave_stage])


func _clear_words() -> void:
	scene.clear_talk()


func _sour() -> void:
	scene.light(false)
	sounds.append({"kind": "fanfare", "id": FANFARE_TOO_BAD})


func _cheer() -> void:
	scene.cheer()
	scene.sound(SE_ENCORE)
	scene.show_applause()


func _leave_stage() -> void:
	scene.slide_meter(false)
	_then([_settled.bind(&"meter"), _empty_meter, scene.send_out, _settled.bind(&"star"), _wait.bind(30), _end_turn])


func _empty_meter() -> void:
	if contest.settle_crowd():
		scene.update_meter()


func _end_turn() -> void:
	_turn += 1
	if _turn < Gen3Contest.SEATS:
		_then([_take_turn])
		return
	contest.end_round()
	_then([scene.next_turns.bind(false), _wait.bind(21), scene.spin_sliders.bind(Gen3ContestScene.APPEAR), _settled.bind(&"spin"), _wait.bind(21), scene.move_sliders, _settled.bind(&"sliders"),
		_wait.bind(6), _tell_round, _printed, _wait.bind(30), scene.hang_curtain, scene.drop_curtain, scene.fall, scene.new_round, _rest, _wait.bind(44), _wait.bind(11), _raise_first, scene.rise,
		scene.strike_curtain, _next_round])


func _tell_round() -> void:
	_print("round_%d" % _player().attention, _player())


func _rest() -> void:
	_goes_on = contest.next_round()
	scene.statuses()
	scene.flush()
	scene.copy_top_boxes()


func _next_round() -> void: # `Task_TryStartNextRoundOfAppeals`.
	if _goes_on:
		_open_round()
		return
	contest.finish()
	Gen3Television.new(data, events).note_contest({"move": _player().last_move})
	scene.show_boxes(true)
	_print("time_up")
	_then([_printed, scene.hang_curtain, scene.drop_curtain, scene.fall, _wait.bind(51), leave.bind({}), _nothing])
