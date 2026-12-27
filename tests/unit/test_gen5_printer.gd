extends GutTest

## The print stream's pace and breaks, and what a font file's maps lead to, on a made-up font.

const CELL: int = 3 + 16 ## An eight by eight cell of two bits a pixel.


func _font() -> Gen4Font: ## Glyph 0 for "?", then "A" to "C" six pixels wide.
	var file := PackedByteArray()
	file.resize(0x30)
	file[0x19] = 8
	file.encode_u32(0x20, 0x30)
	file.encode_u32(0x2C, 16 + CELL * 4)
	file.append_array([8, 8, CELL, 0, 0, 8, 2, 0])
	for glyph: int in 4:
		file.append_array([1, 5, 6])
		for byte: int in CELL - 3:
			file.append(0x55)
	file.encode_u32(0x28, file.size())
	var second: int = file.size() + 14
	file.append_array([0x41, 0, 0x43, 0, 0, 0, 0, 0, second, 0, 0, 0, 1, 0])
	file.append_array([0x3F, 0, 0x3F, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0])
	return Gen5Font.parse(file)


func _printer(text: String, speed: int = 1) -> Gen5Printer:
	var window: Gen4Window = autofree(Gen4Window.new(Vector2i(6, 4)))
	window.fill(15)
	var out := Gen5Printer.new(window, _font(), text)
	out.speed = speed
	return out


func _steps(printer: Gen5Printer, held: Array[int] = []) -> int:
	var pad := Gen4Pad.new()
	var count: int = 0
	var fresh: Array[int] = held
	while not printer.done and not printer.waiting() and count < 200:
		printer.step(pad.step(held, fresh))
		fresh = []
		count += 1
	return count


func test_a_font_finds_its_letters_through_its_maps() -> void:
	var font: Gen4Font = _font()
	assert_eq([font.glyph_of("?"), font.glyph_of("A"), font.glyph_of("C"), font.glyph_of("Z")], [0, 1, 3, 0])
	assert_eq(font.text_width("AB\nABC"), 18)
	assert_eq((font.glyph("A")[0] as Image).get_size(), Vector2i(6, 8), "the room on the left is part of the picture")


func test_each_speed_has_its_pace() -> void:
	assert_eq(_steps(_printer("AAAA", 0)), 13, "three steps between letters")
	assert_eq(_steps(_printer("AAAA", 1)), 7)
	assert_eq(_steps(_printer("AAAA", 2)), 2, "two letters a step")


func test_a_held_button_hurries_it() -> void:
	assert_eq(_steps(_printer("AAAA", 0), [PokeButton.A] as Array[int]), 2)


func test_a_break_scrolls_or_empties_and_swallows_a_new_line() -> void:
	var pad := Gen4Pad.new()
	for row: Array in [["A\f\nB", 16], ["A\r\nB", 0]]:
		var printer: Gen5Printer = _printer(row[0])
		_steps(printer)
		assert_true(printer.waiting())
		printer.step(pad.step([PokeButton.A] as Array[int], [PokeButton.A] as Array[int]))
		assert_true(printer.pressed)
		_steps(printer)
		assert_eq(printer.window.pixels.get_pixel(3, int(row[1]) + 2).r8, 1, "the next letter is where the break leaves the pen")


func test_an_instant_text_has_no_stops() -> void:
	var printer: Gen5Printer = _printer("A\f\nB")
	printer.finish()
	assert_true(printer.done)
	assert_eq(printer.window.pixels.get_pixel(3, 18).r8, 1)


func test_a_scripts_window_goes_where_the_speaker_is_not() -> void:
	assert_eq(Gen5Talk.tail_end(Gen5Talk.Place.AUTO, Vector2(128, 40)), Vector3(8, 12, -8))
	assert_eq(Gen5Talk.tail_end(Gen5Talk.Place.TOP, Vector2(20, 120)), Vector3(0, 12, -8))
