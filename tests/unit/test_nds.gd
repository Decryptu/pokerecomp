extends GutTest

## The DS container formats on bytes built here, and the pack Generation 4 keeps members in.

const SCRATCH: String = "user://test_gen4_files"


func after_each() -> void:
	RomCache.clear(SCRATCH)


func test_an_lz10_stream_copies_what_it_already_wrote() -> void:
	var packed := PackedByteArray([0x10, 10, 0, 0, 0x20, 0x61, 0x62, 0x40, 0x01, 0x63])
	assert_eq(NdsCompression.unpacked(packed).get_string_from_ascii(), "ababababac")


func test_a_plain_member_that_starts_like_a_stream_is_left_alone() -> void:
	var plain := PackedByteArray([0x10, 0xFF, 0xFF, 0x00, 0xFF, 0xFF])
	assert_eq(NdsCompression.unpacked(plain), plain)


func test_a_module_unpacks_from_its_end() -> void:
	# "xy" as it stands, then "abc" and a run of eighteen three characters back, all written from the end.
	var packed := PackedByteArray([0x78, 0x79, 0x00, 0xF0, 0x61, 0x62, 0x63, 0x10, 14, 0, 0, 8, 7, 0, 0, 0])
	assert_eq(NdsCompression.module(packed).get_string_from_ascii(), "xy" + "abc".repeat(7))
	assert_eq(NdsCompression.module(PackedByteArray([1, 2, 3])), PackedByteArray([1, 2, 3]))


func test_a_corrupt_module_footer_is_left_alone() -> void:
	var bad := PackedByteArray([0x00, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 12, 0, 0, 8, 4, 0, 0, 0])
	assert_eq(NdsCompression.module(bad), bad)


func test_an_archive_hands_back_its_members() -> void:
	var data := PackedByteArray("NARC".to_ascii_buffer())
	data.append_array([0xFE, 0xFF, 0, 1, 0, 0, 0, 0, 16, 0, 3, 0])
	data.append_array("BTAF".to_ascii_buffer() + PackedByteArray([28, 0, 0, 0, 2, 0, 0, 0, 0, 0, 0, 0, 2, 0, 0, 0, 4, 0, 0, 0, 7, 0, 0, 0]))
	data.append_array("BTNF".to_ascii_buffer() + PackedByteArray([16, 0, 0, 0, 4, 0, 0, 0, 0, 0, 1, 0]))
	data.append_array("GMIF".to_ascii_buffer() + PackedByteArray([16, 0, 0, 0, 1, 2, 0, 0, 3, 4, 5, 0]))
	assert_eq(NdsArchive.members(data), [PackedByteArray([1, 2]), PackedByteArray([3, 4, 5])] as Array[PackedByteArray])


func test_the_pack_reads_one_member_at_a_time() -> void:
	DirAccess.make_dir_recursive_absolute(SCRATCH)
	var long := PackedByteArray()
	long.resize(4000)
	var writer := Gen4Files.Writer.new(SCRATCH)
	writer.add(&"first", [PackedByteArray([7]), long])
	writer.add(&"second", [PackedByteArray([8, 9])])
	assert_true(writer.finish())
	var files: Gen4Files = Gen4Files.open(SCRATCH)
	assert_eq([files.count(&"first"), files.count(&"second"), files.count(&"third")], [2, 1, 0])
	assert_eq(files.member(&"first", 1), long)
	assert_eq(files.member(&"second"), PackedByteArray([8, 9]))
	assert_true(files.member(&"second", 1).is_empty())
	files.replace(&"second", 0, PackedByteArray([1]))
	assert_eq(files.member(&"second"), PackedByteArray([1]))


func test_archive_rejects_inverted_or_truncated_spans() -> void:
	var data := PackedByteArray("NARC".to_ascii_buffer())
	data.append_array([0xFE, 0xFF, 0, 1, 0, 0, 0, 0, 16, 0, 3, 0])
	data.append_array("BTAF".to_ascii_buffer() + PackedByteArray([20, 0, 0, 0, 1, 0, 0, 0, 5, 0, 0, 0, 2, 0, 0, 0]))
	data.append_array("BTNF".to_ascii_buffer() + PackedByteArray([16, 0, 0, 0, 4, 0, 0, 0, 0, 0, 1, 0]))
	data.append_array("GMIF".to_ascii_buffer() + PackedByteArray([16, 0, 0, 0, 1, 2, 3, 4, 5, 6, 7, 8]))
	assert_true(NdsArchive.spans(data).is_empty())


func test_truncated_swav_script_and_text_braces_do_not_crash_or_loop() -> void:
	assert_eq(NdsSoundWave.decode(PackedByteArray([0, 1])).size(), 0)
	assert_not_null(NdsSoundWave.decode(PackedByteArray([2, 0, 0x22, 0x56, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])).stream)
	var script := NdsScript.new(PackedStringArray(["cmd:h*"]))
	var values := PackedInt32Array()
	assert_eq(script.operands(PackedByteArray([1]), 0, 0, values), -1)
	assert_eq(Gen4Text.filled("hi {STRVAR_1 0,0", {0: "x"}), "hi {STRVAR_1 0,0")
	assert_eq(Gen4Text.plain("a}b{tag}c"), "a}bc")
	assert_true(GbaRl.decompress(PackedByteArray([0x30, 4, 0, 0, 3, 1, 2]), 0).is_empty())
