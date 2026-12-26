class_name Gen4HeartGoldSafariAreasPage
extends Gen4Page
## The board of Johto's Safari Zone (`SafariAreaCustomizer`, `overlay_108.s`): the six areas on the touch screen, two of
## which can change places or one be changed for another. Then they glide to the upper screen and all twelve can be
## chosen from. Answers `{"changed": bool}`.

enum Mode { CHOOSE, SWITCH, SORT }
enum Cursor { SET, OFFER, ABOVE, HELD } ## `ABOVE` is on the area to be changed, on the upper screen.
enum Look { CHOSEN, RETURN, HELD, GOES, LEFT, RIGHT, FIRST, LAST } ## Sequences; the arrows' last two are at the ends.
enum Press { NONE, MOVED, CHOSEN, LEAVES, TURNS }
enum Line { WHAT, SWITCH_WHICH, MOVE_WHERE, LOSES, RETURN, QUIT = 6, SWITCH, SORT, PAGE, LIKED, COUNT = 15, NAMES }

const ARCHIVE: StringName = &"a/1/6/6"
const BANK: int = 429
const FIRST_PICTURE: int = 18
const RETURN: int = 6 ## The place after the six areas; so are those beside it.
const ACROSS: int = 3
const PAGES: int = 2
const MIDDLE := Vector2i(56, 56) ## Of the first picture.
const APART: int = 72
const OFFER_LEFT: int = 48
const OFFER_APART: int = 80
const PICTURE: int = 64
const PICTURE_TILES: int = 64
const RETURN_AT := Vector2i(224, 180)
const RETURN_BOX := Rect2i(192, 168, 64, 24)
const TURN_BOXES: Array[Rect2i] = [Rect2i(64, 6, 32, 20), Rect2i(160, 6, 32, 20)]
const TURN_AT: Array[Vector2i] = [Vector2i(80, 16), Vector2i(176, 16)]
const SCREEN: int = 192
const GLIDE: int = 24
const TURN: int = 32
const PASS: int = 12
const STEPS: int = 8
const CURSOR_ROW: int = 4 ## The first four are the pictures'.
const SORT_DEPTH: int = 8

const TALK_LAYER: int = 0
const SHADE_LAYER: int = 1
const FRAME_LAYER: int = 2
const FLOOR_LAYER: int = 3
const ABOVE_SHADE: int = 0
const ABOVE_PICTURES: int = 1
const SHADE_PARTS := Vector2i(16, 4)
const PROMPTS: Array[Rect2i] = [Rect2i(1, 21, 22, 3), Rect2i(1, 19, 22, 5)]
const PROMPT_FRAME: int = 0x100 ## Where the frame's few tiles are, clear of the menu's.
const FRAME_TILES: int = 8
const PROMPT_ROW: int = 4
const PROMPT_INK := Vector3i(13, 12, 14)
const PROMPT_EDGE: int = 6
const COUNTER := Rect2i(13, 0, 6, 2)
const COUNTER_ROW: int = 12
const NAME := Rect2i(1, 21, 30, 3)
const NAME_ROW: int = 5
const NAME_INK := Vector3i(8, 11, 12)
const PAIR := Vector2i(96, 144) ## How wide a name is centred when there are two, and where the second one's half begins.
const TOLD_PAPER: Array[int] = [8, 9]
const MENU_AT: Array[Vector2i] = [Vector2i(12, 2), Vector2i(21, 2), Vector2i(10, 2), Vector2i(12, 9), Vector2i(21, 9), Vector2i(10, 9)]
const MENU_ROW: int = 15
const QUESTION := Vector2i(26, 16)
const QUESTION_TILE: int = 0x379
const QUESTION_ROW: int = 13

const SELECT: int = 1500
const MOVE: int = 1509
const TURNS: int = 1505
const LIFT: int = 1692

signal stepped

