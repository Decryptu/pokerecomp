class_name Gen4MoveParticles
extends RefCounted

## The particle systems of a move animation: where its emitters are put and which way they face
## (`emitter_callbacks.c`, `generic_emitter_callback*.c`), by who acts on whom.

enum Seen { DEEP, FLAT } ## `CAMERA_PROJECTION_*`.
enum Point { NORMAL, BEAM_1, BEAM_2, BEAM_3, HYPNOSIS, TRI_ATTACK, HYDRO_CANNON, HYPER_VOICE, GRASS_WHISTLE, DRAGON_PULSE, LOOK_AT, HYDRO_PUMP }

const ARCHIVE: StringName = &"waza_particle"
const ONE: float = 4096.0
const PIXEL: int = 172 ## `BATTLE_PARTICLE_PIXEL_FACTOR`: a pixel of the screen in 1/4096.
const TOP := Vector3(0.0, (16512 + 60 * PIXEL) / ONE, 0.0) ## Over the screen.
const TYPES: int = 6
const PLACE_SIZE: int = 12
const FILES_KEPT: int = 8
const PLACED: Array[Point] = [Point.NORMAL, Point.NORMAL, Point.NORMAL, Point.BEAM_1, Point.HYDRO_PUMP, Point.BEAM_2, Point.NORMAL, Point.BEAM_3, Point.HYPNOSIS, Point.TRI_ATTACK, Point.HYDRO_CANNON, Point.HYPER_VOICE, Point.GRASS_WHISTLE, Point.DRAGON_PULSE] ## By half of a position's number; the odd one is at the target.
const AT_START: Array[int] = [1, 34]
const AT_END: int = 2
const EXPLICIT: int = 3
const BY_SIDE: Array[int] = [12, 13] ## The attacker's, then the defender's.
const MOVED: Array[int] = [4, 5, 12, 13] ## By numbers that follow.
const FOR_TYPES: Dictionary = { ## Positions of single moves, by the start's battler type.
	30: [Vector2(-2.6904, -0.8516), Vector2(2.6562, 1.8691), Vector2(-3.6768, -0.7715), Vector2(3.662, 1.7676), Vector2(-2.0078, -1.125), Vector2(2.0566, 2.1719)],
	31: [Vector2(-1.4063, -1.0625), Vector2(2.3164, -0.4844), Vector2(-2.871, 0.8008), Vector2(3.3613, -0.3574), Vector2(-1.3125, -0.6855), Vector2(1.7051, 0.502)],
	32: [Vector2(-1.125, -1.0938), Vector2(1.8613, 0.5488), Vector2(-2.2031, -0.7368), Vector2(3.1875, 0.6875), Vector2(-0.5938, -1.1719), Vector2(1.5156, 0.9375)],
}
const FIXED_POINTS: Dictionary = {28: Vector3(2.8047, 0.0, 0.0)}
const HALL_POINTS: Dictionary = {30: Vector2(3.662, -0.6719), 32: Vector2(1.7266, -0.8906)} ## Those of [constant FOR_TYPES] in a contest.
const HALL_AXES: Dictionary = { ## In a contest, from the attacker, then the one of [constant TARGETS_DEFENDER] when it is not the same.
	1: [Vector3(0.5703, -0.3516, 0.1797), Vector3(-0.8145, 0.4492, 0.1797)], 2: [Vector3(0.5703, -0.3516, 0.1797), Vector3(-0.8145, 0.4492, 0.1797)],
	8: [Vector3(0.5703, -0.3516, 0.1797), Vector3(-0.5703, 0.3516, 0.1797)], 9: [Vector3(0.5703, -0.3516, 0.1797), Vector3(-0.5703, 0.3516, 0.1797)],
	12: [Vector3(-0.7168, 0.3516, 0.1797)], 13: [Vector3(-0.7168, 0.3516, 0.1797)], 20: [Vector3(-1.0586, 0.3516, 0.1797)], 21: [Vector3(-1.0586, 0.3516, 0.1797)],
}
const HALL_AXIS := Vector3(-0.5703, 0.3516, 0.1797) ## Any other's.
const TARGETS_DEFENDER: int = 2
const BATTLE_AXES: Array[int] = [3, 22, 24, 26] ## The same in a contest.
const HALL_VIEW := Vector2(272.817, 32.696) ## What the fourth of [constant VIEWS] is there.
const AXIS_TABLES: Dictionary = {4: [0, 0, 2], 5: [1, 0, 2], 6: [3, 3, 1], 7: [5, 5, 1], 8: [2, 2, 1], 9: [6, 6, 1], 10: [7, 7, 1]} ## By half of an axis' number: the table of X, that of Y and Z, and what Z is divided by.
const FIXED_AXES: Dictionary = {3: Vector3(-0.1953, 0.293, 0.122), 22: Vector3(-0.8325, -0.6455, 0.0)}
const SIDE_AXES: Array[Vector3] = [Vector3(0.9219, 0.5156, 0.0), Vector3(-1.4648, -0.537, 0.0)]
const TYPE_AXES: Array[Vector3] = [Vector3(0.6992, 0.916, 0.0), Vector3(-0.7188, 0.3555, 0.0), Vector3(0.6934, -0.2085, 0.0), Vector3(-0.918, -0.6191, 0.0), Vector3(0.5586, 0.588, 0.0), Vector3(-0.8086, -0.6777, 0.0)]
const PAIR_AXES: Array[Dictionary] = [ ## By the start's battler type, then by the end's, -1 for any other.
	{-1: Vector3(0.7754, 0.4785, -0.0723)}, {-1: Vector3(-0.7754, -0.4785, 0.0723)},
	{3: Vector3(0.789, 0.3906, 0.3828), 5: Vector3(0.6562, 0.3438, 0.375), -1: Vector3(1.461, 0.6094, 1.5156)},
	{2: Vector3(-0.789, -0.3906, -0.3828), 5: Vector3(-0.2188, 0.0938, 0.1953), -1: Vector3(-0.5703, -0.3516, -0.1797)},
	{3: Vector3(0.5703, 0.3516, 0.1797), 5: Vector3(0.461, 0.4531, 0.4297), -1: Vector3(-0.2188, 0.0938, 0.1953)},
	{3: Vector3(0.2188, -0.0938, -0.1953), 2: Vector3(-0.6562, -0.3438, -0.375), -1: Vector3(-0.461, -0.4531, -0.4297)},
]
const VIEWS: Dictionary = {0: Vector2.ZERO, 1: Vector2(45.0, 45.0), 4: Vector2(50.8, 20.567)} ## Degrees about X and Y a camera looks from.
const LOOKS_AT_END: int = 8
const OFFSETS: Dictionary = { ## Pixels of callback 18, by the battler types of both.
	[2, 3]: Vector2i(-16, 16), [2, 5]: Vector2i(-16, 16), [3, 2]: Vector2i(32, 0), [3, 4]: Vector2i(32, 0), [4, 3]: Vector2i(16, 0), [4, 5]: Vector2i(4, 0), [5, 2]: Vector2i(-16, 24), [5, 4]: Vector2i(0, 24),
}
const GRAVITY: int = 2
const MAGNET: int = 16
const CONVERGENCE: int = 4096


