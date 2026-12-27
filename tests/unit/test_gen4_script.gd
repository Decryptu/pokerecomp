extends Gen4FieldTest


class MadeUpSound extends NdsMicrophone: ## Half a second of a square wave, or a system that refuses.
	var there: bool = true

	func _open() -> Error:
		if there:
			state = State.OPEN
			var frames := PackedVector2Array()
			for index: int in 24000:
				frames.append(Vector2.ONE * (-0.5 if index % 480 < 240 else 0.125))
			hear(frames, 48000.0)
		return OK if there else ERR_UNAVAILABLE

	func _step() -> void:
		pass


func _said(rows: Array[Dictionary]) -> Array:
	return rows.filter(func(row: Dictionary) -> bool: return row.kind == "say").map(func(row: Dictionary) -> String: return row.text)


func _start(scripts: Array, objects: Array = [], id: StringName = RomRegistry.PLATINUM) -> Gen4Field:
	var out: Gen4Field = field(cartridge(id, scripts, objects))
	out.scripts.start(1, out.crowd.find(CLERK))
	return out


func test_every_command_of_the_three_families_has_operands_of_a_known_width() -> void:
	for family: StringName in [&"diamond", &"platinum", &"heartgold"]:
		var table: Gen4Script = Gen4Script.of(family)
		assert_gt(table.names.size(), 700)
		for opcode: int in table.names.size():
			for kind: String in table.layouts[opcode].trim_suffix("*"):
				if not Gen4Script.WIDTHS.has(kind):
					fail_test("%s has an operand %s" % [table.names[opcode], kind])


func test_a_script_is_read_back_as_it_was_written() -> void:
	var bytes: PackedByteArray = written(&"platinum", [[["end"]], [["set_flag", 7], ["go_to", "there"], ["there:"], ["set_var_from_value", 0x4001, 9], ["end"]]])
	var table: Gen4Script = Gen4Script.of(&"platinum")
	var at: int = Gen4Script.entries(bytes)[1]
	var seen: Array = []
	while seen.is_empty() or seen[-1][0] != "end":
		var opcode: int = bytes.decode_u16(at)
		var values := PackedInt32Array()
		at = table.operands(bytes, at + 2, opcode, values)
		seen.append([table.names[opcode], Array(values) if table.names[opcode] != "go_to" else [values[0] - at]])
	assert_eq(seen, [["set_flag", [7]], ["go_to", [0]], ["set_var_from_value", [0x4001, 9]], ["end", []]])


func test_scripts_branch_call_and_count() -> void:
	var on: Gen4Field = _start([[
		["set_var_from_value", 0x4001, 3], ["again:"], ["call", "more"], ["compare_var_to_value", 0x4001, 6], ["go_to_if", 0, "again"], ["set_flag", FLAG], ["end"],
		["more:"], ["add_var", 0x4001, 1], ["return"],
	]])
	run(on)
	assert_eq(on.state.variable(0x4001), 6)
	assert_true(on.state.flag(FLAG))
	on.close()


func test_a_message_waits_to_be_read_and_a_question_for_its_answer() -> void:
	for told: int in [0, 1]:
		var on: Gen4Field = _start([[
			["message", 4], ["show_yes_no_menu", RESULT], ["compare_var_to_value", RESULT, 0], ["go_to_if", 1, "yes"], ["message", 5], ["close_message"], ["end"],
			["yes:"], ["message", 6], ["close_message"], ["end"],
		]])
		var rows: Array[Dictionary] = run(on, [null, told, null])
		assert_eq(_said(rows), ["41:4", "41:6" if told == 1 else "41:5"])
		assert_true("yes_no" in kinds(rows))
		assert_eq(kinds(rows)[-1], "close_box")
		on.close()


func test_somebody_is_led_about_while_everybody_else_stands() -> void:
	var on: Gen4Field = _start([[
		["lock_all"], ["apply_movement", CLERK, "way"], ["wait_movement"], ["set_flag", FLAG], ["release_all"], ["end"],
		["way:"], ["steps", Gen4ObjectAction.WALK + Gen4Object.Way.EAST, 2, Gen4ObjectAction.FACE + Gen4Object.Way.NORTH, 1],
	]], [person(CLERK, Vector2i(3, 3), 1)])
	run(on, [], 12)
	assert_true(on.player.body.paused)
	assert_false(on.state.flag(FLAG))
	run(on)
	var clerk: Gen4Object = on.crowd.find(CLERK)
	assert_eq(clerk.tile, Vector3i(5, 0, 3))
	assert_eq(clerk.facing, Gen4Object.Way.NORTH)
	assert_false(clerk.paused)
	assert_true(on.state.flag(FLAG))
	on.close()


func test_johtos_commands_have_their_own_numbers() -> void:
	var on: Gen4Field = _start([[["npc_msg", 8], ["get_std_msg_naix", 2, RESULT], ["set_var_from_var", 0x4001, RESULT], ["close_message"], ["end"]]], [], RomRegistry.HEARTGOLD)
	assert_eq(_said(run(on)), ["41:8"])
	assert_eq(on.state.variable(0x4001), 30)
	assert_eq(on.scripts.unanswered, {})
	on.close()


