extends GutTest # What a picture does as it is shown, from a species' row alone: its frames, and a script that ends at once.

const ROWS: Dictionary = {&"diamond": [28, 8, 2], &"platinum": [89, 3, 4]} ## A row's size, where its frames are, and the bytes of each.
const FRAMES: Array = [[1, 2], [0, 1], [-2, 2], [-1, 0]] ## Picture and steps; both again from the first, two times in all.


class Cartridge:
	extends GameData

	var files: Gen4Files

	func gen4_files() -> Gen4Files:
		return files


func shown(id: StringName) -> Array: # The picture of each step until it is over.
	var how: Array = ROWS[id]
	var row := PackedByteArray()
	row.resize(how[0])
	for index: int in FRAMES.size():
		row.encode_s8(how[1] + index * how[2], FRAMES[index][0])
		row[how[1] + index * how[2] + 1] = FRAMES[index][1]
	var data := Cartridge.new()
	data.id = id
	data.files = Gen4Files.from_members({Gen4PicMotion.SPECIES_DATA[id]: [row], Gen4PicMotion.SCRIPTS: [PackedInt32Array([0]).to_byte_array()]})
	var sprite := Gen4Sprite.new()
	autofree(sprite)
	sprite.palette = Gen4Palette.new(Gen4Palette.ROW)
	sprite.show_cells(Gen4Cells.pictures([PackedByteArray([1]), PackedByteArray([2])] as Array[PackedByteArray], 1, 1))
	var motion := Gen4PicMotion.new(data, 0, sprite)
	var out: Array = []
	while not motion.finished and out.size() < 40:
		out.append(sprite.sequence)
		motion.step()
	return out


func test_frames_go_round_as_often_as_the_row_says() -> void:
	assert_eq(shown(&"platinum"), [1, 1, 1, 0, 0, 1, 1, 1, 0, 0])


func test_diamond_shows_the_first_frame_once_more_after_a_loop() -> void:
	assert_eq(shown(&"diamond"), [1, 1, 1, 0, 0, 1, 1, 1, 0, 0, 1, 1, 1])