class System:
	extends RefCounted
	var particles: NdsParticles
	var view: NdsParticleView
	var seen: Seen = Seen.FLAT
	var from := Vector3(0.0, 0.0, NdsParticleView.DISTANCE)
	var target := Vector3.ZERO


	func look() -> void:
		view.lens = NdsParticleView.flat() if seen == Seen.FLAT else NdsParticleView.deep()
		view.sight = Transform3D(Basis(), from).looking_at(target)


	func turn(x: float, y: float) -> void: ## `Camera_SetAngleAroundTarget`.
		from = target + Vector3(sin(y) * cos(x), -sin(x), cos(y) * cos(x)) * NdsParticleView.DISTANCE


static var _files: Dictionary = {} ## The last ones read, by game and member: the file and its emitters' pulls as they came.

var emitters: Dictionary = {} ## By slot.
var _systems: Dictionary = {}
var _seen: Dictionary = {}
var _current: System
var _show: Gen4MoveAnimation
var _points: PackedByteArray
var _axes: PackedByteArray


func _init(show: Gen4MoveAnimation) -> void:
	_show = show
	_points = Gen4Tables.of(show.files, &"battler_points")
	_axes = Gen4Tables.of(show.files, &"emitter_axes")


func open(index: int, member: int) -> void: ## `LoadParticleSystem`.
	close(index)
	var file: NdsParticleFile = _read(member)
	if file == null:
		return
	var out := System.new()
	out.particles = NdsParticles.new(file, randi())
	out.view = _show.view.stage.add_particles(out.particles)
	_systems[index] = out


