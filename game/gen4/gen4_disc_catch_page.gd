class_name Gen4DiscCatchPage
extends Gen4AthleticsEvent

## Disc Catch as it is seen. The rules are [Gen4DiscCatch]'s.

const GRAPHICS: StringName = &"a/2/3/5"
const DISC: Array[int] = [18, 17, 16, 15] ## Characters, cells, sequences, colours: the discs,
const BOARD: Array[int] = [26, 25, 24, 23] ## what the top screen tells,
const EFFECTS: Array[int] = [22, 21, 20, 19] ## and points and clouds.
enum Flying { DISC, SHADOW, FAR_SHADOW }
enum Look { FLAG = 0, WAVE = 4, CLOCK = 8, DIGIT = 9, BUOY = 20 }
enum Effect { POINTS = 0, BURST = 4, CLOUD = 5 }
enum Sound { POINTS = 0x88D, CAUGHT = 0x8C4, THROWN = 0x8C3, JUMP = 0x8C5, STUCK = 0x5F3, FALL = 0x89E, RETURN = 0x8B6 }
const PITCHES: Array[int] = [0, 128, 256, 320] ## By what a disc was worth.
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
const FALLING: int = 5
const FALLS_AT: int = 180 ## Whoever leaves the stage below this row is seen going down.
const STUCK: Array[float] = [1.0, 0.7, 0.7, 1.0, 1.3, 1.0] ## How tall one that cannot jump is.
const SHAKES: Array[int] = [4, -4, 3]

var game: Gen4DiscCatch
var _flying: Array[Array] = [] ## For each disc its picture and shadow on the top screen, then on the other.
var _points: Array[Gen4Sprite] = []
var _bursts: Array[Gen4Sprite] = []
var _clouds: Array[Gen4Sprite] = []
var _marks: Array[Gen4Sprite] = []
var _flags: Array[Gen4Sprite] = []
var _figures: Array[Gen4Sprite] = []
var _turned: Array[int] = [0, 0] ## A disc's place in its growing and shrinking.
var _falls: Array[int] = [] ## Steps left of a fall, by athlete,
var _stuck: Array[int] = [] ## and those since one could not jump, -1 for none.
var _shaken: int = SHAKES.size()
var _wave: int = 0


func dress() -> void:
	for row: Array in [[top, 0, 4, 5, 3], [top, 1, 11, 12, 2], [top, 2, 11, 13, 1], [bottom, 0, 4, 5, 3], [bottom, 1, 2, 1, 1]]:
		var layer: Gen4Layer = row[0].layer(row[1])
		layer.load_tiles(files, GRAPHICS, row[2])
		layer.load_map(files, GRAPHICS, row[3])
		row[0].set_priority(row[1], row[4])
	top.set_priority(3, 0)
	top.colours.load(files, GRAPHICS, 3)
	bottom.colours.load(files, GRAPHICS, 0)
	keep_digits(GRAPHICS, SCORE_MAP)
	game = Gen4DiscCatch.new(run.random)
	_add_athletes()
	_add_board()
	_add_discs()
	refresh()


func _add_athletes() -> void:
	var numbers: PackedByteArray = files.member(Gen4Athlete.NUMBERS, Gen4DiscCatch.NUMBERS)
	var homes: PackedByteArray = files.member(&"table/athletic_discs")
	for index: int in Gen4AthleticsRun.TEAMS * Gen4Athletics.TEAM:
		var team: int = index / Gen4Athletics.TEAM
		var one := Gen4Athlete.new(data, [bottom] as Array[Gen4Surface], run, team, index % Gen4Athletics.TEAM, 1, 7)
		one.add_ring(run, [bottom] as Array[Gen4Surface], 1, 7)
		one.take_girth(run, GIRTHS)
		one.stand(Vector2i(homes.decode_s16(index * 4), homes.decode_s16(index * 4 + 2)))
		athletes.append(one)
		game.add(one.ground, Vector2i(one.ground.y - one.middle().y, one.ground.y - one.circle().y), one.girth, one.half * 2 <= Gen4Athlete.SMALL, numbers,
			Vector3i(_star(index, Gen4Performance.Stat.JUMP), _star(index, Gen4Performance.Stat.POWER), _star(index, Gen4Performance.Stat.SPEED)))
		_falls.append(0)
		_stuck.append(-1)
		_clouds.append(_part(bottom, EFFECTS, Effect.CLOUD, 5))
		if team == 0:
			_marks.append(shared(Shared.MARK, Vector2i.ZERO, 4))
			_marks[index].z_index = Gen4Surface.depth(1, 4)


