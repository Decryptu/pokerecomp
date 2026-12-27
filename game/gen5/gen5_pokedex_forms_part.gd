class_name Gen5PokedexFormsPart
extends Gen5PokedexPart

## The page of a Pokémon's looks (`zukan_detail_form.c`): one at a time, or two side by side to choose
## which of them the Pokédex shows from then on.

enum Own { TURN, MOVE, LEFT, RIGHT }
const LOOKS: Array[Vector2i] = [Vector2i(24, 26), Vector2i(23, 25), Vector2i(4, 5), Vector2i(2, 3)] ## Sequences, and pushed.
const BUTTONS_AT: Array[Vector2i] = [Vector2i(64, 152), Vector2i(128, 152), Vector2i(128, 96), Vector2i(228, 96)]
const AREAS: Array[Rect2i] = [Rect2i(64, 152, 64, 16), Rect2i(128, 152, 64, 16), Rect2i(0, 0, 24, 16), Rect2i(232, 0, 24, 16)]
const KEYS: Array[int] = [PokeButton.SELECT, PokeButton.START, PokeButton.L, PokeButton.R]
const SOUNDS: Array[StringName] = [&"SEQ_SE_DECIDE1", &"SEQ_SE_DECIDE1", &"SEQ_SE_SELECT3", &"SEQ_SE_SELECT3"]
const DRAGGED: StringName = &"SEQ_SE_SYS_06"
const ARROWS := Vector4i(16, 30, 47, 6) ## Tiles, cells, motions and colours.
const PLATES := Vector4i(10, 27, 44, 0)
const PLATE_ROW: int = 3
const ARROW_ROW: int = 4
const THROUGH := Vector2i(12, 4)
const BOX := Vector2i(12, 36) ## Tiles and map of what is behind the counts.
const INK := Vector2i(15, 2)
const NAME_AREA := Rect2i(19, 16, 8, 2)
const COUNTS_AREA := Rect2i(27, 19, 2, 4)
const LABELS_AREA := Rect2i(3, 19, 23, 4)
const LABEL_LINE: int = 184
const PLATE_AREAS: Array[Rect2i] = [Rect2i(0, 1, 16, 4), Rect2i(16, 1, 16, 4)]
const HALF: int = 64
const LINE_Y := Vector3i(1, 17, 9) ## Of two lines, and of one alone.
const ICON_AT := Vector2i(128, 128)
const FEET: float = -13.9 ## In the scene's units, as [member Gen5PokedexFigure.at].
const SIDES: Array[float] = [-16.0, 16.0]
const AWAY: float = 64.0
const RISE: float = 16.0
const TIME: int = 32 ## Vertical blanks of every movement.
const COMPARE_TITLE: int = 4

var _looks: Gen5PokedexLooks
var _front: int = 0
var _other: int = 0
var _figures: Array[Gen5PokedexFigure] = [null, null] ## The one in front and the other.
var _back: bool = false
var _compares: bool = false
var _moves: bool = false
var _pushed: int = -1
var _buttons: Array[Gen4Sprite] = []
var _plates: Array[Gen4Sprite] = []
var _names: Array[Gen4Window] = []
var _name: Gen4Window
var _counts: Gen4Window
var _icon: Gen4Sprite
var _slider: Gen5PokedexSlider


func _open() -> void:
	_open_top()
	var bottom: Gen4Surface = page.bottom
	arrange(bottom, 3, 2, 2)
	background(bottom, Gen5PokedexTabs.Page.FORMS, 1, 2)
	var inks: PackedByteArray = Gen5Font.colours_of(page.data, Gen5Font.Colours.TALK)
	bottom.colours.put(inks, 0, Gen4Palette.ROW)
	page.top.colours.put(inks, 0, Gen4Palette.ROW)
	bottom.sprite_colours.load(page.files, Gen5PokedexScreen.ARCHIVE, page.member(3), 0, 3)
	bottom.sprite_colours.load(page.files, Gen5PokedexScreen.ARCHIVE, page.member(PLATES.w), PLATE_ROW, 1)
	bottom.sprite_colours.load(page.files, Gen5PokedexScreen.ARCHIVE, page.member(ARROWS.w), ARROW_ROW, 2)
	var plates: Gen4Cells = page.cells(PLATES.x, PLATES.y, PLATES.z)
	for area: Rect2i in PLATE_AREAS:
		_plates.append(sprite(bottom, plates, 0, Vector2i.ZERO, 0, 3))
		_plates.back().row = PLATE_ROW
		_plates.back().parts = THROUGH
		_names.append(page.window(bottom, MIDDLE, area, INK, 0))
	var own: Gen4Cells = page.cells(13, 28, 45)
	var arrows: Gen4Cells = page.cells(ARROWS.x, ARROWS.y, ARROWS.z)
	for button: Own in LOOKS.size():
		_buttons.append(sprite(bottom, own if button < Own.LEFT else arrows, LOOKS[button].x, BUTTONS_AT[button], 0, 3))
		_buttons.back().row = 0 if button < Own.LEFT else ARROW_ROW
	_slider = Gen5PokedexSlider.new(self, own)
	change()


