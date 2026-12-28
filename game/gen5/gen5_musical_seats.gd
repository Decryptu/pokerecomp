class_name Gen5MusicalSeats
extends RefCounted

## The audience of a Musical on the lower screen (`sta_act_audience.c`): each came for a kind of prop, and looks at whom or what the stage is about.

enum Look { LEFT, LEFT_A_LITTLE, RIGHT_A_LITTLE, RIGHT }
enum Lower { HEADS = 0, HALL = 1, SHADES = 2 } ## Backgrounds.
const COLOURS: int = 5
const TILES: Dictionary[Lower, int] = {Lower.HEADS: 11, Lower.HALL: 13, Lower.SHADES: 12}
const MAPS: Dictionary[Lower, int] = {Lower.HALL: 17, Lower.SHADES: 16}
const PRIORITIES: Dictionary[Lower, int] = {Lower.HEADS: 1, Lower.HALL: 3, Lower.SHADES: 2}
const TOPS: Dictionary[Lower, int] = {Lower.HEADS: 2, Lower.SHADES: 5}
const SIZE := Vector2i(64, 32) ## Tiles.
const SEATS := Vector2i(12, 5)
const SIDE: int = 4
const FIRST_TILES: Array[int] = [0x10, 0x90, 0x08, 0x88] ## By kind,
const LITTLE: int = 4 ## and for those who only turn a little.
const SHUFFLES: int = 3
const CALM: int = 60
const RESTLESS := Vector2i(10, 3) ## While the curtain is down: one frame in so many, so many of them.
const SIDEWAYS: float = 64.0 ## Dots.
const FROM: int = 64 ## Where the lower screen begins, which moves half as far.
const SHIMMER: int = 0x160 ## Of a turn, a frame.

var _bottom: Gen4Surface
var _stage: Gen5MusicalStage
var _kinds: Array[int] = []
var _waits: Array[int] = []
var _about: Array[int] = [] ## Whom each looks at.
var _stale: bool = false
var _phase: int = 0
var _colours: PackedByteArray


func _init(page: Gen5StoryPage, stage: Gen5MusicalStage, points: Array) -> void: ## [param points] are the program's.
	_bottom = page.bottom
	_stage = stage
	_colours = Nds2d.palette(page.files.unpacked(Gen5MusicalCast.ARCHIVE, COLOURS))
	_bottom.colours.put(_colours)
	for number: Lower in TILES:
		var layer: Gen4Layer = _bottom.layer(number)
		layer.resize(SIZE.x, SIZE.y)
		_bottom.set_priority(number, PRIORITIES[number])
		layer.load_tiles(page.files, Gen5MusicalCast.ARCHIVE, TILES[number])
		if MAPS.has(number):
			layer.load_map(page.files, Gen5MusicalCast.ARCHIVE, MAPS[number])
	_kinds = share(points, SEATS.x * SEATS.y)
	for seat: int in _kinds.size():
		_waits.append(randi_range(1, CALM))
		_about.append(Gen5MusicalStage.NOBODY)
		_draw(seat, _forward(seat % SEATS.x))


static func share(points: Array, seats: int) -> Array[int]: ## Whom each came for, by the program's points of each kind.
	var out: Array[int] = []
	var total: int = maxi(points.reduce(func(sum: int, more: int) -> int: return sum + more, 0), 1)
	for kind: int in points.size():
		for seat: int in int(points[kind]) * seats / total:
			out.append(kind)
	while out.size() < seats:
		out.append(randi_range(0, points.size() - 1))
	out.shuffle()
	return out


func _column(seat: int) -> int:
	return seat % SEATS.x + 2


static func _forward(column: int) -> Look: ## At nothing in particular.
	return [Look.RIGHT, Look.RIGHT_A_LITTLE, Look.LEFT_A_LITTLE, Look.LEFT][mini(column / 2, 3)]


func tick() -> void:
	_stale = _stale or _stage.looks_again
	if _stage.curtain == 0:
		if randi_range(0, RESTLESS.x - 1) == 0:
			for _one: int in RESTLESS.y:
				_draw(randi_range(0, _kinds.size() - 1), randi_range(0, Look.RIGHT) as Look)
	else:
		if _stale:
			_turn_all()
		for seat: int in _waits.size():
			_waits[seat] -= 1
			if _waits[seat] <= 0:
				_draw(seat, _look_of(seat))
				_waits[seat] = randi_range(1, CALM)
	_phase = _phase + SHIMMER & 0xFFFF


func _turn_all() -> void:
	_stale = false
	for seat: int in _waits.size():
		_waits[seat] = randi_range(1, CALM)
		_about[seat] = Gen5MusicalStage.NOBODY if _stage.cheered.is_empty() else _stage.cheered.pick_random()


func _look_of(seat: int) -> Look:
	var there: Vector3
	if _about[seat] != Gen5MusicalStage.NOBODY:
		there = _stage.performers[_about[seat]].at
	elif _stage.lights.has(_stage.gazed_at):
		there = _stage.lights[_stage.gazed_at]
	else:
		return _forward(_column(seat))
	var away: int = int(there.x) - (_column(seat) * 32 - 64) * 4 / 3
	if absi(away) > SIDEWAYS:
		return Look.LEFT if away < 0 else Look.RIGHT
	return Look.LEFT_A_LITTLE if away < 0 else Look.RIGHT_A_LITTLE


func _draw(seat: int, look: Look) -> void:
	var flipped: bool = look in [Look.RIGHT, Look.RIGHT_A_LITTLE]
	var first: int = FIRST_TILES[_kinds[seat]] + (LITTLE if look in [Look.LEFT_A_LITTLE, Look.RIGHT_A_LITTLE] else 0)
	for spot: int in SIDE * SIDE:
		var from := Vector2i(spot % SIDE, spot / SIDE)
		var to := Vector2i(_column(seat) * SIDE + (SIDE - 1 - from.x if flipped else from.x), seat / SEATS.x * SIDE + from.y)
		for number: Lower in TOPS:
			_bottom.layer(number).put_entry(to.x, to.y + TOPS[number], first + from.x + from.y * 32 | (Nds2d.FLIP_X if flipped else 0))


func show() -> void:
	var share_of_second: float = (sin(_phase * Gen5Puppet.TURN) + 1.0) / 2.0
	for index: int in range(1, Gen4Palette.ROW):
		_bottom.colours.set_colour(index, _shimmering(index * 4, (index + Gen4Palette.ROW) * 4, share_of_second))
	for number: Lower in TILES:
		_bottom.layer(number).scroll = Vector2i(_stage.scroll / 2 + FROM, 0)


func _shimmering(from: int, to: int, share_of_second: float) -> Color:
	var out := Color.BLACK
	for part: int in 3:
		var level: int = _colours[from + part] >> 3
		out[part] = (level + floori(((_colours[to + part] >> 3) - level) * share_of_second)) / 31.0
	return out
