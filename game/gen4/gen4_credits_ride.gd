class_name Gen4CreditsRide
extends RefCounted

## The player's bicycle ride in Platinum's credits, in the morning, by day or by night: a sky over both screens, trees
## going by on the bottom one, and something in the air on the top one. Files are members of `ending`.

enum { MORNING, DAY, NIGHT }
const ARCHIVE: StringName = Gen4CreditsPage.ARCHIVE
const MAPS := Vector2i(6, 3) ## The morning's, of the top screen and of the bottom one; the other times' follow.
const TILES := Vector2i(12, 9)
const COLOURS := Vector2i(21, 18)
const LAYERS := Vector2i(3, 2)
const FARTHEST: int = 3
const FADE: int = 24
const ENDS: Array[int] = [1830, 6000, 7980]
const DRIFT: Array[Vector2i] = [Vector2i(-64, 0), Vector2i(0, 96), Vector2i.ZERO] ## Of the sky, in 4096ths of a dot a step.
const TINTS: Array[Vector3i] = [Vector3i(28, 12, 6), Vector3i.ZERO, Vector3i(11, 11, 16)]
const TINTED: Array[int] = [4, 0, 4] ## Sixteenths.
const LIGHTS: Array[Array] = [[Vector3i(1897, -3600, -466), Vector3i(28, 12, 6)], [Vector3i(-2043, -3548, 110), Vector3i(22, 22, 20)], [Vector3i(1897, -3600, -466), Vector3i(11, 11, 16)]]
## What `NNS_G3dGlbMaterialColor*` gives the trees: diffuse, ambient, specular and emission.
const PAINTS: Array[Array] = [
	[Vector3i(15, 15, 15), Vector3i(11, 12, 12), Vector3i(17, 17, 17), Vector3i(8, 8, 7)],
	[Vector3i(15, 15, 15), Vector3i(9, 11, 11), Vector3i(16, 16, 16), Vector3i(14, 14, 14)],
	[Vector3i(14, 14, 16), Vector3i(10, 10, 10), Vector3i(14, 14, 16), Vector3i(8, 8, 11)],
]
const NEAR_ACROSS: int = 415744
const FAR_ACROSS: int = 634880
const MORNING_NEAR: int = 80
const MORNING_FAR: int = 81
const DAY_POST: int = 78
const NIGHT_POST: int = 79
const NIGHT_TREE: int = 82
const NIGHT_SNOWY: int = 83
const NIGHT_FAR: int = 84
const NIGHT_ROW: int = 16
const POST_EVERY: int = 8
const SNOWY: Array[int] = [0, 0, 0, 0, 0, 1, 0, 0, 1, 0, 0, 1, 1, 0, 0, 1, 0, 1, 0, 1, 1, 1, 1, 0, 1, 1, 1, 1] ## `sECNightTreeTypes`; all are after these.
const THINGS := Vector4i(0, 1, 2, 15) ## Characters, cells, sequences and colours of what flies.
const THING_PRIORITY: int = 2
const THING_ORDER: int = 10
enum { DRIFLOON, WINGULL, MAGNEZONE, METEOR }
const THING_ROWS: Array[int] = [1, 0, 2, 3]
const MAGNEZONE_FROM: int = 7440
const SUN: int = 16 ## Four rows of colours, shown there and back.
const SUN_ROW: int = 2
const SUN_ROWS: int = 4
const DAWN: int = 17 ## Eight, shown once.
const DAWN_ROW: int = 1
const DAWN_ROWS: int = 8
const DAWN_FROM: int = 7620
const SUN_TICKS: int = 8 ## Steps from one row to the next.
const DAWN_TICKS: int = 5 ## The first of them rests.

var time: int
var _page: Gen4CreditsPage: ## Which owns the scene, so that the scene must not keep it.
	get:
		return _owner.get_ref()
var _owner: WeakRef
var _rider: Gen4CreditsRider
var _trees := Gen4CreditsTrees.new()
var _flyers: Array[Gen4CreditsFlyer] = []
var _meteor: Gen4CreditsMeteor
var _shown: Array[Gen4Sprite] = []
var _drift := Vector2i.ZERO
var _colours: PackedByteArray ## The rows a sky goes through.
var _colour_steps: int = 0
var _planted: int = NIGHT_ROW
var _state: int = 0


