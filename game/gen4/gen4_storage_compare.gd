class_name Gen4StorageCompare
extends RefCounted

## Two Pokémon side by side on Sinnoh's lower screen (`compare_graphics.c`): their stats, their
## condition or their moves. The one the hand is over goes to the side that is chosen.

enum Page { STATS, CONDITION, MOVES }
const TILES: int = 132
const COLOURS: int = 133
const MAPS: Array[int] = [129, 130, 131] ## Backgrounds 1 to 3, by page.
const SPRITE_COLOURS: int = 137
const ICON_ROW: int = 4
const HIGHLIGHTS: Array[int] = [7, 8] ## On the upper screen, for either side.
const EDGE: int = 6 ## Columns at either end.
const SCREEN: int = 32
const NAMES: Array[Rect2i] = [Rect2i(3, 1, 9, 2), Rect2i(20, 1, 9, 2)]
const LABELS := Rect2i(13, 4, 6, 16)
const STATS: Array[Rect2i] = [Rect2i(3, 4, 9, 16), Rect2i(20, 4, 9, 16)]
const MOVES: Array[Rect2i] = [Rect2i(1, 4, 11, 12), Rect2i(20, 4, 11, 12)]
const LINE: int = 16
const LINES: int = 8
const MOVE_LINE: int = 24
const MOVE_TOP: int = 4
const STAT_ORDER: Array[int] = [0, 1, 2, 4, 5, 3] ## The Speed is told last.
const TABS: Array[Vector2i] = [Vector2i(0, 184), Vector2i(256, 184)]
const TAB_RADIUS: int = 40
const BUTTON := Vector2i(128, 176)
const BUTTON_TOUCH := Vector2i(128, 178)
const BUTTON_RADIUS: int = 12
const ICONS: Array[Vector2i] = [Vector2i(112, 10), Vector2i(144, 10)]
const CHART := Vector2(128, 100)
const CORNERS: Array[Vector2] = [Vector2(128, 54), Vector2(172, 86), Vector2(155, 136), Vector2(100, 136), Vector2(84, 86)]
const LEAST: float = 0.1
const MOST: float = 256.0
enum Look { CHOSEN, SET, SWITCHING, BUTTON, BUTTON_DOWN, DOT }
enum Touched { NOTHING, LEFT, RIGHT, BUTTON }

var surface: Gen4Surface
var icons: Gen4StorageIcons
var side: int = 0 ## The one chosen.
var page: Page = Page.STATS
var _upper: Gen4Surface
var _mons: Array[Dictionary] = [{}, {}] ## What was last over either side; it stays when the other is chosen.
var _here: bool = false ## The hand is over one.
var _names: Array[Gen4Window] = []
var _windows: Array[Gen4Window] = []
var _tabs: Array[Gen4Sprite] = []
var _pictures: Array[Gen4Sprite] = [null, null]
var _dots: Array[Gen4Sprite] = []
var _button: Gen4Sprite


func _init(screen: Gen4Surface, upper: Gen4Surface, pictures: Gen4StorageIcons) -> void:
	surface = screen
	_upper = upper
	icons = pictures
	surface.colours.load(icons.files, Gen4StorageView.ARCHIVE, _member(COLOURS), 0, 4)
	var tiles: PackedByteArray = Nds2d.characters(icons.files.unpacked(Gen4StorageView.ARCHIVE, _member(TILES)))["pixels"]
	for number: int in MAPS.size():
		surface.layer(number + 1).put_tiles(tiles)
		surface.layer(number + 1).load_map(icons.files, Gen4StorageView.ARCHIVE, _member(MAPS[number]))
	surface.sprite_colours.load(icons.files, Gen4StorageView.ARCHIVE, _member(SPRITE_COLOURS), 0, 3)
	surface.sprite_colours.put(Gen4Pics.icon_colours(icons.data), ICON_ROW * Gen4Palette.ROW, 3 * Gen4Palette.ROW)
	var cells: Gen4Cells = Gen4Cells.open(icons.files, Gen4StorageView.ARCHIVE, _member(134), _member(135), _member(136)).one_row()
	for each: int in TABS.size():
		_names.append(surface.window(0, NAMES[each], each))
		_names[each].colours(15, 14, 0)
		_tabs.append(surface.sprite(cells, Look.CHOSEN, TABS[each], 1, 0))
		_tabs[each].row = each
		_tabs[each].speed = Gen4Sprite.SPEED
	_tabs[1].flip_x = true
	for dot: int in CORNERS.size() * 2:
		_dots.append(surface.sprite(cells, Look.DOT + dot / CORNERS.size(), Vector2i.ZERO, 1, 0))
		_dots[dot].row = dot / CORNERS.size()
	_button = surface.sprite(cells, Look.BUTTON, BUTTON, 1, 0)
	_button.row = 2
	_button.speed = Gen4Sprite.SPEED
	highlight()
	turn_page(Page.STATS)


func _member(number: int) -> int:
	return Gen4StorageIcons.member(icons.data, number)


func highlight() -> void: ## `BoxCompareGraphics_DrawSlotHighlight`
	var map: PackedInt32Array = Nds2d.screen(icons.files.unpacked(Gen4StorageView.ARCHIVE, HIGHLIGHTS[side]))["entries"]
	for left: int in [0, SCREEN - EDGE]:
		_upper.layer(2).copy_map(map, SCREEN, Rect2i(left, 0, EDGE, SCREEN), Vector2i(left, 0))


