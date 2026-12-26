class_name Gen4AthleticsCeremonyPage
extends Gen4AthleticsHostPage

## The opening of a Pokéathlon, where the teams are presented, and its closing, where the points are added up and
## the medal is given (`ov96_021EB6C8` to `ov96_021EE324`).

const BOARD: Array[int] = [13, 14, 15, 12] ## Characters, cells, sequences and colours.
const FACE: Array[int] = [20, 21, 22]
const MEDALS: int = 28
const MEDAL_COLOURS: int = 23
const MEDAL: Array[int] = [33, 34] ## Cells and sequences.
const ACROSS: int = 64 ## From a team to the next.
const FIRST_X: int = 32
const TRAINER_Y: int = 136
const ANNOUNCER_AT := Vector2i(128, 112)
const BOARD_Y: int = 72
const RISE: int = 20 ## Points a board goes up a pixel for.
const MON_DOWN: int = 48
const OUT_OF_STEP: int = 3 ## How much farther each is in its motion than the one before.
const MEDAL_AT := Vector2i(128, 56)
const FACES_AT := Vector2i(48, 112)
const FACES_ACROSS: int = 80
const BAND: int = 1
const POSE_FOR: int = 60
const WHITE_FOR: int = 5
const COUNT_FOR: int = 31 ## From the boards' rest to the next event.
enum Says { WELCOME, TEAM, READY, GREAT, CHALLENGE, CHALLENGE_POINTS, PRIZES, FLAWLESS, FLAWLESS_ONE, FLAWLESS_NONE, DONE, SCORER, SCORER_ONE, EFFORT = 14, EFFORT_KINDS, EFFORT_ONE = 20, EFFORT_DONE, EVENTS, EVENT, TIE, WINNER_POINTS, WINNER, MEDAL, RECORD = 29, DID_WELL, GOODBYE, BOASTS }
enum Prize { FLAWLESS = 10, SCORER = 20, EFFORT = 10 }
enum Heard { FLASH = 0x8DC, LOUD, WON = 0x8E0, CROWD = 0x8E2, BOARD, DRUMS = 0x6EE }
enum Music { OPENING = 0x46F, CLOSING = 0x474, WINNER = 0x476 }
const LOUD_FROM: int = 5
const PITCHES: Array[int] = [-64, -32, 0, 32, 64, 96, -32, -16, 0, 16, 32, 48, 64] ## By how loud the crowd is.
const LINES: int = 311 ## What the opponents say.
const FAMES: Array[int] = [11, 26, 51, 101, 201, 501, 1001, 2001, 5001, 10001, 20001, 50001]
const BOAST_LEVELS: Array[int] = [3, 6, 11]
const BOASTS: Array = [ ## Each counter the player may boast of, and what it counts for.
	[1, 8], [2, 6], [3, 3], [17, 15], [27, 6], [4, 18], [5, 3000], [6, 240], [7, 360], [8, 960], [9, 480], [10, 12], [11, 900], [12, 36], [14, 6], [15, 3], [16, 3],
	[18, 2], [19, 2], [20, 2], [21, 2], [22, 2], [23, 2], [24, 2], [25, 2], [26, 2], [27, 2], [13, 9], [28, 120],
]

var closing: bool
var _book: Gen4Athletics
var _trainers: Array[Gen4Sprite] = []
var _athletes: Array[Gen4Athlete] = []
var _boards: Array[Array] = [] ## A frame and three figures by team.
var _shown: Array[int] = [0, 0, 0, 0]
var _posing: bool = false
var _confetti: Gen4AthleticsConfetti


