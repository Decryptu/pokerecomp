class_name Gen4HeartGoldMemoSheet
extends RefCounted

## Where a place on the Pokégear's map is noted down (`PokegearMap_SetBgParam_MarkingsMode`): four signs, each beside a
## word of the easy chat, over a bin and the eight signs there are. The pen drags them; the pad picks one and puts it down.
## The cursor counts a sign and its word one after the other, then the way out.

enum Answer { STAY, WORD, LEAVE } ## WORD asks for one, for [member slot].
enum Hold { NOTHING, SIGN, SLOT } ## One of the eight signs, or what stands in a slot.
enum Member { CHARACTERS = 1, CELLS, ANIMATIONS, SIGN_CHARACTERS, SIGN_CELLS, SIGN_ANIMATIONS, BOX_CHARACTERS, BOX_CELLS, BOX_ANIMATIONS, TILES = 26, PANEL = 38, BACK = 44 }
enum Layer { NAME = 1, PANEL, BACK }
enum Look { ARROW = 3, CORNER = 5 }
enum Row { SIGN, BOX, CORNER, TEXT } ## Of the sprites' colours, from the map's first.
enum Order { TEXT = 3, SPRITE }

const ARCHIVE: StringName = Gen4HeartGoldTownMapBoard.ARCHIVE
const SLOTS: int = Gen4HeartGoldMemos.SLOTS
const PANEL := Rect2i(0, 0, 32, 14)
const BIN: Array[Rect2i] = [Rect2i(14, 16, 8, 5), Rect2i(22, 16, 8, 5)] ## Shut and open.
const BIN_AT := Vector2i(5, 8)
const EXIT_PRESSED := Rect2i(7, 16, 6, 5)
const EXIT_AT := Vector2i(23, 8)
const NAME := Rect2i(3, 0, 12, 3)
const NAME_ROW: int = 10
const NAME_Y: int = 5
const SIGN_AT := Vector2i(32, 32)
const BOX_AT := Vector2i(40, 31)
const APART := Vector2i(104, 21)
const TEXT_AT := Vector2i(4, -6) ## From the box around it.
const TEXT := Vector2i(11, 2)
const POOL_AT := Vector2i(40, 132)
const POOL_APART := Vector2i(24, 0)
const ARROW_AT := Vector2i(128, 108)
const EXIT: int = SLOTS * 2
const NEXT: Dictionary[int, Array] = { ## Where the cursor goes from each place.
	PokeButton.LEFT: [3, 0, 1, 2, 7, 4, 5, 6, EXIT], PokeButton.RIGHT: [1, 2, 3, 0, 5, 6, 7, 4, EXIT],
	PokeButton.UP: [4, 5, 6, EXIT, 0, 1, 2, 3, 7], PokeButton.DOWN: [4, 5, 6, 7, 0, 1, 2, EXIT, 3],
}
const SIGN_FRAME := Rect2i(-6, -6, 12, 12) ## The cursor's corners about each thing it is on.
const BOX_FRAME := Rect2i(6, -6, 74, 12)
const POOL_FRAME := Rect2i(-8, -8, 16, 16)
const EXIT_FRAME := Rect2i(192, 75, 32, 12)
const BIN_FRAME := Rect2i(54, 72, 36, 18)
const SIGN_TOUCH := Rect2i(24, 24, 16, 20)
const BOX_TOUCH := Rect2i(40, 24, 88, 20)
const TOUCH_APART := Vector2i(104, 20)
const POOL_TOUCH := Rect2i(32, 124, 16, 16)
const EXIT_TOUCH := Rect2i(192, 64, 40, 40)
const BIN_TOUCH := Rect2i(44, 68, 56, 28)
const PUT: StringName = &"SEQ_SE_GS_GEARSEALHAMERU"
const TAKEN: StringName = &"SEQ_SE_GS_GEARSEALGRAB"
const THROWN: StringName = &"SEQ_SE_GS_GEARGOMIBAKO"

