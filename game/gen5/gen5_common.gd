class_name Gen5Common
extends RefCounted

## What Generation 5's screens share (the `app_menu` archive): the bar at the bottom, and the icons
## of a type, a condition, a held item, a ball and Pokérus.

const ARCHIVE: StringName = &"app_menu"
enum Icons { HP, STATUS, TOUCH, TYPE, HELD, BALL, MARKS, POKERUS, PICTURE, TRAINER }
const MEMBERS: Dictionary[Icons, Array] = { ## Tiles, cells, sequences and colours.
	Icons.HP: [4, 7, 10, 0], Icons.STATUS: [12, 15, 18, 11], Icons.TOUCH: [20, 23, 26, 19], Icons.TYPE: [34, 61, 64, 33], Icons.HELD: [65, 69, 72, 66],
	Icons.BALL: [111, 139, 142, 86], Icons.MARKS: [146, 149, 152, 143], Icons.POKERUS: [156, 159, 162, 153],
}
const ROWS: Dictionary[Icons, int] = {Icons.TOUCH: 3, Icons.TYPE: 3} ## Of colours; one for the others.
const TYPE_ROWS: Array[int] = [0, 0, 1, 1, 0, 0, 2, 1, 0, 0, 1, 2, 0, 1, 1, 2, 0, 0, 1, 1, 2, 0] ## The three classes of moves come after the types.
const FIRST_CLASS: int = 22 ## After the seventeen types and the contests' five.
const CLASS_ROWS: Array[int] = [0, 0, 1]
const SHIFT: int = 2 ## `GX_OBJVRAMCHARMODE_1D_128K`
const BAR: int = 28
const BAR_COLOURS: int = 27
const BAR_MAP: int = 29
const WIDE_BAR_MAP: int = 30 ## 64 tiles across, for a background that is moved.
enum Status { PARALYSIS = 1, FREEZE, SLEEP, POISON, BURN, FAINTED, TOXIC, NONE }
const STATUSES: Array[Vector2i] = [
	Vector2i(MonRecord.PARALYSIS, Status.PARALYSIS), Vector2i(MonRecord.SLEEP_MASK, Status.SLEEP), Vector2i(MonRecord.FREEZE, Status.FREEZE),
	Vector2i(MonRecord.BURN, Status.BURN), Vector2i(MonRecord.POISON | MonRecord.TOXIC, Status.POISON),
]


static func cells(data: GameData, icon: Icons, number: int = 0) -> Gen4Cells: ## [param number] is a type or a ball.
	var members: Array = MEMBERS[icon]
	if icon == Icons.TYPE:
		number = data.type_like(number)
	var out: Gen4Cells = Gen4Cells.open(data.gen4_files(), ARCHIVE, int(members[0]) + number, members[1], members[2])
	out.across = 0 # Some say that their tiles lie in a square, which the console's own setting overrules.
	out.shift = SHIFT
	return out


static func type_row(data: GameData, type: int) -> int: ## Of the colours of its icon.
	return TYPE_ROWS[data.type_like(type)]


static func load_colours(data: GameData, into: Gen4Palette, icon: Icons, row: int, number: int = 0) -> void: ## [param number] is a ball.
	into.load(data.gen4_files(), ARCHIVE, int(MEMBERS[icon][3]) + number, row, ROWS.get(icon, 1))


static func load_bar(surface: Gen4Surface, data: GameData, number: int, row: int, wide: bool = false) -> void: ## On background [param number].
	var files: Gen4Files = data.gen4_files()
	var layer: Gen4Layer = surface.layer(number)
	surface.colours.load(files, ARCHIVE, BAR_COLOURS, row, 1)
	layer.load_tiles(files, ARCHIVE, BAR)
	if wide:
		layer.resize(64, 32)
	layer.load_map(files, ARCHIVE, WIDE_BAR_MAP if wide else BAR_MAP)
	layer.repaint(Rect2i(Vector2i.ZERO, layer.size), row)


static func status_of(mon: Dictionary) -> int:
	if int(mon["hp"]) == 0:
		return Status.FAINTED
	for row: Vector2i in STATUSES:
		if int(mon["status"]) & row.x != 0:
			return row.y
	return Status.NONE


static func item_icon(data: GameData, item: int) -> Gen4Cells: ## In row `icon_palette` of its record.
	var files: Gen4Files = data.gen4_files()
	return Gen4Cells.from_bytes(files.unpacked(&"item_icon", int(data.item(item)["icon"])), files.unpacked(&"item_icon", 1), files.unpacked(&"item_icon", 0))


static func text_cells(font: Gen4Font, size: Vector2i, lines: Array, inks: Vector2i, behind: Image = null) -> Gen4Cells: ## [param lines] of `[text, x, y]`, x the right end if below 0, on a sprite [param size] tiles large, placed by its middle.
	var window := Gen4Window.new(size)
	window.fill(0)
	if behind != null:
		window.pixels.blit_rect(behind, Rect2i(Vector2i.ZERO, size * Nds2d.TILE), Vector2i.ZERO)
	window.colours(inks.x, inks.y, 0)
	for line: Array in lines:
		if int(line[1]) < 0:
			window.write_right(font, line[0], -int(line[1]), int(line[2]))
		else:
			window.write(font, line[0], int(line[1]), int(line[2]))
	var out: Gen4Cells = Gen4Cells.picture(window.pixels.get_data(), size.x * Nds2d.TILE, size.y * Nds2d.TILE)
	window.free()
	return out
