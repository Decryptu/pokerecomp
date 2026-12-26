class_name Gen4HurdleDashPage
extends Gen4AthleticsEvent

## Hurdle Dash as it is seen. The rules are [Gen4HurdleDash]'s.

const COURSES: StringName = &"a/2/2/6"
const NUMBERS: int = 0 ## Of [constant Gen4Athlete.NUMBERS],
const GIRTHS: int = 10
const HURDLE: Array[int] = [9, 8, 7, 6] ## Characters, cells, sequences, colours: one that stands,
const FELLED: Array[int] = [12, 11, 10, 6] ## one that falls,
const JUMPS: Array[int] = [16, 15, 14, 13] ## what a jump leaves,
const TRAILS: Array[int] = [20, 19, 18, 17] ## what is behind a fast one,
const RANKS: Array[int] = [28, 27, 26, 25]
const DUSTS: Array[int] = [32, 31, 30, 29] ## and the clock's face.
const BAR: Array[int] = [24, 23, 22, 21]
const FARTHER: int = 272 ## Rows between the screens' tops.
const LANES: Array[int] = [48, 128, 208]
const RUNS_AT: int = 120
const REACH := Rect2i(-23, 89, 47, 79) ## Of the pen, about a lane.
const TOP_SCROLL: int = 48
const MARKS: Array[Array] = [[0x70, 2, 3, 0x402], [0xE58, 0x60, 0x61, 0x62], [0x1058, 2, 3, 0x402]] ## Pixels run when a line comes or goes out of sight, and the tiles of what is put there.
const LEAPS_AT: int = 136
const RANK_AT: int = 156
const ARRIVED_AT: int = 40
const FIRST_RANKS: int = 149 ## Steps before the ranks are told,
const RANKS_EVERY: int = 30 ## and between two tellings.
const LARGE_FOR: int = 5
const CLOCK := Vector2i(160, 184)
const DIGITS: Array[int] = [176, 184, 200, 216, 224, 240]
const COLON: int = 12
const POINT: int = 11
const WAIT: int = 90 ## Steps after all is told.
const BEGUN: int = 30 ## How far the athletes' motion is as the page begins.
const DUSTS_OF: int = 5 ## Each lane.
const TURNS: Array[Gen4Athlete.Way] = [Gen4Athlete.Way.LEFT, Gen4Athlete.Way.DOWN, Gen4Athlete.Way.RIGHT, Gen4Athlete.Way.UP]
const PACES: Array[Gen4Athlete.Pace] = [Gen4Athlete.Pace.WALK, Gen4Athlete.Pace.RUN, Gen4Athlete.Pace.RUN, Gen4Athlete.Pace.RUN, Gen4Athlete.Pace.DASH]
enum Icon { TEAM = 12, RANK = 16 } ## Sequences of BAR.
enum Sound { JUMP = 0x60A, DIG = 0x8AA, LAND = 0x8A8, FELLED = 0x8A5, ARRIVED = 0x8AB, RIVAL = 0x8A1 }
const DASHES: Array[int] = [0, 0x8A6, 0x8A7, 0x8A7, 0x8A9] ## What is heard, by how many,
const HEARD: Dictionary[int, int] = {Gen4HurdleDash.Did.DUG: Sound.DIG, Gen4HurdleDash.Did.ROSE: Sound.DIG, Gen4HurdleDash.Did.LANDED: Sound.LAND, Gen4HurdleDash.Did.FELLED: Sound.FELLED}
const ADDED: Dictionary[int, int] = {Gen4HurdleDash.Did.JUMPED: Gen4AthleticsRun.Did.JUMPED, Gen4HurdleDash.Did.JUMPED_ON: Gen4AthleticsRun.Did.JUMPED, Gen4HurdleDash.Did.DASHED: Gen4AthleticsRun.Did.DASHED, Gen4HurdleDash.Did.FELL: Gen4AthleticsRun.Did.FAILED}
const TRAIL: Array[int] = [0, 1, 1, 1, 2] ## and what is seen.