func _init(game_state: Gen4State, of: Gen4AthleticsRun, at_end: bool) -> void:
	super(game_state, of)
	closing = at_end
	_book = Gen4Athletics.new(state)
	for row: Array in [[top, PAINTED_LAYER, 1, 4, 3], [bottom, PAINTED_LAYER, 3, 6, 3]]:
		var screen: Gen4Surface = row[0]
		screen.colours.load(files, GRAPHICS, 0)
		screen.layer(row[1]).load_tiles(files, GRAPHICS, row[2])
		screen.layer(row[1]).load_map(files, GRAPHICS, row[3])
		screen.set_priority(row[1], row[4])
	bottom.set_priority(BAND, 0)
	person(ANNOUNCER, Pose.FACING, ANNOUNCER_AT, top)
	var board: Gen4Cells = Gen4Cells.open(files, GRAPHICS, BOARD[0], BOARD[1], BOARD[2])
	top.sprite_colours.load(files, GRAPHICS, BOARD[3])
	for team: int in TEAMS:
		_trainers.append(person(trainer(team), Pose.AWAY, Vector2i(FIRST_X + team * ACROSS, TRAINER_Y), top))
		var place := Vector2i(FIRST_X + team * ACROSS, BOARD_Y)
		var parts: Array = [top.sprite(board, 0, place, 1, 2)]
		(parts[0] as Gen4Sprite).row = team
		for figure: int in 3:
			parts.append(top.sprite(board, 1, place + Vector2i(16 * (figure - 1), 0), 1, 1))
		_boards.append(parts)
		for which: int in Gen4Athletics.TEAM:
			var athlete := Gen4Athlete.new(data, [bottom] as Array[Gen4Surface], run, team, which, 1, 0)
			athlete.add_ring([bottom] as Array[Gen4Surface], 1, 0)
			athlete.stand(Vector2i(FIRST_X + team * ACROSS, (which + 1) * MON_DOWN))
			_athletes.append(athlete)
		_rest(team, team * Gen4Athletics.TEAM)


func _play() -> void:
	if closing:
		await _close_games()
	else:
		await _open_games()


func step(now: Gen4Pad) -> void:
	_step_boards()
	if _confetti != null:
		_confetti.step()
	super(now)


func _team(slot: int, team: int, more: Dictionary = {}) -> Dictionary:
	return more.merged({slot: run.teams[team]["name"]})


# --- The opening -----------------------------------------------------------------------------------------------------------

func _open_games() -> void: ## `ov96_021EB730`
	music(Music.OPENING)
	fade(DARK, 0, 6, 1, Callable(), [top])
	await lit()
	await tell(Says.WELCOME, {0: words(Gen4AthleticsPage.NAMES_BANK, run.course)})
	sound(Heard.FLASH)
	top.brightness = WHITE
	bottom.brightness = WHITE
	await wait(WHITE_FOR)
	fade(WHITE, 0, 24)
	await lit()
	for team: int in TEAMS:
		await _present(team)
	await tell(Says.READY)
	sound(Heard.LOUD)
	sounds.append({"kind": "fade_out_music", "frames": 90})
	leave({}, WHITE, 90)


func _present(team: int) -> void:
	var loud: int = _loudness(team)
	if team == 0:
		await _boast()
	else:
		await tell_line(words(LINES, int(run.teams[team]["line"])))
	turn(_trainers[team], team, true)
	_trainers[team].play(1, true)
	sounds.append({"kind": "sound", "id": Heard.FLASH if loud < LOUD_FROM else Heard.LOUD, "pitch": PITCHES[loud]})
	_pose(range(team * Gen4Athletics.TEAM, (team + 1) * Gen4Athletics.TEAM), team)
	await tell(Says.TEAM, _team(0, team, {1: mon_name(Vector2i(team, 0)), 2: mon_name(Vector2i(team, 1)), 3: mon_name(Vector2i(team, 2))}))
	while _posing:
		await stepped


