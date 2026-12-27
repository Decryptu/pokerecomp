class_name Gen4MovieDiamondJourney
extends Gen4MovieScene

## The second scene of Diamond's and Pearl's movie (`ov63_021D99EC` up to its fifth state): the series' name lights up,
## then stays on the other screen while this one flies over three places of Sinnoh.

const ARCHIVE: StringName = &"op_demo"
const NAME: Array[int] = [17, 15, 16] ## Tiles, map and colours.
const NAME_LAYER: int = 1
const TWINKLE := Vector4i(42, 37, 47, 52)
const TEXTURES: int = 70
const MODELS: Array[Array] = [[64, 65], [64, 66], [66, 67, 68, 69]] ## What there is to see of them in each place.
const PLACES: Array[Vector3i] = [Vector3i(0, 80, 96), Vector3i(-128, 80, -448), Vector3i(512, 80, -1792)] ## What the camera looks at there at first,
const TURNS: Array[int] = [0, -0x980, 0]
const WIDE: int = 0x981 ## and half its view, which narrows
const NARROW: int = 0x5C1
const CHANGES: int = 32 ## and widens so much a step.
const NAME_COUNT: int = 640
const NAME_DIMS: int = 2 ## A step, from white.
const FLIGHT_COUNT: int = 965
const TOWN_COUNT: int = 1195
const ROCKS_COUNT: int = 1405
const WIDEN_COUNT: int = 1560
const CLOUDS: int = 27 ## Behind the maps and the heroes: tiles, their two maps and the colours.
const CLOUD_MAPS: Array[int] = [25, 24]
const COLOURS: int = 29
const BIRD := Vector4i(41, 36, 46, 51)
const BIRDS_AT: Array[Vector2i] = [Vector2i(264, 128), Vector2i(288, 112), Vector2i(288, 144), Vector2i(200, 224), Vector2i(224, 208), Vector2i(224, 240)]
const BIRDS_BY: Array[int] = [0x6000, 0x5800, 0x5000, 0x4000, 0x5000, 0x5800] ## To the left, in 4096ths of a pixel a step.
const BIRDS_RISE: int = 4
const FLOCKS: Array[int] = [1480, 1510] ## From which step on each three fly.

var _land: Gen4MovieLand
var _grounds: Array[ArrayMesh] = []
var _birds: Array[Gen4Sprite] = []


func _init(of: Gen4MoviePage) -> void:
	super(of)
	var here: Array[Gen4Surface] = [top]
	_acts = [[533, _open], [534, _survey.bind(0)], [535, _survey.bind(1)], [536, _survey.bind(2)], [NAME_COUNT, _light_up], [642, _add_birds], [745, _show_twinkles], [FLIGHT_COUNT, _take_off], [1585, _fade.bind(true, 18, true, here)], [1609, _land_gone]]


func _open() -> void:
	page.swapped = true
	bottom.colours.load(page.files, ARCHIVE, NAME[2])
	_lay(bottom, NAME_LAYER, ARCHIVE, NAME[0], NAME[1], 0).visible = false
	top.colours.load(page.files, ARCHIVE, COLOURS)
	for index: int in CLOUD_MAPS.size():
		_lay(top, index + 1, ARCHIVE, CLOUDS, CLOUD_MAPS[index], index + 1).visible = false
	page.twinkles = Gen4MovieTwinkles.new(page.random)
	for number: int in Gen4MovieTwinkles.SPRITES:
		page.twinkles.add([_sprite(bottom, ARCHIVE, TWINKLE, 0, Vector2i.ZERO, 0)], [0])
	_land = Gen4MovieLand.on_background(top, 0)
	_land.lay(page.files, ARCHIVE, TEXTURES, [])
	_land.visible = false
	for surface: Gen4Surface in [top, bottom]:
		surface.brightness = 0


func _survey(place: int) -> void: ## A step each: together they hold a frame up.
	_look_at(place)
	_grounds.append(_land.ground(page.files, ARCHIVE, MODELS[place]))


func _light_up() -> void:
	bottom.layer(NAME_LAYER).visible = true
	bottom.layer(NAME_LAYER).light = Gen4Page.WHITE


func _add_birds() -> void: ## Out of sight, but their wings beat from here on.
	for index: int in BIRDS_AT.size():
		_birds.append(_sprite(top, ARCHIVE, BIRD, 0, BIRDS_AT[index], 0))
		_birds[index].z_index = Gen4Surface.depth(0, index)


func _show_twinkles() -> void:
	page.twinkles.shown = true


func _take_off() -> void:
	_go(0)
	_land.half_view = WIDE
	_land.visible = true
	for number: int in [1, 2]:
		top.layer(number).visible = true
	_fade(false, 18, true, [top])


func _look_at(place: int) -> void:
	_land.target = PLACES[place] * Gen4MovieLand.ONE
	_land.half_view = NARROW
	_land.turned = 0
	_land.turn_head(TURNS[place])


func _go(place: int) -> void:
	_look_at(place)
	_land.stand_on(_grounds[place])


func _land_gone() -> void: ## Nothing is seen of it under the white.
	_land.queue_free()
	for bird: Gen4Sprite in _birds:
		bird.queue_free()


func _move() -> void:
	if _done == 0:
		return
	if page.count > NAME_COUNT:
		bottom.layer(NAME_LAYER).light = maxi(Gen4Page.WHITE - (page.count - NAME_COUNT) * NAME_DIMS, 0)
	page.twinkles.step()
	if _late() > FLIGHT_COUNT:
		page.twinkles.every = Gen4MovieTwinkles.SELDOM
		_fly(_late())
	for index: int in _birds.size():
		if _late() >= FLOCKS[index / 3]:
			_birds[index].position = BIRDS_AT[index] - Vector2i(BIRDS_BY[index] * (_late() - FLOCKS[index / 3] + 1) >> FX, BIRDS_RISE * (_late() - FLOCKS[index / 3] + 1))


func _fly(at: int) -> void:
	if at < TOWN_COUNT:
		_land.half_view = maxi(_land.half_view - CHANGES, NARROW)
		_land.target.z -= 2 * Gen4MovieLand.ONE
	elif at == TOWN_COUNT:
		_go(1)
	elif at < ROCKS_COUNT:
		_land.target.x += Gen4MovieLand.ONE
	elif at == ROCKS_COUNT:
		_go(2)
	else:
		_land.half_view += CHANGES if at >= WIDEN_COUNT else 0
		_land.target.z += 4 * Gen4MovieLand.ONE
	_land.watch()
