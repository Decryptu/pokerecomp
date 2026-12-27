class_name Gen4PartyPanels
extends RefCounted

## The six panels of Sinnoh's party screen on a page's top screen, with their Pokémon, and the six
## buttons under them on the lower one.

const ARCHIVE: StringName = &"plist_gra"
enum Member {
	BALL = 0, BUTTON = 3, BUTTON_COLOURS = 4, CURSOR = 5, SPRITE_COLOURS = 8, EXIT = 9, BOTTOM = 12, BOTTOM_COLOURS = 13, BOTTOM_MAP = 14, MENU = 15,
	MENU_COLOURS = 16, MENU_MAP = 17, HELD = 18, HELD_COLOURS = 21, PANELS = 22, RIPPLE_COLOURS = 23,
} ## Of a sprite, the member of its animations; its cells and its tiles follow.
enum Row { PANEL = 0, STATUS = 2, ICONS = 3, HELD = 6 } ## Of the sprites' palettes.
enum Held { ITEM, MAIL, SEAL }
const STATUS_ARCHIVE: StringName = &"pst_gra"
const STATUS_MEMBER: int = 62
const STATUS_COLOURS: int = 65
const RIPPLE_ARCHIVE: StringName = &"bag_gra"
const RIPPLE: Dictionary = {&"diamond": 28, &"platinum": 34}
const RIPPLE_FRAMES: int = 2
const EGG_NAME: int = 494 ## In the species' names.
const NIDORAN: Array[int] = [29, 32] ## Their gender is in their name.
enum Status { POKERUS, PARALYSIS, FREEZE, SLEEP, POISON, BURN, FAINTED, NONE }
enum Icon { STILL, FULL, GREEN, YELLOW, RED, SICK } ## An icon's bounces.
const TEXT_LAYER: int = 1
const PANEL_LAYER: int = 2
const PANEL := Vector2i(16, 6)
const ROWS := Vector2i(6, 12) ## Of the panels' map: where a back panel starts, then an empty one.
const PLACES: Array[Vector2i] = [Vector2i(0, 0), Vector2i(16, 1), Vector2i(0, 6), Vector2i(16, 7), Vector2i(0, 12), Vector2i(16, 13)]
const MULTI_PLACES: Array[Vector2i] = [Vector2i(0, 0), Vector2i(16, 0), Vector2i(0, 6), Vector2i(16, 6), Vector2i(0, 12), Vector2i(16, 12)]
const ICON := Vector2i(30, 16) ## From a panel's corner.
const BALL := Vector2i(16, 14)
const STATUS := Vector2i(36, 44)
const HELD_ITEM := Vector2i(8, 8) ## From the icon.
const CURSOR := Vector2i(64, 25)
const BAR := Rect2i(8, 3, 6, 1)
const BAR_WIDTH: int = 48
const NO_BAR := Rect2i(6, 3, 9, 1)
const FIRST_ROW: int = 3 ## The palette row of the first panel, and of the menu's colours for them.
const ROW_COLOURS: int = 8
const BAR_COLOUR: int = 9
enum Look { PLAIN, PARTNER, FAINTED, SELECTED = 4, SWITCHED = 7 }
const NAME := Vector2i(48, 8)
const GENDER_X: int = 64
const MALE_INK := Vector2i(3, 4)
const FEMALE_INK := Vector2i(5, 6)
const INK := Vector2i(15, 14)
const LEVEL := Vector2i(5, 34)
const HP := Vector2i(60, 34)
const COMMENT := Vector2i(48, 32)
const BUTTONS: Array[Vector2i] = [Vector2i(1, 3), Vector2i(26, 3), Vector2i(1, 10), Vector2i(26, 10), Vector2i(1, 17), Vector2i(26, 17)]
const BUTTON_TILES: int = 5
const BUTTON_FIRST: int = 5

