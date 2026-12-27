class_name NdsParticles
extends RefCounted

## The DS particle library's simulation (`spl_emitter.c`, `spl_emit.c`, `spl_anim.c` and
## `spl_behavior.c`), one [method step] a frame of the game. [NdsParticleView] draws it.

const MOST_EMITTERS: int = 20
const MOST_PARTICLES: int = 200
const FULL: int = 31
const TURN: int = 0x10000
const NO_PLANE: float = -INF
const CIRCLES: Array = [NdsParticleFile.Shape.RING, NdsParticleFile.Shape.EVEN_RING, NdsParticleFile.Shape.DISC, NdsParticleFile.Shape.TUBE, NdsParticleFile.Shape.CYLINDER,
	NdsParticleFile.Shape.DOME_SURFACE, NdsParticleFile.Shape.DOME]


class Particle:
	extends RefCounted
	var at: Vector3 ## From the emitter.
	var speed: Vector3
	var turn: int
	var spin: int
	var life: int
	var age: int = 0
	var loop_rate: int
	var life_rate: int
	var rate_offset: int = 0
	var texture: int
	var alpha: int
	var fade: int = FULL
	var scale: float
	var swell: float = 1.0
	var colour: Vector3
	var origin: Vector3 ## Where the emitter was, or is.


class Emitter: ## What a game may change of one is what `SPLEmitter` has besides its resource.
	extends RefCounted
	var kind: NdsParticleFile.Kind
	var number: int
	var particles: Array[Particle] = [] ## The newest last, which is drawn and moved first.
	var children: Array[Particle] = []
	var at: Vector3
	var speed: Vector3
	var push: Vector3 ## Added to each particle's first speed.
	var age: int = 0
	var part: float = 0.0
	var axis: Vector3
	var angle: int
	var count: float
	var radius: float
	var length: float
	var out_speed: float
	var axis_speed: float
	var scale: float
	var particle_life: int
	var colour := Vector3.ONE * FULL
	var plane: float = NO_PLANE
	var interval: int
	var alpha: int
	var started: bool = false
	var stopped: bool = false ## Emits no more, and goes with its last particle.
	var emitting: bool = true
	var paused: bool = false
	var hidden: bool = false
	var moved: Callable ## Called with it before each step,
	var followed: Callable ## and after it.
	var aimed: bool = false ## What pulls its particles is at [member aim], not where the file has it.
	var aim: Vector3
	var spin_axis := Vector3.ZERO ## In place of the file's, unless zero.
	var across: Vector3
	var along: Vector3


	func _init(with_kind: NdsParticleFile.Kind, index: int, from: Vector3) -> void:
		kind = with_kind
		number = index
		place(from)
		axis = kind.axis
		angle = kind.angle
		count = kind.count
		radius = kind.radius
		length = kind.length
		out_speed = kind.out_speed
		axis_speed = kind.axis_speed
		scale = kind.scale
		particle_life = kind.particle_life
		interval = kind.interval
		alpha = kind.alpha


	func place(to: Vector3) -> void:
		at = to + kind.base


var file: NdsParticleFile
var emitters: Array[Emitter] = [] ## The newest last, as each one's particles.
var random: int = 0
var _alive: int = 0


func _init(from: NdsParticleFile, seed_value: int = 0) -> void:
	file = from
	random = seed_value


func emit(kind: int, at: Vector3 = Vector3.ZERO) -> Emitter: ## Null when there are too many. One that ends itself need not be kept.
	if emitters.size() >= MOST_EMITTERS or kind < 0 or kind >= file.kinds.size():
		return null
	var out := Emitter.new(file.kinds[kind], kind, at)
	emitters.append(out)
	return out


func remove(emitter: Emitter) -> void:
	_alive -= emitter.particles.size() + emitter.children.size()
	emitters.erase(emitter)


func clear() -> void:
	emitters.clear()
	_alive = 0


func step() -> void:
	for index: int in range(emitters.size() - 1, -1, -1):
		var emitter: Emitter = emitters[index]
		if not emitter.started and emitter.age >= emitter.kind.delay:
			emitter.started = true
			emitter.age = 0
		if not emitter.paused:
			_step(emitter)
		var over: bool = emitter.kind.ends_itself and emitter.kind.life != 0 and emitter.started and emitter.age > emitter.kind.life
		if (over or emitter.stopped) and emitter.particles.is_empty() and emitter.children.is_empty():
			emitters.erase(emitter)


