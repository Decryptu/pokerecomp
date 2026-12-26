class_name Gen4DiscCatchPage
extends Gen4AthleticsEvent

## Disc Catch as it is seen. The rules are [Gen4DiscCatch]'s.

const DISC: Array[int] = [18, 17, 16, 15] ## Characters, cells, sequences, colours: the discs,
const BOARD: Array[int] = [26, 25, 24, 23] ## what the top screen tells,
const EFFECTS: Array[int] = [22, 21, 20, 19] ## and points and clouds.
enum Flying { DISC, SHADOW, FAR_SHADOW }
enum Look { FLAG = 0, WAVE = 4, CLOCK = 8, DIGIT = 9, BUOY = 20 }
enum Effect { POINTS = 0, BURST = 4, CLOUD = 5 }
enum Sound { POINTS = 0x88D, CAUGHT = 0x8C4, THROWN = 0x8C3, JUMP = 0x8C5, STUCK = 0x5F3, FALL = 0x89E, RETURN = 0x8B6 }
const PITCHES: Array[int] = [0, 128, 0, 192] ## Of a catch, by the part of the stage it is over,
const TOLD: Dictionary = {2: 128, 3: 256} ## and as the board tells of so many points: 320 for more, none for one.
const GIRTHS: int = 17 ## Of [constant Gen4Athlete.NUMBERS].
const SEA_MAP: int = 5
const WAVES: int = 6 ## Maps of the sea,
const WAVE_FOR: int = 4 ## and steps of each.
const SCORE_MAP: int = 14
const STAGE_DOWN: int = 8
const OVER_SHADOW: int = 40
const PLACED: int = 4 ## Discs move so many pixels at once.
const TURNING: int = 10 ## Degrees a step, as a disc's size goes up and down.
const LARGER: float = 1.2
const FLAGS: Array[Vector2i] = [Vector2i(8, 72), Vector2i(168, 16), Vector2i(168, 32), Vector2i(168, 48)]
const NAMES: Array[Rect2i] = [Rect2i(3, 8, 8, 2), Rect2i(23, 1, 8, 2), Rect2i(23, 3, 8, 2), Rect2i(23, 5, 8, 2)]
const CLOCK := Vector2i(210, 76)
const DIGITS: Array[int] = [230, 246]
const HURRY: Array[int] = [20, 3] ## Seconds when the digits change colour.
const BUOYS: int = 12
const BEGUN: int = 5 ## Steps everything has been in motion before the stage is seen.
const FALLING: int = 5
const SHRINKS: float = 410 / 4096.0 ## Every step of it.
const FALLS_AT: int = 180 ## Whoever leaves the stage below this row is seen going down.
const STUCK: Array[float] = [1.0, 0.7, 0.7, 1.0, 1.3, 1.0] ## How tall one that cannot jump is, once it is no longer asked to.
const SHAKES: Array[int] = [4, -4, 3]

var game: Gen4DiscCatch
var _flying: Array[Array] = [] ## For each disc its picture and shadow on the top screen, then on the other.
var _points: Array[Gen4Sprite] = []
var _bursts: Array[Gen4Sprite] = []
var _clouds: Array[Gen4Sprite] = []
var _flags: Array[Gen4Sprite] = []
var _figures: Array[Gen4Sprite] = []
var _turned: Array[int] = [0, 0] ## A disc's place in its growing and shrinking.
var _falls: Array[int] = [] ## Steps left of a fall, by athlete,
var _stuck: Array[int] = [] ## and its place in [constant STUCK].
var _shaken: int = SHAKES.size()
var _down: int = 0 ## What the sprites are shaken by: the other way than the stage, and a step after it,
var _was: int = 0 ## and what they were a step before.
var _wave: int = 0
var _told: Array[int] = [0, 0, 0, 0] ## The scores as the board knows them,
var _teller: int = 1 ## and the team it last heard of.


func dress() -> void:
	graphics = &"a/2/3/5"
	lay([[top, 0, 3, 4, 5], [top, 1, 2, 11, 12], [top, 2, 1, 11, 13], [bottom, 0, 3, 4, 5], [bottom, 1, 1, 2, 1]])
	top.set_priority(3, 0)
	top.colours.load(files, graphics, 3)
	bottom.colours.load(files, graphics, 0)
	keep_digits(graphics, SCORE_MAP)
	game = Gen4DiscCatch.new(run.random)
	_add_athletes()
	_add_board()
	_add_discs()
	for step: int in BEGUN:
		top.step_sprites()
		bottom.step_sprites()
	refresh()