var slot: int = 0
var _bottom: Gen4Surface
var _data: GameData
var _memos: Gen4HeartGoldMemos
var _map: int
var _heard: Array[StringName] ## The card's.
var _panel: PackedInt32Array
var _signs: Array[Gen4Sprite] = []
var _boxes: Array[Gen4Sprite] = []
var _words: Array[Gen4Sprite] = []
var _pool: Array[Gen4Sprite] = []
var _corners: Array[Gen4Sprite] = [] ## Four about the place chosen, then four about where the pad puts something.
var _arrow: Gen4Sprite
var _raised: int = 0
var _at: int = 0 ## The cursor's place.
var _picked: int = 0 ## Of the eight signs, by the pad.
var _pen: bool
var _holds: Hold = Hold.NOTHING
var _held: int = 0 ## Which of the eight signs or which place, by the pen.
var _grip: Vector2i ## From the pen to what it drags.
var _last: Vector2i


func _init(card: Gen4HeartGoldPokegearCard, memos: Gen4HeartGoldMemos, map: int, by_pen: bool) -> void:
	_bottom = card.bottom
	_data = card.data
	_heard = card.heard
	_memos = memos
	_map = map
	_pen = by_pen
	var files: Gen4Files = card.files
	for number: int in Layer.values():
		_bottom.layer(number).load_tiles(files, ARCHIVE, Member.TILES + card.skin)
	_bottom.layer(Layer.BACK).load_map(files, ARCHIVE, Member.BACK + card.skin)
	_panel = Nds2d.screen(files.unpacked(ARCHIVE, Member.PANEL + card.skin))["entries"]
	_bottom.layer(Layer.PANEL).copy_map(_panel, 32, PANEL, Vector2i.ZERO)
	var name: Gen4Window = _bottom.window(Layer.NAME, NAME, NAME_ROW)
	name.colours(1, 2, 0)
	name.write(Gen4Font.of(_data), Gen4HeartGoldTownMapNotes.named(_data, map), 0, NAME_Y)
	_open_sprites(files)
	_show_cursor()
	show_all()


func _open_sprites(files: Gen4Files) -> void: ## `PokegearMap_CreateAuxSprites_MarkingsMode`
	var own: Gen4Cells = Gen4Cells.open(files, ARCHIVE, Member.CHARACTERS, Member.CELLS, Member.ANIMATIONS).one_row()
	var signs: Gen4Cells = Gen4Cells.open(files, ARCHIVE, Member.SIGN_CHARACTERS, Member.SIGN_CELLS, Member.SIGN_ANIMATIONS).one_row()
	var boxes: Gen4Cells = Gen4Cells.open(files, ARCHIVE, Member.BOX_CHARACTERS, Member.BOX_CELLS, Member.BOX_ANIMATIONS).one_row()
	for index: int in SLOTS:
		_signs.append(_sprite(signs, 0, Row.SIGN))
		_boxes.append(_sprite(boxes, 0, Row.BOX))
		_words.append(_sprite(boxes, 0, Row.TEXT, Order.TEXT))
	for index: int in Gen4HeartGoldMemos.SIGNS:
		_pool.append(_sprite(signs, 0, Row.SIGN))
		_pool[index].position = POOL_AT + POOL_APART * index
		_pool[index].set_frame(index)
	_arrow = _sprite(own, Look.ARROW, Row.SIGN)
	_arrow.position = ARROW_AT
	_arrow.speed = Gen4Sprite.SPEED
	for index: int in Gen4HeartGoldPokegearPage.CORNERS.size() * 2:
		_corners.append(_sprite(own, Look.CORNER + index % 4, Row.CORNER))
		_corners[index].speed = Gen4Sprite.SPEED


func _sprite(cells: Gen4Cells, look: int, row: Row, order: Order = Order.SPRITE) -> Gen4Sprite:
	var out: Gen4Sprite = _bottom.sprite(cells, look, Vector2i.ZERO, 0, order)
	out.row = Gen4HeartGoldPokegearCard.SPRITE_ROW + row
	return out


