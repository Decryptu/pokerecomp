class_name Gen4FieldPillarShows
extends RefCounted

## The Spear Pillar's scenes that go on over the map, by the numbers its scripts call them with (`ov6_02243004`,
## Diamond's `overlay_06.s` from `ov06_022396A0`): one is begun and then asked for until it is over. Platinum's scripts
## only call two, and what they show is its own.

enum Part { CALL, CALLED, RINGS, RINGS_STOP, PILLAR, PILLAR_GO, PILLAR_GONE, SKY }

const ARCHIVE: StringName = &"demo_climax"
const CALLED_ONE: int = 5 ## Dialga's or Palkia's number on the map.
const FX: float = 4096.0
const FLASH: StringName = &"SEQ_SE_DP_CLIMAX06"
const SHAKE_FRAMES: int = 4
const TRAIL: int = 8 ## Sixteenths of the new picture and of the one before.
const TRAIL_STEPS: int = 3 ## Until the screen shows it.

const RING: int = 6
const RINGS: int = 2 ## The cartridge makes three, and the third never has its turn.
const RING_EVERY: int = 65
const RING_LASTS: int = 96
const RING_SIZE: float = 16.0
const RING_AT := Vector3(8.0, 160.0, 16.0) ## From the corner of the square of whoever was called.

const SKY: int = 0
const SKY_MOVES: Array[int] = [1, 2, 3]
const SKY_LIGHT: int = 2 ## Of the area lights, for the two views that are not at the pillar.
## The three views under that sky, numbers as in the cartridge: half the field of view, distance, target, angles, the near
## and far end in whole units, then what is added to the target for the sky and for its rings, and how both are turned.
const VIEWS: Array[Array] = [
	[0x1701, 0xC8A55, Vector3i(0x2280EF, 0xCA424, 0x268C50), Vector2i(0x22A2, 0xF800), Vector2i(2, 2000),
		Vector3i(170920, -225940, -747638), Vector3i(0x11000, -0x6F000, -0xCB000), Vector3i(62623, 32949, 32942)],
	[0xF81, 0x17E532, Vector3i(0xF99D58, 0xC5502, 0x28CF549), Vector2i(0x642, 0xEDA0), Vector2i(88, 2000),
		Vector3i(1141327, 323947, -598296), Vector3i(0x252000, 0x43000, -0x38000), Vector3i(58801, 49507, 32760)],
	[0x4C1, 0x26BEC1, Vector3i(0x1DF5DFD, 0x73A0C, 0x2B9F4A2), Vector2i(0x4C2, 0xA40), Vector2i(176, 1480),
		Vector3i(-811008, 356351, -2162696), Vector3i(-0x14C000, -0xD000, -0x1C4000), Vector3i(59165, 21301, 31122)],
]
const PEARL_VIEW: Array = [ ## The first one's, for Palkia.
	0x10C1, 0xD5052, Vector3i(0x1BFFBD, 0xAA361, 0x25DFDC), Vector2i(0x19A3, 0x90C), Vector2i(14, 2031),
	Vector3i(-307200, -87729, -629017), Vector3i(-0x3E000, -0x4F000, -0xD0000), Vector3i(58983, 30219, 34216),
]

var page: Gen4FieldPage
var shows: Gen4FieldShows
var pillar: Gen4FieldPillarLight
var over: bool = false ## The scene begun last.
var _lens: Gen4TransitionLens
var _rings: bool = false
var _platinum: bool = false


func _init(among: Gen4FieldShows) -> void:
	shows = among
	page = among.page
	_platinum = Gen4Layout.family(page.data.id) == &"platinum"


func on_pillar(row: Dictionary) -> void:
	match row["part"]:
		Part.CALL:
			_begin(Gen4FieldPillarChain.new(self).run if _platinum else Gen4FieldPillarCall.new(self).run)
		Part.RINGS:
			shows.start(_ring.bind(_called_tile(), Basis.IDENTITY))
		Part.RINGS_STOP:
			_rings = false
		Part.PILLAR when _platinum:
			_begin(Gen4FieldPillarFlight.new(self).run)
		Part.PILLAR:
			pillar = Gen4FieldPillarLight.new(self)
			_begin(pillar.run)
		Part.PILLAR_GO:
			pillar.going = true
		Part.CALLED, Part.PILLAR_GONE:
			page.until(func() -> Variant: return 1 if over else null)
		_:
			_look(row["part"] - Part.SKY)


