class_name Gen5DressingRoom
extends RefCounted

## What the pen does in the Musical's dressing room (`dup_fitting.c`): props are pulled off their [Gen5CostumeRing], laid about the stage and put on the
## Pokémon. Counted in the display's frames.

signal heard(id: StringName)

enum Hold { NONE, RING, PULLED }
enum Source { RING, STAGE, POKEMON }

const FIRST_PLACE: int = 7 ## The kind of the first place's mark;
const CENTRE_MARK: int = 4 ## this one is what stands at [constant CENTRE].
const CENTRE := Vector2i(128, 112)
const INNER := Vector2(28.0, 7.0 / 13.0) ## Ellipses about the ring's middle: their height, and what makes a circle of them.
const OUTER := Vector2(68.0, 17.0 / 23.0)
const STAGE := Vector2(84.0, 17.0 / 23.0) ## Nothing is thrown within.
const PEN_ROWS := Vector2i(16, 176)
const DONE := Rect2i(97, 161, 63, 32)
const CATCH: int = 12 ## Dots from a place to a prop held near it,
const TAP: int = 16 ## and to the pen.
const HELD: float = 70.0 ## Depths.
const HELD_BEHIND: float = 26.0
const WORN: float = 50.5
const WORN_BEHIND: float = 25.5
const WORN_IN_HAND: float = 55.5
const RAISED: float = 10.0
const PILE: float = 0.25
const POKEMON: float = 40.0
const HANDS: Array[int] = [7, 8]
const SHELF := Vector2i(128, 32) ## Where a prop goes that is not among those on show.
const PULL_BELOW: int = 364 ## The ring's speed.
const LEAST_DRAG: int = 227
const LOOK_AGAIN: int = 0x71C ## Of a turn: what is under the pen by then, or a sound of turning.
const MOST_TILT: int = 0xAAA
const AROUND: int = 452 ## Of a circle as wide as the ring, with the cartridge's 3.14.
const GROWTH: float = 410.0 / NdsFixed.ONE

var props: Gen5Wardrobe
var ring: Gen5CostumeRing
var stage: Array[Gen5CostumePiece] = [] ## The nearest first.
var worn: Array[Gen5CostumePiece] = []
var returning: Array[Gen5CostumePiece] = []
var held: Gen5CostumePiece
var stands := Vector2.ZERO ## Where the Pokémon does.
var places: Dictionary = {} ## Of the Pokémon's, `[spot, turn]`.
var tilts: Dictionary[int, int] = {} ## What the player turned worn props by.
var part: Gen5Wardrobe.Part = Gen5Wardrobe.Part.ANY
var pen := Vector2i.ZERO
var _last := Vector2i.ZERO
var _hold: Hold = Hold.NONE
var _held_number: int = 0
var _source: Source = Source.RING
var _origin := Vector2i.ZERO
var _over: int = Gen5CostumePiece.NOWHERE
var _dragging: bool = false
var _dragged: int = 0
var _way: int = 0


func _init(all: Gen5Wardrobe, owned: Array, fresh: Array, marks: Dictionary) -> void: ## [param marks] are [method Gen5Puppet.marks].
	props = all
	ring = Gen5CostumeRing.new(props, owned)
	ring.fresh = fresh.map(func(prop: Variant) -> int: return int(prop))
	ring.hum = heard.emit.bind(&"SEQ_SE_MSCL_03")
	var middle := Vector2i(Gen4Surface.SIZE) / 2
	stands = Vector2(CENTRE) - (marks[CENTRE_MARK][0] if marks.has(CENTRE_MARK) else Vector2.ZERO)
	for kind: int in marks:
		if kind >= FIRST_PLACE:
			places[kind - FIRST_PLACE] = [middle + Vector2i(stands - Vector2(middle) + marks[kind][0]), marks[kind][1]]


func lay(prop: int) -> void: ## One that was worn the last time.
	if ring.used.has(prop):
		return
	var out := Gen5CostumePiece.new(prop)
	out.put(_somewhere())
	out.depth = RAISED - stage.size() * PILE
	stage.append(out)
	_use(prop, true)


