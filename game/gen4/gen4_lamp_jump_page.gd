class_name Gen4LampJumpPage
extends Gen4AthleticsEvent

## Lamp Jump as it is seen. The rules are [Gen4LampJump]'s.

const GRAPHICS: StringName = &"a/1/6/8"
const SPRITES: Array[int] = [3, 2, 1, 0] ## Characters, cells, sequences, colours.
const FIRST_X: int = 64
const GIRTHS: int = 16 ## Of [constant Gen4Athlete.NUMBERS].
const SCORE_MAP: int = 14
enum Look { CHAIN = 0, LIT = 7, DARK = 8, HIT = 9, BURST = 10, DAZED = 11, CLOCK = 12, FLAG = 13 } ## Sequences; the numbers of a chain follow CHAIN, the teams' flags FLAG.
enum Sound { LAMP = 0x88D, MEET = 0x8A3, DAZED = 0x890, PULL = 0x8C2, STUCK = 0x5F3, JUMP = 0x656 }
const PITCHES: Array[int] = [0, 128, 256, 320, 448] ## By the lamps of one jump.
const HELD_FOR: int = 7 ## Steps before a pull lets go by itself; one ended just then is none.
const OWN_FLAG := Vector2i(22, 72)
const FLAGS := Vector2i(166, 40)
const OWN_NAME := Rect2i(4, 8, 10, 2)
const NAMES := Rect2i(22, 4, 10, 2)
const CLOCK := Vector2i(168, 8)
const DIGITS: Array[int] = [192, 208]
const DAZE_OVER := Vector2i(16, 24) ## What spins is over the feet by this, or by the other for a high one.
const RIVAL_LEAST: int = 80 ## Points of an opponent's athlete that can jump, besides those for its stars,
const RIVAL_LUCK: int = 21
const RIVAL_SCORES: int = 100 ## and what its stars and luck must come to for its flag to wave.

var game: Gen4LampJump
var _band: Band
var _lamps: Array[Gen4TallSprite] = []
var _bursts: Array[Gen4TallSprite] = []
var _chains: Array[Gen4TallSprite] = []
var _dazes: Array[Gen4TallSprite] = []
var _hits: Array[Gen4TallSprite] = []
var _next_hit: int = 0
var _flags: Array[Gen4Sprite] = []
var _figures: Array[Gen4Sprite] = []
var _picked: int = -1
var _held: int = 0
var _from := Vector2i.ZERO
var _pen := Vector2i.ZERO
var _rival: int = 0


class Band: ## `ov96_021F61C8`: a strip of quadrilaterals whose colours run round, seen from 100 units away.
	extends Node2D

	const UNIT: float = 62.3 ## Pixels.
	const MIDDLE := Vector2(128.5, 96.4)
	const LOWER: float = 1.5
	const START := Vector3i(0, 10, 20)

	var heights: Array[int] = []

	func _draw() -> void:
		var before: Array[Vector2] = _column(-2.0, 0)
		var colour := Color8(255, 41, 0)
		var next := START
		for point: int in heights.size() + 1:
			var after: Array[Vector2] = _column(2.0, 0) if point == heights.size() else _column((point - 63) / 32.0, heights[point])
			var tint := Color(next.x / 31.0, next.y / 31.0, next.z / 31.0) if point > 0 else colour
			draw_polygon(PackedVector2Array([before[0], after[0], after[1], before[1]]), PackedColorArray([colour, tint, tint, colour]))
			before = after
			colour = tint
			if point > 0:
				next = Vector3i((next.x + 1) % 31, (next.y + 1) % 31, (next.z + 1) % 31)

	func _column(x: float, height: int) -> Array[Vector2]:
		return [MIDDLE + Vector2(x, -height / 4096.0) * UNIT, MIDDLE + Vector2(x, LOWER) * UNIT]


func dress() -> void:
	for row: Array in [[top, 0, 1, 10, 11], [top, 1, 2, 12, 13], [bottom, 1, 1, 5, 6], [bottom, 2, 3, 7, 8]]:
		var layer: Gen4Layer = row[0].layer(row[1])
		row[0].set_priority(row[1], row[2])
		layer.load_tiles(files, GRAPHICS, row[3])
		layer.load_map(files, GRAPHICS, row[4])
	bottom.colours.load(files, GRAPHICS, 4, 0, 1)
	top.colours.load(files, GRAPHICS, 9, 0, 2)
	keep_digits(GRAPHICS, SCORE_MAP)
	top.set_priority(2, 0)
	game = Gen4LampJump.new(run.random, files.member(&"table/athletic_lamps"))
	_band = Band.new()
	_band.z_index = Gen4Surface.plane(2, 3)
	bottom.add_child(_band)
	_add_athletes()
	_add_sprites()
	refresh()


