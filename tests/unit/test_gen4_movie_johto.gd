extends GutTest

## What HeartGold's and SoulSilver's opening movie is made of, without a cartridge: its windows, what glides at each vertical
## blank, the line that wipes a screen, what ends it.

const FULL := Rect2i(0, 0, 256, 192)
const BAND := Vector4i(0, 64, 255, 128)
const ONLY_FIRST: int = 0x11
const BUT_SECOND: int = 0x1D


class Moving extends Gen4MovieJohtoScene:
	func _init(of: Gen4MoviePage) -> void:
		super(of)
		_acts = [[0, _begin], [40, func() -> void: pass]]

	func _begin() -> void:
		_scroll(top.layer(1), Vector2i(-8, 0), 8)
		_scroll_by_step(top.layer(2), Vector2i(0, 12), 4)
		_scroll(bottom.layer(0), Vector2i(0, 64), FOREVER)


class Waiting extends Gen4MovieScene:
	func _init(of: Gen4MoviePage) -> void:
		super(of)
		_acts = [[0, func() -> void: page.listening = true], [20, func() -> void: pass]]


func after_each() -> void: ## A closed page's nodes go at the end of the frame.
	await get_tree().process_frame


func _movie(scene: GDScript) -> Gen4MovieJohtoPage:
	var data := GameData.new()
	data.id = RomRegistry.HEARTGOLD
	var out := Gen4MovieJohtoPage.new(data)
	out._scenes = [scene] as Array[GDScript]
	return out


func _step(movie: Gen4MoviePage, pad: Gen4Pad = Gen4Pad.new()) -> void:
	movie.advance(pad.step([] as Array[int], [] as Array[int]))


func _parts(surface: Gen4Surface, number: int) -> Array[Rect2i]:
	return surface.layer(number).parts


func test_a_window_lets_in_what_its_mask_names() -> void:
	var surface: Gen4Surface = autofree(Gen4Surface.new())
	var windows := Gen4Windows.new(surface)
	windows.let(Gen4Windows.ALL, ONLY_FIRST)
	windows.spread(BAND)
	windows.cut()
	assert_eq(_parts(surface, 0).reduce(func(sum: int, part: Rect2i) -> int: return sum + part.get_area(), 0), FULL.get_area())
	assert_eq(_parts(surface, 1), [Rect2i(0, 64, 256, 64)] as Array[Rect2i], "the whole breadth takes the two windows")
	windows.on = 1
	windows.cut()
	assert_eq(_parts(surface, 1), [Rect2i(1, 64, 255, 64)] as Array[Rect2i], "the second has the first column")
	windows.on = 0
	windows.cut()
	assert_eq(_parts(surface, 1), [FULL] as Array[Rect2i], "without windows there is no outside")


func test_the_first_window_goes_before_the_second() -> void:
	var surface: Gen4Surface = autofree(Gen4Surface.new())
	var windows := Gen4Windows.new(surface)
	windows.let(Gen4Windows.ALL, 0)
	windows.place(0, Vector4i(100, 0, 150, 192))
	windows.place(1, Vector4i(70, 0, 200, 192))
	windows.inside[1] = BUT_SECOND
	windows.cut()
	assert_eq(_parts(surface, 0), [Rect2i(70, 0, 130, 192)] as Array[Rect2i])
	assert_eq(_parts(surface, 1), [Rect2i(100, 0, 50, 192)] as Array[Rect2i])


func test_a_layer_shown_in_one_place_has_that_one_part() -> void:
	var surface: Gen4Surface = autofree(Gen4Surface.new())
	surface.layer(2).shown = Rect2i(8, 16, 24, 32)
	assert_eq(_parts(surface, 2), [Rect2i(8, 16, 24, 32)] as Array[Rect2i])


func test_what_glides_goes_twice_a_step_or_once() -> void:
	var movie: Gen4MovieJohtoPage = _movie(Moving)
	_step(movie)
	var seen: Array = []
	for step: int in 5:
		_step(movie)
		var row: Array = [movie.top.layer(1).scroll.x, movie.top.layer(2).scroll.y]
		row.append(movie.halfway())
		row.append_array([movie.top.layer(1).scroll.x, movie.bottom.layer(0).scroll.y])
		seen.append(row)
	assert_eq(seen.map(func(row: Array) -> Array: return [row[0], row[3]]), [[-2, -3], [-4, -5], [-6, -7], [-8, -8], [-8, -8]])
	assert_eq(seen.map(func(row: Array) -> int: return row[1]), [3, 6, 9, 12, 12], "what the games move once a step")
	assert_true(seen.all(func(row: Array) -> bool: return row[2]), "the last goes on for ever")
	movie.close()


func test_what_glides_does_not_need_the_half_steps() -> void:
	var one: Gen4MovieJohtoPage = _movie(Moving)
	var other: Gen4MovieJohtoPage = _movie(Moving)
	for step: int in 6:
		_step(one)
		_step(other)
		other.halfway()
	_step(one)
	_step(other)
	for number: int in [1, 2]:
		assert_eq(one.top.layer(number).scroll, other.top.layer(number).scroll)
	assert_eq(one.bottom.layer(0).scroll, other.bottom.layer(0).scroll)
	one.close()
	other.close()


func test_a_line_turns_about_the_middle_of_the_upper_edge() -> void:
	var area := func(parts: Array[Rect2i]) -> int: return parts.reduce(func(sum: int, part: Rect2i) -> int: return sum + part.get_area(), 0)
	var left: Array[int] = []
	for eighth: int in 8:
		var hides: int = area.call(Gen4MovieJohtoScene._swept(0x1000 * eighth, false))
		assert_eq(hides + int(area.call(Gen4MovieJohtoScene._swept(0x1000 * eighth, true))), FULL.get_area())
		left.append(hides)
	for eighth: int in 7:
		assert_gt(left[eighth], left[eighth + 1])
	assert_eq(Gen4MovieJohtoScene._swept(0x4000, false), [Rect2i(0, 0, 127, 192)] as Array[Rect2i])


func test_a_touch_ends_it_too_and_leaves_white_screens() -> void:
	var movie: Gen4MovieJohtoPage = _movie(Waiting)
	assert_eq([movie.top.brightness, movie.bottom.brightness], [Gen4Page.DARK, Gen4Page.DARK])
	_step(movie)
	var pad := Gen4Pad.new()
	movie.advance(pad.step([] as Array[int], [] as Array[int], Vector2i(10, 10)))
	assert_eq(movie.result, {"skipped": true})
	assert_eq([movie.top.brightness, movie.bottom.brightness], [Gen4Page.WHITE, Gen4Page.WHITE])
	movie.close()


func test_it_stands_still_where_the_cartridge_loads() -> void:
	var movie: Gen4MovieJohtoPage = _movie(Moving)
	movie.rests = {3: 2} as Dictionary[int, int]
	var counts: Array[int] = []
	for step: int in 7:
		_step(movie)
		counts.append(movie.count)
	assert_eq(counts, [1, 2, 3, 3, 3, 4, 5] as Array[int])
	movie.close()
