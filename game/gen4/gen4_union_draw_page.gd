class_name Gen4UnionDrawPage
extends Gen4RoutinePage ## Two players on one sheet of paper (`ov58_021D0D80.c`), as the one who joined sees it; the other looks on.

enum Entry { STOP = 1, ENDED = 6, QUIT, JOINED = 13 }
enum Layer { WORDS, PAPER, PICTURE }
const ARCHIVE: StringName = &"oekaki"
const TEXT_ROW: int = 13
const PAPER := Rect2i(1, 2, 30, 15)
const BLANK: int = 2 ## A pen's colour too, which rubs out.
const PEN_AT := Vector2i(-9, -17) ## From a place on the screen to the nib's corner on the paper.
const NIBS: Array[Array] = [[Rect2i(2, 2, 2, 2)], [Rect2i(2, 1, 2, 4), Rect2i(1, 2, 4, 2)], [Rect2i(1, 0, 4, 6), Rect2i(0, 1, 6, 4)]]
const PENS: int = 8
const PEN := Rect2i(0, 150, 24, 40) ## The first one's, for the pen; each picture is followed by the same one chosen.
const PEN_SPOT := Vector2i(13, 171)
const PEN_PICTURE: int = 5
const SIZE := Rect2i(14, 1, 13, 13)
const SIZE_APART: int = 16
const SIZE_SPOT := Vector2i(20, 9)
const SIZE_PICTURE: int = 29
const QUIT := Rect2i(192, 150, 64, 40)
const QUIT_SPOT := Vector2i(225, 171)
const QUIT_PICTURE: int = 21
const QUIT_LABEL := Rect2i(25, 21, 7, 2)
const LABEL_ROOM: int = 48
const LABEL_X: int = 2
const SEEN := Rect2i(8, 16, 241, 121) ## Where the player's mark follows the pen,
const MARK_UP := Vector2i(0, -8) ## as far above it.
const MARKS := Vector2i(24, 32) ## Of the names, and how far apart they are.
const NAMES := Rect2i(5, 3, 10, 2)
const INKS: Array[Vector2i] = [Vector2i(14, 13), Vector2i(3, 4)] ## The other's name, and the player's own.
const VEIL := Color(0.0, 0.0, 0.0, 6.0 / 16.0) ## `G2_SetBlendBrightness`
const GLOW: int = 12 ## The colour of what is chosen.
const GLOW_TURN: int = 20
const RECEIVING: int = 30 ## Steps the picture so far takes to arrive.
const LEAVING: int = 30
const LINGER: int = 60
const CHOSEN: int = 1500
const COME: StringName = &"SEQ_SE_DP_BUTTON9"
const SIZED: StringName = &"SEQ_SE_DP_BUTTON3"

var state: Gen4State
var peer: Gen4Peer
var _texts: PackedStringArray
var _paper: Gen4Window
var _pens: Array[Gen4Sprite] = []
var _sizes: Array[Gen4Sprite] = []
var _quit: Gen4Sprite
var _mark: Gen4Sprite
var _colour: int = 0
var _size: int = 1
var _nib := Gen4Pad.NO_TOUCH ## Where the line has come to.
var _glow: int = 0


func _init(game_data: GameData, game_state: Gen4State, other: Gen4Peer) -> void:
	super(game_data)
	state = game_state
	peer = other
	_texts = data.gen4_text(Gen4SignaturePage.BANKS[Gen4Layout.family(data.id)])
	_paint()
	_make_sprites()


func step(pad: Gen4Pad) -> void:
	super(pad)
	_glow = _glow + GLOW_TURN if _glow + GLOW_TURN <= 360 else 0
	bottom.sprite_colours.set_colour(GLOW, Color(29.0, 15 + int(sin(deg_to_rad(_glow)) * 10.0), 0.0) / 31.0)


func _run() -> void:
	wipe(false, Gen4LinkGroupPage.FADE_OUT + 1, Gen4LinkGroupPage.FADE_STEPS)
	while fading():
		await stepped
	await _join()
	await _draw()
	while not await _stops():
		_quit.play(QUIT_PICTURE)
		await _draw()
	await _wait(LEAVING)
	await _say(Entry.ENDED)
	await _wait(LINGER)
	Gen4Journal.join(state, Gen4Journal.Meeting.DREW)
	wipe(true, Gen4LinkGroupPage.FADE_OUT, Gen4LinkGroupPage.FADE_STEPS, 1, false, finish.bind({"drawn": true}))


func _wait(steps: int) -> void:
	for count: int in steps:
		await stepped


# --- What is said ----------------------------------------------------------------------------------------------

func _join() -> void:
	var veil := ColorRect.new()
	veil.color = VEIL
	veil.size = Gen4Surface.SIZE
	veil.z_index = Gen4Surface.plane(Layer.WORDS, 0) - 1
	bottom.add_child(veil)
	sound(COME)
	var box: Gen4Window = await _say(Entry.JOINED, true)
	await _wait(RECEIVING)
	veil.queue_free()
	box.queue_free()


