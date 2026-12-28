class_name Gen5StarterPage
extends Gen5StoryPage
## The choice of the first Pokémon (`psel.c`): the box opens on the screen under the pen, and one of its three Poké Balls is
## taken with the pad or the pen while the Pokémon in them stand on the other. The first pair has the box's letter to read
## before. The result's `choice` is 0 for Snivy, 1 for Tepig and 2 for Oshawott. Counts are in sixtieths of a second, two to a
## frame of the models.

enum Text { GRASS, CHOOSE, SURE, THIS, YES, NO, LETTER }
enum Zoom { FROM, TO, TAKEN, OVER, FADE }

const ARCHIVE: StringName = &"psel"
const LIGHTS: Array[Vector3] = [Vector3(0, -Gen5View.LIGHT, 0), Vector3(0, Gen5View.LIGHT, 0), Vector3(0, -Gen5View.LIGHT, 0), Vector3(0, -Gen5View.LIGHT, 0)]
const LIGHT: Vector3 = Vector3.ONE * 16.0 / 31.0
const ROWS: Dictionary[StringName, Dictionary] = {
	Gen5Layout.FIRST: {
		"bank": 1430, "texts": [18, 19, 20, 21, 22, 23, 12], "view": 20.0, "box": [34, [35]], "path": 36, "ball": [37, [38, 39]], "intro": 78,
		"places": [Vector3(-12.5, 29, 3.6), Vector3(0, 29, -7), Vector3(12.5, 29, 3.6)], "cursor": [Vector2i(66, 39), Vector2i(128, 13), Vector2i(189, 39)],
		"touch": [Vector3i(66, 96, 32), Vector3i(128, 66, 26), Vector3i(189, 96, 32)],
		"zoom": [[80, 98, 140, 258, 200], [100, 118, 260, 378, 320], [120, 138, 380, 498, 440]],
	},
	Gen5Layout.SECOND: {
		"bank": 1169, "texts": [37, 38, 39, 40, 41, 42], "view": 4.0, "box": [34, [35, 36, 37]], "path": 38, "ball": [39, [40, 41]], "intro": 278,
		"places": [Vector3(-4.4, 28.3, 13.6), Vector3(0, 28.3, 13.6), Vector3(4.4, 28.3, 13.6)], "cursor": [Vector2i(42, 29), Vector2i(128, 29), Vector2i(211, 29)],
		"touch": [Vector3i(60, 90, 27), Vector3i(128, 90, 27), Vector3i(200, 90, 27)],
		"zoom": [[340, 358, 440, 558, 500], [360, 378, 560, 678, 620], [380, 398, 680, 798, 740]],
	},
}
const LETTER_BOX: Array = [29, [30, 31, 32]]
const LETTER_PATH: int = 33
const LETTER_BAND := Rect2(0, 32, 256, 128)
const LETTER_AREA := Rect2i(4, 5, 24, 14)
const LETTER_OPEN: int = 134 ## The letter comes over the box, which goes on once it is read.
const LETTER_STOP: int = 138
const LETTER_SOUND: int = 180
const LETTER_ENDS: int = 199
const LETTER_LAST: int = 258
const BOX_OPENS: StringName = &"SEQ_SE_SDEMO_01" ## The first pair's.
const BALLS_SEEN: StringName = &"SEQ_SE_SDEMO_02"
const FLASH: int = 160 ## The sequels' box opens, its balls are there and the last bell sounds.
const BALLS: int = 162
const LAST_BELL: int = 202
const WAITS: int = 16 ## Before anything moves.
const HALF: int = 8 ## Sixteenths of the band and of what is behind it.
const BAND := Rect2(0, 136, 256, 48)
const TEXT_LAYER: int = 1
const TEXT_AREA := Rect2i(1, 19, 30, 2)
const NAME_LAYER: int = 3
const NAME_AREA := Rect2i(1, 18, 30, 4)
const FRONT_LAYER: int = 2 ## The other screen's nearer background.
const BACK_LAYER: int = 1
const VIEW_PRIORITY: int = 2
const BUTTON := Vector2i(9, 21)
const BUTTON_WIDE: int = 14
const MENU := Vector2i(32, 17)
const MENU_WIDE: int = 9
const NONE: int = Gen5StarterMons.NONE

