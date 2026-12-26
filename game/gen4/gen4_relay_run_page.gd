class_name Gen4RelayRunPage
extends Gen4AthleticsEvent

## Relay Run as it is seen. The rules are [Gen4RelayRun]'s.

const COURSES: StringName = &"a/2/2/7"
const NUMBERS: int = 2 ## Of [constant Gen4Athlete.NUMBERS],
const GIRTHS: int = 12
const FIELD: Array[int] = [17, 16, 15, 14] ## Characters, cells, sequences, colours: the touch screen's,
const RINK: Array[int] = [13, 12, 11, 10] ## and the other's.
const FIGURES: int = 9 ## The map they are cut from.
enum Part { WALL = 0, BALL = 3, DUST = 4, SWEAT = 6, FLASH = 8, STAR = 9, LAPS = 10, SWITCH = 11 } ## Sequences of FIELD: DUST by gait, SWEAT by state, WALL by kind, SWITCH by how it looks,
enum Mark { TEAM = 4, SWEAT = 8, BALL = 10, CLOCK = 11 } ## and of RINK.
enum Sound { DASH = 0x8A7, SPENT = 0x890, BUMP = 0x8A3, LAP = 0x88F, CALLED = 0x8B4, COMES = 0x8B5, THERE = 0x8B6, SWITCH = 0x89B, GREY = 0x89C }
const SWITCH := Vector2i(32, 16)
const LINE_AT: int = 10 ## The column of tiles where a lap ends.
const LINE: int = 0x20
const TRACK: int = 1 ## What is there while it is out of sight, as the field comes round every half lap.
const AWAY_FROM := Vector2i(272, 768)
const NEAR := Vector2i(-32, 288) ## Columns where somebody is drawn.
const FALL: int = 20 ## Rows a ball moves in a step,
const FALLS: int = 20 ## and for how many.
const DUST_UP: int = 24
const SWEAT_UP: Array[int] = [20, 20, 32, 40] ## By how high one is.
const TOLD_FOR: int = 60
const TOLD_AT: int = 96
const TOLD: Array[Array] = [[112, 160], [96, 144, 176]] ## Columns of the word and one or two figures.
const RINK_MIDDLE := Vector2(160, 96)
const RINK_ROUND: float = 80.0
const LAPS_LINE := Rect2i(24, 16, 6, 2)
const LAPS_TEXT: int = 305
const LAPS_AT: Array[int] = [14, 18, 24] ## Columns of tiles of the laps and tenths.
const LAPS_ROW: int = 8
const CLOCK := Vector2i(128, 56)
const DIGITS: Array[int] = [144, 152, 168, 184, 192, 208]
const COLON: int = 12
const POINT: int = 11
const STARS: int = 4


class Seen: ## What goes with a team's runner.
	var flash: Gen4Sprite
	var dust: Gen4Sprite
	var sweat: Gen4Sprite
	var ball: Gen4Sprite
	var marks: Array[Gen4Sprite] = [] ## On the rink: its team, itself, its state and its ball.
	var mon: int = 0
	var swapping: int = 0
	var x: int = 0
	var gait: Gen4RelayRun.Gait = Gen4RelayRun.Gait.STANDS
	var state: Gen4RelayRun.State = Gen4RelayRun.State.FRESH


var game: Gen4RelayRun
var _seen: Array[Seen] = []
var _walls: Array[Gen4Sprite] = []
var _stars: Array[Gen4Sprite] = []
var _star: int = 0
var _switch: Gen4Sprite
var _bench: Gen4AthleticsBench
var _figures: Array[Gen4Sprite] = []
var _told: Array[Gen4Sprite] = [] ## The word and the figures of a new lap.
var _told_for: int = 0
var _most: int = 0


