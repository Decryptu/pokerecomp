class_name Gen5CruiseMap
extends RefCounted

## The lower screen of the cruise (`demo3d_exp_c_cruiser.c`): the bay, and where the ship is, a step every hundred frames.

const ARCHIVE: StringName = &"tmap_gra"
const LAYER: int = 2
const PACE: int = 100
const LEGS: Array[Array] = [ ## Where the ship is, how it goes on from there and for how many steps.
	[Vector2i(120, 136), Vector2i(0, -4), 25], [Vector2i(124, 36), Vector2i(8, 0), 2], [Vector2i(136, 40), Vector2i(0, 4), 17], [Vector2i(136, 110), Vector2i(0, 6), 10],
]

var _spots: Array[Vector2i] = []
var _ship: Gen4Sprite


func _init(files: Gen4Files, screen: Gen4Surface) -> void:
	for leg: Array in LEGS:
		for step_on: int in int(leg[2]):
			_spots.append((leg[0] as Vector2i) + (leg[1] as Vector2i) * step_on)
	screen.colours.load(files, ARCHIVE, 3)
	var layer: Gen4Layer = screen.layer(LAYER)
	layer.load_tiles(files, ARCHIVE, 9)
	layer.load_map(files, ARCHIVE, 18)
	screen.sprite_colours.load(files, ARCHIVE, 4)
	_ship = screen.sprite(Gen4Cells.open(files, ARCHIVE, 10, 13, 20), 0, _spots[0])


func step(frame: int) -> void:
	var spot: int = frame / PACE
	_ship.visible = spot < _spots.size() - 1
	if _ship.visible:
		_ship.position = Vector2(_spots[spot])