var areas: Gen4SafariAreas
var _texts: PackedStringArray
var _pad: Gen4Pad
var _begun: bool = false
var _changed: bool = false
var _mode: Mode = Mode.CHOOSE
var _place: int = 0
var _other: int = 0 ## The cursor among the twelve, or where the held area would go.
var _page: int = 0
var _by_pen: bool = false
var _shade: PackedInt32Array
var _frames: PackedInt32Array
var _pictures: Dictionary[int, Gen4Cells] = {}
var _set: Array[Gen4Sprite] = []
var _offers: Array[Gen4Sprite] = []
var _cursors: Array[Gen4Sprite] = []
var _turns: Array[Gen4Sprite] = []
var _prompts: Array[Gen4Window] = []
var _counter: Gen4Window
var _name: Gen4Window
var _told: Array[Gen4Window] = []


func _init(game_data: GameData, state: Gen4State) -> void:
	super(game_data)
	areas = Gen4SafariAreas.new(files, state)
	_texts = data.gen4_text(BANK)
	for surface: Gen4Surface in [top, bottom]:
		surface.brightness = DARK


func step(pad: Gen4Pad) -> void:
	_pad = pad
	_take_turns()
	if _begun:
		stepped.emit()
	else:
		_begun = true
		_run()
	for surface: Gen4Surface in [top, bottom]:
		surface.step_sprites()


func _run() -> void:
	_open_screens()
	fade(DARK, 0)
	while fading():
		await stepped
	var press: Press = Press.NONE
	while press != Press.LEAVES:
		await stepped
		press = _choose()
		if press == Press.CHOSEN:
			await _offer()
	leave({"changed": _changed})


# --- The two screens -------------------------------------------------------------------------------------------

func _open_screens() -> void:
	top.colours.load(files, ARCHIVE, 0)
	bottom.colours.load(files, ARCHIVE, 5)
	top.layer(FLOOR_LAYER).load_tiles(files, ARCHIVE, 1)
	top.layer(FLOOR_LAYER).load_map(files, ARCHIVE, 2 if areas.unlocked() > 0 else 3)
	bottom.layer(FLOOR_LAYER).load_tiles(files, ARCHIVE, 6)
	bottom.layer(FLOOR_LAYER).load_map(files, ARCHIVE, 7)
	for surface: Gen4Surface in [top, bottom]:
		var shade: Gen4Layer = surface.layer(ABOVE_SHADE if surface == top else SHADE_LAYER)
		shade.load_tiles(files, ARCHIVE, 6)
		shade.resize(32, 64)
		shade.add_up(SHADE_PARTS.x, SHADE_PARTS.y)
		surface.layer(FRAME_LAYER).load_tiles(files, ARCHIVE, 1 if surface == top else 6)
		surface.layer(FRAME_LAYER).resize(32, 64)
		surface.layer(FRAME_LAYER).load_map(files, ARCHIVE, 4 if surface == top else 10)
	var tiles: PackedByteArray = Nds2d.characters(files.unpacked(ARCHIVE, 6))["pixels"]
	bottom.layer(TALK_LAYER).put_tiles(tiles.slice(0, FRAME_TILES * Nds2d.TILE_PIXELS), PROMPT_FRAME)
	_frames = Nds2d.screen(files.unpacked(ARCHIVE, 8))["entries"]
	for index: int in _frames.size():
		_frames[index] += PROMPT_FRAME
	_shade = Nds2d.screen(files.unpacked(ARCHIVE, 9))["entries"]
	top.sprite_colours.load(files, ARCHIVE, 11)
	bottom.sprite_colours.load(files, ARCHIVE, 15, 0, CURSOR_ROW)
	bottom.sprite_colours.load(files, ARCHIVE, 11, CURSOR_ROW)
	for number: int in Gen4SafariAreas.NUMBERS:
		_pictures[number] = Gen4Cells.open(files, ARCHIVE, FIRST_PICTURE + number, 16, 17)
	_open_windows()
	_open_sprites()
	for place: int in Gen4SafariAreas.AREAS:
		_show_above(place, areas.numbers()[place])
	for number: int in [ABOVE_SHADE, ABOVE_PICTURES, FRAME_LAYER]:
		top.layer(number).scroll.y = -SCREEN
	_tell()
	_say(Line.WHAT)


