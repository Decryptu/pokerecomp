class_name Gen4AlphPuzzlePage
extends Gen4Page

## A picture of the Ruins of Alph in pieces, put together with the pen (`alph_puzzle.c`): a tap turns a stone, holding
## it carries it. [member result] is `{"solved": bool}`, the picture's flag being set by then.

enum State { FREE, TOUCHED, CARRIED, TURNING, QUITTING, SOLVED }
enum Member { STONE_COLOURS, BUTTON, BUTTON_CELLS, BUTTON_MOTIONS, STONES, STONE_CELLS = 8, STONE_MOTIONS, COLOURS, TILES, BOARD_MAP, MARKS, WALL_MAP, SLAB_MAP }
enum Mark { NONE, OVER, LEFT, HOME } ## Of a square: under the stone, where it was taken, both.
enum Look { PLAIN, PRESSED, DIMMED, HAND } ## Sequences of the button's cells, the last one's the mark under the pen.
const ARCHIVE: StringName = &"annon_puzzle_gra"
const BANK: int = 2
const FLAG: int = 0x977 ## `FLAG_SYS_ALPH_PUZZLE_KABUTO`, the other pictures' after it.
const TALK: int = 0
const MARKED: int = 2
const GROUND: int = 3
const SQUARE: int = 32
const BOARD := Rect2i(32, 0, 192, 192)
const MIDDLE := Vector2i(48, 16) ## Of the first square.
const REACH := Rect2i(48, 16, 160, 160) ## The pen carries a stone no further.
const LIFT := Vector2i(-2, -2) ## A stone in the hand.
const LEAN: Array[Vector2i] = [Vector2i.ZERO, Vector2i(-1, 0), Vector2i(-1, -1), Vector2i(0, -1)] ## What a turned one is off by.
const QUARTER: int = 0x4000
const TURN_STEP: int = 0x800
const HELD: int = 2 ## Steps the pen stays down before a stone comes along.
const HINT := Rect2i(4, 15, 24, 6) ## In tiles, as the ones after it.
const QUIT := Rect2i(26, 21, 6, 3)
const BOX := Rect2i(2, 19, 27, 4)
const ANSWERS := Vector2i(25, 10)
const ANSWERS_TILE: int = 31
const ANSWERS_ROW: int = 6
const QUIT_AREA := Rect2i(209, 169, 46, 22)
const BUTTON_AT := Vector2i(208, 168)
const LABEL_ROW: int = 3
const BOX_ROW: int = 4
const LABEL_INKS: Array[Vector2i] = [Vector2i(1, 2), Vector2i(3, 4), Vector2i(5, 6)]
const HINT_INK := Vector2i(2, 1)
const GLOW := Vector2i(0x2B, 5) ## The colours that whiten once it is whole, and how many.
const GLOW_STEPS: int = 16
enum Entry { QUIT, HINTS, ASK = 5 }

var _state: State = State.FREE
var _game: Gen4State
var _picture: int
var _puzzle: Gen4AlphPuzzle
var _stones: Array[Gen4Sprite] = []
var _button: Gen4Sprite
var _hand: Gen4Sprite
var _label: Gen4Window
var _marks: Dictionary
var _held: int = Gen4AlphPuzzle.NONE
var _over := Gen4AlphPuzzle.NOWHERE ## The square under the stone in the hand.
var _timer: int = 0
var _plain: PackedByteArray ## The stones' own colours.
var _box: Gen4Window
var _printer: Gen4Printer
var _prompt: Gen4YesNoPrompt


