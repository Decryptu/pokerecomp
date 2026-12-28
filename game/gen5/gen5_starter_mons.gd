class_name Gen5StarterMons
extends RefCounted
## The three Pokémon on the other screen of [Gen5StarterPage]: they stand far off in the dark, and the one that is picked
## comes to the front in two jumps, where its kind and its name are told.

const SPECIES: Array[int] = [495, 498, 501] ## Snivy, Tepig and Oshawott.
const TYPES: Array[int] = [Gen5Names.Type.GRASS, Gen5Names.Type.FIRE, Gen5Names.Type.WATER] ## That the texts tell.
const NONE: int = -1
const COLOURS: Array[Vector2i] = [Vector2i(0, 1), Vector2i(2, 3), Vector2i(4, 5)] ## Members: lit, and in the dark.
const TILES: int = 12
const CELLS: int = 21
const MOTIONS: int = 25
const PLACES: Array[Array] = [ ## Far off, half way and at the front.
	[Vector2(53, 73), Vector2(90, 83), Vector2(128, 94)], [Vector2(128, 68), Vector2(128, 81), Vector2(128, 94)],
	[Vector2(202, 73), Vector2(165, 83), Vector2(128, 94)]]
const SIZES: Array[int] = [8, 12, 16] ## In sixteenths, at each.
const JUMP: int = 4 ## Frames.
const REST: int = 8 ## Between the two.
const HEIGHT: float = 32.0
const WAY: int = JUMP + REST + JUMP
const LEVELS: int = 16
const GROUNDS: Array[int] = [9, 8, 10, 7] ## The background's colours for each, and for none.
const GROUND_ROWS := Vector2i(8, 8) ## The first and how many.
const BEHIND: int = 3 ## Priorities.
const AHEAD: int = 2

var picked: int = NONE
var arrived: bool = false ## On the last step.
var _surface: Gen4Surface
var _far: Array[Gen4Sprite] = []
var _near: Array[Gen4Sprite] = []
var _lit: Array[PackedByteArray] = []
var _dark: Array[PackedByteArray] = []
var _sizes: Array[int] = [] ## A changed starter has only its small picture.
var _shade: Array[int] = [LEVELS, LEVELS, LEVELS]
var _frame: int = 0
var _shown: int = 0
var _grounds: Array[PackedByteArray] = []
var _ground: int = GROUNDS.size() - 1
var _ground_from: PackedByteArray
var _ground_level: int = LEVELS


static func species(data: GameData, index: int) -> int:
	return int(Gen4WorldCatalog.starter(data, SPECIES[index]).get("species", SPECIES[index]))


func _init(surface: Gen4Surface, data: GameData) -> void:
	var files: Gen4Files = data.gen4_files()
	_surface = surface
	for member: int in GROUNDS:
		_grounds.append(_row(files, member, GROUND_ROWS.x, GROUND_ROWS.y))
	surface.colours.put(_grounds[_ground], GROUND_ROWS.x * Gen4Palette.ROW)
	for index: int in SPECIES.size():
		var picture: Array = Gen5Pics.still_of(data, species(data, index))
		var usual: bool = species(data, index) == SPECIES[index]
		_lit.append(_row(files, COLOURS[index].x, 0, 1) if usual else picture[1])
		_dark.append(_row(files, COLOURS[index].y, 0, 1) if usual else _darkened(picture[1]))
		surface.sprite_colours.put(_dark[index], index * Gen4Palette.ROW)
		var still: Gen4Sprite = surface.sprite(picture[0], 0, Vector2i(PLACES[index][0]), BEHIND, 2)
		var cells: Gen4Cells = Gen4Cells.open(files, Gen5StarterPage.ARCHIVE, TILES + index, CELLS + index, MOTIONS + index) if usual else picture[0]
		_sizes.append(1 if usual else 2)
		var moving: Gen4Sprite = surface.sprite(cells, 0, Vector2i(PLACES[index][0]), BEHIND, 2)
		for sprite: Gen4Sprite in [still, moving]:
			sprite.row = index
			sprite.visible = false
		_far.append(still)
		_near.append(moving)


