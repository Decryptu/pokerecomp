class_name Gen4CirclePushPage
extends Gen4AthleticsEvent

## Circle Push as it is seen: the stage on the touch screen and [Gen4CirclePushBoard] over it. The rules are
## [Gen4CirclePush]'s, and what they come to is seen on the step after.

const NUMBERS: int = 1 ## Of [constant Gen4Athlete.NUMBERS],
const GIRTHS: int = 11
const CIRCLES: Array[int] = [3, 2, 1, 0] ## Characters, cells, sequences, colours: one for each kind,
const SIGNS: Array[int] = [28, 27, 26, 25] ## and what is told over an athlete.
const POINTS: int = 3 ## The first of its sequences for points, one for each kind.
const BANNER_COLOURS: int = 8
enum Order { POINTS = 2, MARKS, DAZED, ATHLETES = 6, RINGS = 18, SHADOWS = 30 }
enum Sound { DAZED = 0x890, ENDED = 0x8CF, CHANGED = 0x89F, HURRY = 0x6D7 }
const TOLD: Array[int] = [0x88D, 0x88D, 0x88E, 0x88F] ## By kind.
const HURRY_FROM: Array[int] = [0x20, 0x1C] ## The part of the time from which a round tells it: the first, and the others.
const DAZED_UP: Array[int] = [0, 8, 8, 16] ## By a byte of its performance.
const LAST := Vector2i(255, 255)
const BEGUN: int = 15 ## Steps everything has been in motion as it is seen.

const BORDER: int = 7 ## The map that shows how much time there is,
const SIDES: Array[Vector3i] = [Vector3i(18, 2, 6), Vector3i(28, 4, 9), Vector3i(26, 20, 13), Vector3i(2, 18, 9), Vector3i(4, 2, 5)] ## how it goes, where each side begins and how many squares it has,
const ALONG: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP, Vector2i.RIGHT]
const SQUARE: int = 2 ## of so many tiles,
const LIT := Rect2i(14, 2, 4, 2) ## and what lights up as it is over.
const LIT_TILES := Vector2i(0x122, 0x142)

const SINKS: Array[Vector2] = [Vector2(1.0, 0), Vector2(0.9, 2), Vector2(0.8, 6), Vector2(0.7, 10), Vector2(0.6, 14), Vector2(0.5, 16)] ## How large one is that has left the stage, and by how much it is lower at its near side: two steps each.
const NEAR_SIDE: int = 176
const HOPS: Array[int] = [-3, -5, -6, -5, -3, 0] ## Three times, as the circles change.
const HOP_TIMES: int = 3
const TOLD_HOPS: Array[int] = [-4, -6, -6, -4]
const PARTS: int = 12 ## Sixteenths of a circle's own colour,
const FADES: int = 5 ## and in how many steps they go.
const BANNER: int = 128 ## Rows it is over the screen or under it,
const BANNER_COMES: int = 5 ## the steps in which it comes and goes,
const BANNER_STAYS: int = 25 ## and until it does.


class Seen: ## What is seen of an athlete, besides itself.
	var dazed: Gen4Sprite
	var points: Gen4Sprite
	var out: int = 0 ## Steps since it left the stage.
	var jumps: bool


var game: Gen4CirclePush
var _board: Gen4CirclePushBoard
var _seen: Array[Seen] = []
var _circles: Array[Gen4Sprite] = []
var _border: PackedInt32Array
var _hurried: bool = false
var _sent: int = 0 ## The arrangement of the circles, a step after it was chosen,
var _change: int = -1 ## and the steps since they changed.
var _hop: int = 0 ## Of the player's three,
var _teller: int = -1 ## and who has just been told its points,
var _tells: int = 0 ## for how many steps.
var _step: int = 0


func dress() -> void:
	graphics = &"a/1/6/7"
	lay([[bottom, 0, 3, 5, 6], [bottom, 1, 2, 5, BORDER], [bottom, 2, 0, 9, 10]])
	bottom.colours.load(files, graphics, 4)
	paint_layer(bottom.layer(2), BANNER_COLOURS)
	_border = bottom.layer(1).entries.duplicate()
	game = Gen4CirclePush.new(run.random, files.member(&"table/athletic_circles"))
	_add_athletes()
	add_marks()
	_board = Gen4CirclePushBoard.new(self)
	_show_circles()
	_settle_down()
	for step: int in BEGUN:
		top.step_sprites()
		bottom.step_sprites()
	_draw_all()


func paint_layer(layer: Gen4Layer, member: int) -> void: ## With colours of its own.
	layer.palette = colours(member)
	layer.palette.flush()


