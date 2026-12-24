extends GutTest


class PaperCartridge extends Gen3MenuFixture:
	func _runs_of(section: StringName) -> Dictionary:
		return {"confetti": _blank(Gen3Confetti.KINDS * 32), "confetti_palette": _blank(0x20)} if section == &"hall_of_fame" else super(section)


func test_paper_falls_and_is_gone() -> void:
	var confetti := Gen3Confetti.new(Gen3Random.new(), 20)
	var piece: Dictionary = confetti.throw()
	var last: int = Gen3Confetti.place(piece).y
	var frames: int = 0
	while not confetti.pieces.is_empty():
		confetti.step()
		frames += 1
		if not confetti.pieces.is_empty():
			assert_gt(Gen3Confetti.place(piece).y, last)
			last = Gen3Confetti.place(piece).y
	assert_true(frames == 22 or frames == 12, str(frames))


func test_the_field_is_showered_for_three_seconds_and_cleared() -> void:
	var data := PaperCartridge.new()
	data.id = RomRegistry.EMERALD
	data.generation = RomRegistry.GEN3
	var sprites := Gen3ObjectSprites.new(data)
	Gen3Confetti.over_field(sprites, Gen3Random.new())
	var most: int = 0
	var frames: int = 0
	while not sprites.pics.is_empty() and frames < 600:
		sprites.step_pics()
		frames += 1
		if not sprites.pics.is_empty():
			most = maxi(most, sprites.pics[0]["loose"].size())
	assert_between(frames, Gen3Confetti.TIME + 40, Gen3Confetti.TIME + 120)
	assert_between(most, 20, 40)
	assert_eq(sprites.effect_slot(false), Gen3ObjectEvents.COUNT)