func dress() -> void:
	pen_pace = Gen4StickPen.QUICK
	graphics = &"a/1/7/8"
	clock = Gen4RelayRun.TIME
	lay([[bottom, 0, 3, 1, 2], [bottom, 1, 2, 1, 3], [bottom, 2, 1, 1, 4], [top, 2, 3, 6, 7], [top, 1, 2, 6, 8]])
	bottom.colours.load(files, graphics, 0)
	top.colours.load(files, graphics, 5)
	top.set_priority(0, 0)
	keep_digits(graphics, FIGURES)
	_add_rink()
	for index: int in Gen4AthleticsRun.TEAMS * Gen4Athletics.TEAM:
		add_athlete(index, [bottom] as Array[Gen4Surface], 1, 0, GIRTHS).look(Gen4Athlete.Way.RIGHT, Gen4Athlete.Pace.WALK)
	game = Gen4RelayRun.new(run.random, files.member(COURSES, run.random.next() % files.count(COURSES)), files.member(Gen4Athlete.NUMBERS, NUMBERS))
	for index: int in athletes.size():
		var one: Gen4Athlete = athletes[index]
		one.show(false)
		game.add(index / Gen4Athletics.TEAM, [star(index, Gen4Performance.Stat.POWER), star(index, Gen4Performance.Stat.STAMINA), star(index, Gen4Performance.Stat.SKILL), star(index, Gen4Performance.Stat.SPEED)] as Array[int],
			Vector2i(one.middle().y, one.circle().y), one.girth)
	for wall: Vector3i in game.obstacles:
		_walls.append(part(bottom, FIELD, Part.WALL + wall.z - 1, 0))
	for index: int in STARS:
		_stars.append(part(bottom, FIELD, Part.STAR, 0))
	_switch = part(bottom, FIELD, Part.SWITCH, 0, SWITCH, 1, true)
	refresh()


func _add_rink() -> void:
	var laps: Gen4Window = text_window(top, 0, LAPS_LINE)
	laps.colours(NAME_INK.x, NAME_INK.y, 0)
	laps.write(Gen4Font.of(data), data.gen4_text(TEXTS)[LAPS_TEXT])
	_bench = Gen4AthleticsBench.new(self, 3, RINK, Mark.SWEAT)
	part(top, RINK, Mark.CLOCK, 1, CLOCK, 3, true)
	for x: int in DIGITS:
		_figures.append(shared(Shared.DIGITS, Vector2i(x, CLOCK.y), 0, top))
		_figures[-1].visible = true
	_told = [part(bottom, FIELD, Part.LAPS, 0, Vector2i(0, TOLD_AT)), shared(Shared.FIGURES, Vector2i(0, TOLD_AT)), shared(Shared.FIGURES, Vector2i(0, TOLD_AT))]
	for team: int in Gen4AthleticsRun.TEAMS:
		var one := Seen.new()
		one.flash = part(bottom, FIELD, Part.FLASH, 0)
		one.dust = part(bottom, FIELD, Part.DUST, 0)
		one.sweat = part(bottom, FIELD, 0, 0)
		one.ball = part(bottom, FIELD, Part.BALL, 0)
		one.marks = [part(top, RINK, Mark.TEAM + team, 11 + team * 2, Vector2i.ZERO, 3, true), icon(run.teams[team]["mons"][0], Vector2i.ZERO, 4 + team * 2, 3),
			part(top, RINK, Mark.SWEAT, 3 + team * 2, Vector2i.ZERO, 3), part(top, RINK, Mark.BALL, 4 + team * 2, Vector2i.ZERO, 3)]
		_seen.append(one)


func pens() -> Array[Vector2i]:
	return [athletes[0].middle()]


# --- Playing ---------------------------------------------------------------------------------------------------------

func play(pad: Gen4Pad) -> bool:
	run.orders += int(pad.touched)
	var looked: int = game.pressed
	game.step(pad.touch)
	clock = game.clock
	if game.pressed != looked and game.pressed in [2, 4]:
		sound(Sound.SWITCH if game.pressed == 2 else Sound.GREY)
	for happened: Array in game.events:
		match happened[0]:
			Gen4RelayRun.Did.DASHED:
				run.did(happened[1], happened[2], Gen4AthleticsRun.Did.DASHED)
			Gen4RelayRun.Did.SPENT:
				run.did(happened[1], happened[2], Gen4AthleticsRun.Did.FAILED)
			Gen4RelayRun.Did.SWITCHED:
				run.did(happened[1], happened[2], Gen4AthleticsRun.Did.SWITCHED)
			Gen4RelayRun.Did.BUMPED:
				_show_bump(happened)
	return clock > 0


func halt() -> void: ## Nobody runs on, but what surrounds them stays in motion.
	pass


func _show_bump(row: Array) -> void:
	for team: int in [row[1], row[2]]:
		run.did(team, game.runners[team].mon, Gen4AthleticsRun.Did.TACKLED)
	var ahead: int = row[3].x - _own()
	var at := Vector2i(Gen4RelayRun.RUNS_AT + (ahead if absi(ahead) <= _lap() / 2 else ahead - signi(ahead) * _lap()), row[3].y)
	_stars[_star].visible = true
	_stars[_star].position = at
	_stars[_star].play(Part.STAR, true)
	_star = (_star + 1) % STARS
	if _heard(at.x):
		sound(Sound.BUMP)


func settle() -> void:
	scores[0] = game.runners[0].far()


