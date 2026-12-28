class_name Gen5MusicalPhotoPage
extends Gen5StoryPage

## The photo of a Musical's end (`mus_shot_photo.c`, `mus_shot_info.c`), with the best in front. Answers `keep`: whether it is to be hung in the theater.

enum Ground { MESSAGES, BAR = 2, PATTERN } ## Of the lower screen,
enum Upper { WORDS = 1, CURTAIN } ## and of the upper one.
enum Text { DATE, KEEP = 3, YES, NO }
const TEXTS: Dictionary[StringName, int] = {Gen5Layout.FIRST: 78, Gen5Layout.SECOND: 99}
const ART: StringName = &"musical_shot"
const PATTERN := Vector3i(4, 7, 12) ## Colours, characters and map.
const BAR_ROW: int = 9
const RETURN_AT := Vector2i(232, 168)
const SCROLL: int = 128
const CURTAIN_UP: int = 224
const FIRST_X: int = 160
const APART: int = 64
const STANDS_Y: float = 155.0
const FIRST_DEPTH: float = 80.0
const DEPTHS_APART: float = 30.0
const LEAP: float = 35.0 ## Of the best.
const LIGHT_Y: float = 128.0
const LIGHT_ON_BEST: float = 88.0
const TITLE := Rect2i(1, 1, 30, 2)
const TITLE_INKS := Vector2i(15, 2)
const DATE := Rect2i(24, 22, 8, 2)
const DATE_INKS := Vector2i(3, 11)
const MESSAGE := Rect2i(1, 1, 30, 4)
const INKS := Vector2i(1, 2)
const PAPER: int = 15
const MENU_AT := Vector2i(24, 6)
const MENU_WIDE: int = 8
const FADE: int = 3

var _keep: bool
var _speed: int
var _texts: PackedStringArray
var _scenery: Gen5View


func _init(game_data: GameData, row: Dictionary, text_speed: int) -> void: ## [param row] is `Gen5ScriptMusical`'s.
	super(game_data)
	var photo: Dictionary = row["photo"]
	_keep = row["keep"]
	_speed = text_speed
	_texts = data.gen4_text(TEXTS[Gen5Layout.family(data.id)])
	top.backdrop = false
	_scenery = Gen5MusicalPage.scenery(top, files, int(photo["program"]))
	_scenery.pace = 0
	_scenery.see_from(Gen5MusicalCast.eye(SCROLL))
	Gen5MusicalPage.hang_curtain(self).scroll = Vector2i(0, CURTAIN_UP)
	_pose(photo["performers"], photo["tops"])
	_write(Upper.WORDS, TITLE, photo["title"], Gen5Font.of(data), TITLE_INKS)
	var date: Array = photo["date"]
	_write(Upper.WORDS, DATE, Gen4Text.filled(_texts[Text.DATE], {0: "%02d" % (int(date[0]) % 100), 1: "%02d" % int(date[1]), 2: "%02d" % int(date[2])}),
		Gen5Font.of(data, Gen5Font.NUMBERS), DATE_INKS)
	bottom.colours.load(files, ART, PATTERN.x)
	paint(bottom, Ground.PATTERN, ART, PATTERN.y, PATTERN.z)


func _pose(rows: Array, best: Array) -> void:
	var cast := Gen5MusicalCast.new(top, data, rows)
	var lights: Array[Vector3] = []
	var front: Array = range(rows.size()).filter(func(place: int) -> bool: return place not in best) + best
	for place: int in rows.size():
		var who: Gen5MusicalPerformer = cast.performers[place]
		who.at = Vector3(FIRST_X + place * APART, STANDS_Y, FIRST_DEPTH + front.find(place) * DEPTHS_APART)
		who.dressed = true
		who.hop(LEAP if place in best else 0.0)
		lights.append(Vector3(who.at.x, LIGHT_ON_BEST if place in best else LIGHT_Y, 0.0))
	cast.show(SCROLL)
	var dark := Gen5MusicalLights.new(files)
	top.add_child(dark)
	dark.show_spots(lights, SCROLL)


func _write(number: int, area: Rect2i, text: String, font: Gen4Font, inks: Vector2i) -> void:
	var window: Gen5Window = Gen5Window.open(top, data, number, area)
	window.colours(inks.x, inks.y, 0)
	window.write(font, text, 0, 0)


func step(now: Gen4Pad) -> void:
	super(now)
	bottom.layer(Ground.PATTERN).scroll += Vector2i(1, -1)
	_scenery.step()


func _tell() -> void:
	fade(DARK, 0, FADE)
	if _keep:
		sound(&"SEQ_SE_MSCL_14")
		await shaded()
		result = {"keep": await _asks()}
	else:
		Gen5Common.load_bar(bottom, data, Ground.BAR, BAR_ROW)
		var bar := Gen5TouchBar.new(bottom, data, 0, {Gen5TouchBar.Round.RETURN: RETURN_AT})
		await shaded()
		while bar.step(pad) != Gen5TouchBar.Round.RETURN:
			if bar.heard != &"":
				sound(bar.heard)
			await stepped
	fade(0, DARK, FADE)
	await shaded()
	finish(result)


func _asks() -> bool:
	var window: Gen5Window = Gen5Window.open(bottom, data, Ground.MESSAGES, MESSAGE)
	window.dress_up(data, Gen5Window.Edge.SYSTEM)
	window.colours(INKS.x, INKS.y, PAPER)
	window.fill(PAPER)
	await read_out(window, _texts[Text.KEEP], _speed)
	var rows: Array = [Text.YES, Text.NO].map(func(answer: Text) -> Array: return [_texts[answer], answer, Gen5Buttons.INK, false])
	return await chosen_from(Gen5Buttons.new(bottom, data, Ground.MESSAGES, rows, MENU_AT, MENU_WIDE, true)) == Text.YES
