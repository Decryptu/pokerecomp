class_name Gen5ManualList
extends Gen5Buttons

## The manual's buttons (`manual_list.c`): six at once, their neighbours peeping in, and a slider when there are more.

const SEEN: int = 6
const COLUMNS := Vector2i(2, 28) ## From, and how many.
const WIDE_COLUMNS := Vector2i(1, 30)
const RISE: int = 12 ## Dots that the rows are above their tiles.
const FAINT: int = 0x1CE7 ## The ink of the neighbours.
enum Look { SLIDER, NEW }
const LOOKS := Vector3i(3, 7, 8) ## Members with the tiles, the cells and the motions.
const LOOK_COLOURS: int = 1
const MARK_AT := Vector2i(0, 4)
const SLIDER := Vector3i(240, 17, 135) ## Its column, and as high and as low as it goes.
const SLIDER_AREA := Rect2i(240, 17, 8, 134)
const TRACK := Vector2i(25, 144)

var cursor: int = 0
var scroll: int = 0
var _rise: int
var _items: Array ## `[name, new]`
var _data: GameData
var _tiles: PackedByteArray
var _marks: Array[Gen4Sprite] = []
var _slider: Gen4Sprite
var _held: bool = false
var _follows: bool = false ## The cursor was once out of sight while the slider moved, and stays on the first row.


func _init(surface: Gen4Surface, data: GameData, number: int, items: Array, place: Vector2i, pen: bool, wide: bool = false) -> void: ## [param place] is a scroll and a cursor.
	var columns: Vector2i = WIDE_COLUMNS if wide else COLUMNS
	_rise = 0 if wide else RISE
	_items = items
	_data = data
	scroll = place.x
	cursor = place.y
	by_pen = pen
	_tiles = Nds2d.characters(data.gen4_files().unpacked(Gen5Common.ARCHIVE, FRAME))["pixels"]
	surface.sprite_colours.load(data.gen4_files(), Gen5Manual.ARCHIVE, LOOK_COLOURS, 0, 1)
	var cells: Gen4Cells = Gen4Cells.open(data.gen4_files(), Gen5Manual.ARCHIVE, LOOKS.x, LOOKS.y, LOOKS.z)
	var rows: Array = range(SEEN + 2).map(func(index: int) -> Array: return ["", index])
	super(surface, data, number, rows, Vector2i(columns.x, 0), columns.y, true)
	for index: int in rows.size():
		_windows[index].position.y -= _rise
		_marks.append(surface.sprite(cells, Look.NEW, MARK_AT + Vector2i(0, _windows[index].position.y), 2))
		_marks[index].speed = Gen4Sprite.SPEED
	for row: int in 2:
		_colours.set_colour(row * Gen4Palette.ROW + MOVE_INK, Gen4Palette.colour_of(FAINT))
	_slider = surface.sprite(cells, Look.SLIDER, Vector2i(SLIDER.x, _slider_y()), 3)
	_slider.visible = _items.size() > SEEN
	_fill()


func _last_scroll() -> int:
	return maxi(_items.size() - SEEN, 0)


func _fill() -> void:
	for index: int in _windows.size():
		var item: int = scroll + index - 1
		var there: bool = item >= 0 and item < _items.size()
		_windows[index].visible = there
		_marks[index].visible = there and bool(_items[item][1])
		if there:
			_rows[index] = [_items[item][0], item, MOVE_INK if index in [0, _windows.size() - 1] else INK]
			_write(index, _tiles, Gen5Font.of(_data))
	at = cursor - scroll + 1
	_light(not by_pen)


func step(pad: Gen4Pad) -> int:
	if is_chosen() or not _slide(pad):
		return super(pad)
	pulse()
	return NOTHING


func _pen(pad: Gen4Pad) -> bool:
	for index: int in range(1, SEEN + 1):
		var area: Rect2i = _place(index)
		if _windows[index].visible and pad.touched_in(Rect2i(area.position * Nds2d.TILE - Vector2i(0, _rise), area.size * Nds2d.TILE)):
			by_pen = true
			_follows = false
			cursor = scroll + index - 1
			choose(index)
			return true
	return false


func _keys(pad: Gen4Pad) -> void:
	if by_pen:
		if not pad.pressed.is_empty() and not pad.hit(PokeButton.B) and not pad.hit(PokeButton.X):
			by_pen = false
			_follows = false
			heard = MOVED
			_light(true)
	elif pad.hit(PokeButton.A):
		choose(at)
	else:
		_move(pad)


func _move(pad: Gen4Pad) -> void:
	var to: int = cursor
	var last: int = _items.size() - 1
	if pad.again(PokeButton.UP) or pad.again(PokeButton.DOWN):
		to = posmod(cursor + (-1 if pad.again(PokeButton.UP) else 1), last + 1)
		scroll = clampi(scroll, maxi(to - SEEN + 1, 0), to)
	elif pad.again(PokeButton.L) or pad.again(PokeButton.LEFT):
		to = maxi(cursor - SEEN, 0)
		scroll = maxi(scroll - SEEN, 0)
	elif pad.again(PokeButton.R) or pad.again(PokeButton.RIGHT):
		to = mini(cursor + SEEN, last)
		scroll = mini(scroll + SEEN, _last_scroll())
	if to != cursor:
		cursor = to
		heard = MOVED
		_slider.position.y = _slider_y()
		_fill()


func _slide(pad: Gen4Pad) -> bool: ## Whether the slider is held.
	heard = &""
	if not _slider.visible:
		return false
	if not _held:
		if not pad.touched_in(SLIDER_AREA):
			return false
		_held = true
		by_pen = true
		heard = MOVED
	elif pad.touch == Gen4Pad.NO_TOUCH:
		_held = false
		return true
	_slider.position.y = clampi(pad.touch.y - 8, SLIDER.y, SLIDER.z)
	var to: int = _scroll_at(pad.touch.y)
	if to != scroll:
		scroll = to
		heard = MOVED
		if _follows or cursor < scroll or cursor >= scroll + SEEN:
			cursor = scroll
			_follows = true
	_fill()
	return true


func _edge(index: int) -> int:
	return index * (TRACK.y - TRACK.x) / (_last_scroll() + 1) + TRACK.x


func _scroll_at(y: int) -> int:
	for index: int in _last_scroll():
		if y < _edge(index + 1):
			return index
	return _last_scroll()


func _slider_y() -> int:
	if scroll == 0:
		return SLIDER.y
	return SLIDER.z if scroll == _last_scroll() else clampi((_edge(scroll) + _edge(scroll + 1)) / 2 - 8, SLIDER.y, SLIDER.z)


func close() -> void:
	for sprite: Gen4Sprite in _marks + [_slider] as Array[Gen4Sprite]:
		Gen4Talk.drop(sprite)
	_marks.clear()
	super()