func _star(index: int, stat: Gen4Performance.Stat) -> int:
	return run.stars(index / Gen4Athletics.TEAM, index % Gen4Athletics.TEAM, stat)


func _part(screen: Gen4Surface, sheet: Array[int], sequence: int, order: int, at: Vector2i = Vector2i.ZERO, priority: int = 1) -> Gen4Sprite: ## Hidden still.
	var out: Gen4Sprite = screen.sprite(Gen4Cells.open(files, GRAPHICS, sheet[0], sheet[1], sheet[2]), sequence, at, priority, order)
	out.palette = Gen4Palette.new()
	out.palette.load(files, GRAPHICS, sheet[3])
	out.speed = Gen4Sprite.SPEED
	out.visible = false
	return out


func _add_board() -> void:
	for team: int in Gen4AthleticsRun.TEAMS:
		_flags.append(_part(top, BOARD, Look.FLAG + team, 1, FLAGS[team]))
		write_name(top, 3, NAMES[team], team)
	var shown: Array[Gen4Sprite] = [_part(top, BOARD, Look.CLOCK, 1, CLOCK)]
	for x: int in DIGITS:
		_figures.append(_part(top, BOARD, Look.DIGIT, 1, Vector2i(x, CLOCK.y)))
		_figures[-1].change_cells(Gen4Cells.open(files, GRAPHICS, BOARD[0], BOARD[1], BOARD[2]).one_row())
	for index: int in BUOYS:
		for side: int in [1, -1]:
			shown.append(_part(top, BOARD, Look.BUOY, 1, Vector2i(128 + side * (index + 4) * 8, 8 + index * 16), 3))
	for part: Gen4Sprite in shown + _flags + _figures:
		part.visible = true


func _add_discs() -> void:
	for index: int in Gen4DiscCatch.DISCS:
		_flying.append([_part(top, DISC, Flying.DISC, 3), _part(top, DISC, Flying.FAR_SHADOW, 20), _part(bottom, DISC, Flying.DISC, 3), _part(bottom, DISC, Flying.SHADOW, 20)])
		_points.append(_part(bottom, EFFECTS, Effect.POINTS, 1))
		_bursts.append(_part(bottom, EFFECTS, Effect.BURST, 2))


func pens() -> Array[Vector2i]:
	return [athletes[0].ground, athletes[1].ground, athletes[2].ground]


# --- Playing ---------------------------------------------------------------------------------------------------------

func play(pad: Gen4Pad) -> bool:
	clock -= 1
	run.orders += int(pad.touched)
	game.pen(pad.touch, pad.touched)
	game.step(clock / SECOND + 1)
	for happened: Array in game.events:
		_show_event(happened)
	for index: int in athletes.size():
		_falls[index] = maxi(_falls[index] - 1, 0)
	return clock > 0


func _show_event(row: Array) -> void:
	var index: int = row[1]
	match row[0]:
		Gen4DiscCatch.Did.JUMPED:
			_did(index, Gen4AthleticsRun.Did.JUMPED)
			if index < Gen4Athletics.TEAM:
				sound(Sound.JUMP)
		Gen4DiscCatch.Did.STUCK:
			_stuck[index] = 0
			if index < Gen4Athletics.TEAM:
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
			_clouds[index].position = game.ground(index)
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
	_flags[team].play(Look.WAVE + team, true)
	if team == 0:
		_points[index].visible = true
		_points[index].play(Effect.POINTS + worth)
		sounds.append({"kind": "sound", "id": Sound.POINTS, "pitch": PITCHES[worth]})
		_shaken = 0


func settle() -> void:
	scores.assign(game.scores)


