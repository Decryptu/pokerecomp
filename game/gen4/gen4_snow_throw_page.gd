class_name Gen4SnowThrowPage
extends Gen4AthleticsEvent

## Snow Throw as it is seen: the rivals around the field on the top screen, the player's three from behind on the
## touch screen. The rules are [Gen4SnowThrow]'s.

const NUMBERS: int = 3 ## Of [constant Gen4Athlete.NUMBERS].
const FIELD: Array[int] = [21, 20, 19, 18] ## Characters, cells, sequences, colours: what lies in the snow,
const MARKS: Array[int] = [17, 16, 15, 14] ## what tells about it,
const OWN: Array[int] = [13, 12, 11, 10] ## and the player's three.
const FIGURES: int = 9 ## The map they are cut from.
enum Part { BALL, SHADOW, DAZED, BREAKS } ## Sequences of FIELD,
enum Mark { TIRED, TEAM, CLOCK = 5, SCORED = 6 } ## and of MARKS.
enum Pose { TIRED = 0, STANDS = 1, THROWS = 4, HIT = 7, DAZED = 10 } ## Of OWN, one for each of the three but the first.
enum Sound { DAZED = 0x890, HIT = 0x8B0, THROWS = 0x8AC, SCORED = 0x88F, GROWS = 0x8B1, BREAKS = 0x8B3 }
const FIRST_CELLS: Array[int] = [4, 12, 20] ## Of those the pictures of the three are put in.
const RIVALS: Array[Vector2i] = [Vector2i(246, 170), Vector2i(248, 130), Vector2i(249, 100), Vector2i(199, 70), Vector2i(175, 70), Vector2i(150, 70), Vector2i(82, 100), Vector2i(63, 130), Vector2i(37, 170)]
const DEPTHS: Array[int] = [32, 34, 36, 38, 39, 40, 37, 35, 33] ## Their orders,
const BALLS: int = 20 ## those of the balls from the nearest,
const BROKEN: int = 5 ## of what is left of them,
const SHADOWS: int = 1000
const THREE: int = 19 ## and the last of the player's.
const TIES: Array[int] = [11, 10, 9, 8, 7, 6, 3, 4, 5, 2, 1, 0] ## Which ball is nearer of those on one row.
const MARKED: int = 4
const WAYS: Array[Gen4Athlete.Way] = [Gen4Athlete.Way.LEFT, Gen4Athlete.Way.DOWN, Gen4Athlete.Way.RIGHT] ## By team.
const DAZED_UP: Array[int] = [25, 40] ## By how high one is.
const OWN_AT := Vector2i(16, 88) ## From the touch screen's corner, and lower by what the picture leaves free.
const OWN_APART: int = 50
const OWN_UP: int = 16 ## The marks over them.
const BALL_UP: int = 8
const BEGUN: int = 13 ## Steps everything has been in motion before the field is seen.
const SHAKES: int = 10
const SHAKE: int = 8
const CLOCK := Vector2i(8, 8)
const DIGITS: Array[int] = [24, 40]
const NAMES: Array[Rect2i] = [Rect2i(24, 2, 8, 2), Rect2i(13, 2, 8, 2), Rect2i(2, 2, 8, 2)]
const TEAMS_AT: Array[Vector2i] = [Vector2i(184, 24), Vector2i(96, 24), Vector2i(8, 24)]
const NAME := Rect2i(5, 19, 8, 2)
const SCORE_AT := Vector2i(19, 16) ## In tiles.
const EMBLEM := Rect2i(0, 16, 4, 4)
const EMBLEM_AT := Vector2i(0, 18)


class Seen: ## What is seen of a ball.
	var ball: Gen4TallSprite
	var shadow: Gen4TallSprite
	var broken: Gen4TallSprite
	var breaks: bool = false


class Own: ## One of the player's.
	var picture: Gen4Sprite
	var tired: Gen4Sprite
	var dazed: Gen4Sprite
	var scored: Gen4Sprite
	var pose: Pose = Pose.STANDS
	var throws: bool = false
	var size: int = 0 ## Of its ball.