func _next() -> int:
	random = (random * 0x5EEDF715 + 0x1B0CB173) & 0xFFFFFFFF
	return random


func _bits(count: int) -> int:
	return _next() >> (32 - count)


func _either(size: float) -> float: ## Within [param size] of nothing.
	return size * (_bits(9) / 256.0 - 1.0)


func _less(value: int, spread: int) -> int: ## Down by as much as [param spread] of 256.
	return value * (255 - (spread * _bits(8) >> 8)) >> 8


func _around(value: float, spread: int) -> float:
	return value * (255 + spread - (spread * _bits(8) >> 7)) / 256.0


func _way(flat: bool = false) -> Vector3:
	var out := Vector3(_signed(), _signed(), 0.0)
	if not flat:
		out.z = _signed()
	return out.normalized()


func _signed() -> float:
	var value: int = _next()
	return float(value - 0x100000000 if value >= 0x80000000 else value)


func _step(emitter: Emitter) -> void:
	var kind: NdsParticleFile.Kind = emitter.kind
	if emitter.moved.is_valid():
		emitter.moved.call(emitter)
	if (kind.life == 0 or emitter.age < kind.life) and emitter.age % maxi(emitter.interval, 1) == 0 and not emitter.stopped and emitter.emitting and emitter.started:
		_emit(emitter)
	for index: int in range(emitter.particles.size() - 1, -1, -1):
		var one: Particle = emitter.particles[index]
		_animate(one, kind)
		_move(one, emitter, kind.follows, kind.pulls)
		if not kind.child.is_empty():
			var since: float = one.age - one.life * int(kind.child["delay"]) / 256.0
			if since >= 0.0 and int(since) % int(kind.child["interval"]) == 0:
				_emit_children(one, emitter)
		_grow_old(one, emitter.particles, index)
	for index: int in range(emitter.children.size() - 1, -1, -1):
		var one: Particle = emitter.children[index]
		var rate: int = (one.age << 8) / maxi(one.life, 1) & 255
		if kind.child["scaling"]:
			one.swell = kind.child["end"] + (kind.child["end"] - 1.0) * (rate - 255) / 255.0
		if kind.child["fading"]:
			one.fade = (255 - rate) * FULL / 255
		_move(one, emitter, kind.child["follows"], kind.pulls if kind.child["pulled"] else ([] as Array[Dictionary]))
		_grow_old(one, emitter.children, index)
	emitter.age += 1
	if emitter.followed.is_valid():
		emitter.followed.call(emitter)


func _grow_old(one: Particle, among: Array[Particle], index: int) -> void:
	one.age += 1
	if one.age > one.life:
		among.remove_at(index)
		_alive -= 1


func _move(one: Particle, emitter: Emitter, follows: bool, pulls: Array[Dictionary]) -> void:
	if follows:
		one.origin = emitter.at
	var push := Vector3.ZERO
	for pull: Dictionary in pulls:
		push += _pull(one, emitter, pull)
	one.turn = (one.turn + one.spin) % TURN
	one.speed = one.speed * emitter.kind.drag + push
	one.at += one.speed + emitter.speed


func _pull(one: Particle, emitter: Emitter, pull: Dictionary) -> Vector3: ## What it adds to the speed; the last three act on the place itself.
	match pull["kind"]:
		NdsParticleFile.Pull.GRAVITY:
			return pull["by"]
		NdsParticleFile.Pull.RANDOM:
			if one.age % int(pull["interval"]) == 0:
				var by: Vector3 = pull["by"]
				return Vector3(_either(by.x), _either(by.y), _either(by.z))
		NdsParticleFile.Pull.MAGNET:
			return ((emitter.aim if emitter.aimed else pull["target"]) - one.at - one.speed) * pull["force"]
		NdsParticleFile.Pull.SPIN:
			one.at = one.at.rotated(pull["axis"] if emitter.spin_axis == Vector3.ZERO else emitter.spin_axis, pull["angle"])
		NdsParticleFile.Pull.PLANE:
			_meet(one, pull if emitter.plane == NO_PLANE else pull.merged({"y": emitter.plane}, true))
		NdsParticleFile.Pull.CONVERGENCE:
			one.at += ((emitter.aim if emitter.aimed else pull["target"]) - one.at) * pull["force"]
	return Vector3.ZERO


