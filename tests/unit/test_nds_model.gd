extends GutTest

## The Nintendo DS model files on small ones built here: render commands, display lists, the
## animations and what [NdsModelMesh] makes of them.

const Fixture := preload("res://tests/unit/nds_model_fixture.gd")
const DRAW: Array = [NdsModelPose.MATERIAL, 0, NdsModelPose.SHAPE, 0, NdsModelPose.RETURN]
const TRIANGLE: Array[Vector3] = [Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(0, 1, 0)]


func _list(kind: int, spots: Array[Vector3]) -> PackedByteArray:
	var out: PackedByteArray = Fixture.words([NdsModelList.BEGIN, kind])
	for spot: Vector3 in spots:
		out.append_array(Fixture.words([NdsModelList.WIDE]))
		out.append_array(Fixture.halves([Fixture.fixed(spot.x), Fixture.fixed(spot.y), Fixture.fixed(spot.z), 0]))
	return out + Fixture.words([NdsModelList.END])


func _model(commands: Array, lists: Array, nodes: Array = [], scale: float = 1.0) -> NdsModel:
	return NdsModel.parse(Fixture.file({"MDL0": Fixture.model(PackedByteArray(commands), lists, nodes, scale, "paper")}))


func _decoded(bytes: PackedByteArray, colour: int = 0x7FFF) -> NdsModelList:
	NdsModelList.prepare()
	var out := NdsModelList.new()
	out.decode(bytes, 0, bytes.size(), 0, colour)
	return out


func test_a_model_names_its_parts() -> void:
	var model: NdsModel = _model(DRAW, [_list(NdsModelList.TRIANGLES, TRIANGLE)], [Fixture.node(Vector3(1, 2, 3))])
	assert_eq(model.name, "thing")
	assert_eq(model.nodes[0]["shift"], Vector3(1, 2, 3))
	assert_eq(model.materials[0]["name"], "paint")
	assert_eq(model.materials[0]["texture"], "paper")
	assert_eq(model.materials[0]["size"], Vector2(8, 8))
	assert_eq(model.shapes.size(), 1)
	assert_null(NdsModel.parse(PackedByteArray([0, 1, 2])))


func test_the_ways_of_joining_vertices() -> void:
	var five: Array[Vector3] = [Vector3.ZERO, Vector3.RIGHT, Vector3.UP, Vector3.ONE, Vector3.BACK]
	assert_eq(_decoded(_list(NdsModelList.TRIANGLES, TRIANGLE)).corners, PackedInt32Array([0, 1, 2]))
	assert_eq(_decoded(_list(NdsModelList.QUADS, five.slice(0, 4))).corners, PackedInt32Array([0, 1, 2, 0, 2, 3]))
	assert_eq(_decoded(_list(NdsModelList.TRIANGLE_STRIP, five)).corners, PackedInt32Array([0, 1, 2, 2, 1, 3, 2, 3, 4]))
	assert_eq(_decoded(_list(3, five.slice(0, 4))).corners, PackedInt32Array([0, 1, 3, 0, 3, 2]))


func test_the_short_forms_of_a_vertex() -> void:
	var code: Array = [
		NdsModelList.WIDE | NdsModelList.FLAT_Z << 8 | NdsModelList.NARROW << 16 | NdsModelList.MOVED << 24,
		2 | 3 << 16, 4, 5 | 6 << 16, 1 | 2 << 10 | 1023 << 20, 1 | 1023 << 10 | 0 << 20,
	]
	assert_eq(_decoded(Fixture.words(code)).places, PackedVector3Array([Vector3(2, 3, 4), Vector3(5, 6, 4), Vector3(64, 128, -64), Vector3(65, 127, -64)]))


