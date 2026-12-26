class_name Gen4MoviePlatinumJourney
extends Gen4MovieScene

## The second scene of Platinum's movie (`ov77_021D4230` up to its fifth state): the series' name lights up, then stays on
## the other screen while this one flies over three places of Sinnoh, and Looker and the professor come by.

const ARCHIVE: StringName = &"op_demo"
const PARTICLES: StringName = &"particledata"
const PARTICLES_MEMBER: int = 4
const EMITTERS: Array[int] = [9, 10, 11]
const MIST: StringName = &"weather_sys"
const FX_ONE: int = 1 << FX
const MODELS_PRIORITY: int = 1
const BEHIND: int = 3 ## The priority of the name's backgrounds.
const PLACES: Array[Array] = [[102, 100, 101], [109, 103, 104, 105, 106, 107, 108], [112, 110, 111]] ## Textures, then models.
const START := Vector3i(0, 80, 96) ## What the camera looks at in each place at first,
const WOODS := Vector3i(-64, 80, -48)
const TOWN := Vector3i(480, 80, -112)
const TOWN_TURN: int = 0x680
const WIDE: int = 0x981 ## and half its view, which narrows
const NARROW: int = 0x5C1
const NARROWS: int = 32
const WIDENS: int = 24 ## and widens a step.
const WOODS_COUNT: int = 1191
const TOWN_COUNT: int = 1401
const WIDEN_COUNT: int = 1560
const GONE_COUNT: int = 1575
const FOG_SLOPE: int = 3 ## `GX_FOGSLOPE_0x1000`
const FOG_OFFSET: int = 4500
const MIST_PARTS := Vector2i(7, 9) ## Sixteenths of the mist, and of what is under it.
const TWINKLE := Vector4i(23, 21, 25, 27)
const TWINKLES: int = 16 ## Sprites.
const TWINKLE_LIFE: int = 8
const TWINKLES_COUNT: int = 535
const OFTEN: int = 4 ## Steps from two twinkles to the next,
const SELDOM: int = 16 ## and over the maps.
const FLIGHT_COUNT: int = 975
const TWINKLE_AREA := Rect2i(10, 58, 224, 56)
const VISITORS: Array[Dictionary] = [ ## Looker, then the professor: from which side, to where, and past where they are gone.
	{&"members": Vector4i(87, 90, 89, 88), &"count": 1410, &"way": 18, &"from": -64, &"to": 176, &"gone": 320},
	{&"members": Vector4i(91, 94, 93, 92), &"count": 1500, &"way": -18, &"from": 320, &"to": 80, &"gone": -64},
]
const VISITOR_LINE: int = 112

var _stage: Gen4Stage
var _particles: NdsParticles
var _land: Gen4MovieLand
var _sparkles: Gen4MovieSparkles
var _visitors: Array[Gen4Sprite] = []
var _beat: int = 0


func _init(of: Gen4MoviePage) -> void:
	super(of)
	_acts = [[533, _open], [640, _show_name], [701, _light_up], [785, _fade.bind(true, 4, true, [top] as Array[Gen4Surface])], [790, _change_name],
		[944, _turn_over], [FLIGHT_COUNT, _take_off], [1185, _darken], [WOODS_COUNT, _enter_woods], [1194, _lighten], [1395, _darken], [TOWN_COUNT, _enter_town],
		[1576, _fade.bind(true, 18, true, [top, bottom] as Array[Gen4Surface])], [1599, _clear]]


func _open() -> void:
	top.colours.load(page.files, ARCHIVE, 96, 12, 2, 12)
	top.colours.load(page.files, ARCHIVE, 13, 14, 2, 14)
	bottom.colours.load(page.files, ARCHIVE, 13, 14, 2, 14)
	_lay(top, 3, ARCHIVE, 95, 12, BEHIND).visible = false
	_lay(top, 2, ARCHIVE, 14, 12, BEHIND).visible = false
	_lay(bottom, 0, ARCHIVE, 14, 12, 0).visible = false
	_sparkles = Gen4MovieSparkles.new(page.random, TWINKLE_LIFE)
	_sparkles.shown = false
	for number: int in TWINKLES:
		_sparkles.add([_sprite(bottom, ARCHIVE, TWINKLE, 0, Vector2i.ZERO, 0)], [0])
	for row: Dictionary in VISITORS:
		_visitors.append(_sprite(top, ARCHIVE, row[&"members"], _visitors.size(), Vector2i(row[&"from"], VISITOR_LINE), 0))
		_visitors[-1].visible = false
	for surface: Gen4Surface in [top, bottom]:
		surface.brightness = 0