func test_apricorns_come_from_a_tree_and_go_to_kurt() -> void:
	var on: Gen4Field = _start([[
		["give_apricorn_from_tree", 2, 5, RESULT], ["set_var_from_var", 0x4001, RESULT], ["give_apricorn_from_tree", 2, 95, RESULT], ["open_apricorn_box_for_kurt"],
		["get_kurt_quantity", 0x4002], ["get_kurt_ball", 0x4003], ["get_total_apricorn_count", 0x4004], ["end"],
	]], [], RomRegistry.HEARTGOLD)
	var rows: Array[Dictionary] = run(on, [[2, 3]])
	assert_true("screen" in kinds(rows))
	assert_eq([1, 2, 3, 4].map(func(index: int) -> int: return on.state.variable(0x4000 + index)), [1, 3, 494, 2])
	assert_eq(Gen4State.from_dict(JSON.parse_string(JSON.stringify(on.state.to_dict()))).extra.apricorns, {2: 2})
	on.close()


func test_a_crown_of_leaves_is_counted_beside_the_five() -> void:
	var on: Gen4Field = _start([[
		["get_shiny_leaf_count", 0, 0x4001], ["try_give_shiny_leaf_crown", 0], ["get_shiny_leaf_count", 0, 0x4002], ["end"],
	]], [], RomRegistry.HEARTGOLD)
	on.state.party = [{"species": 1, "leaves": 0b11111}]
	run(on)
	assert_eq([on.state.variable(0x4001), on.state.variable(0x4002)], [5, 6])
	on.close()


func test_every_row_that_is_sent_is_in_the_list_of_requests() -> void:
	var sent := RegEx.create_from_string("\"kind\": \"([a-z_]+)\"")
	var places: Array = Array(DirAccess.get_files_at("res://game/gen4")).filter(func(file: String) -> bool:
		return file.ends_with(".gd") and (file.begins_with("gen4_field_") or file.begins_with("gen4_script_") or file.begins_with("gen4_object")))
	var known: Array = Gen4FieldRequests.KEYS.keys()
	var found: Dictionary = {}
	for file: String in places:
		for hit: RegExMatch in sent.search_all(FileAccess.get_file_as_string("res://game/gen4/" + file)):
			found[hit.get_string(1)] = file
	assert_gt(found.size(), 60)
	assert_eq(found.keys().filter(func(kind: String) -> bool: return kind not in known), [])
	assert_eq(Gen4FieldRequests.ANSWERS.keys().filter(func(kind: String) -> bool: return kind not in known), [])


func test_a_lifts_floor_is_shown_until_the_script_empties_its_variable() -> void:
	var on: Gen4Field = _start([[["set_var_from_value", 0x4001, 1], ["show_current_floor", 20, 1, 0x4001, 0], ["message", 4], ["set_var_from_value", 0x4001, 0xFFFF], ["message", 5], ["close_message"], ["end"]]])
	var seen: Array = kinds(run(on)).filter(func(kind: String) -> bool: return kind in ["floor", "say", "close_purse", "close_box"])
	assert_eq(seen, ["floor", "say", "say", "close_purse", "close_box"])
	on.close()


func test_the_microphone_test_measures_every_buffer_until_it_is_closed() -> void:
	var microphone := MadeUpSound.new()
	var measured: Array[int] = []
	microphone.filled.connect(func() -> void: measured.append(Gen4MicTestPage.loudness(microphone.heard)))
	microphone.listen(Gen4MicTestPage.RATE, Gen4MicTestPage.SIZE, true)
	microphone.close()
	assert_eq(measured.size(), 15) # Of the 4,028 samples in half a second.
	for loudness: int in measured:
		assert_between(loudness, 210, 235) # Halfway between 128 + 128 and 128 + 64.


func test_a_chatot_learns_what_it_hears_until_it_is_gone() -> void:
	for there: bool in [false, true]:
		var on: Gen4Field = _start([[
			["try_record_chatot_cry", 0x4001], ["compare_var_to_value", 0x4001, 0], ["go_to_if", 1, "over"], ["stop_recording_chatot_cry"], ["store_recorded_chatot_cry"],
			["over:"], ["check_recorded_chatot_cry_is_playable", 0x4002], ["end"],
		]])
		var sounds := on.scripts.helper(Gen4ScriptSounds) as Gen4ScriptSounds
		sounds.microphone = MadeUpSound.new()
		(sounds.microphone as MadeUpSound).there = there
		run(on)
		assert_eq([on.state.variable(0x4001), on.state.variable(0x4002), Gen4ChatotCry.loudness(on.state)], [int(there), int(there), 1 if there else 0])
		assert_eq(sounds.microphone.state, NdsMicrophone.State.SHUT)
		if there:
			var said: PackedByteArray = Gen4ChatotCry.samples_of(on.state.extra[Gen4ChatotCry.KEY])
			assert_eq([said.size(), said.decode_s8(0), said.decode_s8(10), said.decode_s8(1500)], [2000, -128, 64, 0])
			on.state.party = [{"species": Gen4ChatotCry.SPECIES}]
			Gen4ChatotCry.forget(on.state)
			assert_true(on.state.extra.has(Gen4ChatotCry.KEY))
			on.state.party = []
			Gen4ChatotCry.forget(on.state)
			assert_false(on.state.extra.has(Gen4ChatotCry.KEY))
		on.close()
