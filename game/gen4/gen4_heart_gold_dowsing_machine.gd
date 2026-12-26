class_name Gen4HeartGoldDowsingMachine
extends RefCounted

## HeartGold's Dowsing Machine in place of the lower menu (`overlay_28`): a map of 15 by 15 squares
## about the player. Held on it, the pen lights the squares about itself, the marks of the ring gather
## towards a hidden item, and both redden and beep higher the nearer it is.

const ARCHIVE: StringName = &"a/2/5/1"
const BOARD: int = 0
const TILES: int = 2
const COLOURS: int = 3
const SQUARES: int = 1 ## The map under the board's.
const MARK_CELLS := Vector3i(4, 5, 6)
const MARK_COLOURS: int = 7
const MARK_ROW: int = 4 ## Of the sprites' colours: the buttons have the first four.
const MARK_ROWS: int = 9
const RADIUS: int = 68
const FINE: float = 4096.0 ## The console's sines have twelve bits below the point.
const DISC: int = 72 ## The pen counts within so many pixels of the centre.
const REACH: int = 3 ## Squares lit about the pen, and no more than one further along both ways together.
const CUT: Array[int] = [0x7C1F, 0x7007, 0x6003, 0x4001, 0x4001, 0, 0, 0, 0, 0, 0x4001, 0x4001, 0x6003, 0x7007, 0x7C1F] ## The squares outside the disc, a bit each.
const CORNER := Vector2i(3, 5) ## Of the squares, in tiles.
const DARK_SQUARE: int = 0x1001
const COLDEST: int = 0x306D
const LIT: int = 0x206D ## The first of the others, counted from the coldest.
const BEEP: StringName = &"SEQ_SE_GS_DOWSING_SINGLE"
const BEEPS: int = 11 ## Steps from one to the next.
const SEMITONE: int = 64
const LOWEST: int = 960
const TEXT_ROW: int = 4
const EXIT: int = 21 ## Of the lower menu's texts.
const EXIT_TEXT := Rect2i(26, 2, 6, 2)
const EXIT_LOOK: int = 8 ## The next one under the pen.
const EXIT_AT := Vector2i(0xC8, 0x08)
const EXIT_TOUCH := Rect2i(0xC0, 0x08, 0x3F, 0x1F)
const SHOES_TOUCH := Rect2i(0xB2, 0x56, 0x4A, 0x30)
const A_TOUCH := Rect2i(0x9D, 0x90, 0x62, 0x2C)

var leaving: bool = false ## EXIT is held.
var _page_ref: WeakRef
var _marks: Array[Gen4Sprite] = []
var _angles: Array[int] = [0, 0, 0, 0]
var _aims: Array[int] = [0, 0, 0, 0]
var _next: Array[int] = [0, 0, 0, 0]
var _steps: int = 0
var _placed: bool = false ## The marks are where the pen wants them, and go on from there.
var _warmth: int = 0
var _distance := Gen4DowsingRules.Distance.NONE
var _item: Variant = null
var _lights := PackedInt32Array()
var _pressing: bool = false
var _beep: int = 0
var _a: Gen4Sprite
var _shoes: Gen4Sprite
var _pair: Gen4Sprite
var _exit: Gen4Sprite
var _label: Gen4Window
var _exit_label: Gen4Window
var _says: int = -1
var _on_a: bool = false
var _opening: bool = true ## Its own way in is a task of the field, which hides the buttons otherwise.


func _init(page: Gen4FieldPage) -> void:
	_page_ref = weakref(page)
	_lights.resize(Gen4DowsingRules.GRID * Gen4DowsingRules.GRID)
	var surface: Gen4Surface = page.bottom
	surface.colours.load(page.files, ARCHIVE, COLOURS)
	surface.sprite_colours.load(page.files, Gen4HeartGoldLowerMenuPanel.ARCHIVE, Gen4HeartGoldLowerMenuPanel.COLOURS, 0, MARK_ROW)
	surface.sprite_colours.load(page.files, ARCHIVE, MARK_COLOURS, MARK_ROW, MARK_ROWS)
	for number: int in 3:
		surface.set_priority(number, number)
	for number: int in [1, 2]:
		surface.layer(number).load_tiles(page.files, ARCHIVE, TILES)
	surface.layer(1).load_map(page.files, ARCHIVE, BOARD)
	surface.layer(2).load_map(page.files, ARCHIVE, SQUARES)
	_a = _button(Gen4HeartGoldLowerMenuButtons.A_LOOK, Gen4HeartGoldLowerMenuButtons.A_AT)
	_shoes = _button(Gen4HeartGoldLowerMenuButtons.SHOES_LOOK, Gen4HeartGoldLowerMenuButtons.SHOES_AT, 1)
	_pair = _button(Gen4HeartGoldLowerMenuButtons.PAIR_LOOK[false], Gen4HeartGoldLowerMenuButtons.PAIR_AT)
	_exit = _button(EXIT_LOOK, EXIT_AT)
	_label = _window(Gen4HeartGoldLowerMenuButtons.A_TEXT)
	_exit_label = _window(EXIT_TEXT)
	_write(_exit_label, EXIT)
	var cells: Gen4Cells = Gen4Cells.open(page.files, ARCHIVE, MARK_CELLS.x, MARK_CELLS.y, MARK_CELLS.z).one_row()
	for mark: int in Gen4DowsingRules.MARKS:
		_marks.append(surface.sprite(cells, 0, Vector2i.ZERO, 2))
		_marks[mark].visible = false
	_step_buttons(Gen4Pad.new())