func _open_top() -> void:
	var top: Gen4Surface = page.top
	arrange(top, 3, 2, 1)
	background(top, Gen5PokedexTabs.Page.FORMS, 2, 3)
	top.colours.load(page.files, Gen5PokedexScreen.ARCHIVE, page.member(2), 1, 1)
	page.put(top, MIDDLE, BOX.x, BOX.y)
	top.layer(MIDDLE).repaint(Rect2i(0, 0, 32, 24), 1)
	top.layer(MIDDLE).mix(THROUGH.x, THROUGH.y)
	top.sprite_colours.put(Gen5Pics.icon_colours(page.data), 0, 3 * Gen4Palette.ROW)
	_name = page.window(top, FRONT, NAME_AREA, INK, 0)
	_counts = page.window(top, FRONT, COUNTS_AREA, INK, 0)
	var labels: Gen4Window = page.window(top, FRONT, LABELS_AREA, INK, 0)
	for line: int in 2:
		labels.write(page.font, page.texts[LABEL_LINE + int(page.later) + line], 0, LINE_Y[line])


func close() -> void:
	for number: int in 2:
		_put_figure(number, -1)
	super()


func shade(sixteenths: int) -> void:
	for figure: Gen5PokedexFigure in _figures:
		if figure != null:
			figure.shade = sixteenths


func busy() -> bool:
	return _moves or _pushed >= 0 or _slider.held


func suits(species: int) -> bool: ## Only those with something to compare, while it does.
	return not _compares or Gen5PokedexLooks.new(page.dex, species).size() > 1


# --- What is shown ------------------------------------------------------------------------------------------

func change() -> void:
	var species: int = page.species_shown()
	_looks = Gen5PokedexLooks.new(page.dex, species)
	_front = _looks.shown
	_other = (_front + 1) % _looks.size()
	_put_figure(0, _front)
	_put_figure(1, _other if _compares else -1)
	_name.fill(0)
	_name.write_centred(page.font, page.data.species(species)["name"], 1)
	_counts.fill(0)
	_counts.write(page.font, "%2d" % _looks.names(), 0, LINE_Y.x)
	_counts.write(page.font, "%2d" % _looks.rares(), 0, LINE_Y.y)
	_show_front()
	_arrange()


func _put_figure(number: int, look: int) -> void:
	if _figures[number] != null:
		_figures[number].close()
	_figures[number] = null
	if look >= 0:
		var mon: Dictionary = page.dex.variant(_looks.species, _looks.looks[look].x, _looks.looks[look].y)
		_figures[number] = Gen5PokedexFigure.new(page.bottom, page.data, mon, _back, _place(number))


func _place(number: int) -> Vector2:
	return Vector2(SIDES[number] if _compares else AWAY * number, FEET)


func _show_front() -> void: ## Its icon and what it is called, and what the other is.
	if _icon != null:
		_sprites.erase(_icon)
		Gen4Talk.drop(_icon)
	var mon: Dictionary = page.dex.variant(_looks.species, _looks.looks[_front].x, _looks.looks[_front].y)
	_icon = sprite(page.top, Gen5Pics.icon(page.data, _looks.species, mon["gender"], mon["form"]), 1, ICON_AT, 1)
	_icon.row = Gen5Pics.icon_row(page.data, _looks.species, mon["gender"], mon["form"])
	_icon.speed = 0.0
	_write(0, _front)
	_show_other()


func _show_other() -> void:
	_plates[1].visible = _compares
	_names[1].fill(0)
	if _compares:
		_write(1, _other)


func _write(number: int, look: int) -> void:
	_plates[number].play(int(_looks.rare(look)))
	_names[number].fill(0)
	var lines: PackedStringArray = _looks.lines(look, page.data, page.dex, page.texts)
	for line: int in lines.size():
		_names[number].write_centred(page.font, lines[line], LINE_Y[line] if lines.size() > 1 else LINE_Y.z)


func _arrange() -> void:
	var side: int = 0 if _compares else HALF
	_plates[0].position.x = side
	_plates[1].position.x = HALF * 2
	_names[0].position.x = side
	for arrow: Own in [Own.LEFT, Own.RIGHT]:
		_buttons[arrow].visible = not _compares and _looks.size() > 1
	_place_slider()
	if _compares:
		for button: Gen5TouchBar.Round in [Gen5TouchBar.Round.LEFT, Gen5TouchBar.Round.RIGHT]:
			page.tabs.bar.show(button, _looks.size() > 2)


func _place_slider() -> void:
	_slider.show(_looks.size() - 1 if _compares and _looks.size() > 2 else 0, _other - int(_other > _front))


# --- What it is told ----------------------------------------------------------------------------------------

func step() -> void:
	super()
	if _pushed >= 0 and _buttons[_pushed].finished():
		_buttons[_pushed].play(LOOKS[_pushed].x)
		_pushed = -1


