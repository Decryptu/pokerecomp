extends GutTest

## The polygon numbers of a scene's materials and the colours of its edges.

const Fixture := preload("res://tests/unit/nds_model_fixture.gd")
const DRAW: Array = [NdsModelPose.MATERIAL, 0, NdsModelPose.SHAPE, 0, NdsModelPose.RETURN]
const NUMBERS: int = 7 ## The float of a row with the polygon number, from its sixth bit on.


func _model(texture: String, number: int) -> NdsModel:
	var out: NdsModel = NdsModel.parse(Fixture.file({"MDL0": Fixture.model(PackedByteArray(DRAW), [Fixture.words([0])], [Fixture.node(Vector3.ZERO)], 1.0, texture)}))
	out.materials[0]["attributes"] = int(out.materials[0]["attributes"]) | number << 24
	return out


func _textures() -> NdsTexture:
	var full := PackedByteArray()
	full.resize(64)
	full.fill(1)
	var holed: PackedByteArray = full.duplicate()
	holed[9] = 0
	var clear: int = NdsTexture.COLOURS_256 << 26 | 1 << 29
	return NdsTexture.open(Fixture.file({"TEX0": Fixture.textures({
		"full": [clear, full], "holed": [clear, holed], "inked": [NdsTexture.COLOURS_256 << 26, holed],
		"glass": [NdsTexture.A3I5 << 26, full], "haze": [NdsTexture.A5I3 << 26, _filled(0xF8)],
	}, {"ink": [0, 0x7FFF]})}))


func _filled(value: int) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(64)
	out.fill(value)
	return out


func test_only_an_empty_texel_makes_holes() -> void:
	var textures: NdsTexture = _textures()
	var holes: Dictionary = {}
	for index: int in textures.textures.names.size():
		holes[textures.textures.names[index]] = textures.has_holes(index, textures.indices(index))
	assert_eq(holes, {"full": false, "holed": true, "inked": false, "glass": true, "haze": false})


func test_a_cut_out_of_number_0_has_no_edges_of_its_own() -> void:
	assert_eq(NdsEdgeLines.code(0, false), 0)
	assert_eq(NdsEdgeLines.code(0, true), NdsEdgeLines.QUIET)
	assert_eq(NdsEdgeLines.code(9, true), 9, "Any other number keeps them.")


func test_a_material_row_has_the_number() -> void:
	var atlas := NdsModelAtlas.new(256)
	var textures: int = atlas.add_set(_textures())
	for told: Array in [["full", 0, 0], ["holed", 0, NdsEdgeLines.QUIET], ["full", 63, 63], ["holed", 8, 8], ["glass", 2, NdsEdgeLines.BESIDE.x], ["haze", 9, NdsEdgeLines.BESIDE.y], ["haze", 0, 0]]:
		var row: int = atlas.add_model(_model(told[0], told[1]), textures, &"thing", false)[0]["row"]
		assert_eq(int(atlas._rows[row * NdsModelAtlas.FLOATS + NUMBERS]) >> 5, told[2], "%s of %d" % [told[0], told[1]])


func test_over_nothing_every_pixel_is_looked_at() -> void:
	assert_string_contains(NdsEdgeLines.program(false).code, "stencil_mode read, compare_equal, %d" % NdsEdgeLines.STENCIL)
	assert_false(NdsEdgeLines.program(true).code.contains("stencil_mode"))
	assert_same(NdsEdgeLines.program(true), NdsEdgeLines.program(true))


func test_the_last_colour_is_for_all_that_are_left() -> void:
	var atlas := NdsModelAtlas.new(256)
	var lines := NdsEdgeLines.new(atlas, [Vector3i.ZERO, Vector3i(31, 4, 0)])
	var edges: PackedVector3Array = (lines.material_override as ShaderMaterial).get_shader_parameter(&"edges")
	assert_eq(edges.size(), NdsEdgeLines.COLOURS)
	assert_eq(edges[0], Vector3.ZERO)
	assert_almost_eq(edges[7], Vector3(63, 9, 0) / 63.0, Vector3.ONE * 0.0001, "Five bits become six as on the hardware.")
	lines.paint(NdsEdgeLines.ALL_DARK)
	edges = (lines.material_override as ShaderMaterial).get_shader_parameter(&"edges")
	assert_almost_eq(edges[0], Vector3.ONE / 7.0, Vector3.ONE * 0.0001)
	lines.free()


func test_the_scene_is_told_and_tells_the_lines() -> void:
	var atlas := NdsModelAtlas.new(256)
	atlas.set_parameter(&"fog_range", Vector2(1, 2))
	var lines := NdsEdgeLines.new(atlas, NdsEdgeLines.BLACK_FIRST)
	var paint: ShaderMaterial = lines.material_override
	assert_eq(paint.get_shader_parameter(&"fog_range"), Vector2(1, 2), "What was told before.")
	atlas.set_parameter(&"fog_range", Vector2(3, 4))
	assert_eq(paint.get_shader_parameter(&"fog_range"), Vector2(3, 4))
	assert_true(atlas.materials[0].get_shader_parameter(&"marked"))
	lines.mark(false)
	assert_false(atlas.materials[0].get_shader_parameter(&"marked"))
	assert_false(lines.visible)
	lines.free()
