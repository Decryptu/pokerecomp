class_name Gen4RingDropPage
extends Gen4AthleticsEvent

## Ring Drop as it is seen: the ring on the touch screen, and over it the points, how the teams stand and who is next.
## The rules are [Gen4RingDrop]'s, and what they come to is seen on the step after.

const NUMBERS: int = 9 ## Of [constant Gen4Athlete.NUMBERS],
const GIRTHS: int = 19
const RING: Array[int] = [16, 15, 14, 13] ## Characters, cells, sequences, colours: on the touch screen,
const BOARD: Array[int] = [20, 19, 18, 17] ## and over it.
enum Part { WORN_OUT = 1, STAR = 7, PUFF, TIRED, DASH = 11, STOPS = 15, CLOCK = 20, LIGHT } ## DASH and STOPS have one for every [enum Gen4Athlete.Way].
enum Look { TIRED = 5, RANK, BALL = 10, FLAG = 12 }
enum Order { SWITCH = 1, PUFF, STAR, DASH, SIGN, LIGHT, ATHLETES, RINGS = 19, SHADOWS = 31 }
enum Sound { BUMP = 0x8D4, DASH = 0x8D0, JUMP = 0x8D2, AIMS = 0x8D1, RIVAL_AIMS = 0x8D5, LANDS = 0x8D3, CROUCHES = 0x60A, CANNOT_JUMP = 0x5F3, WORN_OUT = 0x890, FELL = 0x89E,
	GOES = 0x8B4, COMES, STANDS, SWITCH = 0x89B, REFUSED, HURRY = 0x6D7 }
const PITCH: int = 256 ## Of AIMS,
const VOLUME: int = 64 ## and how loud a rival's is.
const PLAYERS: Array[int] = [3, 4] ## The sound's that are the player's and the rivals', so that one does not end the other.
const HURRY_AT: int = 450
const SWITCHES: Array[int] = [2, 6, 4, 3, 5] ## The button by [enum Gen4RingDrop.Hint].
const SWITCH := Vector2i(128, 16)
const SHAKES: Array[Vector2i] = [Vector2i.ZERO, Vector2i(4, 10), Vector2i(10, 15)] ## By [enum Gen4RingDrop.Blow]: how far, and for how many steps.
const SIGN_UP: int = 24
const RISE: int = 40 ## Rows the light of a change goes in a step,
const RISES_FOR: int = 10
const SHRINKS_FOR: int = 6 ## Steps of one that falls,
const SHRINKS: float = 0x19A / 4096.0 ## how much smaller each makes it,
const SINKS: int = 4 ## and how much lower, in front of the ring.
const FAR: float = 12 / 4096.0 ## How much smaller one is a row further back than another,
const LARGE: float = 1.2 ## and how large at the front.
const SQUASH := Vector2(0.8, 0.1) ## Before a dash or a jump: at first, and how much more on each step.
const SQUASHES := Vector2i(4, 5) ## How often, for each.
const LAST: int = 255
const BEGUN: int = 4 ## Steps everything has been in motion as it is seen.

const NAME := Rect2i(18, 19, 10, 2)
const POINTS := Rect2i(14, 9, 10, 2)
const POINTS_IN := Vector2i(2, 2)
const POINTS_LINE: int = 0x130
const SCORE_AT := Vector2i(16, 11) ## In tiles.
const FIGURES: int = 7
const ICONS := Vector2i(120, 36)
const ICONS_APART: int = 32
const RANK_UP: int = 12
const RANKED := Vector2i(10, 55) ## Between which seconds left it is told who leads.
const FLAG := Vector2i(134, 160)
const CLOCK := Vector2i(114, 180)
const DIGITS: Array[int] = [134, 150]


class Seen: ## What is seen of a team, besides the one in the ring.
	var state: Gen4RingDrop.State = Gen4RingDrop.State.WALKS ## A step ago,
	var blow: Gen4RingDrop.Blow = Gen4RingDrop.Blow.NONE ## as this.
	var change: int = 0 ## Steps of the one that goes or comes,
	var comes: bool = false
	var gone: int = 0 ## of the one that has fallen,
	var squashed: int = 0 ## and before a dash or a jump.
	var star: Gen4Sprite
	var sign: Gen4Sprite
	var trail: Gen4Sprite
	var light: Gen4Sprite
	var puff: Gen4Sprite
	var icons: Array[Gen4Sprite] = []
	var ball: Gen4Sprite
	var rank: Gen4Sprite


