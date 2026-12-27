class_name Gen5MailboxView
extends Gen4HeartGoldMailboxView
## The PC's mailbox of Generation 5 (`mail_mailbox_main.c`), laid out as HeartGold's was.

const LETTERS: StringName = &"mail_gra"
const FIRST: int = 37
const BANKS: Dictionary[StringName, int] = {Gen5Layout.FIRST: 59, Gen5Layout.SECOND: 70}
const INKS: Array[Vector2i] = [Vector2i(5, 6), Vector2i(7, 8)]
const PAPER: int = 4
const HEADING := Rect2i(1, 1, 13, 2)
const BAR_ROW: int = 4
const PRIORITY: int = 1
const PLACES_ON_BAR: Dictionary[Gen5TouchBar.Round, Vector2i] = {
	Gen5TouchBar.Round.LEFT: Vector2i(8, 168), Gen5TouchBar.Round.RIGHT: Vector2i(32, 168), Gen5TouchBar.Round.CLOSE: Vector2i(188, 168),
	Gen5TouchBar.Round.RETURN: Vector2i(224, 168),
}
const LINES: Array[Rect2i] = [Rect2i(3, 3, 26, 4), Rect2i(3, 8, 26, 4), Rect2i(3, 13, 26, 4)]
const STAMP := Rect2i(8, 19, 11, 2)
const AUTHOR := Rect2i(21, 19, 8, 2)
const PICTURE_ROW: int = 4

var bar: Gen5TouchBar


func _set_up() -> void:
	archive = LETTERS
	paper = LETTERS
	first = FIRST
	bank = BANKS[Gen5Layout.family(_data.id)]
	inks = INKS


func _name_back() -> Image:
	var pixels := PackedByteArray()
	pixels.resize(NAME.get_area() * Nds2d.TILE_PIXELS)
	pixels.fill(PAPER)
	return Nds2d.tiles_to_image(pixels, NAME.size.x)


func _make_parts() -> void:
	bar = Gen5TouchBar.new(_bottom, _data, BAR_ROW, PLACES_ON_BAR, PRIORITY)
	var cells: Gen4Cells = Gen4Cells.open(_files, archive, first + Member.SPRITE_TILES, first + Member.CELLS, first + Member.ANIMS)
	var cursor: Gen4Sprite = _bottom.sprite(cells, ON_NAME, SPOTS[Part.CURSOR], PRIORITY, 1)
	cursor.speed = Gen4Sprite.SPEED
	_parts = [bar.sprite_of(Gen5TouchBar.Round.LEFT), bar.sprite_of(Gen5TouchBar.Round.RIGHT), cursor, bar.sprite_of(Gen5TouchBar.Round.RETURN)]


func _write_labels() -> void:
	_write_title(HEADING, Gen5Font.colours_of(_data, Gen5Font.Colours.TALK))


func _font() -> Gen4Font:
	return Gen5Font.of(_data)


func _name_font() -> Gen4Font:
	return Gen5Font.of(_data)


func letter_in(slot: int) -> Gen4Mail:
	return Gen5Mail.open(Gen4Mail.box(_state)[slot])


func _draw_numbers(_page: int) -> void:
	pass


func name_leave(_text: Text) -> void:
	pass


func fade_names(faded: bool) -> void:
	super(faded)
	_fade_bar(faded)


func _fade_bar(faded: bool) -> void:
	for button: Gen5TouchBar.Round in [Gen5TouchBar.Round.CLOSE, Gen5TouchBar.Round.RETURN] as Array[Gen5TouchBar.Round]:
		bar.sprite_of(button).parts = FADED if faded else Gen4Palette.SOLID


func close_letter() -> void:
	super()
	bar.enable(Gen5TouchBar.Round.CLOSE, true)


func _write_letter(letter: Gen4Mail) -> void:
	_fade_bar(false)
	bar.enable(Gen5TouchBar.Round.CLOSE, false)
	Gen5Sentence.load_colours(_data, _top.sprite_colours, PICTURE_ROW)
	for index: int in LINES.size():
		if not letter.sentences[index].empty():
			_letter.append_array((letter.sentences[index] as Gen5Sentence).draw(_data, _top, _paper_window(LINES[index]), PICTURE_ROW, 0))
	if letter.forms != 0:
		_letter.append_array((letter as Gen5Mail).stamp().draw(_data, _top, _paper_window(STAMP), PICTURE_ROW, 0))
	_paper_window(AUTHOR).write(_font(), letter.writer, 0, 2)
