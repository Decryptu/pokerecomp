class_name Gen5PartyPanels
extends Gen4PartyPanels

## The six plates of Unova's party screen, on the touch screen: they let the backdrop through, and the
## one under the cursor glows.

enum Here {
	TEXT_COLOURS = 0, SPRITES = 4, OTHER_COLOURS = 5, COLOURS = 6, BALLS = 8, FRAMES = 11, PLATES = 12, OTHER = 14, BACK = 15, PLATE_MAP = 18, OTHER_MAP = 19,
	BACK_MAP = 20, BALL_CELLS = 22, FRAME_CELLS = 23, BALL_MOTIONS = 25, FRAME_MOTIONS = 26,
} ## Of `plist_gra`.
enum PlateRow { PLAIN = 3, FAINTED, MARKED, CHOSEN, CHOSEN_FAINTED, CHOSEN_MARKED }
enum Row5 { ICONS = 3, HELD = 6, STATUS = 7, HP = 8, TOUCH = 9 } ## Of the sprites' palettes, after the balls' three.
const EGG_NAME_HERE: int = 650
const BAR_ROW: int = 11
const TEXT_ROW: int = 13
const SPOTS: Array[Vector2i] = [Vector2i(0, 1), Vector2i(16, 2), Vector2i(0, 7), Vector2i(16, 8), Vector2i(0, 13), Vector2i(16, 14)]
const MAP_CORNERS: Array[Vector2i] = [Vector2i(0, 1), Vector2i(16, 2), Vector2i(0, 19)] ## Of the first plate's map, the others', and an empty place's.
const LETTING_THROUGH := Vector2i(16, 10)
const BALL_AT := Vector2i(16, 16)
const ICON_AT: Array[Vector2i] = [Vector2i(24, 16), Vector2i(26, 19)] ## And under the cursor.
const HP_AT := Vector2i(84, 28)
const HELD_AT := Vector2i(32, 24)
const STATUS_AT := Vector2i(32, 42)
const CURSOR_AT := Vector2i(64, 24)
const NAME_AT := Vector2i(41, 9)
const GENDER_AT := Vector2i(105, 9)
const LEVEL_AT := Vector2i(9, 35)
const HP_TEXT := Vector2i(57, 35)
const SLASH_AT := Vector2i(82, 35)
const MOST_HP_AT := Vector2i(91, 35)
const COMMENT_AT := Vector2i(46, 31)
const LEARN_AT := Vector2i(29, 31)
const BAR_AT := Vector2i(61, 27)
const INKS: Array[Vector2i] = [Vector2i(5, 6), Vector2i(3, 4), Vector2i(1, 2)] ## Male, female, and all the rest.
const SIGNS: Array[String] = ["⑭", "⑮"]
const BAR_INKS: Dictionary[Icon, int] = {Icon.STILL: 14, Icon.FULL: 10, Icon.GREEN: 10, Icon.YELLOW: 12, Icon.RED: 14}
const HOP: int = 6
const HOP_STEPS: int = 5 ## Up, then as many down.
const FLASH: int = 12 ## Vertical blanks after the cursor moved.
const GLOW_FIRST: int = 2
const GLOW: Array[int] = [0x7FF4, 0x7FFF, 0x7BE9]
const DULL: Array[int] = [0x4A0A, 0x5EF7, 0x4140]
const GLOW_PACE: int = 0x800

var still: bool = false: ## The plate under the cursor stops glowing, under a menu.
	set(value):
		still = value
		_turn = 0xC000 if value else _turn
		stage.layer(PANEL_LAYER).add_up(LETTING_THROUGH.x, 0 if value else LETTING_THROUGH.y)
var _hp_marks: Array[Gen4Sprite] = []
var _plain: PackedByteArray ## The glowing rows as they were.
var _turn: int = 0
var _flash: int = 0
var _hop: int = 0


