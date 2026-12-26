class_name Gen4PennantCapturePage
extends Gen4AthleticsEvent

## Pennant Capture as it is seen, the player's own Pokémon always in the middle. The rules are [Gen4PennantCapture]'s.

const COURSES: StringName = &"a/2/2/5"
const NUMBERS: int = 4 ## Of [constant Gen4Athlete.NUMBERS],
const GIRTHS: int = 14
const FIELD: Array[int] = [17, 16, 15, 14] ## Characters, cells, sequences, colours: the touch screen's,
const RINK: Array[int] = [13, 12, 11, 10] ## and the other's.
const FIGURES: int = 9 ## The map they are cut from.
const WAVES: int = 3 ## Tiles of the sea,
const WAVE: int = 64 * 64 ## so many pixels in each of its pictures,
const WAVES_AT: int = 192
const WAVE_FOR: int = 5
const WAVED: int = 13 ## Steps the sea has been in motion before the field is seen.
enum Part { PENNANT, WALL, DAZED, SCORED, CLOUD, CANOPY, POLE, STAR, TAKEN, LOST } ## Sequences of FIELD,
enum Mark { FLAG, DAZED, SCORED, BOX, CLOCK, TEAM, CARRIED = 9 } ## and of RINK.
enum Sound { DAZED = 0x890, SCORED = 0x88F, BUMP = 0x8A3, FLICK = 0x8CD, FULL = 0x8CE, TAKEN = 0x5E2, TAKEN_AWAY = 0x5EB }
const NEARER: int = 8 ## Orders between two rows, the lower one in front.
const DEPTHS: Array[int] = [9, BEHIND + 1, 3, 2, 8, 3, BEHIND + 7, 4, 0, 0] ## By [enum Part]: within a row's for these, for the others among all.
const IN_ROWS: Array[Part] = [Part.PENNANT, Part.DAZED, Part.CLOUD]
const STANDING: Array[Part] = [Part.WALL, Part.POLE, Part.CANOPY]
const FLICKED: int = 2 ## The depth of a flick's clouds,
const ATHLETE: int = 4 ## and of a Pokémon,
const RING: int = 3000 ## with its ring and its shadow so far behind.
const BEHIND: int = 256 * NEARER + 5 ## The first order behind all rows.
const DAZED_UP: Array[int] = [16, 24] ## By how high one is.
const LANDS_FOR: int = 10
const SLIDE: int = 8 ## Pixels one goes down in a step as it leaves,
const SLIDES: int = 32 ## and for how many.
const MARKS_AT := Vector2i(112, 148)
const MARKS_APART: int = 40
const CARRIED_UP: int = 32
const SCORE_AT := Vector2i(14, 3) ## In tiles.
const CLOCK := Vector2i(112, 8)
const DIGITS: Array[int] = [128, 144]
const TURNS: int = 4 ## Stars and clouds there are, shown in turn.


class Seen: ## What goes with a team's runner.
	var dazed: Gen4Sprite
	var taken: Gen4Sprite
	var scored: Array[Gen4Sprite] = []
	var icon: Gen4Sprite ## On the other screen: itself,
	var daze: Gen4Sprite
	var box: Array[Gen4Sprite] = [] ## and what it carries, the number last.
	var glints: Array[Gen4Sprite] = []
	var mon: int = 0
	var swapping: int = 0
	var carried: int = 0
	var score: int = 0
	var gain: int = 0 ## Which of [member scored] is next.
	var down: bool = false
	var lands: int = 0


class Puff: ## A sprite that belongs to a spot of the field.
	var sprite: Gen4Sprite
	var at: Vector2i
	var depth: int
	var in_row: bool


var game: Gen4PennantCapture
var _seen: Array[Seen] = []
var _things: Array[Array] = [[], [], []] ## Of each of STANDING its [Puff]s.
var _stars: Array[Puff] = []
var _clouds: Array[Puff] = []
var _pennants: Array[Array] = [] ## Of each its [Puff] and that of the cloud it comes in.
var _shown: Array[int] = [-1, -1, -1, -1, -1] ## The place of each.
var _star: int = 0
var _cloud: int = 0
var _glint: int = 0
var _bench: Gen4AthleticsBench
var _figures: Array[Gen4Sprite] = []
var _waves: PackedByteArray
var _wave: int = WAVED


