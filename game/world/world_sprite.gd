class_name Gen2WorldSprite
extends RefCounted

## One entry from the cartridge's OverworldSprites table plus its decoded
## indexed tile strip. The source uses three sprite types: walking sprites have
## twelve tiles, standing sprites use the same facing layout without movement,
## and still sprites contain one four-tile image.

const TYPE_WALKING: int = 1
const TYPE_STANDING: int = 2
const TYPE_STILL: int = 3
const TYPE_MON_ICON: int = 4

const BIG_SHAPE_NONE: int = 0
const BIG_SHAPE_SYMMETRIC: int = 1
const BIG_SHAPE_ASYMMETRIC: int = 2

const FACING_DOWN: int = 0
const FACING_UP: int = 1
const FACING_LEFT: int = 2
const FACING_RIGHT: int = 3

## Tiles in one half of a walking or standing sprite's strip: three facings of
## four. It is what `OverworldSprites` records as the whole length, because
## `GetUsedSprite` copies that many twice; see [method frame_tile_offset].
const WALKING_HALF_TILES: int = 12

## Tiles in one frame of a mon icon. `LoadOverworldMonIcon` asks for eight, the
## two `.Frameset_PartyMon` steps through.
const MON_ICON_FRAME_TILES: int = 4

## `ChrisStateSprites` and `KrisStateSprites`, the `wPlayerState` lookup
## `GetPlayerSprite` walks; pokegold ships no `KrisStateSprites`.
const SPRITE_PLAYER: int = 0x01
const SPRITE_PLAYER_BIKE: int = 0x02
const SPRITE_SURFING_PIKACHU: int = 0x34
const SPRITE_SURF: int = 0x53
## `SPRITE_SEEL`, which `LoadSurfingPlayerSpriteGraphics` draws the surfing
## player with on all three Generation 1 cartridges.
const SPRITE_SEEL: int = 0x3C
## Yellow's `SPRITE_PIKACHU`, the sheet slot fifteen is drawn from.
const SPRITE_PIKACHU_FOLLOWER: int = 0x3D
const SPRITE_KRIS: int = 0x60
const SPRITE_KRIS_BIKE: int = 0x61
const SPRITE_POKEMON: int = 0x80
## `SPRITE_BIG_SNORLAX`, `_LAPRAS` and `_ONIX`; `SetFacingBigDoll` makes two symmetric.
const BIG_SPRITES: Array[int] = [0x33, 0x47, 0x50]
const BIG_SYMMETRIC_SPRITES: Array[int] = [0x33, 0x47]

## SpriteMons maps the 35 special object bytes to reusable IconPointers shapes.
const MON_ICON_FOR_SPRITE: Array[int] = [
	25, 26, 15, 24, 17, 10, 12, 31, 6, 21, 9, 30, 3, 1, 4, 9, 23, 14,
	5, 22, 2, 18, 19, 11, 29, 16, 27, 20, 13, 8, 7, 32, 35, 34, 33,
]

## constants/sprite_data_constants.asm. `InitPlayerObject` writes one of these
## onto the player object rather than taking the sprite's own default row, and
## the female branch is the only thing that chooses between them.
const PAL_NPC_RED: int = 8
const PAL_NPC_BLUE: int = 9


## `GetPlayerSprite`'s PLAYER_NORMAL row. The bike rows exist in both tables but
## no bike does, so nothing asks for them yet.
static func player_normal_sprite(female: bool) -> int:
	return SPRITE_KRIS if female else SPRITE_PLAYER


## The same table's PLAYER_BIKE row, which `UpdatePlayerSprite` reads once
## `VAR_MOVEMENT` is PLAYER_BIKE.
static func player_bike_sprite(female: bool) -> int:
	return SPRITE_KRIS_BIKE if female else SPRITE_PLAYER_BIKE


## `InitPlayerObject`'s `ln e, PAL_NPC_RED` and its female branch.
static func player_palette(female: bool) -> int:
	return PAL_NPC_BLUE if female else PAL_NPC_RED

