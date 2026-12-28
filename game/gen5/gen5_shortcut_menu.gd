class_name Gen5ShortcutMenu
extends RefCounted
## The list of registered things that the Y button brings over the field (`shortcut_menu.c`); SELECT puts one of them in another place.

const NOTHING: int = Gen4List.NOTHING
const CANCEL: int = Gen4List.CANCEL
const ARCHIVE: StringName = &"shortcut_menu"
const TEXTS: Dictionary[StringName, int] = {Gen5Layout.FIRST: 173, Gen5Layout.SECOND: 365}
const LAYER: int = 1
const ROWS: int = 5
const LINES := Rect2i(1, 13, 30, 2) ## The first, in tiles. Half a row is seen above it, and half a row under the last.
const SEEN := Rect2i(1, 12, 30, 12)
const TEXT_X: int = 13
const INKS := Vector3i(1, 2, 15)
const HEAD := Rect2i(0, 11, 32, 1)
enum Row { HEAD = 10, TEXT, LIT } ## Of colours, and the members that they come from:
const TEXT_COLOURS: int = 0
const HEAD_COLOURS: int = 6
const MARK_COLOURS: int = 4
const TILES: int = 5
const MAP: int = 7
const MARK: Array[int] = [3, 2, 1] ## The line between two rows, and its ends:
const MARKS: Array[int] = [128, 10, 246]
const THROUGH := Vector2i(12, 4) ## Sixteenths of it, and of the field.
const SLIDE: int = 4 ## Ticks,
const FAR: int = 192 ## from below the screen.
const HEARD_MOVE: StringName = &"SEQ_SE_SELECT1"
const HEARD_CHOICE: StringName = &"SEQ_SE_DECIDE1"
const HEARD_END: StringName = &"SEQ_SE_CANCEL1"

var place := Vector2i.ZERO ## The first row shown, and the cursor's among those shown.
var heard: StringName = &""
var _page: Gen4Page
var _state: Gen4State
var _texts: PackedStringArray
var _numbers: Array
var _lines: Array[Gen4Window] = []
var _marks: Array[Gen4Sprite] = []
var _moved: int = NOTHING ## The one that is put elsewhere, by its place in the whole list.
var _after_all: bool = false ## It would go under the last.
var _slide: int = 0
var _leaves: bool = false


func _init(page: Gen4Page, state: Gen4State, at: Vector2i, slides: bool) -> void:
	_page = page
	_state = state
	var family: StringName = Gen5Layout.family(page.data.id)
	_texts = page.data.gen4_text(TEXTS[family])
	_numbers = Gen5Shortcuts.numbered(family == Gen5Layout.FIRST)
	var top: Gen4Surface = page.top
	top.colours.load(page.files, ARCHIVE, TEXT_COLOURS, Row.TEXT, 2)
	top.colours.load(page.files, ARCHIVE, HEAD_COLOURS, Row.HEAD, 1)
	var layer: Gen4Layer = top.layer(LAYER)
	layer.load_tiles(page.files, ARCHIVE, TILES)
	layer.load_map(page.files, ARCHIVE, MAP)
	layer.repaint(HEAD, Row.HEAD)
	layer.add_up(THROUGH.x, THROUGH.y)
	for index: int in range(-1, ROWS + 1):
		var area := Rect2i(LINES.position + Vector2i(0, LINES.size.y * index), LINES.size)
		var line: Gen4Window = top.window(LAYER, area.intersection(SEEN), Row.TEXT)
		line.modulate.a = THROUGH.x / 16.0
		_lines.append(line)
	var colours := Gen4Palette.new(Gen4Palette.ROW)
	colours.load(page.files, ARCHIVE, MARK_COLOURS, 0, 1)
	var cells: Gen4Cells = Gen4Cells.open(page.files, ARCHIVE, MARK[0], MARK[1], MARK[2])
	for index: int in MARKS.size():
		var mark: Gen4Sprite = top.sprite(cells, index, Vector2i(MARKS[index], 0))
		mark.palette = colours
		mark.speed = Gen4Sprite.SPEED
		mark.visible = false
		_marks.append(mark)
	_slide = SLIDE if slides else 0
	_put(at.x + at.y)
	_draw()
	_lay()


