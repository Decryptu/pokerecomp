class_name Gen4GoalRollPage
extends Gen4AthleticsEvent

## Goal Roll as it is seen: the field on the touch screen, the player's score and the time on the other. The rules
## are [Gen4GoalRoll]'s.

const NUMBERS: int = 8 ## Of [constant Gen4Athlete.NUMBERS],
const GIRTHS: int = 11
const FIELD: Array[int] = [18, 17, 16, 15] ## Characters, cells, sequences, colours: what is on the field
const BOARD: Array[int] = [14, 13, 12, 11] ## and what the board shows.
const NAME_COLOURS: int = 19
const FIGURES: int = 10
enum Part { NET = 1, POST = 2, BALL = 10, GOLDEN = 11, TIRED = 12, HARD = 13, CLOUD = 14, SHAKEN = 15, DOWN = 16, CHEER = 17, FLASH = 19 } ## Sequences of FIELD, POST and FLASH one for each,
enum Look { FLAG = 1, CLOCK = 5 } ## and of BOARD.
enum Sound { DOWN = 0x890, DASH = 0x8CC, KICK = 0x8C7, RETURN = 0x8C9, GOLDEN = 0x8CA, SCORED = 0x8CB, LOST = 0x8C6 }
enum Text { NAME = 306, SCORED, GOLDEN, LOST } ## Lines of [constant TEXTS].
const LEADS := Vector2i(3, 4) ## The ink of a name that has most points,
const FOLLOWS := Vector2i(1, 2) ## and that of others.
const NETS: Array[Vector2i] = [Vector2i(32, 48), Vector2i(224, 48), Vector2i(32, 160), Vector2i(224, 160)]
const TILTS: Array[int] = [0, 0x4000, 0xC000, 0x8000]
const CHEERS: Array[Vector2i] = [Vector2i(0, 40), Vector2i(255, 40), Vector2i(0, 152), Vector2i(255, 152)]
const DROPS: Array[int] = [0, 4, 2, 1, 0, 1, 0, 1] ## Pixels a ball that comes back is lower, bouncing.
const MARK_UP: Array[int] = [0, 8, 8, 16] ## By a byte of its performance.
const CLOUDS: int = 3 ## Of each,
const CLOUD_EVERY: int = 6
const LAST: int = 900 ## Steps in which the time is not told,
const HIDDEN: int = 300 ## and in which not even who leads is.
const FLAG := Vector2i(54, 152)
const CLOCK := Vector2i(176, 128)
const DIGITS: Array[int] = [192, 208]
const SCORE_AT := Vector2i(6, 10) ## In tiles.
const NAME := Rect2i(8, 18, 10, 2)
const LAST_TEXT := Rect2i(19, 14, 10, 4)
const LAST_LINE: int = 311
const TAG := Vector2i(8, 2)
const TAG_FOR: int = 30
const BLINKS: int = 6
const BEGUN: int = 13 ## Steps everything has been in motion before the field is seen.
enum Order { CHEER = 2, MARKS = 2, NET = 3, NEAR_BALL = 4, STATE = 5, OWN = 8, RIVALS = 16, APART = 20, HARD = 45, BALL = 46, CLOUD = 47, SHADOWS = 49, FLASH = 102, POSTS = 103 }


class Tag: ## The name of a team over the field, or what has just happened to it.
	var window: Gen4Window
	var line: int = Text.NAME
	var since: int = -1
	var leads: bool = false


class Seen: ## What is seen of a ball.
	var ball: Gen4Sprite
	var hard: Gen4Sprite
	var state: Gen4GoalRoll.Ball = Gen4GoalRoll.Ball.ROLLS


var game: Gen4GoalRoll
var _balls: Array[Seen] = []
var _states: Array[Gen4Sprite] = []
var _clouds: Array[Array] = []
var _puffs: Array[int] = [] ## How many of an athlete's clouds there were,
var _due: Array[int] = [] ## and the steps until the next.
var _nets: Array[Gen4Sprite] = []
var _posts: Array[Gen4Sprite] = []
var _cheers: Array[Gen4Sprite] = []
var _flashes: Array[Gen4Sprite] = []
var _tags: Array[Tag] = []
var _clock: Array[Gen4Sprite] = [] ## Its two figures, and its face.
var _told: Array[int] = [0, 0, 0, 0] ## The scores, of which one is told on each step.
var _teller: int = 1


