class_name Gen5BattleBox
extends RefCounted

## The name, level, condition, HP and Exp. of someone in a battle (`btlv_gauge.c`): several hardware
## sprites whose tiles are replaced by those of one sheet.

enum Part { FRAME, NUMBERS, BAR, LOST, EXP }
const NUMBER_SHEET: int = 0x1B2 ## The sequels' member with the tiles; [method Gen5Arena.member] has the others'.
const FRAMES: Array[int] = [0x1B6, 0x1B3, 0x1BC, 0x1B9] ## The player's, the foe's, and the same of battles with three.
const SHEETS: Dictionary[Part, Vector3i] = {Part.NUMBERS: Vector3i(0x1C8, 0x1C9, 0x1CA), Part.BAR: Vector3i(0x1BF, 0x1C0, 0x1C1), Part.LOST: Vector3i(0x1C2, 0x1C3, 0x1C1),
	Part.EXP: Vector3i(0x1C5, 0x1C6, 0x1C7)}
const PALETTES: Dictionary[StringName, Vector2i] = {&"black": Vector2i(0x1B0, 0x1B1), &"white": Vector2i(0x1B0, 0x1B1), &"black2": Vector2i(0x1AF, 0x1B1),
	&"white2": Vector2i(0x1AE, 0x1B0)} ## And that of those who wait in a rotation battle.
const PLACES: Array[Array] = [[Vector2i(216, 120), Vector2i(44, 40)], [Vector2i(216, 100), Vector2i(48, 28), Vector2i(220, 128), Vector2i(44, 52)],
	[Vector2i(216, 98), Vector2i(48, 20), Vector2i(220, 117), Vector2i(44, 39), Vector2i(224, 136), Vector2i(40, 58)],
	[Vector2i(220, 117), Vector2i(44, 39), Vector2i(216, 98), Vector2i(48, 20), Vector2i(224, 136), Vector2i(40, 58)]]
const ORDERS: Array[Array] = [[0, 0], [3, 3, 0, 0], [6, 6, 3, 3, 0, 0], [3, 3, 6, 6, 0, 0]]
const BAR_BY: Array[Vector2i] = [Vector2i(8, 7), Vector2i(0, 7)] ## From its place: the player's and the foe's,
const STATUS_BY: Array[Vector2i] = [Vector2i(-30, 8), Vector2i(-38, 8)]
const NUMBERS_BY: Array[Vector2i] = [Vector2i(16, 13), Vector2i(16, 7)] ## alone and among three,
const EXP_BY := Vector2i(8, 21)
const AWAY: int = 128
const IN: int = 16
const IN_TICKS: int = 2
const BLANK: int = 0x33 ## Tiles of the sheet:
const DIGITS: int = 0x29
const CAUGHT: int = 0x1B
const SEXES: int = 0x1C
const EXP_TILES: int = 0x20
const LOST_TILES: int = 0x35
const FULL: int = 8
const HP_TILES: int = 6
const EXP_CELLS: int = 10
const NAME_TILES: int = 8
const NAME_FROM: Array[Vector2i] = [Vector2i(1, 7), Vector2i(2, 6)] ## Its first tile of the frame and how many are there before the second half,
const SECOND_HALF: int = 32
const BELOW: int = 8
const SEX_AT: Array[int] = [33, 34]
const LEVEL_AT: Array[int] = [35, 36]
const CAUGHT_AT: int = 9
const NAME_ROOM: int = 48
const INK: int = 1
const SHADOW: int = 4
const TEXT_TOP: int = 5
const STATUS: StringName = &"app_menu"
const STATUS_MEMBERS := Vector4i(12, 13, 16, 11) ## Characters, cells, motion and colours.
const CONDITIONS: Array[int] = [0, 1, 3, 2, 5, 4, 7] ## The icons' sequences, by the condition.
const WAITS: int = 8 ## Sixteenths of black over the icon of one who does.
const BLINKS: int = 18
const RED := Vector3i(16, 0, 0)
const RED_LEVEL: int = 8
const FLASHES: int = 3
const SOUND_TICKS: int = 16
const SWAY_STEP: int = 0x400