var game: Gen4HurdleDash
var _standing: Array[Gen4TallSprite] = [] ## Four of each lane.
var _felled: Array[Gen4TallSprite] = []
var _leaps: Array[Gen4Sprite] = []
var _trails: Array[Gen4Sprite] = []
var _ranks: Array[Gen4TallSprite] = []
var _large: Array[int] = [0, 0, 0] ## Steps a new rank is larger for.
var _dusts: Array[Gen4Sprite] = []
var _bar: Array[Array] = [] ## Of each athlete: picture, team, rank.
var _figures: Array[Gen4Sprite] = []
var _marked: Array[int] = [0, 0, 0]
var _told_in: int = FIRST_RANKS
var _before: Array = [] ## The ranks a step ago, which are those told: they go through what the consoles share.
var _over: int = 0


func dress() -> void:
	graphics = &"a/1/5/6"
	for screen: Gen4Surface in [top, bottom]:
		screen.colours.load(files, graphics, 0, 0, 1)
		for number: int in LANES.size() + int(screen == top):
			var layer: Gen4Layer = screen.layer(number)
			layer.load_tiles(files, graphics, 1)
			if number < LANES.size():
				layer.resize(32, 64)
			layer.load_map(files, graphics, 2 + number)
			screen.set_priority(number, (number + 1) % 4)
	game = Gen4HurdleDash.new(run.random, files.member(COURSES, run.random.next() % files.count(COURSES)), files.member(&"table/athletic_hurdles"), files.member(Gen4Athlete.NUMBERS, NUMBERS))
	_add_athletes()
	_add_sprites()
	_add_bar()
	_show_lanes()
	for athlete: Gen4Athlete in athletes:
		athlete.picture.parts[0].advance(BEGUN)
	refresh()


func _add_athletes() -> void:
	for index: int in Gen4AthleticsRun.TEAMS * Gen4Athletics.TEAM:
		var stars: Array = [Gen4Performance.Stat.SPEED, Gen4Performance.Stat.SKILL, Gen4Performance.Stat.JUMP].map(func(stat: Gen4Performance.Stat) -> int: return star(index, stat))
		if index >= Gen4Athletics.TEAM:
			game.add(stars[0], stars[1], stars[2])
			continue
		var one: Gen4Athlete = add_athlete(index, [bottom] as Array[Gen4Surface], 1, 4, GIRTHS)
		one.stand(Vector2i(LANES[index], RUNS_AT))
		game.add(stars[0], stars[1], stars[2], one.body, one.girth)


func _add_sprites() -> void:
	for lane: int in LANES.size():
		for slot: int in Gen4HurdleDash.HURDLES:
			for sheet: Array[int] in [HURDLE, FELLED]:
				var one: Gen4TallSprite = tall(sheet, 0, Vector2i.ZERO, 1, 28 if sheet == HURDLE else 27)
				one.under = FARTHER
				(_standing if sheet == HURDLE else _felled).append(one)
		for index: int in DUSTS_OF:
			_dusts.append(part(bottom, DUSTS, 1, 5))
		_leaps.append(part(bottom, JUMPS, 0, 3, Vector2i(LANES[lane], LEAPS_AT)))
		_trails.append(part(bottom, TRAILS, 0, 2, Vector2i(LANES[lane], RUNS_AT), 1, true))
		_ranks.append(Gen4TallSprite.new([bottom] as Array[Gen4Surface], cells(RANKS), 0, Vector2i(LANES[lane], RANK_AT), 1, 4))
		_ranks[lane].dress(colours(RANKS[3]))
		_ranks[lane].visible = false
	part(bottom, DUSTS, 0, 1, CLOCK, 1, true)
	for x: int in DIGITS:
		_figures.append(shared(Shared.DIGITS, Vector2i(x, CLOCK.y), 0))
		_figures[-1].visible = true


func _add_bar() -> void:
	for index: int in Gen4AthleticsRun.TEAMS * Gen4Athletics.TEAM:
		var team: int = index / Gen4Athletics.TEAM
		var mon: Dictionary = run.teams[team]["mons"][index % Gen4Athletics.TEAM]
		var at := Vector2i(16 + index * 32, 14)
		var picture: Gen4Sprite = icon(mon, at, 2)
		picture.visible = false
		_bar.append([picture, part(top, BAR, Icon.TEAM + team, 3, at, 0), part(top, BAR, Icon.RANK + mini(index, 7), 1, at, 0, true)])