func _boast() -> void: ## `ov96_021EE0AC`: of what the player did the most of, for what is usual.
	var marks: Array = BOASTS.map(func(row: Array) -> int: return _counted(row[0]) / int(row[1]) + run.random.next() % 3)
	var best: Array = range(marks.size()).filter(func(index: int) -> bool: return marks[index] == marks.max())
	var chosen: int = best[run.random.next() % best.size()]
	var level: int = BOAST_LEVELS.filter(func(from: int) -> bool: return int(marks[chosen]) >= from).size()
	await tell(Says.BOASTS + chosen * (BOAST_LEVELS.size() + 1) + level, {1: str(_counted(BOASTS[chosen][0]))})


func _counted(number: int) -> int:
	return _book.counter(number)


func _loudness(team: int) -> int:
	if team == 0:
		return FAMES.filter(func(from: int) -> bool: return _counted(Gen4Athletics.Counter.FAME) >= from).size()
	var held: int = 0
	for stars: Array in run.teams[team]["stars"]:
		held += stars.reduce(func(sum: int, lit_stars: int) -> int: return sum + lit_stars, 0) + 5
	return clampi(held / 3 - 8, 0, PITCHES.size() - 1)


func _pose(whom: Array, team: int = -1) -> void: ## They turn round to be seen; [param team] is the one whose trainer does as well.
	_posing = true
	for index: int in whom:
		_athletes[index].look(Gen4Athlete.Way.DOWN, Gen4Athlete.Pace.CHEER)
	await wait(POSE_FOR)
	while playing(&"cry"):
		await stepped
	if team >= 0:
		turn(_trainers[team], team, false)
	_rest(int(whom[0]) / Gen4Athletics.TEAM)
	_posing = false


func _rest(team: int, after: int = 0) -> void:
	for which: int in Gen4Athletics.TEAM:
		var athlete: Gen4Athlete = _athletes[team * Gen4Athletics.TEAM + which]
		if athlete.pace == Gen4Athlete.Pace.CHEER or athlete.way != Gen4Athlete.Way.UP:
			athlete.look(Gen4Athlete.Way.UP, Gen4Athlete.Pace.WALK)
			athlete.picture.parts[0].advance((after + which) * OUT_OF_STEP)


# --- The closing -----------------------------------------------------------------------------------------------------------

func _close_games() -> void: ## `ov96_021EBB64`
	music(Music.CLOSING)
	fade(DARK, 0)
	await lit()
	await tell(Says.GREAT)
	await tell(Says.CHALLENGE)
	for team: int in TEAMS:
		run.award(team, run.challenge(team))
	for team: int in TEAMS:
		await tell(Says.CHALLENGE_POINTS, _team(0, team, {1: str(run.challenge(team))}))
	await tell(Says.PRIZES)
	await _give_prizes()
	sounds.append({"kind": "fade_out_music", "frames": 16})
	sound(Heard.DRUMS)
	await tell(Says.EVENTS)
	for index: int in run.results.size():
		await _boards_still()
		for team: int in TEAMS:
			run.award(team, run.results[index]["points"][team])
		await tell(Says.EVENT, {0: str(index + 1)})
	await _boards_still()
	await _name_winner()
	sounds.append({"kind": "fade_out_music", "frames": 30})
	leave({}, WHITE, 30)


func _give_prizes() -> void:
	var kind: int = run.effort()
	var won: Array[Vector2i] = run.flawless()
	await tell(Says.FLAWLESS_NONE if won.is_empty() else Says.FLAWLESS)
	if not won.is_empty():
		await _give(won, Says.FLAWLESS_ONE, Prize.FLAWLESS)
		await tell(Says.DONE)
	await tell(Says.SCORER)
	await _give(run.foremost(Gen4AthleticsRun.Did.SCORED), Says.SCORER_ONE, Prize.SCORER)
	await tell(Says.DONE)
	if kind != Gen4AthleticsRun.NO_EFFORT:
		await tell(Says.EFFORT)
		await tell(Says.EFFORT_KINDS + kind)
		await _give(run.foremost(Gen4AthleticsRun.EFFORTS[kind]), Says.EFFORT_ONE, Prize.EFFORT)
		await tell(Says.EFFORT_DONE)


