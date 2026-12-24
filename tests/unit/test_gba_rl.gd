extends GutTest


func test_runs_and_copies_unpack_to_the_size_the_header_gives() -> void:
	assert_eq(GbaRl.decompress(PackedByteArray([0xAA, 0x30, 8, 0, 0, 0x82, 7, 2, 1, 2, 3]), 1), PackedByteArray([7, 7, 7, 7, 7, 1, 2, 3]))
	assert_eq(GbaRl.decompress(PackedByteArray([0x30, 2, 0, 0, 0x80, 9]), 0), PackedByteArray([9, 9]), "A run goes no further than the size.")


func test_what_is_not_packed_so_gives_nothing() -> void:
	assert_eq(GbaRl.decompress(PackedByteArray([0x10, 2, 0, 0, 0x80, 9]), 0), PackedByteArray(), "Another packing.")
	assert_eq(GbaRl.decompress(PackedByteArray([0x30, 9, 0, 0, 0x80, 9]), 0), PackedByteArray(), "It ends too soon.")
	assert_eq(GbaRl.decompress(PackedByteArray([0x30, 9, 0, 0, 0x86, 9]), 0, 8), PackedByteArray(), "It is too large.")