func _add_athletes() -> void:
	var numbers: PackedByteArray = files.member(Gen4Athlete.NUMBERS, Gen4DiscCatch.NUMBERS)
	var homes: PackedByteArray = files.member(&"table/athletic_discs")
	for index: int in Gen4AthleticsRun.TEAMS * Gen4Athletics.TEAM:
		var one: Gen4Athlete = add_athlete(index, [bottom] as Array[Gen4Surface], 1, 7, GIRTHS)
		one.stand(Vector2i(homes.decode_s16(index * 4), homes.decode_s16(index * 4 + 2)))
		game.add(one.ground, Vector2i(one.ground.y - one.middle().y, one.ground.y - one.circle().y), one.girth, one.half * 2 <= Gen4Athlete.SMALL, numbers,
			Vector3i(star(index, Gen4Performance.Stat.JUMP), star(index, Gen4Performance.Stat.POWER), star(index, Gen4Performance.Stat.SPEED)))
		_falls.append(0)
		_stuck.append(STUCK.size())
		_clouds.append(part(bottom, EFFECTS, Effect.CLOUD, 5))
	add_marks(4)


func _add_board() -> void:
	for team: int in range(Gen4AthleticsRun.TEAMS - 1, -1, -1):
		_flags.push_front(part(top, BOARD, Look.FLAG + team, 4, FLAGS[team]))
		write_name(top, 3, NAMES[team], team)
	var shown: Array[Gen4Sprite] = [part(top, BOARD, Look.CLOCK, 4, CLOCK)]
	for x: int in DIGITS:
		_figures.append(part(top, BOARD, Look.DIGIT, 4, Vector2i(x, CLOCK.y)))
		_figures[-1].change_cells(cells(BOARD).one_row())
	for index: int in BUOYS:
		for side: int in [1, -1]:
			shown.append(part(top, BOARD, Look.BUOY, 1, Vector2i(128 + side * (index + 4) * 8, 8 + index * 16), 3))
	for each: Gen4Sprite in shown + _flags + _figures:
		each.visible = true


func _add_discs() -> void:
	for index: int in range(Gen4DiscCatch.DISCS - 1, -1, -1): # The first of them is the nearest.
		_flying.push_front([part(top, DISC, Flying.DISC, 3), part(top, DISC, Flying.FAR_SHADOW, 20), part(bottom, DISC, Flying.DISC, 3), part(bottom, DISC, Flying.SHADOW, 20)])
		_points.push_front(part(bottom, EFFECTS, Effect.POINTS, 1))
		_bursts.push_front(part(bottom, EFFECTS, Effect.BURST, 2))


func pens() -> Array[Vector2i]:
	return [athletes[0].ground, athletes[1].ground, athletes[2].ground]


# --- Playing ---------------------------------------------------------------------------------------------------------

func play(pad: Gen4Pad) -> bool:
	clock -= 1
	run.orders += int(pad.touched)
	game.step(clock / SECOND + 1, pad.touch, pad.touched)
	for happened: Array in game.events:
		_show_event(happened)
	for index: int in athletes.size():
		_falls[index] = maxi(_falls[index] - 1, 0)
	var won: int = _hear()
	if won > 0:
		_flags[_teller].play(Look.WAVE + _teller, true)
	if won > 1 and _teller == 0:
		_sound_points(TOLD.get(won, 320))
	return clock > 0


func after(_pad: Gen4Pad) -> bool:
	_hear()
	return true


func _hear() -> int: ## What the next team has won since it was last its turn: the board hears of one in a step (`ov96_0220FA18`).
	_teller = (_teller + 1) % _told.size()
	var won: int = game.scores[_teller] - _told[_teller]
	_told[_teller] = game.scores[_teller]
	return won


func _sound_points(pitch: int) -> void:
	sounds.append({"kind": "sound", "id": Sound.POINTS, "pitch": pitch})


func _show_event(row: Array) -> void:
	var index: int = row[1]
	match row[0]:
		Gen4DiscCatch.Did.JUMPED:
			_did(index, Gen4AthleticsRun.Did.JUMPED)
		Gen4DiscCatch.Did.ROSE:
			if index < Gen4Athletics.TEAM:
				sound(Sound.JUMP)
		Gen4DiscCatch.Did.STUCK:
			_stuck[index] = -1
			if row[2] and index < Gen4Athletics.TEAM:
				sound(Sound.STUCK)
		Gen4DiscCatch.Did.FELL:
			sound(Sound.FALL)
			_falls[index] = FALLING + 1
			_did(index, Gen4AthleticsRun.Did.FAILED)
			_did(index, Gen4AthleticsRun.Did.FELL)
			if row[2]:
				_did(index, Gen4AthleticsRun.Did.IMPEDED)
		Gen4DiscCatch.Did.RETURNED:
			sound(Sound.RETURN)
			_clouds[index].position = game.ground(index) - Vector2i(0, game.mons[index]["middle"])
			_clouds[index].visible = true
			_clouds[index].play(Effect.CLOUD, true)
		Gen4DiscCatch.Did.THROWN:
			sound(Sound.THROWN)
			_turned[index] = 0
		Gen4DiscCatch.Did.CAUGHT:
			_show_catch(index, row[2])


func _did(index: int, what: Gen4AthleticsRun.Did) -> void:
	run.did(index / Gen4Athletics.TEAM, index % Gen4Athletics.TEAM, what)