func _page() -> Gen4FieldPage:
	return _page_ref.get_ref()


func _button(look: int, at: Vector2i, order: int = 0) -> Gen4Sprite:
	var page: Gen4FieldPage = _page()
	var of: Vector3i = Gen4HeartGoldLowerMenuPanel.MARK_CELLS
	return page.bottom.sprite(Gen4Cells.open(page.files, Gen4HeartGoldLowerMenuPanel.ARCHIVE, of.x, of.y, of.z), look, at, 1, order)


func _window(area: Rect2i) -> Gen4Window:
	var inks: Vector3i = Gen4HeartGoldLowerMenuButtons.A_INKS
	var out: Gen4Window = _page().bottom.window(0, area, TEXT_ROW)
	out.colours(inks.x, inks.y, inks.z)
	return out


func _write(window: Gen4Window, text: int) -> void:
	window.fill(0)
	window.write(Gen4Font.of(_page().data, Gen4HeartGoldLowerMenuButtons.A_FONT), _page().data.gen4_text(Gen4HeartGoldLowerMenuPanel.TEXTS)[text])


func step(pad: Gen4Pad) -> void: ## `ov28_0225DC2C`
	var on_disc: bool = pad.touch != Gen4Pad.NO_TOUCH and (pad.touch - Gen4DowsingRules.CENTRE).length_squared() < DISC * DISC
	var was_pressing: bool = _pressing
	_opening = _opening and not _page().stands_free()
	_pressing = on_disc and _page().field.idle() and (_pressing or pad.touched)
	if _pressing:
		_look(pad.touch)
		_warmth = mini(_warmth + Gen4DowsingRules.WARMING[_distance], Gen4DowsingRules.WARMTHS[_distance])
		_beeps(pad.touch)
	else:
		_warmth = maxi(_warmth - 1, 0)
		_placed = false
		_beep = 0
		if was_pressing:
			_page().sounds.append({"kind": "stop_sound", "id": BEEP})
	_light(pad.touch)
	_show_marks()
	_move_marks()
	_step_buttons(pad)


func _look(pen: Vector2i) -> void: ## `ov28_0225E1A4`
	_item = Gen4DowsingRules.nearest(_hidden())
	_distance = Gen4DowsingRules.distance_of(_item)
	_aims = Gen4DowsingRules.aims(_distance, pen, _item)
	_steps = Gen4DowsingRules.STEPS[_distance]
	if not _placed:
		_placed = true
		_angles = _aims.duplicate()
		_next = _aims.duplicate()
		_steps = 1
		return
	for mark: int in Gen4DowsingRules.MARKS:
		var way: Vector2i = Gen4DowsingRules.short_way(_angles[mark], _aims[mark])
		_angles[mark] = way.x
		_aims[mark] = way.y
		_next[mark] = Gen4DowsingRules.between(_distance, way.x, way.y)


func _hidden() -> Array[Vector2i]: ## `AllocAndFetchNearbyHiddenItems`: tiles from the player.
	var out: Array[Vector2i] = []
	var field: Gen4Field = _page().field
	var here: Vector3i = field.player.body.tile
	for row: Dictionary in field.events.signs:
		if row.kind == Gen4Events.SignKind.HIDDEN_ITEM and not field.state.flag(field.scripts.hidden_item_flag(row.script)):
			out.append(Vector2i(int(row.x) - here.x, int(row.z) - here.z))
	return out


