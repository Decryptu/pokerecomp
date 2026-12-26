class_name Gen4MovieStarters
extends RefCounted

## The last forms of Sinnoh's starters in Platinum's movie (`ov77_021D6E78`): one jumps in, shrinking to its size, bursts
## into particles of its own and jumps out. The clock says which two of the three come, and in which order.

const SPECIES: Array[int] = [389, 392, 395]
const PLACES: Array[int] = [0x5C, 0xE0, 0x50] ## How far right each begins.
const LINE: int = 0xC0
const IN: Array[Vector2i] = [Vector2i(6, -16), Vector2i(-16, -16), Vector2i(8, -16)] ## A step,
const OUT: Array[Vector2i] = [Vector2i(-3, -18), Vector2i(-6, -16), Vector2i(6, -20)]
const STEPS: int = 6 ## for so many.
const BIG: int = 0x400 ## In 256ths, at first,
const SHRINKS: int = 0x80 ## and less a step.
const WHOLE: int = 0x100
const NEAREST: int = 1023
const REST: int = 19 ## The movie goes on a step ahead of what is seen here.
const PARTICLES: StringName = &"particledata"
const PARTICLES_MEMBER: int = 4
const EMITTERS: Array[Array] = [[6, 7, 8], [3, 4, 5], [0, 1, 2]]
const PIXEL: float = 172.0 / 4096.0 ## Of the screen, in the particles' space.
const NEARER: float = 64.0 / 4096.0
const MIDDLE := Vector2(128, 96)

var showing: bool = false
var order: Array[int] = [] ## Of [constant SPECIES].
var _page: Gen4MoviePage
var _stage: Gen4Stage
var _particles: NdsParticles
var _actor: Gen4Actor
var _kind: int
var _acts: Array[Callable] = [_jump_in, _burst, _burn, _jump_out, _rest]
var _act: int = 0
var _count: int = 0 ## Steps of this act.


func _init(page: Gen4MoviePage, time: Dictionary) -> void:
	_page = page
	var forward: bool = (int(time["hour"]) * int(time["minute"]) + int(time["second"])) & 1 != 0
	for number: int in SPECIES.size():
		order.append(posmod(int(time["second"]) + (number if forward else -number), SPECIES.size()))


func show(number: int) -> void:
	if _stage == null:
		_stage = Gen4Stage.on(_page.top)
		_particles = NdsParticles.new(NdsParticleFile.open(_page.files.unpacked(PARTICLES, PARTICLES_MEMBER)), _page.sparks)
		_stage.add_particles(_particles)
	_kind = order[number]
	var picture: Array = Gen4Pics.of(_page.data, SPECIES[_kind])
	var colours := Gen4Palette.new(Gen4Palette.ROW)
	colours.put(picture[1])
	_actor = _stage.add(Gen4Actor.new(picture[0], colours))
	_actor.position = Vector2(PLACES[_kind], LINE)
	_actor.scale = Vector2.ONE * BIG / WHOLE
	_actor.depth = NEAREST
	_actor.shown = false
	_act = 0
	_count = 0
	showing = true


func step() -> void:
	if _stage != null:
		_stage.step()
	if showing:
		_step_act()


func _step_act() -> void:
	_count += 1
	if _acts[_act].call():
		_act += 1
		_count = 0
		showing = _act < _acts.size()


func _jump_in() -> bool:
	_actor.shown = true
	_actor.position += Vector2(IN[_kind])
	_actor.scale -= Vector2.ONE * SHRINKS / WHOLE
	return _count == STEPS


func _burst() -> bool:
	var from: Vector2 = (_actor.position - MIDDLE) * PIXEL
	for kind: int in EMITTERS[_kind]:
		_particles.emit(kind, Vector3(from.x, from.y, NEARER))
	return true


func _burn() -> bool:
	return _particles.emitters.is_empty()


func _jump_out() -> bool:
	_actor.position += Vector2(OUT[_kind])
	if _count == STEPS:
		_stage.remove(_actor)
	return _count == STEPS


func _rest() -> bool:
	return _count == REST


func close() -> void:
	_stage.queue_free()
	_stage = null