func dress() -> void:
	pen_pace = Gen4StickPen.QUICK
	graphics = &"a/2/3/4"
	lay([[bottom, 1, 2, 1, 2], [bottom, 2, 3, 3, 4], [top, 1, 1, 6, 8], [top, 2, 1, 7, 9]])
	bottom.set_priority(0, 1)
	bottom.colours.load(files, graphics, 0, 0, 4)
	top.colours.load(files, graphics, 5, 0, 2)
	top.colours.put(PackedByteArray([0, 0, 0, 255]), 0, 1) # What nothing covers is black, whatever the file has.
	keep_digits(graphics, FIGURES)
	game = Gen4GoalRoll.new(run.random, files.member(&"table/athletic_balls"))
	_add_athletes()
	for index: int in game.balls.size():
		var one := Seen.new()
		one.ball = part(bottom, FIELD, Part.BALL, 0)
		one.hard = part(bottom, FIELD, Part.HARD, 0)
		_balls.append(one)
	_add_goals()
	_add_board()
	for step: int in BEGUN:
		top.step_sprites()
		bottom.step_sprites()
	refresh()


func _add_athletes() -> void:
	var numbers: PackedByteArray = files.member(Gen4Athlete.NUMBERS, NUMBERS)
	for index: int in Gen4AthleticsRun.TEAMS * Gen4Athletics.TEAM:
		var one: Gen4Athlete = add_athlete(index, [bottom] as Array[Gen4Surface], 1, 0, GIRTHS)
		one.stand(Gen4GoalRoll.PLACES[index])
		game.add(one.middle(), Vector4i(star(index, Gen4Performance.Stat.POWER), star(index, Gen4Performance.Stat.SPEED), star(index, Gen4Performance.Stat.STAMINA), star(index, Gen4Performance.Stat.SKILL)),
			numbers, one.middle().y - one.circle().y, one.girth)
		_states.append(part(bottom, FIELD, 0, 0))
		_clouds.append(range(CLOUDS).map(func(_number: int) -> Gen4Sprite: return part(bottom, FIELD, Part.CLOUD, 0)))
		_puffs.append(0)
		_due.append(0)
	add_marks()


func _add_goals() -> void:
	for goal: int in NETS.size():
		_nets.append(part(bottom, FIELD, Part.NET, 0, NETS[goal], 1, true))
		_nets[goal].tilt = TILTS[goal]
		for side: int in 2:
			_posts.append(part(bottom, FIELD, Part.POST + goal * 2 + side, 0, Gen4GoalRoll.POSTS[goal + side * NETS.size()], 1, true))
		_cheers.append(part(bottom, FIELD, Part.CHEER + goal % 2, 0, CHEERS[goal]))
		_flashes.append(part(bottom, FIELD, Part.FLASH + goal, 0, NETS[goal]))


func _add_board() -> void:
	for team: int in Gen4AthleticsRun.TEAMS:
		var one := Tag.new()
		one.window = text_window(bottom, 0, Rect2i(Vector2i(TAG.x * team, 0), TAG))
		one.window.palette.load(files, graphics, NAME_COLOURS, 0, 1)
		_tags.append(one)
		_write_tag(team)
	part(top, BOARD, Look.FLAG, 9, FLAG, 0, true)
	for x: int in DIGITS:
		_clock.append(shared(Shared.DIGITS, Vector2i(x, CLOCK.y), 0, top))
		_clock[-1].visible = true
	_clock.append(part(top, BOARD, Look.CLOCK, 10, CLOCK, 0, true))
	write_name(top, 0, NAME, 0)


func pens() -> Array[Vector2i]:
	return [athletes[0].middle(), athletes[1].middle(), athletes[2].middle()]


# --- Playing ---------------------------------------------------------------------------------------------------------

