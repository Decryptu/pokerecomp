class_name Gen5EffectEmitters
extends RefCounted

## The particles of a battle's animations: which files are open, and where what a script lets out of them
## begins, points and goes (`BattleViewEffectVM_InitEmitter` and the callbacks beside it).

enum At { THERE = 8, ATTACKER, ATTACKER_TURNED, DEFENDER, DEFENDER_TURNED, ATTACKER_SEEN, PAIR, PAIR_AHEAD = 18 } ## After the eight positions; the last two begin four places each of a double battle.
enum Seen { ON_STAGE, TURNED, ON_SCREEN, FROM_SCREEN } ## Whether it is let out on the stage or on the flat screen before it.
enum Way { STILL, STRAIGHT, ARC, LATE_ARC, BACK, WAVE_UP, WAVE_ACROSS }
const ARCHIVE: StringName = &"battle_particles"
const FILES: int = 16
const PRIORITY: int = 60 ## Of what is drawn over the stage and those on it.
const UNIT: float = 1.0 / NdsFixed.ONE
const AHEAD: float = 0x500 * UNIT
const PAIRS_AHEAD: Array[float] = [0x1A00 * UNIT, 0x2600 * UNIT, 0x600 * UNIT, 0x3900 * UNIT]
const SCREEN := Vector2(4, 3)
const SMALLER: int = 0xC00
const LATER: int = 12 ## By how many 4096ths of a tick more an arc of that kind slows down.
const BALLS: int = 3 ## Files that depend on the ball: one for each,
const CASTS: int = 29 ## one for each of the older ones,
const BURSTS: Array[int] = [46, 47, 48, 49] ## and four for each.
const DREAM_BALL: int = 25
const CHERISH_BALL: int = 16
const DREAM_CAST: int = 16
const LATER_CAST: int = 3
const TAILWIND: int = 366

class Opened: ## A file, and what is out of it.
	extends RefCounted
	var number: int
	var particles: NdsParticles
	var picture: NdsParticleView
	var on_screen: bool = false ## All of it is seen by the flat camera, from the first time a script asks for that.


class Order: ## What a script says of one.
	extends RefCounted
	var from: int = At.THERE
	var to: int = At.THERE
	var from_there := Vector3.ZERO
	var to_there := Vector3.ZERO
	var by := Vector3.ZERO
	var turned: bool = false
	var seen: Seen = Seen.ON_STAGE
	var way: Way = Way.STILL
	var ticks: int = 0
	var height: int = 0
	var turns: int = 1
	var radius: int = 0
	var life: int = 0
	var scale: int = 0
	var speed: int = 0


	func copied(place: int) -> Order: ## The same from and to [param place].
		var out := Order.new()
		for property: StringName in [&"from_there", &"to_there", &"by", &"turned", &"seen", &"way", &"ticks", &"height", &"turns", &"radius", &"life", &"scale", &"speed"]:
			out.set(property, get(property))
		out.from = place
		out.to = place
		return out


static var _files: Dictionary[String, NdsParticleFile] = {} ## The last that were opened.

var opened: Array[Opened] = []
var _machine: Gen5EffectMachine


func _init(machine: Gen5EffectMachine) -> void:
	_machine = machine


# --- The files ------------------------------------------------------------------------------------------------------

func load_file(with: PackedInt32Array) -> void:
	var number: int = _file(with[0])
	if _found(number) != null or opened.size() >= FILES:
		return
	var out := Opened.new()
	out.number = number
	out.particles = NdsParticles.new(_parsed(number), number)
	out.picture = NdsParticleView.new(out.particles)
	out.picture.look_through(Projection.IDENTITY, PRIORITY + opened.size())
	_machine.view.arena.add_child(out.picture)
	opened.append(out)
	_machine.wait_once()


func _parsed(number: int) -> NdsParticleFile:
	var key: String = "%s %d" % [_machine.view.data.id, number]
	if not _files.has(key):
		if _files.size() >= FILES * 2:
			_files.clear()
		_files[key] = NdsParticleFile.open(_machine.view.files.unpacked(ARCHIVE, number))
	return _files[key]


func _found(number: int) -> Opened:
	for one: Opened in opened:
		if one.number == number:
			return one
	return null