var _row: Dictionary
var _texts: PackedStringArray
var _main: Gen4Surface ## With the box.
var _other: Gen4Surface
var _view: Gen5View
var _box: Gen4ModelBody
var _balls: Array[Gen4ModelBody] = []
var _mons: Gen5StarterMons
var _cursor: Gen4Sprite
var _band: Gen5Shadow
var _name_band: Gen5Shadow
var _words: Gen5Window
var _name: Gen5Window
var _printer: Gen5Printer
var _choice: int = NONE
var _by_pen: bool = true
var _lit: int = NONE ## The ball that moves.
var _ball_frame: int = 0
var _zoom: Array ## A ball's times on the camera's path.
var _camera: int = 0


func _init(game_data: GameData) -> void:
	super(game_data)
	_row = ROWS[Gen5Layout.family(data.id)]
	_texts = data.gen4_text(int(_row["bank"]))


func _open(main: Gen4Surface, other: Gen4Surface, box: Array, path: int, half_view: float) -> void:
	for surface: Gen4Surface in [top, bottom]:
		surface.clear()
	_main = main
	_other = other
	_view = Gen5View.over(main, VIEW_PRIORITY, half_view)
	_view.light(LIGHTS, [LIGHT, LIGHT, LIGHT, LIGHT])
	_view.still = true
	_view.pace = 0
	_view.follow(files.unpacked(ARCHIVE, path))
	_box = _view.add(files, ARCHIVE, box[0], Array(box[1], TYPE_INT, &"", null))
	_band = Gen5Shadow.over(main, 1, BAND)
	_words = Gen5Window.open(main, data, TEXT_LAYER, TEXT_AREA)
	main.set_priority(TEXT_LAYER, 0)


func _open_choice() -> void:
	_open(bottom, top, _row["box"], _row["path"], _row["view"])
	for at: Vector3 in _row["places"]:
		_balls.append(_view.add(files, ARCHIVE, _row["ball"][0], Array(_row["ball"][1], TYPE_INT, &"", null), at))
	_other.colours.load(files, ARCHIVE, 7)
	_paint_other(0, 16, 19, 3)
	_paint_other(BACK_LAYER, 16, 20, 2)
	_name_band = Gen5Shadow.over(_other, 1, BAND, HALF)
	_name = Gen5Window.open(_other, data, NAME_LAYER, NAME_AREA)
	_other.set_priority(NAME_LAYER, 0)
	_mons = Gen5StarterMons.new(_other, data)
	_show_name(false)
	_main.sprite_colours.load(files, ARCHIVE, 11, 0, 1)
	_cursor = _main.sprite(Gen4Cells.open(files, ARCHIVE, 17, 24, 28), 0, _row["cursor"][1], VIEW_PRIORITY)
	_cursor.speed = Gen5View.FRAMES
	_cursor.visible = false


func _paint_other(number: int, tiles: int, map: int, priority: int) -> void:
	paint(_other, number, ARCHIVE, tiles, map, priority)


func step(now: Gen4Pad) -> void:
	super(now)
	if _mons != null:
		_mons.step(Gen5View.FRAMES)
		if _mons.arrived:
			_show_name(true)
	if _lit != NONE:
		Gen5View.pose(_balls[_lit], _ball_frame)
		_ball_frame += 1
	if _view != null:
		_view.step()


func _tell() -> void:
	if (_row["texts"] as Array).size() > Text.LETTER:
		await _read_letter()
		await _open_box_at_once()
	else:
		await _open_box()
	await _say(Text.CHOOSE)
	_mons.appear()
	while _printing() or not _mons.appeared():
		await stepped
	while true:
		await _choose()
		_say(Text.SURE)
		await _go(_zoom[Zoom.FROM], _zoom[Zoom.TO])
		while _printing():
			await stepped
		if await _is_sure():
			break
		_say(Text.CHOOSE)
		await _go(_zoom[Zoom.TO], _zoom[Zoom.FROM])
		_see(_row["intro"])
	await _take()


func _see(count: int) -> void: ## Where the camera is on its path.
	_camera = count
	_view.curve.frame = count / Gen5View.FRAMES


func _move(count: int) -> void: ## The box and the camera, as long as the box is on its way.
	_see(count)
	Gen5View.pose(_box, count / Gen5View.FRAMES)