func _open_backgrounds() -> void:
	stage.colours.load(page.files, ARCHIVE, Here.COLOURS)
	Gen5Common.load_bar(stage, page.data, TEXT_LAYER, BAR_ROW, true)
	stage.layer(TEXT_LAYER).scroll = Vector2i(Gen4Surface.SIZE.x / 2, 0)
	stage.colours.load(page.files, ARCHIVE, Here.TEXT_COLOURS, TEXT_ROW, 1)
	stage.layer(3).load_tiles(page.files, ARCHIVE, Here.BACK)
	stage.layer(3).load_map(page.files, ARCHIVE, Here.BACK_MAP)
	stage.layer(PANEL_LAYER).load_tiles(page.files, ARCHIVE, Here.PLATES)
	stage.layer(PANEL_LAYER).add_up(LETTING_THROUGH.x, LETTING_THROUGH.y)
	_map = Nds2d.screen(page.files.unpacked(ARCHIVE, Here.PLATE_MAP))["entries"]
	_plain = stage.colours.bytes.slice(PlateRow.CHOSEN * Gen4Palette.ROW * 4, (PlateRow.CHOSEN + 3) * Gen4Palette.ROW * 4)


func _open_sprites() -> void:
	stage.sprite_colours.load(page.files, ARCHIVE, Here.SPRITES, 0, 3)
	stage.sprite_colours.put(Gen5Pics.icon_colours(page.data), Row5.ICONS * Gen4Palette.ROW)
	Gen5Common.load_colours(page.data, stage.sprite_colours, Gen5Common.Icons.HELD, Row5.HELD)
	Gen5Common.load_colours(page.data, stage.sprite_colours, Gen5Common.Icons.STATUS, Row5.STATUS)
	Gen5Common.load_colours(page.data, stage.sprite_colours, Gen5Common.Icons.HP, Row5.HP)
	var ball: Gen4Cells = Gen4Cells.open(page.files, ARCHIVE, Here.BALLS, Here.BALL_CELLS, Here.BALL_MOTIONS)
	for slot: int in Gen4State.MOST_PARTY:
		_balls.append(stage.sprite(ball, 0, Vector2i.ZERO, PANEL_LAYER, 3))
		_icons.append(null)
	_status = _six(Gen5Common.Icons.STATUS, Row5.STATUS)
	_held = _six(Gen5Common.Icons.HELD, Row5.HELD)
	_hp_marks = _six(Gen5Common.Icons.HP, Row5.HP)
	var frame: Gen4Cells = Gen4Cells.open(page.files, ARCHIVE, Here.FRAMES, Here.FRAME_CELLS, Here.FRAME_MOTIONS)
	cursor = stage.sprite(frame, 0, CURSOR_AT, 3, 2)
	_source = stage.sprite(frame, 2, CURSOR_AT, 3, 3)
	_source.visible = false
	for moving: Gen4Sprite in _balls + [cursor, _source]:
		moving.speed = Gen4Sprite.SPEED


func _six(icon: Gen5Common.Icons, row: int) -> Array[Gen4Sprite]:
	var out: Array[Gen4Sprite] = []
	for slot: int in Gen4State.MOST_PARTY:
		out.append(stage.sprite(Gen5Common.cells(page.data, icon), 0, Vector2i.ZERO, PANEL_LAYER, 0))
		out[slot].row = row
	return out


func _open_other_screen() -> void:
	var top: Gen4Surface = page.top
	top.colours.load(page.files, ARCHIVE, Here.OTHER_COLOURS)
	top.layer(3).load_tiles(page.files, ARCHIVE, Here.OTHER)
	top.layer(3).load_map(page.files, ARCHIVE, Here.OTHER_MAP)


func place(slot: int) -> Vector2i:
	return SPOTS[slot]


func _leads(slot: int) -> bool:
	return slot == 0


func _frame_of(slot: int) -> int:
	return int(slot != 0)


func spot(slot: int) -> Vector2i:
	return CURSOR_AT + place(slot) * Nds2d.TILE


func _open_windows(slot: int) -> void:
	_texts.append(stage.window(TEXT_LAYER, Rect2i(place(slot), PANEL), TEXT_ROW))


func _parts(slot: int) -> Array:
	return [_balls[slot], _status[slot], _held[slot], _texts[slot], _hp_marks[slot]]


