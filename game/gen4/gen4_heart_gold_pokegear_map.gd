class_name Gen4HeartGoldPokegearMap
extends Gen4HeartGoldPokegearCard

## The Pokégear's map (`pokegear_map.c`), in two sizes, and behind its other button the sheet where the
## player notes something down about the place under the cursor.

const ARCHIVE: StringName = Gen4HeartGoldTownMapBoard.ARCHIVE
enum Member { TOP_COLOURS = 14, COLOURS = 20, TILES = 26, FRAME = 32 }
enum Note { OPEN, PRESSED, SHUT }
const COLUMN: int = 8
const FRAME_ROWS := Rect2i(0, 0, 32, 20)
const NOTE := Rect2i(0, 21, 6, 7) ## The first of three looks, side by side among the frame's blocks.
const NOTE_AT := Vector2i(26, 2)
const NOTE_TOUCH := Rect2i(216, 16, 32, 48)
const SIZES := Rect2i(18, 21, 6, 9) ## The other button; to its right it is lit.
const SIZES_AT := Vector2i(26, 11)
const SIZES_TOUCH := Rect2i(216, 88, 32, 64)
const MAP_TOUCH := Rect2i(8, 8, 193, 145)
const SLIDE: int = 32
const SLIDES: int = 4
const RISE: int = 28 ## Of the sheet's panel, a step.
const FADE: int = 6
const TURN: StringName = &"SEQ_SE_GS_GEARYBUTTON"

var board: Gen4HeartGoldTownMapBoard
var sheet: Gen4HeartGoldMemoSheet
var _page: Gen4Page
var _where: Dictionary
var _roamers: Gen4FieldRoamers
var _memos: Gen4HeartGoldMemos
var _notes: Gen4HeartGoldTownMapNotes
var _frame: PackedInt32Array
var _pulling: bool = false
var _square: Vector2i ## The board's, while the sheet is there.
var _corner: Vector2i
var _acts: Array[Array] = [] ## `[steps, func(step)]`, one after another; nothing is heard meanwhile.
var _act: int = 0


func _init(page: Gen4Page, game_state: Gen4State, with_skin: int, where: Dictionary, roamers: Gen4FieldRoamers) -> void:
	super(page, game_state, with_skin)
	_page = page
	_where = where
	_roamers = roamers
	_memos = Gen4HeartGoldMemos.new(state)
	colour(ARCHIVE, Member.COLOURS + skin, Member.TOP_COLOURS + skin)
	_frame = Nds2d.screen(files.unpacked(ARCHIVE, Member.FRAME + skin))["entries"]
	_notes = Gen4HeartGoldTownMapNotes.new(top, data, state, &"gear", skin)
	_open_board()


func _open_board() -> void:
	bottom.layer(1).load_tiles(files, ARCHIVE, Member.TILES + skin)
	bottom.layer(1).copy_map(_frame, 32, FRAME_ROWS, Vector2i.ZERO)
	for order: int in range(1, Gen4Surface.LAYERS):
		bottom.set_priority(order, order)
	var rules: Gen4HeartGoldTownMapRules = Gen4HeartGoldTownMapRules.of(data, state)
	rules.inside = _where.get("map", -1)
	var inside: Vector2i = _where.get("inside", Vector2i.ZERO)
	var at: Vector2i = (inside if inside != Vector2i.ZERO else _where.get("block", Vector2i.ZERO)) + Gen4HeartGoldTownMapRules.LOWER
	board = Gen4HeartGoldTownMapBoard.new(bottom, data, state, rules, at, Vector2i(COLUMN, SPRITE_ROW), _gear().get("near", false))
	var places: Array[int] = []
	places.assign(range(Gen4FieldRoamers.GOLD_WHO.size()).map(_roamers.map_of))
	board.show_marks(_memos, places)
	_show_size()
	_look()


func _gear() -> Dictionary:
	return state.extra["gear"]


func _show_size() -> void:
	bottom.layer(1).copy_map(_frame, 32, Rect2i(SIZES.position + Vector2i(SIZES.size.x * int(board.near), 0), SIZES.size), SIZES_AT)


func _show_note(look: Note) -> void:
	bottom.layer(1).copy_map(_frame, 32, Rect2i(NOTE.position + Vector2i(NOTE.size.x * look, 0), NOTE.size), NOTE_AT)


func _here() -> Dictionary: ## The place under the cursor.
	return board.rules.place_at(board.square)


func _look() -> void:
	var place: Dictionary = _here()
	_notes.show_place(place, board.square)
	board.light(int(place.get("map", -1)))
	_show_note(Note.OPEN if Gen4HeartGoldTownMapRules.notable(place) else Note.SHUT)


