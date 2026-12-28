class_name Gen4HeartGoldStorageView
extends RefCounted

## The open box and the party on Johto's touch screen: the wallpaper with the box's name, the pictures
## of everyone, and the red line around the one chosen. A slot is a place of the box, 0 to 29, or of
## the party, 30 to 35, which moves with the panel it stands on.

const ARCHIVE: StringName = &"box"
const FIRST_MEMBER: int = 30 ## The slot of the party's first.
const SLOTS: int = 36
const NOBODY: int = -1
const NOWHERE := Vector2i(-1, -1)
const TOUCH := Vector2i(12, 8) ## From a picture's middle to the corner of where the pen finds it.
const TOUCH_MEMBER: Array[Rect2i] = [Rect2i(-14, -6, 32, 24), Rect2i(-18, -6, 32, 24)] ## By column.
const CELL: int = 24
const GRID := Vector2i(24, 48)
const MEMBERS: Array[Vector2i] = [Vector2i(24, 16), Vector2i(64, 24), Vector2i(24, 48), Vector2i(64, 56), Vector2i(24, 80), Vector2i(64, 88)] ## On the panel.
const COLOURS: int = 4
const FONT_ROW: int = 11
const FRAME_ROW: int = 12
const FRAME_COLOURS: int = 65
const FRAME_TILES: int = 3
const FRAME_MAP: int = 2
const GROUND_MAP: int = 0
const MAP := Vector2i(64, 32)
const PAPER_MAP: int = 15
const PAPER_TILES: int = 16 ## The first wallpaper's; their colours follow the last one's.
const PAPER_COLOURS: int = 40
const PAPER := Vector2i(21, 20)
const PAPER_TOP: int = 1
const FIRST_TILES: Array[int] = [2, 422]
const TILE_COUNT: int = 420
const PAPER_ROWS: Array[int] = [4, 5]
const BARE: int = 0x1001
const ACROSS: int = 23 ## Columns, and ticks, from one box to the next.
const NAME_Y: int = 12
const HAND_COLOURS: int = 69
const HAND_ROWS: int = 3
const RING_ROW: int = 2 ## All of it red.
const ICON_ROW: int = 3
const ITEM_ROW: int = 9
const ITEM_CELLS: int = 80
const RING: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]
const NEAREST: int = 20 ## The order of what is carried.
const FARTHEST: int = 49 ## Two apart, so that the red line goes between, thirty just fit into a priority.
const DIM := Vector2i(6, 10) ## Sixteenths of a picture and of the wallpaper.
const GLIDE: int = 8
const WHITE: int = 16
const BLEACH: int = 8
const SHRINK: int = 40 ## Ticks a released Pokémon takes to go, and [constant GROW] to come back.
const GROW: int = 20

var data: GameData
var storage: Gen4Storage
var surface: Gen4Surface
var panels: Gen4SlidingPanels
var clock: Gen4StorageClock
var party_panel: int = Gen4HeartGoldStoragePanels.Board.PARTY ## What the party stands on, among the panels.
var paper_members := Vector3i(PAPER_MAP, PAPER_TILES, PAPER_COLOURS) ## In the archive: the wallpapers' map, and their first tiles and colours.
var paper_rows: Array[int] = PAPER_ROWS
var first_tiles: Array[int] = FIRST_TILES
var ring_row: int = RING_ROW
var touch_member: Array[Rect2i] = TOUCH_MEMBER
var party_size := Vector2i(11, 18) ## Of its panel, in tiles.
var pictures: Array[Gen4Sprite] = []
var holders: bool = false ## While items are moved, whoever holds none is dim.
var dim: Array[bool] = [false, false] ## The whole box, the whole party.
var clear: int = NOBODY ## Who is not, all the same.
var stripped: int = NOBODY ## Whose item is being carried.
var carried: Array[Array] = [] ## `[record, picture]` of each who is in the hand rather than in a slot.
var _files: Gen4Files
var _ring: Array[Gen4Sprite] = []
var _ringed: Gen4Sprite
var _tiles: Array[PackedByteArray] = [PackedByteArray(), PackedByteArray()]
var _side: int = 0
var _column: int = 0