func _open_icon(slot: int) -> void:
	var mon: Dictionary = party[slot]
	var gender: int = Gen4Mon.gender(page.data, mon)
	if is_instance_valid(_icons[slot]):
		_icons[slot].queue_free()
	_icons[slot] = stage.sprite(Gen5Pics.icon(page.data, int(mon["species"]), gender, int(mon["form"]), bool(mon["egg"])), 0, Vector2i.ZERO, PANEL_LAYER, 1)
	_icons[slot].row = Row5.ICONS + Gen5Pics.icon_row(page.data, int(mon["species"]), gender, int(mon["form"]), bool(mon["egg"]))
	_icons[slot].speed = Gen4Sprite.SPEED


func _draw_panel(slot: int) -> void:
	var corner: Vector2i = place(slot) + Vector2i(_slides[slot] / Nds2d.TILE, 0)
	var from: Vector2i = MAP_CORNERS[2 if not has(slot) else 0 if slot == 0 else 1]
	stage.layer(PANEL_LAYER).copy_map(_map, 32, Rect2i(from, PANEL), corner)
	if has(slot):
		stage.layer(PANEL_LAYER).repaint(Rect2i(corner, PANEL), _row_of(slot))


func _row_of(slot: int) -> int:
	var fainted: int = int(hp[slot] == 0 and not bool(party[slot]["egg"]))
	if slot in frozen or switching >= 0 and slot == switching and slot != at:
		return PlateRow.MARKED
	if slot == at:
		return PlateRow.CHOSEN_MARKED if switching >= 0 else PlateRow.CHOSEN + fainted
	return PlateRow.PLAIN + fainted


func recolour(slot: int) -> void:
	if has(slot):
		stage.layer(PANEL_LAYER).repaint(Rect2i(place(slot) + Vector2i(_slides[slot] / Nds2d.TILE, 0), PANEL), _row_of(slot))


func write(slot: int) -> void:
	var mon: Dictionary = party[slot]
	var text: Gen4Window = _texts[slot]
	var names: Gen4Font = Gen5Font.of(page.data)
	text.fill(0)
	_ink(text, Gen4Mon.GENDERLESS)
	_hp_marks[slot].visible = not bool(mon["egg"]) and comments[slot] == ""
	if bool(mon["egg"]):
		text.write(names, page.data.gen4_names(&"species_names")[EGG_NAME_HERE], NAME_AT.x, NAME_AT.y)
		_status[slot].visible = false
		_held[slot].visible = false
		return
	text.write(names, String(mon["nickname"]), NAME_AT.x, NAME_AT.y)
	_write_gender(text, mon)
	_ink(text, Gen4Mon.GENDERLESS)
	_write_numbers(slot, mon)
	var item: int = int(mon["item"])
	_held[slot].visible = item != 0
	_held[slot].play(int(Gen4Bag.is_mail(page.data, item)))
	recolour(slot)


func _ink(text: Gen4Window, gender: int) -> void:
	text.colours(INKS[gender].x, INKS[gender].y, 0)


func _write_gender(text: Gen4Window, mon: Dictionary) -> void:
	var gender: int = Gen4Mon.gender(page.data, mon)
	if not shows_gender(page.data, mon):
		return
	_ink(text, gender)
	text.write(Gen5Font.of(page.data), SIGNS[gender], GENDER_AT.x, GENDER_AT.y)