class Sheet: ## One of its sprites, whose tiles can be replaced.
	extends Gen4Picture
	var _tiles: Dictionary


	func _init(cells: Gen4Cells, colours: Gen4Palette) -> void:
		_tiles = cells.places(0)
		palette = colours
		show_pixels(cells.image(0).duplicate(), cells.offset(0))


	func put(image: Image, from: Vector2i, tile: int) -> void: ## [param from] in tiles.
		pixels.blit_rect(image, Rect2i(from * FULL, Vector2i.ONE * FULL), _tiles[tile])
		touch()


var data: GameData
var position: int
var panel: Dictionary = {}
var shown: bool = false ## Whether there is someone to tell of,
var visible: bool = true ## and whether an effect lets it be seen.
var figures: bool = false ## HP in figures in the bar's place, where three stand.
var hp := Gen5Meter.new(HP_TILES * FULL)
var exp := Gen5Meter.new(EXP_CELLS * FULL)
var _style: int
var _foe: int
var _place: Vector2i
var _parts: Dictionary[Part, Sheet] = {}
var _status: Gen4Sprite
var _sheet: Image
var _colours: PackedByteArray
var _palette := Gen4Palette.new(Gen4Palette.ROW)
var _by := Vector2i.ZERO
var _slides: int = 0
var _blinks: int = 0
var _was_filled: int = 0
var _flash: Gen5Fade
var _flashes: int = 0
var _sways: bool = false
var _angle: int = 0
var _grown: Dictionary = {} ## What to show once the Exp. bar is full.
var _heard: int = -1 ## Ticks since the Exp.'s sound.


func _init(page: Gen4Page, style: int, slot: int) -> void:
	data = page.data
	position = slot if style == Gen5Arena.Style.SINGLE else slot + Gen5EffectTargets.PAIRED
	_style = style
	_foe = slot & 1
	_place = PLACES[style][slot]
	var of_three: bool = style >= Gen5Arena.Style.TRIPLE
	var waits: bool = style == Gen5Arena.Style.ROTATION and position >= 4
	_sheet = Nds2d.tiles_to_image(Nds2d.characters(_file(NUMBER_SHEET))["pixels"], 1)
	_colours = Nds2d.palette(_file(PALETTES[data.id][int(waits)])).slice(0, Gen4Palette.ROW * 4)
	_palette.put(_colours)
	_flash = Gen5Fade.new(func(now: Gen5Fade) -> void: _palette.put(now.blend(_colours)), Gen5Fade.PALETTES)
	var frame: int = FRAMES[_foe + (2 if of_three else 0)]
	var order: int = ORDERS[style][slot]
	_add(page.top, Part.FRAME, Vector3i(frame, frame + 1, frame + 2), order + 2)
	for part: Part in SHEETS:
		if part == Part.EXP and (_foe == 1 or of_three) or part == Part.NUMBERS and (_foe == 1 or style == Gen5Arena.Style.DOUBLE):
			continue
		_add(page.top, part, SHEETS[part], order + (1 if part in [Part.NUMBERS, Part.BAR] else 0))
	_status = page.top.sprite(Gen4Cells.open(data.gen4_files(), STATUS, STATUS_MEMBERS.x, STATUS_MEMBERS.y, STATUS_MEMBERS.z), 0, _place, 1, order + 1)
	_status.palette = Gen4Palette.new()
	_status.palette.put(Nds2d.palette(data.gen4_files().unpacked(STATUS, STATUS_MEMBERS.w)))
	if waits:
		_status.palette.blend(0, Gen4Palette.ROW, Color.BLACK, WAITS, _status.palette.bytes.duplicate())
	hide()


func _file(number: int) -> PackedByteArray:
	return data.gen4_files().unpacked(&"batt_obj", Gen5Arena.member(Gen5Layout.family(data.id) == Gen5Layout.SECOND, number))


func _add(surface: Gen4Surface, part: Part, members: Vector3i, order: int) -> void:
	var out := Sheet.new(Gen4Cells.from_bytes(_file(members.x), _file(members.y), _file(members.z)), _palette)
	out.z_index = Gen4Surface.depth(1, order)
	surface.add_child(out)
	_parts[part] = out


