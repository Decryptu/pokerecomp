extends GutTest

## The Nintendo DS picture files and the software side of a [Gen4Surface], on bytes built here.


func _characters(mapping: int, pixels: PackedByteArray) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(0x30)
	out.encode_u16(0x18, 0xFFFF)
	out.encode_u16(0x1A, 0xFFFF)
	out.encode_u32(0x1C, 3)
	out.encode_u32(0x20, mapping)
	out.encode_u32(0x28, pixels.size())
	return out + pixels


func _tile(value: int) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(32)
	out.fill(value << 4 | value)
	return out


func test_a_colour_spreads_its_five_bits_over_eight() -> void:
	assert_eq(Nds2d.rgba(0x7FFF), 0xFFFFFFFF)
	assert_eq(Nds2d.rgba(0x001F), 0xFF0000FF)
	assert_eq(Nds2d.rgba(0x4210), 0xFF848484)


func test_cells_that_share_no_characters_begin_at_their_own() -> void:
	var file := PackedByteArray()
	file.resize(0x18 + 0x18 + 2 * 8 + 2 * 6 + 8 + 2 * 8)
	file.encode_u16(0x18, 2)
	file.encode_u32(0x1C, 0x18)
	file.encode_u32(0x24, 0x18 + 2 * 8 + 2 * 6)
	for index: int in 2:
		file.encode_u16(0x30 + index * 8, 1)
		file.encode_u32(0x34 + index * 8, index * 6)
		file.encode_u16(0x40 + index * 6, 0xF8)
		file.encode_u16(0x42 + index * 6, 0x1F8)
	var table: int = 0x4C
	file.encode_u32(table + 4, 8)
	file.encode_u32(table + 8 + 8, 64)
	file.encode_u32(table + 8 + 12, 32)
	assert_eq(Nds2d.cells(file)["sources"], PackedInt32Array([0, 64]))
	var cells: Gen4Cells = Gen4Cells.from_bytes(_characters(0x100010, _tile(1) + _tile(2) + _tile(3) + _tile(4)), file, PackedByteArray())
	assert_eq(cells.image(0).get_data()[0], 1, "the first cell's tile 0")
	assert_eq(cells.image(1).get_data()[0], 3, "the second's tile 0 is 64 bytes on")


func test_a_cell_takes_its_tiles_in_the_mapping_the_file_names() -> void:
	var cell := PackedByteArray()
	cell.resize(0x38 + 6)
	cell.encode_u16(0x18, 1)
	cell.encode_u32(0x1C, 0x18)
	cell.encode_u32(0x20, 1)
	cell.encode_u16(0x30, 1)
	cell.encode_u16(0x38, 0xF8)
	cell.encode_u16(0x3A, 0x1F8)
	cell.encode_u16(0x3C, 1 | 2 << 12)
	var cells: Gen4Cells = Gen4Cells.from_bytes(_characters(0x100010, _tile(1) + _tile(2) + _tile(3) + _tile(4)), cell, PackedByteArray())
	assert_eq(cells.offset(0), Vector2i(-8, -8))
	assert_eq(cells.image(0).get_data()[0], 2 * 16 + 3, "tile 1 counts two tiles with a 64 KB mapping")


func test_a_sequence_goes_back_to_its_loop_frame_or_stops() -> void:
	var sprite := Gen4Sprite.new()
	var cells: Gen4Cells = Gen4Cells.picture(PackedByteArray([1]), 1, 1)
	var frames: Array = [{"cell": 0, "time": 2}, {"cell": 0, "time": 2}, {"cell": 0, "time": 2}]
	cells.sequences = [{"mode": Gen4Sprite.FORWARD_LOOP, "loop": 1, "frames": frames}, {"mode": Gen4Sprite.FORWARD, "loop": 0, "frames": frames}]
	sprite.show_cells(cells, 0)
	sprite.advance(4)
	assert_eq(sprite.frame, 2)
	sprite.advance(2)
	assert_eq(sprite.frame, 1)
	sprite.play(1)
	sprite.advance(6)
	assert_eq([sprite.frame, sprite.finished()], [2, true])
	sprite.free()


func test_a_surface_puts_priorities_flips_and_windows_in_order() -> void:
	var surface := Gen4Surface.new()
	for index: int in 32:
		surface.colours.set_colour(index, Color8(index * 8, 0, 0))
	var tiles: PackedByteArray = Nds2d.nibbles(_tile(0) + PackedByteArray([0x01, 0, 0, 0]) + _tile(0).slice(4))
	for number: int in [0, 3]:
		surface.layer(number).put_tiles(tiles)
	surface.layer(3).put_entry(0, 0, 1 | Nds2d.FLIP_X | 1 << 12)
	surface.layer(0).put_entry(1, 0, 1)
	var window: Gen4Window = surface.window(3, Rect2i(1, 0, 1, 1), 0)
	window.fill(5)
	var shown: Image = surface.picture()
	assert_eq(shown.get_pixel(7, 0), Color8(17 * 8, 0, 0))
	assert_eq(shown.get_pixel(8, 0), Color8(8, 0, 0), "background 0 is over the window of background 3")
	assert_eq(shown.get_pixel(9, 0), Color8(40, 0, 0))
	surface.layer(0).scroll = Vector2i(8, 0)
	surface.brightness = -16
	assert_eq(surface.picture().get_pixel(0, 0), Color8(0, 0, 0))
	surface.free()


func test_the_printer_stops_where_the_text_asks_and_goes_on_at_a_press() -> void:
	var file := PackedByteArray()
	file.resize(16 + 0x200 * 17)
	file.encode_u32(0, 16)
	file.encode_u32(4, 16 + 0x200 * 16)
	file.encode_u32(8, 0x200)
	file[14] = 1
	file[15] = 1
	for index: int in 0x200:
		file[16 + 0x200 * 16 + index] = 6
	var font: Gen4Font = Gen4Font.parse(file)
	assert_eq(font.text_width("ab{COLOR 1}c\nd"), 18)
	assert_eq(font.row_width("ab{CURSOR_X 96} 100"), 96 - 12 + 24, "a second column counts from where it begins")
	var window := Gen4Window.new(Vector2i(4, 4))
	var printer := Gen4Printer.new(window, font, "ab\rc")
	var pad := Gen4Pad.new()
	for step: int in 4:
		printer.step(pad.step([], []))
	assert_true(printer.waiting())
	assert_false(printer.done)
	printer.step(pad.step([PokeButton.A], [PokeButton.A]))
	assert_true(printer.pressed)
	for step: int in 5:
		printer.step(pad.step([], []))
	assert_true(printer.done)
	window.free()
