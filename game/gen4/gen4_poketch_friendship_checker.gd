class_name Gen4PoketchFriendshipChecker
extends Gen4PoketchApp
## `friendship_checker`: the party walks about. Those that like their trainer come to the pen and show their hearts
## when it touches them, those that do not run from it, and two taps beside them make them all jump.

enum Act { WANDER, GATHER, FLEE, LIKE, DISLIKE, JUMP }
enum Tap { IDLE, DOWN, HELD, RELEASED, TWICE }

const ONE: int = Gen4PoketchBumpers.ONE
const PLACES: Array[Vector2i] = [Vector2i(48, 44), Vector2i(176, 44), Vector2i(48, 92), Vector2i(176, 92), Vector2i(48, 140), Vector2i(176, 140)]
const TIERS: Array[int] = [1, 35, 70, 150, 200, 255] ## Of friendship; the fourth is neither here nor there.
const NEUTRAL: int = 3
const EAGER: Array[int] = [100, 150, 175, 200] ## Hundredths of the usual speed, by how much it likes or hates.
const PEN_UP: int = 8 ## Pixels: the middle of an icon is lower than its place.
const RADIUS: int = 16
const NOTICES: int = 48 ## Pixels from the pen at which one comes or goes, minds it still, and is there.
const MINDS: int = 64
const THERE: int = 8
const CLOSE: int = 1536
const FASTEST: int = 768
const TAP_STEPS: int = 6
const FIRST_ROW: int = 1
const LEFT: int = 6 ## Moving, as the icon is drawn.
const RIGHT: int = 7
const SHADOW_OF: int = 3 ## The sequence after those of one to three hearts.
const BELOW: int = 8
const JUMP_BY: int = 8 ## Degrees.
const LANDS: int = 140
const HEIGHT: int = 20

var _balls := Gen4PoketchBumpers.new()
var _mons: Array[Dictionary] = [] ## `{icon, sign, act, likes, no_flip, species, form, jump, up}`; `likes` from -3 to 3, `jump` the degrees of it.
var _pen := Gen4Pad.NO_TOUCH
var _touched: int = -1
var _before: int = -1
var _tap: Tap = Tap.IDLE
var _since: int = 0
var _on_mon: bool = false ## The first tap was on one.


func open() -> void:
	var back: Gen4Layer = surface.layer(FRONT)
	back.load_tiles(files, Gen4Poketch.ARCHIVE, 7)
	back.fill(TILES, 0)
	colour_icons(FIRST_ROW)
	var hearts: Gen4Cells = cells(35, 36, 37)
	for mon: Dictionary in state.party:
		if bool(mon.egg):
			continue
		var at: Vector2i = PLACES[_mons.size()]
		var one: Dictionary = {"act": Act.WANDER, "likes": tier(int(mon.friendship)), "species": int(mon.species), "form": int(mon.form), "jump": 0, "up": 0}
		one.no_flip = bool(Gen4Mon.record(watch.data, one.species, one.form).no_flip)
		one.icon = icon(one.species, one.form, false, LEFT, at, 1, FIRST_ROW)
		one.sign = add(hearts, 0, at + Vector2i(0, BELOW))
		one.sign.visible = false
		_mons.append(one)
		_balls.add(at)
	_draw()


static func tier(friendship: int) -> int: ## `GetFriendshipLevel`, from -3 for hate to 3.
	var level: int = 0
	while level < TIERS.size() and friendship >= TIERS[level]:
		level += 1
	return level - NEUTRAL


func step() -> void: ## `Task_UpdateGraphics`
	_pen = held()
	_touched = -1
	if _down():
		_pen.y -= PEN_UP
		_touched = _under_pen()
		if _touched >= 0 and _touched != _before:
			cry(_mons[_touched].species, _mons[_touched].form)
	_before = _touched
	_follow_taps(tapped() != Gen4Pad.NO_TOUCH)
	for index: int in _mons.size():
		if _balls.dazed[index] > 0:
			_balls.dazed[index] -= 1
		else:
			_act(index)
	if _tap != Tap.TWICE:
		for index: int in _mons.size():
			_balls.firm[index] = _mons[index].act == Act.LIKE
		_balls.step()
		_draw()


func _down() -> bool:
	return _pen != Gen4Pad.NO_TOUCH


func _draw() -> void:
	for index: int in _mons.size():
		var mon: Dictionary = _mons[index]
		if mon.act < Act.LIKE: ## It starts its sequence again on every step, so only one that stands still moves its feet.
			mon.icon.play(RIGHT if not mon.no_flip and _balls.speeds[index].x > 0 else LEFT, true)
		_put(index)


func _put(index: int) -> void:
	var at: Vector2i = _balls.places[index] + Vector2i(ONE, ONE) / 2
	_mons[index].icon.position = Vector2(at.x >> 12, at.y + int(_mons[index].up) >> 12)
	_mons[index].sign.position = Vector2(at.x >> 12, (at.y >> 12) + BELOW)


func _under_pen() -> int: ## `CheckIfTouchingMon`
	for index: int in _mons.size():
		var away: Vector2i = _pen - Vector2i(_balls.places[index].x >> 12, _balls.places[index].y >> 12)
		if away.length_squared() < RADIUS * RADIUS:
			return index
	return -1


