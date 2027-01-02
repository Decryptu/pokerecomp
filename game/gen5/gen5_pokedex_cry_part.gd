class_name Gen5PokedexCryPart
extends Gen5PokedexPart
## The page with a Pokémon's cry (`zukan_detail_voice.c`): it stretches as it cries, and the wave goes by.

const FRAME := Vector3i(1, 11, 43) ## Colours, tiles and map of what is around the wave.
const FRAME_COLOURS: int = 5
const SEEN_THROUGH := Vector2i(16, 8) ## Sixteenths of it and of what is behind it.
const PLATE := Vector4i(8, 25, 31, 48) ## Colours, tiles, cells and motion of what is behind the name.
const PLATE_AT := Vector2i(128, 96)
const PLATE_ROW: int = 2
const PLATE_PARTS := Vector2i(12, 4)
const NAME_AREA := Rect2i(10, 5, 12, 4)
const NAME_INK := Vector2i(15, 2)
const PICTURE_AT := Vector2i(128, 128)
const DIGITS: Array[int] = [200, 208, 224, 232]
const DIGIT: int = 28 ## Sequences: the ten digits, the point and what follows.
const POINT := Vector2i(29, 216)
const UNIT := Vector2i(30, 240)
const TIME_Y: int = 120
const LONGEST: int = 9990 ## Thousandths of a second.
const STEP_TIME: float = 1000.0 / 30.0
const TALLEST: float = 1.1
const GROWTH: float = 0.02 ## At each step.
const TALL: int = 96
const WAVE_AREA := Rect2i(1, 2, 31, 15)
const WAVE_ROW: int = 1
const WAVE_COLOUR: int = 15
const CENTRE: int = 55
const HIGH: int = 120
const SHOWN := Vector2i(1, 239) ## The first of its columns that is seen, and where they end.
const BY: int = 4 ## Columns at each step.
const MOST: int = 960
const COLUMNS: float = 120.0 ## Of a second.
const LOUDNESS: int = 47
const OUT: int = 30 ## Vertical blanks in which the music goes, and comes back.
const IN: int = 60

var _name: Gen4Window
var _picture: Gen4Sprite
var _digits: Array[Gen4Sprite] = []
var _wave: Gen4Window
var _drawn: Image ## All of a cry's wave,
var _drawn_for := Vector2i.ZERO ## the species' and form's that it is,
var _gone: int = 0 ## how much of it has come in,
var _lasts: int = 0 ## and its thousandths of a second.
var _time: float = -1.0 ## Since it began, below 0 when none is heard.
var _way: int = 0 ## 1 as it stretches, -1 as it shrinks.


func _open() -> void:
	var top: Gen4Surface = page.top
	var bottom: Gen4Surface = page.bottom
	arrange(bottom, 3, 1, 2)
	arrange(top, 3, 1, 2)
	background(bottom, Gen5PokedexTabs.Page.CRY, 2, 3)
	background(top, Gen5PokedexTabs.Page.CRY, 1, 2)
	bottom.colours.load(page.files, Gen5PokedexScreen.ARCHIVE, page.member(FRAME.x), 0, 1, FRAME_COLOURS)
	page.put(bottom, MIDDLE, FRAME.y, FRAME.z)
	bottom.layer(MIDDLE).repaint(Rect2i(0, 0, 32, 24), 0)
	bottom.layer(MIDDLE).mix(SEEN_THROUGH.x, SEEN_THROUGH.y)
	var inks: PackedByteArray = Gen5Font.colours_of(page.data, Gen5Font.Colours.TALK)
	bottom.colours.put(inks, WAVE_ROW * Gen4Palette.ROW, Gen4Palette.ROW)
	top.colours.put(inks, 0, Gen4Palette.ROW)
	top.sprite_colours.load(page.files, Gen5PokedexScreen.ARCHIVE, page.member(PLATE.x), PLATE_ROW, 1)
	var plate: Gen4Sprite = sprite(top, page.cells(PLATE.y, PLATE.z, PLATE.w), 0, PLATE_AT, 0, 3)
	plate.row = PLATE_ROW
	plate.parts = PLATE_PARTS
	_name = page.window(top, MIDDLE, NAME_AREA, NAME_INK, 0)
	_wave = page.window(bottom, FRONT, WAVE_AREA, NAME_INK, WAVE_ROW)
	_open_time()
	change()
	page.sounds.append({"kind": "push_music", "frames": OUT})


func _open_time() -> void:
	page.bottom.sprite_colours.load(page.files, Gen5PokedexScreen.ARCHIVE, page.member(3), 0, 4)
	var cells: Gen4Cells = page.cells(13, 28, 45)
	for x: int in DIGITS:
		_digits.append(sprite(page.bottom, cells, DIGIT, Vector2i(x, TIME_Y), 0, 1))
		_digits.back().speed = 0.0
	sprite(page.bottom, cells, POINT.x, Vector2i(POINT.y, TIME_Y), 0, 1)
	sprite(page.bottom, cells, UNIT.x, Vector2i(UNIT.y, TIME_Y), 0, 1)


