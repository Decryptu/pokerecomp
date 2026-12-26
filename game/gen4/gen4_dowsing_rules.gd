class_name Gen4DowsingRules
extends RefCounted

## What HeartGold's Dowsing Machine (`overlay_28`) makes of the nearest hidden item and of the pen:
## how far the item is, where the four marks of the ring want to be, and what the squares show.

enum Distance { NONE, FAR, FARTHER, NEAR, HERE } ## The machine never sees far enough for FAR.

const VIEW: int = 17 ## Tiles each way.
const REACHES: Dictionary[Distance, int] = {Distance.HERE: 8, Distance.NEAR: 12, Distance.FARTHER: 17}
const MARKS: int = 4
const CENTRE := Vector2i(84, 100) ## Of the ring, on the screen: the player.
const TILE: int = 8 ## Pixels for a tile of the field.
const CIRCLE: int = 360
const WORD: int = 0xFFFFFFFF ## The cartridge divides without a sign, so that an angle below 0 is one far off.
const LOST: Array[int] = [0, 300, 120, 216] ## The marks from the pen's angle, with nothing found.
const SPREADS: Dictionary[Distance, Array] = { ## By mark, what is added to the pen's angle and to the item's.
	Distance.FAR: [Vector2i(0, 0), Vector2i(30, 120), Vector2i(-36, -135), Vector2i(90, 90)],
	Distance.FARTHER: [Vector2i(0, 0), Vector2i(30, 135), Vector2i(-36, -120), Vector2i(90, 60)],
	Distance.NEAR: [Vector2i(0, 0), Vector2i(0, 60), Vector2i(0, -72), Vector2i(90, 45)],
}
const PEN_WEIGHTS: Dictionary[Distance, int] = {Distance.FAR: 3, Distance.FARTHER: 2, Distance.NEAR: 1}
const ABOUT: Array[Vector2i] = [Vector2i(0, 0), Vector2i(10, 12), Vector2i(-12, -4), Vector2i(-8, -8)] ## Beside the item, what each mark points at from the pen.
const STEPS: Array[int] = [6, 4, 3, 2, 3] ## The marks take to get there, by range.
const PACES: Array[Vector2i] = [Vector2i(5, 1), Vector2i(3, 1), Vector2i(2, 1), Vector2i(1, 1), Vector2i(1, 2)] ## The weights of where a mark is and of where it wants to be.
const WARMTHS: Array[int] = [49, 79, 109, 129, 159]
const WARMING: Array[int] = [1, 2, 2, 2, 4]
const LIGHTS: Array[int] = [29, 39, 49, 49]
const GRID: int = 15 ## Squares each way, the player in the middle.
const NEAREST: int = 16
const FAINTEST: int = 5


static func nearest(items: Array[Vector2i]) -> Variant: ## The first of the nearest, in tiles from the player; null where there is none.
	var out: Variant = null
	for item: Vector2i in items:
		if maxi(absi(item.x), absi(item.y)) <= VIEW and (out == null or _way(item) < _way(out)):
			out = item
	return out


static func _way(item: Vector2i) -> int:
	return absi(item.x) + absi(item.y)


static func distance_of(item: Variant) -> Distance:
	if item == null:
		return Distance.NONE
	for out: Distance in REACHES:
		if maxi(absi(item.x), absi(item.y)) <= REACHES[out]:
			return out
	return Distance.FAR


static func angle(away: Vector2i) -> int: ## `FX_Atan2Idx`, whose table has 128 steps to an eighth of a turn, in degrees.
	var x: int = absi(away.x)
	var y: int = absi(away.y)
	var longer: int = maxi(x, y)
	if longer == 0:
		return 0
	var ratio: int = roundi((mini(x, y) << 12) / float(longer)) >> 5
	var index: int = roundi(atan(ratio / 128.0) * 0x8000 / PI)
	if y > x:
		index = 0x4000 - index
	if away.x < 0:
		index = 0x8000 - index
	if away.y < 0:
		index = -index
	return (index & 0xFFFF) * CIRCLE >> 16


static func index(degrees: int) -> int: ## `GF_DegreeToSinCosIdx`, as fine as the console's table of 4096 sines.
	return ((degrees % CIRCLE << 16) + CIRCLE / 2) / CIRCLE & 0xFFF0


static func aims(distance: Distance, pen: Vector2i, item: Variant) -> Array[int]: ## Where each mark wants to be.
	var out: Array[int] = []
	var by_pen: int = angle(pen - CENTRE)
	for mark: int in MARKS:
		if distance == Distance.NONE:
			out.append(by_pen + LOST[mark])
		elif distance == Distance.HERE:
			out.append(angle(CENTRE + (item as Vector2i) * TILE + ABOUT[mark] - pen))
		else:
			var spread: Vector2i = SPREADS[distance][mark]
			var weight: int = PEN_WEIGHTS[distance]
			var parts: int = 3 if distance == Distance.NEAR and mark == 0 else weight + 1 ## The cartridge's own slip.
			out.append((((by_pen + spread.x) * weight + angle(item) + spread.y) & WORD) / parts)
	return out


static func between(distance: Distance, from: int, to: int) -> int: ## The next angle of a mark on its way.
	var weights: Vector2i = PACES[distance]
	return (from * weights.x + to * weights.y) / (weights.x + weights.y)


static func short_way(from: int, to: int) -> Vector2i: ## Both angles made such that the way between them is less than half a turn.
	var out := Vector2i((from & WORD) % CIRCLE, (to & WORD) % CIRCLE)
	if absi(out.y - out.x) >= CIRCLE / 2:
		if out.y > out.x:
			out.x += CIRCLE
		else:
			out.y += CIRCLE
	return out


static func square(pen: Vector2i) -> Vector2i:
	return Vector2i((pen.x >> 3) - 3, (pen.y >> 3) - 5)


static func steps_off(item: Vector2i, at: Vector2i) -> int: ## Squares from [param at] to the item's own.
	return _way(item + Vector2i.ONE * (GRID / 2) - at)


static func light(distance: Distance, item: Variant, at: Vector2i) -> int: ## How bright square [param at] gets under the pen.
	if distance != Distance.HERE:
		return LIGHTS[distance]
	return clampi(NEAREST - steps_off(item, at), FAINTEST, NEAREST) * 10 - 1
