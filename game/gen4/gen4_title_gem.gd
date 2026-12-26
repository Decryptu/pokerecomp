class_name Gen4TitleGem
extends Gen4TitleEntrance

## Diamond's and Pearl's (`ov63_021D7D74`): the gem their dragon bears flares up under the name of the series, which the
## movie left there and which takes on its colours; then the camera draws back until the whole dragon is seen, and it
## moves once.

const MOVIE: StringName = &"op_demo"
const NAME_LAYER: int = 1
const NAMES: Dictionary = {RomRegistry.DIAMOND: [11, 12, 10], RomRegistry.PEARL: [8, 9, 7]} ## Tiles, map and colours.
const FROM: Dictionary = { ## Where the camera is at first, and what it looks at.
	RomRegistry.DIAMOND: [Vector3(0, 65, 72), Vector3(0, 90, 0)],
	RomRegistry.PEARL: [Vector3(-65, 41, 19), Vector3(0, 11, 18)],
}
const FLARE_COUNT: int = 62
const NAME_COUNT: int = 116
const MOVES_COUNT: int = 191 ## The dragon,
const BACK_COUNT: int = 206 ## and the camera,
const PACE: float = 3.0 ## each of whose numbers changes by this much a step.
const STAYS: int = 91 ## Steps the title waits once the camera is there.
const DIM: float = 5.0 ## The second light's colour, and what it gains and loses a step.
const SHINES: float = 2.0

var _ways: Array[Vector3]
var _name_colours := Gen4Palette.new()
var _still_again: int ## The step the dragon has come round by.
var _from: Vector3
var _at: Vector3
var _shines: float = DIM
var _way: int = 0 ## Of the light: brighter or back.


func _init(page: Gen4TitleDiamond, stand: Vector3, target: Vector3, ways: Array[Vector3]) -> void:
	super(page, stand, target)
	_ways = ways
	_from = FROM[page.data.id][0]
	_at = FROM[page.data.id][1]
	_still_again = MOVES_COUNT + page.view.bodies[0].player.tracks[0].animation.frames
	_last = _still_again + STAYS
	page.top.layer(NAME_LAYER).palette = _name_colours
	_put_name(Gen4MovieDiamondJourney.NAME)
	_acts = [[0, _wipe.bind(false, 15, 3, true, [page.top, page.bottom] as Array[Gen4Surface])]]
	_acts.append_array(_flares(FLARE_COUNT))
	_acts.append_array([[NAME_COUNT, _colour_name]])


func _layers() -> Array[Gen4Layer]:
	return [_page.top.layer(2), _page.top.layer(3), _page.bottom.layer(1)]


func _put_name(members: Array) -> void:
	var layer: Gen4Layer = _page.top.layer(NAME_LAYER)
	_name_colours.load(_page.files, MOVIE, members[2])
	_name_colours.flush()
	layer.load_tiles(_page.files, MOVIE, members[0])
	layer.load_map(_page.files, MOVIE, members[1])


func _colour_name() -> void:
	_put_name(NAMES[_page.data.id])
	_wipe(false, 16, 3, true, [_page.top, _page.bottom])


func _light(bright: int) -> void:
	_page.top.layer(NAME_LAYER).light = bright
	_way = _flash.y


func _approach() -> void: ## All that is drawn is seen a step later.
	var view: Gen4TitleView = _page.view
	if _count >= BACK_COUNT:
		_draw_back()
	view.look(_from, _at)
	view.light(_ways, [Gen4TitleView.WHITE, Vector3.ONE * _shines])
	view.still = _count < MOVES_COUNT or _count >= _still_again
	view.step()
	if _count >= FLARE_COUNT + FLASH * 4 + 2:
		_way = 1
	_shines = clampf(_shines + _way * SHINES, DIM, Gen4TitleView.WHITE.x)


func _draw_back() -> void:
	if _from == _stand and _at == _target:
		if _last > _count + STAYS:
			_last = _count + STAYS
			settle()
		return
	_from = _nearer(_from, _stand)
	_at = _nearer(_at, _target)


static func _nearer(from: Vector3, to: Vector3) -> Vector3:
	return Vector3(move_toward(from.x, to.x, PACE), move_toward(from.y, to.y, PACE), move_toward(from.z, to.z, PACE))


func settle() -> void:
	super()
	_page.top.drop(NAME_LAYER)


func drop() -> void:
	_page.view.still = false
	_page.view.light(_ways)
