class_name Gen4ContestDancePage
extends Gen4ContestPage
## The dance round of a Super Contest (`ov17_0223DAD0`, `ov17_0224CFB8`): four turns, each contestant leading one, played by the
## clock of the song.

const Way := Gen4ContestDance.Way
const Rating := Gen4ContestDance.Rating
const Flourish := Gen4ContestDance.Flourish
const TEXTS: Dictionary[StringName, int] = {&"diamond": 193, &"platinum": 206}
const TEXT := Rect2i(2, 19, 27, 4)
const TURN_TEXT := Rect2i(2, 11, 27, 2)
const SHAPES_IN := Vector2i(17, 37)
const SHAPES_OUT := Vector2i(30, 30)
const EXCELLENT: int = 5 ## Texts.
const READY: int = 8
const LEAD: int = 9
const FOLLOW: int = 10
const BEST_LOOKING: int = 18
const PRACTICE: int = 20
const USUAL_MOVES: Array[int] = [3, 3, 4, 4] ## By rank, how many steps are told of before a turn comes; Platinum's own great rank has one more.
const FADE: int = 30 ## Of the song before it starts.
const LATE_BY: int = 18 ## Steps the clock may be off the song. Sound is worked out in bursts here, so that what counts is how far it is off over all of them.
const MOST_OFF: int = 6 ## Steps it may never be off.
const MOVING_SHARE: int = 40 ## Of 100 of an interlude.
const SHARES: Array[int] = [0, 4, 8, 12] ## How dark each is at the end, by how many did better.
const FAILED: int = 5 ## The tint for a step that failed.
const STEP_USEC: float = 1.0 / 30.0

var dance: Gen4ContestDance
var stage: Gen4ContestDanceStage
var panel: Gen4ContestDancePanel
var _texts: PackedStringArray
var _turn_box: Gen4Window
var _clock: int = 0
var _runs: bool = false
var _off := Vector2i.ZERO ## How far it was off the song in all, and for how many steps.
var _delay: int = 0 ## Steps from the song as it is worked out to what is heard.
var _start: int = 0 ## Of this measure.
var _dancers: Array[Gen4ContestDancer] = []
var _pressed: int = 0 ## In this measure.
var _due: Array[Gen4ContestDance.Step] = []


func _init(of: Gen4SuperContest) -> void:
	super(of)
	dance = Gen4ContestDance.of(files, of.rank, of.kind)
	_texts = data.gen4_text(TEXTS[of.family])
	stage = Gen4ContestDanceStage.new(self, dance, {"excellent": _texts[EXCELLENT], "good": _texts[EXCELLENT + 1], "miss": _texts[EXCELLENT + 2]})
	panel = Gen4ContestDancePanel.new(self, dance.beat, _texts, stage.figures[Gen4SuperContest.PLAYER].jumps)
	box = top.window(Gen4ContestDanceStage.WORDS, TEXT, Gen4ContestDanceStage.TEXT_COLOURS.y)
	_turn_box = top.window(Gen4ContestDanceStage.WORDS, TURN_TEXT, Gen4ContestDanceStage.TEXT_COLOURS.y)
	top.set_priority(Gen4ContestDanceStage.WORDS, 0)
	for window: Gen4Window in [box, _turn_box]:
		window.fill(Gen4Font.PAPER)
		window.frame(data, Gen4Window.Frame.MESSAGE, int(state.options.get("frame", 0)))
		window.visible = false
	begin(true, SHAPES_IN)
	sound(&"SEQ_SE_DP_CON_007")
	_run()


func _animate() -> void:
	contest.random.next()
	_step_clock()
	panel.step()


func step(buttons: Gen4Pad) -> void:
	super(buttons)
	for move: Gen4ContestDance.Step in _due:
		_record(move)
	_due.clear()
	for figure: Gen4ContestDanceFigure in stage.figures:
		figure.step_sway(_clock, dance.beat)
		figure.step_dance(dance.beat)
		if not figure.busy:
			figure.show()
	stage.step()


# --- The song --------------------------------------------------------------------------------------------------

func _step_clock() -> void: ## `ov17_0223E09C`: it goes by itself, and follows the song when it has been off it too long.
	if not _runs:
		return
	_clock += 1
	var ticks: int = int(speaker.call(&"song_ticks")) if speaker != null else 0
	if ticks == 0:
		return
	var off: int = dance.clock_of(ticks) - _delay - _clock
	_off += Vector2i(off, 1)
	if absi(off) > MOST_OFF:
		_off = Vector2i(off, 1)
	elif _off.y < LATE_BY:
		return
	_clock += roundi(_off.x / float(_off.y))
	_off = Vector2i.ZERO