func test_a_shade_says_whether_it_is_a_normal() -> void:
	var list: NdsModelList = _decoded(Fixture.words([
		NdsModelList.COLOUR | NdsModelList.FLAT_Z << 8 | NdsModelList.NORMAL << 16 | NdsModelList.FLAT_Z << 24, 0x001F, 0, 511 << 10, 0,
	]))
	var shades: PackedByteArray = list.shades.to_byte_array()
	assert_eq([shades.decode_half(0), shades.decode_half(2), shades.decode_half(6)], [31.0, 0.0, 0.0])
	assert_almost_eq(shades.decode_half(10), 511.0 / 512.0, 0.001)
	assert_eq(shades.decode_half(14), 1.0)
	var later: NdsModelList = _decoded(Fixture.words([NdsModelList.FLAT_Z, 0]), NdsModelList.FROM_ROW)
	assert_lt(later.shades.to_byte_array().decode_half(0), 0.0, "left to the material's row")


func test_nodes_stack_and_the_scale_applies_last() -> void:
	var commands: Array = [
		NdsModelPose.NODE_MATRIX | NdsModelPose.STORES, 0, 0, 0, 5, NdsModelPose.NODE_MATRIX, 1, 0, 0,
		NdsModelPose.POSITION_SCALE, NdsModelPose.MATERIAL, 0, NdsModelPose.SHAPE, 0,
		NdsModelPose.RESTORE, 5, NdsModelPose.SHAPE, 0, NdsModelPose.RETURN,
	]
	var model: NdsModel = _model(commands, [_list(NdsModelList.TRIANGLES, TRIANGLE)], [Fixture.node(Vector3(10, 0, 0)), Fixture.node(Vector3(0, 5, 0))], 2.0)
	var draws: Array[Dictionary] = model.pose()
	assert_eq(draws.size(), 2)
	assert_eq(draws[0]["now"].place * Vector3.ONE, Vector3(12, 7, 2))
	assert_eq(draws[1]["now"].place * Vector3.ONE, Vector3(11, 1, 1), "Restored from the slot the first node was stored in.")


func test_a_node_can_be_moved_by_its_parents_scale_and_not_take_it() -> void:
	var wide: PackedByteArray = Fixture.halves([2, 0]) + Fixture.words([0, 0, 0, Fixture.fixed(2), Fixture.fixed(4), Fixture.fixed(1), 0, 0, 0])
	for apart: int in 2:
		var commands: Array = [NdsModelPose.NODE_MATRIX, 0, 0, 0, NdsModelPose.NODE_MATRIX, 1, 0, apart, NdsModelPose.MATERIAL, 0, NdsModelPose.SHAPE, 0, NdsModelPose.RETURN]
		var model: NdsModel = _model(commands, [_list(NdsModelList.TRIANGLES, TRIANGLE)], [wide, Fixture.node(Vector3(1, 1, 1))])
		assert_eq(model.pose()[0]["now"].place * Vector3.ONE, [Vector3(4, 8, 2), Vector3(3, 5, 2)][apart])


func test_a_hidden_node_draws_nothing() -> void:
	assert_eq(_model([NdsModelPose.NODE, 0, 0] + DRAW, [_list(0, TRIANGLE)]).pose().size(), 0)
	assert_eq(_model([NdsModelPose.NODE, 0, 1] + DRAW, [_list(0, TRIANGLE)]).pose().size(), 1)


func test_a_mesh_gathers_models_where_they_stand() -> void:
	NdsModelList.prepare()
	var model: NdsModel = _model(DRAW, [_list(NdsModelList.TRIANGLES, TRIANGLE)])
	var row: Dictionary = {"hidden": false, "row": 3, "colour": 0x7FFF, "kinds": [NdsModelMesh.SOLID], "double": true}
	var one := NdsModelMesh.new()
	one.add(model, model.pose(), [row] as Array[Dictionary])
	assert_eq(one.corners[NdsModelMesh.SOLID].size(), 2 * 3, "Both faces of a double one.")
	assert_eq(one.places[NdsModelMesh.SOLID][1], Vector3.RIGHT)
	var all := NdsModelMesh.new()
	all.append(one, Transform3D.IDENTITY)
	all.append(one, Transform3D(Basis.IDENTITY, Vector3(16, 0, 0)))
	assert_eq(all.corners[NdsModelMesh.SOLID].size(), 4 * 3)
	assert_eq(all.places[NdsModelMesh.SOLID][4], Vector3(17, 0, 0))
	assert_eq(all.corners[NdsModelMesh.SOLID].slice(6, 9), PackedInt32Array([3, 4, 5]))