func close() -> void:
	for sprite: Gen4Sprite in _signs + _boxes + _words + _pool + _corners + ([_arrow] as Array[Gen4Sprite]):
		sprite.queue_free()
	for number: int in Layer.values():
		_bottom.drop(number)


func raise(dots: int) -> void: ## The panel with its slots, off the upper edge or back in its place.
	_raised = dots
	for number: int in [Layer.NAME, Layer.PANEL]:
		_bottom.layer(number).position.y = -dots
	_arrow.visible = dots == 0
	for index: int in SLOTS:
		_stand(index)
	_show_cursor()


func _stand(index: int) -> void: ## Puts a slot's sign and word back where they belong.
	var by: Vector2i = _step_to(index) * APART - Vector2i(0, _raised)
	_signs[index].position = SIGN_AT + by
	_signs[index].z_index = Gen4Surface.depth(0, Order.SPRITE)
	_move_word(index, BOX_AT + by)
	_boxes[index].z_index = Gen4Surface.depth(0, Order.SPRITE)
	_words[index].z_index = Gen4Surface.depth(0, Order.TEXT)


func _move_word(index: int, to: Vector2i) -> void:
	_boxes[index].position = to
	_words[index].position = to + TEXT_AT + TEXT * Nds2d.TILE / 2


static func _step_to(index: int) -> Vector2i:
	return Vector2i(index % 2, index / 2)


func show_all() -> void: ## `PokegearMap_PrintSelectedMapDetail`
	for index: int in SLOTS:
		var number: int = _memos.read(_map, Gen4HeartGoldMemos.Kind.SIGN, index)
		_signs[index].visible = number != Gen4HeartGoldMemos.NONE
		if _signs[index].visible:
			_signs[index].set_frame(number)
		var word: int = _memos.read(_map, Gen4HeartGoldMemos.Kind.WORD, index)
		_words[index].visible = word != Gen4HeartGoldMemos.NONE
		if _words[index].visible:
			_words[index].show_cells(_lettering(Gen4Words.word(_data, word)))


func put_word(word: int) -> void: ## In [member slot], from the easy chat.
	_memos.write(_map, Gen4HeartGoldMemos.Kind.WORD, slot, word)
	show_all()


func _lettering(text: String) -> Gen4Cells:
	var window := Gen4Window.new(TEXT)
	window.fill(0)
	window.colours(3, 4, 0)
	window.write(Gen4Font.of(_data), text)
	var size: Vector2i = TEXT * Nds2d.TILE
	var out: Gen4Cells = Gen4Cells.picture(window.pixels.get_data(), size.x, size.y)
	window.free()
	return out


func _show_bin(open: bool) -> void:
	_bottom.layer(Layer.PANEL).copy_map(_panel, 32, BIN[int(open)], BIN_AT)


# --- The cursor ------------------------------------------------------------------------------------------------

func _show_cursor() -> void: ## About its place and, while the pad holds something, about where that would go.
	var kind: Gen4HeartGoldMemos.Kind = _at % 2 as Gen4HeartGoldMemos.Kind
	var around: Rect2i = EXIT_FRAME
	if _at < EXIT:
		around = SIGN_FRAME if kind == Gen4HeartGoldMemos.Kind.SIGN else BOX_FRAME
		around.position += (SIGN_AT if kind == Gen4HeartGoldMemos.Kind.SIGN else BOX_AT) + _step_to(_at / 2) * APART
	_put_corners(0, around, not _pen and _raised == 0)
	var target: Rect2i = BIN_FRAME
	if _holds == Hold.SIGN:
		target = Rect2i(POOL_FRAME.position + POOL_AT + POOL_APART * _picked, POOL_FRAME.size)
	_put_corners(4, target, not _pen and _holds != Hold.NOTHING)
	for index: int in 4:
		if _holds != Hold.NOTHING:
			_corners[index].set_frame(0)
		_corners[index].playing = _holds == Hold.NOTHING