func _show_catch(index: int, who: int) -> void:
	var team: int = who / Gen4Athletics.TEAM
	var worth: int = int(game.discs[index]["state"]) - Gen4DiscCatch.Disc.CAUGHT
	_did(who, Gen4AthleticsRun.Did.SCORED)
	sound(Sound.CAUGHT)
	_bursts[index].visible = true
	_bursts[index].play(Effect.BURST, true)
	if team == 0:
		_points[index].visible = true
		_points[index].play(Effect.POINTS + worth)
		_sound_points(PITCHES[worth])
		_shaken = 0


func settle() -> void:
	scores.assign(game.scores)


func refresh() -> void:
	_show_board()
	if _phase < Phase.FINISHED:
		_show_field()
	else:
		_shake_field(Vector2i(0, _down - _was))
	_was = _down
	_down = SHAKES[_shaken] if _shaken < SHAKES.size() else 0
	_shaken = mini(_shaken + 1, SHAKES.size())
	bottom.layer(0).scroll = Vector2i(0, _down)
	bottom.layer(1).scroll = Vector2i(0, STAGE_DOWN + _down)


func _shake_field(by: Vector2i) -> void: ## What the last step does is never seen.
	for one: Gen4Athlete in athletes:
		one.stand(one.ground + by, one.high)
	for index: int in _flying.size():
		for part: Gen4Sprite in _flying[index].slice(2) + [_points[index], _bursts[index]]:
			part.position += Vector2(by)


func _show_field() -> void:
	for index: int in _flying.size():
		_show_disc(index)
	for index: int in athletes.size():
		_show_athlete(index)
	var order: Array = range(athletes.size())
	order.sort_custom(func(one: int, other: int) -> bool:
		var below: int = game.ground(one).y - game.ground(other).y
		return below > 0 or below == 0 and one > other)
	for place: int in order.size():
		athletes[order[place]].arrange(1, 7 + place)


func _move_marks() -> void:
	super()
	for mark: Gen4Sprite in marks:
		mark.position.y += _down - _was


func _show_board() -> void:
	show_score(top.layer(2), Vector2i.ZERO, _told[0])
	var seconds: int = clock / SECOND
	for place: int in _figures.size():
		_figures[place].play(Look.DIGIT + int(("%02d" % seconds)[place]))
		_figures[place].row = 1 + HURRY.filter(func(limit: int) -> bool: return seconds <= limit).size()
	_wave = (_wave + int(_phase < Phase.FINISHED)) % (WAVES * WAVE_FOR)
	if _wave % WAVE_FOR == 0:
		for screen: Gen4Surface in [top, bottom]:
			screen.layer(0).load_map(files, graphics, SEA_MAP + _wave / WAVE_FOR)


func _show_disc(index: int) -> void:
	var disc: Dictionary = game.discs[index]
	var state: int = disc["state"]
	var over_stage: bool = disc["at"].y >= Gen4DiscCatch.SEA
	var at := Vector2i(disc["at"].x, disc["at"].y / PLACED * PLACED - (Gen4DiscCatch.SEA if over_stage else 0))
	var flies: bool = state in [Gen4DiscCatch.Disc.COMING, Gen4DiscCatch.Disc.PASSING]
	for kind: int in _flying[index].size():
		var sprite: Gen4Sprite = _flying[index][kind]
		sprite.visible = flies and over_stage == (kind >= 2)
		sprite.position = at - Vector2i(0, OVER_SHADOW * int(kind % 2 == 0) - _down * int(over_stage))
		sprite.enlarged = Vector2.ONE * (LARGER + floori(sin(deg_to_rad(_turned[index])) * 4096) / 18 / 4096.0) if kind % 2 == 0 else Vector2.ONE
	_turned[index] = (_turned[index] + TURNING) % 360
	if state < Gen4DiscCatch.Disc.CAUGHT:
		_points[index].visible = false
		_bursts[index].visible = false
	else:
		_points[index].position = at - Vector2i(0, OVER_SHADOW - _down)
		_bursts[index].position = _points[index].position


func _show_athlete(index: int) -> void:
	var one: Gen4Athlete = athletes[index]
	var ground: Vector2i = game.ground(index)
	var fallen: bool = game.mons[index]["state"] == Gen4DiscCatch.State.AWAY and _falls[index] == 0
	one.show(not fallen)
	if fallen:
		return
	var lift: Dictionary = game.lift(index)
	if _falls[index] > 0:
		var gone: int = FALLING + 1 - _falls[index]
		one.stretch(Vector2.ONE * (1.0 - gone * SHRINKS), one.half - one.blank / 2)
		var low: Vector2i = ground + Vector2i(0, game.mons[index]["middle"]) # Where its feet are is taken for its middle.
		one.stand(low + Vector2i(0, gone * 4) if low.y >= FALLS_AT else one.ground, one.high)
	else:
		one.stretch(Vector2(1.0, STUCK[maxi(_stuck[index], 0)]) if _stuck[index] < STUCK.size() else Vector2.ONE * float(lift["scale"]))
		one.stand(ground + Vector2i(0, _down), lift["up"])
		one.look(game.mons[index]["faces"], Gen4Athlete.Pace.WALK)
	_stuck[index] = mini(_stuck[index] + 1, STUCK.size())