func _say(entry: Entry, at_once: bool = false) -> Gen4Window:
	var box: Gen4Window = bottom.window(Layer.WORDS, Gen4SignatureQuestion.BOX, TEXT_ROW)
	box.frame(data, Gen4Window.Frame.MESSAGE, int(state.options.get("frame", 0)))
	box.fill(Gen4Font.PAPER)
	var printer := Gen4Printer.new(box, Gen4Font.of(data, Gen4Font.MESSAGE), _texts[entry])
	if at_once:
		printer.finish()
	while not printer.done:
		await stepped
		printer.step(_pad)
	return box


func _stops() -> bool:
	var question := Gen4SignatureQuestion.new(bottom, data, state.options.merged({"text_speed": Gen4Printer.SPEEDS.size() - 1}, true), _texts[Entry.STOP], TEXT_ROW, Gen4SignaturePage.ANSWERS)
	var answer: int = Gen4List.NOTHING
	while answer == Gen4List.NOTHING:
		await stepped
		answer = question.step(_pad)
		if question.heard != &"":
			sound(question.heard)
	return answer == 1


# --- The pen ---------------------------------------------------------------------------------------------------

func _draw() -> void: ## Until QUIT is pressed; B does for whoever has no pen.
	_nib = Gen4Pad.NO_TOUCH
	await stepped
	while not (_pad.touched_in(QUIT) or _pad.hit(PokeButton.B)):
		if _pad.touched:
			_choose(_pad.touch)
		_mark.visible = SEEN.has_point(_pad.touch)
		_mark.position = _pad.touch + MARK_UP
		if _pad.touch != Gen4Pad.NO_TOUCH:
			_draw_to(_pad.touch)
		_nib = _pad.touch
		await stepped
	_mark.visible = false
	_quit.play(QUIT_PICTURE + 1)
	sound(CHOSEN)


func _draw_to(at: Vector2i) -> void:
	for spot: Vector2i in Gen4SignaturePage.line(at if _nib == Gen4Pad.NO_TOUCH else _nib, at):
		for part: Rect2i in NIBS[_size]:
			_paper.fill_rect(Rect2i(spot + PEN_AT + part.position, part.size), _colour + 1)


func _choose(at: Vector2i) -> void:
	for pen: int in PENS:
		if pen != _colour and Rect2i(PEN.position + Vector2i(pen * PEN.size.x, 0), PEN.size).has_point(at):
			_colour = pen
			sound(CHOSEN)
	for size: int in NIBS.size():
		if size != _size and Rect2i(SIZE.position + Vector2i(size * SIZE_APART, 0), SIZE.size).has_point(at):
			_size = size
			sound(SIZED)
	_show_chosen()


# --- What is seen ----------------------------------------------------------------------------------------------

func _paint() -> void:
	for surface: Gen4Surface in [bottom, top]:
		var upper: int = int(surface == top)
		var picture: Gen4Layer = surface.layer(Layer.PICTURE)
		surface.colours.load(files, ARCHIVE, upper, 0, 2)
		surface.colours.put(Gen4Font.battle_colours(data), TEXT_ROW * Gen4Palette.ROW)
		surface.sprite_colours.load(files, ARCHIVE, 0)
		picture.load_tiles(files, ARCHIVE, 2 + upper)
		picture.load_map(files, ARCHIVE, 4 + upper)
	_paper = bottom.window(Layer.PAPER, PAPER, 0)
	_paper.fill(BLANK)
	var font: Gen4Font = Gen4Font.of(data, Gen4Font.MESSAGE)
	var label: Gen4Window = bottom.window(Layer.PAPER, QUIT_LABEL, TEXT_ROW)
	label.colours(7, 1, 0)
	label.fill(0)
	label.write(font, _texts[Entry.QUIT], (LABEL_ROOM - font.text_width(_texts[Entry.QUIT])) / 2 + LABEL_X)
	for who: int in INKS.size():
		var name_window: Gen4Window = top.window(Layer.WORDS, Rect2i(NAMES.position + Vector2i(0, who * MARKS.y / Nds2d.TILE), NAMES.size), TEXT_ROW)
		name_window.fill(0)
		name_window.colours(INKS[who].x, INKS[who].y, Gen4Font.PAPER)
		name_window.write(font, [peer.state, state][who].player_name)


func _make_sprites() -> void:
	var cells: Gen4Cells = Gen4Cells.open(files, ARCHIVE, 6, 7, 8)
	for who: int in INKS.size():
		top.sprite(cells, who, MARKS + Vector2i(0, who * MARKS.y))
	for pen: int in PENS:
		_pens.append(bottom.sprite(cells, PEN_PICTURE, PEN_SPOT + Vector2i(pen * PEN.size.x, 0), Layer.PAPER))
	for size: int in NIBS.size():
		_sizes.append(bottom.sprite(cells, SIZE_PICTURE, SIZE_SPOT + Vector2i(size * SIZE_APART, 0), Layer.PICTURE))
	_quit = bottom.sprite(cells, QUIT_PICTURE, QUIT_SPOT, Layer.PICTURE)
	_quit.speed = Gen4Sprite.SPEED
	_mark = bottom.sprite(cells, 1, Vector2i.ZERO, Layer.PAPER)
	_mark.visible = false
	_show_chosen()


func _show_chosen() -> void:
	for pen: int in PENS:
		_pens[pen].play(PEN_PICTURE + pen * 2 + int(pen == _colour))
	for size: int in NIBS.size():
		_sizes[size].play(SIZE_PICTURE + size * 2 + int(size == _size))
