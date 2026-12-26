extends GutTest

const STEPS: int = 6
const WHOLE: int = 256 * 192


func _area(type: int, step: int) -> int: ## How many pixels are hidden, none of them twice.
	var out: int = 0
	var seen: Array[Rect2i] = []
	for part: Rect2i in Gen4Wipe.covered(type, step, STEPS):
		assert_true(Rect2i(0, 0, 256, 192).encloses(part), "type %d step %d inside the screen" % [type, step])
		assert_false(seen.any(func(other: Rect2i) -> bool: return other.intersects(part)), "type %d step %d without overlap" % [type, step])
		seen.append(part)
		out += part.get_area()
	return out


func _shapes() -> Array:
	return range(2, Gen4Wipe.ROWS.size())


func test_every_way_out_ends_covered_and_every_way_in_ends_clear() -> void:
	for type: int in _shapes():
		var end: int = Gen4Wipe.last(type, STEPS)
		assert_eq(_area(type, end), WHOLE if Gen4Wipe.covers(type) else 0, "type %d" % type)
		assert_eq(_area(type, end + 1), _area(type, end))


func test_a_wipe_starts_from_the_other_end() -> void:
	for type: int in _shapes():
		if type in [34, 35]:
			continue # The wings already touch the middle lines as they start.
		var hidden: int = _area(type, 0)
		assert_between(hidden if Gen4Wipe.covers(type) else WHOLE - hidden, 0, 700, "type %d but for column 255 and a tip" % type)


func test_a_wipe_only_ever_goes_one_way() -> void:
	for type: int in _shapes():
		var before: int = _area(type, 0)
		for step: int in range(1, Gen4Wipe.last(type, STEPS) + 1):
			var now: int = _area(type, step)
			assert_true(now >= before if Gen4Wipe.covers(type) else now <= before, "type %d step %d" % [type, step])
			before = now


func test_bands_and_circles_are_where_the_hardware_puts_them() -> void:
	assert_eq(Gen4Wipe.covered(2, 1, 6), [Rect2i(0, 0, 256, 32)] as Array[Rect2i])
	assert_eq(Gen4Wipe.covered(5, 3, 6), [Rect2i(0, 0, 256, 96)] as Array[Rect2i])
	assert_eq(Gen4Wipe.covered(12, 0, 6), [Rect2i(255, 0, 1, 192)] as Array[Rect2i])
	var middle: Array = Gen4Wipe.covered(16, 4, 8).filter(func(part: Rect2i) -> bool: return part.position.y <= 96 and part.end.y > 96)
	assert_eq(middle.map(func(part: Rect2i) -> Vector2i: return Vector2i(part.position.x, part.end.x)), [Vector2i(255, 256)])
	assert_eq(_area(16, 5), WHOLE - _circle(42))


func _circle(radius: int) -> int:
	var out: int = 0
	for off: int in range(-radius + 1, radius):
		out += int(sqrt(radius * radius - off * off)) * 2
	return out


func _page() -> Gen4Page:
	var data := GameData.new()
	data.id = &"platinum"
	return Gen4Page.new(data)


func _run(page: Gen4Page, told: Array) -> int:
	var pad := Gen4Pad.new()
	var count: int = 0
	while told.is_empty() and count < 100:
		page.advance(pad.step([], []))
		count += 1
	return count


func test_a_page_tells_when_a_wipe_is_over() -> void:
	var page: Gen4Page = _page()
	for row: Array in [[0, 6, 1, 7], [16, 6, 2, 13], [2, 6, 1, 8], [40, 10, 1, 12], [32, 4, 3, 16]]:
		var told: Array = []
		page.wipe(true, row[0], row[1], row[2], false, func() -> void: told.append(true))
		assert_eq(_run(page, told), row[3], "type %d" % row[0])
		assert_eq(page.top.brightness, Gen4Page.DARK)
		page.wipe(false, row[0], row[1], row[2], false, func() -> void: told.append(true))
		told.clear()
		assert_eq(_run(page, told), row[3])
		assert_eq(page.top.brightness, 0)
	page.top.free()
	page.bottom.free()


func test_a_fade_takes_the_steps_it_is_given_and_white_is_white() -> void:
	var page: Gen4Page = _page()
	var told: Array = []
	page.fade(0, Gen4Page.DARK, 6, 2, func() -> void: told.append(true))
	assert_eq(_run(page, told), 12)
	assert_eq([1, 2, 3, 4, 5, 6].map(func(step: int) -> int: return Gen4Wipe.brightness(0, -16, step, 6)), [-2, -5, -7, -10, -13, -16])
	page.wipe(false, 9, 6, 1, true)
	assert_eq(page.top.picture().get_pixel(9, 9), Color.WHITE)
	page.top.free()
	page.bottom.free()
