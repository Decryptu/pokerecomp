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


func test_the_weights_go_by_the_version_or_the_trainer_id_and_the_national_pokedex() -> void:
	assert_eq([2, 3].map(func(id: int) -> int: return Gen4Mining.odds(RomRegistry.PLATINUM, id, false)), [1, 0])
	assert_eq([2, 3].map(func(id: int) -> int: return Gen4Mining.odds(RomRegistry.DIAMOND, id, true)), [2, 2])
	assert_eq([2, 3].map(func(id: int) -> int: return Gen4Mining.odds(RomRegistry.PEARL, id, true)), [3, 3])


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


func _spots(own: Gen4Underground) -> Gen4UndergroundSpots:
	return Gen4UndergroundSpots.new(own, func(_x: int, _z: int) -> bool: return false)


func test_a_sphere_grows_with_another_of_its_type_and_no_other() -> void:
	var own: Gen4Underground = _own()
	var spots: Gen4UndergroundSpots = _spots(own)
	var at := Vector2i(40, 41)
	assert_true(spots.bury(2, 10, at))
	assert_eq(spots.sphere_at(at), [2, 40, 41, 10, 0])
	assert_false(spots.bury(3, 5, at))
	assert_true(spots.bury(2, 30, at))
	assert_gt(int(spots.sphere_at(at)[3]), 30)
	assert_lt(int(spots.sphere_at(at)[3]), 40)
	assert_true(spots.bury(2, Gen4Underground.MOST_SIZE, at))
	assert_eq(int(spots.sphere_at(at)[3]), Gen4Underground.MOST_SIZE)
	assert_eq(own.list("buried").size(), 1)


func test_a_trap_too_many_does_away_with_the_oldest() -> void:
	var own: Gen4Underground = _own()
	var spots: Gen4UndergroundSpots = _spots(own)
	own.list("spawned").append([5, 9, 9])
	for index: int in Gen4Underground.MOST_LAID + 1:
		spots.lay_trap(1 + index % 4, Vector2i(50 + index, 60))
	assert_eq(own.list("laid").size(), Gen4Underground.MOST_LAID)
	assert_eq(spots.trap_at(Vector2i(50, 60)), 0)
	assert_true(spots.laid_by_player(Vector2i(51, 60)))
	assert_false(spots.laid_by_player(Vector2i(9, 9)))
	assert_eq(spots.take_trap(Vector2i(9, 9)), 5)
	assert_eq(spots.take_trap(Vector2i(9, 9)), 0, "taken once")
	assert_eq(spots.take_trap(Vector2i(51, 60)), 2)


func test_a_thing_is_moved_under_the_one_it_is_set_on() -> void:
	var down: Array = [1, 2, 3, 4]
	Gen4Underground.move(down, 0, 2)
	assert_eq(down, [2, 3, 1, 4])
	var up: Array = [1, 2, 3, 4]
	Gen4Underground.move(up, 3, 0)
	assert_eq(up, [1, 4, 2, 3])


func _priced(kind: Gen4UndergroundTrade.Kind, things: int, unwanted: int) -> PackedByteArray: ## Every thing for its own type of sphere, sizes 10 to 19; [param unwanted] for none.
	var row: Array = Gen4UndergroundTrade.PRICES[kind]
	var out := PackedByteArray()
	out.resize(things * int(row[1]))
	for thing: int in things:
		var at: int = thing * int(row[1]) + int(row[2])
		out[at] = 0 if thing in [0, unwanted] else Gen4UndergroundTrade.ANY if thing == Gen4UndergroundTrade.DRILL else thing % Gen4Underground.SPHERES + 1
		out[at + 1] = 10
		out[at + 2] = 20
	return out


func test_a_merchant_shows_five_things_that_last_the_day() -> void:
	var own: Gen4Underground = _own()
	own.kept["seed"] = SEED
	for number: int in 10:
		var prices: PackedByteArray = _priced(Gen4UndergroundTrade.Kind.TRAPS, 36, 7)
		var first := Gen4UndergroundTrade.new(own, number, Gen4UndergroundTrade.Kind.TRAPS, prices, false)
		var again := Gen4UndergroundTrade.new(own, number, Gen4UndergroundTrade.Kind.TRAPS, prices, false)
		assert_eq(first.stock, again.stock)
		assert_eq(first.stock.size(), Gen4UndergroundTrade.ON_SHOW)
		assert_eq(first.stock[0].x, Gen4UndergroundTrade.DRILL)
		var things: Dictionary = {}
		for ware: Vector3i in first.stock:
			things[ware.x] = true
			assert_ne(ware.x, 7)
			assert_between(ware.y, 1, Gen4Underground.SPHERES)
			assert_between(ware.z, 10, 19)
		assert_eq(things.size(), Gen4UndergroundTrade.ON_SHOW, "no two the same")