static func _meet(one: Particle, plane: Dictionary) -> void:
	var y: float = plane["y"]
	var now: float = one.origin.y + one.at.y
	if not (now > y if one.origin.y < y else now < y):
		return
	one.at.y = y - one.origin.y
	if plane["bounces"]:
		one.speed.y *= -float(plane["spring"])
	else:
		one.age = one.life


func _animate(one: Particle, kind: NdsParticleFile.Kind) -> void: ## Rates are in 255 parts of the particle's life, or of the loop.
	var rates: Array[int] = [one.life_rate * one.age >> 8 & 255, one.rate_offset + (one.loop_rate * one.age >> 8) & 255]
	if not kind.scaling.is_empty():
		one.swell = _between(kind.scaling, rates[kind.scaling["loop"]])
	if not kind.colouring.is_empty() and not kind.colouring["random"]:
		one.colour = _coloured(kind, rates[kind.colouring["loop"]])
	if not kind.fading.is_empty():
		one.fade = clampi(_less(int(_between(kind.fading, rates[kind.fading["loop"]])), kind.fading["spread"]), 0, FULL)
	if not kind.changing.is_empty() and not kind.changing["random"]:
		var frame: int = rates[kind.changing["loop"]] / maxi(kind.changing["step"], 1)
		if frame < (kind.changing["textures"] as PackedByteArray).size():
			one.texture = kind.changing["textures"][frame]


static func _between(curve: Dictionary, rate: int) -> float:
	if rate < curve["in"]:
		return lerpf(curve["start"], curve["middle"], rate / float(curve["in"]))
	if rate < curve["out"] or int(curve["out"]) == 255:
		return curve["middle"]
	return lerpf(curve["end"], curve["middle"], (255 - rate) / (255.0 - curve["out"]))


static func _coloured(kind: NdsParticleFile.Kind, rate: int) -> Vector3:
	var curve: Dictionary = kind.colouring
	if rate < curve["in"]:
		return curve["start"]
	if rate < curve["peak"]:
		return (curve["start"] as Vector3).lerp(kind.colour, (rate - curve["in"]) / float(curve["peak"] - curve["in"])) if curve["smooth"] else kind.colour
	if rate < curve["out"] and curve["smooth"]:
		return kind.colour.lerp(curve["end"], (rate - curve["peak"]) / float(curve["out"] - curve["peak"]))
	return curve["end"]


func _emit(emitter: Emitter) -> void:
	var kind: NdsParticleFile.Kind = emitter.kind
	var due: float = emitter.count + emitter.part
	var total: int = floori(due)
	emitter.part = due - total
	if kind.shape in CIRCLES:
		_set_axes(emitter)
	for index: int in total:
		if _alive >= MOST_PARTICLES:
			return
		var one := Particle.new()
		_place(one, emitter, index / float(total))
		_set_off(one, emitter)
		_dress(one, emitter)
		emitter.particles.append(one)
		_alive += 1


static func _set_axes(emitter: Emitter) -> void:
	var axis: Vector3 = [Vector3.BACK, Vector3.UP, Vector3.RIGHT, emitter.axis.normalized()][emitter.kind.axis_kind]
	var up: Vector3 = Vector3.RIGHT if absf(axis.y) > 0.9997 else Vector3.UP
	emitter.across = axis.cross(up).normalized()
	emitter.along = axis.cross(emitter.across).normalized()


static func _tilted(at: Vector3, emitter: Emitter) -> Vector3:
	return emitter.across * at.x + emitter.along * at.y + emitter.across.cross(emitter.along) * at.z