func _init(game_data: GameData, game_state: Gen4State, picture: int) -> void:
	super(game_data)
	_game = game_state
	_picture = picture
	_puzzle = Gen4AlphPuzzle.read(files.member(Gen4AlphPuzzle.TABLE), picture)
	for screen: Gen4Surface in [top, bottom]:
		screen.colours.load(files, ARCHIVE, Member.COLOURS)
		for number: int in [MARKED, GROUND]:
			screen.layer(number).load_tiles(files, ARCHIVE, Member.TILES)
	top.layer(GROUND).load_map(files, ARCHIVE, Member.WALL_MAP)
	top.layer(MARKED).load_map(files, ARCHIVE, Member.SLAB_MAP)
	bottom.layer(GROUND).load_map(files, ARCHIVE, Member.BOARD_MAP)
	bottom.colours.load(files, &"font", int(Gen4Font.TEXT_COLOURS[&"heartgold"]) + 1, BOX_ROW, 1)
	_marks = Nds2d.screen(files.unpacked(ARCHIVE, Member.MARKS))
	var hint: Gen4Window = top.window(TALK, HINT, LABEL_ROW)
	hint.colours(HINT_INK.x, HINT_INK.y, 0)
	hint.write(Gen4Font.of(data, Gen4Font.BUTTONS), data.gen4_text(BANK)[Entry.HINTS + picture])
	_label = bottom.window(MARKED, QUIT, LABEL_ROW)
	_open_sprites()
	_show_button(Look.PLAIN)
	fade(DARK, 0)


func _open_sprites() -> void:
	bottom.sprite_colours.load(files, ARCHIVE, Member.STONE_COLOURS)
	_plain = bottom.sprite_colours.bytes.duplicate()
	var buttons: Gen4Cells = Gen4Cells.open(files, ARCHIVE, Member.BUTTON, Member.BUTTON_CELLS, Member.BUTTON_MOTIONS)
	_button = bottom.sprite(buttons, Look.PLAIN, BUTTON_AT, 3, 3)
	_hand = bottom.sprite(buttons, Look.HAND, BUTTON_AT, 2, 1)
	_hand.visible = false
	var cells: Gen4Cells = Gen4Cells.open(files, ARCHIVE, Member.STONES + _picture, Member.STONE_CELLS, Member.STONE_MOTIONS)
	for stone: int in Gen4AlphPuzzle.STONES:
		_stones.append(bottom.sprite(cells, stone, Vector2i.ZERO, 2, 2))
		_lay(stone)


func step(pad: Gen4Pad) -> void:
	bottom.step_sprites()
	if fading():
		return
	match _state:
		State.FREE: _listen(pad)
		State.TOUCHED: _wait_for_pen(pad)
		State.CARRIED: _carry(pad)
		State.TURNING: _turn()
		State.QUITTING: _ask(pad)
		State.SOLVED: _glow()


# --- The stones ------------------------------------------------------------------------------------------------

func _listen(pad: Gen4Pad) -> void:
	if not pad.touched:
		return
	if QUIT_AREA.has_point(pad.touch):
		sound(&"SEQ_SE_DP_SELECT")
		_show_button(Look.PRESSED)
		_state = State.QUITTING
	elif BOARD.has_point(pad.touch):
		var stone: int = _puzzle.loose_at((pad.touch - BOARD.position) / SQUARE)
		if stone != Gen4AlphPuzzle.NONE:
			sound(&"SEQ_SE_GS_SEKIBAN_SENTAKU")
			_take(stone)


func _take(stone: int) -> void:
	_held = stone
	_timer = 0
	_state = State.TOUCHED
	_show_button(Look.DIMMED)
	_hand.position = MIDDLE + _puzzle.squares[stone] * SQUARE
	_hand.visible = true
	_stones[stone].z_index = Gen4Surface.depth(2, 0)
	_stones[stone].position += Vector2(LIFT)


func _wait_for_pen(pad: Gen4Pad) -> void: ## `AlphPuzzleMainSeq_PickupTile`
	if pad.touch == Gen4Pad.NO_TOUCH:
		_timer = 0
		sound(&"SEQ_SE_GS_SEKIBAN_KAITEN")
		_state = State.TURNING
	elif _timer < HELD:
		_timer += 1
	else:
		_over = _puzzle.squares[_held] ## Its mark waits for the first move: the game writes it without sending it.
		_state = State.CARRIED


func _carry(pad: Gen4Pad) -> void:
	var home: Vector2i = _puzzle.squares[_held]
	if pad.touch == Gen4Pad.NO_TOUCH:
		_mark(home, Mark.NONE)
		_mark(_over, Mark.NONE)
		if _over == Gen4AlphPuzzle.NOWHERE:
			sound(&"SEQ_SE_DP_BOX01")
		else:
			sound(&"SEQ_SE_GS_SEKIBAN_SENTAKU")
			_puzzle.squares[_held] = _over
		_let_go()
		return
	var pen: Vector2i = pad.touch.clamp(REACH.position, REACH.end)
	_hand.position = pen
	_stones[_held].position = pen + LIFT + LEAN[_puzzle.turns[_held]]
	var square: Vector2i = _puzzle.landing(_held, (pen - BOARD.position) / SQUARE)
	if square != _over:
		_mark(_over, Mark.LEFT if _over == home else Mark.NONE)
		if square != Gen4AlphPuzzle.NOWHERE:
			_mark(square, Mark.HOME if square == home else Mark.OVER)
		_over = square