func switch(switching: bool) -> void: ## To the other side.
	side ^= 1
	_tabs[side ^ 1].play(Look.SWITCHING if switching else Look.SET)
	_tabs[side].play(Look.CHOSEN)
	highlight()


func touched(pad: Gen4Pad) -> Touched:
	var out: Touched = Touched.NOTHING
	if pad.touched:
		for each: int in TABS.size():
			if Vector2(pad.touch).distance_to(Vector2(TABS[each].x - each, TABS[each].y)) <= TAB_RADIUS:
				out = Touched.LEFT + each as Touched
		if Vector2(pad.touch).distance_to(BUTTON_TOUCH) <= BUTTON_RADIUS:
			out = Touched.BUTTON
	return out


func step(pad: Gen4Pad) -> void: ## The button stays down as long as the stylus is on it.
	if pad.touched and touched(pad) == Touched.BUTTON:
		_button.play(Look.BUTTON_DOWN)
	elif pad.touch == Gen4Pad.NO_TOUCH or Vector2(pad.touch).distance_to(BUTTON_TOUCH) > BUTTON_RADIUS:
		_button.play(Look.BUTTON)


func turn_page(to: Page) -> void:
	page = to
	for window: Gen4Window in _windows:
		window.free()
	_windows = []
	for number: int in MAPS.size():
		surface.layer(number + 1).visible = number == page
	if page != Page.CONDITION:
		var labels: Gen4Window = _window(LABELS, 0)
		var says: PackedStringArray = _says()
		for line: int in LINES if page == Page.STATS else 1:
			labels.write_centred(Gen4Font.of(icons.data), says[(Gen4Storage.Says.NATURE if page == Page.STATS else Gen4Storage.Says.MOVE) + line], line * LINE)
		for each: int in 2:
			_window((STATS if page == Page.STATS else MOVES)[each], each)
	for each: int in 2:
		_draw(each)


func _window(area: Rect2i, row: int) -> Gen4Window:
	var out: Gen4Window = surface.window(0, area, row)
	out.colours(15, 14, 0)
	_windows.append(out)
	return out


func _says() -> PackedStringArray:
	return icons.data.gen4_text(Gen4Storage.MESSAGES[Gen4Layout.family(icons.data.id)])


func show(mon: Dictionary) -> void: ## `BoxCompareGraphics_RefreshSelectedSlot`
	_here = not mon.is_empty()
	if _here:
		_mons[side] = icons.storage.rested(mon.duplicate(true))
	if _pictures[side] != null:
		_pictures[side].free()
		_pictures[side] = null
	_names[side].fill(0)
	if _here:
		_names[side].write_centred(Gen4Font.of(icons.data), mon["nickname"])
		_pictures[side] = icons.icon(surface, mon, ICONS[side], 1, 1 - side)
		_pictures[side].modulate = Color.WHITE
		_pictures[side].row += ICON_ROW - Gen4StorageIcons.ROW
	_draw(side)


func _seen(which: int) -> bool:
	return _here if which == side else not _mons[which].is_empty()


func _draw(which: int) -> void:
	var mon: Dictionary = _mons[which] if _seen(which) else {}
	if page == Page.CONDITION or not _dots.is_empty():
		_draw_dots(which, mon if page == Page.CONDITION else {})
	if page == Page.CONDITION:
		return
	var window: Gen4Window = _windows[1 + which]
	window.fill(0)
	if mon.is_empty():
		return
	var lines: PackedStringArray = _stats(mon) if page == Page.STATS else _moves(mon)
	for line: int in lines.size():
		window.write_centred(Gen4Font.of(icons.data), lines[line], line * LINE if page == Page.STATS else MOVE_TOP + line * MOVE_LINE)


func _draw_dots(which: int, mon: Dictionary) -> void: ## Over the other side's.
	for index: int in CORNERS.size():
		var dot: Gen4Sprite = _dots[which * CORNERS.size() + index]
		dot.visible = not mon.is_empty() and not mon["egg"]
		if dot.visible:
			var out: float = LEAST + (1.0 - LEAST) * int(mon["contest"][index]) / MOST
			dot.position = CHART.lerp(CORNERS[index], out).floor()
			dot.z_index = Gen4Surface.depth(1, 0)
			_dots[(1 - which) * CORNERS.size() + index].z_index = Gen4Surface.depth(1, 1)


func _stats(mon: Dictionary) -> PackedStringArray:
	var out := PackedStringArray([icons.data.gen4_names(&"nature_names")[Gen4Mon.nature(mon)], str(mon["level"])])
	for stat: int in STAT_ORDER:
		out.append(str(mon["stats"][stat]))
	return _unknown(LINES) if mon["egg"] else out


func _moves(mon: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	for move: int in mon["moves"]:
		out.append(icons.data.gen4_names(&"move_names")[move] if move != 0 else "")
	return _unknown(out.size()) if mon["egg"] else out


func _unknown(lines: int) -> PackedStringArray:
	var out := PackedStringArray()
	out.resize(lines)
	out.fill(_says()[Gen4Storage.Says.UNKNOWN])
	return out