func _move_marks() -> void: ## `ov28_0225E43C`
	if _steps == 0:
		return
	_steps -= 1
	for mark: int in Gen4DowsingRules.MARKS:
		_angles[mark] = _aims[mark] if _steps == 0 else _next[mark]
		_next[mark] = Gen4DowsingRules.between(_distance, _angles[mark], _aims[mark])
		_marks[mark].tilt = Gen4DowsingRules.index(_angles[mark])
		var turned: Vector2 = Vector2.from_angle(_marks[mark].tilt * TAU / 0x10000) * FINE
		_marks[mark].position = Gen4DowsingRules.CENTRE + Vector2i(roundi(turned.x) * RADIUS >> 12, roundi(turned.y) * RADIUS >> 12)


func _show_marks() -> void: ## `ov28_0225E3BC`
	_warmth = mini(_warmth, Gen4DowsingRules.WARMTHS[_distance]) if _warmth > 0 else 0
	for mark: Gen4Sprite in _marks:
		mark.visible = _warmth > 0
		mark.row = MARK_ROW + 1 + _warmth / 20
		mark.play(_warmth / 10 & 1)


func _light(pen: Vector2i) -> void: ## `ov28_0225E578`
	var under: Vector2i = Gen4DowsingRules.square(pen)
	for index: int in _lights.size():
		var at := Vector2i(index % Gen4DowsingRules.GRID, index / Gen4DowsingRules.GRID)
		if CUT[at.y] >> at.x & 1:
			continue
		var away: Vector2i = (at - under).abs()
		if _pressing and maxi(away.x, away.y) <= REACH and away.x + away.y <= REACH + 1:
			_lights[index] = mini(_lights[index] + 10, Gen4DowsingRules.light(_distance, _item, at))
		else:
			_lights[index] = maxi(_lights[index] - 2, 0)
		var entry: int = DARK_SQUARE
		if _lights[index] > 0:
			entry = LIT + _lights[index] / 10 if _lights[index] >= 10 else COLDEST
		_page().bottom.layer(2).put_entry(CORNER.x + at.x, CORNER.y + at.y, entry)


func _beeps(pen: Vector2i) -> void: ## `ov28_0225E730`
	if _beep == 0:
		var pitch: int = ((_warmth / 10 & 1) + _warmth / 20 * 2) * SEMITONE - LOWEST
		if _distance == Gen4DowsingRules.Distance.HERE:
			pitch += (Gen4DowsingRules.NEAREST - Gen4DowsingRules.steps_off(_item, Gen4DowsingRules.square(pen))) * SEMITONE
		_page().sounds.append({"kind": "sound", "id": BEEP, "pitch": pitch})
	_beep = (_beep + 1) % BEEPS


func _step_buttons(pad: Gen4Pad) -> void:
	var page: Gen4FieldPage = _page()
	var field: Gen4Field = page.field
	var says: int = Gen4HeartGoldStartMenuRules.says(field, page.talk.boxed(), page.stands_free(), _says)
	if says != _says:
		_says = says
		_write(_label, Gen4HeartGoldLowerMenuButtons.SAID[says])
	_on_a = _held(pad, A_TOUCH, _on_a)
	_a.play(Gen4HeartGoldLowerMenuButtons.A_LOOK + int(_on_a))
	if _on_a:
		press_a(pad)
	var hushed: bool = not (field.idle() or _opening)
	leaving = not hushed and _held(pad, EXIT_TOUCH, leaving)
	_exit.visible = not hushed
	_exit_label.visible = not hushed
	_exit.play(EXIT_LOOK + int(leaving))
	_step_shoes(pad, not hushed and field.player.ride != Gen4FieldPlayer.Ride.BIKE)


func _step_shoes(pad: Gen4Pad, shown: bool) -> void: ## `ov28_0225E938`
	var player: Gen4FieldPlayer = _page().field.player
	if shown and pad.touched_in(SHOES_TOUCH):
		player.shoes_lock = not player.shoes_lock
	_shoes.visible = shown
	_pair.visible = shown
	_shoes.play(Gen4HeartGoldLowerMenuButtons.SHOES_LOOK + int(player.shoes_lock))
	_pair.play(Gen4HeartGoldLowerMenuButtons.PAIR_LOOK[player.shoes_lock])


static func _held(pad: Gen4Pad, area: Rect2i, before: bool) -> bool: ## `ov28_0225E8B8`: the pen came down there and rests there.
	return area.has_point(pad.touch) and (before or pad.touched)


static func press_a(pad: Gen4Pad) -> void: ## As if it were the console's.
	if pad.touched and PokeButton.A not in pad.pressed:
		pad.pressed = pad.pressed + ([PokeButton.A] as Array[int])
	if PokeButton.A not in pad.held:
		pad.held = pad.held + ([PokeButton.A] as Array[int])
