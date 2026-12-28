class_name Gen5CostumeRing
extends RefCounted

## The ring of props in the Musical's dressing room (`DressUpFitting_UpdateCarousel`): it holds fourteen of them, and turns through all the player owns.

const STEP: int = 0x1249 ## Of a turn, from one prop to the next.
const SEATS: int = 14
const TURN: int = 0x10000
const MIDDLE := Vector2i(128, 80)
const RADIUS := Vector2i(72, 48)
const FULL_SIZE: int = 0x4000 ## Up to so far from the front a prop is whole,
const HALF_SIZE: int = 0x6E00 ## then it shrinks,
const NO_SIZE: int = 0x78E0 ## until nothing is left at the back.
const NEAREST: float = 28.0 ## Depths.
const LEAN: int = 8
const LIFT: int = 0x7008
const SWING: int = 0x3000 ## The most it leans.
const FAST: int = 2500
const HUM: int = 30 ## Frames from one sound of a fast turn to the next.
const REST: int = 0x30 ## A turn slower than this lets it swing back.

var seats: Array[Gen5CostumePiece] = []
var used: Dictionary[int, bool] = {} ## The props that are off the ring.
var fresh: Array = [] ## Those not yet looked at.
var angle: int = 0
var speed: int = 0
var lean: int = 0
var wheeling: bool = false ## Turning by itself, once around, to show another order.
var hum := Callable()
var _owned: Array = []
var _sorted: Array = []
var _props: Gen5Wardrobe
var _place: int = 0 ## In the row of all props.
var _wheeled: int = 0
var _goal: int = 0
var _swing: int = 0
var _quiet: int = 10


func _init(props: Gen5Wardrobe, owned: Array) -> void:
	_props = props
	_owned = owned.map(func(prop: Variant) -> int: return int(prop))
	_owned.sort()
	sort(Gen5Wardrobe.Part.ANY, 0)
	for seat: int in SEATS:
		seats.append(Gen5CostumePiece.new(_sorted[seat % _sorted.size()]))
	_place = _length() - TURN / 2
	turn(0)
	sort(Gen5Wardrobe.Part.ANY, place_after(TURN * 3 / 2))
	wheeling = true
	_goal = TURN


func _length() -> int:
	return _owned.size() * STEP


func place_after(way: int) -> int: ## The row's number so far on from the front.
	return posmod(_place + way, _length()) / STEP


func sort(part: Gen5Wardrobe.Part, first: int) -> void: ## New ones first among those that suit the part, those that fit it and the rest.
	var order: Array = _owned.duplicate()
	order.sort_custom(func(one: int, other: int) -> bool:
		var ranks := Vector2i(_props.rank(one, part), _props.rank(other, part))
		if ranks.x != ranks.y:
			return ranks.x > ranks.y
		return (one in fresh) if (one in fresh) != (other in fresh) else one < other)
	_sorted.resize(order.size())
	for index: int in order.size():
		_sorted[(first + index) % order.size()] = order[index]


func wheel() -> void:
	wheeling = true
	_wheeled = 0
	_goal = angle % STEP + TURN
	if _goal <= TURN + 2:
		_goal += STEP


func wheel_on() -> void:
	var left: int = _goal - _wheeled
	var by: int = maxi(left / 10, mini(left, 0x100))
	wheeling = left >= 0x100
	if left > NdsFixed.ONE:
		lean = maxi(lean - NdsFixed.ONE / 8, -SWING)
	else:
		settle()
	_wheeled += by
	roll(by)


func roll(by: int) -> void:
	angle = posmod(angle - by, TURN)
	turn(by)


func settle() -> void: ## `DressUpFitting_UpdateTilt`
	if absi(speed) >= REST or lean == 0 and _swing == 0:
		return
	lean += _swing
	if lean != 0:
		var back: int = -signi(lean)
		_swing += back * (0x80 if signi(_swing) == -back else 0x2A)
	if absi(lean) < 0x200 and absi(_swing) < 0x200:
		_swing = 0
		lean = 0
	turn(0)


func coast() -> void: ## After the pen.
	if speed == 0:
		return
	roll(speed)
	speed = int(speed * 0.75) if absi(speed) > 128 else 0


func drag(by: int) -> void:
	roll(by)
	speed = (speed + by) / 2 if by * speed >= 0 and absi(by) < absi(speed) else by
	if speed * lean > 0:
		lean = 0
	elif absi(lean) < SWING and absi(speed) * 15 > absi(lean) * 10:
		lean -= signi(speed) * 0x100


func step() -> void:
	_quiet = maxi(_quiet - 1, 0)


func turn(by: int, radius: Vector2i = RADIUS) -> void:
	_place = posmod(_place + by, _length())
	if absi(by) > FAST and _quiet == 0:
		_quiet = HUM
		hum.call()
	var tip := Vector2(-NdsFixed.sine(lean) * LEAN, NdsFixed.cosine(lean) * LEAN - LIFT) / NdsFixed.ONE
	for index: int in SEATS:
		_seat(seats[index], angle + index * TURN / SEATS & 0xFFFF, radius, tip)


func _seat(prop: Gen5CostumePiece, at: int, radius: Vector2i, tip: Vector2) -> void:
	if not wheeling or _wheeled > posmod(TURN + TURN / 2 - at, TURN):
		prop.number = _sorted[(posmod(_place + (at + TURN / 2) % TURN, _length()) + STEP / 2) / STEP % _sorted.size()]
	prop.tone = Gen5Wardrobe.Tone.DIM if used.has(prop.number) else Gen5Wardrobe.Tone.PLAIN
	var spot: Vector2 = Vector2(NdsFixed.sine(at) * radius.x, NdsFixed.cosine(at) * radius.y) / NdsFixed.ONE + Vector2(MIDDLE)
	prop.at = Vector2i(spot)
	prop.seen = spot + tip
	prop.turn = lean
	var behind: int = mini(at, TURN - at)
	prop.depth = NEAREST - behind / float(NdsFixed.ONE)
	if behind < FULL_SIZE:
		prop.size = 1.0
	elif behind < HALF_SIZE:
		prop.size = 0.5 + 0.5 * (HALF_SIZE - behind) / (HALF_SIZE - FULL_SIZE)
	else:
		prop.size = maxf(0.5 * (NO_SIZE - behind) / (NO_SIZE - HALF_SIZE), 0.0)


func is_used_at(index: int) -> bool: ## In the order shown.
	return used.has(_sorted[index % _sorted.size()]) and used.size() < _sorted.size()


func refresh() -> void: ## After [member used] has changed.
	for prop: Gen5CostumePiece in seats:
		prop.tone = Gen5Wardrobe.Tone.DIM if used.has(prop.number) else Gen5Wardrobe.Tone.PLAIN


func seat_of(number: int) -> Gen5CostumePiece: ## Null when it is not among those on show.
	for prop: Gen5CostumePiece in seats:
		if prop.number == number:
			return prop
	return null