func _go(from: int, to: int) -> void:
	for count: int in range(from, to, Gen5View.FRAMES if to > from else -Gen5View.FRAMES):
		_see(count)
		await stepped
	_see(to)


func _read_letter() -> void:
	_open(top, bottom, LETTER_BOX, LETTER_PATH, _row["view"])
	_other.colours.load(files, ARCHIVE, 6)
	_paint_other(0, 15, 18, 3)
	_band.area = LETTER_BAND
	var letter: Gen5Window = Gen5Window.open(_main, data, TEXT_LAYER, LETTER_AREA)
	letter.fill(0)
	_ink(letter)
	var text: String = _texts[_row["texts"][Text.LETTER]]
	letter.write(Gen5Font.of(data), text, (LETTER_AREA.size.x * Nds2d.TILE - Gen5Font.of(data).text_width(text)) / 2,
		(LETTER_AREA.size.y * Nds2d.TILE - _height(text)) / 2)
	letter.visible = false
	shade(DARK, 0, 0)
	for count: int in range(0, LETTER_STOP, Gen5View.FRAMES):
		_move(count)
		_band.darkness = clampi(count - LETTER_OPEN, 0, HALF)
		await stepped
	for level: int in range(LETTER_STOP - LETTER_OPEN, HALF + 1, Gen5View.FRAMES):
		_band.darkness = level
		await stepped
	letter.visible = true
	await stepped
	while not (pad.hit(PokeButton.A) or pad.hit(PokeButton.B) or pad.touched):
		await stepped
	sound(&"SEQ_SE_DECIDE1")
	letter.visible = false
	for count: int in range(LETTER_STOP - HALF / 2, LETTER_ENDS, Gen5View.FRAMES):
		_band.darkness = clampi(LETTER_STOP + HALF / 2 - count, 0, HALF)
		_move(maxi(count, LETTER_STOP))
		if count == LETTER_SOUND:
			sound(BOX_OPENS)
		await stepped
	shade(0, WHITE, 3)
	for count: int in range(LETTER_ENDS, LETTER_LAST, Gen5View.FRAMES):
		if not fading():
			break
		_move(count)
		await stepped
	await shaded()


func _open_box_at_once() -> void:
	_open_choice()
	_main.brightness = WHITE
	_other.brightness = WHITE
	shade(WHITE, 0, 2)
	for count: int in range(0, int(_row["intro"]) + WAITS, Gen5View.FRAMES):
		if count == WAITS - Gen5View.FRAMES:
			sound(BALLS_SEEN)
		_move(maxi(count - WAITS, 0))
		await stepped
	_move(_row["intro"])


func _open_box() -> void:
	_open_choice()
	for ball: Gen4ModelBody in _balls:
		ball.place.visible = false
	_main.brightness = WHITE
	shade(WHITE, 0, 2, [_main])
	for count: int in range(-WAITS, _row["intro"], Gen5View.FRAMES):
		_move(maxi(count, 0))
		match count:
			FLASH:
				sound(&"SEQ_SE_SW_BELLBOX_01")
				sound(&"SEQ_SE_SW_BELLBOX_02")
				shade(WHITE, 0, 2, [_other])
			BALLS:
				for ball: Gen4ModelBody in _balls:
					ball.place.visible = true
			LAST_BELL:
				sound(&"SEQ_SE_SW_BELLBOX_03")
		await stepped
	_move(_row["intro"])


func _height(text: String) -> int:
	return (text.count("\n") + 1) * (Gen5Font.of(data) as Gen5Font).line


static func _ink(window: Gen5Window) -> void: ## White, on nothing.
	window.colours(Gen4Font.PAPER, Gen4Font.SHADOW, 0)


func _say(which: Text) -> void: ## In the middle of the band.
	var text: String = _texts[_row["texts"][which]]
	var room: Vector2i = TEXT_AREA.size * Nds2d.TILE
	_band.darkness = HALF
	_words.fill(0)
	_ink(_words)
	_printer = Gen5Printer.new(_words, Gen5Font.of(data), text, Vector2i(maxi(room.x - Gen5Font.of(data).text_width(text), 0) / 2, maxi(room.y - _height(text), 0) / 2))
	_printer.speed = Gen5Printer.FAST
	_printer.ticks = Gen5View.FRAMES
	await stepped


func _printing() -> bool: ## A step of it.
	if _printer != null and not _printer.done:
		_printer.step(pad)
	return _printer != null and not _printer.done