func pens() -> Array[Vector2i]:
	return [athletes[0].ground, athletes[1].ground, athletes[2].ground]


# --- Playing ---------------------------------------------------------------------------------------------------------

func play(pad: Gen4Pad) -> bool:
	run.orders += int(pad.touched)
	var lane: int = -1
	if pad.touched:
		lane = LANES.find_custom(func(x: int) -> bool: return Rect2i(REACH.position + Vector2i(x, 0), REACH.size).has_point(pad.touch))
	_run_on(lane)
	return not game.arrived()


func halt() -> void:
	pass


func after(pad: Gen4Pad) -> bool: ## The three run out, and the others may still arrive.
	run.orders += int(pad.touched)
	if _over == 0:
		_run_on(-1)
	if _over > 0 or all_told() and game.stopped():
		_over += 1
	return _over > WAIT


func _run_on(lane: int) -> void: ## The backgrounds scroll and sounds are heard at once, and sprites follow a step later.
	if game.elapsed > 0:
		_show_step()
	game.step(lane)
	for happened: Array in game.events:
		_hear(happened)


func settle() -> void:
	scores[0] = game.score(0)


func settle_rivals() -> void:
	for team: int in range(1, Gen4AthleticsRun.TEAMS):
		scores[team] = game.score(team)


func _hear(row: Array) -> void:
	var index: int = row[1]
	var own: bool = index < LANES.size()
	var heard: int = HEARD.get(row[0], 0)
	match row[0]:
		Gen4HurdleDash.Did.JUMPED:
			heard = Sound.JUMP if own else 0
		Gen4HurdleDash.Did.DASHED:
			heard = DASHES[int(row[2])] if own else 0
		Gen4HurdleDash.Did.ARRIVED:
			heard = Sound.ARRIVED if own else Sound.RIVAL
	if heard != 0:
		sound(heard)
	if ADDED.has(row[0]):
		run.did(index / Gen4Athletics.TEAM, index % Gen4Athletics.TEAM, ADDED[row[0]])


func _show_step() -> void:
	for happened: Array in game.events:
		if int(happened[1]) < LANES.size():
			_show_event(happened)
	for index: int in _dusts.size():
		_dusts[index].position.y += game.runners[index / DUSTS_OF].went
		_dusts[index].visible = _dusts[index].visible and not _dusts[index].finished()
	_told_in -= 1
	if _told_in <= 0:
		_told_in = RANKS_EVERY
		_tell_ranks(_before)
	_before = game.ranks()
	_show_lanes()


func _show_event(row: Array) -> void:
	var lane: int = row[1]
	match row[0]:
		Gen4HurdleDash.Did.JUMPED:
			_show_leap(lane, int(not row[2]))
		Gen4HurdleDash.Did.DUG:
			_show_leap(lane, 1)
		Gen4HurdleDash.Did.FELLED:
			_felled[lane * Gen4HurdleDash.HURDLES + int(row[2])].play(1, true)
		Gen4HurdleDash.Did.DUSTED:
			_show_dust(lane, int(row[2]))
		Gen4HurdleDash.Did.ARRIVED:
			_told_in = 0


func _show_dust(lane: int, aside: int) -> void:
	for dust: Gen4Sprite in _dusts.slice(lane * DUSTS_OF, (lane + 1) * DUSTS_OF):
		if not dust.visible:
			dust.visible = true
			dust.position = Vector2i(LANES[lane] + aside, RUNS_AT)
			dust.play(1, true)
			return


func _show_leap(lane: int, sequence: int) -> void:
	_leaps[lane].visible = true
	_leaps[lane].play(sequence, true)