func _place(one: Particle, emitter: Emitter, share: float) -> void:
	var radius: float = emitter.radius
	match emitter.kind.shape:
		NdsParticleFile.Shape.SPHERE_SURFACE:
			one.at = _way() * radius
		NdsParticleFile.Shape.SPHERE:
			one.at = _way() * radius * _spread()
		NdsParticleFile.Shape.RING:
			one.at = _tilted(_way(true) * radius, emitter)
		NdsParticleFile.Shape.EVEN_RING:
			one.at = _tilted(Vector3(sin(share * TAU), cos(share * TAU), 0.0) * radius, emitter)
		NdsParticleFile.Shape.DISC:
			one.at = _tilted(_way(true) * radius * _flat_spread(), emitter)
		NdsParticleFile.Shape.TUBE, NdsParticleFile.Shape.CYLINDER:
			one.speed = _way(true)
			var out: Vector3 = one.speed * radius
			if emitter.kind.shape == NdsParticleFile.Shape.CYLINDER:
				out *= _flat_spread()
			one.at = _tilted(Vector3(out.x, out.y, _either(emitter.length)), emitter)
		NdsParticleFile.Shape.DOME_SURFACE, NdsParticleFile.Shape.DOME:
			one.at = _way()
			if emitter.across.cross(emitter.along).dot(one.at) <= 0.0:
				one.at = -one.at
			one.at *= radius
			if emitter.kind.shape == NdsParticleFile.Shape.DOME:
				one.at *= _spread() * 0.5 + Vector3.ONE * 0.5


func _spread() -> Vector3: ## Each axis has its own.
	return Vector3(_either(1.0), _either(1.0), _either(1.0))


func _flat_spread() -> Vector3:
	return Vector3(_either(1.0), _either(1.0), 0.0)


func _set_off(one: Particle, emitter: Emitter) -> void:
	var kind: NdsParticleFile.Kind = emitter.kind
	var outward: float = _around(emitter.out_speed, kind.speed_spread)
	var along: float = _around(emitter.axis_speed, kind.speed_spread)
	var way: Vector3
	if kind.shape == NdsParticleFile.Shape.TUBE:
		way = (emitter.across * one.speed.x + emitter.along * one.speed.y).normalized()
	else:
		way = _way() if one.at == Vector3.ZERO else one.at.normalized()
	one.speed = way * outward + emitter.axis * along + emitter.push


func _dress(one: Particle, emitter: Emitter) -> void:
	var kind: NdsParticleFile.Kind = emitter.kind
	one.origin = emitter.at
	one.scale = _around(emitter.scale, kind.scale_spread)
	one.colour = kind.colour
	if not kind.colouring.is_empty() and kind.colouring["random"]:
		one.colour = [kind.colouring["start"], kind.colour, kind.colouring["end"]][_bits(12) % 3]
	one.alpha = emitter.alpha
	one.turn = _next() % TURN if kind.random_angle else emitter.angle # All 32 bits, put in a field of 16.
	if kind.turns:
		one.spin = (kind.fastest_turn - kind.slowest_turn) * _bits(12) + kind.slowest_turn * 4096 >> 12
	one.life = _less(emitter.particle_life, kind.life_spread) + 1
	one.texture = kind.texture
	if not kind.changing.is_empty():
		var textures: PackedByteArray = kind.changing["textures"]
		one.texture = textures[_bits(12) % textures.size() if kind.changing["random"] else 0]
	one.loop_rate = 0xFFFF / kind.loop
	one.life_rate = 0xFFFF / one.life
	if kind.shifted_animation:
		one.rate_offset = _bits(8)


func _emit_children(parent: Particle, emitter: Emitter) -> void:
	var child: Dictionary = emitter.kind.child
	for index: int in child["count"]:
		if _alive >= MOST_PARTICLES:
			return
		var one := Particle.new()
		one.at = parent.at
		one.speed = parent.speed * child["speed"] + _spread() * child["spread"]
		one.origin = parent.origin
		one.scale = parent.scale * parent.swell * child["scale"]
		one.colour = child["colour"] if child["coloured"] else parent.colour
		one.alpha = parent.alpha * (parent.fade + 1) >> 5
		one.turn = parent.turn if child["turning"] > 0 else 0
		one.spin = parent.spin if child["turning"] > 1 else 0
		one.life = child["life"]
		one.texture = child["texture"]
		emitter.children.append(one)
		_alive += 1