func _somewhere() -> Vector2i:
	var out: Vector2i = Gen5CostumeRing.MIDDLE
	while _within(out, STAGE):
		out = Vector2i(randi_range(8, 247), randi_range(32, 159))
	return out


static func _within(spot: Vector2i, ellipse: Vector2) -> bool:
	var from: Vector2i = spot - Gen5CostumeRing.MIDDLE
	return Vector2i(int(from.x * ellipse.y), from.y).length_squared() < ellipse.x * ellipse.x


func _use(prop: int, on: bool) -> void:
	if on:
		ring.used[prop] = true
	else:
		ring.used.erase(prop)
	ring.refresh()


func step(touch: Vector2i, began: bool) -> bool: ## Whether the player says that it is done.
	if ring.wheeling:
		ring.wheel_on()
		return false
	var dragged: bool = false
	var done: bool = false
	if touch != Gen4Pad.NO_TOUCH:
		pen = Vector2i(touch.x, clampi(touch.y, PEN_ROWS.x, PEN_ROWS.y))
		dragged = _touch(began)
		done = began and held == null and DONE.has_point(pen)
	else:
		_let_go()
	if not dragged:
		ring.coast()
	_last = pen
	ring.settle()
	if _hold == Hold.RING and held != null and held.number != _held_number:
		held = null
	return done


func fly() -> void: ## `DressUpFitting_UpdateReturning`
	for prop: Gen5CostumePiece in returning:
		prop.size = prop.least + (1.0 - prop.least) * maxi(prop.frames - 1, 0) / Gen5CostumePiece.FLIGHT
	for prop: Gen5CostumePiece in stage + worn + returning:
		prop.go_on()
	returning.assign(returning.filter(func(prop: Gen5CostumePiece) -> bool: return prop.frames > 0))


func _touch(began: bool) -> bool: ## Whether it turns the ring.
	if _hold == Hold.PULLED and held != null:
		_carry()
	elif began:
		if _pick(worn, Source.POKEMON):
			worn.erase(held)
			stage.append(held)
			_carry(false)
			return false
		if _show_part():
			return false
	if _hold != Hold.RING and not (held == null and began):
		return false
	var outside: bool = not _within(pen, OUTER)
	var inside: bool = _within(pen, INNER)
	if not inside and not outside:
		_drag(began)
		return true
	if _hold == Hold.RING and held != null and absi(ring.speed) < PULL_BELOW:
		_pull_off()
	if began:
		_pick(stage, Source.STAGE)
	return false


func _pick(list: Array[Gen5CostumePiece], source: Source) -> bool:
	for prop: Gen5CostumePiece in list:
		if prop.near(props, pen):
			_hold = Hold.PULLED
			held = prop
			_source = source
			_origin = prop.at
			heard.emit(&"SEQ_SE_MSCL_02")
			return true
	return false


func _show_part() -> bool: ## A touch of the Pokémon sorts the ring, and a second one puts it back in order.
	var place: int = _nearest(pen, TAP)
	if place == Gen5CostumePiece.NOWHERE:
		return false
	var chosen: Gen5Wardrobe.Part = Gen5Wardrobe.PLACE_PARTS[place] as Gen5Wardrobe.Part
	if chosen == Gen5Wardrobe.Part.OTHER_ARM:
		chosen = Gen5Wardrobe.Part.ARM
	part = Gen5Wardrobe.Part.ANY if chosen == part else chosen
	ring.sort(part, ring.place_after(Gen5CostumeRing.TURN * 3 / 2 + Gen5CostumeRing.STEP))
	ring.wheel()
	ring.turn(0)
	heard.emit(&"SEQ_SE_MSCL_07")
	return true


func _nearest(spot: Vector2i, reach: int, prop: int = -1) -> int:
	var out: int = Gen5CostumePiece.NOWHERE
	var least: int = reach * reach
	for place: int in Gen5Musical.PLACES:
		if places.has(place) and (prop < 0 or props.fits(prop, place)):
			var away: int = (spot - (places[place][0] as Vector2i)).length_squared()
			if away < least:
				least = away
				out = place
	return out