var game: Gen4SnowThrow
var _seen: Array[Seen] = []
var _own: Array[Own] = []
var _tired: Array[Gen4Sprite] = [] ## The rivals' marks.
var _dazed: Array[Gen4Sprite] = []
var _figures: Array[Gen4Sprite] = []
var _on_top: Array[Array] = [] ## What never changes its order, on either screen.
var _under: Array[Array] = []
var _name: Gen4Window
var _shaken: int = SHAKES


func told_on() -> Gen4Surface:
	return top


func dress() -> void:
	graphics = &"a/2/1/7"
	lay([[top, 1, 3, 1, 2], [bottom, 3, 3, 4, 6], [bottom, 2, 2, 5, 7], [bottom, 1, 1, 5, 8]])
	top.colours.load(files, graphics, 0, 0, 1)
	bottom.colours.load(files, graphics, 3)
	top.set_priority(0, 2)
	bottom.set_priority(0, 0)
	keep_digits(graphics, FIGURES)
	bottom.layer(1).copy_map(_digits["entries"], int(_digits["width"]), EMBLEM, EMBLEM_AT)
	_name = write_name(bottom, 0, NAME, 0)
	game = Gen4SnowThrow.new(run.random)
	var numbers: PackedByteArray = files.member(Gen4Athlete.NUMBERS, NUMBERS)
	for index: int in Gen4AthleticsRun.TEAMS * Gen4Athletics.TEAM:
		game.add([star(index, Gen4Performance.Stat.SKILL), star(index, Gen4Performance.Stat.POWER), star(index, Gen4Performance.Stat.SKILL), star(index, Gen4Performance.Stat.STAMINA)] as Array[int], numbers)
		_add_ball()
	_add_own()
	_add_rivals()
	for x: int in DIGITS:
		_figures.append(shared(Shared.DIGITS, Vector2i(x, CLOCK.y), 0, top))
		_figures[-1].visible = true
	_on_top.append([[part(top, MARKS, Mark.CLOCK, 0, CLOCK, 3, true)] + _figures, 2])
	for step: int in BEGUN:
		top.step_sprites()
		bottom.step_sprites()
	refresh()


func _add_ball() -> void:
	var out := Seen.new()
	out.ball = tall(FIELD, Part.BALL, Vector2i.ZERO, 3, 0)
	out.shadow = tall(FIELD, Part.SHADOW, Vector2i.ZERO, 3, 0)
	out.broken = tall(FIELD, Part.BREAKS, Vector2i.ZERO, 3, 0)
	for sprite: Gen4TallSprite in [out.ball, out.shadow, out.broken]:
		sprite.under = Gen4SnowThrow.UNDER
		sprite.visible = false
	_seen.append(out)


func _add_own() -> void:
	var sheet: Gen4Cells = cells(OWN)
	var palette: Gen4Palette = colours(OWN[3])
	for index: int in Gen4Athletics.TEAM:
		var mon: Dictionary = run.teams[0]["mons"][index]
		var made: Array = Gen4Pics.picture(data, mon, Gen4Pics.Face.BACK)
		sheet.paint(FIRST_CELLS[index], made[0].image(0))
		palette.put(made[1], (index + 1) * Gen4Palette.ROW, Gen4Palette.ROW)
	for index: int in Gen4Athletics.TEAM:
		var at: Vector2i = _own_at(index)
		var one := Own.new()
		one.picture = part(bottom, OWN, Pose.STANDS + index, 0, at, 3, true)
		one.picture.change_cells(sheet)
		one.picture.palette = palette
		one.tired = part(bottom, OWN, Pose.TIRED, 0, at - Vector2i(0, OWN_UP), 3)
		one.dazed = part(bottom, FIELD, Part.DAZED, 0, at - Vector2i(0, OWN_UP), 3)
		one.scored = part(top, MARKS, Mark.SCORED, 2, Vector2i.ZERO, 2)
		_under.append_array([[one.picture, THREE - index], [[one.tired, one.dazed], MARKED]])
		_own.append(one)


func _own_at(index: int) -> Vector2i:
	return OWN_AT + Vector2i(OWN_APART * index, Gen4Pics.height(data, run.teams[0]["mons"][index], Gen4Pics.Face.BACK))


