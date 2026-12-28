class_name Gen5BoxView
extends Gen4HeartGoldStorageView
## The open box on Unova's touch screen: Johto's with its own pictures, and a name that slides along with the wallpaper.

const NAME_TILES := Vector2i(12, 2)
const NAME_AT := Vector2i(84, 28)
const NAME_ORDER: int = 30
const GAP: int = 0xE287
const GAP_ROW: int = 5 ## Where a line runs from one box to the next.
const GAP_LINE: int = 41
const UI: Array[int] = [67, 68, 69] ## Tiles, cells and sequences.
const UI_COLOURS: int = 70
const UI_ROW: int = 7
const GREY: int = 3 ## After the three rows of the pictures.
const TURN_ARROWS: Array[Vector2i] = [Vector2i(12, 28), Vector2i(156, 28)]

var sequels: bool = false
var absent: Array[Vector2i] = [] ## The places in the storage of those in the hand.
var search: Gen5BoxSearch
var block: Gen5BoxBlock ## Around those the sequels' third hand is busy with.
var arrows: Array[Gen4Sprite] = []
var _name_sprite: Gen4Sprite
var _ui: Gen4Cells


func _init(page: Gen5BoxPage, boxes: Gen4Storage, sliding: Gen4SlidingPanels) -> void:
	search = page.search
	sequels = Gen5Layout.family(page.data.id) == Gen5Layout.SECOND
	party_panel = Gen5BoxPanels.Board.PARTY
	party_size = Vector2i(11, 15)
	paper_members = Vector3i(13, 14, 38)
	paper_rows = [14, 15]
	first_tiles = [0x25C, 0xB8]
	ring_row = UI_ROW + 1
	touch_member = [Rect2i(-10, -8, CELL, CELL), Rect2i(-14, -8, CELL, CELL)]
	super(page, boxes, sliding)


static func ui_cells(files: Gen4Files) -> Gen4Cells: ## The closed hand's sequence would raise it by 8, which only sprites that turn and grow heed.
	var out: Gen4Cells = Gen4Cells.open(files, ARCHIVE, UI[0], UI[1], UI[2])
	for sequence: Dictionary in out.sequences:
		for frame: Dictionary in sequence["frames"]:
			frame["y"] = 0
	return out


func mon(slot: int) -> Dictionary:
	return {} if slot >= 0 and place_of(slot) in absent else super(slot)


func _load() -> void:
	surface.colours.load(_files, ARCHIVE, COLOURS, 0, 4)
	surface.colours.put(Gen5Font.colours_of(data, Gen5Font.Colours.TALK), FONT_ROW * Gen4Palette.ROW, Gen4Palette.ROW)
	surface.sprite_colours.load(_files, ARCHIVE, UI_COLOURS, UI_ROW, 2)
	surface.sprite_colours.put(Gen5Pics.icon_colours(data, sequels), ICON_ROW * Gen4Palette.ROW, (GREY + int(sequels)) * Gen4Palette.ROW)
	surface.layer(2).load_tiles(_files, ARCHIVE, FRAME_TILES)
	surface.layer(2).load_map(_files, ARCHIVE, FRAME_MAP)
	surface.layer(3).resize(MAP.x, MAP.y)
	surface.layer(3).load_tiles(_files, ARCHIVE, 1)
	surface.layer(3).load_map(_files, ARCHIVE, GROUND_MAP)
	_ui = ui_cells(_files)
	for side: int in 2:
		arrows.append(ui_sprite(1 + side * 2, TURN_ARROWS[side], 3, 0))


func _name(box: int, _tiles_of_paper: PackedByteArray) -> void:
	_name_sprite = letters(storage.name_of(box), NAME_TILES, Vector2i(1, 2))
	_name_sprite.position = NAME_AT
	_name_sprite.z_index = Gen4Surface.depth(3, NAME_ORDER)


func letters(text: String, size: Vector2i, inks: Vector2i, left: int = -1, font: Gen4Font = Gen5Font.of(data)) -> Gen4Sprite:
	var x: int = left if left >= 0 else maxi(0, size.x * Nds2d.TILE - font.text_width(text)) / 2
	var out: Gen4Sprite = surface.sprite(Gen5Common.text_cells(font, size, [[text, x, 0]], inks), 0, Vector2i.ZERO)
	out.row = UI_ROW
	return out


func ui_sprite(sequence: int, at: Vector2i, priority: int, order: int) -> Gen4Sprite:
	var out: Gen4Sprite = surface.sprite(_ui, sequence, at, priority, order)
	out.row = UI_ROW
	out.speed = Gen4Sprite.SPEED
	return out


func _bare(row: int) -> int:
	return GAP + (GAP_LINE if row == GAP_ROW else 0)


func repaint() -> void:
	_name_sprite.free()
	super()


func turn(way: int) -> void:
	if block != null and not block.lifted():
		block.open(false)
	var gone: Gen4Sprite = _name_sprite
	super(way)
	var comes: Gen4Sprite = _name_sprite
	comes.position.x = NAME_AT.x + way * ACROSS * Nds2d.TILE
	clock.play(ACROSS, func(tick: int) -> void:
		gone.position.x = NAME_AT.x - way * tick * Nds2d.TILE
		comes.position.x = NAME_AT.x + way * (ACROSS - tick) * Nds2d.TILE
		if tick == ACROSS:
			gone.free())


func show_arrows(shown: bool) -> void:
	for arrow: Gen4Sprite in arrows:
		arrow.visible = shown


func press_arrow(side: int) -> void:
	arrows[side].play(2 + side * 2, true)


func loose(row: Dictionary) -> Gen4Sprite: ## The picture of one that is in no slot.
	return _icon(row)


func _icon(row: Dictionary) -> Gen4Sprite:
	var gender: int = Gen4Mon.gender(data, row)
	var out: Gen4Sprite = surface.sprite(Gen5Pics.icon(data, row["species"], gender, row["form"], row["egg"]).one_row(), 0, Vector2i.ZERO)
	out.row = ICON_ROW + (Gen5Pics.icon_row(data, row["species"], gender, row["form"], row["egg"]) if search.fits(data, row) else GREY)
	return out