func delete(with: PackedInt32Array) -> void:
	var one: Opened = _found(_file(with[0]))
	if one != null:
		one.picture.queue_free()
		opened.erase(one)


func clear() -> void:
	for one: Opened in opened:
		one.picture.queue_free()
	opened.clear()


func quiet() -> bool:
	return opened.all(func(one: Opened) -> bool: return one.particles.emitters.is_empty())


func tick() -> void:
	for one: Opened in opened:
		one.particles.step()


func draw(sight: Projection, from: Transform3D) -> void:
	for one: Opened in opened:
		one.picture.lens = screen_lens() if one.on_screen else sight
		one.picture.draw(Transform3D.IDENTITY if one.on_screen else from)


static func screen_lens() -> Projection:
	return Projection.create_orthogonal(-SCREEN.x, SCREEN.x, -SCREEN.y, SCREEN.y, Gen5ArenaCamera.NEAR, Gen5ArenaCamera.FAR)


func _file(number: int) -> int: ## `GetBallParticleId`.
	if number != BALLS and number != CASTS and number not in BURSTS:
		return number
	var ball: int = _machine.ball()
	if number == BALLS:
		return number + ball - 1
	if number == CASTS:
		return number + (ball - 1 if ball < CHERISH_BALL else DREAM_CAST if ball == DREAM_BALL else LATER_CAST)
	return number + (ball - 1) * BURSTS.size()


# --- What is let out ------------------------------------------------------------------------------------------------

static func _order(from: int, to: int) -> Order:
	var out := Order.new()
	out.from = from
	out.to = from if to == At.THERE else to
	return out


static func _sized(order: Order, with: PackedInt32Array, first: int) -> void:
	order.radius = with[first]
	order.life = with[first + 1]
	order.scale = with[first + 2]
	order.speed = with[first + 3]


static func _point(with: PackedInt32Array, first: int) -> Vector3:
	return Vector3(with[first], with[first + 1], with[first + 2]) * UNIT


func add(with: PackedInt32Array) -> void:
	var order: Order = _order(with[2], with[3])
	order.by.y = with[4] * UNIT
	_sized(order, with, 7)
	_emit_each(with[0], with[1], order)


func add_there(with: PackedInt32Array) -> void:
	var order := Order.new()
	order.from_there = _point(with, 2)
	order.to_there = _point(with, 5)
	order.by.y = with[8] * UNIT
	_sized(order, with, 11)
	_emit(_found(_file(with[0])), with[1], order)


func add_on_screen(with: PackedInt32Array) -> void:
	var order: Order = _order(At.ATTACKER if with[2] == At.ATTACKER_SEEN else with[2], with[3])
	order.seen = Seen.ON_SCREEN if with[2] == At.ATTACKER_SEEN else Seen.TURNED
	order.by = _point(with, 4)
	_sized(order, with, 7)
	_put_on_screen(with[0])
	_emit_each(with[0], with[1], order)


func add_all(with: PackedInt32Array) -> void:
	var one: Opened = _found(_file(with[0]))
	if one == null:
		return
	var order: Order = _order(with[1], with[2])
	order.by.y = with[3] * UNIT
	_sized(order, with, 6)
	if with[5] != 0:
		_put_on_screen(with[0])
		order.seen = Seen.ON_SCREEN
	for kind: int in one.particles.file.kinds.size():
		_emit_each(with[0], kind, order)


func _put_on_screen(file: int) -> void:
	var one: Opened = _found(_file(file))
	if one != null:
		one.on_screen = true


func send(with: PackedInt32Array) -> void:
	_send(with, _order(with[3], with[4]), 5, false)


func send_from(with: PackedInt32Array) -> void:
	var order: Order = _order(At.THERE, with[6])
	order.to = with[6]
	order.from_there = _point(with, 3)
	_send(with, order, 7, false)


func send_on_screen(with: PackedInt32Array) -> void:
	_send(with, _order(with[3], with[4]), 5, true)


func send_from_on_screen(with: PackedInt32Array) -> void:
	var order: Order = _order(At.THERE, with[6])
	order.to = with[6]
	order.from_there = _point(with, 3)
	order.scale = with[12]
	_send(with, order, 7, true)