func _put_corners(first: int, around: Rect2i, shown: bool) -> void:
	for index: int in 4:
		_corners[first + index].position = around.position + Vector2i(index / 2, index % 2) * around.size
		_corners[first + index].visible = shown


# --- What is done ----------------------------------------------------------------------------------------------

func step(pad: Gen4Pad) -> Answer: ## `PokegearMap_MainTask_HandleInput_MarkingMode`
	if pad.touch != Gen4Pad.NO_TOUCH:
		_last = pad.touch
	if _pen and _holds != Hold.NOTHING:
		_drag(pad.touch)
	elif _holds == Hold.NOTHING and pad.touched and _is_something(pad.touch):
		_take_up(true)
		return _grab(pad.touch)
	elif _pen and not pad.pressed.is_empty():
		_take_up(false)
		_heard.append(Gen4HeartGoldPokegearCard.CURSOR)
	elif _holds != Hold.NOTHING:
		_place(pad)
	elif not _pen:
		return _choose(pad)
	return Answer.STAY


func _take_up(pen: bool) -> void:
	_pen = pen
	_show_cursor()


func _choose(pad: Gen4Pad) -> Answer: ## `PokegearMap_HandleKeyInput_SelectMarkingsSlot`
	if pad.hit(PokeButton.B):
		_heard.append(Gen4HeartGoldPokegearCard.CANCEL)
		return Answer.LEAVE
	if pad.hit(PokeButton.A):
		_heard.append(Gen4HeartGoldPokegearCard.DECIDE)
		return Answer.LEAVE if _at == EXIT else _open(_at)
	for button: int in NEXT:
		if pad.hit(button):
			_heard.append(Gen4HeartGoldPokegearCard.CURSOR)
			_at = NEXT[button][_at]
			_show_cursor()
			break
	return Answer.STAY


func _is_set(place: int) -> bool:
	return _memos.read(_map, place % 2 as Gen4HeartGoldMemos.Kind, place / 2) != Gen4HeartGoldMemos.NONE


func _open(place: int) -> Answer:
	if not _is_set(place) and place % 2 == Gen4HeartGoldMemos.Kind.WORD:
		slot = place / 2
		_at = place
		_show_cursor()
		return Answer.WORD
	_holds = Hold.SLOT if _is_set(place) else Hold.SIGN
	_picked = 0
	_show_bin(_holds == Hold.SLOT)
	_show_cursor()
	return Answer.STAY


func _place(pad: Gen4Pad) -> void: ## What the pad holds: a sign for the slot, or the slot for the bin.
	if pad.hit(PokeButton.A):
		if _holds == Hold.SIGN:
			_heard.append(Gen4HeartGoldPokegearCard.DECIDE)
			_memos.write(_map, Gen4HeartGoldMemos.Kind.SIGN, _at / 2, _picked)
		else:
			_heard.append(THROWN)
			_memos.remove(_map, _at % 2 as Gen4HeartGoldMemos.Kind, _at / 2)
			_let_go()
		show_all()
	elif pad.hit(PokeButton.B) or pad.touched:
		_heard.append(Gen4HeartGoldPokegearCard.CANCEL)
		_let_go()
		_take_up(pad.touched)
	elif _holds == Hold.SIGN and (pad.hit(PokeButton.LEFT) or pad.hit(PokeButton.RIGHT)):
		_heard.append(Gen4HeartGoldPokegearCard.CURSOR)
		_picked = posmod(_picked + (1 if pad.hit(PokeButton.RIGHT) else -1), Gen4HeartGoldMemos.SIGNS)
		_show_cursor()


func _let_go() -> void:
	_holds = Hold.NOTHING
	_show_bin(false)
	_show_cursor()


# --- The pen ---------------------------------------------------------------------------------------------------

