class_name Gen4HeartGoldPartyPanels
extends Gen4PartyPanels

## HeartGold's: the six are on the touch screen, and are their own buttons. On the upper one a board
## slides in with the name and the held item of the Pokémon whose menu is open.

const BOARD_TILES: int = 24
const BOARD_MAP: int = 25
const BOARD_LIFT: int = 40
const BOARD_PACE: int = 12
const NAME_AREA := Rect2i(7, 24, 10, 2)
const TITLE_AREA := Rect2i(17, 24, 6, 2)
const ITEM_AREA := Rect2i(17, 26, 12, 3)
const BOARD_TEXT_ROW: int = 2
const BOARD_ICON := Vector2i(30, 200)
const BOARD_STATUS := Vector2i(50, 220)
const BOARD_ICON_ROW: int = 1
const BARE_TILE: int = 0x4B
const HP_LEFT := Vector2i(56, 34)

var _lift: int = 0
var _raised: bool = false
var _board_texts: Array[Gen4Window] = []
var _board_icon: Gen4Sprite
var _board_status: Gen4Sprite


func _init(on: Gen4PartyPage, shown: Array, with_partner: bool = false) -> void:
	bare_tile = BARE_TILE
	hp_spot = HP_LEFT
	super(on, shown, with_partner)


func _open_other_screen() -> void:
	var top: Gen4Surface = page.top
	top.colours.load(page.files, ARCHIVE, Member.BOTTOM_COLOURS, 0, 2)
	top.colours.put(Gen4Font.battle_colours(page.data), BOARD_TEXT_ROW * Gen4Palette.ROW)
	top.layer(2).load_tiles(page.files, ARCHIVE, Member.BOTTOM)
	top.layer(2).load_map(page.files, ARCHIVE, Member.BOTTOM_MAP)
	top.layer(1).load_tiles(page.files, ARCHIVE, BOARD_TILES)
	top.layer(1).load_map(page.files, ARCHIVE, BOARD_MAP)
	top.sprite_colours.load(page.files, STATUS_ARCHIVE, STATUS_COLOURS, 0, 1)
	top.sprite_colours.put(Gen4Pics.icon_colours(page.data), BOARD_ICON_ROW * Gen4Palette.ROW)
	for area: Rect2i in [NAME_AREA, TITLE_AREA, ITEM_AREA]:
		var window: Gen4Window = top.window(0, area, BOARD_TEXT_ROW)
		window.colours(INK.x, INK.y, 0)
		_board_texts.append(window)
	_board_status = top.sprite(_cells(STATUS_MEMBER, STATUS_ARCHIVE), 0, BOARD_STATUS, 0, 1)
	_place_board()


func raise_board(title: String) -> void: ## With the Pokémon the cursor is on.
	var mon: Dictionary = party[at]
	var egg: bool = bool(mon["egg"])
	var status: int = status_icon(mon)
	_raised = true
	for window: Gen4Window in _board_texts:
		window.fill(0)
	var font: Gen4Font = Gen4Font.of(page.data)
	_board_texts[0].write(font, page.data.gen4_names(&"species_names")[EGG_NAME] if egg else String(mon["nickname"]))
	if not egg:
		_board_texts[1].write(font, title, 2)
	_board_texts[2].write(font, Gen4Records.item_text(page.data, int(mon["item"])), 2, 4)
	if is_instance_valid(_board_icon):
		_board_icon.queue_free()
	_board_icon = page.top.sprite(Gen4Pics.icon(page.data, int(mon["species"]), int(mon["form"]), egg), 0, BOARD_ICON, 0, 0)
	_board_icon.row = BOARD_ICON_ROW + Gen4Pics.icon_row(page.data, int(mon["species"]), int(mon["form"]), egg)
	_board_status.visible = status != Status.NONE
	_board_status.play(status % Status.NONE)
	_place_board()


func lower_board(at_once: bool = false) -> void:
	_raised = false
	if at_once:
		_lift = 0
		_place_board()


func step() -> void:
	super()
	var goal: int = BOARD_LIFT if _raised else 0
	if _lift != goal:
		_lift = int(move_toward(_lift, goal, BOARD_PACE))
		_place_board()


func _place_board() -> void:
	page.top.layer(1).scroll = Vector2i(0, _lift)
	for index: int in _board_texts.size():
		var area: Rect2i = [NAME_AREA, TITLE_AREA, ITEM_AREA][index]
		_board_texts[index].position = Vector2(area.position * Nds2d.TILE - Vector2i(0, _lift))
		_board_texts[index].visible = _lift > 0
	_board_status.position = Vector2(BOARD_STATUS - Vector2i(0, _lift))
	if is_instance_valid(_board_icon):
		_board_icon.position = Vector2(BOARD_ICON - Vector2i(0, _lift))


func move_to(slot: int) -> void: ## The cursor stays red while a new place is chosen.
	super(slot)
	if cursor.visible:
		cursor.play(1 if _leads(slot) else 0)


func button(_slot: int, _look: int = 0) -> void: ## They have no buttons apart.
	pass


func hide_buttons() -> void:
	pass


func touched(pad: Gen4Pad) -> int:
	for slot: int in party.size():
		if has(slot) and pad.touched_in(Rect2i(place(slot) * Nds2d.TILE, PANEL * Nds2d.TILE)):
			return slot
	return -1