func _open_windows() -> void:
	for area: Rect2i in PROMPTS:
		_prompts.append(bottom.window(TALK_LAYER, area, PROMPT_ROW))
	_counter = bottom.window(FLOOR_LAYER, COUNTER, COUNTER_ROW)
	_counter.colours(3, 1, 2)
	_name = top.window(FLOOR_LAYER, NAME, NAME_ROW)
	_name.colours(NAME_INK.x, NAME_INK.y, NAME_INK.z)
	var label: Gen4Window = bottom.window(FLOOR_LAYER, Rect2i(25, 21, 6, 3), CURSOR_ROW)
	label.palette = bottom.sprite_colours
	label.colours(11, 6, 0)
	label.fill(0)
	label.write_centred(Gen4Font.of(data), _texts[Line.RETURN], 4)
	for kind: int in (Gen4SafariAreas.KINDS if areas.unlocked() > 0 else 0):
		var tall: int = 4 if kind < Gen4SafariAreas.KINDS - 1 else 2
		var line: Gen4Window = top.window(FLOOR_LAYER, Rect2i(1, 1 + 4 * kind, 22, tall), NAME_ROW)
		line.colours(11, 10, TOLD_PAPER[kind % 2])
		line.fill(TOLD_PAPER[kind % 2])
		line.write(Gen4Font.of(data), _texts[Line.LIKED + kind])
		_told.append(top.window(FLOOR_LAYER, Rect2i(26, tall / 2 + 4 * kind, 5, 2), NAME_ROW))
		_told[kind].colours(11, 10, TOLD_PAPER[kind % 2])


func _open_sprites() -> void:
	for place: int in Gen4SafariAreas.AREAS:
		_set.append(bottom.sprite(_pictures[areas.numbers()[place]], 0, _home(place), FRAME_LAYER, SORT_DEPTH))
		_offers.append(bottom.sprite(_pictures[place], 0, _spot(place), FLOOR_LAYER, SORT_DEPTH))
	var cells: Gen4Cells = Gen4Cells.open(files, ARCHIVE, 12, 13, 14)
	for cursor: int in Cursor.size():
		var surface: Gen4Surface = top if cursor == Cursor.ABOVE else bottom
		var priority: int = [FRAME_LAYER, FLOOR_LAYER, FRAME_LAYER, 0][cursor]
		_cursors.append(surface.sprite(cells, 0, Vector2i.ZERO, priority, 5 if cursor == Cursor.HELD else 0))
		_cursors[cursor].row = CURSOR_ROW
		_cursors[cursor].visible = false
	for side: int in 2:
		_turns.append(bottom.sprite(cells, Look.LEFT + side, TURN_AT[side], FLOOR_LAYER, 1))
		_turns[side].row = CURSOR_ROW
		_turns[side].speed = Gen4Sprite.SPEED
	_point(Cursor.SET, _place)


static func _home(place: int) -> Vector2i:
	return MIDDLE + Vector2i(place % ACROSS, place / ACROSS) * APART


static func _spot(place: int) -> Vector2i:
	return Vector2i(OFFER_LEFT + place % ACROSS * OFFER_APART, _home(place).y)


func _point(cursor: Cursor, place: int) -> void: ## `ov108_021E78F4`
	var sprite: Gen4Sprite = _cursors[cursor]
	var look: Look = Look.CHOSEN
	if place >= RETURN:
		look = Look.RETURN
	elif cursor == Cursor.HELD:
		look = Look.HELD
	elif cursor == Cursor.SET and _mode == Mode.SORT:
		look = Look.GOES
	sprite.position = Vector2(RETURN_AT if place >= RETURN else _spot(place) if cursor == Cursor.OFFER else _home(place))
	sprite.visible = true
	sprite.play(look)