# --- What it shows --------------------------------------------------------------------------------------------------

func show_panel(values: Dictionary, wild: bool) -> void: ## It slides in.
	panel = values.duplicate()
	hp.put(panel["hp"], panel["max"])
	exp.put(panel.get("exp", 0), panel.get("exp_next", 1))
	_draw_hp()
	_draw_exp()
	_draw_name()
	_draw_level()
	var sex: int = panel.get("gender", 2)
	for row: int in 2:
		_put(Part.FRAME, SEXES + sex * 2 + row if sex < 2 else BLANK, SEX_AT[_foe] + row * BELOW)
	if _foe == 1 and wild:
		_put(Part.FRAME, CAUGHT if panel.get("caught", false) else BLANK, CAUGHT_AT)
	set_condition(panel.get("condition", 0))
	shown = true
	_blinks = 0
	_slides = IN_TICKS
	move(0)
	_settle()


func hide() -> void:
	shown = false
	move(AWAY)
	_settle()


func move(by: int, down: int = 0) -> void: ## To the right on the player's side, to the left on the other.
	_by = Vector2i(-by if _foe == 1 else by, down)
	var at: Vector2i = _place + _by
	_parts[Part.FRAME].position = at
	_parts[Part.BAR].position = at + BAR_BY[_foe]
	_parts[Part.LOST].position = at + BAR_BY[_foe] - Vector2i(HP_TILES * FULL - _was_filled, 0)
	_status.position = at + STATUS_BY[_foe]
	if _parts.has(Part.NUMBERS):
		_parts[Part.NUMBERS].position = at + NUMBERS_BY[int(_style != Gen5Arena.Style.SINGLE)]
	if _parts.has(Part.EXP):
		_parts[Part.EXP].position = at + EXP_BY


func set_visible(on: bool) -> void:
	visible = on
	_settle()


func turn_over() -> void: ## Figures or a bar, for one of the player's three.
	if _style >= Gen5Arena.Style.TRIPLE and _foe == 0 and not hp.moving:
		figures = not figures
		_settle()


func _settle() -> void:
	var seen: bool = shown and visible
	for part: Part in _parts:
		_parts[part].visible = seen
	_parts[Part.LOST].visible = seen and _blinks & 1 != 0 and not figures
	if _style >= Gen5Arena.Style.TRIPLE and _foe == 0:
		_parts[Part.NUMBERS].visible = seen and figures
		_parts[Part.BAR].visible = seen and not figures
	_status.visible = seen and int(panel.get("condition", 0)) > 0


func _put(part: Part, tile: int, to: int) -> void:
	_parts[part].put(_sheet, Vector2i(0, tile), to)


func set_condition(condition: int) -> void: ## 1 to 5, and 6 for a bad poison.
	panel["condition"] = condition
	_status.play(CONDITIONS[condition])
	_settle()


func _draw_name() -> void:
	var font: Gen4Font = Gen5Font.of(data, Gen5Font.MEDIUM)
	var text: String = panel["name"]
	var from: Vector2i = NAME_FROM[_foe]
	var written: Gen4Window = _written(text, Vector2i(2 if font.text_width(text) > NAME_ROOM else FULL, TEXT_TOP), NAME_TILES)
	for index: int in NAME_TILES:
		for row: int in 2:
			var tile: int = from.x + index if index < from.y else SECOND_HALF + index - from.y
			_parts[Part.FRAME].put(written.pixels, Vector2i(index, row), tile + row * BELOW)
	written.free()


func _draw_level() -> void:
	var written: Gen4Window = _written(str(panel["level"]), Vector2i(0, TEXT_TOP), 3)
	for index: int in 3:
		for row: int in 2:
			_parts[Part.FRAME].put(written.pixels, Vector2i(index, row), LEVEL_AT[_foe] + index + row * BELOW)
	written.free()


func _written(text: String, at: Vector2i, wide: int) -> Gen4Window:
	var out := Gen4Window.new(Vector2i(wide, 2))
	out.colours(INK, SHADOW, 0)
	out.write(Gen5Font.of(data, Gen5Font.MEDIUM), text, at.x, at.y)
	return out


