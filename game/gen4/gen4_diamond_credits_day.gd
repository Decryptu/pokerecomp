class_name Gen4DiamondCreditsDay
extends Gen4DiamondCreditsRide

## The ride by day (`ov84_021D95CC`): a cloud of many shapes, each melting into the next, and an island that rises.

const SKIES: Array[Vector2i] = [Vector2i(8, 10), Vector2i(12, 14), Vector2i(16, 18)]
const RIGHTWARD: int = 0x80
const FADE: int = 16
const REST: Array[int] = [370, 270, 300] ## Steps for each sky.
const ISLAND: int = 57 ## Its cells, with the sequence, the characters and the colours after them.
const ISLAND_ROW: int = 15
const ISLAND_AT := Vector2i(0, 192)
const ISLAND_RISE: int = 0x40
const ISLAND_PRIORITY: int = 2
const ISLAND_ORDER: int = 5

var _island: Gen4Sprite
var _risen: int = 0


func _init(owner: Gen4DiamondCreditsPage) -> void:
	super(owner, Hour.DAY)


func _set_out() -> void:
	_lay(NEAR, SKIES[0].x, SKIES[0].y)
	_lay(FAR, SKIES[1].x, SKIES[1].y)
	page.bottom.sprite_colours.load(page.files, ARCHIVE, ISLAND + 3, ISLAND_ROW)
	_island = page.bottom.sprite(Gen4Cells.open(page.files, ARCHIVE, ISLAND + 2, ISLAND, ISLAND + 1), 0, ISLAND_AT, ISLAND_PRIORITY, ISLAND_ORDER)


func run() -> bool:
	_drift += RIGHTWARD
	_scroll(_drift >> NdsFixed.SHIFT)
	_risen += ISLAND_RISE
	_island.position.y = ISLAND_AT.y * NdsFixed.ONE - _risen >> NdsFixed.SHIFT
	match _state:
		0:
			_light_up(FADE)
		1:
			if page.darkened():
				_next()
		2:
			if _passed(REST[0]):
				_melt(FAR, NEAR)
		3:
			if _melted():
				_lay(NEAR, SKIES[2].x, SKIES[2].y)
				_next()
		4:
			if _passed(REST[1]):
				_melt(NEAR, FAR)
		5:
			if _melted():
				_next()
		6:
			if _passed(REST[2]):
				_go_dark()
		7:
			return page.darkened()
	return false


func close() -> void:
	_island.queue_free()
	super()