func _read(member: int) -> NdsParticleFile:
	var key: Array = [_show.view.data.id, member]
	var kept: Array = _files.get(key, [])
	if kept.is_empty():
		var file: NdsParticleFile = NdsParticleFile.open(_show.files.unpacked(ARCHIVE, member))
		if file == null:
			return null
		kept = [file, file.kinds.map(func(kind: NdsParticleFile.Kind) -> Array: return kind.pulls)]
		if _files.size() >= FILES_KEPT:
			_files.erase(_files.keys()[0])
		_files[key] = kept
	for index: int in kept[1].size():
		kept[0].kinds[index].pulls = kept[1][index].duplicate(true)
	return kept[0]


func close(index: int) -> void:
	if _systems.has(index):
		_show.view.stage.remove_particles(_systems[index].view)
		_systems.erase(index)


func close_all() -> void:
	for index: int in _systems.keys():
		close(index)
	emitters.clear()


func busy() -> bool: ## Whether any emitter is left.
	return _systems.values().any(func(system: System) -> bool: return not system.particles.emitters.is_empty())


func see(index: int, how: int) -> void: ## `SetCameraProjection`: from the next emitter on.
	_seen[index] = how


func emit(index: int, slot: int, kind: int, way: int) -> void: ## `CreateEmitter`, [param way] being its callback.
	_current = _systems.get(index)
	if _current == null:
		return
	_current.seen = _seen.get(index, Seen.FLAT)
	var emitter: NdsParticles.Emitter = _current.particles.emit(kind)
	emitters[slot] = emitter
	if emitter != null:
		_call_back(emitter, way)
	_current.look()


func _call_back(emitter: NdsParticles.Emitter, way: int) -> void: ## `sEmitterCallbackTable`, those the scripts use.
	var attacker: int = _show.attacker
	var defender: int = _show.defender
	match way:
		3:
			emitter.place(point(attacker))
		4:
			emitter.place(point(defender))
		17:
			_place_by_numbers(emitter, _show.numbers(6))
		18:
			var pixels: Vector2i = OFFSETS.get([_show.type_of(attacker), _show.type_of(defender)], Vector2i.ZERO)
			emitter.place(Vector3(pixels.x, pixels.y, 0.0) * PIXEL / ONE)
		19:
			emitter.place(_point_of(_side(attacker), Point.NORMAL))
		20:
			emitter.place(_point_of(_side(defender), Point.NORMAL))


func point(battler: int, kind: Point = Point.NORMAL) -> Vector3: ## `BattleAnimUtil_GetBattlerWorldPos_*`, as the last system is seen.
	return _point_of(_show.type_of(battler), kind)


func _side(battler: int) -> int: ## The type of whoever fights alone on its side.
	return int(_show.theirs(battler)) + (TYPES if _show.view.contest else 0)