var page: Gen4Page
var stage: Gen4Surface ## The page's screen they are on.
var party: Array
var multi: bool = false ## A partner's Pokémon are in the right column.
var at: int = 0 ## The slot the cursor is on, or past them all.
var switching: int = -1 ## The slot being switched away, while its new place is chosen.
var frozen: Array[int] = [] ## Slots on their way across the screen.
var comments: Array = ["", "", "", "", "", ""] ## In place of a panel's HP.
var hp: Array[int] = [0, 0, 0, 0, 0, 0] ## The HP shown, on its way to the Pokémon's.
var cursor: Gen4Sprite
var bare_tile: int = 0x17 ## Drawn over a panel's place for the HP bar.
var hp_spot := HP
var _colours: PackedByteArray
var _map: PackedInt32Array
var _texts: Array[Gen4Window] = []
var _bars: Array[Gen4Window] = []
var _icons: Array[Gen4Sprite] = []
var _balls: Array[Gen4Sprite] = []
var _status: Array[Gen4Sprite] = []
var _held: Array[Gen4Sprite] = []
var _seals: Array[Gen4Sprite] = []
var _source: Gen4Sprite ## The cursor left on the slot being switched.
var _ripple: Gen4Sprite
var _buttons: bool = true
var _slides: Array[int] = [0, 0, 0, 0, 0, 0] ## Pixels a panel is off its place.


func _init(on: Gen4PartyPage, shown: Array, with_partner: bool = false) -> void:
	page = on
	stage = on.stage
	party = shown
	multi = with_partner
	_open_backgrounds()
	_open_sprites()
	_open_other_screen()
	for slot: int in Gen4State.MOST_PARTY:
		draw(slot)


func _open_backgrounds() -> void:
	stage.colours.load(page.files, ARCHIVE, Member.MENU_COLOURS)
	_colours = stage.colours.bytes.duplicate()
	stage.layer(3).load_tiles(page.files, ARCHIVE, Member.MENU)
	stage.layer(3).load_map(page.files, ARCHIVE, Member.MENU_MAP)
	stage.layer(PANEL_LAYER).load_tiles(page.files, ARCHIVE, Member.MENU)
	_map = Nds2d.screen(page.files.unpacked(ARCHIVE, Member.PANELS))["entries"]


func _cells(member: int, archive: StringName = ARCHIVE) -> Gen4Cells:
	return Gen4Cells.open(page.files, archive, member + 2, member + 1, member)


func _open_sprites() -> void:
	stage.sprite_colours.load(page.files, ARCHIVE, Member.SPRITE_COLOURS, Row.PANEL, 2)
	stage.sprite_colours.load(page.files, STATUS_ARCHIVE, STATUS_COLOURS, Row.STATUS, 1)
	stage.sprite_colours.put(Gen4Pics.icon_colours(page.data), Row.ICONS * Gen4Palette.ROW)
	stage.sprite_colours.load(page.files, ARCHIVE, Member.HELD_COLOURS, Row.HELD, 1)
	var ball: Gen4Cells = _cells(Member.BALL)
	var held: Gen4Cells = _cells(Member.HELD)
	var status: Gen4Cells = _cells(STATUS_MEMBER, STATUS_ARCHIVE)
	for slot: int in Gen4State.MOST_PARTY:
		_balls.append(stage.sprite(ball, 0, Vector2i.ZERO, 1, 3))
		_status.append(stage.sprite(status, Status.FAINTED, Vector2i.ZERO, 1, 2))
		_status[slot].row = Row.STATUS
		_held.append(stage.sprite(held, Held.ITEM, Vector2i.ZERO, 1, 0))
		_seals.append(stage.sprite(held, Held.SEAL, Vector2i.ZERO, 1, 0))
		_held[slot].row = Row.HELD
		_seals[slot].row = Row.HELD
		_icons.append(null)
	var frame: Gen4Cells = _cells(Member.CURSOR)
	cursor = stage.sprite(frame, 1, CURSOR, 2, 3)
	_source = stage.sprite(frame, 2, CURSOR, 2, 2)
	_source.visible = false
	for moving: Gen4Sprite in _balls + [cursor, _source]:
		moving.speed = Gen4Sprite.SPEED


func _open_other_screen() -> void:
	var bottom: Gen4Surface = page.bottom
	bottom.layer(1).load_tiles(page.files, ARCHIVE, Member.BOTTOM)
	bottom.layer(1).load_map(page.files, ARCHIVE, Member.BOTTOM_MAP)
	bottom.colours.load(page.files, ARCHIVE, Member.BOTTOM_COLOURS, 0, 1)
	bottom.colours.load(page.files, ARCHIVE, Member.BUTTON_COLOURS, 1, 1)
	bottom.layer(0).load_tiles(page.files, ARCHIVE, Member.BUTTON)
	bottom.sprite_colours.load(page.files, ARCHIVE, Member.RIPPLE_COLOURS, 0, 1)


