extends GutTest

## What a DS particle is given when it is born, without a cartridge: which of its numbers are drawn, and in which order.

const SEED: int = 0x1234567
const DRAWN_BEFORE: int = 6 ## Of a particle born on a point: two speeds, a way of three and a size.


func _particles(random_angle: bool) -> NdsParticles:
	var kind := NdsParticleFile.Kind.new()
	kind.random_angle = random_angle
	kind.angle = 77
	kind.count = 1.0
	kind.interval = 1
	kind.particle_life = 10
	kind.loop = 1
	kind.look = NdsParticleFile.Look.new()
	var file := NdsParticleFile.new()
	file.kinds.append(kind)
	return NdsParticles.new(file, SEED)


func _drawn(count: int) -> int: ## `SPLRandom_Next`
	var out: int = SEED
	for number: int in count:
		out = (out * 0x5EEDF715 + 0x1B0CB173) & 0xFFFFFFFF
	return out


func test_a_random_angle_is_the_low_half_of_its_number() -> void:
	var particles: NdsParticles = _particles(true)
	var emitter: NdsParticles.Emitter = particles.emit(0)
	particles.step()
	assert_eq(emitter.particles.size(), 1)
	assert_eq(emitter.particles[0].turn, _drawn(DRAWN_BEFORE + 1) & 0xFFFF)
	assert_eq(particles.random, _drawn(DRAWN_BEFORE + 2), "and its life is drawn after it")


func test_an_angle_that_is_given_draws_nothing() -> void:
	var particles: NdsParticles = _particles(false)
	var emitter: NdsParticles.Emitter = particles.emit(0)
	particles.step()
	assert_eq(emitter.particles[0].turn, 77)
	assert_eq(particles.random, _drawn(DRAWN_BEFORE + 1))


func test_a_flat_shape_spreads_along_two_axes() -> void:
	for row: Array in [[NdsParticleFile.Shape.DISC, 4], [NdsParticleFile.Shape.CYLINDER, 5], [NdsParticleFile.Shape.TUBE, 3]]:
		var particles: NdsParticles = _particles(false)
		particles.file.kinds[0].shape = row[0]
		particles.file.kinds[0].radius = 1.0
		particles.emit(0)
		particles.step()
		assert_eq(particles.random, _drawn(int(row[1]) + 4), "a way of two, their spreads and a height; then two speeds, a size and a life")
