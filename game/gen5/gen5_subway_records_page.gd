class_name Gen5SubwayRecordsPage
extends Gen5StoryPage
## The Battle Subway's list of leaders (`bsubway_records.c`). They came from Nintendo's servers, without which nobody is in it.

const ARCHIVE: StringName = &"bsubway_records"
const TEXTS: Dictionary[StringName, int] = {Gen5Layout.FIRST: 57, Gen5Layout.SECOND: 68}
const LABELS: Dictionary[int, Rect2i] = {0: Rect2i(2, 1, 24, 2), 3: Rect2i(2, 8, 10, 2), 6: Rect2i(2, 16, 16, 2)} ## By text.
const INKS := Vector2i(15, 14)
const BAR_COLOURS: int = 14
const BAR_ROW: int = 11
const CURSOR_AT := Vector2i(64, 16)
const BUTTONS: Dictionary = {Gen5TouchBar.Round.RIGHT: Vector2i(32, 168), Gen5TouchBar.Round.RETURN: Vector2i(224, 168)}


func _tell() -> void:
	bottom.colours.load(files, ARCHIVE, 2)
	paint(bottom, 2, ARCHIVE, 1, 0, 3)
	Gen5Common.load_bar(bottom, data, 1, BAR_COLOURS)
	bottom.set_priority(1, 2)
	top.colours.load(files, ARCHIVE, 6)
	paint(top, 1, ARCHIVE, 5, 4)
	var texts: PackedStringArray = data.gen4_text(TEXTS[Gen5Layout.family(data.id)])
	for text: int in LABELS:
		var window: Gen4Window = top.window(0, LABELS[text], 1)
		window.colours(INKS.x, INKS.y, 0)
		window.write(Gen5Font.of(data), texts[text])
	bottom.sprite_colours.load(files, ARCHIVE, 10)
	bottom.sprite(Gen4Cells.open(files, ARCHIVE, 7, 8, 9), 0, CURSOR_AT)
	var bar := Gen5TouchBar.new(bottom, data, BAR_ROW, BUTTONS)
	bar.apart = [Gen5TouchBar.Round.RIGHT]
	shade(DARK, 0, 0)
	await shaded()
	while bar.step(pad) != Gen5TouchBar.Round.RETURN:
		if bar.heard != &"":
			sound(bar.heard)
		await stepped
	leave({}, DARK, LEVELS / 2)
