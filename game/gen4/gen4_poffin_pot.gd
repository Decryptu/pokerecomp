class_name Gen4PoffinPot
extends RefCounted

## The batter as it is stirred (`ov83_0223F7F4.c`), at thirty steps a second: how fast it turns, what goes wrong
## meanwhile, which way it is wanted and when it is done. The angles are the hardware's, 65536 to a turn.

enum Burn { NONE, BURNT, SOON }
const MIDDLE := Vector2i(128, 96)
const LAST: int = 2 ## Of the three stages; nothing overflows there.
const MOST_STEPS: int = 600 ## To a stage,
const MOST_TURNS: int = 16 ## or this many turns the right way.
const WANING_STEPS: int = 60 ## The batter of a stage goes in the last steps or turns of it.
const WANING_TURNS: int = 5
const SOLID: int = 31
const SLOW: int = 910
const FAST: int = 3640
const SWOLLEN: float = 0.25
const NEAR: int = 16 ## The spoon does half as much this close to the middle, and nothing outside of the batter.
const RIM: int = 8
const RADIUS: int = 64
const SPEED: int = 160
const GRIP: Array[int] = [161, 141, 141] ## By stage, 4096ths of the spoon's speed that the batter takes.
const DRAG: Array[int] = [64, 72, 80]
const ROUND: int = 427 ## Around the circle the spoon is taken to draw.
const TOO_FAST: int = 30
const TOO_SLOW: int = 90
const MOST_FAULTS: int = 9999
const UNTIL_TURN: Array[int] = [150, 120, 90]
const MORE_UNTIL_TURN: int = 60
const CHANCES: int = 5
const EVEN: int = 2
const PERFECT: int = 1800 ## Steps, against which the time taken makes the flavours weaker or stronger.
const LEAST_SMOOTHNESS: int = 15

var stage: int = 0
var spin: int = 0 ## Clockwise when positive.
var angle: int = 0
var solid: int = SOLID ## Of this stage's batter.
var steps: int = 0 ## In all.
var overflowed: int = 0 ## How many times.
var burnt: int = 0
var leftwards: bool = false ## The way the batter is wanted to turn.
var called: bool = true ## The way was said again on this step,
var spilt: bool = false ## the batter ran over,
var burning: Burn = Burn.NONE ## or it began to stick.
var random := RandomNumberGenerator.new()
var _turns: int = 0
var _stage_steps: int = 0
var _fast: int = 0
var _slow: int = 0
var _warned: bool = false
var _until: int = 0
var _odds: int = EVEN ## Of [const CHANCES], one more for each time the way stayed.
var _pen := MIDDLE
var _held: bool = false
var _stirred: int = 0


func _init(dice: RandomNumberGenerator = null) -> void:
	random = dice if dice != null else random
	_choose()
	_until -= 1


func step(touch: Vector2i) -> bool: ## [param touch] is the pen's, or [constant Gen4Pad.NO_TOUCH]; whether the Poffin is done.
	if _next_stage():
		return true
	_turn(_push())
	_follow(touch)
	_judge()
	called = steps == 0
	if not backwards():
		if _until < 0:
			_choose()
		_until -= 1
	steps += 1
	return false


func backwards() -> bool:
	return spin != 0 and leftwards != (spin < 0)


func slow() -> bool:
	return absi(spin) <= SLOW


func size() -> float: ## Of the batter, which swells as it turns.
	return 1.0 + SWOLLEN * maxi(absi(spin) - SLOW, 0) / (FAST - SLOW)


func _push() -> int:
	var away: int = int(Vector2(_pen - MIDDLE).length())
	if away < NEAR:
		return _stirred / 2
	return 0 if away > RIM + int(size() * RADIUS) else _stirred


func _follow(touch: Vector2i) -> void: ## The batter feels it on the next step only.
	var before: Vector2i = _pen
	if touch != Gen4Pad.NO_TOUCH:
		_pen = touch
		if not _held:
			before = touch
	_held = touch != Gen4Pad.NO_TOUCH
	_stirred = arc(before - MIDDLE, _pen - MIDDLE) * SPEED


static func arc(from: Vector2i, to: Vector2i) -> int: ## `ApproximateArcLength`: the way along `(y, x)`, which is not quite the tangent.
	var length: float = Vector2(from).length()
	if length == 0.0:
		return 0
	var along := Vector2i(roundi(from.y * 4096 / length), roundi(from.x * 4096 / length))
	var moved: Vector2i = to - from
	var out: int = absi((along.x * moved.x + along.y * moved.y) >> 12)
	return out if from.x * to.y - to.x * from.y > 0 else -out


func _next_stage() -> bool:
	if _stage_steps == MOST_STEPS or _turns >= MOST_TURNS:
		if stage == LAST:
			return true
		stage += 1
		_stage_steps = 0
		_turns = 0
	solid = mini(SOLID, mini(SOLID * (MOST_STEPS - _stage_steps) / WANING_STEPS, SOLID * (MOST_TURNS - _turns) / WANING_TURNS))
	_stage_steps += 1
	return false


func _turn(push: int) -> void:
	spin += push * GRIP[stage] >> 12
	spin = clampi(signi(spin) * maxi(absi(spin) - DRAG[stage], 0), -FAST, FAST)
	var before: int = angle
	angle = (angle + spin / SPEED * 0xFFFF / ROUND) & 0xFFFF
	if leftwards and spin < 0 and before < angle or not leftwards and spin >= 0 and before > angle:
		_turns += 1


func _judge() -> void:
	spilt = false
	burning = Burn.NONE
	if absi(spin) >= FAST and stage != LAST:
		_fast += 1
		_warned = false
		if _fast >= TOO_FAST:
			_fast = 0
			spilt = true
			overflowed = mini(overflowed + 1, MOST_FAULTS)
	elif not slow():
		_warned = false
	else:
		_slow += 1
		if _slow >= TOO_SLOW:
			_slow = 0
			burning = Burn.BURNT if _warned else Burn.SOON
			burnt = mini(burnt + int(_warned), MOST_FAULTS)
			_warned = true


func _choose() -> void:
	var drawn: int = random.randi()
	var left: bool = drawn % CHANCES <= _odds
	if left != leftwards:
		_odds = EVEN
	elif left:
		_odds = maxi(_odds - 1, 0)
	else:
		_odds = mini(_odds + 1, CHANCES - 1)
	leftwards = left
	called = true
	_until = UNTIL_TURN[stage] + drawn % MORE_UNTIL_TURN


func poffin(berry: Array, dice: Gen3Random) -> Dictionary: ## `ov83_0223FFD4` for one: [param berry] is its five flavours and smoothness. Too many flavours below nothing make it foul.
	var tastes: Array = range(Gen4Poffins.FLAVORS).map(func(flavor: int) -> int: return int(berry[flavor]) - int(berry[(flavor + 1) % Gen4Poffins.FLAVORS]))
	var weak: int = tastes.filter(func(taste: int) -> bool: return taste < 0).size()
	var worth: int = _rounded(PERFECT * 1000 / maxi(steps, 1), 10)
	tastes = tastes.map(func(taste: int) -> int: return maxi(_rounded(maxi(taste - weak, 0) * worth, 100) - burnt - overflowed, 0))
	return Gen4Poffins.make(tastes, maxi(int(berry[Gen4Poffins.FLAVORS]) - 1, LEAST_SMOOTHNESS), dice, weak >= Gen4Poffins.FLAVORS - 1)


static func _rounded(value: int, by: int) -> int:
	return (value + by / 2) / by
