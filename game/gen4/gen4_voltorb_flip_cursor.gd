class_name Gen4VoltorbFlipCursor
extends RefCounted

## Where the player is on the board of Voltorb Flip, or on its memo, and what the buttons and the pen ask for
## (`voltorb_flip_input.c`).

enum Asked { NOTHING, CARD, QUIT, BACK, MEMO, MARK }
enum Look { QUIT = 4, MEMO = 7, CARD = 18, PENCIL = 23, PENCIL_AWAY }
enum Spot { BACK = 4, MEMO, QUIT } ## After the four marks.
const MEMO: int = 25 ## Places after the cards'.
const QUIT: int = 26
const SQUARE: int = 32
const CARD := Vector2i(24, 24)
const CORNER := Vector2i(8, 8)
const BUTTONS: Array[Rect2i] = [Rect2i(192, 8, 64, 64), Rect2i(192, 160, 64, 32)]
const BUTTONS_AT: Array[Vector2i] = [Vector2i(224, 40), Vector2i(224, 176)]
const PANEL: Array[Rect2i] = [
	Rect2i(200, 80, 24, 24), Rect2i(224, 80, 24, 24), Rect2i(200, 104, 24, 24), Rect2i(224, 104, 24, 24), Rect2i(224, 128, 24, 24),
	Rect2i(192, 8, 64, 64), Rect2i(192, 160, 64, 32),
]
const LOWER_ROWS: int = 3 ## From this one on the quit button is beside the cards, not the memo's.
const MOVED: StringName = &"SEQ_SE_DP_SELECT"
const ROW: int = 2
const MEMO_ROW: int = 4

var at: int = 0
var mark: int = 0 ## Which one [constant Asked.MARK] is about.
var by_pen: bool = false
var memo_open: bool = false
var heard: StringName = &"" ## What the last [method hear] sounded like.
var _marking: bool = false ## The buttons choose a mark, not a card.
var _spot: int = 0 ## Of the memo, while they do,
var _last_spot: int = 0
var _row: int = 0 ## The row the buttons were last in.
var _hand: Gen4Sprite
var _picker: Gen4Sprite


func _init(hand: Gen4Sprite, picker: Gen4Sprite) -> void:
	_hand = hand
	_picker = picker
	_picker.row = MEMO_ROW
	show(false)
	mark_with_buttons(false)
	_point(0)


func show(on: bool) -> void:
	_hand.visible = on
	_go(0 if not on else at)


func open_memo(on: bool) -> void:
	memo_open = on
	_last_spot = 0
	_point(0)
	_look()


func mark_with_buttons(on: bool) -> void:
	_marking = on
	_picker.visible = on
	_look()
	if not on:
		_last_spot = 0
		_point(0)


func on_card() -> bool:
	return at < MEMO


func hear(pad: Gen4Pad) -> Asked:
	heard = &""
	return _hear_memo(pad) if _marking else _hear_board(pad)


# --- The board -------------------------------------------------------------------------------------------------

func _hear_board(pad: Gen4Pad) -> Asked:
	var before: int = at
	var chosen: int = _chosen(pad)
	by_pen = pad.touched and chosen >= 0
	if chosen == MEMO:
		_go(before if by_pen else 0)
		return Asked.MEMO
	if chosen >= 0:
		return Asked.QUIT if chosen == QUIT else Asked.CARD
	if pad.hit(PokeButton.X):
		if not on_card():
			_go(0)
		return Asked.MEMO
	if pad.hit(PokeButton.B):
		return Asked.BACK
	if memo_open and on_card():
		mark = _panel_at(pad)
		return Asked.MARK if mark >= 0 and mark < Spot.BACK else Asked.NOTHING
	return Asked.NOTHING


func _chosen(pad: Gen4Pad) -> int: ## A place, or -1.
	if pad.touched:
		var touched: int = _place_at(pad.touch)
		if touched >= 0 and touched != MEMO:
			heard = MOVED
			_go(touched)
		if touched >= 0:
			return touched
	for button: int in [PokeButton.UP, PokeButton.DOWN, PokeButton.LEFT, PokeButton.RIGHT]:
		if pad.again(button):
			_move(button)
			return -1
	return at if pad.hit(PokeButton.A) else -1


