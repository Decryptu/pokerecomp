class_name Gen4FrontierEffects
extends RefCounted
## `frontier_particle_system.c` and two small tasks of `ov104_02231F74.c`: the particles over a hall's room, and its shaking.

const ARCHIVE: StringName = &"frontier_particle"
const PRIORITY: int = 1

var shake := Vector2i.ZERO ## Pixels the room is moved by, one way and the other.
var _page: Gen4FrontierPage
var _stage: Gen4Stage
var _systems: Dictionary[int, NdsParticleView] = {}
var _every: int = 0
var _waited: int = 0
var _turns: int = 0


func _init(page: Gen4FrontierPage) -> void:
	_page = page


func open(index: int, member: int, flat: bool) -> void:
	if _stage == null:
		_stage = Gen4Stage.on(_page.top, PRIORITY)
	close(index)
	var particles := NdsParticles.new(NdsParticleFile.open(_page.files.unpacked(ARCHIVE, member)))
	_systems[index] = _stage.add_particles(particles, NdsParticleView.flat() if flat else NdsParticleView.deep())


func close(index: int) -> void:
	if _systems.has(index):
		_stage.remove_particles(_systems[index])
		_systems.erase(index)


func emit(index: int, kind: int) -> void:
	if _systems.has(index):
		_systems[index].particles.emit(kind)


func busy() -> bool:
	return _systems.values().any(func(view: NdsParticleView) -> bool: return not view.particles.emitters.is_empty())


func rock(by: Vector2i, every: int, turns: int) -> void: ## `ov104_0223319C`
	shake = by
	_every = every
	_waited = 0
	_turns = turns


func rocking() -> bool:
	return shake != Vector2i.ZERO


func step() -> void:
	if _stage != null:
		_stage.step()
	if not rocking():
		return
	_waited += 1
	if _waited > _every:
		_waited = 0
		_turns -= 1
		shake = -shake if _turns >= 0 else Vector2i.ZERO


func clear() -> void: ## The room is left.
	if _stage != null:
		_stage.queue_free()
	_stage = null
	_systems = {}
	shake = Vector2i.ZERO