static func place_under(pen: Vector2i) -> int: ## Counted as the cursor does, or -1.
	for index: int in SLOTS:
		var by: Vector2i = _step_to(index) * TOUCH_APART
		for kind: int in 2:
			var area: Rect2i = [SIGN_TOUCH, BOX_TOUCH][kind]
			if Rect2i(area.position + by, area.size).has_point(pen):
				return index * 2 + kind
	return EXIT if EXIT_TOUCH.has_point(pen) else -1


static func sign_under(pen: Vector2i) -> int: ## Which of the eight, or -1.
	for index: int in Gen4HeartGoldMemos.SIGNS:
		if Rect2i(POOL_TOUCH.position + POOL_APART * index, POOL_TOUCH.size).has_point(pen):
			return index
	return -1


func _is_something(pen: Vector2i) -> bool:
	return place_under(pen) >= 0 or sign_under(pen) >= 0


func _grab(pen: Vector2i) -> Answer: ## `PokegearMap_HandleTouchInput_SelectMarkingsSlot`
	var place: int = place_under(pen)
	if place == EXIT:
		_bottom.layer(Layer.PANEL).copy_map(_panel, 32, EXIT_PRESSED, EXIT_AT)
		_heard.append(Gen4HeartGoldPokegearCard.CANCEL)
		return Answer.LEAVE
	if place < 0:
		_holds = Hold.SIGN
		_held = sign_under(pen)
		_pool[_held].z_index = Gen4Surface.depth(0, 1)
	elif _is_set(place):
		_holds = Hold.SLOT
		_held = place
		_lift(place, pen)
	elif place % 2 == Gen4HeartGoldMemos.Kind.WORD:
		_heard.append(Gen4HeartGoldPokegearCard.DECIDE)
		return _open(place)
	else:
		return Answer.STAY
	_heard.append(TAKEN)
	return Answer.STAY


func _lift(place: int, pen: Vector2i) -> void: ## Over all the others; a word where the pen took it, a sign by its middle.
	_grip = Vector2i.ZERO
	if place % 2 == Gen4HeartGoldMemos.Kind.SIGN:
		_signs[place / 2].z_index = Gen4Surface.depth(0, 1)
	else:
		_grip = BOX_AT + _step_to(place / 2) * APART - pen
		_boxes[place / 2].z_index = Gen4Surface.depth(0, 1)
		_words[place / 2].z_index = Gen4Surface.depth(0, 0)


func _drag(pen: Vector2i) -> void:
	if pen == Gen4Pad.NO_TOUCH:
		if _holds == Hold.SIGN:
			_drop_sign()
		else:
			_drop_slot()
		_let_go()
		show_all()
	elif _holds == Hold.SIGN:
		_pool[_held].position = pen
	else:
		_show_bin(BIN_TOUCH.has_point(pen))
		if _held % 2 == Gen4HeartGoldMemos.Kind.SIGN:
			_signs[_held / 2].position = pen
		else:
			_move_word(_held / 2, pen + _grip)


func _drop_sign() -> void: ## `PokegearMap_HandleTouchInput_DragItemFromPool`
	var to: int = place_under(_last)
	if to >= 0 and to < EXIT and to % 2 == Gen4HeartGoldMemos.Kind.SIGN:
		_memos.write(_map, Gen4HeartGoldMemos.Kind.SIGN, to / 2, _held)
	_pool[_held].position = POOL_AT + POOL_APART * _held
	_pool[_held].z_index = Gen4Surface.depth(0, Order.SPRITE)
	_heard.append(PUT)


func _drop_slot() -> void: ## `PokegearMap_HandleTouchInput_DragMarkingSlot`: two of a kind change places.
	var kind: Gen4HeartGoldMemos.Kind = _held % 2 as Gen4HeartGoldMemos.Kind
	var to: int = place_under(_last)
	if BIN_TOUCH.has_point(_last):
		_memos.remove(_map, kind, _held / 2)
	elif to >= 0 and to < EXIT and to % 2 == kind and to != _held:
		_memos.swap(_map, kind, _held / 2, to / 2)
	_stand(_held / 2)
	_heard.append(THROWN if BIN_TOUCH.has_point(_last) else PUT)
