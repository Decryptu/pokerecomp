extends Gen4FieldTest

const HERE := Vector2i(5, 5)
const WATER: int = 0x10
const POOL := Vector2i(8, 8)
const WILD: int = 7


class Wilds extends RefCounted: # Shows one Pokémon, and keeps what became of it.
	var row: Dictionary = {}
	var results: Array = []

	func set_context(_told: Dictionary) -> void:
		pass

	func advance_frame() -> void:
		pass

	func encounters() -> Array:
		return [] if row.is_empty() else [row]

	func battle_finished(id: StringName, _result: Variant) -> void:
		results.append(id)


func _stand(marks: Dictionary = {}, id: StringName = &"platinum") -> Gen4Field:
	var from: Cartridge = cartridge(id, [[["end"]]], [], [], marks)
	var flags: PackedByteArray = from.members[&"table/tile_flags"][0]
	flags[WATER] = Gen4FieldTiles.FLAG_SURFABLE | Gen4FieldTiles.FLAG_WILD
	from.members[&"table/tile_flags"] = [flags]
	var songs := PackedByteArray()
	songs.resize(1024)
	from.members[&"table/battle_songs"] = [songs]
	return field(from, HERE)


func test_a_wild_may_stand_wherever_the_player_can_come_to() -> void:
	var marks: Dictionary = {POOL: WATER, Vector2i(2, 2): GRASS, Vector2i(3, 2): GRASS, Vector2i(20, 20): GRASS}
	var world := Gen4WorldAPI.new(_stand(marks))
	assert_eq([world.player_cell, world.map_id(), world.movement_mode], [HERE, Vector2i(0, ROOM), PokeWorldAPI.MOVEMENT_WALK])
	while world.survey():
		pass
	var grass: Array = Array(world.reach.wild[&"grass"])
	grass.sort()
	assert_eq(grass, [Vector2(2, 2), Vector2(3, 2)], "Not on the far side of the wall.")
	assert_true(world.reach.wild[&"surf"].is_empty(), "Nobody here can swim.")
	assert_false(world.reach.heights.has(POOL))
	assert_eq(world.height_of(Vector2i(2, 2)), world.field.player.body.position.y)


func test_only_maps_laid_on_the_same_matrix_share_their_squares() -> void:
	var world := Gen4WorldAPI.new(_stand())
	assert_eq(world.map_shift(Vector2i(0, ROOM)), Vector2i.ZERO)
	assert_eq(world.map_shift(Vector2i(0, YARD)), PokeWorldAPI.NO_SHIFT)


func test_a_step_is_told_as_far_as_it_has_gone() -> void:
	var on: Gen4Field = _stand()
	var world := Gen4WorldAPI.new(on)
	assert_true(world.player_step_span().is_empty())
	walk(on, PokeButton.DOWN, 3)
	var span: Dictionary = world.player_step_span()
	assert_eq([span["from"], span["to"], span["kind"]], [HERE, HERE + Vector2i.DOWN, PokeWorldAPI.STEP_KIND_WALK])
	assert_between(float(span["progress"]), 0.01, 0.99)


func test_a_mods_solid_sprite_stops_the_player() -> void:
	var on: Gen4Field = _stand()
	var world := Gen4WorldAPI.new(on)
	var beside: Vector2i = HERE + Vector2i.RIGHT
	assert_true(world.can_walk_to(beside, Vector2i.RIGHT))
	var solid: Array[Vector2i] = [beside]
	world.set_actor_cells(solid)
	assert_false(world.can_walk_to(beside, Vector2i.RIGHT))
	walk(on, PokeButton.RIGHT, 30)
	assert_eq(on.player.body.tile.x, HERE.x)


func test_who_is_in_sight_takes_the_place_of_the_grass() -> void:
	var on: Gen4Field = _stand({HERE + Vector2i.DOWN: GRASS})
	on.state.party.append({"species": 1, "level": 5, "hp": 10, "egg": false, "moves": []})
	var there: Dictionary = {}
	var asked: Array = []
	on.encounters.in_sight = func(at: Vector2i) -> Dictionary:
		asked.append(at)
		return there
	walk(on, PokeButton.DOWN, 9)
	assert_eq(asked, [HERE + Vector2i.DOWN])
	assert_true(on.idle(), "Nobody is met unseen.")
	there.assign({"mon": {"species": WILD}, "visible_encounter": &"mod:1"})
	var rows: Array[Dictionary] = walk(on, PokeButton.DOWN, 9)
	var fights: Array = rows.filter(func(row: Dictionary) -> bool: return row.kind == "battle")
	assert_eq(fights.map(func(row: Dictionary) -> StringName: return row.setup["visible_encounter"]), [&"mod:1"])