func _point_of(type: int, kind: Point) -> Vector3:
	return _vector(_points, ((type * Point.size() + kind) * 2 + (_current.seen if _current != null else Seen.FLAT)) * PLACE_SIZE)


static func _vector(table: PackedByteArray, at: int) -> Vector3:
	return Vector3(table.decode_s32(at), table.decode_s32(at + 4), table.decode_s32(at + 8)) / ONE if at + PLACE_SIZE <= table.size() else Vector3.ZERO


static func pixels(at: Vector3) -> Vector2i: ## From the middle of the screen, downwards.
	return Vector2i(roundi(at.x * ONE) / PIXEL, -(roundi(at.y * ONE) / PIXEL))


func gone(slot: int) -> bool:
	return emitters.get(slot) == null


func end(emitter: NdsParticles.Emitter) -> void: ## `ParticleSystem_DeleteEmitter`.
	for system: System in _systems.values():
		if emitter in system.particles.emitters:
			system.particles.remove(emitter)


## `BattleAnimEmitterCb_Generic`: six numbers say its depth, whether the defender is where it starts, its place,
## its axis, what pulls its particles, and the camera; some ask for more numbers.
func _place_by_numbers(emitter: NdsParticles.Emitter, numbers: PackedInt32Array) -> void:
	if numbers.is_empty():
		return
	var start: int = _show.defender if numbers[1] in [1, 3] else _show.attacker
	var end_at: int = _show.attacker if numbers[1] in [1, 3] else _show.defender
	var place := Vector3.ZERO
	if numbers[2] != 0:
		place = _place(numbers[2], start, end_at)
		emitter.place(place)
	if numbers[3] != 0:
		emitter.axis = _hall_axis(numbers[3], numbers[1], start, end_at) if _show.view.contest and numbers[3] not in BATTLE_AXES else _axis(numbers[3], start, end_at)
	for flag: int in [GRAVITY, MAGNET, CONVERGENCE]:
		if numbers[4] & flag != 0:
			_pull(emitter.kind, flag, place, start, end_at)
	_turn_camera(numbers[5], end_at)
	if numbers[0] in [1, 2]:
		var alone: bool = _show.type_of(end_at) % TYPES == 0
		emitter.at.z = emitter.kind.base.z + (0.0 if alone else -1.3125) + (0.0625 if numbers[0] == 1 else 0.0)


func _sign(start: int, flips: int) -> float: ## `GenericEmitterCallback_GetDirectionForBattlers`: what is given for the player's side is turned round for the foe's.
	return -1.0 if flips != 1 and _show.theirs(start) else 1.0


func _place(which: int, start: int, end_at: int) -> Vector3:
	if which == EXPLICIT:
		var given: PackedInt32Array = _show.numbers(4)
		var way: float = _sign(start, given[0])
		return Vector3(given[1] * way, given[2] * way, given[3]) / ONE
	if _show.view.contest and HALL_POINTS.has(which):
		return Vector3(HALL_POINTS[which].x, HALL_POINTS[which].y, 0.0)
	if FOR_TYPES.has(which):
		var spot: Vector2 = FOR_TYPES[which][_show.type_of(start) % TYPES]
		return Vector3(spot.x, spot.y, 0.0)
	if FIXED_POINTS.has(which):
		return FIXED_POINTS[which]
	var out: Vector3
	if which in BY_SIDE:
		out = _point_of(_side(_show.attacker if which == BY_SIDE[0] else _show.defender), Point.NORMAL)
	elif which in AT_START or which == AT_END:
		out = point(end_at if which == AT_END else start)
	else:
		out = point(end_at if which & 1 != 0 else start, PLACED[which >> 1])
	if which in MOVED:
		var given: PackedInt32Array = _show.numbers(4)
		out += Vector3(given[1], given[2], given[3]) * _sign(start, given[0]) / ONE
	return out


