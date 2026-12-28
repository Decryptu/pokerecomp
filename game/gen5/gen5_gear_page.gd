class_name Gen5GearPage
extends Gen4SequencePage
## What the pages behind the C-Gear's buttons share: a plate that glides by under its frame, and the messages over both.

enum { MESSAGE, WORDS, FRAME, GROUND } ## The lower backgrounds.
const PRIORITIES: Array[int] = [0, 0, 2, 3]
const PLATE: StringName = &"gsync_menu"
const PLATE_TILES: int = 4
const PLATE_MAP: int = 9
const PLATE_MIX := Vector2i(15, 4)
const TEXT_ROW: int = 8
const DIM: int = 6 ## Sixteenths of black behind a question,
const DIM_ROWS: int = 9 ## in so many rows of colours.
const DIM_SPRITE_ROWS: int = 14
const BOX := Rect2i(1, 3, 30, 4)
const ANSWERS := Vector2i(32, 14)
const LEADING: int = 2 ## Of a line, below its letters.
const FADE: int = 6
const PRESSED: StringName = &"SEQ_SE_SYS_69"
const LEFT: StringName = &"SEQ_SE_SYS_70"

var state: Gen4State
var how: Dictionary
var _box: Gen5Window
var _own: PackedByteArray
var _sprites_own: PackedByteArray


func _init(from: GameData, of: Gen4State, more: Dictionary = {}) -> void:
	super(from)
	state = of
	how = more


func _lay_plate(colours: int, map: int) -> void:
	for number: int in PRIORITIES.size():
		bottom.set_priority(number, PRIORITIES[number])
	bottom.colours.load(files, PLATE, colours)
	bottom.colours.put(Gen5Font.colours_of(data, Gen5Font.Colours.SYSTEM), TEXT_ROW * Gen4Palette.ROW)
	for layer: int in [GROUND, FRAME]:
		bottom.layer(layer).load_tiles(files, PLATE, PLATE_TILES)
	bottom.layer(GROUND).load_map(files, PLATE, PLATE_MAP)
	bottom.layer(FRAME).load_map(files, PLATE, map)
	bottom.layer(FRAME).mix(PLATE_MIX.x, PLATE_MIX.y)


func step(buttons: Gen4Pad) -> void:
	super(buttons)
	bottom.layer(GROUND).scroll.y -= 1
	for screen: Gen4Surface in [top, bottom]:
		screen.step_sprites()


func halfway() -> bool:
	bottom.layer(GROUND).scroll.y -= 1
	return true


func _write(area: Rect2i, text: String, centre := Vector2i(-1, -1)) -> Gen4Window: ## In white; [param centre] in dots, or from the corner on.
	var font: Gen4Font = Gen5Font.of(data)
	var lines: PackedStringArray = text.split("\n")
	var out: Gen4Window = bottom.window(WORDS, area, TEXT_ROW)
	out.fill(0)
	out.colours(15, 2, 0)
	var wide: int = 0
	for line: String in lines:
		wide = maxi(wide, font.text_width(line))
	var at: Vector2i = Vector2i.ZERO if centre.x < 0 else centre - Vector2i(wide, lines.size() * Gen4Font.HEIGHT - LEADING) / 2
	for index: int in lines.size():
		out.write(font, lines[index], at.x, at.y + index * Gen4Font.HEIGHT)
	return out


func _moving(screen: Gen4Surface, cells: Gen4Cells, sequence: int, at: Vector2i, priority: int, through: Vector2i = PLATE_MIX) -> Gen4Sprite:
	var out: Gen4Sprite = screen.sprite(cells, sequence, at, priority)
	out.speed = Gen4Sprite.SPEED
	out.parts = through
	return out


func _say(text: String, high: int = BOX.size.y) -> void: ## Until it is all there.
	_open_box(Rect2i(BOX.position, Vector2i(BOX.size.x, high)))
	var printer := Gen5Printer.new(_box, Gen5Font.of(data), text)
	printer.ticks = 2
	printer.speed = clampi(int(state.options.get("text_speed", 1)), 0, 2)
	printer.by_touch = true
	while not printer.done:
		printer.step(pad)
		if printer.pressed:
			sound(&"SEQ_SE_MESSAGE")
		await clock.stepped


func _show(text: String, area: Rect2i = BOX, at := Vector2i.ZERO) -> void: ## At once.
	_open_box(area)
	Gen5Printer.new(_box, Gen5Font.of(data), text, at).finish()


func _open_box(area: Rect2i) -> void:
	_close_box()
	_box = Gen5Window.open(bottom, data, MESSAGE, area, Gen5Font.Colours.SYSTEM)
	_box.dress_up(data, Gen5Window.Edge.SYSTEM)
	_box.fill(Gen4Font.PAPER)


func _close_box() -> void:
	Gen4Talk.drop(_box)
	_box = null


func _dim(on: bool) -> void:
	if on:
		_own = bottom.colours.bytes.duplicate()
		_sprites_own = bottom.sprite_colours.bytes.duplicate()
		bottom.colours.blend(0, DIM_ROWS * Gen4Palette.ROW, Color.BLACK, DIM, _own)
		bottom.sprite_colours.blend(0, DIM_SPRITE_ROWS * Gen4Palette.ROW, Color.BLACK, DIM, _sprites_own)
	else:
		bottom.colours.put(_own)
		bottom.sprite_colours.put(_sprites_own)
		_own.clear()
		_sprites_own.clear()


func _choose(rows: Array, corner: Vector2i = ANSWERS, wide: int = Gen5Buttons.WIDE) -> int:
	var menu := Gen5Buttons.new(bottom, data, MESSAGE, rows, corner, wide)
	menu.by_pen = true
	menu.locked = true
	menu.point(0)
	var chosen: int = Gen5Buttons.NOTHING
	while chosen == Gen5Buttons.NOTHING:
		await clock.stepped
		if _still():
			chosen = menu.step(pad)
			if menu.heard != &"":
				sound(menu.heard)
	menu.close()
	return chosen


func _touched() -> void: ## Waits for the pen.
	await clock.until(func() -> bool: return pad.touched)


func _leave(result: Dictionary) -> void:
	fade(0, DARK, FADE, 1, finish.bind(result))
