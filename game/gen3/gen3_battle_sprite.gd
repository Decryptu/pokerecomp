class_name Gen3BattleSprite
extends RefCounted # `struct Sprite` with its OAM fields flat; [Gen3BattleStage] owns, moves and draws them.

const AFFINE_NORMAL: int = 1
const AFFINE_DOUBLE: int = 3
const BLEND: int = 1 # `ST_OAM_OBJ_BLEND`.
const WINDOW: int = 2

var id: int = -1
var in_use: bool = true
var x: int = 0
var y: int = 0
var x2: int = 0
var y2: int = 0
var data := PackedInt32Array([0, 0, 0, 0, 0, 0, 0, 0])
var callback := Callable()
var invisible: bool = false
var coord_offset: bool = false
var template: Dictionary = {}
var sheet: Gen3TileSheet
var tile: int = 0 # `oam.tileNum`, from the start of [member sheet].
var tile_base: int = 0 # `sheetTileStart`, which each animation frame counts from.
var palette: int = 0
var shape: int = 0
var size: int = 0
var priority: int = 0
var subpriority: int = 0
var blend: int = 0
var mosaic: bool = false
const FLIP_H: int = 1
const FLIP_V: int = 2

var h_flip: bool = false # `hFlip`, crossed with the flip of the next animation frame.
var v_flip: bool = false
var mirror: int = 0 # The flips in `oam.matrixNum`, which an empty animation leaves alone.
var affine_mode: int = 0
var affine_param: int = 0 # `oam.affineParam`, which callbacks borrow to count with.
var matrix := Vector4i(256, 0, 0, 256)
var center := Vector2i.ZERO
var anim := Gen3SpriteAnim.new()
var affine := Gen3AffineAnim.new()
var subsprites: Array = [] # `[offset, size, tile]` rows drawn in place of the sprite's own cell.
var cut: int = 0 # Rows of the picture left from its top once it sinks, 0 for all.
var anim_uses_sheet: bool = true
var links: Dictionary = {} # What the cartridge packs in pointers or global ids.


func copy(to: int) -> Gen3BattleSprite: # A `struct Sprite` assignment.
	var out := Gen3BattleSprite.new()
	for property: Dictionary in get_property_list():
		if int(property["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE != 0 and not property["name"] in ["anim", "affine", "links"]:
			out.set(property["name"], get(property["name"]))
	out.id = to
	out.data = data.duplicate()
	out.links = links.duplicate()
	_copy_state(anim, out.anim)
	_copy_state(affine, out.affine)
	return out


static func _copy_state(from: RefCounted, to: RefCounted) -> void:
	for property: Dictionary in from.get_property_list():
		if int(property["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE != 0:
			to.set(property["name"], from.get(property["name"]))


func dimensions() -> Vector2i:
	return Gen3SpriteTemplate.SIZES[shape][size]


func center_to_corner() -> void: # `CalcCenterToCornerVec`.
	var pixels: Vector2i = dimensions()
	center = -pixels if affine_mode == AFFINE_DOUBLE else -(pixels / 2)


func start_anim(number: int) -> void:
	anim.start(number)


func start_affine(number: int) -> void:
	affine.start(number)


func init_affine() -> void: # `InitSpriteAffineAnim`.
	center_to_corner()
	affine.start(0)


func set_scale(horizontal: int, vertical: int, rotation: int) -> void: # `SetSpriteRotScale`: 0x100 is life size and a larger number smaller.
	var angle: int = rotation >> 8 & 0xFF
	var sine: int = Gen3AffineAnim._bios_sine[angle]
	var cosine: int = Gen3AffineAnim._bios_sine[(angle + 64) & 0xFF]
	matrix = Vector4i(horizontal * cosine >> 14, -(horizontal * sine) >> 14, vertical * sine >> 14, vertical * cosine >> 14)


func animate() -> void: # `AnimateSprite`, whose image animation waits on nothing the affine one does.
	if not anim.anims.is_empty():
		anim.affine = affine_mode & 1 != 0
		anim.animate()
		if anim_uses_sheet and anim.shown:
			tile = tile_base + anim.image
		if affine_mode & 1 == 0 and anim.turned:
			mirror = int(anim.h_flip != h_flip) * FLIP_H | int(anim.v_flip != v_flip) * FLIP_V
		anim.shown = false
		anim.turned = false
	if affine_mode & 1 != 0 and not affine.anims.is_empty():
		affine.animate()
		if affine.enabled and not affine.paused and not affine.beginning:
			matrix = affine.matrix()


func position() -> Vector2i:
	return Vector2i(x + x2, y + y2)