func _hall_axis(which: int, target: int, start: int, end_at: int) -> Vector3: ## The same in a contest, whose performer looks to the left.
	var from: int = _show.type_of(start) % TYPES
	if which in [4, 5]:
		return _axis_of([4, 4, 2], from, _show.type_of(end_at) % TYPES) * Vector3(-1.0, 1.0, 1.0)
	if which in [6, 7]:
		return HALL_AXIS * (1.0 if from == 0 else -1.0)
	var row: Array = HALL_AXES.get(which, [HALL_AXIS])
	return row[-1] if target == TARGETS_DEFENDER else row[0]


func _axis(which: int, start: int, end_at: int) -> Vector3: ## `GenericEmitterCallback_ApplyAxis`.
	var from: int = _show.type_of(start) % TYPES
	var to: int = _show.type_of(end_at) % TYPES
	if FIXED_AXES.has(which):
		return FIXED_AXES[which]
	match which:
		1, 2:
			return _axis_of([4, 4, 2], from, to)
		4, 5:
			return _axis_of([4, 4, 2], from, to) if from & 1 == to & 1 else _axis_of([4, 4, 2], from & 1, to & 1)
		6, 7:
			return PAIR_AXES[from].get(to, PAIR_AXES[from][-1])
		24:
			return TYPE_AXES[from]
		26:
			return SIDE_AXES[from & 1]
	return _axis_of(AXIS_TABLES.get(which >> 1, [0, 0, 1]), from, to)


func _axis_of(tables: Array, from: int, to: int) -> Vector3:
	var at: int = from * TYPES + to
	var out: Vector3 = _vector(_axes, (int(tables[1]) * TYPES * TYPES + at) * PLACE_SIZE)
	out.x = _vector(_axes, (int(tables[0]) * TYPES * TYPES + at) * PLACE_SIZE).x
	out.z /= float(tables[2])
	return out


func _pull(kind: NdsParticleFile.Kind, flag: int, place: Vector3, start: int, end_at: int) -> void: ## `generic_emitter_callback_behavior.c`: it changes the file's emitter, not just the one shown.
	var numbers: PackedInt32Array = _show.numbers(5)
	var which: NdsParticleFile.Pull = {GRAVITY: NdsParticleFile.Pull.GRAVITY, MAGNET: NdsParticleFile.Pull.MAGNET, CONVERGENCE: NdsParticleFile.Pull.CONVERGENCE}[flag]
	for pull: Dictionary in kind.pulls:
		if pull["kind"] != which or numbers.is_empty():
			continue
		var way: float = _sign(start, numbers[1])
		var given: Vector3 = Vector3(numbers[2], numbers[3], numbers[4]) * way / ONE
		if flag == GRAVITY:
			pull["by"] = given if numbers[0] == 1 else -place
			continue
		var goal: Vector3 = _pull_goal(numbers, pull["target"] * way, given, start, end_at) - place
		if flag == MAGNET:
			goal.z += place.z
		pull["target"] = goal


func _pull_goal(numbers: PackedInt32Array, own: Vector3, given: Vector3, start: int, end_at: int) -> Vector3:
	match numbers[0]:
		0:
			return own
		1:
			return given
		2:
			return point(start)
		3:
			return point(end_at)
		4:
			return point(end_at) * numbers[2] / maxi(numbers[3], 1)
	return Vector3.ZERO


func _turn_camera(which: int, end_at: int) -> void: ## `sCameraFuncs`, those the scripts use.
	if which == LOOKS_AT_END:
		_current.target = point(end_at, Point.LOOK_AT)
	elif which == 4 and _show.view.contest:
		_current.turn(deg_to_rad(HALL_VIEW.x), deg_to_rad(HALL_VIEW.y))
		_current.seen = Seen.FLAT
	elif VIEWS.has(which):
		_current.turn(deg_to_rad(VIEWS[which].x), deg_to_rad(VIEWS[which].y))
		if which != 0:
			_current.seen = Seen.FLAT