func settle_rivals() -> void:
	for team: int in Gen4AthleticsRun.TEAMS:
		scores[team] = game.runners[team].far()
		for number: int in Gen4Athletics.TEAM:
			run.did(team, number, Gen4AthleticsRun.Did.SCORED, maxi(game.runners[team].mons[number].run / Gen4RelayRun.LAP, 0))


# --- As it is seen -----------------------------------------------------------------------------------------------------

func refresh() -> void:
	if clock > 0: ## The last step is not seen.
		_show_field()
	_tell_laps()


func _show_field() -> void:
	var own: int = _own()
	for number: int in 3:
		bottom.layer(number).scroll = Vector2i([own, own / 2, own * 2][number], 0)
	bottom.layer(0).fill(Rect2i(LINE_AT, 3, 2, 21), TRACK if own > AWAY_FROM.x and own < AWAY_FROM.y else LINE)
	var rows: Array[Array] = []
	for sprite: Gen4Sprite in _stars:
		sprite.visible = sprite.visible and not sprite.finished()
		rows.append([sprite, 14])
	for index: int in _walls.size():
		var wall: Vector3i = game.obstacles[index]
		var ahead: int = wall.x - own
		_walls[index].position = Vector2i(Gen4RelayRun.RUNS_AT + (ahead - signi(ahead) * _lap() if absi(ahead) >= _lap() * 3 / 4 else ahead), wall.y)
		_walls[index].visible = _walls[index].position.x >= NEAR.x and _walls[index].position.x <= NEAR.y
		rows.append([_walls[index], 600 if wall.z == Gen4RelayRun.ROUGH else ((160 - wall.y) / 8 + 1) * 30 + 3])
	for team: int in Gen4AthleticsRun.TEAMS:
		_show_team(team, rows)
	in_order(2, rows)
	_switch.play(Part.SWITCH + [0, 4, 1, 2, 3][game.pressed])
	_bench.tire(game.runners[0].mons.map(func(mon: Gen4RelayRun.Mon) -> bool: return mon.state == Gen4RelayRun.State.TIRED))
	_tell_time()


static func _lap() -> int:
	return Gen4RelayRun.LAP / Gen4Fixed.ONE


func _own() -> int:
	return game.runners[0].at.x / Gen4Fixed.ONE


static func _heard(x: int) -> bool:
	return x >= 0 and x < Gen4Surface.SIZE.x


func _show_team(team: int, rows: Array[Array]) -> void:
	var one: Gen4RelayRun.Runner = game.runners[team]
	var seen: Seen = _seen[team]
	var at: Vector2i = one.at / Gen4Fixed.ONE
	seen.x = Gen4RelayRun.RUNS_AT + at.x - _own()
	if _own() > 724 and at.x < 300:
		seen.x += _lap()
	elif _own() < 100 and at.x > 924:
		seen.x -= _lap()
	if one.mon != seen.mon:
		athletes[team * Gen4Athletics.TEAM + seen.mon].show(false)
		seen.mon = one.mon
		_show_icon(team)
	var athlete: Gen4Athlete = athletes[team * Gen4Athletics.TEAM + one.mon]
	athlete.stand(Vector2i(seen.x, at.y))
	_show_swap(team, athlete)
	athlete.show(one.swapping == 0 and seen.x >= NEAR.x and seen.x <= NEAR.y)
	_show_state(one, seen, athlete)
	_show_mark(one, seen)
	var order: int = maxi(Gen4RelayRun.BOTTOM / Gen4Fixed.ONE - at.y, 0) / 8 * 30 + (4 if team == 0 else 7)
	rows.append_array([[seen.flash, order], [seen.dust, order + 1], [seen.sweat, order + 1], [seen.ball, order + 2], [athlete.picture.parts[0], order + 2],
		[athlete.ring.parts[0], order + 2 + Gen4Athlete.BELOW], [athlete.shadow.parts[0], order + 2 + Gen4Athlete.BELOW * 2]])


func _show_icon(team: int) -> void:
	var mon: Dictionary = run.teams[team]["mons"][_seen[team].mon]
	_seen[team].marks[1].change_cells(Gen4Pics.icon(data, mon["species"], mon["form"]))
	_seen[team].marks[1].row = Gen4Pics.icon_row(data, mon["species"], mon["form"])


