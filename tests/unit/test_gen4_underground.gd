extends GutTest
## The rules of Sinnoh's Underground, on walls and tunnels made up here.

const SEED: int = 20061
const ALL := Rect2i(Vector2i.ZERO, Gen4Mining.SIZE)


func _row(thing: int, size: Vector2i, weights: Array, shape := PackedByteArray()) -> Dictionary:
	return {"thing": thing, "size": size, "weights": weights, "shape": shape, "tiles": 0, "colours": 0}


func _rows() -> Array[Dictionary]:
	return [
		_row(1, Vector2i(2, 2), [10, 0, 0, 0]), _row(8, Vector2i(3, 3), [0, 10, 0, 0]), _row(20, Vector2i(2, 1), [5, 5, 0, 0]),
		_row(Gen4Underground.FIRST_PLATE, Vector2i(4, 3), [0, 0, 10, 0]), _row(21, Vector2i(1, 1), [0, 0, 1, 1]), _row(Gen4Mining.FIRST_ROCK, Vector2i(2, 2), [0, 0, 0, 0]),
	]


func _wall(seed_value: int = SEED) -> Gen4Mining:
	return Gen4Mining.new(_rows(), Gen4SdkRandom.new(seed_value))


func _holding(thing: Dictionary, at := Vector2i(5, 5)) -> Gen4Mining: ## A wall with one thing and two layers over all of it.
	var out: Gen4Mining = _wall()
	out.put(thing, at)
	out.treasures = 1
	return out


func _own() -> Gen4Underground:
	return Gen4Underground.new(Gen4State.new(&"platinum"))


func _never(_thing: int) -> bool:
	return false


func test_a_row_is_picked_by_its_share_of_the_weights() -> void:
	assert_eq(Gen4Mining.pick([3, 0, 2], 0), 0)
	assert_eq(Gen4Mining.pick([3, 0, 2], 2), 0)
	assert_eq(Gen4Mining.pick([3, 0, 2], 3), 2, "nothing weighs nothing")
	assert_eq(Gen4Mining.pick([3, 0, 2], 4), 2)


func test_the_weights_go_by_the_trainer_id_and_the_national_pokedex() -> void:
	assert_ne(Gen4Mining.odds(2, false), Gen4Mining.odds(3, false))
	assert_ne(Gen4Mining.odds(2, false), Gen4Mining.odds(2, true))
	assert_eq(Gen4Mining.odds(2, true), Gen4Mining.odds(40000, true))


func test_the_first_wall_ever_has_three_things_and_no_rock() -> void:
	for number: int in 20:
		var wall: Gen4Mining = _wall(number)
		wall.lay(0, true, _never)
		assert_eq(wall.things.size(), 3)
		assert_false(wall.things.any(func(thing: Dictionary) -> bool: return thing.row.thing >= Gen4Mining.FIRST_ROCK))


func test_later_walls_have_two_to_four_treasures_that_do_not_overlap() -> void:
	for number: int in 40:
		var wall: Gen4Mining = _wall(number)
		wall.lay(1, false, _never)
		assert_between(wall.treasures, 2, 4)
		assert_true(wall.things.size() <= Gen4Mining.MOST_THINGS)
		var squares: int = 0
		for thing: Dictionary in wall.things:
			assert_true(ALL.encloses(Rect2i(thing.at, thing.row.size)))
			squares += thing.row.size.x * thing.row.size.y
		assert_eq(Array(wall._under).filter(func(number_there: int) -> bool: return number_there > 0).size(), squares)


func test_a_plate_comes_once_and_never_twice_in_a_wall() -> void:
	for number: int in 30:
		var wall: Gen4Mining = _wall(number)
		wall.lay(2, false, _never)
		var plates: Array = wall.things.filter(func(thing: Dictionary) -> bool: return thing.row.thing == Gen4Underground.FIRST_PLATE)
		assert_true(plates.size() <= 1)
		wall = _wall(number)
		wall.lay(2, false, func(thing: int) -> bool: return thing == Gen4Underground.FIRST_PLATE)
		assert_false(wall.things.any(func(thing: Dictionary) -> bool: return thing.row.thing == Gen4Underground.FIRST_PLATE))


func test_the_pickaxe_loosens_a_cross_and_the_hammer_a_square() -> void:
	var wall: Gen4Mining = _wall()
	wall.dirt.fill(6)
	wall.strike(Vector2i(3, 3), false)
	assert_eq(_dirt(wall, Vector2i(3, 3)), 4)
	assert_eq(_dirt(wall, Vector2i(4, 3)), 5)
	assert_eq(_dirt(wall, Vector2i(4, 4)), 6)
	assert_eq(wall.strength, Gen4Mining.FIRM - Gen4Mining.PICK_COST)
	wall.strike(Vector2i(8, 6), true)
	assert_eq(_dirt(wall, Vector2i(8, 6)), 4)
	assert_eq(_dirt(wall, Vector2i(8, 7)), 4)
	assert_eq(_dirt(wall, Vector2i(9, 7)), 5)
	assert_eq(wall.strength, Gen4Mining.FIRM - Gen4Mining.PICK_COST - Gen4Mining.HAMMER_COST)


func _dirt(wall: Gen4Mining, at: Vector2i) -> int:
	return wall.dirt[at.y * Gen4Mining.SIZE.x + at.x]