static func _row(files: Gen4Files, member: int, first: int, count: int) -> PackedByteArray:
	return Nds2d.palette(files.unpacked(Gen5StarterPage.ARCHIVE, member)).slice(first * Gen4Palette.ROW * 4, (first + count) * Gen4Palette.ROW * 4)


func appear() -> void: ## All of them, little by little.
	_shown = 1
	for sprite: Gen4Sprite in _far:
		sprite.visible = true
		sprite.parts = Vector2i(0, LEVELS)


func appeared() -> bool:
	return _shown > LEVELS


func pick(which: int) -> void: ## The others are back in their places at once.
	if which != picked:
		_put_back()
		picked = which
		_frame = 0
	if _ground != (which if which != NONE else GROUNDS.size() - 1):
		_ground = which if which != NONE else GROUNDS.size() - 1
		_ground_from = _surface.colours.bytes.slice(GROUND_ROWS.x * Gen4Palette.ROW * 4, (GROUND_ROWS.x + GROUND_ROWS.y) * Gen4Palette.ROW * 4)
		_ground_level = 0


func _put_back() -> void:
	if picked == NONE:
		return
	_far[picked].visible = true
	_near[picked].visible = false
	_near[picked].z_index = Gen4Surface.depth(BEHIND, 2)
	_shade[picked] = LEVELS
	_surface.sprite_colours.put(_dark[picked], picked * Gen4Palette.ROW)


func step(frames: int) -> void:
	arrived = false
	if _shown > 0 and not appeared():
		_shown = mini(_shown + frames, LEVELS + 1)
		for sprite: Gen4Sprite in _far:
			sprite.parts = Gen4Palette.SOLID if appeared() else Vector2i(_shown, LEVELS - _shown)
	if _ground_level < LEVELS:
		_ground_level = mini(_ground_level + frames, LEVELS)
		_surface.colours.put(_between(_ground_from, _grounds[_ground], _ground_level), GROUND_ROWS.x * Gen4Palette.ROW)
	if picked == NONE:
		return
	if _shade[picked] > 0:
		_shade[picked] = maxi(_shade[picked] - frames, 0)
		_surface.sprite_colours.put(_between(_lit[picked], _dark[picked], _shade[picked]), picked * Gen4Palette.ROW)
	if _frame <= WAY:
		_far[picked].visible = false
		_near[picked].visible = true
		_place(_near[picked], PLACES[picked], mini(_frame, WAY))
		_near[picked].enlarged *= _sizes[picked]
		arrived = _frame == WAY
		_near[picked].z_index = Gen4Surface.depth(AHEAD if arrived else BEHIND, 0)
		_frame = _frame + frames if arrived or _frame + frames > WAY + 1 else mini(_frame + frames, WAY)


static func _darkened(colours: PackedByteArray) -> PackedByteArray: ## An eighth, as the cartridge's own three.
	var black: PackedByteArray = colours.duplicate()
	for index: int in black.size():
		black[index] = 255 if index % 4 == 3 else 0
	return _between(colours, black, LEVELS - LEVELS / 8)


static func _between(from: PackedByteArray, to: PackedByteArray, sixteenths: int) -> PackedByteArray:
	var out: PackedByteArray = to.duplicate()
	for index: int in from.size():
		var value: int = ((from[index] >> 3) * (LEVELS - sixteenths) + (to[index] >> 3) * sixteenths) / LEVELS
		out[index] = value << 3 | value >> 2
	return out


static func _place(sprite: Gen4Sprite, places: Array, frame: int) -> void:
	var second: bool = frame > JUMP
	var gone: int = clampi(frame - (JUMP + REST if second else 0), 0, JUMP)
	var share: float = float(gone) / JUMP
	var from: int = int(second)
	var at: Vector2 = (places[from] as Vector2).lerp(places[from + 1], share)
	var up: float = HEIGHT * (1.0 - pow(2.0 * share - 1.0, 2.0))
	sprite.position = Vector2(int(at.x), int(at.y - up))
	sprite.enlarged = Vector2.ONE * lerpf(SIZES[from], SIZES[from + 1], share) / LEVELS