func _put(index: int) -> void: ## The cursor on that one of them all.
	var count: int = Gen5Shortcuts.listed(_state).size()
	index = clampi(index, 0, count - 1)
	place.x = 0 if count <= ROWS else clampi(index - (ROWS + 1) / 2, 0, count - ROWS)
	place.y = index - place.x


func _draw() -> void:
	var listed: Array[int] = Gen5Shortcuts.listed(_state)
	for index: int in range(-1, ROWS + 1):
		var line: Gen4Window = _lines[index + 1]
		var number: int = place.x + index
		line.row = Row.LIT if number == (_moved if _moved != NOTHING else place.x + place.y) else Row.TEXT
		line.colours(INKS.x, INKS.y, INKS.z)
		line.fill(INKS.z)
		if number >= 0 and number < listed.size():
			var text: String = _texts[_numbers.find(listed[number])]
			Gen5Printer.new(line, Gen5Font.of(_page.data), text, Vector2i(TEXT_X, -Nds2d.TILE if index < 0 else 0)).finish()
	for mark: Gen4Sprite in _marks:
		mark.visible = _moved != NOTHING
		mark.position.y = (LINES.position.y + LINES.size.y * (place.y + int(_after_all))) * Nds2d.TILE


func _lay() -> void:
	_page.top.layer(LAYER).position.y = FAR * _slide / SLIDE


func close() -> void:
	for node: Node in _page.top.layer(LAYER).get_children() + (_marks as Array):
		Gen4Talk.drop(node)
	_page.top.drop(LAYER)


func leave() -> void: ## Down again; [method step] tells when it is over.
	_leaves = true


func step(pad: Gen4Pad) -> int: ## A [enum Gen5Shortcuts.Kind], [constant CANCEL] once it is gone, or [constant NOTHING].
	heard = &""
	if _leaves:
		_slide += 1
		_lay()
		return CANCEL if _slide >= SLIDE else NOTHING
	if _slide > 0:
		_slide = maxi(_slide - 2, 0)
		_lay()
		return NOTHING
	if pad.again(PokeButton.UP) or pad.again(PokeButton.DOWN):
		_move(-1 if pad.again(PokeButton.UP) else 1)
	elif pad.hit(PokeButton.B) or pad.hit(PokeButton.X):
		heard = HEARD_END
		if _moved == NOTHING:
			leave()
		_moved = NOTHING
		_draw()
	elif pad.hit(PokeButton.SELECT) and _moved == NOTHING:
		if Gen5Shortcuts.listed(_state).size() > 1:
			heard = HEARD_CHOICE
			_moved = place.x + place.y
			_draw()
	elif pad.hit(PokeButton.A) or pad.hit(PokeButton.Y) or pad.hit(PokeButton.SELECT):
		heard = HEARD_CHOICE
		if _moved == NOTHING:
			return Gen5Shortcuts.listed(_state)[place.x + place.y]
		_set_down()
	return NOTHING


func _move(way: int) -> void: ## Past either end to the other, by way of the place under the last if one is put elsewhere.
	var last: int = Gen5Shortcuts.listed(_state).size() - 1
	var index: int = place.x + place.y
	heard = HEARD_MOVE
	if _after_all and way < 0:
		_after_all = false
	elif _moved != NOTHING and way > 0 and index == last and not _after_all:
		_after_all = true
	elif index == (0 if way < 0 else last):
		_after_all = _moved != NOTHING and way < 0
		_put(last if way < 0 else 0)
	else:
		_step_to(way)
	_draw()


func _step_to(way: int) -> void: ## The cursor stays near the middle while the rows move under it.
	var shown: int = mini(ROWS, Gen5Shortcuts.listed(_state).size())
	var end: int = Gen5Shortcuts.listed(_state).size() - shown if way > 0 else 0
	var middle: int = (shown + 1) / 2 if way > 0 else shown - (shown + 1) / 2 - 1
	if place.x == end or (place.y < middle if way > 0 else place.y > middle):
		place.y += way
	else:
		place.x += way


func _set_down() -> void:
	var index: int = place.x + place.y
	var to: int = Gen5Shortcuts.listed(_state).size() - 1 if _after_all else index - int(index > _moved)
	Gen5Shortcuts.move(_state, _moved, to)
	_moved = NOTHING
	_after_all = false
	_put(to)
	_draw()