func _strip(mesh: NdsModelMesh, from: float, to: float, high: float = 0.0) -> void: ## A square on the ground, or above it.
	var base: int = mesh.places[NdsModelMesh.BLENDED].size()
	mesh.places[NdsModelMesh.BLENDED].append_array([Vector3(0, high, from), Vector3(0, high, to), Vector3(9, high, to), Vector3(9, high, from)])
	mesh.corners[NdsModelMesh.BLENDED].append_array([base, base + 1, base + 2, base, base + 2, base + 3])


func test_blended_squares_go_by_their_lowest_line_then_their_highest() -> void:
	var mesh := NdsModelMesh.new()
	_strip(mesh, 0, 40)
	_strip(mesh, 10, 20)
	_strip(mesh, -30, 40)
	_strip(mesh, 0, 40)
	_strip(mesh, 10, 38, 30)
	mesh.sort_blended(Transform3D(Basis.looking_at(Vector3(0, -3, -2)), Vector3(0, 300, 200)))
	var order: Array[int] = []
	for at: int in range(0, mesh.corners[NdsModelMesh.BLENDED].size(), 6):
		var square: PackedInt32Array = mesh.corners[NdsModelMesh.BLENDED].slice(at, at + 6)
		order.append(square[0] / 4)
		assert_eq(square, PackedInt32Array([square[0], square[0] + 1, square[0] + 2, square[0], square[0] + 2, square[0] + 3]), "whole")
	assert_eq(order, [4, 1, 2, 0, 3] as Array[int], "what is above the ground is higher on the screen")


func test_a_rotation_kept_as_one_and_two_numbers() -> void:
	var turn: Basis = NdsModel.pivot(4, 0.6, 0.8, 2)
	assert_almost_eq(turn * Vector3(1, 0, 0), Vector3(0.6, 0, 0.8), Vector3.ONE * 0.001)
	assert_eq(turn * Vector3(0, 1, 0), Vector3(0, 1, 0))
	assert_almost_eq(turn.determinant(), 1.0, 0.001)


func test_values_stored_every_other_frame() -> void:
	assert_eq(NdsModelAnimation.between(5, 0, 100), Vector3i(5, 5, 4))
	assert_eq(NdsModelAnimation.between(4, NdsModelAnimation.HALVES, 100), Vector3i(2, 2, 4))
	assert_eq(NdsModelAnimation.between(5, NdsModelAnimation.HALVES, 100), Vector3i(2, 3, 2))
	assert_eq(NdsModelAnimation.between(5, NdsModelAnimation.QUARTERS, 100), Vector3i(1, 2, 3))
	assert_eq(NdsModelAnimation.between(7, NdsModelAnimation.QUARTERS, 100), Vector3i(2, 1, 3))
	assert_eq(NdsModelAnimation.between(9, NdsModelAnimation.HALVES, 8), Vector3i(5, 5, 4), "Past the last shared frame each has its own.")