func settle() -> void:
	page.sounds.append({"kind": "pop_music", "in": IN})


func close() -> void:
	page.sounds.append({"kind": "stop_cry"})
	super()


func change() -> void:
	var species: int = page.species_shown()
	if _time >= 0.0:
		page.sounds.append({"kind": "stop_cry"})
	_time = -1.0
	_way = 0
	_gone = 0
	_drawn = null
	_drawn_for = Vector2i.ZERO
	_name.fill(0)
	_name.write_centred(page.font, page.data.species(species)["name"], 1)
	var still: Array = Gen5Pics.still(page.data, page.dex.shown(species))
	page.top.sprite_colours.put(still[1], 0, Gen4Palette.ROW)
	if _picture != null:
		_sprites.erase(_picture)
		Gen4Talk.drop(_picture)
	_picture = sprite(page.top, still[0], 0, PICTURE_AT)
	_wave.fill(0)
	_wave.fill_rect(Rect2i(SHOWN.x, CENTRE, SHOWN.y - SHOWN.x, 1), WAVE_COLOUR)
	_show_time(0)


func heed(pad: Gen4Pad) -> void:
	var pen: bool = pad.touched_in(Rect2i(0, 0, 256, 168))
	if not pen and not pad.hit(PokeButton.A):
		return
	Gen5PokedexScreen.by_pen = pen
	var shown: Dictionary = page.dex.shown(page.species_shown())
	page.sounds.append({"kind": "cry", "species": int(shown["species"]), "form": int(shown["form"])})
	if _drawn_for != Vector2i(int(shown["species"]), int(shown["form"])):
		_draw(int(shown["species"]), int(shown["form"]))
	_gone = 0
	_time = 0.0
	_stretch(1.0)
	_way = 1


func _draw(species: int, form: int) -> void:
	_drawn_for = Vector2i(species, form)
	var stored: PackedByteArray = NdsSoundArchive.new(page.files.member).wave_bytes(Gen5AudioCries.wave_of(page.family, species, form))
	if stored.size() <= NdsSoundWave.HEADER:
		return
	var count: int = stored.size() - NdsSoundWave.HEADER
	var rate: int = stored.decode_u16(2)
	if rate <= 0:
		return
	var loud: int = LOUDNESS * Gen5AudioCries.volume_of(page.files, species)
	var wide: int = mini(ceili(count * COLUMNS / rate), MOST)
	_lasts = int(count * 1000.0 / rate + 0.5)
	_drawn = Image.create_empty(wide, HIGH, false, Image.FORMAT_R8)
	var at: int = 0
	for column: int in wide:
		var until: int = mini(int((column + 1) * rate / COLUMNS), count)
		var most := Vector2i(500, -500)
		while at < until:
			var sample: int = stored.decode_s8(NdsSoundWave.HEADER + at) * loud / 128 / 128
			most = Vector2i(mini(most.x, sample), maxi(most.y, sample))
			at += 1
		at += 1
		if most.x <= most.y:
			most = most.clampi(-CENTRE, CENTRE)
			_drawn.fill_rect(Rect2i(column, CENTRE - most.y, 1, most.y - most.x + 1), Color8(WAVE_COLOUR, 0, 0))


func step() -> void:
	super()
	_move_wave()
	_move_picture()
	if _time >= 0.0:
		_time += STEP_TIME
		if _time >= mini(_lasts, LONGEST):
			_time = -1.0
			_way = -1
		_show_time(int(_time) if _time >= 0.0 else mini(_lasts, LONGEST))


func _move_wave() -> void:
	var moved: Image = _wave.pixels.get_region(Rect2i(SHOWN.x + BY, 0, SHOWN.y - SHOWN.x - BY, HIGH))
	_wave.fill(0)
	_wave.pixels.blit_rect(moved, Rect2i(Vector2i.ZERO, moved.get_size()), Vector2i(SHOWN.x, 0))
	var left: int = 0 if _drawn == null else clampi(_drawn.get_width() - _gone, 0, BY)
	if left > 0:
		_wave.pixels.blit_rect(_drawn, Rect2i(_gone, 0, left, HIGH), Vector2i(SHOWN.y - BY, 0))
		_gone += left
	_wave.fill_rect(Rect2i(SHOWN.y - BY + left, CENTRE, BY - left, 1), WAVE_COLOUR)


func _move_picture() -> void:
	if _way == 0:
		return
	var tall: float = clampf(_picture.enlarged.y + GROWTH * _way, 1.0, TALLEST)
	_stretch(tall)
	if tall == 1.0:
		_way = 0


func _stretch(tall: float) -> void: ## Its feet stay where they are.
	_picture.enlarged = Vector2(1.0, tall)
	_picture.position.y = PICTURE_AT.y - int((tall - 1.0) * TALL / 2.0)


func _show_time(thousandths: int) -> void:
	var hundredths: int = thousandths / 10 + int(thousandths % 10 >= 5)
	for index: int in _digits.size():
		_digits[index].set_frame(hundredths / int(pow(10, _digits.size() - 1 - index)) % 10)