var number: int = 0
var address: int = 0
var bank: int = 0
var bytes: int = 0
var tiles: int = 0
var sprite_type: int = TYPE_STILL
var default_palette: int = 0
var icon_number: int = 0
## Whether `Facings`' walking rows reach the icon's second frame. A map object
## never asks: only OBJECT_ACTION_BOUNCE animates one, through the up row. A
## mod's actor is not a map object and steps the strip the party menu steps.
var animate_icon_frames: bool = false
var icon_generation: int = RomRegistry.GEN2


static func from_cache(value: Dictionary) -> Gen2WorldSprite:
	var out := Gen2WorldSprite.new()
	out.number = int(value.get("number", 0))
	out.address = int(value.get("address", 0))
	out.bank = int(value.get("bank", 0))
	out.bytes = int(value.get("bytes", 0))
	out.tiles = int(value.get(
		"tiles", floori(float(out.bytes) / float(PokeTiles.TILE_BYTES))
	))
	out.sprite_type = int(value.get("type", TYPE_STILL))
	out.default_palette = int(value.get("palette", 0))
	return out


static func from_object_graphics(graphics: int) -> Gen2WorldSprite: # A Generation 3 `OBJ_EVENT_GFX_*`.
	var out := Gen2WorldSprite.new()
	out.number = graphics
	out.sprite_type = TYPE_WALKING
	out.icon_generation = RomRegistry.GEN3
	return out


static func from_mon_icon(icon: int, generation: int = RomRegistry.GEN2) -> Gen2WorldSprite:
	var out := Gen2WorldSprite.new()
	out.number = icon
	out.icon_number = icon
	out.icon_generation = generation
	out.tiles = 8
	out.bytes = out.tiles * PokeTiles.TILE_BYTES
	out.sprite_type = TYPE_MON_ICON
	return out


static func mon_icon_for_sprite(sprite_number: int) -> int:
	var index: int = sprite_number - SPRITE_POKEMON
	if index < 0 or index >= MON_ICON_FOR_SPRITE.size():
		return 0
	return MON_ICON_FOR_SPRITE[index]


func is_walking() -> bool:
	return sprite_type == TYPE_WALKING


## Returns the first tile of a 4-tile frame in the source strip: two halves of
## twelve tiles, down, up and left standing, then the same three walking.
## `GetUsedSprite` copies the first half to `vTiles0` and the second to `vTiles1`,
## the `$80` the walking rows of `Facings` add to the object's base tile. Each
## direction has four frames: 0 and 2 standing, 1 and 3 walking. Right reuses left,
## flipped by the renderer, and so does frame 3 of down and up.
func frame_tile_offset(facing: int, frame: int) -> int:
	if sprite_type == TYPE_MON_ICON:
		if tiles < MON_ICON_FRAME_TILES * 2:
			return 0
		## `Facings`' up row is tiles $04 to $07, an icon's second drawing rather
		## than another view, which is what `SetFacingBounce` alternates onto.
		if facing == FACING_UP:
			return MON_ICON_FRAME_TILES
		return MON_ICON_FRAME_TILES if animate_icon_frames and is_walking_frame(frame) else 0
	if tiles <= 4 or sprite_type == TYPE_STILL:
		return 0
	var facing_index: int = clampi(facing, FACING_DOWN, FACING_RIGHT)
	if facing_index == FACING_RIGHT:
		facing_index = FACING_LEFT
	var offset: int = facing_index * 4
	if is_walking_frame(frame) and tiles >= WALKING_HALF_TILES * 2:
		offset += WALKING_HALF_TILES
	return offset


## Whether [param frame] is one of the two walking drawings rather than one of
## the two standing ones.
static func is_walking_frame(frame: int) -> bool:
	return (clampi(frame, 0, 3) & 1) == 1


## Whether the whole 16x16 image is mirrored: right always is, since it reuses
## left, and so is frame 3 of down and up.
static func frame_is_mirrored(facing: int, frame: int) -> bool:
	if facing == FACING_RIGHT:
		return true
	return clampi(frame, 0, 3) == 3 and facing in [FACING_DOWN, FACING_UP]