func play(pad: Gen4Pad) -> bool:
	run.orders += int(pad.touched)
	game.step(pad.touch)
	_told[_teller] = game.scores[_teller]
	_teller = (_teller + 1) % _told.size()
	for row: Vector2i in game.events:
		run.did(row.x / Gen4Athletics.TEAM, row.x % Gen4Athletics.TEAM, row.y as Gen4AthleticsRun.Did)
	return game.clock > 0


func settle() -> void:
	scores.assign(game.scores)


# --- As it is seen -----------------------------------------------------------------------------------------------------

func refresh() -> void:
	if game.clock == 0: ## The last step is not seen.
		return
	for index: int in athletes.size():
		_show_athlete(index)
	for index: int in _balls.size():
		_show_ball(index)
	for goal: int in _cheers.size():
		_flashes[goal].visible = _flashes[goal].visible and not _cheers[goal].finished()
	_arrange()
	for place: int in 2:
		show_figure(top.layer(2), SCORE_AT + Vector2i(place * DIGIT.x, 0), _told[0] / 10 if place == 0 else _told[0] % 10)
		_clock[place].play(int(("%02d" % (game.clock / SECOND))[place]) + 1)
	if game.clock <= LAST and _clock[0].visible:
		for one: Gen4Sprite in _clock:
			one.visible = false
		_write_last()
	for team: int in _tags.size():
		_show_tag(team)


func _write_last() -> void:
	var window: Gen4Window = text_window(top, 0, LAST_TEXT)
	window.colours(NAME_INK.x, NAME_INK.y, 0)
	window.write(Gen4Font.of(data), data.gen4_text(TEXTS)[LAST_LINE])


func _show_athlete(index: int) -> void:
	var one: Gen4Athlete = athletes[index]
	var mon: Gen4GoalRoll.Player = game.mons[index]
	var at: Vector2i = Gen4GoalRoll.whole(mon.at)
	_states[index].visible = mon.state in [Gen4GoalRoll.State.TIRED, Gen4GoalRoll.State.DOWN]
	_states[index].position = at - Vector2i(0, MARK_UP[run.member(one.mon)[Gen4Athlete.Size.MARK]])
	one.stand(at + one.ground - one.middle())
	if mon.state == Gen4GoalRoll.State.DOWN:
		_states[index].play(Part.DOWN)
		one.look(one.way, Gen4Athlete.Pace.TURN)
		if not playing(&"effect"):
			sound(Sound.DOWN)
	else:
		one.look(mon.faces, Gen4Athlete.Pace.WALK)
		if mon.state == Gen4GoalRoll.State.TIRED:
			_states[index].play(Part.TIRED)
	if mon.state == Gen4GoalRoll.State.DASHES:
		if _due[index] == 0:
			_puff(index)
			_due[index] = CLOUD_EVERY
		_due[index] -= 1


func _puff(index: int) -> void:
	var cloud: Gen4Sprite = _clouds[index][_puffs[index] % CLOUDS]
	_puffs[index] += 1
	cloud.position = athletes[index].ground
	cloud.visible = true
	cloud.play(Part.CLOUD, true)
	if index < Gen4Athletics.TEAM:
		sound(Sound.DASH)


func _show_ball(index: int) -> void:
	var ball: Gen4GoalRoll.Roll = game.balls[index]
	var seen: Seen = _balls[index]
	var at: Vector2i = Gen4GoalRoll.whole(ball.at)
	var is_golden: bool = ball.kind == Gen4GoalRoll.Kind.GOLDEN
	var scored: bool = ball.state == Gen4GoalRoll.Ball.IN_GOAL
	var began: bool = ball.state != seen.state
	seen.state = ball.state
	seen.ball.visible = ball.kind != Gen4GoalRoll.Kind.NONE and not scored
	seen.hard.visible = ball.state == Gen4GoalRoll.Ball.HARD
	if scored:
		if began and ball.by < Gen4GoalRoll.NOBODY:
			_show_goal(Gen4GoalRoll.goal_near(at), ball.by / Gen4Athletics.TEAM, is_golden)
		return
	seen.ball.play(Part.GOLDEN if is_golden else Part.BALL)
	if ball.state == Gen4GoalRoll.Ball.RETURNS:
		at.y += DROPS[ball.waits]
		if began:
			sound(Sound.GOLDEN if is_golden else Sound.RETURN)
	elif seen.hard.visible and began:
		sound(Sound.KICK)
	seen.ball.position = at
	seen.hard.position = at