var game: Gen4RingDrop
var _seen: Array[Seen] = []
var _bench: Gen4AthleticsBench
var _leaves: int = -1 ## The player's that the bench still has to take in.
var _switch: Gen4Sprite
var _clock: Array[Gen4Sprite] = []
var _shown: int = 0 ## Points.
var _bumped: bool = false
var _hint: Gen4RingDrop.Hint = Gen4RingDrop.Hint.NONE
var _shake := Vector2i.ZERO
var _shaken: int = 0 ## Steps.
var _moved := Vector2i.ZERO ## How far the touch screen's sprites are out of their places,
var _next := Vector2i.ZERO ## and will be.


func dress() -> void:
	graphics = &"a/2/4/0"
	lay([[bottom, 0, 1, 1, 2], [bottom, 1, 2, 3, 4], [bottom, 2, 3, 5, 6], [top, 0, 3, 11, 12], [top, 2, 1, 9, 10]])
	bottom.colours.load(files, graphics, 0)
	top.colours.load(files, graphics, 8)
	top.set_priority(1, 0)
	game = Gen4RingDrop.new(run.random)
	_add_athletes()
	for team: int in Gen4AthleticsRun.TEAMS:
		_add_seen(team)
	_switch = part(bottom, RING, SWITCHES[Gen4RingDrop.Hint.NONE], Order.SWITCH, SWITCH, 2, true)
	_add_board()
	for step: int in BEGUN:
		top.step_sprites()
		bottom.step_sprites()
	_arrange()


func _add_athletes() -> void:
	var numbers: PackedByteArray = files.member(Gen4Athlete.NUMBERS, NUMBERS)
	for index: int in Gen4AthleticsRun.TEAMS * Gen4Athletics.TEAM:
		var one: Gen4Athlete = add_athlete(index, [bottom] as Array[Gen4Surface], 2, Order.ATHLETES, GIRTHS)
		one.stand(Gen4RingDrop.STARTS[one.team])
		one.show(one.number == 0)
		game.add(one.team, Vector4i(star(index, Gen4Performance.Stat.POWER), star(index, Gen4Performance.Stat.SPEED), star(index, Gen4Performance.Stat.JUMP), star(index, Gen4Performance.Stat.STAMINA)),
			numbers, one.ground.y - one.middle().y, one.circle().y - one.middle().y, one.girth)


func _add_seen(team: int) -> void:
	var out := Seen.new()
	out.star = part(bottom, RING, Part.STAR, Order.STAR, Vector2i.ZERO, 2)
	out.sign = part(bottom, RING, Part.WORN_OUT, Order.SIGN, Vector2i.ZERO, 2)
	out.trail = part(bottom, RING, Part.DASH, Order.DASH, Vector2i.ZERO, 2)
	out.light = part(bottom, RING, Part.LIGHT, Order.LIGHT, Vector2i.ZERO, 2)
	out.puff = part(bottom, RING, Part.PUFF, Order.PUFF, Vector2i.ZERO, 2)
	var at := ICONS + Vector2i(ICONS_APART * team, 0)
	for mon: Dictionary in run.teams[team]["mons"]:
		out.icons.append(icon(mon, at, 5, 1))
		out.icons[-1].visible = out.icons.size() == 1
	out.ball = part(top, BOARD, Look.BALL, 4, at)
	out.rank = part(top, BOARD, Look.RANK, 0, at - Vector2i(0, RANK_UP))
	_seen.append(out)


func _add_board() -> void:
	part(top, BOARD, Look.FLAG, 6, FLAG, 1, true)
	_bench = Gen4AthleticsBench.new(self, 2, BOARD, Look.TIRED, 1, Gen4AthleticsBench.Kind.RING)
	write_name(top, 1, NAME, 0)
	var window: Gen4Window = text_window(top, 1, POINTS)
	window.colours(NAME_INK.x, NAME_INK.y, 0)
	window.write(Gen4Font.of(data), data.gen4_text(TEXTS)[POINTS_LINE], POINTS_IN.x, POINTS_IN.y)
	keep_digits(graphics, FIGURES)
	show_score(top.layer(2), SCORE_AT, 0)
	part(bottom, RING, Part.CLOCK, 2, CLOCK, 1, true)
	for x: int in DIGITS:
		_clock.append(shared(Shared.DIGITS, Vector2i(x, CLOCK.y), 0))
		_clock[-1].z_index = Gen4Surface.depth(1, 0)
		_clock[-1].visible = true
	_show_clock()