func _show_name(on: bool) -> void:
	_other.layer(BACK_LAYER).visible = on
	_name_band.visible = on
	_name.visible = on
	if not on:
		return
	var species: int = Gen5StarterMons.species(data, _choice)
	_name.fill(0)
	_ink(_name)
	var kind: String = data.type_name(int(data.species(species)["types"][0]))
	var text: String = _texts[int(_row["texts"][Text.GRASS]) - _choice].replace(data.type_name(Gen5StarterMons.TYPES[_choice]), kind)
	text = Gen4Text.filled(text, {1: data.species(species)["name"]})
	Gen5Printer.new(_name, Gen5Font.of(data), text, Vector2i.ZERO).finish()
	sounds.append({"kind": "cry", "species": species, "form": 0})


func _light(which: int) -> void: ## Its ball shakes and its Pokémon comes.
	if which != _mons.picked:
		_show_name(false)
	if _lit != which:
		if _lit != NONE:
			Gen5View.pose(_balls[_lit], 0)
		_lit = which
		_ball_frame = 0
	_mons.pick(which)


func _pick(which: int) -> void:
	sound(&"SEQ_SE_SELECT1")
	_choice = which
	_light(which)
	_cursor.visible = not _by_pen
	_cursor.position = _row["cursor"][which]


func _ball_under() -> int:
	for index: int in _balls.size() if pad.touched else 0:
		var circle: Vector3i = _row["touch"][index]
		if (pad.touch - Vector2i(circle.x, circle.y)).length_squared() < circle.z * circle.z:
			return index
	return NONE


func _choose() -> void: ## Until one is taken, with A or by the button that the pen brings up.
	_cursor.visible = false
	if _by_pen:
		_light(NONE)
	else:
		_pick(_choice)
	while true:
		await stepped
		var under: int = _ball_under()
		if under != NONE:
			_by_pen = true
			_pick(under)
			if await _press_button():
				break
			_pick(_choice)
		elif _by_pen and not pad.pressed.is_empty():
			_by_pen = false
			_pick(1 if _choice == NONE else _choice)
		elif pad.hit(PokeButton.A):
			sound(&"SEQ_SE_DECIDE1")
			break
		elif pad.hit(PokeButton.LEFT) and _choice > 0 or pad.hit(PokeButton.RIGHT) and _choice < _balls.size() - 1:
			_pick(_choice + (-1 if pad.hit(PokeButton.LEFT) else 1))
	_cursor.visible = false
	_zoom = _row["zoom"][_choice]


func _press_button() -> bool: ## False for the pad, which chooses anew.
	var button := Gen5Buttons.new(_main, data, TEXT_LAYER, [[_texts[_row["texts"][Text.THIS]], 1]], BUTTON, BUTTON_WIDE, true)
	button.by_pen = true
	var out: bool = false
	while true:
		await stepped
		var under: int = _ball_under()
		if under != NONE and under != _choice:
			_pick(under)
		elif not pad.touched and not pad.pressed.is_empty() and not pad.hit(PokeButton.A):
			break
		else:
			if pad.hit(PokeButton.A):
				button.by_pen = false
			out = button.step(pad) == 1
			if button.heard != &"":
				sound(button.heard)
			if out:
				break
	button.close()
	_by_pen = out
	return out


func _is_sure() -> bool:
	var menu := Gen5Buttons.new(_main, data, TEXT_LAYER, [[_texts[_row["texts"][Text.YES]], 1], [_texts[_row["texts"][Text.NO]], 0, Gen5Buttons.INK, true]], MENU, MENU_WIDE)
	var answer: int = Gen5Buttons.NOTHING
	while answer == Gen5Buttons.NOTHING:
		await stepped
		answer = menu.step(pad)
		if menu.heard != &"":
			sound(menu.heard)
	_by_pen = menu.by_pen
	menu.close()
	return answer == 1


func _take() -> void:
	_band.visible = false
	_words.visible = false
	sound(&"SEQ_SE_SDEMO_03")
	await _go(_zoom[Zoom.TAKEN], _zoom[Zoom.FADE])
	shade(0, WHITE, 2)
	await _go(_zoom[Zoom.FADE], _zoom[Zoom.OVER])
	await shaded()
	finish({"choice": _choice})