func _play_song() -> void: ## `ov17_0224E7C8`
	sounds.append({"kind": "silence"})
	music(dance.song)
	_runs = true
	_clock = 0
	_off = Vector2i.ZERO
	_delay = roundi(float(speaker.call(&"delay")) / STEP_USEC) if speaker != null else 0


# --- What happens ----------------------------------------------------------------------------------------------

func _run() -> void: ## `Unk_ov17_02253050`
	await until(func() -> bool: return not fading())
	await _tell(_texts[PRACTICE if contest.practice() else READY], {0: contest.nickname(Gen4SuperContest.PLAYER)} if contest.practice() else {})
	await _get_ready()
	_play_song()
	while not dance.over():
		_begin_turn()
		await _dance_turn()
		await _come_to_rest()
		if dance.turn < dance.places.size() - 1:
			await _change_places()
		dance.pass_lead()
	await _finish_song()
	contest.dance = dance.scores.duplicate()
	if not contest.single():
		var first: int = contest.order()[0]
		await _tell(_texts[BEST_LOOKING], {0: contest.entrants[first]["trainer"], 1: contest.nickname(first)})
	end({}, SHAPES_OUT)


func _tell(text: String, words: Dictionary) -> void: ## `ov17_0224E6C8`
	box.visible = true
	await say(Gen4Text.filled(text, words))
	await wait(2)
	box.visible = false


func _tell_turn(leads: bool, moves: int) -> void: ## `ov17_0224C5A0`
	_turn_box.visible = true
	_turn_box.fill(Gen4Font.PAPER)
	_turn_box.write(Gen4Font.of(data, Gen4Font.MESSAGE), Gen4Text.filled(_texts[LEAD if leads else FOLLOW], {0: str(moves)}))


func _get_ready() -> void: ## `ov17_0224D41C`
	sounds.append({"kind": "fade_out_music", "frames": FADE})
	await wait()
	await until(func() -> bool: return not playing(&"music"))
	stage.rise_curtain()
	sound(&"SEQ_SE_DP_CON_019")
	await wait(FADE + 1)
	var player: Gen4ContestDanceFigure = stage.figures[Gen4SuperContest.PLAYER]
	player.greet(self)
	await until(func() -> bool: return not player.busy)


func _begin_turn() -> void: ## `ov17_0224E4A8`, `ov17_0224D558`
	for figure: Gen4ContestDanceFigure in stage.figures:
		figure.sway()
	panel.show_steps()
	_dancers.clear()
	for who: int in range(1, Gen4SuperContest.ENTRANTS):
		_dancers.append(Gen4ContestDancer.new(dance, who, contest.rank, contest.entrants[who]["skill"], contest.random.next()))


func _dance_turn() -> void: ## `ov17_0224D710`
	var leads: bool = dance.leader() == Gen4SuperContest.PLAYER
	_open_measure()
	stage.begin_turn()
	stage.tint(0)
	_tell_turn(leads, dance.moves)
	await until(func() -> bool: return _clock >= dance.starts_at())
	_turn_box.visible = false
	_start = dance.starts_at()
	for number: int in dance.measures:
		if number > 0:
			_open_measure()
			stage.clear_marks()
			stage.tint(0)
			await wait()
		await _dance_measure(leads)
	stage.light_all()
	while not panel.idle:
		await wait()
		panel.press(true, false)
	stage.end_turn()
	stage.tint(0)


func _open_measure() -> void:
	_pressed = 0
	dance.open_measure()
	for dancer: Gen4ContestDancer in _dancers:
		dancer.open_measure()


func _dance_measure(leads: bool) -> void:
	var half: int = dance.measure >> 1
	var answered: bool = false ## The other half has begun.
	stage.light(dance.leader(), true)
	if leads:
		stage.flash_row(true)
	while true:
		await wait()
		var time: int = _clock - _start
		stage.show_time(time)
		if time >= dance.measure:
			_start = _clock
			return
		var others: bool = time >= half
		if others and not leads and not answered and _takes_steps(time, dance.measure):
			stage.flash_row(false)
		_take_press(time, leads)
		for dancer: Gen4ContestDancer in _dancers:
			var move: Gen4ContestDance.Step = dancer.act(time)
			if move != null:
				_due.append(move)
		if others:
			if not answered:
				answered = true
				stage.light(dance.leader(), false)
			_echo(time)