func dress() -> void:
	graphics = &"a/2/2/4"
	lay([[bottom, 0, 3, 1, 2], [top, 1, 2, 5, 7], [top, 2, 3, 6, 8]])
	bottom.colours.load(files, graphics, 0)
	top.colours.load(files, graphics, 4)
	top.set_priority(0, 0)
	keep_digits(graphics, FIGURES)
	_waves = Nds2d.characters(files.unpacked(graphics, WAVES))["pixels"]
	for index: int in Gen4AthleticsRun.TEAMS * Gen4Athletics.TEAM:
		add_athlete(index, [bottom] as Array[Gen4Surface], 2, 0, GIRTHS)
	game = Gen4PennantCapture.new(run.random, files.member(COURSES, run.random.next() % files.count(COURSES)), files.member(Gen4Athlete.NUMBERS, NUMBERS))
	for index: int in athletes.size():
		var one: Gen4Athlete = athletes[index]
		one.show(false)
		one.look(Gen4Athlete.Way.UP)
		game.add(index / Gen4Athletics.TEAM, [star(index, Gen4Performance.Stat.POWER), star(index, Gen4Performance.Stat.SKILL), star(index, Gen4Performance.Stat.SPEED), star(index, Gen4Performance.Stat.STAMINA)] as Array[int],
			Vector2i(one.middle().y, one.circle().y), one.girth)
	_add_field()
	_add_rink()
	refresh()


func _add_field() -> void:
	for kind: int in STANDING.size():
		for spot: Vector2i in game.walls if STANDING[kind] == Part.WALL else game.parasols:
			_things[kind].append(_puff(STANDING[kind], spot))
	for turn: int in TURNS:
		_stars.append(_puff(Part.STAR))
		_clouds.append(_puff(Part.CLOUD))
		_clouds[turn].depth = FLICKED
	for slot: int in Gen4PennantCapture.SHOWN:
		_pennants.append([_puff(Part.PENNANT), _puff(Part.CLOUD)])


func _puff(which: Part, at: Vector2i = Vector2i.ZERO) -> Puff:
	var out := Puff.new()
	out.sprite = part(bottom, FIELD, which, 0, Vector2i.ZERO, 2)
	out.at = at
	out.depth = DEPTHS[which]
	out.in_row = which in IN_ROWS
	return out


func _add_rink() -> void:
	_bench = Gen4AthleticsBench.new(self, 2)
	part(top, RINK, Mark.CLOCK, 22, CLOCK, 3, true)
	for x: int in DIGITS:
		_figures.append(shared(Shared.DIGITS, Vector2i(x, CLOCK.y), 0, top))
		_figures[-1].visible = true
	for team: int in Gen4AthleticsRun.TEAMS:
		var one := Seen.new()
		var at: Vector2i = MARKS_AT + Vector2i(MARKS_APART * team, 0)
		one.dazed = part(bottom, FIELD, Part.DAZED, 0)
		one.taken = part(bottom, FIELD, Part.TAKEN, 0)
		one.scored = [part(bottom, FIELD, Part.SCORED, 0), part(bottom, FIELD, Part.SCORED, 0)]
		one.icon = icon(run.teams[team]["mons"][0], at, 4 + team * 2, 3)
		one.daze = part(top, RINK, Mark.DAZED, 3 + team * 2, at, 3)
		one.box = [part(top, RINK, Mark.FLAG, 19, at, 2, true), part(top, RINK, Mark.BOX, 21, at, 2, true), part(top, RINK, Mark.CARRIED, 20, at, 2, true)]
		for sprite: Gen4Sprite in one.box:
			sprite.position.y -= CARRIED_UP
		one.glints = [part(top, RINK, Mark.SCORED, 24, at, 2), part(top, RINK, Mark.SCORED, 24, at, 2)]
		part(top, RINK, Mark.TEAM + team, 11 + team, at, 3, true)
		_seen.append(one)


func pens() -> Array[Vector2i]:
	return [athletes[0].middle()]


# --- Playing ---------------------------------------------------------------------------------------------------------

func play(pad: Gen4Pad) -> bool:
	run.orders += int(pad.touched)
	game.step(pad.touch)
	clock = game.clock
	if clock > 0:
		_show_events()
	for happened: Array in game.events:
		match happened[0]:
			Gen4PennantCapture.Did.SCORED:
				run.did(happened[1], happened[2], Gen4AthleticsRun.Did.SCORED, happened[3])
			Gen4PennantCapture.Did.SWITCHED:
				run.did(happened[1], happened[2], Gen4AthleticsRun.Did.SWITCHED)
			Gen4PennantCapture.Did.FAILED:
				run.did(happened[1], happened[2], Gen4AthleticsRun.Did.FAILED)
			Gen4PennantCapture.Did.BUMPED:
				run.did(happened[1], happened[2], Gen4AthleticsRun.Did.TACKLED)
				run.did(happened[3][0], game.runners[happened[3][0]].mon, Gen4AthleticsRun.Did.TACKLED)
	return clock > 0


