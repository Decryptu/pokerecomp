extends GutTest


func _still(cell: int, time: int, x: int = 0) -> Dictionary:
	return {"cell": cell, "time": time, "x": x, "y": 0, "turn": 0, "scale_x": 1.0, "scale_y": 1.0}


func _rig() -> Gen5Rig: ## Two bodies of 10 frames each; the part of the second goes on from where the first left it.
	var out := Gen5Rig.new()
	out.sheet = Image.create_from_data(4, 4, false, Image.FORMAT_R8, PackedByteArray([1, 2, 0, 0, 3, 4, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]))
	out.cells = [[[Rect2(0, 0, 1, 1), Rect2(1, 0, 1, 1), true], [Rect2(-1, -1, 2, 2), Rect2(0, 0, 2, 2), false]], [[Rect2(5, 0, 2, 2), Rect2(0, 0, 2, 2), false]]]
	out.motions = [{"mode": 2, "loop": 0, "frames": [_still(0, 4), _still(1, 4, 3)]}]
	out.bodies = Nds2d.bodies(_bodies([[0, 7, -2, 0], [0, 7, -2, 1]]))
	out.acts = [{"mode": 2, "loop": 0, "frames": [_still(0, 10), _still(1, 10, 1)]}]
	return out


func _bodies(nodes: Array) -> PackedByteArray: ## An `NMCR` file of one node to a body: `[sequence, x, y, play mode]`.
	var out := PackedByteArray()
	out.resize(0x18 + 0x18 + nodes.size() * 16)
	out.encode_u16(0x18, nodes.size())
	out.encode_u32(0x1C, 0x18)
	out.encode_u32(0x20, 0x18 + nodes.size() * 8)
	for index: int in nodes.size():
		out.encode_u16(0x30 + index * 8, 1)
		out.encode_u16(0x32 + index * 8, 1)
		out.encode_u32(0x34 + index * 8, index * 8)
		var at: int = 0x30 + nodes.size() * 8 + index * 8
		out.encode_u16(at, nodes[index][0])
		out.encode_s16(at + 2, nodes[index][1])
		out.encode_s16(at + 4, nodes[index][2])
		out[at + 6] = 0x20 | int(nodes[index][3])
	return out


func _first(puppet: Gen5Puppet) -> Vector2:
	puppet.pose()
	return puppet.points[0]


func test_a_part_moves_with_its_own_frames_and_the_whole() -> void:
	var puppet := Gen5Puppet.new(_rig())
	assert_eq(_first(puppet), Vector2(6, -3))
	puppet.tick(4)
	assert_eq(_first(puppet), Vector2(15, -2), "the second cell, three further")
	puppet.tick(6)
	assert_eq(_first(puppet), Vector2(7, -3), "ten frames on, the second body is one further and the part at its third frame")
	puppet.tick(2)
	assert_eq(_first(puppet), Vector2(16, -2))


func test_the_round_starts_again_after_its_end_is_told() -> void:
	var puppet := Gen5Puppet.new(_rig())
	var ends: Array[int] = [0]
	puppet.ended = func() -> void:
		ends[0] += 1
		puppet.restart()
	puppet.tick(20)
	assert_eq(ends[0], 1)
	assert_eq(_first(puppet), Vector2(6, -3))
	puppet.held = true
	puppet.tick(4)
	assert_false(puppet.changed)


func test_shut_eyes_are_the_picture_below_and_drawn_over_the_part() -> void:
	var puppet := Gen5Puppet.new(_rig())
	puppet.eyes_shut = true
	puppet.pose()
	assert_eq(puppet.points.size(), 8)
	assert_eq(puppet.texels[4], Vector2(1, 1))
	var drawn: Dictionary = {}
	puppet.paint(func(x: int, y: int, index: int) -> void: drawn[Vector2i(x, y)] = index)
	assert_eq(drawn, {Vector2i(6, -3): 1, Vector2i(7, -3): 2, Vector2i(6, -2): 3, Vector2i(7, -2): 4})


func test_a_part_may_end_below_the_picture() -> void:
	var info := PackedByteArray()
	info.resize(12 + Gen5Rig.CELL)
	info.encode_u32(0, 1)
	for word: Array in [[8, 8], [12, 8], [16, 0], [20, 4]]:
		info.encode_s32(12 + word[0], int(word[1] * Gen5Rig.FX))
	var rig := Gen5Rig.new()
	rig.sheet = Image.create_from_data(8, 8, false, Image.FORMAT_R8, PackedByteArray(range(64)))
	rig._read(info)
	assert_eq(rig.sheet.get_size(), Vector2i(8, 12))
	assert_eq(rig.sheet.get_pixel(7, 7).r8, 63)
	assert_eq(rig.sheet.get_pixel(0, 11).r8, 0)
