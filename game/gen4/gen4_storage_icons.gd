class_name Gen4StorageIcons
extends RefCounted

## The Pokémon, item and box pictures of Sinnoh's box screens (`icon_helper.c`, and the thumbnails of
## `popup_graphics.c`), which every part of them shares.

enum Motion { REST, RELEASED, KEPT } ## Of a Pokémon's icon.
enum Thing { HELD, APPEAR, HIDE, PICK_UP, PUT_DOWN, SHRINK, SHOWN } ## Of an item's.
const ARCHIVE: StringName = &"box"
const DIAL_MEMBERS: int = 124 ## From here on Diamond's members come eight wallpapers earlier.
const DIAMOND_SHIFT: int = -24
const COLOURS: int = 26
const ROW: int = 2 ## The first of the icons' three.
const CHOSEN_ROW: int = 6 ## The same, tinted.
const CHOSEN: int = 0x57F
const DIM := Vector2i(6, 10) ## Sixteenths of a picture and of the wallpaper.
const THUMB: int = 17
const THUMB_COLOURS: Array[int] = [27, 27, 20]
const THUMB_ROW: int = 13
const THUMB_SIZE: int = 32
const BODY: Dictionary = { ## The colours for `MON_COLOR_*`.
	&"platinum": [14, 15, 5, 4, 13, 12, 3, 11, 10, 9],
	&"diamond": [14, 15, 5, 1, 13, 12, 6, 11, 10, 9],
}
const DOTS: Dictionary = {&"platinum": Vector2i(10, 11), &"diamond": Vector2i(10, 12)}
const BODY_BLUE: int = 1
const BODY_WHITE: int = 8

var data: GameData
var files: Gen4Files
var storage: Gen4Storage
var colours: Gen4Palette ## The sprites', on the upper screen.
var mask: int = 0 ## Who stays plain to see: bit 0 those that hold something, the next ones those with that marking.
var _cell: PackedByteArray
var _motion: PackedByteArray
var _things: Array[PackedByteArray] = []
var _known: Dictionary = {}


func _init(boxes: Gen4Storage, sprite_colours: Gen4Palette) -> void:
	storage = boxes
	data = boxes.data
	files = data.gen4_files()
	colours = sprite_colours
	colours.load(files, ARCHIVE, COLOURS)
	var own: PackedByteArray = Gen4Pics.icon_colours(data)
	colours.put(own, ROW * Gen4Palette.ROW, 3 * Gen4Palette.ROW)
	colours.put(own, CHOSEN_ROW * Gen4Palette.ROW, 3 * Gen4Palette.ROW)
	colours.blend(CHOSEN_ROW * Gen4Palette.ROW, 3 * Gen4Palette.ROW, Gen4Palette.colour_of(CHOSEN), 8, colours.bytes.duplicate())
	_cell = files.unpacked(ARCHIVE, 21)
	_motion = files.unpacked(ARCHIVE, 22)
	for member: int in [23, 24]:
		_things.append(files.unpacked(ARCHIVE, member))


static func member(game_data: GameData, number: int) -> int: ## Platinum's [param number] in this cartridge's archive.
	return number + (DIAMOND_SHIFT if number >= DIAL_MEMBERS and Gen4Layout.family(game_data.id) == &"diamond" else 0)


func _cells(mon: Dictionary) -> Gen4Cells:
	var egg: bool = mon["egg"]
	var number: int = Gen4Pics.icon_number(mon["species"], mon["form"], egg)
	if not _known.has(number):
		var own: int = Gen4Pics.ICON_FIRST + number
		_known[number] = Gen4Cells.from_bytes(files.unpacked(&"poke_icon", own if own < files.count(&"poke_icon") else Gen4Pics.ICON_FIRST), _cell, _motion).one_row()
	return _known[number]