func heed(pad: Gen4Pad) -> void:
	if _moves or _pushed >= 0:
		return
	if _compares:
		_drag(pad)
	if _slider.held:
		return
	var button: int = _button_of(pad)
	if button >= 0:
		_push(button as Own)
	elif not _compares and _looks.size() > 1 and (pad.hit(PokeButton.A) or pad.touched_in(Rect2i(0, 0, 256, 168))):
		Gen5PokedexScreen.by_pen = not pad.hit(PokeButton.A)
		page.sound(Gen5PokedexScreen.DECIDED)
		_open_compare()


func _button_of(pad: Gen4Pad) -> int:
	for button: Own in _buttons.size():
		if _buttons[button].visible:
			var pen: bool = pad.touched_in(AREAS[button])
			if pen or pad.hit(KEYS[button]) or button >= Own.LEFT and pad.again(KEYS[button]):
				Gen5PokedexScreen.by_pen = pen
				return button
	return -1


func _push(button: Own) -> void:
	_pushed = button
	_buttons[button].play(LOOKS[button].y, true)
	page.sound(SOUNDS[button])
	match button:
		Own.TURN:
			_back = not _back
			for figure: Gen5PokedexFigure in _figures:
				if figure != null:
					figure.turn(_back)
		Own.MOVE:
			for figure: Gen5PokedexFigure in _figures:
				if figure != null:
					figure.move()
		_:
			_slide(1 if button == Own.LEFT else -1)


func press(button: Gen5TouchBar.Round) -> void:
	match button:
		Gen5TouchBar.Round.LEFT, Gen5TouchBar.Round.RIGHT:
			var way: int = 1 if button == Gen5TouchBar.Round.RIGHT else -1
			var to: int = posmod(_other + way, _looks.size())
			_compare_with(to if to != _front else posmod(to + way, _looks.size()))
			_place_slider()
		Gen5PokedexTabs.COMPARE:
			_swap()


func take(button: Gen5TouchBar.Round) -> bool:
	if not _compares or button == Gen5TouchBar.Round.UP or button == Gen5TouchBar.Round.DOWN:
		return false
	if button == Gen5TouchBar.Round.RETURN:
		_close_compare()
	return true


func _drag(pad: Gen4Pad) -> void:
	var before: bool = _slider.held
	var at: int = _slider.drag(pad, _looks.size() - 1)
	if at < 0:
		return
	Gen5PokedexScreen.by_pen = true
	var to: int = at + int(at >= _front)
	if to != _other:
		_compare_with(to)
	elif before:
		return
	page.sound(DRAGGED)


func _compare_with(look: int) -> void:
	_other = look
	_put_figure(1, look)
	_show_other()


# --- What moves ---------------------------------------------------------------------------------------------

func _go(paths: Array[Vector2], rise: float = 0.0) -> void: ## Each figure from x to y, in an arc if they [param rise].
	_moves = true
	page.clock.play(TIME, func(time: int) -> void:
		for number: int in 2:
			var arc: float = rise * sin(PI * time / TIME) * (1 - 2 * number)
			_figures[number].at = Vector2(lerpf(paths[number].x, paths[number].y, float(time) / TIME), FEET + arc))
	await page.clock.settled()


func _slide(way: int) -> void: ## The next comes in from the right, or the one before from the left.
	if _looks.size() > 2:
		_other = posmod(_front + way, _looks.size())
	_put_figure(1, _other)
	await _go([Vector2(0.0, -AWAY * way), Vector2(AWAY * way, 0.0)])
	_trade_places()
	_put_figure(1, -1)
	_other = (_front + 1) % _looks.size()
	_moves = false


func _trade_places() -> void: ## What the Pokédex shows of it from now on.
	_figures.reverse()
	var before: int = _front
	_front = _other
	_other = before
	for figure: Gen5PokedexFigure in _figures:
		if not _compares:
			figure.stop()
	page.dex.show(_looks.species, _looks.looks[_front].x, _looks.looks[_front].y)
	_show_front()


func _swap() -> void:
	await _go([Vector2(SIDES[0], SIDES[1]), Vector2(SIDES[1], SIDES[0])], RISE)
	_trade_places()
	_place_slider()
	_moves = false


func _open_compare() -> void:
	_put_figure(1, _other)
	await _go([Vector2(0.0, SIDES[0]), Vector2(AWAY, SIDES[1])])
	_turn_compare(true)


func _close_compare() -> void:
	await _go([Vector2(SIDES[0], 0.0), Vector2(SIDES[1], AWAY)])
	_turn_compare(false)
	_put_figure(1, -1)


func _turn_compare(on: bool) -> void:
	_compares = on
	_moves = false
	if on:
		page.tabs.show_compare()
	else:
		page.tabs.show_pages(Gen5PokedexTabs.Page.FORMS)
	page.show_title(COMPARE_TITLE if on else int(Gen5PokedexTabs.Page.FORMS))
	_show_other()
	_arrange()