func _add_rivals() -> void:
	var shadows: Array[Gen4Sprite] = []
	var teams: Array[Gen4Sprite] = []
	for index: int in RIVALS.size():
		var one: Gen4Athlete = add_athlete(Gen4Athletics.TEAM + index, [top] as Array[Gen4Surface], 3, 0)
		one.look(WAYS[index / Gen4Athletics.TEAM])
		one.stand(RIVALS[index])
		var up := Vector2i(0, DAZED_UP[int(one.is_high)])
		_dazed.append(part(top, FIELD, Part.DAZED, 0, RIVALS[index] - up, 3))
		_tired.append(part(top, MARKS, Mark.TIRED, 0, RIVALS[index] - up, 3))
		shadows.append_array(one.shadow.parts)
		_on_top.append_array([[one.picture.parts, DEPTHS[index]], [one.ring.parts, DEPTHS[index] + Gen4Athlete.BELOW]])
	for team: int in NAMES.size():
		write_name(top, 0, NAMES[team], team + 1)
		teams.append(part(top, MARKS, Mark.TEAM + team + 1, 0, TEAMS_AT[team], 3, true))
	_on_top.append_array([[teams, 3], [_dazed + _tired, MARKED], [shadows, SHADOWS - 1]])


func pens() -> Array[Vector2i]:
	return [_own_at(0), _own_at(1), _own_at(2)]


# --- Playing ---------------------------------------------------------------------------------------------------------

func play(pad: Gen4Pad) -> bool:
	run.orders += int(pad.touched)
	game.step(pad.touch)
	clock = (game.clock / SECOND + 1) * SECOND
	for index: int in game.balls.size():
		if game.balls[index].hit:
			run.did(index / Gen4Athletics.TEAM, index % Gen4Athletics.TEAM, Gen4AthleticsRun.Did.SCORED)
	for index: int in game.events:
		run.did(index / Gen4Athletics.TEAM, index % Gen4Athletics.TEAM, Gen4AthleticsRun.Did.FAILED)
	return game.clock > 0


func settle() -> void:
	scores[0] = game.points(0)


func settle_rivals() -> void:
	for team: int in Gen4AthleticsRun.TEAMS:
		scores[team] = game.points(team)


# --- As it is seen -----------------------------------------------------------------------------------------------------

func refresh() -> void:
	if game.clock > 0: ## The last step is not seen.
		_show_field()
	_shaken = mini(_shaken + 1, SHAKES)
	var down: int = SHAKE if _shaken < SHAKES and _shaken % 2 == 1 else 0
	bottom.layer(1).scroll.y = -down
	bottom.layer(2).scroll.y = -down
	_name.position.y = NAME.position.y * Nds2d.TILE + down


func _show_field() -> void:
	var seconds: int = game.clock / SECOND
	_figures[0].play(seconds / 10 + 1)
	_figures[1].play(seconds % 10 + 1)
	show_score(bottom.layer(1), SCORE_AT, game.points(0))
	for index: int in _own.size():
		_show_own(index)
	for index: int in athletes.size():
		_show_rival(index)
	for index: int in _seen.size():
		_show_ball(index)
	_arrange_balls()


static func on_screen(at: Vector2i) -> Vector2i: ## `ov96_02204134`: a place of the field, in whole numbers, from the top screen's corner.
	var far: float = 24.0 - at.y
	var y: float = Vector2(4.0 / ((at.y - 57.0) * (at.y - 57.0) + 1.0) + (11.0 + at.y * at.y * at.y / 7600.0 - far * far * far / 4400.0 - 1.0), 0.0).x
	return Vector2i(Vector2(at.x * 0.34782608695652173 + 10.0 - (y - 10.0) * 0.6451612903225806 * (64.0 - at.x) / 64.0, y) * Nds2d.TILE)


static func _over(at: Vector2i) -> Vector2i: ## The ball over its shadow.
	return at - Vector2i(0, BALL_UP + at.y / 20)