func _drag(began: bool) -> void:
	var by: int = _turned()
	_dragged += absi(by)
	if began or _dragged >= LOOK_AGAIN:
		_look(began)
	if _dragging:
		if absi(by) > LEAST_DRAG and absi(by) < 0x4000:
			ring.drag(by)
		else:
			ring.speed = 0
	_dragging = true


func _turned() -> int: ## `GFL_MathArcAngle`, over a circle as wide as the ring.
	var from := Vector2i(_last.x, _last.y * 3 / 2) - Gen5CostumeRing.MIDDLE
	var to := Vector2i(pen.x, pen.y * 3 / 2) - Gen5CostumeRing.MIDDLE
	var long: int = absi(floori(Vector2(from.y, from.x).normalized().dot(Vector2(to - from))))
	return (long if from.x * to.y - to.x * from.y > 0 else -long) * Gen5CostumeRing.TURN / AROUND


func _look(began: bool) -> void:
	if began:
		ring.speed = 0
	_dragged = 0
	held = null
	var under: Array = ring.seats.filter(func(seat: Gen5CostumePiece) -> bool: return seat.near(props, pen))
	var free: Array = under.filter(func(seat: Gen5CostumePiece) -> bool: return not ring.used.has(seat.number))
	if not free.is_empty():
		held = free[0]
		_held_number = held.number
		_hold = Hold.RING
	elif began and not under.is_empty():
		_hold = Hold.RING
		heard.emit(&"SEQ_SE_BEEP")


func _pull_off() -> void:
	var out := Gen5CostumePiece.new(held.number)
	out.put(pen)
	out.depth = HELD
	out.size = held.size
	stage.append(out)
	_origin = held.at
	_source = Source.RING
	_hold = Hold.PULLED
	held = out
	_use(out.number, true)
	heard.emit(&"SEQ_SE_MSCL_04")


func _carry(aloud: bool = true) -> void:
	var before: int = _over
	_over = _nearest(pen, CATCH, held.number)
	held.hung = _over != Gen5CostumePiece.NOWHERE
	held.depth = HELD_BEHIND if held.hung and props.is_behind(held.number) else HELD
	held.turn = 0
	held.put(pen)
	if held.hung:
		held.turn = places[_over][1]
		held.place = _over
		held.put(places[_over][0])
		if _worn_at(_over) == null:
			_source = Source.POKEMON
			_origin = held.at
		if before != _over and aloud:
			heard.emit(&"SEQ_SE_MSCL_06")
	held.size = minf(held.size + GROWTH, 1.0)


func _worn_at(place: int) -> Gen5CostumePiece: ## Of the same part.
	for prop: Gen5CostumePiece in worn:
		if Gen5Wardrobe.PLACE_PARTS[prop.place] == Gen5Wardrobe.PLACE_PARTS[place]:
			return prop
	return null


func _let_go() -> void:
	if _hold == Hold.PULLED and held != null:
		if _over != Gen5CostumePiece.NOWHERE:
			_wear(_over)
		elif _within(_last, INNER):
			_give_back()
		elif _within(_last, OUTER):
			_send_back()
		else:
			_raise()
	_dragging = false
	held = null
	_hold = Hold.NONE
	_over = Gen5CostumePiece.NOWHERE


func _give_back() -> void: ## To where it was taken from.
	match _source:
		Source.STAGE:
			held.fly(pen, _origin)
			_raise()
		Source.POKEMON:
			held.hung = true
			held.turn = places[held.place][1]
			held.fly(pen, places[held.place][0])
			_wear(held.place)
		_:
			_send_back()


func _raise() -> void:
	stage.erase(held)
	stage.push_front(held)
	held.size = 1.0
	_pile(RAISED)


func _pile(from: float) -> void:
	for index: int in stage.size():
		stage[index].depth = from - index * PILE