func test_some_goods_wait_for_the_national_pokedex() -> void:
	var own: Gen4Underground = _own()
	own.kept["seed"] = SEED
	var prices: PackedByteArray = _priced(Gen4UndergroundTrade.Kind.GOODS, 40, 0)
	for thing: int in range(1, 20):
		prices[thing * 28 + Gen4UndergroundTrade.NATIONAL] = 1
	for number: int in 10:
		var before := Gen4UndergroundTrade.new(own, number, Gen4UndergroundTrade.Kind.GOODS, prices, false)
		assert_true(before.stock.all(func(ware: Vector3i) -> bool: return ware.x >= 20))


func test_a_trade_asks_for_the_right_sphere_and_gives_half_back() -> void:
	var own: Gen4Underground = _own()
	own.kept["seed"] = SEED
	var trade := Gen4UndergroundTrade.new(own, 0, Gen4UndergroundTrade.Kind.TRAPS, _priced(Gen4UndergroundTrade.Kind.TRAPS, 36, 7), false)
	var ware: Vector3i = trade.stock[1]
	own.list("spheres").append_array([[ware.y % Gen4Underground.SPHERES + 1, 99], [ware.y, ware.z - 1], [ware.y, ware.z]])
	assert_eq(trade.buy(1, 0), Gen4UndergroundTrade.Done.WRONG_SPHERE)
	assert_eq(trade.buy(1, 1), Gen4UndergroundTrade.Done.TOO_SMALL)
	assert_eq(trade.buy(1, 2), Gen4UndergroundTrade.Done.WELL)
	assert_eq(own.list("traps"), [ware.x])
	assert_eq(own.list("spheres").size(), 2)
	assert_between(trade.offer(ware.x).y, 5, 9)
	assert_eq(trade.offer(ware.x), trade.offer(ware.x))
	assert_eq(trade.offer(7), Vector2i.ZERO)
	assert_eq(trade.sell(0), Gen4UndergroundTrade.Done.WELL)
	assert_eq(own.list("traps"), [])
	assert_eq(int(own.list("spheres")[2][0]), ware.y)


func test_a_slide_slows_down_before_its_end() -> void:
	assert_eq([1, 4, 5, 9, 10, 40].map(Gen4UndergroundTraps.pace), [8, 8, 4, 4, 2, 2])


func test_smoke_is_wiped_thinner_and_then_away() -> void:
	var entries := PackedInt32Array()
	entries.resize(32 * 24)
	entries.fill(1)
	assert_true(Gen4UndergroundSmoke.wipe(entries, Vector2i(10, 10)))
	assert_eq(entries[10 * 32 + 14], 1)
	assert_ne(entries[10 * 32 + 10], 1)
	for time: int in 20:
		Gen4UndergroundSmoke.wipe(entries, Vector2i(10, 10))
	assert_eq(entries[10 * 32 + 10], 0)
	assert_false(Gen4UndergroundSmoke.wipe(entries, Vector2i(10, 10)))
	assert_true(Gen4UndergroundSmoke.wipe(entries, Vector2i.ZERO), "at the edge")


func test_a_stroke_of_the_pen_leaves_no_gaps() -> void:
	for to: Vector2i in [Vector2i(20, 4), Vector2i(-7, 12), Vector2i(3, -9), Vector2i(-5, -5)]:
		var line: Array[Vector2i] = Gen4UndergroundSmoke.stroke(Vector2i.ZERO, to)
		assert_eq(line.size(), maxi(absi(to.x), absi(to.y)))
		line.append(to)
		for index: int in line.size() - 1:
			var gap: Vector2i = (line[index + 1] - line[index]).abs()
			assert_eq(maxi(gap.x, gap.y), 1)