func has(slot: int) -> bool:
	return slot >= 0 and slot < party.size() and not (party[slot] as Dictionary).is_empty()


func place(slot: int) -> Vector2i:
	return (MULTI_PLACES if multi else PLACES)[slot]


func _leads(slot: int) -> bool:
	return slot == 0 or multi and slot == 1


func spot(slot: int) -> Vector2i: ## Of the cursor.
	return CURSOR + place(slot) * Nds2d.TILE


static func status_icon(mon: Dictionary) -> int: ## `PokemonSummaryScreen_StatusIconAnimIdx`.
	if int(mon["hp"]) == 0:
		return Status.FAINTED
	var status: int = int(mon["status"])
	for row: Array in [[Gen4Mon.POISON | Gen4Mon.TOXIC, Status.POISON], [Gen4Mon.SLEEP_MASK, Status.SLEEP], [Gen4Mon.BURN, Status.BURN], [Gen4Mon.FREEZE, Status.FREEZE], [Gen4Mon.PARALYSIS, Status.PARALYSIS]]:
		if status & int(row[0]) != 0:
			return row[1]
	return Status.NONE


static func health(now: int, most: int, width: int = BAR_WIDTH) -> int: ## `HealthBar_Color` as one of [enum Icon].
	if now <= 0 or most <= 0:
		return Icon.STILL
	if now == most:
		return Icon.FULL
	var filled: int = now * width / most
	if filled > width / 2:
		return Icon.GREEN
	return Icon.YELLOW if filled > width / 5 else Icon.RED


static func filled(now: int, most: int, width: int = BAR_WIDTH) -> int: ## `App_PixelCount`: a Pokémon still standing shows a pixel.
	return maxi(now * width / maxi(most, 1), 1) if now > 0 else 0


func draw(slot: int) -> void: ## All of a panel, from its Pokémon.
	if has(slot):
		hp[slot] = int(party[slot]["hp"])
		_open_icon(slot)
	elif is_instance_valid(_icons[slot]):
		_icons[slot].visible = false
	_draw_panel(slot)
	if slot >= _texts.size():
		_open_windows(slot)
	for shown: CanvasItem in _parts(slot):
		shown.visible = has(slot)
	button(slot)
	if has(slot):
		write(slot)
		recolour(slot)
	_place(slot)


func _parts(slot: int) -> Array: ## All that is seen of a panel but the Pokémon.
	return [_balls[slot], _status[slot], _held[slot], _seals[slot], _texts[slot], _bars[slot]]


func _open_windows(slot: int) -> void:
	_texts.append(stage.window(TEXT_LAYER, Rect2i(place(slot), PANEL), 0))
	_bars.append(stage.window(TEXT_LAYER, Rect2i(place(slot) + BAR.position, BAR.size), FIRST_ROW + slot))


func _open_icon(slot: int) -> void:
	var mon: Dictionary = party[slot]
	if is_instance_valid(_icons[slot]):
		_icons[slot].queue_free()
	_icons[slot] = stage.sprite(Gen4Pics.icon(page.data, int(mon["species"]), int(mon["form"]), bool(mon["egg"])), 0, Vector2i.ZERO, 1, 1)
	_icons[slot].row = Row.ICONS + Gen4Pics.icon_row(page.data, int(mon["species"]), int(mon["form"]), bool(mon["egg"]))
	_icons[slot].speed = 1.0


func _draw_panel(slot: int) -> void:
	var layer: Gen4Layer = stage.layer(PANEL_LAYER)
	var from: int = 0 if _leads(slot) else ROWS.x
	var corner: Vector2i = place(slot) + Vector2i(_slides[slot] / Nds2d.TILE, 0)
	if not has(slot):
		from = ROWS.y
	layer.copy_map(_map, 32, Rect2i(Vector2i(0, from), PANEL), corner)
	if has(slot) and (bool(party[slot]["egg"]) or comments[slot] != ""):
		layer.fill(Rect2i(corner + NO_BAR.position, NO_BAR.size), bare_tile)
	layer.repaint(Rect2i(corner, PANEL), FIRST_ROW + slot if has(slot) else 1)