func _show_goal(goal: int, by: int, is_golden: bool) -> void:
	_nets[goal].play(Part.SHAKEN, true)
	if by != goal:
		_tell_tag(by, Text.GOLDEN if is_golden else Text.SCORED)
	_tell_tag(goal, Text.LOST)
	if by != 0 or goal == 0:
		sound(Sound.LOST)
		return
	for each: Array in [[_cheers[goal], Part.CHEER + goal % 2], [_flashes[goal], Part.FLASH + goal]]:
		each[0].visible = true
		each[0].play(each[1], true)
	sound(Sound.SCORED)


func _arrange() -> void:
	var rows: Array[Array] = [[_cheers, Order.CHEER], [_nets, Order.NET], [_flashes, Order.FLASH], [_posts, Order.POSTS],
		[_clouds.reduce(func(all: Array, some: Array) -> Array: return all + some, []), Order.CLOUD], [athletes.map(func(one: Gen4Athlete) -> Gen4Sprite: return one.shadow.parts[0]), Order.SHADOWS]]
	for mark: Gen4Sprite in marks:
		rows.append([mark, Order.MARKS])
	for index: int in _balls.size():
		rows.append_array([[_balls[index].ball, Order.NEAR_BALL if game.balls[index].state == Gen4GoalRoll.Ball.RETURNS else Order.BALL], [_balls[index].hard, Order.HARD]])
	for each: Vector3i in [Vector3i(0, Gen4Athletics.TEAM, Order.OWN), Vector3i(Gen4Athletics.TEAM, athletes.size(), Order.RIVALS)]:
		var by_row: Array = range(each.x, each.y)
		by_row.sort_custom(func(one: int, other: int) -> bool:
			var down: int = Gen4GoalRoll.whole(game.mons[one].at).y - Gen4GoalRoll.whole(game.mons[other].at).y
			return down > 0 or down == 0 and one < other)
		for place: int in by_row.size():
			var one: Gen4Athlete = athletes[by_row[place]]
			rows.append_array([[_states[by_row[place]], Order.STATE], [one.picture.parts[0], each.z + place], [one.ring.parts[0], each.z + place + Order.APART]])
	in_order(1, rows)


# --- The names over the field --------------------------------------------------------------------------------------------

func _tell_tag(team: int, line: int) -> void:
	_tags[team].line = line
	_tags[team].since = 0


func _show_tag(team: int) -> void: ## `ov96_02214278`
	var one: Tag = _tags[team]
	var most: int = _told.max()
	var leads: bool = game.clock > HIDDEN and most > 0 and _told[team] == most
	if one.since < 0:
		if leads != one.leads:
			one.leads = leads
			_write_tag(team)
		return
	one.since += 1
	if one.since == 1:
		_write_tag(team)
	elif one.since - 1 > TAG_FOR:
		one.since = -1
		one.line = Text.NAME
		one.leads = leads
		_write_tag(team)
		bottom.layer(1).repaint(Rect2i(Vector2i(TAG.x * team, 0), TAG), 1)
	elif (one.since - 2) % BLINKS == 0:
		var lit: int = 3 if one.line == Text.LOST else 2
		bottom.layer(1).repaint(Rect2i(Vector2i(TAG.x * team, 0), TAG), lit if (one.since - 2) / BLINKS % 2 == 0 else 1)


func _write_tag(team: int) -> void:
	var one: Tag = _tags[team]
	var ink: Vector2i = LEADS if one.leads and one.line == Text.NAME else FOLLOWS
	one.window.fill(0)
	one.window.colours(ink.x, ink.y, 0)
	one.window.write(Gen4Font.of(data, Gen4Font.BUTTONS), Gen4Text.filled(data.gen4_text(TEXTS)[one.line], {0: run.teams[team]["name"]}))