func test_bubbles_come_in_sizes_and_bounce_off_the_sides() -> void:
	var sizes: Array[Gen4UndergroundBubbles.Size] = Gen4UndergroundBubbles.sizes(6, 1, 4)
	assert_eq(sizes.count(Gen4UndergroundBubbles.Size.LARGE), 1)
	assert_eq(sizes.count(Gen4UndergroundBubbles.Size.MEDIUM), 3)
	assert_eq(sizes[-1], Gen4UndergroundBubbles.Size.LARGE)
	assert_eq(Gen4UndergroundBubbles.bounced(Vector2(100, 90), 1234, 32), 1234)
	var up: int = Gen4UndergroundBubbles.TURN / 4
	assert_almost_eq(Gen4UndergroundBubbles.bounced(Vector2(100, 10), up, 32), up * 3, 1)
	assert_almost_eq(Gen4UndergroundBubbles.bounced(Vector2(250, 90), 0, 32), up * 2, 1)


func test_a_breath_drives_leaves_away_from_the_middle() -> void:
	var middle: Vector2i = Gen4UndergroundLeaves.MIDDLE
	for at: Vector2i in [middle + Vector2i(20, 15), middle + Vector2i(-30, 5), middle + Vector2i(0, -12), middle + Vector2i(8, 0)]:
		assert_gt((Gen4UndergroundLeaves.blown(at, 6) - middle).length(), (at - middle).length())


func test_every_third_blow_harms_a_boulder() -> void:
	assert_eq(range(6).map(Gen4UndergroundBoulder.hit), [false, false, true, false, false, true])


func _goods() -> PackedByteArray: ## A flat good (7), one of two by one (8), a table with a gap at its lower right (9) and a trap (56).
	var out := PackedByteArray()
	out.resize(Gen4SecretBase.GOOD * 57)
	for row: Array in [[1, 2, 1, []], [Gen4SecretBase.BOULDER, 2, 2, []], [7, 1, 1, []], [8, 2, 1, [0, 1]], [9, 2, 2, [0, 1, 3]], [56, 1, 1, []]]:
		var at: int = int(row[0]) * Gen4SecretBase.GOOD
		out[at] = row[1]
		out[at + 1] = row[2]
		for square: int in row[3]:
			out[at + Gen4SecretBase.SHAPE + square] = 1
	return out


func _base(goods: Array = [], flags: int = 0) -> Gen4SecretBase:
	var own: Gen4Underground = _own()
	own.kept["goods"] = goods
	own.kept["record"] = {"flags_captured": flags}
	return Gen4SecretBase.new(own, _goods())


func test_a_new_base_has_sixteen_boulders_apart_and_a_free_way_to_the_pc() -> void:
	for number: int in 30:
		var base: Gen4SecretBase = _base()
		base.dig(Gen4SdkRandom.new(number))
		assert_eq(base.boulders(), Gen4SecretBase.MOST_BOULDERS)
		assert_eq(base.on_display(), 0)
		var seen: Array[Rect2i] = []
		for place: int in range(1 + Gen4SecretBase.MOST_GOODS, Gen4SecretBase.PIECES):
			var there: Rect2i = base.area(place)
			assert_true(Gen4SecretBase.ROOM.encloses(there))
			assert_false(there.intersects(base.area(0)) or seen.any(there.intersects))
			seen.append(there)
		for z: int in range(Gen4SecretBase.PC.y + 1, Gen4SecretBase.EXIT.y):
			assert_eq(base.good_at(Vector2i(Gen4SecretBase.PC.x, z)), 0)


func test_boulders_lie_as_the_console_drew_them_from_its_clock() -> void: ## Seen in the original, whose seed is its date and time.
	var base: Gen4SecretBase = _base()
	base.dig(Gen4SdkRandom.new(((((26 * 16 + 12) * 32 + 26) * 32 + 9) * 64 + 27) * 64 + 42))
	assert_eq(base.kept["boulders"].slice(0, 6), [[20, 20], [18, 22], [18, 14], [20, 14], [20, 22], [16, 22]])
	assert_eq(base.kept["boulders"].slice(12), [[10, 16], [18, 16], [16, 18], [20, 12]])