func _show_above(place: int, area: int) -> void: ## An area's picture among those of the upper screen (`ov108_021E7B74`).
	var layer: Gen4Layer = top.layer(ABOVE_PICTURES)
	if layer.size.y != 64:
		layer.resize(32, 64)
	var first: int = place * PICTURE_TILES + 1
	layer.load_tiles(files, ARCHIVE, FIRST_PICTURE + area, first)
	layer.fill(_tiles_of(place), first, 8)


static func _tiles_of(place: int) -> Rect2i:
	return Rect2i(3 + 9 * (place % ACROSS), 3 + 9 * (place / ACROSS), 8, 8)


func _say(line: Line) -> void: ## `ov108_021E767C`, `ov108_021E7700`
	var tall: int = int(line == Line.LOSES)
	var layer: Gen4Layer = bottom.layer(TALK_LAYER)
	layer.fill(Rect2i(0, PROMPTS[1].position.y, 24, 5), 0)
	layer.copy_map(_frames, 32, Rect2i(0, 3 * tall, 24, PROMPTS[tall].size.y), Vector2i(0, PROMPTS[tall].position.y))
	_prompts[1 - tall].fill(0)
	var window: Gen4Window = _prompts[tall]
	var size: Vector2i = window.tiles * Nds2d.TILE
	window.colours(PROMPT_INK.x, PROMPT_INK.y, PROMPT_INK.z)
	window.fill(PROMPT_INK.z)
	window.fill_rect(Rect2i(0, 0, size.x, 2), PROMPT_EDGE)
	window.fill_rect(Rect2i(0, size.y - 2, size.x, 2), PROMPT_EDGE)
	window.write(Gen4Font.of(data), _texts[line], 0, 4)


func _take_turns() -> void: ## `ov108_021E6240`: from the buttons to the pen or back. Placed anew, the cursor above misses its screen.
	var pen: bool = _pad.touch != Gen4Pad.NO_TOUCH
	if pen == _by_pen or pen != _pad.held.is_empty(): # Neither of them, or both.
		return
	_by_pen = pen
	if _mode == Mode.SWITCH:
		_cursors[Cursor.ABOVE].visible = false


func _tell() -> void: ## What the upper screen says of the area the cursor is on (`ov108_021E7CD8`).
	_name.fill(NAME_INK.z)
	if _place < RETURN:
		_name.write_centred(Gen4Font.of(data), _texts[Line.NAMES + areas.numbers()[_place]], 4)
	for index: int in _told.size():
		_told[index].fill(TOLD_PAPER[index % 2])
		if _place < RETURN:
			var kind: int = (index + 1) % Gen4SafariAreas.KINDS
			_told[index].write(Gen4Font.of(data), Gen4Text.filled(_texts[Line.COUNT], {0: Gen4SummaryText.padded(areas.counts(_place)[kind], 2)}))


func _tell_pair() -> void: ## The area to be changed, and what for (`ov108_021E7EB0`).
	var font: Gen4Font = Gen4Font.of(data)
	_name.fill(NAME_INK.z)
	var shown: PackedInt32Array = [areas.numbers()[_place]]
	if _other < RETURN:
		shown.append(_offered())
	for side: int in shown.size():
		var text: String = _texts[Line.NAMES + shown[side]]
		_name.write(font, text, side * PAIR.y + (PAIR.x - font.text_width(text)) / 2, 4)


func _cover(on: bool) -> void: ## The shade around what was chosen (`ov108_021E79A8`); the upper screen's goes with the areas.
	var layer: Gen4Layer = bottom.layer(SHADE_LAYER)
	layer.clear()
	if not on:
		return
	var from: int = SCREEN / Nds2d.TILE if _mode == Mode.SWITCH else 0
	var hole: Rect2i = _tiles_of(_other if _mode == Mode.SWITCH else _place)
	if _mode == Mode.SWITCH:
		hole.position.x = 10 * (_other % ACROSS) + 2
	hole.position.y += from
	layer.copy_map(_shade, 32, Rect2i(0, 0, 32, 24), Vector2i(0, from))
	layer.fill(hole, 0)


