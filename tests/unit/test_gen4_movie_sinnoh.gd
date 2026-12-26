extends GutTest

## What Diamond's and Pearl's movie and way in to the title add to Platinum's, without a cartridge.


class Way extends Gen4TitleEntrance:
	var lights: Array = []
	var wipes: Array = []

	func _init(last: int) -> void:
		super(null, Vector3.ZERO, Vector3.ZERO)
		_last = last
		_acts = _flares(2)

	func _light(bright: int) -> void:
		lights.append([_count, bright])

	func _wipe(out: bool, steps: int, every: int, white: bool, _screens: Array[Gen4Surface]) -> void:
		wipes.append([_count, out, steps, every, white])

	func _flares(from: int) -> Array[Array]: ## Nobody's screens.
		return [[from, _flare.bind(1)], [from + FLASH, _flare.bind(-1)], [from + FLASH * 2, _wipe.bind(true, 5, 2, true, [] as Array[Gen4Surface])]]


func test_twinkles_come_in_pairs_and_show_when_told() -> void:
	var twinkles := Gen4MovieTwinkles.new(Gen3Random.new())
	var sprites: Array[Gen4Sprite] = []
	for number: int in Gen4MovieTwinkles.SPRITES:
		sprites.append(autofree(Gen4Sprite.new()))
		twinkles.add([sprites[number]] as Array[Gen4Sprite], [0] as Array[int])
	var there: Callable = func() -> int: return twinkles._all.filter(func(one: Gen4MovieSparkles.Sparkle) -> bool: return one.left > 0).size()
	var counts: Array[int] = []
	for step: int in 9:
		twinkles.step()
		counts.append(there.call())
	assert_eq(counts, [2, 2, 2, 2, 4, 4, 4, 4, 4] as Array[int], "the first two are gone as the third two come")
	assert_false(sprites.any(func(sprite: Gen4Sprite) -> bool: return sprite.visible))
	twinkles.shown = true
	twinkles.every = Gen4MovieTwinkles.SELDOM
	for step: int in 15:
		twinkles.step()
	assert_eq(there.call(), 0)
	twinkles.step()
	assert_eq(there.call(), 2)
	assert_eq(sprites.filter(func(sprite: Gen4Sprite) -> bool: return sprite.visible).size(), 2)


func test_the_first_forms_come_in_their_own_order_and_wait() -> void:
	var starters := Gen4MovieStarters.new(null)
	assert_eq(starters.order, [0, 1, 2] as Array[int])
	assert_true(starters.stays.all(func(count: int) -> bool: return count > 0))
	var last: Gen4MovieStarters = Gen4MovieStarters.by_the_clock(null, {"hour": 0, "minute": 0, "second": 0})
	assert_eq(last.stays, [0, 0, 0] as Array[int])
	for number: int in 3:
		assert_eq(last.species[number], starters.species[number] + 2, "two evolutions on")


func test_a_way_in_flares_up_and_back() -> void:
	var way := Way.new(24)
	var steps: int = 1
	while not way.step():
		steps += 1
	assert_eq(steps, 25)
	assert_eq(way.lights.front(), [2, 0])
	assert_eq(way.lights.filter(func(row: Array) -> bool: return row[1] == Gen4Page.WHITE), [[12, Gen4Page.WHITE]])
	assert_eq(way.lights.back(), [22, 0])
	assert_eq(way.wipes, [[22, true, 5, 2, true]])


func test_each_number_of_the_camera_goes_its_own_way() -> void:
	var at := Vector3(0, 10, -4)
	var to := Vector3(7, 9, -20)
	at = Gen4TitleGem._nearer(at, to)
	assert_eq(at, Vector3(3, 9, -7))
	for step: int in 2:
		at = Gen4TitleGem._nearer(at, to)
	assert_eq(at, Vector3(7, 9, -13))


func test_a_stage_shows_what_is_at_the_corner_of_a_pixel() -> void:
	var middle: Vector4 = Gen4Stage._through_corners(Projection.IDENTITY) * Vector4(0.0, 0.0, 0.0, 1.0)
	assert_almost_eq(middle.x * Gen4Surface.SIZE.x / 2.0, 0.5, 0.0001)
	assert_almost_eq(middle.y * Gen4Surface.SIZE.y / 2.0, -0.5, 0.0001)