func busy() -> bool:
	return sheet != null or not _acts.is_empty() or _pulling or board.moving()


func wake(awake: bool) -> void:
	board.cursor.visible = awake


func slide(step: int) -> void:
	_notes.lower(clampi(step - (Gen4HeartGoldPokegearPage.BLACK_STEPS - SLIDES), 0, SLIDES) * SLIDE)


func touch(pad: Gen4Pad) -> bool:
	if _pulling:
		_pulling = pad.touch != Gen4Pad.NO_TOUCH
		if _pulling and not board.moving():
			board.pull(pad.touch)
		return _pulling
	if busy():
		return false
	if pad.touched_in(SIZES_TOUCH):
		_resize()
		return true
	if pad.touched_in(NOTE_TOUCH):
		_note(true)
		return true
	if not pad.touched_in(MAP_TOUCH) or bottom.layer(1).pixel(pad.touch) != 0:
		return false
	heard.append(&"SEQ_SE_GS_GEARMAPTOUCH")
	board.touch(pad.touch)
	_look()
	_pulling = true
	return true


func _resize() -> void:
	board.resize()
	_gear()["near"] = board.near
	_show_size()
	heard.append(&"SEQ_SE_GS_GEARXBUTTON" if board.near else &"SEQ_SE_GS_XBUTTON_SYUKUSHOU")


func press(pad: Gen4Pad) -> bool:
	if busy():
		return false
	if pad.hit(PokeButton.B):
		return true
	if pad.hit(PokeButton.X):
		_resize()
	elif pad.hit(PokeButton.Y):
		_note(false)
	elif board.go(Gen4HeartGoldTownMapBoard.way_of(pad)):
		_look()
	return false


func step(pad: Gen4Pad) -> void:
	if not _acts.is_empty():
		_go_on()
	elif sheet == null:
		board.step()
	else:
		match sheet.step(pad):
			Gen4HeartGoldMemoSheet.Answer.LEAVE: _put_away()
			Gen4HeartGoldMemoSheet.Answer.WORD: _page.fade(0, Gen4Page.DARK, FADE, 1, _ask_word)


func close() -> void:
	board.close()
	_notes.close()
	super()


# --- The sheet -------------------------------------------------------------------------------------------------

func _go_on() -> void:
	_act += 1
	(_acts[0][1] as Callable).call(_act)
	if _act >= int(_acts[0][0]):
		_acts.pop_front()
		_act = 0


func _dim(steps: int) -> void: ## `BeginNormalPaletteFade` of the touch screen alone, so far on its way to black.
	bottom.brightness = Gen4Wipe.brightness(0, Gen4Page.DARK, steps, FADE)


func _note(by_pen: bool) -> void: ## `PokegearMap_AnimateSwitchToMarkingMode`
	var place: Dictionary = _here()
	if not Gen4HeartGoldTownMapRules.notable(place):
		return
	_show_note(Note.PRESSED)
	heard.append(DECIDE)
	_acts = [
		[FADE, func(step: int) -> void:
			_notes.lower(mini(step, SLIDES) * SLIDE)
			_dim(step)],
		[1, func(_step: int) -> void: _open_sheet(int(place["map"]), by_pen)],
		[FADE, func(step: int) -> void: _dim(FADE - step)],
		[1, func(_step: int) -> void: heard.append(TURN)],
		[SLIDES, func(step: int) -> void: sheet.raise((SLIDES - step) * RISE)],
	]


func _open_sheet(map: int, by_pen: bool) -> void:
	_square = board.square
	_corner = board.corner
	board.close()
	bottom.drop(1)
	bottom.layer(0).visible = false
	sheet = Gen4HeartGoldMemoSheet.new(self, _memos, map, by_pen)
	sheet.raise(SLIDES * RISE)


func _put_away() -> void: ## `PokegearMap_AnimateSwitchFromMarkingMode`
	heard.append(TURN)
	_acts = [
		[SLIDES, func(step: int) -> void: sheet.raise(step * RISE)],
		[FADE, _dim],
		[1, func(_step: int) -> void: _close_sheet()],
		[FADE, func(step: int) -> void:
			_notes.lower(maxi(SLIDES - step, 0) * SLIDE)
			_dim(FADE - step)],
	]


func _close_sheet() -> void:
	sheet.close()
	sheet = null
	bottom.layer(0).visible = true
	_open_board()
	board.go_back(_square, _corner)
	_look()


func _ask_word() -> void: ## `Pokegear_MainStep_LaunchDebug`
	_page.open(Gen4WordsPage.for_game(data, state, {"many": 1}), func(answer: Dictionary) -> void:
		for word: Variant in answer.get("words", []):
			sheet.put_word(int(word))
		_page.fade(Gen4Page.DARK, 0))