func settle() -> void:
	scores[0] = game.total(0)


func settle_rivals() -> void:
	for team: int in Gen4AthleticsRun.TEAMS:
		scores[team] = game.total(team)


func _show_events() -> void: ## The first bump and the last flick of a step are seen.
	var bump: Variant = null
	var flick: Variant = null
	for happened: Array in game.events:
		if happened[0] == Gen4PennantCapture.Did.BUMPED and bump == null:
			bump = happened[3][1]
		elif happened[0] == Gen4PennantCapture.Did.FLICKED:
			flick = happened[3]
		elif happened[0] == Gen4PennantCapture.Did.FULL and happened[1] == 0:
			sound(Sound.FULL)
	if bump != null:
		_puff_up(_stars[_star], bump, Sound.BUMP)
		_star = (_star + 1) % TURNS
	if flick != null:
		_puff_up(_clouds[_cloud], flick, Sound.FLICK)
		_cloud = (_cloud + 1) % TURNS


func _puff_up(puff: Puff, at: Vector2i, id: Sound) -> void:
	puff.at = at
	_begin(puff.sprite)
	_sound_at(_on_screen(at), id)


static func _begin(sprite: Gen4Sprite) -> void:
	sprite.visible = true
	sprite.play(sprite.sequence, true)


# --- As it is seen -----------------------------------------------------------------------------------------------------

func refresh() -> void:
	if clock > 0: ## The last step is not seen.
		_show_field()


func _show_field() -> void:
	bottom.layer(0).scroll = _own() - Gen4PennantCapture.SEEN_AT
	_wave += 1
	if _wave % WAVE_FOR == 0:
		var picture: int = (_wave / WAVE_FOR - 1) % (_waves.size() / WAVE)
		bottom.layer(0).put_tiles(_waves.slice(picture * WAVE, (picture + 1) * WAVE), WAVES_AT)
	var rows: Array[Array] = []
	for kind: int in STANDING.size():
		for puff: Puff in _things[kind]:
			puff.sprite.visible = true
			puff.sprite.position = _on_screen(puff.at)
		rows.append([_things[kind].map(func(puff: Puff) -> Gen4Sprite: return puff.sprite), DEPTHS[STANDING[kind]]])
	for puff: Puff in _stars + _clouds:
		puff.sprite.visible = puff.sprite.visible and not puff.sprite.finished()
		_place(puff, rows)
	for slot: int in _pennants.size():
		_show_pennant(slot, rows)
	for team: int in Gen4AthleticsRun.TEAMS:
		_show_team(team, rows)
	in_order(2, rows)
	var seconds: int = clock / SECOND
	_figures[0].play(seconds / 10 + 1)
	_figures[1].play(seconds % 10 + 1)


func _own() -> Vector2i:
	return game.runners[0].at / Gen4Fixed.ONE


func _on_screen(at: Vector2i) -> Vector2i:
	return at - _own() + Gen4PennantCapture.SEEN_AT


static func _order(y: int, depth: int) -> int: ## `ov96_02207BD8`
	return (256 - y) * NEARER + 5 + depth


func _place(puff: Puff, rows: Array[Array]) -> void:
	puff.sprite.position = _on_screen(puff.at)
	rows.append([puff.sprite, _order(puff.sprite.position.y, puff.depth) if puff.in_row else puff.depth])


func _sound_at(at: Vector2i, id: Sound) -> void:
	if Rect2i(Vector2i.ZERO, Gen4Surface.SIZE).has_point(at):
		sound(id)


func _show_pennant(slot: int, rows: Array[Array]) -> void:
	var place: int = game.pennants[slot]
	var cloud: Puff = _pennants[slot][1]
	if place != _shown[slot]:
		_shown[slot] = place
		_begin(cloud.sprite)
	for puff: Puff in _pennants[slot]:
		puff.sprite.visible = puff != cloud or not cloud.sprite.finished()
		puff.at = game.places[place]
		_place(puff, rows)


