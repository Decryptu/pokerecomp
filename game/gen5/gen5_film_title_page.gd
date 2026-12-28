class_name Gen5FilmTitlePage
extends Gen5StoryPage

## What comes before a film of Pokéstar Studios (`pokestar_count.c`): the leader counts down, then the title and its line.

const ART: StringName = &"pkwd_count"
const MIDDLE := Vector2i(128, 96)
const LEADER_SCROLLS: Array[Vector2i] = [Vector2i.ZERO, Vector2i(256, 0), Vector2i(0, 192)]
const GLASS := Vector2i(8, 6) ## The turning hand's sixteenths and those of what is under it.
const LOOKS: Array[int] = [
	0, 11, 11, 1, 1, 1, 1, 2, 2, 2, 2, 3, 3, 3, 3, 4, 4, 4, 5, 5, 5, 6, 6, 6, 7, 7, 7, 7, 8, 8, 8, 9, 9, 9, 9, 10, 10, 10, 10, 12, 0,
]
const LOOK_COLOURS: int = 0x24
const LOOK_TILES: int = 0x32
const LOOK_MAPS: Array[int] = [0x40, 0x41, 0x43, 0x44, 0x45, 0x46, 0x47, 0x48, 0x49, 0x4A, 0x4B, 0x4C, 0x4D]
const LINES: int = 177 ## Of the bank of titles: one a film for a boy, then for a girl.
const TITLE_AREA := Rect2i(3, 15, 26, 2)
const LINE_AREA := Rect2i(3, 18, 26, 4)
const PACE: float = 2.0 ## Of the sprites: frames to a step.
const SHORT: int = 60
const LONG: int = 180
const DARKENS: int = 20 ## Steps, two frames each.

var _film: int
var _girl: bool
var _star: String


func _init(game_data: GameData, film: int, girl: bool, star: String) -> void: ## [param star]: the name of the species that plays it.
	super(game_data)
	_film = film
	_girl = girl
	_star = star


func _tell() -> void:
	top.colours.load(files, ART, 1)
	for screen: Gen4Surface in [top, bottom]:
		screen.colours.set_colour(0, Color.BLACK)
	paint(top, 3, ART, 9, 20)
	top.layer(2).resize(64, 64)
	paint(top, 2, ART, 10, 21)
	fade(DARK, 0)
	await _count_down()
	await wait(SHORT)
	await _show_numbers()
	await wait(SHORT)
	_put_title()
	fade(DARK, 0, DARKENS)
	await shaded()
	await wait(LONG)
	fade(0, DARK, DARKENS)
	await shaded()
	finish()


func _count_down() -> void:
	var hand: Gen4Sprite = top.sprite(Gen4Cells.open(files, ART, 11, 17, 32), 0, MIDDLE, 2)
	hand.palette = _colours(2)
	hand.parts = GLASS
	await shaded()
	hand.speed = PACE
	sound(&"SEQ_SE_SW_PKWOOD_01")
	for scroll: Vector2i in LEADER_SCROLLS:
		top.layer(2).scroll = scroll
		hand.play(0, true)
		while not hand.finished():
			await stepped
	hand.queue_free()
	top.drop(2)
	top.drop(3)


func _show_numbers() -> void:
	paint(top, 1, ART, 13, 28).palette = _colours(4)
	var cells: Gen4Cells = Gen4Cells.open(files, ART, 14, 18, 33)
	var own: Gen4Palette = _colours(5)
	var numbers: Array[Gen4Sprite] = []
	for index: int in 6:
		var number: Gen4Sprite = top.sprite(cells, index, MIDDLE, 1, 6 - index)
		number.palette = own
		number.speed = PACE
		numbers.append(number)
	sound(&"SEQ_SE_SW_PKWOOD_02")
	fade(DARK, 0, DARKENS)
	await wait(LONG)
	fade(0, DARK, DARKENS)
	await shaded()
	for number: Gen4Sprite in numbers:
		number.queue_free()
	top.drop(1)


func _put_title() -> void:
	var look: int = LOOKS[_film]
	paint(top, 3, ART, LOOK_TILES + look, LOOK_MAPS[look]).palette = _colours(LOOK_COLOURS + look)
	var texts: PackedStringArray = data.gen4_names(&"film_titles")
	_write(TITLE_AREA, texts[Gen5Studio.NAMES + 1 + _film])
	_write(LINE_AREA, line(texts, _film, _girl, _star))


static func line(texts: PackedStringArray, film: int, girl: bool, star: String) -> String:
	return Gen4Text.filled(texts[LINES + film + (Gen5Studio.NAMES if girl else 0)], {0: star})


static func gross(texts: PackedStringArray, score: int) -> String: ## In tenths of a billion.
	return Gen4Text.filled(texts[Gen5FilmListPage.Text.BILLIONS], {3: str(score / 10), 4: str(absi(score) % 10)})


func _write(area: Rect2i, text: String) -> void:
	var window: Gen5Window = Gen5Window.open(top, data, 1, area)
	window.colours(1, 2, 0)
	window.write_centred(Gen5Font.of(data), text)


func _colours(member: int) -> Gen4Palette:
	var out := Gen4Palette.new()
	out.load(files, ART, member)
	out.flush()
	return out