func test_a_blow_in_the_corner_stays_on_the_wall() -> void:
	var wall: Gen4Mining = _wall()
	wall.strike(Vector2i.ZERO, true)
	assert_eq(_dirt(wall, Vector2i.ZERO), 0)
	assert_eq(_dirt(wall, Vector2i(Gen4Mining.SIZE.x - 1, 0)), Gen4Mining.DIRT)


func test_a_rock_laid_bare_takes_the_whole_blow() -> void:
	var wall: Gen4Mining = _holding(_row(Gen4Mining.FIRST_ROCK, Vector2i(2, 2), [0, 0, 0, 0]))
	assert_eq(wall.strike(Vector2i(5, 5), true), Gen4Mining.Struck.ROCK)
	assert_eq(_dirt(wall, Vector2i(6, 5)), Gen4Mining.DIRT)


func test_a_thing_is_dug_up_once_nothing_covers_it() -> void:
	var wall: Gen4Mining = _holding(_row(20, Vector2i(2, 1), [1, 0, 0, 0]))
	assert_eq(wall.strike(Vector2i(5, 5), false), Gen4Mining.Struck.FOUND)
	assert_eq(wall.newly_dug(), [] as Array[int])
	assert_false(wall.cleared())
	wall.strike(Vector2i(6, 5), false)
	assert_eq(wall.newly_dug(), [0] as Array[int])
	assert_eq(wall.newly_dug(), [] as Array[int], "told once")
	assert_true(wall.cleared())


func test_spheres_are_larger_out_of_a_wall_that_holds() -> void:
	for number: int in 20:
		var wall: Gen4Mining = _wall(number)
		wall.strength = 0
		assert_eq(wall.size_of(1), 1)
		assert_between(wall.size_of(3), 1, 4)
		assert_between(wall.size_of(8), 11, 14)
		wall.strength = Gen4Mining.FIRM
		assert_between(wall.size_of(3), 11, 14)
		assert_eq(wall.size_of(20), 0, "no sphere")


func test_what_is_dug_up_goes_where_it_belongs() -> void:
	var own: Gen4Underground = _own()
	assert_true(own.take_dug(8, 12))
	assert_true(own.take_dug(20, 0))
	assert_true(own.take_dug(Gen4Underground.FIRST_PLATE + 2, 0))
	assert_eq(own.list("spheres"), [[3, 12]], "a large one is of the small one's type")
	assert_eq(own.list("treasures"), [20, Gen4Underground.FIRST_PLATE + 2])
	assert_true(own.dug_before(Gen4Underground.FIRST_PLATE + 2))
	assert_false(own.dug_before(Gen4Underground.FIRST_PLATE + 1))
	for index: int in Gen4Underground.SLOTS:
		own.take_dug(1, 1)
	assert_eq(own.list("spheres").size(), Gen4Underground.SLOTS)
	assert_false(own.take_dug(1, 1))


func test_a_day_grows_buried_spheres_and_fills_the_walls() -> void:
	var own: Gen4Underground = _own()
	own.kept["seed"] = SEED
	own.kept["spawn"] = false
	own.list("buried").append_array([[1, 100, 100, 5, 0], [5, 101, 100, 5, 0], [5, 102, 100, 5, 97]])
	own.pass_days(0)
	assert_false(own.lays_anew())
	own.pass_days(1)
	assert_true(own.lays_anew())
	assert_between(own.list("buried")[0][4], 1, 2)
	assert_between(own.list("buried")[1][4], 5, 9)
	assert_eq(own.list("buried")[2][4], Gen4Underground.MOST_SIZE)
	assert_ne(own.random_seed(), SEED)


func test_things_are_laid_in_walls_beside_the_floor() -> void:
	var own: Gen4Underground = _own()
	own.kept["seed"] = SEED
	var walled: Callable = func(x: int, z: int) -> bool: return x % 4 != 0 and z % 4 != 0
	var spots := Gen4UndergroundSpots.new(own, walled)
	spots.lay(Vector2i(512, 512))
	assert_between(spots.spots.size(), Gen4UndergroundSpots.HEAPS * Gen4UndergroundSpots.FEWEST, Gen4UndergroundSpots.MOST_IN_WALLS)
	for at: Vector2i in spots.spots:
		assert_true(walled.call(at.x, at.y) and Gen4Underground.in_tunnels(at.x, at.y))
	for trap: Array in own.list("spawned"):
		assert_false(walled.call(int(trap[1]), int(trap[2])))
	var before: Array = own.list("spots").duplicate()
	Gen4UndergroundSpots.new(own, walled).lay(Vector2i(512, 512))
	assert_eq(own.list("spots"), before, "not again on the same day")


func test_a_map_without_walls_stays_empty() -> void:
	var own: Gen4Underground = _own()
	Gen4UndergroundSpots.new(own, func(_x: int, _z: int) -> bool: return false).lay(Vector2i(512, 512))
	assert_eq(own.list("spots"), [])


func test_touch_finds_what_is_near_the_nearest_first() -> void:
	var there: Array[Vector2i] = [Vector2i(50, 50), Vector2i(53, 50), Vector2i(50, 56), Vector2i(57, 50), Vector2i(54, 54)]
	var found: Array[Vector2i] = Gen4UndergroundSpots.around(Vector2i(50, 50), func(at: Vector2i) -> bool: return at in there)
	assert_eq(found, [Vector2i(50, 50), Vector2i(53, 50), Vector2i(50, 56)] as Array[Vector2i])
	assert_eq(Gen4UndergroundSpots.around(Vector2i(50, 50), func(_at: Vector2i) -> bool: return true).size(), Gen4UndergroundSpots.MOST_FOUND)
