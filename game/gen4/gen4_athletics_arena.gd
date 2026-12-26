class_name Gen4AthleticsArena
extends RefCounted

## What the rules of Relay Run and Pennant Capture share, where the Pokémon are flicked about: the pen, the change of
## runner, the walls and the rivals' turns. Places are 4096ths of a pixel.

const TEAMS: int = 4
const TEAM: int = 3
const STARS: int = 5
const FLICK: int = 30 ## Steps the pen is down at most.
const HELD: int = 255 ## Whoever holds it longer brakes everybody.
const REACH: int = 80
const BRAKE: int = 3 * Gen4Fixed.ONE
const BUMP_MOST: int = 11 * Gen4Fixed.ONE
const BUMPED_FOR: int = 6
const BUMPS_FOR: int = 18
enum Met { NOTHING, EDGE, CORNER = 5, INSIDE = 9 } ## What of a wall stops one: an edge, from the top around, a corner, from the first, or, once inside, the nearest edge.
const OUTWARD: Array[Vector2i] = [Vector2i.ZERO, Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i(-1, -1), Vector2i(1, -1), Vector2i(1, 1), Vector2i(-1, 1)]


class Member: ## One of the three.
	var numbers: Array[int] = []
	var middle: int ## Rows from the ground it stands on to its picture's middle,
	var core: int ## and to that of the circle others bump into,
	var girth: int ## with its radius.

	func _init(of: Array[int], rows: Vector2i, radius: int) -> void:
		numbers = of
		middle = rows.x
		core = rows.y
		girth = radius


class Racer: ## A team, by the one that is out for it.
	var mons: Array[Member] = []
	var mon: int = 0
	var at: Vector2i
	var pace := Vector2i.ZERO
	var swapping: int = 0 ## Steps since the next was called.
	var still: int = 0 ## Steps after a bump.
	var stopped_by: int = Met.NOTHING
	var asked: bool = false ## To run on, by a flick
	var from := Vector2i.ZERO
	var to := Vector2i.ZERO

	func core() -> Vector2i: ## In pixels.
		return at / Gen4Fixed.ONE + Vector2i(0, mons[mon].core)


var clock: int
var events: Array[Array] = [] ## Of this step.
var _random: Gen3Random
var _racers: Array[Racer] = []
var _down: bool = false
var _drags: bool = false
var _held: int = 0
var _brakes: bool = false
var _due: int = 0
var _thinks: int = 0 ## The rival whose turn it is.


# --- What an event tells ---------------------------------------------------------------------------------------------

func _is_free(_one: Racer) -> bool: ## To be flicked.
	return true


func _is_begun(_pen: Vector2i) -> bool: ## A flick, by the pen put down there.
	return false


func _go_on(_team: int) -> void: ## The change of runner.
	pass


func _run_on(_team: int) -> void: ## As its flick tells.
	pass


func _decide(_team: int) -> void:
	pass


static func _by_stars(rows: PackedByteArray, stars: Array[int]) -> Array[int]: ## Of each row the number for its star.
	var out: Array[int] = []
	for row: int in stars.size():
		out.append(rows.decode_s32((row * STARS + stars[row]) * 4))
	return out


# --- What moves them -------------------------------------------------------------------------------------------------

func _command(team: int, pen: Vector2i) -> void: ## [constant Gen4Pad.NO_TOUCH] for the rivals, and while it is up.
	var down: bool = pen != Gen4Pad.NO_TOUCH
	var first: bool = down and not _down
	var one: Racer = _racers[team]
	if team == 0:
		_down = down
	if not _is_free(one):
		_go_on(team)
		_let_go(one, team == 0)
		return
	if team == 0 and first:
		if _is_begun(pen):
			_drags = true
			one.from = pen * Gen4Fixed.ONE
			one.to = one.from
	elif down:
		_brakes = _brakes or _held >= HELD
		_held = mini(_held + 1, HELD)
		if not _drags:
			return
		one.to = pen * Gen4Fixed.ONE
	elif team == 0 and _drags:
		one.asked = _held <= FLICK
		_drags = false
		_brakes = false
	if one.asked:
		one.asked = false
		_run_on(team)
	if not down:
		_let_go(one, team == 0)


func _let_go(one: Racer, own: bool) -> void:
	one.from = Vector2i.ZERO
	one.to = Vector2i.ZERO
	if own:
		_drags = false
		_held = 0


func _swap(one: Racer, away: int, back: int) -> bool: ## Steps until the next has been called, and until it runs; whether it does now.
	if one.swapping == 0:
		return false
	one.swapping += 1
	if one.swapping == away + 1:
		one.mon = (one.mon + 1) % TEAM
	if one.swapping <= away + back:
		return false
	one.swapping = 0
	return true