func _init(page: Gen4Page, boxes: Gen4Storage, sliding: Gen4SlidingPanels) -> void:
	data = page.data
	storage = boxes
	surface = page.bottom
	panels = sliding
	clock = sliding.clock
	_files = data.gen4_files()
	_load()
	pictures.resize(SLOTS)
	_paper(storage.current)
	fill_in()


func _load() -> void: ## All that never changes.
	surface.colours.load(_files, ARCHIVE, COLOURS, 0, 4)
	surface.colours.put(Gen4Font.battle_colours(data), FONT_ROW * Gen4Palette.ROW, Gen4Palette.ROW)
	surface.colours.load(_files, ARCHIVE, FRAME_COLOURS, FRAME_ROW, 2)
	surface.sprite_colours.load(_files, ARCHIVE, HAND_COLOURS, 0, HAND_ROWS)
	surface.sprite_colours.put(Gen4Pics.icon_colours(data), ICON_ROW * Gen4Palette.ROW, 3 * Gen4Palette.ROW)
	surface.layer(2).load_tiles(_files, ARCHIVE, FRAME_TILES)
	surface.layer(2).load_map(_files, ARCHIVE, FRAME_MAP)
	surface.layer(3).resize(MAP.x, MAP.y)
	surface.layer(3).load_map(_files, ARCHIVE, GROUND_MAP)


func place_of(slot: int) -> Vector2i: ## For [Gen4Storage].
	return Vector2i(Gen4Storage.PARTY, slot - FIRST_MEMBER) if slot >= FIRST_MEMBER else Vector2i(storage.current, slot)


static func slot_of(place: Vector2i) -> int:
	return FIRST_MEMBER + place.y if place.x == Gen4Storage.PARTY else place.y


func mon(slot: int) -> Dictionary:
	return storage.mon(place_of(slot)) if slot >= 0 else {}


func spot(slot: int) -> Vector2i:
	if slot >= FIRST_MEMBER:
		return panels.at(party_panel) * Nds2d.TILE + MEMBERS[slot - FIRST_MEMBER]
	return GRID + Vector2i(slot % Gen4Storage.COLUMNS, slot / Gen4Storage.COLUMNS) * CELL


static func depth(slot: int) -> int:
	return Gen4Surface.depth(1 if slot >= FIRST_MEMBER else 3, FARTHEST - 2 * (slot % FIRST_MEMBER))


# The wallpaper.


func _paper(box: int) -> void:
	var number: int = storage.wallpaper(box)
	surface.colours.load(_files, ARCHIVE, paper_members.z + number, paper_rows[_side], 1)
	var tiles: PackedByteArray = Nds2d.characters(_files.unpacked(ARCHIVE, paper_members.y + number))["pixels"].duplicate()
	tiles.resize(TILE_COUNT * Nds2d.TILE_PIXELS)
	_name(box, tiles)
	surface.layer(3).put_tiles(tiles, first_tiles[_side])
	var map: PackedInt32Array = Nds2d.screen(_files.unpacked(ARCHIVE, paper_members.x))["entries"]
	for x: int in ACROSS:
		for y: int in PAPER.y:
			var entry: int = (map[y * PAPER.x + x] & 0xFFF) + first_tiles[_side] | paper_rows[_side] << 12 if x < PAPER.x else _bare(y)
			surface.layer(3).put_entry((_column + x) % MAP.x, PAPER_TOP + y, entry)


func _name(box: int, tiles: PackedByteArray) -> void: ## Written into the wallpaper itself.
	Gen4StorageView.write_name(tiles, storage.name_of(box), Vector2i(PAPER.x * Nds2d.TILE / 2, NAME_Y), data)


func _bare(_row: int) -> int: ## Between two wallpapers.
	return BARE


func repaint() -> void: ## After its wallpaper or its name changed.
	_paper(storage.current)


func whiten(change: Callable) -> void: ## `ov14_021ED9AC`: the wallpaper goes white, changes, and comes back.
	await _bleach(0, WHITE)
	change.call()
	await _bleach(WHITE, 0)