func pens() -> Array[Vector2i]:
	return [Gen4RingDrop.STARTS[0]]


# --- Playing ---------------------------------------------------------------------------------------------------------

func play(pad: Gen4Pad) -> bool:
	if game.done():
		return false
	run.orders += int(pad.touched)
	clock = game.clock
	_move_sprites(Vector2i.ZERO)
	_draw_all()
	game.step(pad.touch)
	for one: Gen4RingDrop.Player in game.teams: ## Colours are seen at once.
		_mon(one).fade(one.state == Gen4RingDrop.State.RETURNS)
	for row: Vector3i in game.events:
		run.did(row.x, row.y, row.z as Gen4AthleticsRun.Did)
	return true


func refresh() -> void:
	_step_shake()


func after(_pad: Gen4Pad) -> bool:
	return _shake == Vector2i.ZERO and _next == Vector2i.ZERO


func settle() -> void:
	scores.assign(game.teams.map(func(one: Gen4RingDrop.Player) -> int: return one.points))


# --- As it is seen -----------------------------------------------------------------------------------------------------

func _draw_all() -> void: ## `ov96_0221768C`
	if game.bumped and not _bumped:
		sound(Sound.BUMP)
	_bumped = game.bumped
	for place: int in _bench.marks.size(): ## Even as they change places it goes by who is in the ring.
		var waits: Gen4RingDrop.Mon = game.teams[0].mons[(game.teams[0].now + 1 + place) % Gen4Athletics.TEAM]
		_bench.marks[place].visible = _is_tired(waits) and not _is_worn_out(waits)
	for one: Gen4RingDrop.Player in game.teams:
		_show_team(one, _seen[one.team], _mon(one))
	_arrange()
	_show_hint()
	_show_points()
	_show_clock()


static func _is_tired(mon: Gen4RingDrop.Mon) -> bool:
	return mon.strength < Gen4RingDrop.TIRED


static func _is_worn_out(mon: Gen4RingDrop.Mon) -> bool:
	return mon.strength < Gen4RingDrop.ONE


func _show_team(one: Gen4RingDrop.Player, seen: Seen, mon: Gen4Athlete) -> void: ## `ov96_02216C38`
	var at: Vector2i = _place(one)
	if seen.blow != Gen4RingDrop.Blow.NONE and one.blow != Gen4RingDrop.Blow.NONE:
		_show_blow(one, seen, at)
	seen.blow = one.blow
	mon.look(one.faces, Gen4Athlete.Pace.WALK)
	_show_dash(one, seen, at)
	if one.state == Gen4RingDrop.State.DASHES:
		mon.look(one.faces, Gen4Athlete.Pace.REST)
	if at.x == 0 or at.x == LAST or at.y == 0 or at.y == LAST:
		mon.show(false)
		seen.trail.visible = false
		seen.sign.visible = false
	else:
		_show_sign(one, seen, at)
	_show_change(one, seen, mon, at)
	var foot := at + Vector2i(0, one.mon().feet)
	mon.stand(foot, one.height / Gen4RingDrop.ONE)
	if not _show_fall(one, seen, mon, at):
		_size(one, seen, mon, at)
	seen.state = one.state


func _mon(one: Gen4RingDrop.Player) -> Gen4Athlete:
	return athletes[one.team * Gen4Athletics.TEAM + one.now]


static func _place(one: Gen4RingDrop.Player) -> Vector2i:
	return (one.at / Gen4RingDrop.ONE).clamp(Vector2i.ZERO, Vector2i.ONE * LAST)


static func _start(sprite: Gen4Sprite, at: Vector2i) -> void:
	sprite.position = at
	sprite.visible = true
	sprite.play(sprite.sequence, true)


func _show_blow(one: Gen4RingDrop.Player, seen: Seen, at: Vector2i) -> void:
	if one.blow_by == 0:
		_shake = SHAKES[one.blow]
		_shaken = 0
	sound(Sound.DASH if one.blow == Gen4RingDrop.Blow.DASH else Sound.JUMP)
	var by: Vector2i = _place(game.teams[one.blow_by])
	_start(seen.star, at.min(by) + (at - by).abs() / 2)