static func _place_at(pen: Vector2i) -> int:
	for button: int in 2:
		if BUTTONS[button].has_point(pen):
			return MEMO + button
	var card: Vector2i = (pen - CORNER) / SQUARE
	if maxi(card.x, card.y) >= Gen4VoltorbFlip.SIDE or not Rect2i(CORNER + card * SQUARE, CARD).has_point(pen):
		return -1
	return card.y * Gen4VoltorbFlip.SIDE + card.x


func _move(button: int) -> void:
	var to: int = _beside(at, button)
	if to == at:
		return
	if to < MEMO:
		_row = to / Gen4VoltorbFlip.SIDE
	heard = MOVED
	_go(to)


func _beside(place: int, button: int) -> int:
	var side: int = Gen4VoltorbFlip.SIDE
	if place >= MEMO:
		match button:
			PokeButton.UP: return MEMO
			PokeButton.DOWN: return QUIT
			PokeButton.LEFT: return _row * side + side - 1
		return _row * side
	match button:
		PokeButton.UP: return posmod(place - side, Gen4VoltorbFlip.CARDS)
		PokeButton.DOWN: return (place + side) % Gen4VoltorbFlip.CARDS
	var column: int = place % side + (1 if button == PokeButton.RIGHT else -1)
	if column < 0 or column >= side:
		return QUIT if place / side >= LOWER_ROWS else MEMO
	return place / side * side + column


func _go(place: int) -> void:
	at = place
	_hand.position = CORNER + Vector2i(place % Gen4VoltorbFlip.SIDE, place / Gen4VoltorbFlip.SIDE) * SQUARE if on_card() else BUTTONS_AT[place - MEMO]
	_look()


func _look() -> void:
	var look: Look = Look.MEMO if at == MEMO else Look.QUIT
	if on_card():
		look = Look.PENCIL_AWAY if _marking else Look.PENCIL if memo_open else Look.CARD
	_hand.row = MEMO_ROW if memo_open else ROW
	_hand.play(look)


# --- The memo --------------------------------------------------------------------------------------------------

func _hear_memo(pad: Gen4Pad) -> Asked:
	by_pen = false
	if pad.hit(PokeButton.X):
		return Asked.MEMO
	if pad.hit(PokeButton.B) or pad.hit(PokeButton.A) and _spot == Spot.BACK:
		_point(Spot.BACK)
		return Asked.BACK
	if pad.hit(PokeButton.A):
		mark = _spot
		return Asked.MARK
	_move_spot(pad)
	by_pen = true
	var touched: int = _panel_at(pad)
	if touched < 0 or touched == Spot.MEMO or touched == Spot.QUIT:
		return Asked.NOTHING if touched < 0 else Asked.MEMO if touched == Spot.MEMO else Asked.QUIT
	_point(touched)
	mark = touched
	return Asked.BACK if touched == Spot.BACK else Asked.MARK


func _move_spot(pad: Gen4Pad) -> void:
	var to: int = _spot
	if pad.again(PokeButton.DOWN):
		to = mini(_spot + 2, Spot.BACK)
	elif pad.again(PokeButton.LEFT):
		to = maxi(_spot - 1, 0)
	elif pad.again(PokeButton.UP):
		to = _last_spot if _spot == Spot.BACK and _last_spot in [2, 3] else maxi(_spot - 2, 0)
	elif pad.again(PokeButton.RIGHT):
		to = mini(_spot + 1, Spot.BACK)
	if to != _spot:
		_last_spot = _spot
		_point(to)
		heard = MOVED


func _point(spot: int) -> void:
	_spot = spot
	_picker.position = PANEL[spot].position


static func _panel_at(pad: Gen4Pad) -> int:
	return PANEL.find_custom(pad.touched_in)