func _send_back() -> void:
	stage.erase(held)
	returning.push_front(held)
	var seat: Gen5CostumePiece = ring.seat_of(held.number)
	held.size = 1.0
	held.least = seat.size if seat != null else 0.0
	held.depth = HELD
	held.fly(pen, seat.at if seat != null else SHELF)
	_use(held.number, false)
	heard.emit(&"SEQ_SE_MSCL_05")


func _wear(place: int) -> void:
	var other: Gen5CostumePiece = _worn_at(place)
	if other != null:
		worn.erase(other)
		stage.push_front(other)
		other.turn = 0
		other.fly(other.at, _somewhere() + Vector2i(props.offset(other.number)))
		_pile(0.0)
	stage.erase(held)
	worn.push_front(held)
	held.size = 1.0
	held.place = place
	for index: int in worn.size():
		var over: float = WORN_BEHIND if props.is_behind(worn[index].number) else WORN_IN_HAND if worn[index].place in HANDS else WORN
		worn[index].depth = over - index * PILE


# While the player is asked whether that is all: worn props can be turned.


func spread(by: int) -> void: ## `DressUpFitting_UpdateTransition`: the ring and the stage leave.
	ring.turn(0, Vector2i(Gen5CostumeRing.RADIUS.x + by, int(Gen5CostumeRing.RADIUS.y + by * 2.0 / 3.0)))
	for prop: Gen5CostumePiece in stage:
		var way := Vector2(prop.at - Gen5CostumeRing.MIDDLE)
		prop.seen = way + Vector2(Gen5CostumeRing.MIDDLE) + way.normalized() * Vector2(by, by * 2.0 / 3.0)


func tilt(touch: Vector2i, began: bool) -> void:
	if touch == Gen4Pad.NO_TOUCH:
		_dragging = false
		held = null
		return
	pen = touch
	if began:
		var close: Array = worn.filter(func(prop: Gen5CostumePiece) -> bool: return prop.away(props, pen) < TAP * TAP)
		close.sort_custom(func(one: Gen5CostumePiece, other: Gen5CostumePiece) -> bool: return one.away(props, pen) < other.away(props, pen))
		held = close[0] if not close.is_empty() else null
	if held == null:
		return
	var from: Vector2i = pen - held.at
	var way: int = NdsFixed.angle(Vector2i(from.y, from.x) * NdsFixed.ONE)
	if _dragging:
		_tilt_by(wrapi(_way - way, -0x8000, 0x8000))
	_way = way
	_dragging = true


func _tilt_by(by: int) -> void:
	var before: int = tilts.get(held.place, 0)
	var now: int = clampi(before + by, -MOST_TILT, MOST_TILT)
	_dragged += now - before
	if absi(_dragged) > LOOK_AGAIN:
		_dragged = 0
		heard.emit(&"SEQ_SE_MSCL_08")
	tilts[held.place] = now
	held.turn = places[held.place][1] + now


func straighten() -> void:
	tilts.clear()
	for prop: Gen5CostumePiece in worn:
		prop.turn = places[prop.place][1]


func costume() -> Array: ## `[place, prop, turn]` rows.
	return worn.slice(0, Gen5Musical.MOST_WORN).map(func(prop: Gen5CostumePiece) -> Array: return [prop.place, prop.number, tilts.get(prop.place, 0)])


func shadow() -> Gen5CostumePiece: ## Of the prop in the hand; null without one.
	if held == null:
		return null
	var out := Gen5CostumePiece.new(held.number)
	out.tone = Gen5Wardrobe.Tone.SHADOW
	out.seen = held.seen + Vector2(2.0, 2.0)
	out.depth = held.depth - 0.5
	out.size = held.size
	out.turn = held.turn
	out.hung = held.hung
	return out


func all() -> Array[Gen5CostumePiece]:
	var out: Array[Gen5CostumePiece] = ring.seats + stage + worn + returning
	var shade: Gen5CostumePiece = shadow()
	if shade != null:
		out.append(shade)
	return out