func _show_dash(one: Gen4RingDrop.Player, seen: Seen, at: Vector2i) -> void:
	var is_new: bool = one.state != seen.state
	match one.state if is_new else Gen4RingDrop.State.NONE:
		Gen4RingDrop.State.AIMS:
			if one.team == 0:
				sounds.append({"kind": "sound", "id": Sound.AIMS, "pitch": PITCH})
			else:
				sounds.append({"kind": "sound", "id": Sound.RIVAL_AIMS, "volume": VOLUME})
		Gen4RingDrop.State.LANDS:
			if one.mon().jump > 0:
				sound(Sound.LANDS)
		Gen4RingDrop.State.DASHES:
			seen.trail.play(Part.DASH + one.faces)
			seen.trail.visible = true
	if is_new and (seen.state == Gen4RingDrop.State.DASHES or seen.state == Gen4RingDrop.State.AIMS and one.state == Gen4RingDrop.State.RECOVERS):
		seen.trail.play(Part.STOPS + one.faces, true)
		seen.trail.visible = true
	if not seen.trail.finished():
		seen.trail.position = at


func _show_sign(one: Gen4RingDrop.Player, seen: Seen, at: Vector2i) -> void:
	seen.sign.position = at - Vector2i(0, one.height / Gen4RingDrop.ONE + SIGN_UP)
	seen.sign.visible = _is_tired(one.mon()) and one.state != Gen4RingDrop.State.FELL and not one.changes()
	if not seen.sign.visible:
		return
	seen.sign.play(Part.WORN_OUT if _is_worn_out(one.mon()) else Part.TIRED)
	if _is_worn_out(one.mon()) and not playing(&"effect"):
		sound(Sound.WORN_OUT)


func _hear(id: Sound, team: int) -> void:
	sounds.append({"kind": "sound", "id": id, "player": PLAYERS[mini(team, 1)]})


func _show_change(one: Gen4RingDrop.Player, seen: Seen, mon: Gen4Athlete, at: Vector2i) -> void: ## `ov96_02216AA4`
	if not one.changes():
		if seen.change > 0:
			seen.change = 0
			seen.light.visible = false
			_appear(one, seen, mon, at)
		return
	var comes: bool = one.change >= Gen4RingDrop.SWAPPED
	if seen.change == 0 or comes != seen.comes:
		seen.change = 0
		seen.comes = comes
		_hear(Sound.COMES if comes else Sound.GOES, one.team)
		seen.light.visible = true
		if not comes:
			_start(seen.puff, at)
			mon.show(false)
			_put_out(one, seen, true)
	var gone: int = mini(seen.change, RISES_FOR)
	seen.light.position = at - Vector2i(0, RISE * (RISES_FOR - gone if comes else gone))
	if not comes and gone == RISES_FOR:
		seen.light.visible = false
	if seen.change > RISES_FOR and one.team == 0:
		_step_bench()
	seen.change += 1


func _appear(one: Gen4RingDrop.Player, seen: Seen, mon: Gen4Athlete, at: Vector2i) -> void:
	_start(seen.puff, at)
	_hear(Sound.STANDS, one.team)
	_put_out(one, seen, false)
	mon.show(true)


func _put_out(one: Gen4RingDrop.Player, seen: Seen, is_out: bool) -> void: ## On the board.
	seen.ball.visible = is_out
	for number: int in seen.icons.size():
		seen.icons[number].visible = not is_out and number == one.now
	if is_out and one.team == 0:
		_leaves = one.now


func _step_bench() -> void:
	if _leaves >= 0 and _bench.step(_leaves):
		_leaves = -1


func _show_fall(one: Gen4RingDrop.Player, seen: Seen, mon: Gen4Athlete, at: Vector2i) -> bool: ## Whether it is falling.
	if one.state != Gen4RingDrop.State.FELL:
		if seen.gone > 0:
			seen.gone = 0
			_appear(one, seen, mon, at)
		return false
	if seen.gone == 0:
		sound(Sound.FELL)
		_put_out(one, seen, true)
	if one.team == 0:
		_step_bench()
	seen.gone += 1
	if seen.gone >= SHRINKS_FOR:
		mon.show(false)
		return true
	mon.shrink(Vector2.ONE * (1.0 - seen.gone * SHRINKS))
	if mon.ground.y >= Gen4RingDrop.END:
		mon.stand(mon.ground + Vector2i(0, seen.gone * SINKS))
	return true