func _show_team(team: int, rows: Array[Array]) -> void:
	var one: Gen4PennantCapture.Runner = game.runners[team]
	var seen: Seen = _seen[team]
	var slid: int = _slid(one.swapping, team)
	var at: Vector2i = _on_screen(one.at / Gen4Fixed.ONE) + Vector2i(0, slid)
	if one.mon != seen.mon:
		athletes[team * Gen4Athletics.TEAM + seen.mon].show(false)
		seen.mon = one.mon
		_show_icon(team)
	var athlete: Gen4Athlete = athletes[team * Gen4Athletics.TEAM + one.mon]
	athlete.stand(at)
	athlete.show(slid < SLIDE * SLIDES)
	if team == 0 and one.swapping != seen.swapping and one.swapping > SLIDES + 1 and one.swapping < Gen4PennantCapture.AWAY[0]:
		_bench.step(seen.mon)
	seen.swapping = one.swapping
	_show_state(one, seen, athlete)
	_show_gains(team, at)
	seen.dazed.position = at - Vector2i(0, DAZED_UP[int(athlete.is_high)])
	var order: int = _order(at.y, 0)
	rows.append_array([[seen.dazed, order + DEPTHS[Part.DAZED]], [seen.taken, DEPTHS[Part.TAKEN]], [seen.scored[0], DEPTHS[Part.SCORED]], [seen.scored[1], DEPTHS[Part.SCORED]],
		[athlete.picture.parts[0], order + ATHLETE], [athlete.ring.parts[0], order + ATHLETE + RING], [athlete.shadow.parts[0], order + ATHLETE + RING * 2]])


static func _slid(swapping: int, team: int) -> int: ## How far down one is that leaves or comes.
	var since: int = swapping - Gen4PennantCapture.AWAY[team] - 1
	return SLIDE * (clampi(swapping - 1, 0, SLIDES) if since < 0 else maxi(SLIDES - since, 0))


func _show_icon(team: int) -> void:
	var mon: Dictionary = run.teams[team]["mons"][_seen[team].mon]
	_seen[team].icon.change_cells(Gen4Pics.icon(data, mon["species"], mon["form"]))
	_seen[team].icon.row = Gen4Pics.icon_row(data, mon["species"], mon["form"])


func _show_state(one: Gen4PennantCapture.Runner, seen: Seen, athlete: Gen4Athlete) -> void:
	var down: bool = one.down > 0
	var way: Gen4Athlete.Way = (one.way - Gen4PennantCapture.Way.UP) as Gen4Athlete.Way
	if one.counting:
		seen.dazed.visible = false
		athlete.look(way, Gen4Athlete.Pace.WALK)
	elif down:
		if not seen.down:
			seen.dazed.visible = true
			_begin(seen.daze)
		athlete.look(way, Gen4Athlete.Pace.SPIN)
		seen.lands = 0
		if not playing(&"effect"):
			_sound_at(athlete.ground, Sound.DAZED)
	else:
		seen.dazed.visible = false
		seen.daze.visible = false
		athlete.look(way, Gen4Athlete.Pace.LAND if seen.lands > 0 else Gen4Athlete.Pace.WALK)
		seen.lands = maxi(seen.lands - 1, 0)
	for sprite: Gen4Sprite in seen.box:
		sprite.visible = not one.counting
	seen.box[2].play(Mark.CARRIED + one.carried)
	seen.down = down


func _show_gains(team: int, at: Vector2i) -> void: ## Pennants picked up, taken by another, and brought home.
	var one: Gen4PennantCapture.Runner = game.runners[team]
	var seen: Seen = _seen[team]
	if one.carried > seen.carried:
		seen.lands = LANDS_FOR
		seen.taken.sequence = Part.TAKEN
		_begin(seen.taken)
		_sound_at(at, Sound.TAKEN if team == 0 else Sound.TAKEN_AWAY)
	elif one.carried < seen.carried and not one.counting:
		seen.taken.sequence = Part.LOST
		_begin(seen.taken)
	seen.carried = one.carried
	if one.score > seen.score:
		_begin(seen.scored[seen.gain])
		seen.gain = (seen.gain + 1) % seen.scored.size()
		_begin(seen.glints[_glint])
		_glint = (_glint + 1) % seen.glints.size()
		_sound_at(at, Sound.SCORED)
	if team == 0:
		for place: int in 3:
			show_figure(top.layer(1), SCORE_AT + Vector2i(place * DIGIT.x, 0), one.score / [100, 10, 1][place] % 10)
	seen.score = one.score
	for sprite: Gen4Sprite in [seen.taken] + seen.scored + seen.glints:
		sprite.visible = sprite.visible and not sprite.finished()
	for sprite: Gen4Sprite in [seen.taken] + seen.scored:
		sprite.position = at