func test_a_texture_animation_slides_the_picture() -> void:
	var still: Array = [NdsModelAnimation.CONSTANT, 4096]
	var record: PackedByteArray = Fixture.words(still + still + [NdsModelAnimation.CONSTANT, 4096 << 16] + [0, 0] + [NdsModelAnimation.CONSTANT, 0])
	var from: int = 8 + Fixture.dictionary_size(1, 40)
	record.encode_u32(28, from)
	var body: PackedByteArray = Fixture.halves([0, 0, 3, 0]) + Fixture.dictionary(["water"], [record]) + Fixture.words([0, 1024, 2048])
	var moves: NdsModelAnimation = NdsModelAnimation.parse(Fixture.animation("SRT0", body))
	assert_eq(moves.kind, NdsModelAnimation.SHIFTS)
	assert_eq(moves.frames, 3)
	assert_eq(moves.materials, PackedStringArray(["water"]))
	assert_almost_eq(moves.shift(0, 1, Vector2(16, 16)) * Vector2.ZERO, Vector2(-4, 0), Vector2.ONE * 0.001, "A quarter of the picture.")
	assert_almost_eq(moves.shift(0, 2, Vector2(16, 16)) * Vector2(8, 0), Vector2(0, 0), Vector2.ONE * 0.001)


func _pictures(material: String, first: String, second: String) -> PackedByteArray: ## The second from the tenth frame on, with the material's own palette.
	var size: int = 12 + Fixture.dictionary_size(1, 8)
	var record: PackedByteArray = Fixture.halves([2, 0, 0, size])
	var body: PackedByteArray = Fixture.halves([0, 0, 20]) + PackedByteArray([2, 1]) + Fixture.halves([size + 8, size + 40])
	body.append_array(Fixture.dictionary([material], [record]) + Fixture.halves([0, 0, 10, 0xFF01]))
	for name: String in [first, second, "skin"]:
		var letters: PackedByteArray = name.to_ascii_buffer()
		letters.resize(16)
		body.append_array(letters)
	return Fixture.animation("PAT0", body)


func test_a_picture_animation_holds_until_the_next_one() -> void:
	var moves: NdsModelAnimation = NdsModelAnimation.parse(_pictures("face", "open", "shut"))
	assert_eq(moves.picture(0, 9), PackedStringArray(["open", "skin"]))
	assert_eq(moves.picture(0, 10), PackedStringArray(["shut", ""]))


func test_an_animation_that_starts_again_takes_its_material_back() -> void:
	var texels := PackedByteArray()
	texels.resize(64)
	var kind: int = NdsTexture.COLOURS_256 << 26
	var textures: NdsTexture = NdsTexture.open(Fixture.file({"TEX0": Fixture.textures({"open": [kind, texels], "shut": [kind, texels]}, {"skin": [0]})}))
	var atlas := NdsModelAtlas.new(256)
	var model: NdsModel = _model(DRAW, [_list(0, TRIANGLE)])
	var held: int = atlas.add_set(textures)
	var row: int = atlas.add_model(model, held, &"face", false)[0]["row"]
	var player := NdsModelPlayer.new(atlas, model, &"face", held)
	player.add(_pictures("paint", "open", "shut"))
	var first: PackedFloat32Array = atlas._rows.slice(row * NdsModelAtlas.FLOATS, row * NdsModelAtlas.FLOATS + 4)
	player.add(_pictures("paint", "shut", "open"))
	assert_ne(atlas._rows.slice(row * NdsModelAtlas.FLOATS, row * NdsModelAtlas.FLOATS + 4), first)
	player.restart(0)
	assert_eq(atlas._rows.slice(row * NdsModelAtlas.FLOATS, row * NdsModelAtlas.FLOATS + 4), first)


func test_a_lamp_of_johto_has_a_picture_for_each_part_of_the_day() -> void:
	var texels := PackedByteArray()
	texels.resize(64)
	var kind: int = NdsTexture.COLOURS_256 << 26
	var atlas := NdsModelAtlas.new(256)
	var lamp := Gen4MapViewModel.new()
	lamp.model = _model(DRAW, [_list(0, TRIANGLE)])
	lamp.texture_set = atlas.add_set(NdsTexture.open(Fixture.file({"TEX0": Fixture.textures({"open": [kind, texels], "shut": [kind, texels]}, {"skin": [0]})})))
	lamp._atlas = atlas
	lamp.looping = true
	lamp.by_hour = true
	lamp.animations.assign([_pictures("paint", "open", "open"), _pictures("paint", "shut", "shut"), _pictures("paint", "open", "open"), _pictures("paint", "shut", "shut")])
	lamp.finish()
	var row: int = atlas.rows_of(lamp.owner, "paint")[0] * NdsModelAtlas.FLOATS
	var seen: Array[PackedFloat32Array] = []
	for part: int in [0, 1, 2, 3, 4, 0]:
		lamp.step(part)
		seen.append(atlas._rows.slice(row, row + 4))
	assert_ne(seen[0], seen[1])
	assert_eq(seen, [seen[0], seen[1], seen[0], seen[1], seen[1], seen[0]] as Array[PackedFloat32Array])