func _init(page: Gen4CreditsPage, when: int) -> void:
	_owner = weakref(page)
	time = when
	for screen: int in 2:
		var surface: Gen4Surface = [page.top, page.bottom][screen]
		var sky: Gen4Layer = surface.layer(LAYERS[screen])
		surface.set_priority(LAYERS[screen], FARTHEST)
		surface.colours.load(page.files, ARCHIVE, COLOURS[screen] + time)
		sky.load_tiles(page.files, ARCHIVE, TILES[screen] + time)
		var map: Dictionary = Nds2d.screen(page.files.unpacked(ARCHIVE, MAPS[screen] + time))
		sky.resize(map["width"], map["height"])
		sky.put_map(map["entries"], map["width"])
	if time != MORNING:
		_colours = Nds2d.palette(page.files.unpacked(ARCHIVE, SUN if time == DAY else DAWN))
		if time == NIGHT:
			_mix_dawn(0, 0, 0)
	_plant()
	_rider = Gen4CreditsRider.new(page.files, page.bottom, page.state, _colour(TINTS[time]), TINTED[time])
	_release()


static func _colour(five: Vector3i) -> Color:
	return Color(five.x / 31.0, five.y / 31.0, five.z / 31.0)


static func _bits(five: Vector3i) -> int:
	return five.x | five.y << 5 | five.z << 10


func _plant() -> void:
	var files: Gen4Files = _page.files
	var paint := PackedInt32Array()
	for each: Vector3i in PAINTS[time]:
		paint.append(_bits(each))
	_trees.light([Vector3(LIGHTS[time][0]) / NdsFixed.ONE, Vector3.ZERO], [Vector3(LIGHTS[time][1]), Vector3.ZERO])
	match time:
		MORNING:
			_trees.learn(files, ARCHIVE, MORNING_NEAR, paint)
			_trees.learn(files, ARCHIVE, MORNING_FAR, paint)
			_trees.plant(14, 940, NEAR_ACROSS, func(_index: int) -> int: return MORNING_NEAR)
			_trees.plant(14, 1560, FAR_ACROSS, func(_index: int) -> int: return MORNING_FAR)
		DAY:
			_trees.learn(files, ARCHIVE, DAY_POST, paint)
			_trees.plant(14, 440, NEAR_ACROSS, func(_index: int) -> int: return DAY_POST)
		NIGHT:
			_trees.learn(files, ARCHIVE, NIGHT_POST)
			for member: int in [NIGHT_TREE, NIGHT_SNOWY, NIGHT_FAR]:
				_trees.learn(files, ARCHIVE, member, paint)
			_trees.plant(NIGHT_ROW, 940, NEAR_ACROSS, night_model)
			_trees.plant(14, 1560, FAR_ACROSS, func(_index: int) -> int: return NIGHT_FAR)
	_trees.over(_page.bottom, 1)


static func night_model(number: int) -> int: ## Of the [param number]th thing in the nearer row.
	if number % POST_EVERY == 0:
		return NIGHT_POST
	return NIGHT_SNOWY if number >= SNOWY.size() or SNOWY[number] != 0 else NIGHT_TREE


func _release() -> void:
	var cells: Gen4Cells = Gen4Cells.open(_page.files, ARCHIVE, THINGS.x, THINGS.y, THINGS.z).one_row()
	for surface: Gen4Surface in [_page.top, _page.bottom]:
		surface.sprite_colours.load(_page.files, ARCHIVE, THINGS.w)
	match time:
		MORNING:
			for row: Dictionary in Gen4CreditsFlyer.DRIFLOONS:
				_flyers.append(Gen4CreditsFlyer.new(row, _thing(_page.top, cells, DRIFLOON)))
		DAY:
			for row: Dictionary in Gen4CreditsWingull.BOTH:
				_flyers.append(Gen4CreditsWingull.new(row, _thing(_page.top, cells, WINGULL)))
		NIGHT:
			for row: Dictionary in Gen4CreditsFlyer.MAGNEZONES:
				_flyers.append(Gen4CreditsFlyer.new(row, _thing(_page.top, cells, MAGNEZONE)))
			_meteor = Gen4CreditsMeteor.new([_thing(_page.top, cells, METEOR, FARTHEST), _thing(_page.bottom, cells, METEOR, FARTHEST)])