func _add_athletes() -> void:
	var numbers: PackedByteArray = files.member(Gen4Athlete.NUMBERS, Gen4LampJump.NUMBERS)
	for index: int in Gen4Athletics.TEAM:
		var one := Gen4Athlete.new(data, [top, bottom], run, 0, index, 1, 10 + index)
		one.take_girth(run, GIRTHS)
		athletes.append(one)
		game.add(FIRST_X * (index + 1), numbers, Vector3i(_star(0, index, Gen4Performance.Stat.JUMP), _star(0, index, Gen4Performance.Stat.STAMINA), _star(0, index, Gen4Performance.Stat.SKILL)), one.body, one.girth)


func _star(team: int, index: int, stat: Gen4Performance.Stat) -> int:
	return run.stars(team, index, stat)


func _add_sprites() -> void:
	var cells: Gen4Cells = Gen4Cells.open(files, GRAPHICS, SPRITES[0], SPRITES[1], SPRITES[2])
	var colours := Gen4Palette.new()
	colours.load(files, GRAPHICS, SPRITES[3])
	for at: Vector2i in game.lamps:
		_lamps.append(tall(cells, Look.DARK, at, 2, 20, colours))
		_bursts.append(_hidden(cells, at, 2, 8, colours))
		_chains.append(_hidden(cells, at, 2, 7, colours))
	for index: int in Gen4Athletics.TEAM:
		_dazes.append(_hidden(cells, Vector2i.ZERO, 1, 9, colours))
		_dazes[index].play(Look.DAZED)
		_hits.append(_hidden(cells, Vector2i.ZERO, 1, 6, colours))
	var clock_face: Gen4Sprite = top.sprite(cells, Look.CLOCK, CLOCK, 1)
	clock_face.palette = colours
	for team: int in Gen4AthleticsRun.TEAMS:
		_flags.append(top.sprite(cells, Look.FLAG + team, OWN_FLAG if team == 0 else FLAGS + Vector2i(0, (team - 1) * 16), 1))
		_flags[team].palette = colours
		_flags[team].speed = Gen4Sprite.SPEED
		write_name(top, 2, OWN_NAME if team == 0 else Rect2i(NAMES.position + Vector2i(0, (team - 1) * 2), NAMES.size), team)
	for x: int in DIGITS:
		_figures.append(shared(Shared.DIGITS, Vector2i(x, 8), 1, top))
		_figures[-1].visible = true


func _hidden(cells: Gen4Cells, at: Vector2i, priority: int, order: int, colours: Gen4Palette) -> Gen4TallSprite:
	var out: Gen4TallSprite = tall(cells, Look.CHAIN, at, priority, order, colours)
	out.visible = false
	return out


func pens() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for one: Gen4Athlete in athletes:
		out.append(one.middle() - Vector2i(0, UNDER))
	return out


# --- Playing ---------------------------------------------------------------------------------------------------------

func play(pad: Gen4Pad) -> bool:
	_follow(pad)
	_step_rivals()
	clock -= 1
	if clock <= 0:
		return false
	game.events.clear()
	game.step()
	for happened: Array in game.events:
		_show_event(happened)
	return true


func _follow(pad: Gen4Pad) -> void: ## `ov96_021F5BA0`
	if pad.touched:
		run.orders += 1
		_picked = Gen4Athlete.nearest(athletes, pad.touch + Vector2i(0, UNDER), func(index: int) -> bool: return int(game.mons[index]["daze"]) > 0)
		_from = pad.touch
		_pen = pad.touch
	elif _picked >= 0:
		var down: bool = pad.touch != Gen4Pad.NO_TOUCH
		_pen = pad.touch if down else _pen
		if down and _held < HELD_FOR:
			_held += 1
			return
		if down or _held < HELD_FOR:
			if not game.mons[_picked]["pulled"] and _pen.y > _from.y:
				sound(Sound.PULL)
			game.pull(_picked, _pen - _from)
		_picked = -1
		_held = 0