func _show_name() -> void:
	top.layer(3).visible = true
	page.fade(Gen4Page.DARK, 0, 8, 1, Callable(), [top])


func _light_up() -> void:
	_stage = Gen4Stage.on(top, MODELS_PRIORITY)
	_particles = NdsParticles.new(NdsParticleFile.open(page.files.unpacked(PARTICLES, PARTICLES_MEMBER)), page.sparks)
	for kind: int in EMITTERS:
		_particles.emit(kind)
	_stage.add_particles(_particles)


func _change_name() -> void:
	top.layer(3).visible = false
	top.layer(2).visible = true
	_fade(false, 4, true, [top])


func _turn_over() -> void:
	page.swapped = true
	page.sparks = _particles.random
	_stage.queue_free()
	_stage = null
	top.drop(2)
	bottom.layer(0).visible = true
	_sparkles.shown = true
	_land = Gen4MovieLand.on_background(top, MODELS_PRIORITY)
	_go(0, START, WIDE)
	_land.visible = false


func _take_off() -> void:
	_land.visible = true
	_fade(false, 18, true, [top])


func _go(place: int, target: Vector3i, half_view: int, turned: int = 0) -> void:
	_land.target = target * FX_ONE
	_land.half_view = half_view
	_land.turned = 0
	_land.turn_head(turned)
	_land.lay(page.files, ARCHIVE, PLACES[place][0], PLACES[place].slice(1))


func _darken() -> void:
	_fade(true, 4, false, [top])


func _lighten() -> void:
	_fade(false, 4, false, [top])


func _enter_woods() -> void:
	_go(1, WOODS, NARROW)
	_land.fog(FOG_SLOPE, FOG_OFFSET, Color.WHITE, PackedByteArray(range(0, 128, 4)))
	top.colours.load(page.files, MIST, 55, 0, 1)
	_lay(top, 1, MIST, 56, 57, 0).add_up(MIST_PARTS.x, MIST_PARTS.y)


func _enter_town() -> void:
	_go(2, TOWN, NARROW, TOWN_TURN)
	top.drop(1)
	_lighten()


func _clear() -> void: ## A console without the maps goes on under the white.
	for surface: Gen4Surface in [top, bottom]:
		surface.clear()


func _move() -> void:
	if _done == 0:
		return
	if _stage != null:
		_stage.step()
	_sparkles.step()
	if _late() >= TWINKLES_COUNT:
		if _beat == 0:
			_sparkles.scatter(2, TWINKLE_AREA)
		_beat = (_beat + 1) % (OFTEN if _late() <= FLIGHT_COUNT else SELDOM)
	if _late() > FLIGHT_COUNT:
		_fly(_late())
	for index: int in _visitors.size():
		_visit(_visitors[index], VISITORS[index])


func _fly(at: int) -> void:
	if at < WOODS_COUNT:
		_land.half_view = maxi(_land.half_view - NARROWS, NARROW)
		_land.target.z -= 2 * FX_ONE
	elif at > WOODS_COUNT and at < TOWN_COUNT:
		_land.target.x += 4 * FX_ONE
		top.layer(1).scroll.x += 4
	elif at > TOWN_COUNT:
		_land.half_view += WIDENS if at >= WIDEN_COUNT else 0
		_land.target.x -= 2 * FX_ONE
	_land.watch()


func _visit(who: Gen4Sprite, row: Dictionary) -> void:
	if _late() < int(row[&"count"]):
		return
	var way: int = row[&"way"]
	var goal: int = row[&"to"] if _late() < GONE_COUNT else row[&"gone"]
	who.position.x = mini(int(who.position.x) + way, goal) if way > 0 else maxi(int(who.position.x) + way, goal)
	who.visible = goal != row[&"gone"] or int(who.position.x) != goal