func write(slot: int) -> void: ## Name, level, HP and marks.
	var mon: Dictionary = party[slot]
	var text: Gen4Window = _texts[slot]
	var egg: bool = bool(mon["egg"])
	var status: int = status_icon(mon)
	text.fill(0)
	text.colours(INK.x, INK.y, 0)
	text.write(Gen4Font.of(page.data), page.data.gen4_names(&"species_names")[EGG_NAME] if egg else String(mon["nickname"]), NAME.x, NAME.y)
	if comments[slot] != "":
		text.write(Gen4Font.of(page.data), comments[slot], COMMENT.x, COMMENT.y)
	if not egg:
		_write_gender(text, mon)
		text.colours(INK.x, INK.y, 0)
		if status == Status.NONE:
			Gen4Digits.level(text, page.data, int(mon["level"]), LEVEL)
		if comments[slot] == "":
			Gen4Digits.number(text, page.data, hp[slot], hp_spot, 3)
			Gen4Digits.mark(text, page.data, Gen4Digits.Mark.SLASH, HP + Vector2i(24, 0))
			Gen4Digits.number(text, page.data, Gen4Mon.max_hp(mon), HP + Vector2i(32, 0))
	_draw_bar(slot, egg)
	_status[slot].visible = status != Status.NONE
	_status[slot].play(status % Status.NONE)
	var item: int = int(mon["item"])
	_held[slot].visible = item != 0
	_held[slot].play(Held.MAIL if Gen4Bag.is_mail(page.data, item) else Held.ITEM)
	_seals[slot].visible = int(mon["capsule"]) != 0


func wear_capsule(slot: int) -> void:
	_seals[slot].visible = true


static func shows_gender(data: GameData, mon: Dictionary) -> bool: ## A Nidoran named for its species has it in its name.
	return Gen4Mon.gender(data, mon) != Gen4Mon.GENDERLESS and (int(mon["species"]) not in NIDORAN or Gen4Mon.has_nickname(data, mon))


func _write_gender(text: Gen4Window, mon: Dictionary) -> void:
	var gender: int = Gen4Mon.gender(page.data, mon)
	if not shows_gender(page.data, mon):
		return
	var ink: Vector2i = MALE_INK if gender == Gen4Mon.GENDER_MALE else FEMALE_INK
	text.colours(ink.x, ink.y, 0)
	text.write(Gen4Font.of(page.data), "♂" if gender == Gen4Mon.GENDER_MALE else "♀", NAME.x + GENDER_X, NAME.y)


func _draw_bar(slot: int, egg: bool) -> void:
	var bar: Gen4Window = _bars[slot]
	bar.fill(0)
	if egg or comments[slot] != "" or hp[slot] == 0:
		return
	var most: int = Gen4Mon.max_hp(party[slot])
	var from: int = (FIRST_ROW + maxi(health(hp[slot], most) - Icon.GREEN, 0)) * Gen4Palette.ROW + BAR_COLOUR
	stage.colours.put(_colours, (FIRST_ROW + slot) * Gen4Palette.ROW + BAR_COLOUR, 2, from)
	var width: int = filled(hp[slot], most)
	bar.fill_rect(Rect2i(0, 2, width, 4), BAR_COLOUR + 1)
	bar.fill_rect(Rect2i(0, 3, width, 2), BAR_COLOUR)


func recolour(slot: int) -> void: ## `PartyMenu_UpdateSlotPalette`.
	if not has(slot):
		return
	var look: int = Look.FAINTED if int(party[slot]["hp"]) == 0 else Look.PARTNER if multi and slot & 1 == 1 else Look.PLAIN
	look += Look.SELECTED if slot == at else 0
	if switching >= 0 and slot in [at, switching]:
		look = Look.SWITCHED
	stage.colours.put(_colours, (FIRST_ROW + slot) * Gen4Palette.ROW, ROW_COLOURS, (FIRST_ROW + look) * Gen4Palette.ROW)


func move_to(slot: int) -> void: ## The cursor, to one of the six or off them all.
	var before: int = at
	at = slot
	for changed: int in [before, slot]:
		if has(changed):
			recolour(changed)
			_place(changed)
			_balls[changed].play(1 if changed == at else 0)
	cursor.visible = slot < Gen4State.MOST_PARTY
	if cursor.visible:
		cursor.position = Vector2(spot(slot))
		cursor.play(_frame_of(slot))


func _frame_of(slot: int) -> int: ## The cursor's sequence there.
	return int(_leads(slot))


func comment(slot: int, text: String) -> void: ## In place of its HP; "" for that.
	if comments[slot] != text:
		comments[slot] = text
		draw(slot)