func _add_athletes() -> void:
	var numbers: PackedByteArray = files.member(Gen4Athlete.NUMBERS, NUMBERS)
	for index: int in Gen4AthleticsRun.TEAMS * Gen4Athletics.TEAM:
		var one: Gen4Athlete = add_athlete(index, [bottom] as Array[Gen4Surface], 1, 0, GIRTHS)
		one.stand(Gen4CirclePush.PLACES[index])
		game.add(one.middle(), Vector3i(star(index, Gen4Performance.Stat.POWER), star(index, Gen4Performance.Stat.STAMINA), star(index, Gen4Performance.Stat.SPEED)),
			numbers, one.ground.y - one.middle().y, one.circle().y - one.middle().y, one.girth)
		var seen := Seen.new()
		seen.dazed = part(bottom, SIGNS, 0, 0)
		seen.points = part(bottom, SIGNS, POINTS, 0)
		seen.jumps = star(index, Gen4Performance.Stat.JUMP) > 0
		_seen.append(seen)


func pens() -> Array[Vector2i]:
	return [athletes[0].middle(), athletes[1].middle(), athletes[2].middle()]


# --- Playing ---------------------------------------------------------------------------------------------------------

func play(pad: Gen4Pad) -> bool:
	if game.done():
		return false
	run.orders += int(pad.touched)
	super._move_marks()
	_draw_all()
	var over: bool = game.is_over
	var fallen: int = _seen.find_custom(func(one: Seen) -> bool: return one.out == 1)
	if _step % scores.size() == 1:
		_board.points = game.scores[0]
	if game.told.x >= 0:
		_board.tell(game.told.x / Gen4Athletics.TEAM, game.told.y)
	_board.tell_round(game.round + 1)
	_sent = game.next_arrangement
	game.step(pad.touch)
	_board.step(over, fallen)
	_board.lay(game.is_over, game.mons.find_custom(func(mon: Gen4CirclePush.Player) -> bool: return mon.state == Gen4CirclePush.State.OUT and _seen[game.mons.find(mon)].out == 0))
	_step += 1
	for row: Vector2i in game.events:
		run.did(row.x / Gen4Athletics.TEAM, row.x % Gen4Athletics.TEAM, row.y as Gen4AthleticsRun.Did)
	return true


func settle() -> void:
	scores.assign(game.scores)


func _move_marks() -> void: ## They follow a step later: [method play] does it before the athletes go on.
	if not running():
		super()


# --- As it is seen -----------------------------------------------------------------------------------------------------

func _draw_all() -> void:
	if _sent != game.arrangement:
		game.arrange(_sent)
		_change = 0
	_show_time()
	if game.ended:
		sound(Sound.ENDED)
	if game.told.x >= 0:
		_show_points(game.told.x, game.told.y)
	for index: int in athletes.size():
		_show_athlete(index)
	_arrange()
	if game.is_over:
		_step_change()
	elif _change >= 0:
		_settle_down()


func _show_time() -> void: ## `ov96_021F295C`
	var layer: Gen4Layer = bottom.layer(1)
	if game.part == 0:
		layer.put_map(_border, layer.size.x)
		_hurried = false
		return
	if game.part >= Gen4CirclePush.PARTS:
		for row: int in LIT.size.y:
			layer.fill(Rect2i(LIT.position + Vector2i(0, row), Vector2i(LIT.size.x, 1)), LIT_TILES[row], 1)
	elif not _hurried and game.part >= HURRY_FROM[mini(game.round, 1)]:
		sound(Sound.HURRY)
		_hurried = true
	var left: int = mini(game.part, Gen4CirclePush.PARTS - 1)
	for side: int in SIDES.size():
		for number: int in mini(left, SIDES[side].z):
			layer.fill(Rect2i(Vector2i(SIDES[side].x, SIDES[side].y) + ALONG[side] * number * SQUARE, Vector2i.ONE * SQUARE), 0)
		left = maxi(left - SIDES[side].z, 0)