func _send(with: PackedInt32Array, order: Order, first: int, on_screen: bool) -> void:
	var from_there: bool = first == 7
	order.way = with[2] as Way
	order.by.y = with[first] * UNIT
	order.ticks = with[first + 1]
	order.height = with[first + 2]
	order.life = with[first + 3]
	order.speed = with[first + 4]
	order.radius = SMALLER if on_screen and not from_there else NdsFixed.ONE
	if not (on_screen and from_there):
		order.turns = maxi(with[first + 5], 1)
		order.scale = order.radius
	if on_screen:
		order.seen = Seen.FROM_SCREEN
		_put_on_screen(with[0])
	_emit(_found(_file(with[0])), with[1], order)


func _emit_each(file: int, kind: int, order: Order) -> void: ## `AddEmitters`.
	var one: Opened = _found(_file(file))
	if order.from == order.to and order.to in [At.DEFENDER, At.DEFENDER_TURNED]:
		order.turned = order.to == At.DEFENDER_TURNED
		for place: int in _machine.targets.for_emitters():
			_emit(one, kind, order.copied(place))
	elif order.from == order.to and order.to in [At.ATTACKER, At.ATTACKER_TURNED] and _for_own_side():
		order.turned = order.to == At.ATTACKER_TURNED
		for place: int in _own_places():
			_emit(one, kind, order.copied(place))
	else:
		_emit(one, kind, order)


func _for_own_side() -> bool:
	return _machine.is_move and _machine.given[Gen5EffectMachine.Has.TARGET] == Gen5EffectTargets.Target.OWN_SIDE and _machine.number != TAILWIND


func _own_places() -> Array[int]:
	var side: int = _machine.attacker & 1
	match _machine.view.arena.style:
		Gen5Arena.Style.DOUBLE:
			return [side]
		Gen5Arena.Style.TRIPLE:
			return [At.PAIR_AHEAD + side, At.PAIR_AHEAD + 2 + side]
	return [_machine.attacker]


func _home(place: int, style: int = -1) -> Vector3:
	return Vector3(_machine.view.arena.home_of(place, style)) * UNIT


func _emit(one: Opened, kind: int, order: Order) -> void: ## `InitEmitter`
	var emitter: NdsParticles.Emitter = null if one == null else one.particles.emit(kind)
	if emitter == null:
		return
	var places := Vector2i(order.from, order.to) ## With -1 for one that is no position.
	if order.from in [At.ATTACKER, At.DEFENDER]:
		places.x = _machine.targets.one(order.from + 5)
	var from: Vector3 = order.from_there
	if order.from >= At.PAIR:
		from = _of_pairs(order.from)
		places.x = -1
	elif order.from != At.THERE:
		from = _home(places.x)
	var to: Vector3 = order.to_there
	match order.to:
		At.THERE:
			pass
		At.ATTACKER, At.ATTACKER_TURNED:
			order.turned = order.turned or order.to == At.ATTACKER_TURNED
			places.y = _machine.targets.one(Gen5EffectTargets.Who.ATTACKER)
			to = _home(places.y)
		At.DEFENDER, At.DEFENDER_TURNED:
			order.turned = order.turned or order.to == At.DEFENDER_TURNED
			var aimed: Vector2i = _machine.targets.aimed_at()
			to = _home(aimed.x, aimed.y)
			places.y = -1
		_:
			to = _of_pairs(order.to, false) if order.to >= At.PAIR else _home(order.to)
			if order.to >= At.PAIR:
				places.y = -1
	from.z += AHEAD
	to.z += AHEAD
	_place(emitter, order, places, from, to)


func _of_pairs(place: int, ahead: bool = true) -> Vector3:
	var out: Vector3 = _home((place - At.PAIR) % 4 + Gen5EffectTargets.PAIRED, Gen5Arena.Style.DOUBLE)
	if place >= At.PAIR_AHEAD and ahead:
		out.z += PAIRS_AHEAD[place - At.PAIR_AHEAD]
	return out