func _size(one: Gen4RingDrop.Player, seen: Seen, mon: Gen4Athlete, at: Vector2i) -> void:
	var by := Vector2.ONE * (LARGE - (Gen4RingDrop.END - at.y) * FAR)
	var squash: float = SQUASH.x - SQUASH.y * seen.squashed
	if one.state == Gen4RingDrop.State.AIMS:
		by.x *= squash
		seen.squashed = mini(seen.squashed + 1, SQUASHES.x)
	elif one.state == Gen4RingDrop.State.CROUCHES:
		if seen.squashed == 0 and one.mon().jump > 0:
			sound(Sound.CROUCHES)
		elif seen.squashed == 0 and one.team == 0:
			sound(Sound.CANNOT_JUMP)
		by.y *= squash
		seen.squashed = mini(seen.squashed + 1, SQUASHES.y)
	else:
		seen.squashed = 0
	by = (by * Gen4RingDrop.ONE + Vector2.ONE / 2.0).floor() / Gen4RingDrop.ONE
	if seen.squashed > 0:
		mon.stretch(by, 0)
	else:
		mon.shrink(by)


func _arrange() -> void: ## Who stands lower is nearer.
	var rows: Array[Array] = [[_switch, Order.SWITCH]]
	for seen: Seen in _seen:
		rows.append_array([[seen.star, Order.STAR], [seen.sign, Order.SIGN], [seen.trail, Order.DASH], [seen.light, Order.LIGHT], [seen.puff, Order.PUFF]])
	var teams: Array = range(_seen.size())
	var feet: Array = game.teams.map(func(one: Gen4RingDrop.Player) -> int: return _place(one).y + one.mon().feet)
	teams.sort_custom(func(one: int, other: int) -> bool: return feet[one] > feet[other] or feet[one] == feet[other] and one > other)
	for place: int in teams.size():
		var one: Gen4Athlete = _mon(game.teams[teams[place]])
		rows.append_array([[one.picture.parts[0], Order.ATHLETES + place], [one.ring.parts[0], Order.RINGS + place], [one.shadow.parts[0], Order.SHADOWS + place]])
	in_order(2, rows)


func _show_hint() -> void:
	_switch.play(SWITCHES[game.hint])
	if game.hint != _hint and game.hint == Gen4RingDrop.Hint.CHANGES:
		sound(Sound.SWITCH)
	elif game.hint != _hint and game.hint == Gen4RingDrop.Hint.REFUSED:
		sound(Sound.REFUSED)
	_hint = game.hint


func _show_points() -> void: ## `ov96_0221966C`
	for one: Gen4RingDrop.Player in game.teams:
		var before: int = game.teams.filter(func(other: Gen4RingDrop.Player) -> bool: return other.points > one.points).size()
		_seen[one.team].rank.play(Look.RANK + before)
	if _shown != game.teams[0].points:
		_shown = game.teams[0].points
		show_score(top.layer(2), SCORE_AT, _shown)


func _show_clock() -> void: ## `ov96_022196E4`
	var left: int = game.clock / SECOND
	_clock[0].play(left / 10 + 1)
	_clock[1].play(left % 10 + 1)
	for seen: Seen in _seen:
		seen.rank.visible = left >= RANKED.x and left <= RANKED.y
	if game.clock == HURRY_AT:
		sound(Sound.HURRY)


func _step_shake() -> void: ## `ov96_02215710`: less each time, and the other way; the sprites a step after the rest.
	_move_sprites(_next)
	var by := Vector2i.ZERO
	if _shake != Vector2i.ZERO:
		var far: int = (_shake.x * Gen4RingDrop.ONE - _shaken * (_shake.x * Gen4RingDrop.ONE / _shake.y)) / Gen4RingDrop.ONE * (1 - _shaken % 2 * 2)
		by = Vector2i(far / 2 * (_shaken % 3 - 1), far)
		_shaken += 1
		if _shaken == _shake.y:
			_shake = Vector2i.ZERO
			by = Vector2i.ZERO
	for number: int in 3:
		bottom.layer(number).scroll = by
	_next = -by


func _move_sprites(by: Vector2i) -> void:
	for sprite: Node in bottom.get_children() if by != _moved else []:
		if sprite is Gen4Sprite:
			(sprite as Gen4Sprite).position += Vector2(by - _moved)
	_moved = by