func _begin(act: Callable) -> void:
	var _whose: Object = act.get_object() ## As in [method Gen4FieldShows.start].
	over = false
	await shows.start(act)
	over = true


func trail(on: bool) -> void: ## `MotionBlur_New`. It takes the memory of the backgrounds, so the weather's sky is gone until a map is opened.
	if on:
		page.weather.set_weather(0, true)
		_lens = Gen4TransitionLens.new()
		page.top.add_child(_lens)
		_lens.blend(TRAIL, TRAIL)
	else:
		_lens.queue_free()


func flash(bright: int, up: int, down: int) -> void: ## `ov6_02240000`: the first step of it at once.
	page.sound(FLASH)
	for step: int in up:
		page.top.brightness = bright * (step + 1) / up
		await shows.ticked
	for step: int in down:
		page.top.brightness = bright - bright * (step + 1) / down
		await shows.ticked


func shake(units: int, times: int) -> void: ## `ov6_0223FE1C`
	page.camera.shake(units, 0, SHAKE_FRAMES, times)
	page.sound(&"SEQ_SE_DP_CLIMAX09")


func called() -> Gen4Object:
	return page.field.crowd.find(CALLED_ONE)


func _called_tile() -> Vector3: ## In DS units.
	var tile: Vector3i = called().tile
	return Vector3(tile.x, 0.0, tile.z) * Gen4MapView.TILE + RING_AT


func _ring(at: Vector3, turned: Basis) -> void: ## `ov6_022406D8`: black rings that grow out of sight, until they are stopped or another map is opened.
	var view: Gen4MapView = page.view
	var atlas: NdsModelAtlas = view.atlas
	var rings: Array[Gen4FieldPillarModel] = []
	for index: int in RINGS:
		rings.append(Gen4FieldPillarModel.new(view, ARCHIVE, RING, [], at, turned))
		rings[index].place.visible = false
	var step: int = 0
	_rings = true
	while _rings and view.atlas == atlas:
		for index: int in RINGS:
			var age: int = step - index * RING_EVERY
			if age >= 0:
				var size: float = RING_SIZE * mini(age % (RINGS * RING_EVERY) + 1, RING_LASTS) / RING_LASTS
				rings[index].place.visible = true
				rings[index].size(Vector3(size, 1.0, size))
		step += 1
		await shows.ticked
	for ring: Gen4FieldPillarModel in rings:
		ring.leave()


func _look(which: int) -> void: ## `ov6_0223E830` and the two after it: the sky from somewhere else in Sinnoh.
	var row: Array = PEARL_VIEW if which == 0 and page.data.id == RomRegistry.PEARL else VIEWS[which]
	shows.aim(Vector3(row[2]) / FX, Vector2(row[3]), row[0], row[1] / FX, Vector2(row[4]))
	if which > 0:
		page.view.light = Gen4MapViewLight.open(page.files, SKY_LIGHT)
		page.view.light.apply(page.view.atlases(), page.view.seconds(), true)
	var turned: Vector3 = Vector3(row[7]) * Gen4MapViewCamera.TURN
	var basis: Basis = Basis(Vector3.RIGHT, turned.x) * Basis(Vector3.BACK, turned.z) * Basis(Vector3.UP, turned.y)
	shows.start(_turn_sky.bind(Vector3(row[2] + row[5]) / FX, basis))
	shows.start(_ring.bind(Vector3(row[2] + row[6]) / FX, basis))


func _turn_sky(at: Vector3, turned: Basis) -> void:
	var view: Gen4MapView = page.view
	var atlas: NdsModelAtlas = view.atlas
	var sky := Gen4FieldPillarModel.new(view, ARCHIVE, SKY, SKY_MOVES, at, turned)
	while view.atlas == atlas:
		sky.turn(1.0)
		await shows.ticked
	sky.leave()