func _bleach(from: int, to: int) -> void:
	var first: int = paper_rows[_side] * Gen4Palette.ROW
	var own := Gen4Palette.new()
	own.load(_files, ARCHIVE, paper_members.z + storage.wallpaper(storage.current), paper_rows[_side], 1)
	surface.colours.blend(first, Gen4Palette.ROW, Color.WHITE, from, own.bytes)
	clock.play(BLEACH, func(tick: int) -> void: surface.colours.blend(first, Gen4Palette.ROW, Color.WHITE, from + (to - from) * tick / BLEACH, own.bytes))
	await clock.settled()


func turn(way: int) -> void: ## [member Gen4Storage.current] has just changed: that box slides in from the side [param way] points to.
	var leaving: Array[Gen4Sprite] = pictures.slice(0, FIRST_MEMBER)
	for slot: int in FIRST_MEMBER:
		pictures[slot] = null
	_side ^= 1
	_column = posmod(_column + way * ACROSS, MAP.x)
	_paper(storage.current)
	fill_in()
	clock.play(ACROSS, _slide.bind(leaving, surface.layer(3).scroll.x, way))
	_slide(0, leaving, surface.layer(3).scroll.x, way)


func _slide(tick: int, leaving: Array[Gen4Sprite], from: int, way: int) -> void:
	var gone: int = way * tick * Nds2d.TILE
	surface.layer(3).scroll = Vector2i(posmod(from + gone, MAP.x * Nds2d.TILE), 0)
	for slot: int in FIRST_MEMBER:
		var home: Vector2i = spot(slot)
		if leaving[slot] != null:
			leaving[slot].position.x = home.x - gone
			if tick == ACROSS:
				leaving[slot].free()
		if pictures[slot] != null:
			pictures[slot].position.x = home.x - gone + way * ACROSS * Nds2d.TILE


# Everyone's pictures.


func fill_in() -> void: ## All of them anew.
	for slot: int in SLOTS:
		refresh(slot)


func refresh(slot: int) -> void:
	if pictures[slot] != null:
		pictures[slot].free()
		pictures[slot] = null
	var row: Dictionary = mon(slot)
	if row.is_empty():
		return
	var sprite: Gen4Sprite = _icon(row)
	sprite.position = spot(slot)
	sprite.z_index = depth(slot)
	pictures[slot] = sprite
	_shade(slot)


func _icon(row: Dictionary) -> Gen4Sprite:
	var out: Gen4Sprite = surface.sprite(Gen4Pics.icon(data, row["species"], row["form"], row["egg"]).one_row(), 0, Vector2i.ZERO)
	out.row = ICON_ROW + Gen4Pics.icon_row(data, row["species"], row["form"], row["egg"])
	return out


func _shade(slot: int) -> void:
	if pictures[slot] == null:
		return
	var plain: bool = slot == clear or not dim[int(slot >= FIRST_MEMBER)] and (not holders or int(mon(slot)["item"]) != 0 and slot != stripped)
	pictures[slot].parts = Gen4Palette.SOLID if plain else DIM


func shade(box: bool, party: bool, but: int = NOBODY) -> void: ## `ov14_021F3488`
	dim = [box, party]
	clear = but
	for slot: int in SLOTS:
		_shade(slot)


func strip(slot: int) -> void: ## [param slot]'s item is in the hand, or back for [constant NOBODY].
	for one: int in [stripped, slot]:
		stripped = slot
		if one != NOBODY:
			_shade(one)


func follow() -> void: ## The party, after its panel has moved.
	for slot: int in range(FIRST_MEMBER, SLOTS):
		if pictures[slot] != null:
			pictures[slot].position = spot(slot)
	follow_ring()


func lift(slot: int) -> Gen4Sprite: ## Over all the others, until it is put somewhere.
	pictures[slot].z_index = Gen4Surface.depth(0, NEAREST)
	return pictures[slot]


func glide(ways: Array[Array]) -> void: ## `ov14_021E65C4`: each of [param ways] a sprite and where it goes, all at once.
	var from: Array = ways.map(func(way: Array) -> Vector2: return (way[0] as Gen4Sprite).position)
	clock.play(GLIDE, func(tick: int) -> void:
		for index: int in ways.size():
			(ways[index][0] as Gen4Sprite).position = (from[index] as Vector2).lerp(Vector2(ways[index][1]), float(tick) / GLIDE).floor())
	await clock.settled()