func test_a_good_is_in_the_way_where_it_has_a_body() -> void:
	var base: Gen4SecretBase = _base([9, 7])
	base.put(0, Vector2i(12, 16))
	base.put(1, Vector2i(11, 16))
	for square: Vector2i in [Vector2i(12, 16), Vector2i(13, 16), Vector2i(12, 17)]:
		assert_eq(base.good_at(square), 9)
		assert_eq(base.good_at(square + Vector2i(Gen4SecretBase.WIDTH, 0)), 9, "the open base is the same room")
	assert_eq(base.good_at(Vector2i(13, 17)), 0, "a gap in it")
	assert_eq(base.good_at(Vector2i(11, 16)), 0, "to be walked on")
	assert_eq(base.good_at(Gen4SecretBase.PC + Vector2i.RIGHT), 1)


func test_goods_do_not_overlap_nor_stand_in_the_way() -> void:
	var base: Gen4SecretBase = _base([9])
	var place: int = base.put(0, Vector2i(12, 16))
	var size: Vector2i = base.size_of(8)
	assert_true(base.fits(Rect2i(Vector2i(10, 16), size)))
	assert_false(base.fits(Rect2i(Vector2i(11, 16), size)))
	assert_false(base.fits(Rect2i(Vector2i(13, 17), Vector2i.ONE)), "its gap is taken as well")
	assert_true(base.fits(Rect2i(Vector2i(13, 17), Vector2i(2, 2)), place), "it may move over itself")
	assert_false(base.fits(Rect2i(Vector2i(16, 13), Vector2i.ONE)), "before the PC")
	assert_false(base.fits(Rect2i(Vector2i(14, 23), size)), "inside the exit")
	assert_true(base.fits(Rect2i(Vector2i(16, 23), size)))
	base.move(place, Vector2i(18, 20))
	assert_eq(base.place_at(Vector2i(19, 21)), place)
	assert_eq(base.place_at(Vector2i(12, 16)), Gen4SecretBase.NOWHERE)


func test_flags_make_room_for_more_goods_and_fewer_boulders() -> void:
	var seen: Array = [0, 1, 3, 10, 50].map(func(flags: int) -> Array:
		var base: Gen4SecretBase = _base([], flags)
		return [base.limit(), base.staying(), base.piece(0)[0]])
	assert_eq(seen, [[10, 16, 1], [12, 15, 2], [15, 11, 3], [15, 6, 4], [15, 0, 5]])


func test_a_good_on_display_keeps_its_place_in_the_pc() -> void:
	var base: Gen4SecretBase = _base([7, 8, 9, 56, 7])
	base.put(1, Vector2i(10, 20))
	base.put(3, Vector2i(12, 20))
	assert_eq(range(5).map(base.shows), [false, true, false, true, false])
	base.moved(0, 2)
	assert_eq(range(5).map(base.shows), [true, false, false, true, false], "one from before both set down between them")
	base.took(1)
	assert_eq(range(5).map(base.shows), [true, false, true, false, false])
	base.moved(2, 0)
	assert_eq(range(5).map(base.shows), [true, true, false, false, false], "one on display takes its mark along")


func test_a_tool_works_on_the_square_of_its_corner() -> void:
	var base: Gen4SecretBase = _base([56, 7])
	var place: int = base.put(0, Vector2i(12, 18))
	base.put(1, Vector2i(13, 18))
	assert_eq(base.tool_at(Vector2i(12, 18)), Gen4SecretBase.TOOLS[56])
	assert_eq(base.tool_at(Vector2i(13, 18)), 0)
	base.remove(place)
	assert_eq(base.tool_at(Vector2i(12, 18)), 0)
	assert_eq(base.on_display(), 1)


func test_the_treasure_radar_tells_of_every_other_wall() -> void:
	var own: Gen4Underground = _own()
	own.kept["spots"] = range(10).map(func(index: int) -> Array: return [40 + index, 40])
	var scan := Gen4UndergroundScan.new(Gen4UndergroundScan.Kind.TREASURE, own, _spots(own))
	var seen: Dictionary[Vector2i, bool] = {}
	for frame: int in 200:
		scan.step()
		for at: Vector2i in scan.shown():
			seen[at] = true
	seen.erase(Gen4UndergroundSpots.NOWHERE)
	var columns: Array = seen.keys().map(func(at: Vector2i) -> int: return at.x - 40)
	columns.sort()
	assert_eq(columns, [0, 2, 4, 6, 8])
