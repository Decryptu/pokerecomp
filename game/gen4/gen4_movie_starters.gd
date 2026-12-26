class_name Gen4MovieStarters
extends RefCounted

## Sinnoh's starters in its movies (`ov77_021D6E78`): one jumps in, shrinking to its size, bursts into particles of its own
## and jumps out. In Platinum they have their last forms, and the clock says which two of the three come, and in which order.

const LAST_FORMS: Array[int] = [389, 392, 395]
const FIRST_FORMS: Array[int] = [387, 390, 393]
const PLACES: Array[int] = [0x5C, 0xE0, 0x50] ## How far right each begins.
const FIRST_PLACES: Array[int] = [0x80, 0x100, 0x50]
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
const FIRST_EMITTERS: Array[Array] = [[4, 5], [2, 3], [0, 1]]
const FIRST_COUNTS: Array[int] = [1795, 1998, 2216] ## Before these steps of the movie the first forms do not leave.
const FLIPPED: int = 390 ## Among the first forms.
const SLIT := Rect2i(0, 32, 255, 127) ## What they leave by.
const PIXEL: float = 172.0 / 4096.0 ## Of the screen, in the particles' space.
const EDGE := Color(0.0, 0.0, 0.0, 0.5)
const NEARER: float = 64.0 / 4096.0
const MIDDLE := Vector2(128, 96)

var showing: bool = false
var order: Array[int] = [0, 1, 2] ## Of these:
var species: Array[int] = FIRST_FORMS
var places: Array[int] = FIRST_PLACES
var emitters: Array[Array] = FIRST_EMITTERS
var stays: Array[int] = FIRST_COUNTS
var way_out: Rect2i = SLIT
var _page: Gen4MoviePage
var _stage: Gen4Stage
var _particles: NdsParticles
var _actor: Gen4Actor
var _kind: int
var _acts: Array[Callable] = [_jump_in, _burst, _burn, _jump_out, _rest]
var _act: int = 0
var _count: int = 0 ## Steps of this act.


func _init(page: Gen4MoviePage) -> void:
	_page = page


static func by_the_clock(page: Gen4MoviePage, time: Dictionary) -> Gen4MovieStarters: ## Platinum's.
	var out := Gen4MovieStarters.new(page)
	out.species = LAST_FORMS
	out.places = PLACES
	out.emitters = EMITTERS
	out.stays = [0, 0, 0]
	out.way_out = Rect2i(Vector2i.ZERO, Gen4Surface.SIZE)
	var way: int = 1 if (int(time["hour"]) * int(time["minute"]) + int(time["second"])) & 1 != 0 else -1
	for number: int in LAST_FORMS.size():
		out.order[number] = posmod(int(time["second"]) + number * way, LAST_FORMS.size())
	return out


func show(number: int) -> void:
	if _stage == null:
		_stage = Gen4Stage.on(_page.top)
		_stage.edge = EDGE
		_particles = NdsParticles.new(NdsParticleFile.open(_page.files.unpacked(PARTICLES, PARTICLES_MEMBER)), _page.sparks)
		_stage.add_particles(_particles)
	_stage.window = Rect2i(Vector2i.ZERO, Gen4Surface.SIZE)
	_kind = order[number]
	var picture: Array = Gen4Pics.of(_page.data, species[_kind])
	var colours := Gen4Palette.new(Gen4Palette.ROW)
	colours.put(picture[1])
	_actor = _stage.add(Gen4Actor.new(picture[0], colours))
	_actor.position = Vector2(places[_kind], LINE)
	_actor.scale = Vector2.ONE * BIG / WHOLE
	_actor.depth = NEAREST
	_actor.shown = false
	_actor.flip_x = species[_kind] == FLIPPED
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
	for kind: int in emitters[_kind]:
		_particles.emit(kind, Vector3(from.x, from.y, NEARER))
	return true


func _burn() -> bool:
	if not _particles.emitters.is_empty() or _page.count <= stays[_kind]:
		return false
	_stage.window = way_out
	return true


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