func _cover_above(on: bool) -> void:
	var layer: Gen4Layer = top.layer(ABOVE_SHADE)
	layer.clear()
	if on:
		layer.copy_map(_shade, 32, Rect2i(0, 0, 32, 24), Vector2i.ZERO)
		layer.copy_map(_shade, 32, Rect2i(0, 24, 32, 3), Vector2i(0, 21))
		layer.fill(_tiles_of(_place), 0)


# --- The set of six -------------------------------------------------------------------------------------------

func _hear(from: int) -> Vector2i: ## The place among the six, and a [enum Press].
	for place: int in Gen4SafariAreas.AREAS:
		if _pad.touched_in(_around(_home(place))):
			return Vector2i(place, Press.CHOSEN)
	if _pad.hit(PokeButton.B) or _touched_return() or _pad.hit(PokeButton.A) and from >= RETURN:
		return Vector2i(from, Press.LEAVES)
	if _pad.hit(PokeButton.A):
		return Vector2i(from, Press.CHOSEN)
	var to: Vector2i = _steered(from)
	return Vector2i(to.y * ACROSS + to.x, Press.NONE if to.y * ACROSS + to.x == from else Press.MOVED)


static func _around(middle: Vector2i) -> Rect2i:
	return Rect2i(middle - Vector2i.ONE * (PICTURE / 2), Vector2i.ONE * PICTURE)


func _touched_return() -> bool: ## The button is not all of its box.
	return _pad.touched_in(RETURN_BOX) and bottom.layer(FLOOR_LAYER).pixel(_pad.touch) != 0


func _steered(from: int) -> Vector2i: ## Column and row, the third row being the way out.
	var to := Vector2i(from % ACROSS, from / ACROSS)
	if to.y < 2 and _pad.hit(PokeButton.RIGHT):
		to.x = (to.x + 1) % ACROSS
	elif to.y < 2 and _pad.hit(PokeButton.LEFT):
		to.x = (to.x + ACROSS - 1) % ACROSS
	if _pad.hit(PokeButton.UP):
		to.y = (to.y + 2) % 3
	elif _pad.hit(PokeButton.DOWN):
		to.y = (to.y + 1) % 3
	return to


func _choose() -> Press: ## `ov108_021E62B4`, `ov108_021E63B8`
	var heard: Vector2i = _hear(_place)
	if heard.y != Press.NONE:
		sound(MOVE if heard.y == Press.MOVED else SELECT)
	if heard.x != _place:
		_place = heard.x
		_point(Cursor.SET, _place)
		_tell()
	return heard.y as Press


func _offer() -> void: ## `ov108_021E6A58`: switch it, move it, or neither.
	_cover(true)
	_cover_above(true)
	var list := Gen4HeartGoldTouchList.new(bottom, data, TALK_LAYER, MENU_AT[_place], MENU_ROW, [_texts[Line.SWITCH], _texts[Line.SORT], _texts[Line.QUIT]])
	var chosen: int = Gen4List.NOTHING
	while chosen == Gen4List.NOTHING:
		await stepped
		chosen = list.step(_pad)
		if list.heard != &"":
			sound(list.heard)
	list.close()
	if chosen == 0:
		await _switch()
		return
	_cover(false)
	_cover_above(false)
	if chosen == 1:
		await _sort()


# --- Two change places ----------------------------------------------------------------------------------------