func _takes_steps(time: int, until_time: int) -> bool:
	return _pressed < dance.moves and time < until_time - dance.beat / 4 / Gen4ContestDance.FINE


func _take_press(time: int, leads: bool) -> void:
	var half: int = dance.measure >> 1
	var mine: bool = (time < half) == leads and _takes_steps(time, half if leads else dance.measure)
	var way: Way = panel.press(not mine, not mine)
	if way != Way.NONE:
		_due.append(dance.judge(Gen4SuperContest.PLAYER, way, time, dance.places.find(Gen4SuperContest.PLAYER), _pressed))
		_pressed += 1


func _echo(time: int) -> void: ## `ov17_0224C8E8`: the lights of a led step come back where it is to be repeated.
	for move: Gen4ContestDance.Step in dance.shown:
		if (move.beat + dance.half_beats() / 2) * (dance.beat >> 1) / Gen4ContestDance.FINE == time:
			stage.tint(FAILED if move.rating == Rating.MISS else move.way)
			return


func _record(move: Gen4ContestDance.Step) -> void: ## `ov17_0224B20C`
	dance.record(move)
	stage.rate(move)
	stage.mark(move)
	stage.figures[move.who].take(move, dance.scores[move.who])
	stage.cheer(move)
	if move.place == 0:
		stage.tint(FAILED if move.rating == Rating.MISS else move.way)
	if move.who == Gen4SuperContest.PLAYER:
		stage.spark(move)
	var flourish: Flourish = dance.flourish(move)
	if flourish != Flourish.NONE:
		stage.shower(flourish == Flourish.PERFECT)
		sound(&"SEQ_SE_DP_CON_007")
	sound(&"SEQ_SE_DP_CON_028" if move.last else &"SEQ_SE_DP_CON_027_3")
	if dance.leader() == Gen4SuperContest.PLAYER or move.place == 0 or move.who == Gen4SuperContest.PLAYER:
		sound(_heard(move))


func _heard(move: Gen4ContestDance.Step) -> StringName:
	match move.rating:
		Rating.EXCELLENT:
			var left: int = dance.moves - dance.streaks[move.who]
			return &"SEQ_SE_DP_CON_023" if left == 0 else &"SEQ_SE_DP_CON_022" if left == 1 else &"SEQ_SE_DP_CON_021"
		Rating.GOOD:
			return &"SEQ_SE_DP_CON_024"
	return &"SEQ_SE_DP_CON_026" if move.astray else &"SEQ_SE_DP_CARD10"


# --- Between the turns -----------------------------------------------------------------------------------------

func _come_to_rest() -> void: ## `ov17_0224E584`; only Diamond and Pearl also wait for whoever leans to a side.
	var leans: bool = contest.family == &"diamond"
	await until(func() -> bool: return stage.figures.all(func(figure: Gen4ContestDanceFigure) -> bool: return not figure.dancing()))
	for figure: Gen4ContestDanceFigure in stage.figures:
		figure.stop_swaying()
	await until(func() -> bool: return stage.figures.all(func(figure: Gen4ContestDanceFigure) -> bool: return figure.rests() and (figure.upright() or not leans)))
	for figure: Gen4ContestDanceFigure in stage.figures:
		figure.swaying = false
	panel.show_title()


func _change_places() -> void: ## `ov17_0224DFF8`
	stage.dim(true)
	for who: int in stage.figures.size():
		stage.fade_figure(who, Gen4ContestDanceStage.WHOLE, 4)
	await wait(5)
	var time: int = dance.interlude / Gen4ContestDance.FINE * MOVING_SHARE / 100
	for place: int in dance.places.size():
		stage.figures[dance.places[place]].move_on(self, (place + dance.places.size() - 1) % dance.places.size(), time)
	_tell_turn(dance.places[1] == Gen4SuperContest.PLAYER, USUAL_MOVES[contest.rank])
	sound(&"SEQ_SE_DP_CON_030")
	await until(func() -> bool: return stage.figures.all(func(figure: Gen4ContestDanceFigure) -> bool: return not figure.busy))
	stage.dim(false)
	await wait()
	await until(func() -> bool: return not stage.dimming())


func _finish_song() -> void: ## `ov17_0224E86C`
	_runs = false
	await until(func() -> bool: return not playing(&"song"))
	for who: int in stage.figures.size():
		var better: int = Array(dance.scores).filter(func(score: int) -> bool: return score > dance.scores[who]).size()
		stage.fade_figure(who, SHARES[better], FADE)
	await wait(61)
	music(SONG)
	sound(&"SEQ_SE_DP_CON_007")