func _write_numbers(slot: int, mon: Dictionary) -> void: ## A comment in their place says of an order, of a stone, or of a machine, which hides the level as well.
	var text: Gen4Window = _texts[slot]
	var numbers: Gen4Font = Gen5Font.of(page.data, Gen5Font.NUMBERS)
	var teaches: bool = (page as Gen4PartyPage).mode == Gen4PartyPage.Mode.TEACH or (page as Gen4PartyPage).how.has("lessons")
	var status: int = Gen5Common.status_of(mon) if hp[slot] > 0 or int(mon["hp"]) == 0 else Gen5Common.Status.FAINTED
	_status[slot].visible = status != Gen5Common.Status.NONE and not teaches
	if _status[slot].visible:
		_status[slot].play(status)
	elif not teaches:
		text.write(numbers, "L%d" % int(mon["level"]), LEVEL_AT.x, LEVEL_AT.y)
	if comments[slot] != "":
		var where: Vector2i = LEARN_AT if teaches else COMMENT_AT
		text.write(Gen5Font.of(page.data), comments[slot], where.x, where.y)
		return
	text.write(numbers, "%3d" % hp[slot], HP_TEXT.x, HP_TEXT.y)
	text.write(numbers, "/", SLASH_AT.x, SLASH_AT.y)
	text.write(numbers, str(Gen4Mon.max_hp(mon)), MOST_HP_AT.x, MOST_HP_AT.y)
	var ink: int = BAR_INKS[health(hp[slot], Gen4Mon.max_hp(mon))]
	var width: int = filled(hp[slot], Gen4Mon.max_hp(mon))
	text.fill_rect(Rect2i(BAR_AT, Vector2i(width, 1)), ink)
	text.fill_rect(Rect2i(BAR_AT + Vector2i.DOWN, Vector2i(width, 1)), ink + 1)


func move_to(slot: int) -> void:
	if slot != at:
		_flash = FLASH
		_hop = 0
	super(slot)


func rest(_on: bool) -> void:
	pass


func hold(slots: Array[int]) -> void:
	super(slots)
	for slot: int in slots:
		recolour(slot)


func slide(slot: int, pixels: int) -> void:
	super(slot, pixels)
	_texts[slot].visible = has(slot) and absi(_slides[slot]) < PANEL.x * Nds2d.TILE


func _place(slot: int) -> void:
	if not has(slot):
		return
	var corner: Vector2i = place(slot) * Nds2d.TILE + Vector2i(_slides[slot], 0)
	var icon: Vector2i = ICON_AT[int(slot == at)]
	if slot == at and _hop >= HOP_STEPS and Gen5Common.status_of(party[slot]) == Gen5Common.Status.NONE:
		icon.y -= HOP
	_balls[slot].position = Vector2(corner + BALL_AT)
	_status[slot].position = Vector2(corner + STATUS_AT)
	_held[slot].position = Vector2(corner + HELD_AT)
	_hp_marks[slot].position = Vector2(corner + HP_AT)
	_texts[slot].position = Vector2(corner)
	_icons[slot].position = Vector2(corner + icon)


func step() -> void:
	_hop = (_hop + 1) % (2 * HOP_STEPS)
	super()
	for slot: int in party.size():
		if has(slot) and bool(party[slot]["egg"]):
			_icons[slot].play(Icon.FULL)
	_glow()


func _glow() -> void: ## All that is lit lightens as the cursor moves, and three of its colours come and go.
	_flash = maxi(_flash - 2, 0)
	_turn = _turn if still else (_turn + GLOW_PACE) & 0xFFFF
	var light: int = 2 * (_flash if _flash <= FLASH / 2 else FLASH - _flash)
	var share: float = (sin(_turn * TAU / 0x10000) + 1.0) / 2.0
	for index: int in 3 * Gen4Palette.ROW:
		var own := Color8(_plain[index * 4], _plain[index * 4 + 1], _plain[index * 4 + 2])
		var glowing: int = index % Gen4Palette.ROW - GLOW_FIRST
		if glowing >= 0 and glowing < GLOW.size():
			own = Gen4Palette.colour_of(GLOW[glowing]).lerp(Gen4Palette.colour_of(DULL[glowing]), share)
		elif light > 0:
			own = (own + Color(light / 31.0, light / 31.0, light / 31.0, 0.0)).clamp()
		stage.colours.set_colour(PlateRow.CHOSEN * Gen4Palette.ROW + index, own)


func button(_slot: int, _look: int = 0) -> void:
	pass


func ripple(_slot: int) -> void:
	pass


func hide_buttons() -> void:
	pass


func touched(pad: Gen4Pad) -> int:
	for slot: int in party.size():
		if has(slot) and pad.touched_in(Rect2i(place(slot) * Nds2d.TILE, PANEL * Nds2d.TILE)):
			return slot
	return -1