func refresh() -> void:
	_show_board()
	var down: int = 0
	if _shaken < SHAKES.size():
		down = SHAKES[_shaken]
		_shaken += 1
	bottom.layer(0).scroll = Vector2i(0, down)
	bottom.layer(1).scroll = Vector2i(0, STAGE_DOWN + down)
	for index: int in _flying.size():
		_show_disc(index, down)
	for index: int in athletes.size():
		_show_athlete(index, down)
	var order: Array = range(athletes.size())
	order.sort_custom(func(one: int, other: int) -> bool: return game.ground(one).y > game.ground(other).y)
	for place: int in order.size():
		athletes[order[place]].arrange(1, 7 + place)


func _show_board() -> void:
	show_score(top.layer(2), 0, game.scores[0])
	var seconds: int = clock / SECOND
	for place: int in _figures.size():
		_figures[place].play(Look.DIGIT + int(("%02d" % seconds)[place]))
		_figures[place].row = 1 + HURRY.filter(func(limit: int) -> bool: return seconds <= limit).size()
	_wave = (_wave + int(_phase < Phase.FINISHED)) % (WAVES * WAVE_FOR)
	if _wave % WAVE_FOR == 0:
		for screen: Gen4Surface in [top, bottom]:
			screen.layer(0).load_map(files, GRAPHICS, SEA_MAP + _wave / WAVE_FOR)


func _show_disc(index: int, down: int) -> void:
	var disc: Dictionary = game.discs[index]
	var state: int = disc["state"]
	var over_stage: bool = disc["at"].y >= Gen4DiscCatch.SEA
	var at := Vector2i(disc["at"].x, disc["at"].y / PLACED * PLACED - (Gen4DiscCatch.SEA if over_stage else 0))
	var flies: bool = state in [Gen4DiscCatch.Disc.COMING, Gen4DiscCatch.Disc.PASSING]
	for part: int in _flying[index].size():
		var sprite: Gen4Sprite = _flying[index][part]
		sprite.visible = flies and over_stage == (part >= 2)
		sprite.position = at - Vector2i(0, OVER_SHADOW * int(part % 2 == 0) + down * int(over_stage))
		sprite.scale = Vector2.ONE * (LARGER + floori(sin(deg_to_rad(_turned[index])) * 4096) / 18 / 4096.0) if part % 2 == 0 else Vector2.ONE
	_turned[index] = (_turned[index] + TURNING) % 360
	if state < Gen4DiscCatch.Disc.CAUGHT:
		_points[index].visible = false
		_bursts[index].visible = false
	else:
		_points[index].position = at - Vector2i(0, OVER_SHADOW + down)
		_bursts[index].position = _points[index].position


func _show_athlete(index: int, down: int) -> void:
	var one: Gen4Athlete = athletes[index]
	var ground: Vector2i = game.ground(index)
	var fallen: bool = not game.active(index) and _falls[index] == 0
	if index < _marks.size(): ## Over where it was a step ago.
		_marks[index].visible = one.picture.visible
		_marks[index].position = one.ground + Vector2i(0, one.sunk - one.half - one.high)
	one.show(not fallen)
	if fallen:
		return
	var lift: Dictionary = game.lift(index)
	if _falls[index] > 0:
		var gone: int = FALLING + 1 - _falls[index]
		one.stretch(Vector2.ONE * (1.0 - gone / 10.0), true)
		one.stand(ground + Vector2i(0, gone * 4) if ground.y >= FALLS_AT else one.ground, one.high)
	else:
		one.stretch(Vector2(1.0, STUCK[_stuck[index]]) if _stuck[index] >= 0 else Vector2.ONE * float(lift["scale"]))
		one.stand(ground - Vector2i(0, down), lift["up"])
		one.look(_way(game.mons[index]["faces"]), Gen4Athlete.Pace.WALK)
	_stuck[index] = _stuck[index] + 1 if _stuck[index] >= 0 and _stuck[index] < STUCK.size() - 1 else -1


static func _way(faces: Vector2) -> Gen4Athlete.Way: ## `ov96_0220D6CC`
	if absf(faces.x) >= absf(faces.y):
		return Gen4Athlete.Way.RIGHT if faces.x > 0.0 else Gen4Athlete.Way.LEFT
	return Gen4Athlete.Way.DOWN if faces.y > 0.0 else Gen4Athlete.Way.UP