func rest(on: bool) -> void: ## Whether the cursor stands still under a menu or a message.
	cursor.row = int(on)


func hold(slots: Array[int]) -> void: ## Their icons are still while they cross the screen.
	frozen = slots
	cursor.visible = slots.is_empty() and at < Gen4State.MOST_PARTY
	_source.visible = false


func start_switch(slot: int) -> void: ## Its panel is marked while the cursor goes on; -1 ends it.
	var before: int = switching
	switching = slot
	_source.visible = slot >= 0
	if slot >= 0:
		_source.position = Vector2(spot(slot))
		_source.play(_frame_of(slot) + 2)
	recolour(maxi(before, 0))
	move_to(at)


func slide(slot: int, pixels: int) -> void: ## Off its place to its own side by [param pixels].
	stage.layer(PANEL_LAYER).fill(Rect2i(Vector2i(0 if place(slot).x == 0 else PANEL.x, place(slot).y), PANEL), 0)
	_slides[slot] = pixels if place(slot).x > 0 else -pixels
	_draw_panel(slot)
	_place(slot)


func _place(slot: int) -> void:
	if not has(slot):
		return
	var corner: Vector2i = place(slot) * Nds2d.TILE + Vector2i(_slides[slot], 0)
	var held: Vector2i = Vector2i(2, 2) if slot == at else Vector2i.ZERO
	_balls[slot].position = Vector2(corner + BALL)
	_status[slot].position = Vector2(corner + STATUS)
	_held[slot].position = Vector2(corner + ICON + HELD_ITEM)
	_seals[slot].position = Vector2(corner + ICON + HELD_ITEM + Vector2i(8, 0))
	_texts[slot].position = Vector2(corner)
	_bars[slot].position = Vector2(corner + BAR.position * Nds2d.TILE)
	var still: bool = slot != at or _icons[slot].sequence in [Icon.STILL, Icon.SICK]
	_icons[slot].position = Vector2(corner + ICON + held + Vector2i(0, 0 if still else -3 if _icons[slot].frame == 0 else 1))


func step() -> void: ## `PartyMenu_UpdateMemberIcons`.
	for slot: int in party.size():
		if has(slot):
			var status: int = status_icon(party[slot])
			var bounce: int = health(hp[slot], Gen4Mon.max_hp(party[slot]))
			if bounce != Icon.STILL and status not in [Status.NONE, Status.POKERUS, Status.FAINTED]:
				bounce = Icon.SICK
			_icons[slot].play(Icon.STILL if slot in frozen else bounce)
			_place(slot)
	if is_instance_valid(_ripple) and _ripple.frame == RIPPLE_FRAMES:
		_ripple.queue_free()
		_ripple = null


func button(slot: int, look: int = 0) -> void: ## A lower button: 0 up, 1 chosen, 2 pushed.
	if has(slot) and _buttons:
		page.bottom.layer(0).fill(Rect2i(BUTTONS[slot], Vector2i(BUTTON_TILES, BUTTON_TILES)), BUTTON_FIRST + BUTTON_TILES * BUTTON_TILES * look | 1 << 12, BUTTON_TILES)


func ripple(slot: int) -> void: ## `PartyMenu_InitTouchButtonEffect`.
	if is_instance_valid(_ripple):
		_ripple.queue_free()
	var middle: Vector2i = BUTTONS[slot] * Nds2d.TILE + Vector2i(BUTTON_TILES, BUTTON_TILES) * Nds2d.TILE / 2
	_ripple = page.bottom.sprite(_cells(RIPPLE[Gen4Layout.family(page.data.id)], RIPPLE_ARCHIVE), 0, middle, 0, 0)
	_ripple.speed = 1.0


func hide_buttons() -> void: ## `ShouldShowSubscreen`: what comes from the bag keeps the lower backdrop alone.
	_buttons = false
	page.bottom.layer(0).clear()


func touched(pad: Gen4Pad) -> int: ## The slot whose button the pen came down on, or -1.
	if not pad.touched:
		return -1
	for slot: int in party.size():
		if has(slot) and Rect2i(BUTTONS[slot] * Nds2d.TILE, Vector2i(BUTTON_TILES, BUTTON_TILES) * Nds2d.TILE).has_point(pad.touch) and page.bottom.layer(0).pixel(pad.touch) > 0:
			return slot
	return -1