func icon(surface: Gen4Surface, mon: Dictionary, at: Vector2i, priority: int, order: int) -> Gen4Sprite:
	var out: Gen4Sprite = surface.sprite(_cells(mon), Motion.REST, at, priority, order)
	refresh(out, mon)
	return out


func refresh(sprite: Gen4Sprite, mon: Dictionary, chosen: bool = false) -> void: ## After its form, its item, its markings or [member mask] changed.
	if sprite.cells != _cells(mon):
		sprite.show_cells(_cells(mon))
	sprite.row = (CHOSEN_ROW if chosen else ROW) + Gen4Pics.icon_row(data, mon["species"], mon["form"], mon["egg"])
	sprite.parts = Gen4Palette.SOLID if _passes(mon) else DIM


func _passes(mon: Dictionary) -> bool:
	return (mask & 1 == 0 or int(mon["item"]) != 0) and mask >> 1 & ~int(mon.get("markings", 0)) == 0


func item(surface: Gen4Surface, number: int, row: int, at: Vector2i, order: int, motion: Thing = Thing.HELD) -> Gen4Sprite:
	var record: Dictionary = data.item(number)
	colours.load(files, &"item_icon", record["icon_palette"], row, 1)
	var out: Gen4Sprite = surface.sprite(Gen4Cells.from_bytes(files.unpacked(&"item_icon", record["icon"]), _things[0], _things[1]).one_row(), motion, at, 0, order)
	out.row = row
	out.speed = Gen4Sprite.SPEED
	return out


func release(sprite: Gen4Sprite, kept: bool, clock: Gen4StorageClock) -> void: ## It shrinks away, and if it is [param kept] grows back.
	sprite.speed = Gen4Sprite.SPEED
	sprite.play(Motion.RELEASED, true)
	var last: int = (sprite.cells.sequences[Motion.RELEASED]["frames"] as Array).size() - 1
	await clock.until(func() -> bool: return sprite.frame == last) # It lasts no time, on which a sprite stays.
	if kept:
		sprite.play(Motion.KEPT, true)
		await clock.until(sprite.finished)


static func load_thumb_colours(screen_colours: Gen4Palette, game_data: GameData) -> void:
	for index: int in THUMB_COLOURS.size():
		screen_colours.load(game_data.gen4_files(), ARCHIVE, THUMB_COLOURS[index], THUMB_ROW + index, 1, index % 2)


func thumb(box: int) -> Gen4Cells: ## `BoxPopupGraphics_LoadBoxThumbnail`: a box in small, a dot for each Pokémon in the colour of its body.
	var source: Dictionary = Nds2d.characters(files.unpacked(ARCHIVE, THUMB))
	var image: Image = Nds2d.tiles_to_image(source["pixels"], THUMB_SIZE / Nds2d.TILE)
	var first: int = THUMB_ROW * Gen4Palette.ROW
	var family: StringName = Gen4Layout.family(data.id)
	image.fill_rect(Rect2i(9, 10, 14, 12), Color8(first + storage.colour_of(box), 0, 0))
	for slot: int in Gen4State.BOX_SLOTS:
		var mon: Dictionary = storage.mon(Vector2i(box, slot))
		if not mon.is_empty():
			var spot: Vector2i = DOTS[family] + Vector2i(slot % Gen4Storage.COLUMNS, slot / Gen4Storage.COLUMNS) * 2
			image.fill_rect(Rect2i(spot, Vector2i(2, 2)), Color8(first + Gen4Palette.ROW + BODY[family][body_of(data, mon)], 0, 0))
	return Gen4Cells.picture(image.get_data(), THUMB_SIZE, THUMB_SIZE)


static func body_of(game_data: GameData, mon: Dictionary) -> int: ## A `MON_COLOR_*`.
	if mon["egg"]:
		return BODY_BLUE if int(mon["species"]) == Gen4Pics.MANAPHY else BODY_WHITE
	return clampi(int(game_data.species(mon["species"]).get("body_color", 0)), 0, (BODY[&"platinum"] as Array).size() - 1)