func shrink(slot: int, back: bool) -> void: ## Of a release, and [param back] again.
	var sprite: Gen4Sprite = lift(slot)
	clock.play(SHRINK, func(tick: int) -> void: sprite.scale = Vector2.ONE * (1.0 - float(tick) / SHRINK))
	await clock.settled()
	if back:
		clock.play(GROW, func(tick: int) -> void: sprite.scale = Vector2.ONE * (float(tick) / GROW))
		await clock.settled()
		sprite.z_index = depth(slot)


# The red line.


func ring(slot: int) -> void: ## `ov14_021F3F6C`
	unring()
	if slot >= 0 and pictures[slot] != null:
		ring_around(pictures[slot])


func ring_around(sprite: Gen4Sprite) -> void:
	if _ringed != sprite:
		unring()
		_ringed = sprite
		for by: Vector2i in RING:
			_ring.append(surface.sprite(sprite.cells, sprite.sequence, Vector2i.ZERO))
	follow_ring()


func follow_ring() -> void:
	for index: int in _ring.size():
		_ring[index].row = ring_row
		_ring[index].z_index = _ringed.z_index - 1
		_ring[index].position = _ringed.position + Vector2(RING[index])


func unring() -> void:
	for copy: Gen4Sprite in _ring:
		copy.free()
	_ring = []
	_ringed = null


static func item_sprite(screen: Gen4Surface, game_data: GameData, item: int, row: int, at: Vector2i, priority: int, order: int, cells: int = ITEM_CELLS) -> Gen4Sprite: ## [param cells] and the sequences after them are in the boxes' archive.
	var files: Gen4Files = game_data.gen4_files()
	var record: Dictionary = game_data.item(item)
	screen.sprite_colours.load(files, &"item_icon", record["icon_palette"], row, 1)
	var out: Gen4Sprite = screen.sprite(Gen4Cells.from_bytes(files.unpacked(&"item_icon", record["icon"]), files.unpacked(ARCHIVE, cells), files.unpacked(ARCHIVE, cells + 1)).one_row(), 0, at, priority, order)
	out.row = row
	return out


func rearrange(change: Callable, gone_to: Vector2i = NOWHERE) -> void: ## [param change] moves Pokémon about in [member storage]; their pictures follow all at once, one that left the box and the party to [param gone_to].
	var before: Array = range(SLOTS).map(mon)
	var old: Array[Gen4Sprite] = pictures.duplicate()
	for one: Array in carried:
		before.append(one[0])
		old.append(one[1])
	carried = []
	change.call()
	var ways: Array[Array] = []
	for slot: int in SLOTS:
		var row: Dictionary = mon(slot)
		var from: int = before.find_custom(func(one: Dictionary) -> bool: return is_same(one, row)) if not row.is_empty() else NOBODY
		pictures[slot] = null
		if from != NOBODY:
			pictures[slot] = old[from]
			old[from] = null
			if Vector2i(pictures[slot].position) != spot(slot):
				ways.append([lift(slot), spot(slot)])
	for sprite: Gen4Sprite in old:
		if sprite != null and gone_to != NOWHERE:
			sprite.z_index = Gen4Surface.depth(0, NEAREST)
			ways.append([sprite, gone_to])
	if not ways.is_empty():
		await glide(ways)
	for sprite: Gen4Sprite in old:
		if sprite != null:
			sprite.free()
	fill_in()


func slot_at(point: Vector2i) -> int: ## The slot under the pen, taken or not; the party's lies over the box.
	for slot: int in range(SLOTS - 1, -1, -1):
		var area := Rect2i(-TOUCH, Vector2i.ONE * CELL) if slot < FIRST_MEMBER else touch_member[slot % 2]
		if area.has_point(point - spot(slot)):
			return slot
		if slot == FIRST_MEMBER and Rect2i(panels.at(party_panel) * Nds2d.TILE, party_size * Nds2d.TILE).has_point(point):
			return NOBODY
	return NOBODY