func _show_athlete(index: int) -> void:
	var one: Gen4Athlete = athletes[index]
	var mon: Gen4CirclePush.Player = game.mons[index]
	var seen: Seen = _seen[index]
	var is_own: bool = index < Gen4Athletics.TEAM
	var at: Vector2i = (mon.at / Gen4CirclePush.ONE).clamp(Vector2i.ZERO, LAST)
	var foot: Vector2i = at + Vector2i(0, mon.feet)
	if mon.state == Gen4CirclePush.State.OUT:
		_sink(one, seen, foot)
		return
	seen.out = 0
	one.show(true)
	one.shrink(Vector2.ONE)
	one.fade(mon.state == Gen4CirclePush.State.RETURNS)
	one.stand(foot, -_hop_of(index) if seen.jumps else 0)
	one.look(mon.faces, Gen4Athlete.Pace.WALK)
	one.picture.parts[0].speed = 0.0 if game.is_over else Gen4Sprite.SPEED
	seen.points.position = at
	seen.dazed.position = at - Vector2i(0, DAZED_UP[run.member(one.mon)[Gen4Athlete.Size.MARK]])
	seen.dazed.visible = mon.dazed > 0
	if is_own:
		if mon.dazed > 0 and not playing(&"effect"):
			sound(Sound.DAZED)
		marks[index].play(int(mon.state == Gen4CirclePush.State.IN and game.stands_in_ring(mon)))


func _sink(one: Gen4Athlete, seen: Seen, foot: Vector2i) -> void:
	seen.out += 1
	seen.dazed.visible = false
	var place: int = (seen.out - 2) >> 1
	one.show(place < SINKS.size())
	one.shadow.visible = false
	if place < 0 or place >= SINKS.size():
		one.stand(foot)
		return
	one.shrink(Vector2.ONE * SINKS[place].x)
	one.stand(foot + Vector2i(0, int(SINKS[place].y) * int(foot.y >= NEAR_SIDE)))


func _hop_of(index: int) -> int:
	if index == _teller:
		return TOLD_HOPS[_tells - 1] if _tells > 0 and _tells <= TOLD_HOPS.size() else 0
	return _hop if index < Gen4Athletics.TEAM else 0


func _show_points(index: int, kind: int) -> void:
	sound(TOLD[kind])
	_seen[index].points.visible = true
	_seen[index].points.play(POINTS + kind, true)
	_teller = index
	_tells = 0


func _arrange() -> void: ## `ov96_021F2FEC`: who stands lower is nearer.
	var rows: Array[Array] = [[_seen.map(func(one: Seen) -> Gen4Sprite: return one.points), Order.POINTS],
		[athletes.map(func(one: Gen4Athlete) -> Gen4Sprite: return one.shadow.parts[0]), Order.SHADOWS]]
	var by_row: Array = range(athletes.size())
	by_row.sort_custom(func(one: int, other: int) -> bool:
		var down: int = athletes[one].ground.y - athletes[other].ground.y
		return down > 0 or down == 0 and one < other)
	for place: int in by_row.size():
		var one: Gen4Athlete = athletes[by_row[place]]
		rows.append_array([[one.picture.parts[0], Order.ATHLETES + place], [one.ring.parts[0], Order.RINGS + place], [_seen[place].dazed, Order.DAZED]])
	for mark: Gen4Sprite in marks:
		rows.append([mark, Order.MARKS])
	in_order(1, rows)


# --- The circles ----------------------------------------------------------------------------------------------------------

func _show_circles() -> void:
	for one: Gen4Sprite in _circles:
		one.queue_free()
	_circles.clear()
	for ring: Gen4CirclePush.Ring in game.rings:
		_circles.append(part(bottom, CIRCLES, ring.kind, 10, ring.at, 2, true))


func _fade_circles(sixteenths: int) -> void:
	for one: Gen4Sprite in _circles:
		one.modulate.a = sixteenths / 16.0


func _step_change() -> void: ## `ov96_021F2C04`, `ov96_021F2CD0`, `ov96_021F2D68`
	_tells += 1
	if _change < 0:
		return
	_change += 1
	if _change == FADES + 3:
		_show_circles()
		sound(Sound.CHANGED)
	var hop: int = _change - BANNER_STAYS - BANNER_COMES - 2
	_hop = HOPS[hop % HOPS.size()] if hop >= 0 and hop < HOPS.size() * HOP_TIMES else 0
	var ahead: int = _change + 1 ## What needs no sprite is seen a step before.
	_fade_circles(PARTS - ahead * PARTS / FADES if ahead <= FADES else clampi(ahead - FADES - 2, 0, FADES) * PARTS / FADES)
	var banner: Gen4Layer = bottom.layer(2)
	banner.scroll.y = maxi(BANNER - ahead * BANNER / BANNER_COMES, 0) - clampi(ahead - BANNER_STAYS, 0, BANNER_COMES) * BANNER / BANNER_COMES


func _settle_down() -> void: ## `ov96_021F2D98`
	_change = -1
	_teller = -1
	_hop = 0
	bottom.layer(2).scroll.y = BANNER
	_fade_circles(PARTS)
