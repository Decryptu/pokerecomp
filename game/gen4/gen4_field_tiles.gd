class_name Gen4FieldTiles
extends RefCounted
## What a map square's behaviour byte means (`map_tile_behavior.c`, HeartGold's `metatile_behavior.c`).
## The families share their numbers, apart from the few that [member _heartgold] tells apart.

const NONE: int = 0xFF ## No land is loaded there.
const TALL_GRASS: int = 0x02
const VERY_TALL_GRASS: int = 0x03
const HEADBUTT: int = 0x06
const WHIRLPOOL: int = 0x11
const WATERFALL: int = 0x13
const SHALLOW_WATER: int = 0x17
const ICE: int = 0x20
const LADDER_NORTH: int = 0x3C
const LADDER_SOUTH: int = 0x3D
const LADDER_DOWN: int = 0x3E
const ROCK_CLIMB_NORTH_SOUTH: int = 0x4B
const ROCK_CLIMB_EAST_WEST: int = 0x4C
const PLATE_WALL: int = 0x59 ## `TILE_BEHAVIOR_DYNAMIC_HEIGHT_COLLISION`
const STAIRS_EAST: int = 0x5E
const STAIRS_WEST: int = 0x5F
const WARP_PANEL: int = 0x67
const DOOR: int = 0x69
const ESCALATOR_FLIP: int = 0x6A
const ESCALATOR: int = 0x6B
const BRIDGE_START: int = 0x70
const PC: int = 0x83
const TOWN_MAP: int = 0x85
const TV: int = 0x86
const SNOW_DEEP: int = 0xA1
const SNOW_DEEPEST: int = 0xA3
const MUD_DEEP: int = 0xA5
const MUD_DEEP_GRASS: int = 0xA7
const SNOW_SHALLOW: int = 0xA8
const SNOW_SHADED: int = 0xA9
const RAMP_EAST: int = 0xD7
const RAMP_WEST: int = 0xD8
const BIKE_PARKING: int = 0xDB

const JUMPS: Array[int] = [0x3A, 0x3B, 0x39, 0x38] ## By direction: north, south, west, east.
const DOUBLE_JUMPS: Array[int] = [0x5A, 0x5B, 0x5C, 0x5D]
const WARP_ENTRANCES: Array[int] = [0x64, 0x65, 0x63, 0x62]
const WARPS: Array[int] = [0x6E, 0x6F, 0x6D, 0x6C]
const SLIDES: Array[int] = [0x42, 0x43, 0x41, 0x40]
const WALLS: Array[Array] = [[0x32, 0x34, 0x35, 0x49], [0x33, 0x36, 0x37, 0x49], [0x31, 0x35, 0x37, 0x4A], [0x30, 0x34, 0x36, 0x4A]]
const FLAG_SURFABLE: int = 1
const FLAG_WILD: int = 2

var _heartgold: bool = false
var _flags := PackedByteArray() ## `sTileBehaviorFlags`


func _init(family: StringName, flags: PackedByteArray) -> void:
	_heartgold = family == &"heartgold"
	_flags = flags


func surfable(tile: int) -> bool:
	return tile < _flags.size() and _flags[tile] & FLAG_SURFABLE != 0


func wild(tile: int) -> bool: ## Wild Pokémon live there.
	return tile < _flags.size() and _flags[tile] & FLAG_WILD != 0


static func walls(tile: int, direction: int) -> bool: ## Cannot be left that way, nor entered from the opposite one.
	return WALLS[direction].has(tile)


static func grass(tile: int) -> bool:
	return tile == TALL_GRASS or tile == VERY_TALL_GRASS


static func puddle(tile: int) -> bool:
	return tile == 0x16 or tile == 0x1D


static func mud(tile: int) -> bool:
	return tile == 0xA4 or tile == MUD_DEEP


static func grassy_mud(tile: int) -> bool:
	return tile == 0xA6 or tile == MUD_DEEP_GRASS


static func snow(tile: int) -> bool:
	return tile >= SNOW_DEEP and tile <= SNOW_DEEPEST or tile == SNOW_SHALLOW


static func sand(tile: int) -> bool:
	return tile == 0x21


static func bike_slope(tile: int) -> bool:
	return tile == 0xD9 or tile == 0xDA


static func bridge(tile: int) -> bool:
	return tile > BRIDGE_START and tile <= 0x7D


func bridge_over_water(tile: int) -> bool:
	return tile == 0x73 or not _heartgold and (tile == 0x78 or tile == 0x7C)


static func bridge_over_sand(tile: int) -> bool:
	return tile == 0x74 or tile == 0x79 or tile == 0x7D


static func bridge_over_snow(tile: int) -> bool:
	return tile == 0x75


static func bike_bridge_vertical(tile: int) -> bool:
	return tile >= 0x76 and tile <= 0x79


static func bike_bridge_horizontal(tile: int) -> bool:
	return tile >= 0x7A and tile <= 0x7D


func reflective(tile: int) -> bool:
	return tile == 0x1D or tile == (0x2D if _heartgold else 0x2C) or _heartgold and tile == ICE


func mirrors(tile: int) -> bool: ## `TileBehavior_HasReflectiveSurface`
	return reflective(tile) or puddle(tile) or tile == 0x10


func ladder(tile: int) -> bool:
	return _heartgold and tile >= LADDER_NORTH and tile <= LADDER_DOWN


func stairs(tile: int) -> bool:
	return tile == STAIRS_EAST or tile == STAIRS_WEST


## The direction a warp under the player's feet has to be walked in, or -1 when any will do.
static func warp_side(tile: int) -> int:
	if tile == STAIRS_EAST:
		return 3
	if tile == STAIRS_WEST:
		return 2
	var side: int = WARP_ENTRANCES.find(tile)
	return side if side >= 0 else WARPS.find(tile)