func _show_ball(index: int) -> void:
	var ball: Gen4SnowThrow.Snow = game.balls[index]
	var seen: Seen = _seen[index]
	var on: bool = ball.state in [Gen4SnowThrow.Ball.FLIES, Gen4SnowThrow.Ball.HELD]
	seen.ball.visible = on
	seen.shadow.visible = ball.state == Gen4SnowThrow.Ball.FLIES
	if on:
		var at: Vector2i = on_screen(ball.at / Gen4Fixed.ONE)
		var by: float = floorf((312.0 + at.y) / 752.0 * (1.0 + ball.size / 3.0) * Gen4Fixed.ONE) / Gen4Fixed.ONE
		seen.shadow.at = at
		seen.ball.at = _over(at)
		for sprite: Gen4TallSprite in [seen.ball, seen.shadow, seen.broken]:
			sprite.scale = Vector2(by, by)
		if index < _own.size() and ball.size != _own[index].size:
			_own[index].size = ball.size
			sound(Sound.GROWS)
	elif ball.state == Gen4SnowThrow.Ball.BREAKS and not seen.breaks:
		seen.broken.show(Part.BREAKS, seen.ball.at)
		if index < _own.size():
			_own[index].size = 0
			sound(Sound.BREAKS)
	seen.breaks = ball.state == Gen4SnowThrow.Ball.BREAKS


func _arrange_balls() -> void: ## `ov96_02203970`
	var by_row: Array = range(_seen.size())
	by_row.sort_custom(func(one: int, other: int) -> bool:
		var down: int = _seen[one].ball.at.y - _seen[other].ball.at.y
		return down > 0 or down == 0 and TIES[one] < TIES[other])
	for screen: int in 2:
		var rows: Array[Array] = [_on_top, _under][screen].duplicate(true)
		rows.append([_seen.map(func(seen: Seen) -> Gen4Sprite: return seen.shadow.parts[screen]), SHADOWS])
		for place: int in by_row.size():
			rows.append_array([[_seen[by_row[place]].ball.parts[screen], BALLS + place], [_seen[by_row[place]].broken.parts[screen], BROKEN + place]])
		in_order(3, rows)


func _daze() -> void:
	if not playing(&"effect"):
		sound(Sound.DAZED)


func _show_own(index: int) -> void:
	var one: Own = _own[index]
	var mon: Gen4SnowThrow.Thrower = game.mons[index]
	var ball: Gen4SnowThrow.Snow = game.balls[index]
	var flies: bool = ball.state == Gen4SnowThrow.Ball.FLIES
	one.tired.visible = mon.look == Gen4SnowThrow.Look.TIRED
	one.dazed.visible = mon.look == Gen4SnowThrow.Look.DAZED
	if ball.hit:
		one.scored.position = _over(on_screen(ball.at / Gen4Fixed.ONE))
		one.scored.visible = true
		one.scored.play(Mark.SCORED, true)
		sound(Sound.SCORED)
	if mon.hit:
		sound(Sound.HIT)
	if mon.look == Gen4SnowThrow.Look.DAZED:
		one.pose = Pose.DAZED
		_daze()
	elif mon.hit:
		one.pose = Pose.HIT
		_shaken = 0
	elif flies and not one.throws:
		one.pose = Pose.THROWS
		one.throws = true
		sound(Sound.THROWS)
	elif one.pose == Pose.DAZED or one.picture.finished():
		one.pose = Pose.STANDS
	one.throws = one.throws and flies
	one.picture.play(one.pose + index)


func _show_rival(index: int) -> void:
	var one: Gen4Athlete = athletes[index]
	var number: int = Gen4Athletics.TEAM + index
	var mon: Gen4SnowThrow.Thrower = game.mons[number]
	var ball: Gen4SnowThrow.Snow = game.balls[number]
	_tired[index].visible = mon.look == Gen4SnowThrow.Look.TIRED
	_dazed[index].visible = mon.look == Gen4SnowThrow.Look.DAZED
	if mon.look == Gen4SnowThrow.Look.DAZED:
		one.look(one.way, Gen4Athlete.Pace.TURN)
		_daze()
	elif mon.hit:
		one.look(one.way, Gen4Athlete.Pace.SHIVER)
	elif ball.state == Gen4SnowThrow.Ball.FLIES and ball.at / Gen4Fixed.ONE == Gen4SnowThrow.PLACES[number]:
		one.look(one.way, Gen4Athlete.Pace.CHEER)
	elif one.pace == Gen4Athlete.Pace.TURN or one.picture.finished():
		one.look(one.way, Gen4Athlete.Pace.WALK)
