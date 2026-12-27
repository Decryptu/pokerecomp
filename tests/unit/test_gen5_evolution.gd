extends GutTest
## The squares that a Pokémon falls into as it evolves.


func test_the_pieces_go_and_come_back_as_the_new_form() -> void:
	var pieces := Gen5EvolutionPieces.new()
	var homes: PackedVector3Array = pieces.places.duplicate()
	pieces.clear()
	for frame: int in 32:
		pieces.step()
	assert_eq(pieces.look, Gen5EvolutionPieces.Look.IDLE)
	pieces.moving = true
	var frames: int = 0
	while pieces.look != Gen5EvolutionPieces.Look.RETURNED and frames < 2000:
		pieces.step()
		frames += 1
	assert_between(frames, 600, 760, "The sounds are timed for it.")
	assert_eq(pieces.places, homes)
	assert_false(pieces.changed.has(0))
	assert_eq(pieces.light, Gen5EvolutionPieces.WHITE)


func test_stopped_they_are_white_at_once() -> void:
	var pieces := Gen5EvolutionPieces.new()
	pieces.look = Gen5EvolutionPieces.Look.IDLE
	pieces.moving = true
	for frame: int in 50:
		pieces.step()
	pieces.stop()
	for frame: int in 34:
		pieces.step(true)
	assert_eq(pieces.look, Gen5EvolutionPieces.Look.RETURNED)
	assert_false(pieces.changed.has(1), "It is still what it was.")