func _sort() -> void: ## `ov108_021E6804`, `ov108_021E6894`
	_mode = Mode.SORT
	_other = _place
	_cursors[Cursor.SET].z_index = Gen4Surface.depth(0, 0)
	_point(Cursor.SET, _other)
	_point(Cursor.HELD, _place)
	_say(Line.MOVE_WHERE)
	var press: Press = Press.NONE
	while press != Press.LEAVES and press != Press.CHOSEN:
		await stepped
		var heard: Vector2i = _hear(_other)
		press = heard.y as Press
		if press != Press.NONE:
			_other = heard.x
			_point(Cursor.SET, _other)
		if press == Press.MOVED:
			sound(MOVE)
	if press == Press.LEAVES or _other == _place:
		sound(SELECT)
	else:
		sound(LIFT)
		await _swap()
		_place = _other
		_tell()
	_mode = Mode.CHOOSE
	_cursors[Cursor.SET].z_index = Gen4Surface.depth(FRAME_LAYER, 0)
	_cursors[Cursor.HELD].visible = false
	_point(Cursor.SET, _place)
	_say(Line.WHAT)


func _swap() -> void: ## `ov108_021E6090`: they leave past the edges, and come back each as the other.
	for place: int in [_place, _other]:
		_set[place].z_index = Gen4Surface.depth(0, SORT_DEPTH)
	for back: bool in [false, true]:
		for count: int in STEPS:
			await stepped
			for place: int in [_place, _other]:
				_set[place].position.y += PASS if (place >= ACROSS) != back else -PASS
		if not back:
			_changed = true
			areas.swap(_place, _other)
			for place: int in [_place, _other]:
				_set[place].change_cells(_pictures[areas.numbers()[place]])
				_show_above(place, areas.numbers()[place])
	for place: int in [_place, _other]:
		_set[place].z_index = Gen4Surface.depth(FRAME_LAYER, SORT_DEPTH)


# --- One for another ------------------------------------------------------------------------------------------

func _offered() -> int: ## The area that the cursor is on.
	return _page * Gen4SafariAreas.AREAS + _other


func _switch() -> void:
	bottom.layer(SHADE_LAYER).fill(Rect2i(0, 21, 32, 3), 0)
	_other = 0
	_point(Cursor.OFFER, _other)
	_point(Cursor.ABOVE, _place)
	_cursors[Cursor.ABOVE].position.y += SCREEN
	_show_page()
	_name.fill(NAME_INK.z)
	await _glide(-GLIDE)
	_mode = Mode.SWITCH
	_say(Line.SWITCH_WHICH)
	_tell_pair()
	var done: bool = false
	while not done:
		await stepped
		var press: Press = _browse()
		if press == Press.TURNS:
			await _turn_page()
		elif press == Press.CHOSEN and _offered() != areas.numbers()[_place]:
			sound(SELECT)
			done = areas.unlocked() == 0 or await _confirmed()
			if done:
				_changed = true
				areas.replace(_place, _offered())
				_show_above(_place, _offered())
		elif press == Press.LEAVES:
			sound(SELECT)
			done = true
	await _back()


func _back() -> void:
	_cover(false)
	_cursors[Cursor.OFFER].visible = false
	for place: int in Gen4SafariAreas.AREAS:
		_set[place].position = Vector2(_home(place) - Vector2i(0, SCREEN))
		_set[place].z_index = Gen4Surface.depth(FRAME_LAYER, SORT_DEPTH)
		_set[place].change_cells(_pictures[areas.numbers()[place]])
	_name.fill(NAME_INK.z)
	await _glide(GLIDE)
	_mode = Mode.CHOOSE
	_cover_above(false)
	_say(Line.WHAT)
	_tell()


func _glide(by: int) -> void: ## `ov108_021E80F4`: the set goes up to the other screen, or comes down again.
	for count: int in STEPS:
		await stepped
		for number: int in [ABOVE_SHADE, ABOVE_PICTURES, FRAME_LAYER]:
			top.layer(number).scroll.y -= by
		for number: int in [SHADE_LAYER, FRAME_LAYER]:
			bottom.layer(number).scroll.y -= by
		for sprite: Gen4Sprite in _set:
			sprite.position.y += by
		for cursor: int in [Cursor.SET, Cursor.ABOVE]:
			_cursors[cursor].position.y += by


