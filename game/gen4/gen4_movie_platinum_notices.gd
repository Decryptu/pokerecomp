class_name Gen4MoviePlatinumNotices
extends Gen4MovieScene

## The first scene of Sinnoh's movies (`ov77_021D30D0`): the notices, then the makers' mark, with sparkles falling over it.

const ARCHIVE: StringName = &"op_demo"
const MEMBERS: Dictionary = { ## Of the mark: colours, tiles, its maps above and below and that of the ground. Then the archive of each notice, its tiles, map and colours.
	&"platinum": {"mark": [15, 16, 17, 18, 19], "above": [Gen4TitlePage.ARCHIVE, 15, 13, 14], "below": [ARCHIVE, 114, 113, 115]},
	&"diamond": {"mark": [18, 19, 20, 21, 22], "above": [ARCHIVE, 1, 2, 0], "below": [ARCHIVE, 72, 73, 71]},
}
const NOTICE: int = 1
const MARK: int = 2
const GROUND: int = 3
const WHOLE: int = 16
const SLOW: int = 6 ## Steps for each sixteenth.
const FAST: int = 4
const SPARKLES := Vector4i(4, 3, 5, 6)
const MOST: int = 10
const LIFE: int = 80
const SINK: int = 3
const SHOWERS: Dictionary[int, int] = {180: 64, 285: 32} ## From which step on, and the highest line of each.
const BUNCHES: int = 3 ## A shower,
const BUNCH: int = 3 ## and sparkles in each,
const APART: int = 4 ## steps apart.

var _sparkles: Gen4MovieSparkles
var _screens: Array[Gen4Surface] = [] ## Where a background is blending in or out,
var _layer: int ## and which.
var _part: int = 0 ## Its sixteenths.
var _goal: int = 0
var _every: int = 0
var _waited: int = 0


func _init(of: Gen4MoviePage) -> void:
	super(of)
	_acts = [[2, _open], [3, _show_notice], [115, _hide_notice], [265, _show_mark], [0, _show_name], [490, _leave], [0, _clear]]


func _open() -> void:
	var members: Dictionary = MEMBERS[Gen4Layout.family(page.data.id)]
	var mark: Array = members["mark"]
	for surface: Gen4Surface in [top, bottom]:
		var notice: Array = members["above" if surface == top else "below"]
		surface.brightness = 0
		surface.colours.load(page.files, ARCHIVE, mark[0])
		surface.colours.load(page.files, notice[0], notice[3], 0, 1)
		_lay(surface, NOTICE, notice[0], notice[1], notice[2], 0)
		_lay(surface, MARK, ARCHIVE, mark[1], mark[2] if surface == top else mark[3], 1).visible = false
		_lay(surface, GROUND, ARCHIVE, mark[1], mark[4], 2)
	_sparkles = Gen4MovieSparkles.new(page.random, LIFE, SINK)
	for number: int in MOST:
		_sparkles.add([_sprite(top, ARCHIVE, SPARKLES, 0, Vector2i.ZERO, 0), _sprite(bottom, ARCHIVE, SPARKLES, 0, Vector2i.ZERO, 0)], [0, Gen4Surface.SIZE.y])
	_blend([top, bottom], NOTICE, 0, 0, 1)


func _blend(screens: Array[Gen4Surface], number: int, from: int, to: int, every: int) -> void:
	_screens = screens
	_layer = number
	_part = from
	_goal = to
	_every = every
	_waited = 0
	_show_blend()


func _show_blend() -> void:
	for surface: Gen4Surface in _screens:
		surface.layer(_layer).add_up(_part, WHOLE)


func _is_free() -> bool:
	return super() and _part == _goal


func _show_notice() -> void:
	page.title_music(&"SEQ_TITLE00")
	_blend([top, bottom], NOTICE, 0, WHOLE, SLOW)


func _hide_notice() -> void:
	_blend([top, bottom], NOTICE, WHOLE, 0, FAST)


func _show_mark() -> void:
	for surface: Gen4Surface in [top, bottom]:
		surface.layer(NOTICE).visible = false
		surface.layer(MARK).visible = true
		surface.layer(MARK).add_up(0, WHOLE)
	_blend([top], MARK, 0, WHOLE, FAST)


func _show_name() -> void:
	_blend([bottom], MARK, 0, WHOLE, FAST)


func _leave() -> void:
	page.wipe(true, 0, 18, 1, false, page.wipe.bind(true, 0, 18, 1, false, Callable(), [top] as Array[Gen4Surface]), [bottom])


func _clear() -> void:
	for surface: Gen4Surface in [top, bottom]:
		surface.clear()


func _move() -> void: ## A shower is drawn a step after it is counted.
	if _sparkles == null:
		return
	_sparkles.step()
	for start: int in SHOWERS:
		var since: int = _late() - start
		if since > 0 and since % APART == 0 and since <= BUNCHES * APART:
			_sparkles.scatter(BUNCH, Rect2i(64, SHOWERS[start], 128, 64))


func _move_after() -> void:
	if _part == _goal:
		return
	_waited += 1
	if _waited == _every:
		_waited = 0
		_part += signi(_goal - _part)
		_show_blend()
		if _part == _goal and _layer == NOTICE and _goal == 0:
			page.listening = true