func _show_event(row: Array) -> void:
	var index: int = row[1]
	match row[0]:
		Gen4LampJump.Did.LIT:
			var lamp: int = row[2]
			_lamps[lamp].play(Look.DARK)
			_bursts[lamp].show(Look.BURST)
			_chains[lamp].show(Look.CHAIN + int(row[3]))
			sounds.append({"kind": "sound", "id": Sound.LAMP, "pitch": PITCHES[int(row[3]) - 1]})
			run.did(0, index, Gen4AthleticsRun.Did.SCORED)
			_wave(0)
		Gen4LampJump.Did.JUMPED:
			sound(Sound.JUMP)
			run.did(0, index, Gen4AthleticsRun.Did.JUMPED)
		Gen4LampJump.Did.STUCK:
			sound(Sound.STUCK)
		Gen4LampJump.Did.DAZED:
			sound(Sound.MEET)
			_hits[_next_hit].show(Look.HIT, row[3])
			_next_hit = (_next_hit + 1) % _hits.size()
			for one: int in [index, row[2]]:
				run.did(0, one, Gen4AthleticsRun.Did.TACKLED)
				run.did(0, one, Gen4AthleticsRun.Did.FAILED)


func _wave(team: int) -> void:
	if _flags[team].finished():
		_flags[team].play(Look.FLAG + team, true)


func _step_rivals() -> void: ## `ov96_021F7740`: one of them each step, in rounds of three.
	_rival = _rival % (Gen4AthleticsRun.TEAMS - 1) + 1
	var jumps: Array = range(Gen4Athletics.TEAM).map(func(index: int) -> int: return _star(_rival, index, Gen4Performance.Stat.JUMP))
	var all: int = jumps.reduce(func(sum: int, one: int) -> int: return sum + one, 0)
	var skill: int = range(Gen4Athletics.TEAM).reduce(func(sum: int, index: int) -> int: return sum + _star(_rival, index, Gen4Performance.Stat.SKILL), 0)
	if all == 0 or skill + all * 2 + run.random.next() % (RIVAL_SCORES + 1) < RIVAL_SCORES:
		return
	_wave(_rival)
	var drawn: int = run.random.next() % all
	for index: int in jumps.size():
		drawn -= int(jumps[index])
		if drawn < 0:
			run.did(_rival, index, Gen4AthleticsRun.Did.SCORED)
			return


func settle() -> void: ## `ov96_021F5730`
	scores[0] = game.points()
	for team: int in range(1, Gen4AthleticsRun.TEAMS):
		for index: int in Gen4Athletics.TEAM:
			var jump: int = _star(team, index, Gen4Performance.Stat.JUMP)
			if jump > 0:
				scores[team] += RIVAL_LEAST + jump * 6 + (_star(team, index, Gen4Performance.Stat.SKILL) + _star(team, index, Gen4Performance.Stat.STAMINA)) * 2 + run.random.next() % RIVAL_LUCK
			var failed: int = run.random.next() % RIVAL_LUCK
			run.did(team, index, Gen4AthleticsRun.Did.TACKLED, failed)
			run.did(team, index, Gen4AthleticsRun.Did.FAILED, failed)


func total() -> String:
	return Gen4SummaryText.padded(scores[0], 3)


func refresh() -> void:
	show_score(top.layer(0), 1, game.points())
	for place: int in _figures.size():
		_figures[place].play(int(("%02d" % (clock / SECOND))[place]) + 1)
	if _band.heights != game.band:
		_band.heights = game.band.duplicate()
		_band.queue_redraw()
	elif _band.heights.is_empty():
		_band.heights = game.band.duplicate()
	for lamp: int in _lamps.size():
		if game.lit[lamp]:
			_lamps[lamp].play(Look.LIT)
	for index: int in athletes.size():
		var mon: Dictionary = game.mons[index]
		var dazed: bool = int(mon["daze"]) > 0
		athletes[index].stand(game.place(index))
		_dazes[index].visible = dazed
		_dazes[index].at = athletes[index].ground - Vector2i(0, DAZE_OVER.y if athletes[index].is_high else DAZE_OVER.x)
		athletes[index].look(Gen4Athlete.Way.UP if dazed or mon["pulled"] else Gen4Athlete.Way.DOWN, Gen4Athlete.Pace.RUN if dazed else Gen4Athlete.Pace.WALK)
		if dazed and running() and not playing(&"effect"):
			sound(Sound.DAZED)