func _give(whom: Array[Vector2i], entry: Says, points: int) -> void: ## `ov96_021EDDA4`
	for who: Vector2i in whom:
		var mon: Dictionary = run.teams[who.x]["mons"][who.y]
		run.prize(who.x, points)
		sounds.append({"kind": "cry", "species": int(mon["species"]), "form": int(mon["form"]), "delay": 0})
		_pose([who.x * Gen4Athletics.TEAM + who.y])
		await tell(entry, _team(0, who.x, {1: mon_name(who)}))
		while _posing:
			await stepped


func _boards_still() -> void:
	while _shown != run.totals:
		await stepped
	await wait(COUNT_FOR)


func _name_winner() -> void:
	var is_tied: bool = run.tied()
	run.decide()
	if is_tied:
		await tell(Says.TIE)
	await tell(Says.WINNER_POINTS, {0: str(run.totals[run.winner])})
	_show_winner()
	await tell(Says.WINNER, _team(0, run.winner))
	var medal: Gen4Sprite = bottom.sprite(Gen4Cells.open(files, GRAPHICS, MEDALS + run.course, MEDAL[0], MEDAL[1]).one_row(), 0, MEDAL_AT, 0, 2)
	medal.palette = Gen4Palette.new()
	medal.palette.load(files, GRAPHICS, MEDAL_COLOURS + run.course)
	medal.speed = Gen4Sprite.SPEED
	await tell(Says.MEDAL, _team(0, run.winner, {1: words(Gen4AthleticsPage.NAMES_BANK, Gen4AthleticsPage.FIRST_MEDAL + run.course)}))
	var course: String = words(Gen4AthleticsPage.NAMES_BANK, run.course)
	if run.is_record(_book):
		await tell(Says.RECORD, _team(0, 0, {1: course}))
	elif run.winner != 0:
		await tell(Says.DID_WELL, {0: course})
	sounds.append({"kind": "stop_sound", "id": Heard.CROWD})
	await tell(Says.GOODBYE)


func _show_winner() -> void:
	bottom.layer(BAND).load_tiles(files, GRAPHICS, 3)
	bottom.layer(BAND).load_map(files, GRAPHICS, 7)
	for index: int in _athletes.size():
		_athletes[index].show(index % Gen4Athletics.TEAM == 0)
	for which: int in Gen4Athletics.TEAM:
		var mon: Dictionary = run.teams[run.winner]["mons"][which]
		var picture: Array = Gen4Pics.of(data, int(mon["species"]), Gen4Mon.gender(data, mon), Gen4Pics.Face.FRONT, Gen4Mon.is_shiny(mon), int(mon["form"]), int(mon["personality"]))
		var sprite: Gen4Sprite = bottom.sprite(picture[0], 0, FACES_AT + Vector2i(which * FACES_ACROSS, 0), 0, 1)
		sprite.playing = false
		sprite.palette = Gen4Palette.new(Gen4Palette.ROW)
		sprite.palette.put(picture[1])
	_confetti = Gen4AthleticsConfetti.new(self, run.random)
	turn(_trainers[run.winner], run.winner, true)
	_trainers[run.winner].play(1, true)
	sounds.append({"kind": "stop_sound", "id": Heard.DRUMS})
	sound(Heard.CROWD)
	sound(Heard.WON)
	music(Music.WINNER)


func _step_boards() -> void: ## `ov96_021ECD24`: a point a step.
	for team: int in TEAMS:
		if _shown[team] >= run.totals[team] or not closing:
			continue
		_shown[team] += 1
		if not playing(&"effect"):
			sound(Heard.BOARD)
		var figures: String = "%03d" % _shown[team]
		for figure: int in figures.length():
			(_boards[team][figure + 1] as Gen4Sprite).play(int(figures[figure]) + 1)
		if _shown[team] % RISE == 0:
			for part: Gen4Sprite in _boards[team]:
				part.position.y -= 1