func test_a_model_can_be_put_under_other_lights_than_its_file_says() -> void:
	var atlas := NdsModelAtlas.new(256)
	var model: NdsModel = _model(DRAW, [_list(0, TRIANGLE)])
	atlas.lights = 5
	var lit: Array[int] = []
	for shared: bool in [true, false]:
		var row: int = atlas.add_model(model, atlas.add_set(null), StringName(str(shared)), shared)[0]["row"]
		lit.append(int(atlas._rows[row * NdsModelAtlas.FLOATS + 7]) & 15)
	assert_eq(lit, [5, int(model.materials[0]["attributes"]) & 15] as Array[int])
	assert_ne(lit[0], lit[1])


func test_a_place_in_the_world_can_choose_the_texel() -> void: # The turning metal in Saffron's Silph Co.
	var model := NdsModel.new()
	model.file = Fixture.words([Fixture.fixed(1), 0, 0, 0, 0, Fixture.fixed(2), 0, 0, 0, 0, 0, 0, 0, Fixture.fixed(3), 0, 0])
	assert_eq(model._cast(Vector2(32, 16), 0), [Vector4(16, 0, 0, 16), Vector4(0, -16, 0, -16)] as Array[Vector4])
	assert_eq(model._cast(Vector2(32, 16), -1), [Vector4(16, 0, 0, 16), Vector4(0, -8, 0, 8)] as Array[Vector4])


func test_joints_move_a_node_and_leave_the_rest_to_the_model() -> void:
	var tag: int = NdsModelJoints.FIXED_SHIFT << 1 | NdsModelJoints.FIXED_SHIFT << 2 | NdsModelJoints.OWN_TURN | NdsModelJoints.NO_SCALE
	var node: PackedByteArray = Fixture.words([tag, 0, 0x18 + 20, Fixture.fixed(7), 0])
	var body: PackedByteArray = Fixture.halves([0, 0, 2, 1]) + Fixture.words([0, 0, 0]) + Fixture.halves([0x18, 0]) + node
	body.append_array(Fixture.words([Fixture.fixed(1), Fixture.fixed(3)]))
	var joints: NdsModelJoints = NdsModelJoints.parse(Fixture.animation("JNT0", body))
	var model: NdsModel = _model(DRAW, [_list(0, TRIANGLE)], [Fixture.node(Vector3(9, 9, 9))])
	assert_eq(joints.frames, 2)
	assert_eq(joints.pose(model, 0)[0]["shift"], Vector3(1, 7, 0))
	assert_eq(joints.pose(model, 1)[0]["shift"], Vector3(3, 7, 0))


func test_a_matrix_taken_up_again_is_one_bone() -> void: # Ecruteak's mist goes back and forth between a few of them 233 times.
	var list := NdsModelList.new()
	list.places = PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])
	list.runs.assign([4, 2, 4].map(func(slot: int) -> Dictionary: return {"slot": slot, "scale": Vector3.ONE}))
	for index: int in 3:
		list.runs[index]["from"] = index
	var mesh := NdsModelMesh.new()
	assert_eq(Array(mesh._name_bones(list, 0)).map(func(bone: Vector2) -> int: return int(bone.x)), [0, 1, 0])
	assert_eq(mesh.bones.size(), 2)