func _slow_down(one: Racer, by: int) -> void:
	var toward: Vector2i = Gen4Fixed.unit(one.pace)
	var most: int = by + (BRAKE if _brakes else 0)
	var less := Vector2i(Gen4Fixed.times(toward.x, most), Gen4Fixed.times(toward.y, most))
	one.pace = one.pace - less if Gen4Fixed.length(one.pace) >= Gen4Fixed.length(less) else Vector2i.ZERO


func _think(every: int) -> void: ## The three rivals one after the other.
	_due -= 1
	if _due <= 0:
		_due = every
		_thinks = maxi(_thinks, 1)
	if _thinks > 0:
		_decide(_thinks)
		_thinks = (_thinks + 1) % TEAMS


func _best(worth: Array[int]) -> int: ## One of those worth most.
	var best: Array = range(worth.size()).filter(func(cell: int) -> bool: return worth[cell] == worth.max())
	return best[_random.next() % best.size()]


# --- Walls -----------------------------------------------------------------------------------------------------------

func _stop_at(one: Racer, before: Vector2i, box: Rect2i) -> int: ## Whether a wall, in pixels, stops it on its way: a [enum Met].
	var met: Array = _meet(before, one.at, one.mons[one.mon].girth, box)
	if met[0] >= Met.INSIDE or met[0] > Met.NOTHING and met[0] != one.stopped_by:
		one.at = met[1]
	return met[0]


static func _meet(before: Vector2i, at: Vector2i, girth: int, box: Rect2i) -> Array: ## By what it is stopped, and where. `ov96_021FF2A0`
	var corners: Array[Vector2i] = [box.position, Vector2i(box.end.x, box.position.y), box.end, Vector2i(box.position.x, box.end.y)]
	var start: Vector2i = before / Gen4Fixed.ONE
	for edge: int in 4:
		var from: Vector2i = corners[edge] + OUTWARD[Met.EDGE + edge] * girth
		var to: Vector2i = corners[(edge + 1) % 4] + OUTWARD[Met.EDGE + edge] * girth
		var met: Array = Gen4Fixed.crossing(from, to, start, at / Gen4Fixed.ONE)
		if not met.is_empty():
			return [Met.EDGE + edge, met[0] * Gen4Fixed.ONE]
		if start.x == from.x and start.y >= mini(from.y, to.y) and start.y <= maxi(from.y, to.y):
			return [Met.EDGE + edge, before]
	for corner: int in 4:
		var spot: Vector2i = corners[corner] * Gen4Fixed.ONE
		if Gen4Fixed.length(at - spot) <= girth * Gen4Fixed.ONE:
			return [Met.CORNER + corner, before + Gen4Fixed.scaled(at - before, _share(at - before, spot, girth * Gen4Fixed.ONE))]
	return _leave(at, girth, box)


static func _leave(at: Vector2i, girth: int, box: Rect2i) -> Array: ## One that is inside, by the nearest edge.
	var first: Vector2i = box.position * Gen4Fixed.ONE
	var last: Vector2i = box.end * Gen4Fixed.ONE
	if at != at.clamp(first, last):
		return [Met.NOTHING]
	var across: int = mini(at.x - first.x, last.x - at.x)
	var down: int = mini(at.y - first.y, last.y - at.y)
	if across <= down:
		return [Met.INSIDE + 3, Vector2i(first.x - girth * Gen4Fixed.ONE, at.y)] if at.x - first.x < last.x - at.x else [Met.INSIDE + 1, Vector2i(last.x + girth * Gen4Fixed.ONE, at.y)]
	return [Met.INSIDE, Vector2i(at.x, first.y - girth * Gen4Fixed.ONE)] if at.y - first.y < last.y - at.y else [Met.INSIDE + 2, Vector2i(at.x, last.y + girth * Gen4Fixed.ONE)]


static func _share(by: Vector2i, corner: Vector2i, girth: int) -> int: ## `ov96_021FF67C`: measured from the field's corner instead of the wall's, and too large for its registers.
	var square: int = Gen4Fixed.wrapped(Gen4Fixed.length(by) * Gen4Fixed.length(by))
	var along: int = Gen4Fixed.wrapped(Gen4Fixed.dot(by, corner))
	var beyond: int = Gen4Fixed.wrapped(Gen4Fixed.length(corner) * Gen4Fixed.length(corner) - girth * girth)
	var root: int = Gen4Fixed.root(Gen4Fixed.wrapped(along - Gen4Fixed.wrapped(beyond * square)))
	return mini(Gen4Fixed.ratio(root - along, square), Gen4Fixed.ratio(-(along + root), square))
