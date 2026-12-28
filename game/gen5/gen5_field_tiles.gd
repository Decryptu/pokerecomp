class_name Gen5FieldTiles
extends RefCounted
## What the squares of the ground are (`map_attribute.c`): a class in the low half of a number, and flags above it.

enum Flag { WALL = 1, WATER = 2, WILD = 4, TRACKS = 8, RUSTLES = 0x20, MIRRORS = 0x40, SHADOWS = 0x80, SHADED = 0x100 }

const NONE: int = 0xFF
const NOWHERE: int = 0xFFFFFFFF ## Where no land is: a wall.
const PUDDLE: int = 0x02
const GRASS: Array[int] = [0x04, 0x05, 0x21]
const DARK_GRASS: Array[int] = [0x06, 0x07, 0x22]
const VERY_TALL: Array[int] = [0x08, 0x09] ## The second of which is dark too.
const CAVE: int = 0x0A
const DEEP_SAND: int = 0x0C
const SNOW: int = 0x0E
const DEEP_SNOW: int = 0x0F
const MIRROR_ICE: int = 0x10
const RIPPLES: Array[int] = [0x14, 0x15]
const SPLASHES: int = 0x17
const ICE: int = 0x18
const BEACH: int = 0x19
const MIRROR_FLOOR: int = 0x1B
const SWAMP: int = 0x1C
const HOLE: int = 0x1D ## For a boulder.
const MUD: int = 0x1E
const BRIDGE: int = 0x20
const SANDS: Array[int] = [0x0B, 0x0C, 0x23]
const GROTTO_GRASS: int = 0x24
const LEAVES: int = 0x25
const RAIL_SWITCHES: Array[int] = [0x28, 0xA3]
const SPARKS: int = 0x30
const CHARGED_ROCK: int = 0x32
const STILL_WATER: int = 0x3D
const WATERFALL: int = 0x40
const SURF_EDGES: Array[int] = [0x41, 0x44]
const SURF: Array[int] = [0x3D, 0x3E, 0x3F, 0x42, 0x43]
const LEDGES: Array[int] = [0x74, 0x75, 0x73, 0x72] ## By way.
const SLIPS: Array[int] = [0x78, 0x79, 0x77, 0x76]
const CURRENTS: Array[int] = [0x96, 0x97, 0x95, 0x94]
const QUICKSAND: int = 0x7C
const CATWALK: int = 0xBE
const CATWALK_END: int = 0xBF
const COUNTER: int = 0xD4
const SHUT_SIDES: Array[Array] = [[0x53, 0x55, 0x56], [0x54, 0x57, 0x58], [0x52, 0x56, 0x58], [0x51, 0x55, 0x57]] ## By way out.


static func kind(square: int) -> int:
	return square & 0xFFFF


static func has(square: int, flag: Flag) -> bool:
	return square >> 16 & flag != 0


static func shut(square: int) -> bool: ## `MapTile_BlocksCollision`
	return kind(square) == NONE or kind(square) == 0xFFFF or has(square, Flag.WALL)


static func walled(from: int, to: int, way: int) -> bool: ## One of the two has a wall on the side between them.
	return SHUT_SIDES[way].has(kind(from)) or SHUT_SIDES[Gen4Object.opposite(way)].has(kind(to))


static func grass(square: int) -> bool:
	var what: int = kind(square)
	return GRASS.has(what) or DARK_GRASS.has(what) or VERY_TALL.has(what)


static func for_two(square: int) -> bool: ## `MapTile_IsTallGrassDoubleBattle`
	return DARK_GRASS.has(kind(square)) or kind(square) == VERY_TALL[1]


static func stops_bikes(square: int) -> bool: ## `MapTile_IsBlocksCycling`
	var what: int = kind(square)
	return VERY_TALL.has(what) or what == CATWALK or what == CATWALK_END or what == DEEP_SNOW or what == GROTTO_GRASS


static func slides(square: int) -> bool:
	return kind(square) == ICE or kind(square) == MIRROR_ICE


static func starts_surf(under: int, ahead: int) -> bool: ## `CheckSurfBeginTiles`
	return not shut(under) and (has(ahead, Flag.WATER) and not shut(ahead) or SURF_EDGES.has(kind(ahead)))
