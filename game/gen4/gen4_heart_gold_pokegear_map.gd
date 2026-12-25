class_name Gen4HeartGoldPokegearMap
extends Gen4HeartGoldPokegearCard

## The Pokégear's map (`pokegear_map.c`), in two sizes. What the player may note down about a place
## is not here yet, and its button stays grey.

const ARCHIVE: StringName = Gen4HeartGoldTownMapBoard.ARCHIVE
enum Member { TOP_COLOURS = 14, COLOURS = 20, TILES = 26, FRAME = 32 }
const COLUMN: int = 8
const FRAME_ROWS := Rect2i(0, 0, 32, 20)
const NOTE := Rect2i(12, 21, 6, 7) ## The grey button among the frame's blocks.
const NOTE_AT := Vector2i(26, 2)
const SIZES := Rect2i(18, 21, 6, 9) ## The other button; to its right it is lit.
const SIZES_AT := Vector2i(26, 11)
const SIZES_TOUCH := Rect2i(216, 88, 32, 64)
const MAP_TOUCH := Rect2i(8, 8, 193, 145)
const SLIDE: int = 32
const SLIDES: int = 4

var board: Gen4HeartGoldTownMapBoard
var _notes: Gen4HeartGoldTownMapNotes
var _frame: PackedInt32Array
var _pulling: bool = false


func _init(page: Gen4Page, game_state: Gen4State, with_skin: int, where: Dictionary) -> void:
	super(page, game_state, with_skin)
	colour(ARCHIVE, Member.COLOURS + skin, Member.TOP_COLOURS + skin)
	bottom.layer(1).load_tiles(files, ARCHIVE, Member.TILES + skin)
	_frame = Nds2d.screen(files.unpacked(ARCHIVE, Member.FRAME + skin))["entries"]
	bottom.layer(1).copy_map(_frame, 32, FRAME_ROWS, Vector2i.ZERO)
	bottom.layer(1).copy_map(_frame, 32, NOTE, NOTE_AT)
	for order: int in range(1, Gen4Surface.LAYERS):
		bottom.set_priority(order, order)
	_notes = Gen4HeartGoldTownMapNotes.new(top, data, &"gear", skin)
	var rules: Gen4HeartGoldTownMapRules = Gen4HeartGoldTownMapRules.of(data, state)
	rules.inside = where.get("map", -1)
	var inside: Vector2i = where.get("inside", Vector2i.ZERO)
	var at: Vector2i = (inside if inside != Vector2i.ZERO else where.get("block", Vector2i.ZERO)) + Gen4HeartGoldTownMapRules.LOWER
	board = Gen4HeartGoldTownMapBoard.new(bottom, data, state, rules, at, Vector2i(COLUMN, SPRITE_ROW), _gear().get("near", false))
	_show_size()
	_look()


func _gear() -> Dictionary:
	return state.extra["gear"]


func _show_size() -> void:
	bottom.layer(1).copy_map(_frame, 32, Rect2i(SIZES.position + Vector2i(SIZES.size.x * int(board.near), 0), SIZES.size), SIZES_AT)


func _look() -> void:
	var place: Dictionary = board.rules.place_at(board.square)
	_notes.show_place(place, board.square)
	board.light(int(place.get("map", -1)))


func busy() -> bool:
	return _pulling or board.moving()


func wake(awake: bool) -> void:
	board.cursor.visible = awake


func slide(step: int) -> void:
	_notes.lower(clampi(step - (Gen4HeartGoldPokegearPage.BLACK_STEPS - SLIDES), 0, SLIDES) * SLIDE)


func touch(pad: Gen4Pad) -> bool:
	if board.moving():
		return false
	if _pulling:
		_pulling = pad.touch != Gen4Pad.NO_TOUCH
		if _pulling:
			board.pull(pad.touch)
		return _pulling
	if pad.touched_in(SIZES_TOUCH):
		_resize()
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
	if board.moving():
		return false
	if pad.hit(PokeButton.B):
		return true
	if pad.hit(PokeButton.X):
		_resize()
	elif board.go(Gen4HeartGoldTownMapBoard.way_of(pad)):
		_look()
	return false


func step(_pad: Gen4Pad) -> void:
	board.step()


func close() -> void:
	board.close()
	super()
