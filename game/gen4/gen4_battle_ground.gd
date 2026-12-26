class_name Gen4BattleGround
extends RefCounted

## What a battle takes place on: the picture behind it (`battle_display.c`, `BattleBackground_Load`)
## and the two patches the sides stand on (`terrain.c`), which slide in.

const LAYER: int = 3
const PRIORITY: int = 3
const BACKDROPS: StringName = &"batt_bg"
const FIRST_PICTURE: int = 3
const MAP: int = 2
const MAP_TILES := Vector2i(64, 32)
const FIRST_COLOURS: Dictionary = {&"diamond": 158, &"platinum": 172, &"heartgold": 176}
const DAYTIMES: int = 3 ## Day, evening, night.
const OUTDOORS: Array[int] = [0, 1, 2, 3, 4, 5] ## The backgrounds with colours for each.
const DAYTIME: Array[int] = [0, 0, 1, 2, 2] ## By part of the day, morning first.
const PATCHES: StringName = &"batt_obj"
const PATCH: Array = [
	[0x87, 0x91, 0x7F, 0x97, 0x8B, 0x95, 0x8D, 0x85, 0x89, 0x8F, 0x93, 0x97, 0x99, 0x9B, 0x9D, 0x9F, 0xA1, 0xA3, 0xA5, 0xA7, 0xA9, 0xAB, 0xAD, 0xAF],
	[0x88, 0x92, 0x82, 0x98, 0x8C, 0x96, 0x8E, 0x86, 0x8A, 0x90, 0x94, 0x94, 0x9A, 0x9C, 0x9E, 0xA0, 0xA2, 0xA4, 0xA6, 0xA8, 0xAA, 0xAC, 0xAE, 0xB0],
] ## Characters by terrain, the player's side then the foe's.
const PATCH_COLOURS: Array[int] = [7, 22, 1, 31, 13, 28, 16, 4, 10, 19, 25, 25, 34, 37, 40, 43, 46, 49, 52, 55, 58, 61, 64, 67]
const PATCH_CELLS: Array[int] = [128, 131] ## Their animation is the member after.
const PATCH_DIAMOND: Array = [
	[0x5F, 0x69, 0x57, 0x6F, 0x63, 0x6D, 0x65, 0x5D, 0x61, 0x67, 0x6B, 0x6B],
	[0x60, 0x6A, 0x5A, 0x70, 0x64, 0x6E, 0x66, 0x5E, 0x62, 0x68, 0x6C, 0x6C],
]
const PATCH_COLOURS_DIAMOND: Array[int] = [7, 22, 1, 31, 13, 28, 16, 4, 10, 19, 25, 25]
const PATCH_CELLS_DIAMOND: Array[int] = [88, 91]
const PATCH_AWAY: Array[Vector2i] = [Vector2i(336, 136), Vector2i(-80, 88)]
const PATCH_HOME: Array[int] = [64, 192]
const PATCH_ORDER: int = 1000
const BAKED_ROW: int = 7 ## The picture's colours that are the patches'.
const PACE: int = 8
const WAITS: int = 28 ## Steps before the slide.
const DRIFT := Vector2i(4, 33) ## The picture's own pace, half the patches', and for how many steps; it sets off one after them.

var data: GameData
var surface: Gen4Surface
var background: int
var terrain: int
var daytime: int
var row: int ## Of the sprites' colours.
var patches: Array[Gen4Sprite] = []
var _wait: int = 0
var _slides: bool = false
var _drifts: int = 0 ## Steps left to it.
var _plain: PackedByteArray ## The picture's tiles without the patches.


func _init(source: GameData, on: Gen4Surface, back: int, ground: int, part_of_day: int, palette_row: int = 0) -> void:
	data = source
	surface = on
	background = back
	terrain = ground
	daytime = DAYTIME[clampi(part_of_day, 0, DAYTIME.size() - 1)]
	row = palette_row
	var files: Gen4Files = data.gen4_files()
	var behind: Gen4Layer = surface.layer(LAYER)
	surface.set_priority(LAYER, PRIORITY)
	behind.step = 0
	behind.resize(MAP_TILES.x, MAP_TILES.y)
	behind.load_tiles(files, BACKDROPS, FIRST_PICTURE + background)
	behind.load_map(files, BACKDROPS, MAP)
	_plain = behind.tiles.duplicate()
	surface.colours.load(files, BACKDROPS, int(FIRST_COLOURS[Gen4Layout.family(data.id)]) + background * DAYTIMES + (daytime if background in OUTDOORS else 0), 0)
	_lay()


func _lay() -> void:
	var files: Gen4Files = data.gen4_files()
	var diamond: bool = Gen4Layout.family(data.id) == &"diamond"
	var colours: Array[int] = PATCH_COLOURS_DIAMOND if diamond else PATCH_COLOURS
	surface.sprite_colours.load(files, PATCHES, colours[terrain] + daytime, row, 1)
	surface.colours.load(files, PATCHES, colours[terrain] + daytime, BAKED_ROW, 1)
	for side: int in 2:
		var cell: int = (PATCH_CELLS_DIAMOND if diamond else PATCH_CELLS)[side]
		var sheet: Gen4Cells = Gen4Cells.open(files, PATCHES, (PATCH_DIAMOND if diamond else PATCH)[side][terrain], cell, cell + 1)
		var patch: Gen4Sprite = surface.sprite(sheet, 0, PATCH_AWAY[side], PRIORITY, PATCH_ORDER)
		patch.row = row
		patches.append(patch)


func backdrop(at_night: int = daytime) -> Color: ## What the screen fades in from.
	return Gen4Palette.colour_of(Gen4Tables.of(data.gen4_files(), &"battle_backdrops").decode_u16((background * DAYTIMES + at_night) * 4))


func change(ground: int) -> void: ## `BattleDisplay_SetBackground`.
	terrain = ground
	var places: Array = patches.map(func(patch: Gen4Sprite) -> Vector2: return patch.position)
	for patch: Gen4Sprite in patches:
		patch.queue_free()
	patches.clear()
	_lay()
	for side: int in patches.size():
		patches[side].position = places[side]
	if not _slides:
		_bake()


## `BattleSystem_BakeSpritesToBackground`: once they are home the patches are part of the picture, and are coloured, shaken and replaced with it.
func _bake() -> void:
	clear()
	for patch: Gen4Sprite in patches:
		surface.layer(LAYER).stamp(patch, BAKED_ROW * Gen4Palette.ROW)
		patch.visible = false


func clear() -> void: ## The picture alone.
	surface.layer(LAYER).put_tiles(_plain.duplicate())


func slide_in(wait: int = WAITS) -> void:
	_wait = wait
	_slides = true
	_drifts = DRIFT.y
	surface.layer(LAYER).scroll.x = -DRIFT.x * DRIFT.y


func arrive() -> void: ## At once.
	_slides = false
	_drifts = 0
	surface.layer(LAYER).scroll.x = 0
	for side: int in patches.size():
		patches[side].position.x = PATCH_HOME[side]
	_bake()


func moving() -> bool:
	return _slides


func step() -> void:
	if not _slides:
		return
	if _wait > 0:
		_wait -= 1
		return
	_slides = false
	if patches[0].position.x != PATCH_AWAY[0].x and _drifts > 0:
		_drifts -= 1
		surface.layer(LAYER).scroll.x += DRIFT.x
	for side: int in patches.size():
		patches[side].position.x = move_toward(patches[side].position.x, PATCH_HOME[side], PACE)
		_slides = _slides or patches[side].position.x != PATCH_HOME[side]
	if not _slides:
		_bake()
