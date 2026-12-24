extends GutTest

const GRASS: int = 2 # `MB_TALL_GRASS`.
const SIDE: int = Gen3FieldFixture.SIDE
const NONE: Array[int] = []
const HERE := Vector2i(3, 3) # Where [method Gen3FieldFixture.stand] puts the player.


class Wilds extends RefCounted: # Shows one Pokémon, and keeps what it is told.
	var row: Dictionary = {}
	var context: Dictionary = {}


	func set_context(told: Dictionary) -> void:
		context = told


	func advance_frame() -> void:
		pass


	func encounters() -> Array:
		return [] if row.is_empty() else [row]


	func battle_finished(_id: StringName, _result: Variant) -> void:
		pass


func after_each() -> void:
	Gen2ModHost.reset()


func _cartridge(game: StringName = RomRegistry.EMERALD) -> Gen3FieldFixture: # Grass on the two bottom rows, the last of them behind a wall, and a pit's mouth in it.
	var data: Gen3FieldFixture = Gen3FieldFixture.cartridge_with_maps(game)
	var blocks: Dictionary = {}
	for x: int in SIDE:
		blocks[Vector2i(x, 5)] = 0x3001
		blocks[Vector2i(x, 6)] = 0x3400
		blocks[Vector2i(x, 7)] = 0x3001
	data.shape(blocks, [0, GRASS])
	data._world_scripts["encounter_behaviors"] = [GRASS]
	data._sections["encounters"] = true
	data._world_encounters = {"land": {"0:0": [{"rate": 20, "slots": [{"species": 5, "min_level": 3, "max_level": 4, "chance": 100}]}]}}
	data._world_headers["0:0"]["events"]["warps"] = [{"x": 1, "y": 5, "elevation": 0, "group": 0, "number": 1, "warp_id": 0}]
	return data


func _stand(data: Gen3FieldFixture) -> Gen3FieldScreen:
	return Gen3FieldScreen.open(data, 0, 0, HERE, 1, 0, Gen3PlayerAvatar.Flag.ON_FOOT, -1, Gen3MenuFixture.events_for(data, [Gen3MenuFixture.mon("LEAD")]))


func test_a_wild_may_stand_on_any_grass_the_player_can_walk_to() -> void:
	var field: Gen3FieldScreen = _stand(_cartridge())
	var world := Gen3WorldAPI.new(field)
	assert_eq([world.player_cell, world.map_id(), world.map_size_cells()], [HERE, Vector2i.ZERO, Vector2i(SIDE, SIDE)])
	var cells: Array = Array(world.visible_encounter_cells()[&"land"])
	assert_eq(cells, [0, 2, 3, 4, 5, 6, 7].map(func(x: int) -> Vector2: return Vector2(x, 5)), "Neither on a warp nor behind the wall.")


func test_a_connected_map_starts_where_its_side_meets_this_ones() -> void:
	var data: Gen3FieldFixture = _cartridge()
	var beside: Dictionary = {"group": 0, "number": 1, "offset": 2}
	var ways: Dictionary = {Gen3MapGrid.Connection.SOUTH: Vector2i(2, SIDE), Gen3MapGrid.Connection.NORTH: Vector2i(2, -SIDE), Gen3MapGrid.Connection.WEST: Vector2i(-SIDE, 2), Gen3MapGrid.Connection.EAST: Vector2i(SIDE, 2)}
	for way: int in ways:
		data._world_headers["0:0"]["connections"] = [beside.merged({"direction": way})]
		var field: Gen3FieldScreen = _stand(data)
		assert_eq(Gen3WorldAPI.new(field).map_shift(Vector2i(0, 1)), ways[way])


func test_a_mods_solid_sprite_stops_the_player_and_lets_the_wild_by() -> void:
	var field: Gen3FieldScreen = _stand(_cartridge())
	var world := Gen3WorldAPI.new(field)
	var below: Vector2i = HERE + Vector2i.DOWN
	assert_true(world.can_walk_to(below, Vector2i.DOWN))
	var solid: Array[Vector2i] = [below]
	world.set_actor_cells(solid)
	assert_false(world.can_walk_to(below, Vector2i.DOWN))
	for frame: int in 24:
		field.frame([PokeButton.DOWN], NONE)
	assert_eq(field.host.avatar.object().current - Gen3WorldAPI.OFFSET, HERE)


func test_what_only_moves_someone_is_nothing_to_draw() -> void:
	var field: Gen3FieldScreen = _stand(_cartridge())
	var drawn: int = Gen3WorldDrawList.new(field).rows().size()
	field.host.objects.start_underwater_bob(field.host.avatar.object_id)
	assert_eq(Gen3WorldDrawList.new(field).rows().size(), drawn)


func test_stepping_onto_a_visible_wild_meets_that_one() -> void:
	var wilds := Wilds.new()
	assert_true(Gen2ModHost.instance().register_visible_encounters(&"wilds", wilds)["ok"])
	var field: Gen3FieldScreen = _stand(_cartridge())
	field.host.objects.events.trainer_id = 0x12345678
	var mods := Gen3WorldMods.new(field)
	mods.frame()
	assert_eq([wilds.context["trainer_id"], wilds.context["map"]], [0x12345678, Vector2i.ZERO])
	var at := Vector2i(3, 5)
	wilds.row = {"id": &"one", "cell": at, "species": 5, "level": 4, "personality": 0x12345678, "ivs": [1, 2, 3, 4, 5, 6]}
	mods.frame()
	assert_eq([mods.encounters.entries().size(), mods.encounters.entries()[0]["shiny"]], [1, true])
	assert_eq(field.host.wilds_in_sight.call(at + Gen3WorldAPI.OFFSET), {"species": 5, "level": 4, "personality": 0x12345678, "ivs": [1, 2, 3, 4, 5, 6], "visible_encounter": &"one", "area": "land"})
	assert_eq(field.host.wilds_in_sight.call(HERE + Gen3WorldAPI.OFFSET), {})
	var drawn: Array = Gen3WorldDrawList.new(field).rows().filter(func(row: Dictionary) -> bool: return row["ground"] == Vector2(at * 16) + Vector2(8, 8))
	assert_eq(drawn.map(func(row: Dictionary) -> StringName: return row["role"]), [Gen3WorldDrawList.BODY, Gen3WorldDrawList.GRASS])
	wilds.row["level"] = 9
	wilds.row["id"] = &"other"
	mods.frame()
	assert_eq(mods.encounters.entries(), [], "No table of this map's has that one.")
