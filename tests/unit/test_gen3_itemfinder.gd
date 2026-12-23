extends GutTest

const NONE: Array[int] = []
const A: Array[int] = [PokeButton.A]
const SPOT := Vector2i(3, 3) # Where the player stands.
const PLAIN: int = 5 # Hidden items' ids: an ordinary one,
const BURIED: int = 9 # and one only the player over it finds.
const HERE := Vector2i(0, 1)

var field: Gen3FieldScreen
var events: Gen3EventData


func _stand(items: Array, game: StringName = RomRegistry.FIRERED) -> void: # Each `[cell, id, underfoot]`.
	var data: Gen3FieldFixture = Gen3FieldFixture.cartridge_with_maps(game).with_text()
	data.sections[&"field"] = Gen3Assets.from_runs({"finder_arrows": _pictures(), "renewable_items": _table()})
	data._world_headers["0:0"]["events"]["backgrounds"] = items.map(func(row: Array) -> Dictionary:
		return {"kind": 7, "x": row[0].x, "y": row[0].y, "elevation": 0, "item": 13, "hidden_item_id": row[1], "underfoot": row[2]})
	field = Gen3FieldScreen.open(data, 0, 0, SPOT, 1, 0, Gen3PlayerAvatar.Flag.ON_FOOT)
	events = field.host.objects.events


func _pictures() -> PackedByteArray: # Each filled with its own number.
	var out := PackedByteArray()
	for picture: int in 5:
		for byte: int in Gen3Itemfinder.FRAME_BYTES:
			out.append(picture + 1)
	return out


func _table() -> PackedByteArray: # Map 0:1's: 1 is rare, 2 uncommon and 3 common; map 0:4's only 4, common.
	var out := PackedByteArray()
	for row: Array in [[HERE, [1, 2, 3]], [Vector2i(0, 4), [0xFF, 0xFF, 4]]]:
		out.append_array([row[0].x, row[0].y, 0, 0])
		for id: int in row[1]:
			out.append_array([id, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF])
	return out


func _search(frames: int) -> Dictionary: # The frames it rings on, and each arrow's first and last picture entry.
	Gen3Itemfinder.new(Gen3FieldActions.new(field)).start()
	var out: Dictionary = {"rings": [], "arrows": []}
	var known: Array = []
	for frame: int in frames:
		for request: Dictionary in field.frame(NONE, NONE):
			if request.get("name", "") == "itemfinder":
				out["rings"].append(frame)
		for pic: Dictionary in field.host.objects.sprites.pics:
			if not known.any(func(other: Dictionary) -> bool: return is_same(other, pic)):
				known.append(pic)
				out["arrows"].append([pic["tiles"][0] - 1, pic["position"] - Gen3Itemfinder.START])
	out["last"] = known.map(func(pic: Dictionary) -> Vector2i: return pic["position"])
	return out


func test_an_item_close_by_rings_four_times_and_a_far_one_twice() -> void:
	_stand([[SPOT + Vector2i(-3, 1), PLAIN, false]])
	assert_eq(_search(130)["rings"], [0, 25, 50, 75])
	_stand([[SPOT + Vector2i(4, 1), PLAIN, false]])
	assert_eq(_search(130)["rings"], [0, 25])


func test_the_arrows_fly_to_the_item_and_grow() -> void:
	for row: Array in [[Vector2i(-2, 1), Vector2i(-1, 0), Vector2i(104, 76)], [Vector2i(2, 1), Vector2i.ZERO, Vector2i(133, 76)],
			[Vector2i(1, -2), Vector2i(0, -1), Vector2i(120, 60)], [Vector2i(1, 1), Vector2i.ZERO, Vector2i(120, 89)]]:
		_stand([[SPOT + row[0], PLAIN, false]])
		var seen: Dictionary = _search(130)
		assert_eq(seen["arrows"].map(func(arrow: Array) -> int: return arrow[0]), [0, 1, 2, 3])
		assert_eq(seen["arrows"][0][1], row[1])
		assert_eq(seen["last"][0], row[2])
		assert_eq(field.host.objects.sprites.pics.size(), 0)


func test_over_a_buried_item_stars_rise_and_it_is_dug_up() -> void:
	_stand([[SPOT, BURIED, true]])
	(field.data as Gen3FieldFixture)._world_scripts["native"]["dig_up_item"] = 500
	(field.data as Gen3FieldFixture)._world_scripts["instructions"]["500"] = {"bytes": [2], "next_offset": 501, "command": "end", "operands": []}
	var seen: Dictionary = _search(80)
	assert_eq(seen["rings"], [0, 25, 50])
	assert_eq(seen["arrows"].map(func(star: Array) -> int: return star[0]), [Gen3Itemfinder.STAR, Gen3Itemfinder.STAR, Gen3Itemfinder.STAR])
	assert_eq(seen["last"][0], Vector2i(120, 60))
	for frame: int in 200:
		field.frame(NONE, A if frame % 2 else NONE)
	assert_eq([events.var_get(0x8004), events.var_get(0x8005), events.var_get(0x8006)], [Gen3RenewableItems.FIRST_FLAG + BURIED, 13, 1])


func test_a_buried_item_beside_the_player_and_a_taken_one_stay_silent() -> void:
	_stand([[SPOT + Vector2i.RIGHT, BURIED, true], [SPOT + Vector2i.LEFT, PLAIN, false]])
	events.flag_set(Gen3RenewableItems.FIRST_FLAG + PLAIN)
	assert_eq(_search(40)["rings"], [])


func test_hoenn_rings_slower_and_sends_no_arrows() -> void:
	_stand([[SPOT + Vector2i(5, 0), PLAIN, false]], RomRegistry.EMERALD)
	var seen: Dictionary = _search(140)
	assert_eq([seen["rings"], seen["arrows"]], [[0, 32, 64, 96], []])


func _hidden() -> Array: # Whether each of the table's items is gone.
	return range(1, 5).map(func(id: int) -> bool: return events.flag_get(Gen3RenewableItems.FIRST_FLAG + id))


func test_items_grow_back_on_entering_one_of_their_maps_after_long_enough() -> void:
	_stand([])
	Gen3RenewableItems.take_all(field.data, events)
	assert_eq(_hidden(), [true, true, true, true])
	for walked: int in Gen3RenewableItems.STEPS - 1:
		Gen3RenewableItems.step(events)
	Gen3RenewableItems.enter(field.data, events, HERE)
	assert_eq(_hidden(), [true, true, true, true], "A step too few.")
	for walked: int in 5:
		Gen3RenewableItems.step(events)
	Gen3RenewableItems.enter(field.data, events, Vector2i(0, 0))
	assert_eq(events.var_get(Gen3RenewableItems.VAR_STEPS), Gen3RenewableItems.STEPS, "Not one of their maps.")
	var grown: Dictionary = {}
	for visit: int in 400:
		events.var_set(Gen3RenewableItems.VAR_STEPS, Gen3RenewableItems.STEPS)
		Gen3RenewableItems.enter(field.data, events, HERE)
		assert_eq(_hidden().slice(0, 3).count(false), 1, "One of the three is there.")
		grown[_hidden().find(false)] = int(grown.get(_hidden().find(false), 0)) + 1
	assert_eq(events.var_get(Gen3RenewableItems.VAR_STEPS), 0)
	assert_true(grown[0] < grown[1] and grown[1] < grown[2], "%s" % grown)