func _thing(surface: Gen4Surface, cells: Gen4Cells, sequence: int, priority: int = THING_PRIORITY) -> Gen4Sprite:
	var out: Gen4Sprite = surface.sprite(cells, sequence, Vector2i.ZERO, priority, THING_ORDER)
	out.row = THING_ROWS[sequence]
	_shown.append(out)
	return out


func run() -> bool: ## `ECMorningScene_Run` and its like: whether the scene is over.
	match _state:
		0:
			_page.darken(Gen4CreditsPage.BLACK, Gen4CreditsPage.NORMAL, FADE)
			_state += 1
		1:
			if _page.frames >= ENDS[time]:
				_page.darken(Gen4CreditsPage.NORMAL, Gen4CreditsPage.BLACK, FADE)
				_state += 1
		2:
			if _page.darkened():
				return true
	_rider.step()
	_scroll()
	for flyer: Gen4CreditsFlyer in _flyers:
		if time != NIGHT or _page.frames >= MAGNEZONE_FROM:
			flyer.step(_page.frames)
	if _meteor != null:
		_meteor.step(_page.frames)
	if time == DAY:
		_shine()
	elif time == NIGHT:
		_dawn()
	return false


func _scroll() -> void:
	for row: Gen4CreditsTrees.Row in _trees.rows:
		var gone: int = row.step()
		if gone >= 0 and time == NIGHT and row == _trees.rows[0]:
			_trees.stand(row, gone, night_model(_planted))
			_planted += 1
	_trees.step()
	_drift += DRIFT[time]
	for screen: int in 2:
		([_page.top, _page.bottom][screen] as Gen4Surface).layer(LAYERS[screen]).scroll = Vector2i(_drift.x / NdsFixed.ONE, _drift.y / NdsFixed.ONE)


func _shine() -> void: ## `ECDayScene_AnimateBackgroundSun`
	_colour_steps += 1
	var from: int = _colour_steps / SUN_TICKS
	_mix(_page.top.colours, SUN_ROW, _there_and_back(from), _there_and_back(from + 1), _colour_steps % SUN_TICKS * 2)


static func _there_and_back(turn: int) -> int:
	var last: int = SUN_ROWS - 1
	return last - absi(turn % (last * 2) - last)


func _dawn() -> void: ## `ECNightScene_AnimateBackgroundSprite`
	if _page.frames < DAWN_FROM or _colour_steps >= DAWN_TICKS * DAWN_ROWS:
		return
	var from: int = _colour_steps / DAWN_TICKS
	if _colour_steps % DAWN_TICKS != 0:
		_mix_dawn(from, mini(from + 1, DAWN_ROWS - 1), _colour_steps % DAWN_TICKS * 4)
	_colour_steps += 1


func _mix_dawn(from: int, to: int, sixteenths: int) -> void:
	for surface: Gen4Surface in [_page.top, _page.bottom]:
		_mix(surface.colours, DAWN_ROW, from, to, sixteenths)


func _mix(palette: Gen4Palette, row: int, from: int, to: int, sixteenths: int) -> void: ## `BlendPalette` between two rows of the sky's.
	for index: int in Gen4Palette.ROW:
		var out := Vector3i.ZERO
		for part: int in 3:
			var first: int = _colours[(from * Gen4Palette.ROW + index) * 4 + part] >> 3
			var second: int = _colours[(to * Gen4Palette.ROW + index) * 4 + part] >> 3
			out[part] = first + ((second - first) * sixteenths >> 4)
		palette.set_colour(row * Gen4Palette.ROW + index, _colour(out))


func close() -> void:
	_rider.close()
	_trees.queue_free()
	for sprite: Gen4Sprite in _shown:
		sprite.queue_free()
	_page.top.drop(LAYERS.x)
	_page.bottom.drop(LAYERS.y)
