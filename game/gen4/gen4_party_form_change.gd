class_name Gen4PartyFormChange
extends RefCounted

## `form_change.c`: the sparks a Giratina or a Shaymin changes its form under on [Gen4PartyPage], then its
## cry and a message. The form itself changes before.

const PARTICLES: StringName = &"pokelist_particle"
const SPARKS: Dictionary = { ## By species: the file, its emitters, the frame the icon changes on and the sound.
	Gen4Mon.GIRATINA: [0, [0, 1, 2], 65, &"SEQ_SE_PL_W467109"],
	Gen4Mon.SHAYMIN: [1, [0, 1], 35, &"SEQ_SE_PL_W363"],
}
const PLACES: Array[Vector2] = [ ## By slot, on the particles' own scale.
	Vector2(-4.0283203125, 2.9296875), Vector2(1.220703125, 2.8076171875), Vector2(-4.0283203125, 1.220703125), Vector2(1.220703125, 0.8544921875),
	Vector2(-4.0283203125, -0.732421875), Vector2(1.220703125, -1.0986328125),
]
const LIT_AFTER: int = 4 ## Steps before the first spark.

var _page: Gen4PartyPage
var _then: Callable
var _sparks: Array
var _stage: Gen4Stage
var _particles: NdsParticles
var _clock: int = 0


func _init(page: Gen4PartyPage, then: Callable) -> void: ## [param then] follows the cry.
	_page = page
	_then = then
	_sparks = SPARKS[int(page.mon()["species"])]
	Gen4PokedexRecords.meet(page.data, page.state, page.mon())


func step(_pad: Gen4Pad) -> void:
	_clock += 1
	if _clock == LIT_AFTER:
		_light()
	elif _clock > LIT_AFTER and _stage != null:
		_shine()
	elif _clock > LIT_AFTER and not _page.playing(&"cry"):
		_then.call()


func _light() -> void:
	_particles = NdsParticles.new(NdsParticleFile.open(_page.files.unpacked(PARTICLES, _sparks[0])))
	_stage = Gen4Stage.on(_page.stage)
	_stage.add_particles(_particles).late = true
	var place: Vector2 = PLACES[_page.panels.at]
	for emitter: int in _sparks[1]:
		_particles.emit(emitter, Vector3(place.x, place.y, 0.0))
	_page.sound(_sparks[3])


func _shine() -> void:
	if _clock - LIT_AFTER == _sparks[2]:
		_page.panels.draw(_page.panels.at)
	_stage.step()
	if _clock - LIT_AFTER > _sparks[2] and _particles.emitters.is_empty():
		_stage.queue_free()
		_stage = null
		_page.sounds.append({"kind": "cry", "species": int(_page.mon()["species"]), "form": int(_page.mon()["form"])})