func _tell_ranks(ranks: Array) -> void: ## `ov96_021FB0F4`
	var order: Array = range(ranks.size())
	order.sort_custom(func(one: int, other: int) -> bool: return ranks[one] < ranks[other] or ranks[one] == ranks[other] and one < other)
	for place: int in order.size():
		var index: int = order[place]
		for shown: Gen4Sprite in _bar[index]:
			shown.visible = true
			shown.position.x = 16 + 32 * place
		(_bar[index][2] as Gen4Sprite).play(Icon.RANK + mini(ranks[index], 8) - 1)
	for lane: int in LANES.size():
		var told: Gen4TallSprite = _ranks[lane]
		if game.runners[lane].arrived >= 0:
			told.at.y = ARRIVED_AT
			told.play(int(ranks[lane]) + 11)
		elif not told.visible or told.parts[0].sequence != int(ranks[lane]) - 1:
			_large[lane] = LARGE_FOR
			told.play(int(ranks[lane]) - 1)
		told.visible = true


# --- As it is seen -----------------------------------------------------------------------------------------------------

func refresh() -> void:
	for lane: int in LANES.size():
		var far: int = game.runners[lane].far
		_mark(lane, far)
		top.layer(lane).scroll = Vector2i(0, posmod(TOP_SCROLL - far, 512))
		bottom.layer(lane).scroll = Vector2i(0, posmod(TOP_SCROLL + FARTHER - far, 512))


func _show_lanes() -> void:
	var seconds: int = game.clock / SECOND
	var shown: Array[int] = [seconds / 60 + 1, COLON, seconds % 60 / 10 + 1, seconds % 10 + 1, POINT, game.clock % SECOND * 10 / SECOND + 1]
	for place: int in shown.size():
		_figures[place].play(shown[place])
	for lane: int in LANES.size():
		var one: Gen4HurdleDash.Runner = game.runners[lane]
		for slot: int in one.hurdles.size():
			var hurdle: Gen4HurdleDash.Hurdle = one.hurdles[slot]
			for sheet: Array[Gen4TallSprite] in [_standing, _felled]:
				var seen: Gen4TallSprite = sheet[lane * Gen4HurdleDash.HURDLES + slot]
				seen.at = Vector2i(LANES[lane], hurdle.row)
				seen.visible = hurdle.row < Gen4HurdleDash.GONE and hurdle.stands == (sheet == _standing)
		_show_runner(lane, one)
		_large[lane] = maxi(_large[lane] - 1, 0)
		_ranks[lane].scale = Vector2.ONE * (1.0 + _large[lane] / 10.0)


func _mark(lane: int, far: int) -> void: ## `ov96_021FAB24`: where it began, then where it ends.
	if _marked[lane] >= MARKS.size() or far < int(MARKS[_marked[lane]][0]):
		return
	var tiles: Array = MARKS[_marked[lane]]
	_marked[lane] += 1
	var row: int = posmod(62 - (far - 16) / 8, 64)
	for screen: Gen4Surface in [top, bottom]:
		for cell: int in 16:
			var across: int = cell % 8
			screen.layer(lane).put_entry(lane * 10 + 2 + across, row + cell / 8, tiles[1 if across == 0 else 3 if across == 7 else 2])


func _show_runner(lane: int, one: Gen4HurdleDash.Runner) -> void:
	var picture: Gen4Athlete = athletes[lane]
	if one.state != Gen4HurdleDash.State.FALLEN:
		picture.look(Gen4Athlete.Way.UP, PACES[one.dashes])
	elif one.steps > 0:
		picture.look(TURNS[(one.steps - 1) / Gen4HurdleDash.TURNS_EVERY % TURNS.size()], Gen4Athlete.Pace.WALK)
	picture.stretch(Vector2.ONE * one.size, picture.half)
	picture.stand(picture.ground, 0 if one.digs() else one.up)
	if one.digs():
		picture.picture.at -= Vector2i(0, one.up)
	picture.picture.visible = not (one.digs() and one.state == Gen4HurdleDash.State.JUMPING and one.part == Gen4HurdleDash.Part.OVER)
	_trails[lane].position.y = picture.ground.y - one.up + picture.sunk - picture.half * 2
	_trails[lane].play(TRAIL[one.dashes])