func _turn() -> void:
	if _timer < QUARTER / TURN_STEP:
		_stones[_held].tilt = _puzzle.turns[_held] * QUARTER + _timer * TURN_STEP
		_timer += 1
		return
	_puzzle.turn(_held)
	_let_go()


func _let_go() -> void:
	_stones[_held].z_index = Gen4Surface.depth(2, 2)
	_lay(_held)
	_hand.visible = false
	_show_button(Look.PLAIN)
	_over = Gen4AlphPuzzle.NOWHERE
	_held = Gen4AlphPuzzle.NONE
	_timer = 0
	_state = State.FREE
	if _puzzle.solved():
		sound(&"SEQ_SE_GS_PUZZLETOKU")
		_state = State.SOLVED


func _lay(stone: int) -> void:
	_stones[stone].position = MIDDLE + _puzzle.squares[stone] * SQUARE + LEAN[_puzzle.turns[stone]]
	_stones[stone].tilt = _puzzle.turns[stone] * QUARTER


func _mark(square: Vector2i, mark: Mark) -> void:
	var at := Vector2i(square.x * 4 + 4, square.y * 4)
	if mark == Mark.NONE:
		bottom.layer(MARKED).fill(Rect2i(at, Vector2i(4, 4)), 0)
	else:
		bottom.layer(MARKED).copy_map(_marks["entries"], _marks["width"], Rect2i((mark - 1) * 4, 0, 4, 4), at)


func _glow() -> void: ## `AlphPuzzleMainSeq_Clear`: white and back, then dark.
	_timer += 1
	if _timer <= GLOW_STEPS * 2 + 1:
		var white: int = GLOW_STEPS - absi(GLOW_STEPS + 1 - _timer)
		bottom.sprite_colours.blend(GLOW.x, GLOW.y, Color.WHITE, white, _plain)
	else:
		_game.set_flag(FLAG + _picture)
		leave({"solved": true})


# --- Quitting --------------------------------------------------------------------------------------------------

func _show_button(look: Look) -> void:
	_button.play(look, look == Look.PRESSED)
	_button.speed = 1.0 if look == Look.PRESSED else 0.0
	_label.fill(0)
	_label.colours(LABEL_INKS[look].x, LABEL_INKS[look].y, 0)
	_label.write_centred(Gen4Font.of(data, Gen4Font.BUTTONS), data.gen4_text(BANK)[Entry.QUIT], 4)


func _ask(pad: Gen4Pad) -> void:
	if _box == null:
		if _button.finished():
			_show_button(Look.PLAIN)
			_say()
	elif _prompt == null:
		_printer.step(pad)
		if _printer.done:
			_prompt = Gen4YesNoPrompt.new(bottom, data, TALK, ANSWERS, ANSWERS_TILE, ANSWERS_ROW, false, true)
	else:
		_hear(pad)


func _say() -> void:
	_box = bottom.window(TALK, BOX, BOX_ROW)
	_box.frame(data, Gen4Window.Frame.MESSAGE, int(_game.options.get("frame", 0)))
	_box.fill(Gen4Font.PAPER)
	_printer = Gen4Printer.new(_box, Gen4Font.of(data, Gen4Font.MESSAGE), data.gen4_text(BANK)[Entry.ASK])
	_printer.speed = Gen4Printer.SPEEDS[clampi(int(_game.options.get("text_speed", 1)), 0, 2)]


func _hear(pad: Gen4Pad) -> void:
	var said: int = _prompt.step(pad)
	if _prompt.heard != &"":
		sound(_prompt.heard)
	if said == Gen4List.NOTHING:
		return
	_prompt.close()
	_prompt = null
	_box.free()
	_box = null
	_state = State.FREE
	if said == Gen4YesNoPrompt.YES:
		leave({"solved": false})