func _show_page() -> void: ## `ov108_021E77D4`
	_counter.fill(2)
	_counter.write_centred(Gen4Font.of(data), Gen4Text.filled(_texts[Line.PAGE], {0: str(_page + 1)}))
	for side: int in 2:
		var ends: bool = _page == side * (PAGES - 1)
		_turns[side].play((Look.FIRST if ends else Look.LEFT) + side, true)
		_turns[side].playing = false


func _browse() -> Press: ## `ov108_021E64C0`, `ov108_021E66AC`
	for place: int in Gen4SafariAreas.AREAS:
		if _pad.touched_in(_around(_spot(place))):
			_offer_at(place)
			return Press.CHOSEN
	for side: int in 2:
		if _pad.touched_in(TURN_BOXES[side]) and _page != side * (PAGES - 1):
			_turns[side].playing = true
			_other = 0 if side == 1 else Gen4SafariAreas.AREAS - 1
			return Press.TURNS
	if _pad.hit(PokeButton.B) or _touched_return() or _pad.hit(PokeButton.A) and _other >= RETURN:
		return Press.LEAVES
	if _pad.hit(PokeButton.A):
		return Press.CHOSEN
	return _step_over()


func _step_over() -> Press: ## Past either edge it is the row before or after, on the other page if need be.
	var way: int = int(_pad.hit(PokeButton.RIGHT)) - int(_pad.hit(PokeButton.LEFT))
	var turns: bool = false
	var to: int = _other
	if _other < RETURN and way != 0:
		to = _other + way
		turns = to < 0 or to >= RETURN
		if turns and _page == (0 if way < 0 else PAGES - 1):
			return Press.NONE
		to = posmod(to, RETURN)
	elif way == 0:
		var at: Vector2i = _steered(_other)
		to = at.y * ACROSS + at.x
	if to == _other:
		return Press.NONE
	_other = to
	if turns:
		return Press.TURNS
	sound(MOVE)
	_offer_at(to)
	return Press.MOVED


func _offer_at(place: int) -> void:
	_other = place
	_point(Cursor.OFFER, _other)
	_tell_pair()


func _turn_page() -> void: ## `ov108_021E81A8`, `ov108_021E8270`: the next six push these out.
	sound(TURNS)
	_cursors[Cursor.OFFER].visible = false
	var way: int = 1 if _page == 0 else -1
	_page += way
	var last: Array[Gen4Sprite] = _offers
	_offers = _set
	_set = last
	for place: int in Gen4SafariAreas.AREAS:
		_offers[place].position = Vector2(_spot(place) + Vector2i(way * TURN * STEPS, 0))
		_offers[place].z_index = Gen4Surface.depth(FLOOR_LAYER, SORT_DEPTH)
		_offers[place].change_cells(_pictures[_page * Gen4SafariAreas.AREAS + place])
	for count: int in STEPS:
		await stepped
		for sprite: Gen4Sprite in _offers + _set:
			sprite.position.x -= way * TURN
	_offer_at(_other)
	_show_page()


func _confirmed() -> bool: ## `ov108_021E6B00`, `ov108_021E5F38`: what was set up there would be lost.
	_cover(true)
	_show_above(_place, _offered())
	_say(Line.LOSES)
	var prompt := Gen4YesNoPrompt.new(bottom, data, TALK_LAYER, QUESTION, QUESTION_TILE, QUESTION_ROW)
	var answer: int = Gen4List.NOTHING
	while answer == Gen4List.NOTHING:
		await stepped
		answer = prompt.step(_pad)
		if prompt.heard != &"":
			sound(prompt.heard)
	prompt.close()
	_cover(false)
	_show_above(_place, areas.numbers()[_place])
	_say(Line.SWITCH_WHICH)
	return answer == Gen4YesNoPrompt.YES