func _draw_hp() -> void:
	var filled: int = hp.filled()
	for index: int in HP_TILES:
		_put(Part.BAR, hp.third() * (FULL + 1) + clampi(filled - index * FULL, 0, FULL), index + 1)
		_put(Part.LOST, LOST_TILES + clampi(filled + HP_TILES * FULL - _was_filled - index * FULL, 0, FULL), index)
	if _parts.has(Part.NUMBERS):
		_draw_figures(str(hp.value()).lpad(3), 0)
		_draw_figures(str(hp.most).rpad(3), 4)


func _draw_figures(text: String, to: int) -> void:
	for index: int in text.length():
		_put(Part.NUMBERS, BLANK if text[index] == " " else DIGITS + int(text[index]), to + index)


func _draw_exp() -> void:
	if _parts.has(Part.EXP):
		for index: int in EXP_CELLS:
			_put(Part.EXP, EXP_TILES + clampi(exp.filled() - index * FULL, 0, FULL), index + 1)


# --- What happens to it ---------------------------------------------------------------------------------------------

func change_hp(to: int) -> void:
	_was_filled = hp.filled()
	hp.go(to)
	panel["hp"] = to
	if hp.falls():
		_blinks = 1
		move(_by.x if _foe == 0 else -_by.x)
	_settle()


func change_exp(to: int) -> void:
	exp.go(to)
	panel["exp"] = to
	_heard = 0


func grow(values: Dictionary) -> void: ## Its Exp. bar fills up, and then it is one of a new level's.
	_grown = values.duplicate()
	change_exp(exp.most)


func sway(on: bool) -> void: ## It is the one a target is chosen from.
	_sways = on
	_angle = 0
	if shown:
		move(-IN)


func busy() -> bool:
	return hp.moving or exp.moving or _heard >= 0 or not _grown.is_empty()


func in_danger() -> bool:
	return shown and _foe == 0 and not busy() and int(panel["hp"]) > 0 and hp.third() == 2


func tick(sounds: Callable) -> void: ## A sixtieth of a second. [param sounds] plays one, or stops them all with none.
	if _slides > 0:
		_slides -= 1
		move((_by.x if _foe == 0 else -_by.x) - IN / IN_TICKS)
	if hp.moving:
		if not hp.step() and hp.falls():
			_blinks = BLINKS
		_draw_hp()
		_settle()
	elif _blinks > 0:
		_settle()
		_blinks -= 1
		if _blinks == 0:
			_settle()
	_step_exp(sounds)
	if _sways:
		move(-IN, NdsFixed.sine(_angle) / 0x800)
		_angle = _angle + SWAY_STEP & 0xFFFF
	_step_flash()
	_status.advance(1.0)


func _step_exp(sounds: Callable) -> void:
	if exp.moving:
		if _heard == 0:
			sounds.call(&"SEQ_SE_EXP")
		exp.step(exp.pace())
		_draw_exp()
	elif not _grown.is_empty():
		sounds.call(&"SEQ_SE_EXPMAX")
		var next: Dictionary = _grown
		_grown = {}
		panel.merge(next, true)
		hp.put(panel["hp"], panel["max"])
		exp.put(0, panel.get("exp_next", 1))
		_draw_hp()
		_draw_exp()
		_draw_level()
	if _heard >= 0:
		_heard = mini(_heard + 1, SOUND_TICKS)
		if _heard == SOUND_TICKS and not exp.moving:
			sounds.call(&"")
			_heard = -1


func _step_flash() -> void:
	if _flash.running:
		_flash.tick()
	elif _flash.level == RED_LEVEL:
		_flash.start(RED_LEVEL, 0, 0, RED)
	elif hp.moving and hp.falls() and _flashes < FLASHES:
		_flashes += 1
		_flash.start(0, RED_LEVEL, 0, RED)
	elif not hp.moving:
		_flashes = 0


func close() -> void:
	for part: Part in _parts:
		_parts[part].queue_free()
	_status.queue_free()