func _near(index: int, pixels: int) -> bool: ## `PointWithinDistance`
	var away: Vector2i = _pen * ONE - _balls.places[index]
	return (away.x >> 12) * away.x + (away.y >> 12) * away.y < pixels * pixels * ONE


# --- Taps -------------------------------------------------------------------------------------------------------

func _go(to: Tap) -> void:
	_tap = to
	_since = 0


func _follow_taps(tap: bool) -> void:
	_since += 1
	match _tap:
		Tap.IDLE:
			if tap:
				_on_mon = _touched >= 0
				_go(Tap.DOWN)
		Tap.DOWN:
			if not _down():
				_go(Tap.IDLE if _on_mon else Tap.RELEASED)
			elif _since > TAP_STEPS:
				_go(Tap.HELD)
		Tap.HELD:
			if not _down():
				_go(Tap.IDLE)
		Tap.RELEASED:
			if tap:
				_on_mon = _touched >= 0
				_go(Tap.DOWN if _on_mon else Tap.TWICE)
			elif _since > TAP_STEPS:
				_go(Tap.IDLE)
		Tap.TWICE:
			if _since == 1:
				_jump_all()
			elif not _mons.any(func(mon: Dictionary) -> bool: return mon.act == Act.JUMP):
				_go(Tap.IDLE)


func _jump_all() -> void:
	for index: int in _mons.size():
		_become(index, Act.JUMP)
		_balls.dazed[index] = 0


# --- What each of them does -------------------------------------------------------------------------------------

func _become(index: int, act: Act) -> void: ## `UpdateIconAction`
	var mon: Dictionary = _mons[index]
	if mon.act == Act.LIKE:
		mon.sign.visible = false
	mon.act = act
	mon.jump = 0
	mon.up = 0
	if act == Act.LIKE and mon.likes > 0:
		_sign(index, int(mon.likes) - 1, 0)


func _sign(index: int, sequence: int, order: int) -> void:
	var mark: Gen4Sprite = _mons[index].sign
	mark.z_index = Gen4Surface.depth(SPRITES, order)
	mark.play(sequence, true)
	mark.visible = true


func _act(index: int) -> void:
	match _mons[index].act:
		Act.WANDER: _wander(index)
		Act.GATHER: _gather(index)
		Act.FLEE: _flee(index)
		Act.LIKE: _like(index)
		Act.DISLIKE: _dislike(index)
		Act.JUMP: _jump(index)


func _wander(index: int) -> void:
	var hates: bool = _mons[index].likes < 0
	if not _down():
		var speed: int = Gen4PoketchBumpers.length(_balls.speeds[index])
		if speed > FASTEST:
			_balls.speeds[index] = Gen4PoketchBumpers.scaled(Gen4PoketchBumpers.unit(_balls.speeds[index]), speed * 96 / 100)
	elif _touched < 0:
		if _near(index, NOTICES):
			_become(index, Act.FLEE if hates else Act.GATHER)
			_act(index)
	elif _touched == index and _near(index, THERE):
		_become(index, Act.DISLIKE if hates else Act.LIKE)


func _hurry(index: int, way: Vector2i) -> void:
	_balls.speeds[index] = Gen4PoketchBumpers.unit(way) * EAGER[absi(_mons[index].likes)] / 100 / Gen4PoketchBumpers.PARTS


func _gather(index: int) -> void:
	if not _down() or not _near(index, MINDS):
		_become(index, Act.WANDER)
	elif _touched < 0 or _touched == index:
		if _near(index, THERE):
			_become(index, Act.LIKE)
		else:
			_hurry(index, _pen * ONE - _balls.places[index])


func _flee(index: int) -> void:
	if _down() and _near(index, MINDS):
		_hurry(index, _balls.places[index] - _pen * ONE)
	else:
		_become(index, Act.WANDER)


func _like(index: int) -> void:
	if _down() and _near(index, THERE):
		var way: Vector2i = _pen * ONE - _balls.places[index]
		_balls.speeds[index] = Vector2i.ZERO if Gen4PoketchBumpers.length(way) > CLOSE else way / Gen4PoketchBumpers.PARTS
	else:
		_become(index, Act.GATHER if _down() and _near(index, MINDS) else Act.WANDER)


func _dislike(index: int) -> void:
	if _down() and _near(index, THERE):
		_balls.speeds[index] = Vector2i.ZERO
	elif _down() and _near(index, MINDS):
		_become(index, Act.FLEE)
	else:
		if not _down() and _balls.speeds[index] == Vector2i.ZERO:
			_balls.speeds[index] = Gen4PoketchBumpers.anywhere()
		_become(index, Act.WANDER)


func _jump(index: int) -> void:
	var mon: Dictionary = _mons[index]
	if mon.jump == 0:
		_balls.speeds[index] = Vector2i.ZERO
		_sign(index, SHADOW_OF, 2)
		sound(PUSHED)
	mon.jump = mini(int(mon.jump) + JUMP_BY, 180)
	if mon.jump > LANDS:
		mon.sign.visible = false
	mon.up = -HEIGHT * roundi(sin(deg_to_rad(mon.jump)) * ONE)
	_put(index)
	if mon.jump == 180:
		_balls.speeds[index] = Gen4PoketchBumpers.anywhere()
		_become(index, Act.WANDER)