## Composes one 16x16 object image from the source's horizontal tile strip.
## Colour index zero is transparent under the Game Boy object-palette rules.
static func image_for(
	sprite: Gen2WorldSprite,
	indices: PackedByteArray,
	palette: PackedColorArray,
	facing: int = FACING_DOWN,
	frame: int = 0,
) -> Image:
	var pixels: PackedInt32Array = Gen2PicImage.canvas(16, 16)
	if sprite == null or sprite.tiles < 4:
		return Gen2PicImage.canvas_image(pixels, 16, 16)
	var width: int = sprite.tiles * PokeTiles.TILE_WIDTH
	var source_tile: int = sprite.frame_tile_offset(facing, frame)
	if source_tile < 0 or source_tile + 4 > sprite.tiles or indices.size() < width * 8:
		return Gen2PicImage.canvas_image(pixels, 16, 16)

	var table: PackedInt32Array = Gen2PicImage.lookup(palette, true)
	for tile: int in 4:
		var read: Array = Gen1Layout.mon_icon_quadrant(sprite.icon_number - 1, tile) \
			if sprite.sprite_type == TYPE_MON_ICON and sprite.icon_generation == RomRegistry.GEN1 \
			else [tile, false]
		Gen2PicImage.blit_tile(
			pixels, 16, 16, indices, sprite.tiles, source_tile + int(read[0]),
			(tile & 1) * PokeTiles.TILE_WIDTH, (tile >> 1) * PokeTiles.TILE_HEIGHT,
			table, bool(read[1])
		)

	var image: Image = Gen2PicImage.canvas_image(pixels, 16, 16)
	if frame_is_mirrored(facing, frame):
		image.flip_x()
	return image


## FacingsBigDollSymmetric and FacingsBigDollAsymmetric: 8x8 tiles at explicit
## 32x32 offsets, rows as data/sprites/facings.asm writes them, `y, x, flip, tile`.
static func big_image_for(
	sprite: Gen2WorldSprite,
	indices: PackedByteArray,
	palette: PackedColorArray,
	shape: int,
) -> Image:
	var pixels: PackedInt32Array = Gen2PicImage.canvas(32, 32)
	if sprite == null or shape == BIG_SHAPE_NONE:
		return Gen2PicImage.canvas_image(pixels, 32, 32)
	var tile_width: int = sprite.tiles
	if tile_width <= 0 or indices.size() < tile_width * PokeTiles.TILE_PIXELS:
		return Gen2PicImage.canvas_image(pixels, 32, 32)
	var table: PackedInt32Array = Gen2PicImage.lookup(palette, true)
	for placement: Array in _big_placements(shape):
		Gen2PicImage.blit_tile(
			pixels, 32, 32, indices, tile_width, int(placement[3]),
			int(placement[1]), int(placement[0]), table, bool(placement[2])
		)
	return Gen2PicImage.canvas_image(pixels, 32, 32)


## `SetFacingBigDoll`'s choice for a variable big doll's resolved sprite.
static func big_doll_shape(sprite_number: int) -> int:
	return BIG_SHAPE_SYMMETRIC if sprite_number in BIG_SYMMETRIC_SPRITES \
		else BIG_SHAPE_ASYMMETRIC


static func _big_placements(shape: int) -> Array:
	if shape == BIG_SHAPE_SYMMETRIC:
		return [
			[0, 0, false, 0], [0, 8, false, 1], [8, 0, false, 2], [8, 8, false, 3],
			[16, 0, false, 4], [16, 8, false, 5], [24, 0, false, 6], [24, 8, false, 7],
			[0, 24, true, 0], [0, 16, true, 1], [8, 24, true, 2], [8, 16, true, 3],
			[16, 24, true, 4], [16, 16, true, 5], [24, 24, true, 6], [24, 16, true, 7],
		]
	if shape == BIG_SHAPE_ASYMMETRIC:
		return [
			[0, 0, false, 0], [0, 8, false, 1], [8, 0, false, 4], [8, 8, false, 5],
			[16, 8, false, 7], [24, 8, false, 10], [0, 24, false, 3], [0, 16, false, 2],
			[8, 24, true, 2], [8, 16, false, 6], [16, 24, false, 9], [16, 16, false, 8],
			[24, 24, true, 4], [24, 16, false, 11],
		]
	return []