func _show_swap(team: int, athlete: Gen4Athlete) -> void: ## `ov96_021FEECC`: a ball goes up, and one comes down.
	var seen: Seen = _seen[team]
	var middle: Vector2i = athlete.middle()
	var steps: int = game.runners[team].swapping
	var since: int = steps - Gen4RelayRun.AWAY[team] - 1
	seen.flash.position = middle
	if steps == seen.swapping:
		return
	seen.swapping = steps
	seen.ball.visible = steps > 0
	seen.ball.position.x = middle.x
	if steps <= 1:
		seen.flash.visible = true
		seen.flash.play(Part.FLASH, true)
		seen.ball.position = middle
		_sound_at(middle.x, Sound.CALLED if steps == 1 else Sound.THERE)
	elif since < 0:
		seen.ball.position.y -= FALL if steps <= FALLS + 1 else 0
		if team == 0 and steps > FALLS + 1 and steps < Gen4RelayRun.AWAY[0]:
			_bench.step(seen.mon)
	elif since == 0:
		seen.ball.position = middle - Vector2i(0, FALL * FALLS)
		_sound_at(middle.x, Sound.COMES)
	else:
		seen.ball.position.y = middle.y if since > FALLS else seen.ball.position.y + FALL


func _sound_at(x: int, id: Sound) -> void:
	if _heard(x):
		sound(id)


func _show_state(one: Gen4RelayRun.Runner, seen: Seen, athlete: Gen4Athlete) -> void:
	var state: Gen4RelayRun.State = one.one().state
	var fast: bool = one.gait >= Gen4RelayRun.Gait.FAST and one.swapping == 0
	if fast and not seen.dust.visible:
		_sound_at(seen.x, Sound.DASH)
	seen.dust.visible = fast
	if fast and one.gait != seen.gait:
		seen.dust.play(Part.DUST + one.gait - Gen4RelayRun.Gait.FAST, true)
	seen.gait = one.gait
	seen.dust.position = Vector2i(seen.x, athlete.ground.y - DUST_UP)
	var shown: bool = one.swapping == 0 and state != Gen4RelayRun.State.FRESH
	var begins: bool = shown and state != seen.state
	seen.sweat.visible = shown and (begins or seen.sweat.visible or state == Gen4RelayRun.State.TIRED)
	if shown:
		seen.sweat.play(Part.SWEAT + state - 1, begins and state == Gen4RelayRun.State.SPENT)
	seen.marks[2].visible = shown and (begins or seen.marks[2].visible)
	if begins:
		seen.marks[2].play(Mark.SWEAT + state - 1, true)
	seen.state = state
	seen.sweat.position = Vector2i(seen.x, athlete.ground.y - SWEAT_UP[run.member(athlete.mon)[8]])
	if state != Gen4RelayRun.State.SPENT:
		athlete.look(Gen4Athlete.Way.RIGHT, Gen4Athlete.Pace.DASH if fast else Gen4Athlete.Pace.WALK)
	elif one.swapping == 0:
		athlete.look(Gen4Athlete.Way.RIGHT, Gen4Athlete.Pace.SPIN)
		if not playing(&"effect"):
			_sound_at(seen.x, Sound.SPENT)


func _show_mark(one: Gen4RelayRun.Runner, seen: Seen) -> void:
	var turned: float = TAU * (one.at.x / Gen4Fixed.ONE % _lap()) / _lap()
	for mark: Gen4Sprite in seen.marks:
		mark.position = Vector2i(RINK_MIDDLE + Vector2(sin(turned), cos(turned)) * RINK_ROUND)
	seen.marks[1].visible = one.swapping == 0
	seen.marks[3].visible = one.swapping > 0


func _tell_time() -> void:
	var seconds: int = clock / SECOND
	var shown: Array[int] = [seconds / 60 + 1, COLON, seconds % 60 / 10 + 1, seconds % 10 + 1, POINT, clock % SECOND * 10 / SECOND + 1]
	for place: int in shown.size():
		_figures[place].play(shown[place])
	var one: Gen4RelayRun.Runner = game.runners[0]
	var laps: Array[int] = [one.laps / 10, one.laps % 10, 0 if one.behind else _own() * 10 / _lap()]
	for place: int in laps.size():
		show_figure(top.layer(1), Vector2i(LAPS_AT[place], LAPS_ROW), laps[place])


func _tell_laps() -> void: ## `ov96_021FFC34`
	var laps: int = game.runners[0].laps
	_told_for -= 1
	if laps > _most:
		_most = laps
		_told_for = TOLD_FOR
		sound(Sound.LAP)
		var text: String = str(laps)
		var columns: Array = TOLD[text.length() - 1]
		for place: int in columns.size():
			_told[place].position.x = columns[place]
			if place > 0:
				_told[place].play(int(text[place - 1]) + 1)
	for place: int in _told.size():
		_told[place].visible = _told_for > 0 and place < TOLD[str(_most).length() - 1].size()