func _place(emitter: NdsParticles.Emitter, order: Order, places: Vector2i, from: Vector3, to: Vector3) -> void:
	var start: Vector3 = from
	match order.seen:
		Seen.TURNED, Seen.ON_SCREEN:
			from = on_screen(from + order.by)
			to = on_screen(to + order.by)
		Seen.FROM_SCREEN:
			start = on_screen(from + order.by)
			from.y += order.by.y
		_:
			from.y += order.by.y
	to.y += order.by.y
	if order.way != Way.STILL:
		if order.way == Way.BACK:
			var swapped: Vector3 = from
			from = to
			to = swapped + from
		emitter.followed = Journey.new(self, order, from, to).step
	if places.x != At.THERE and places.y != At.THERE and places.x != places.y:
		_point_at(emitter, to - from, order.turned)
	if order.seen != Seen.TURNED or places.x & 1:
		_scale(emitter, order)
	emitter.place(start if order.seen == Seen.FROM_SCREEN else from)


static func _scale(emitter: NdsParticles.Emitter, order: Order) -> void:
	if order.radius != 0:
		emitter.radius *= order.radius * UNIT
		emitter.length *= order.radius * UNIT
	if order.life != 0:
		emitter.particle_life = int(emitter.particle_life * order.life * UNIT)
	if order.scale != 0:
		emitter.scale *= order.scale * UNIT
	if order.speed != 0:
		emitter.speed *= order.speed * UNIT
		emitter.out_speed *= order.speed * UNIT
		emitter.axis_speed *= order.speed * UNIT


static func about(axis: Vector3, angle: float) -> Basis: ## `MTX_RotAxis43`, which an axis of no length makes shrink.
	var most: float = 1.0 - cos(angle)
	var out := Basis(axis * axis.x * most, axis * axis.y * most, axis * axis.z * most)
	var turn: Vector3 = axis * sin(angle)
	out.x += Vector3(cos(angle), turn.z, -turn.y)
	out.y += Vector3(-turn.z, cos(angle), turn.x)
	out.z += Vector3(turn.y, -turn.x, cos(angle))
	return out


static func _point_at(emitter: NdsParticles.Emitter, way: Vector3, turned: bool) -> void: ## Its particles are drawn there, and its axis is turned level that way.
	emitter.aimed = true
	emitter.aim = way
	var level: Vector3 = Vector3(emitter.axis.x, 0.0, emitter.axis.z).normalized()
	var goal: Vector3 = Vector3(way.x, 0.0, way.z).normalized()
	var angle: float = acos(clampf(level.dot(goal), -1.0, 1.0))
	emitter.axis = (about(level.cross(goal).normalized(), angle) * emitter.axis).normalized()
	if turned:
		emitter.axis *= Vector3(-1, 1, -1)
	emitter.spin_axis = Vector3.RIGHT if angle < PI / 4.0 or angle > PI * 0.75 else Vector3.BACK


func on_screen(at: Vector3) -> Vector3: ## `ProjectToScreen`: where the flat camera has to have it.
	var camera: Gen5ArenaCamera = _machine.view.arena.camera
	var there: Vector3 = camera.transform.affine_inverse() * at
	var seen: Vector4 = camera.sight() * Vector4(there.x, there.y, there.z, 1.0)
	var over: float = maxf(seen.w, Gen5Fighter.NEVER)
	return Vector3(seen.x / over * SCREEN.x, seen.y / over * SCREEN.y, -seen.z)


func circle(with: PackedInt32Array) -> void:
	_circle(with, false)


func circle_on_screen(with: PackedInt32Array) -> void:
	_put_on_screen(with[0])
	_circle(with, true)


func _circle(with: PackedInt32Array, flat: bool) -> void: ## `AddCircleEmitter`: around the attacker, the defender or nobody, one way or the other.
	var one: Opened = _found(_file(with[0]))
	var emitter: NdsParticles.Emitter = null if one == null else one.particles.emit(with[1])
	if emitter == null:
		return
	var about_whom: int = with[2] >> 1
	var place: int = 0 if about_whom > 1 else _machine.targets.one([Gen5EffectTargets.Who.ATTACKER, Gen5EffectTargets.Who.DEFENDER][about_whom])
	var middle: Vector3 = Vector3.ZERO if about_whom > 1 else _home(place)
	middle.y += with[5] * UNIT
	if flat and middle.z < 0.0:
		emitter.scale = 0.5
	emitter.followed = Orbit.new(self, with, middle, place & 1 != 0, flat).step


class Orbit:
	extends RefCounted
	var _emitters: Gen5EffectEmitters
	var _with: PackedInt32Array
	var _middle: Vector3
	var _flat: bool
	var _angle: int
	var _left: int
	var _wait: int = 0
	var _delay: int = 0


	func _init(emitters: Gen5EffectEmitters, with: PackedInt32Array, middle: Vector3, facing: bool, flat: bool) -> void:
		_emitters = emitters
		_with = with
		_middle = middle
		_flat = flat
		_angle = 0x8000 if facing else 0
		_left = with[6]


	func step(emitter: NdsParticles.Emitter) -> void:
		if _delay > 0:
			_delay -= 1
			return
		if _wait > 0:
			_wait -= 1
			return
		_wait = _with[7]
		var by: int = 0x10000 / maxi(_with[6], 1)
		_angle = _angle + (-by if _with[2] & 1 else by) & 0xFFFF
		var at: Vector3 = _middle + Vector3(NdsFixed.sine(_angle) * _with[3], 0.0, NdsFixed.cosine(_angle) * _with[4]) * UNIT * UNIT
		emitter.place(_emitters.on_screen(at) if _flat else at)
		_left -= 1
		if _left < 0:
			_left = _with[6]
			_delay = _with[9]


class Journey: ## From one place to another, straight, in an arc or in waves (`BattleViewEffectVM_MoveEmitterArc`).
	extends RefCounted
	const QUARTER: int = 0xC000
	const SPANS: Dictionary[int, float] = {Way.LATE_ARC: 0x6000}
	var _emitters: Gen5EffectEmitters
	var _way: Way
	var _path: Transform3D
	var _flat: bool
	var _left: int
	var _radius: float
	var _height: float = 0.0
	var _angle: float = 0.0
	var _pace: float
	var _sway: float = 0.0
	var _sway_pace: float = 0.0
	var _wait: int = 0
	var _slower: int = 0
	var _slowed: int = 0


	func _init(emitters: Gen5EffectEmitters, order: Order, from: Vector3, to: Vector3) -> void:
		_emitters = emitters
		_way = order.way
		_flat = order.seen != Seen.ON_STAGE
		_left = order.ticks >> NdsFixed.SHIFT
		_radius = (from.distance_to(to) if order.way != Way.BACK else from.distance_to(to - from)) / 2.0
		if _way != Way.STRAIGHT and _way != Way.BACK:
			_height = order.height * UNIT
		var ticks: float = maxf(order.ticks * UNIT, 1.0)
		_pace = SPANS.get(int(_way), 0x8000) / ticks
		if _way == Way.WAVE_UP or _way == Way.WAVE_ACROSS:
			_sway_pace = 0x10000 / ticks * order.turns
		var way: Vector3 = (to - from).normalized()
		_path = Transform3D(Gen5EffectEmitters.about(Vector3.RIGHT.cross(way).normalized(), acos(clampf(way.x, -1.0, 1.0))), from)


	func step(emitter: NdsParticles.Emitter) -> void:
		if _left <= 0:
			return
		if _way == Way.LATE_ARC:
			if _wait > 0:
				_wait -= 1
				return
			_slower += LATER
			_slowed += _slower
			_wait = _slowed >> NdsFixed.SHIFT
		_left -= 1
		_angle += _pace
		_sway += _sway_pace
		var at := Vector3(NdsFixed.sine(int(_angle) + QUARTER) * UNIT * _radius + _radius, 0.0, 0.0)
		match _way:
			Way.WAVE_ACROSS:
				at.z = NdsFixed.cosine(int(_sway) + QUARTER) * UNIT * _height
			Way.WAVE_UP:
				at.y = NdsFixed.cosine(int(_sway) + QUARTER) * UNIT * _height
			_:
				at.y = NdsFixed.cosine(int(_angle) + QUARTER) * UNIT * _height
		at = _path * at
		emitter.place(_emitters.on_screen(at) if _flat else at)
