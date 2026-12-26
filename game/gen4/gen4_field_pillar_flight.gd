class_name Gen4FieldPillarFlight
extends RefCounted

## The lake's three fly around Platinum's Spear Pillar as lights, one after another, and into the hole Giratina left
## (`ov6_0223FAF8`). Each ends in white.

const ARCHIVE: StringName = &"demo_tengan_gra"
const LIGHTS: Array[Vector2i] = [Vector2i(12, 11), Vector2i(8, 7), Vector2i(10, 9)] ## Uxie's, Azelf's and Mesprit's: a model and what moves it.
const WHITE: int = 16
const REST: int = 30
const HEIGHT: float = 99.0
const FROM: Array[Vector2] = [Vector2(504, 320), Vector2(504, 320), Vector2(435, 320)] ## East and south, as all that follows.
const HOLE := Vector2(504, 439)
const HOLE_STEPS: int = 6
const MESPRIT: int = 1 ## Numbers on the map.
const CYNTHIA: int = 0
const SHOWN: int = 61 ## Steps Mesprit is seen as it is.
const NEVER: int = 99
const LOOKS: Array[Vector3i] = [ ## Steps after the one before, the way Cynthia looks and the player's.
	Vector3i(0, Gen4Object.Way.WEST, Gen4Object.Way.WEST), Vector3i(50, Gen4Object.Way.SOUTH, Gen4Object.Way.SOUTH),
	Vector3i(20, Gen4Object.Way.WEST, Gen4Object.Way.EAST), Vector3i(10, Gen4Object.Way.NORTH, Gen4Object.Way.NORTH),
]

var _shows: Gen4FieldShows
var _page: Gen4FieldPage
var _light: Gen4FieldPillarModel
var _at: Vector2
var _white: int = 0


func _init(of: Gen4FieldPillarShows) -> void:
	_shows = of.shows
	_page = of.page


func run() -> void:
	for which: int in LIGHTS.size():
		_light = Gen4FieldPillarModel.new(_page.view, ARCHIVE, LIGHTS[which].x, [LIGHTS[which].y])
		_light.place.visible = false
		_turn(_light)
		await _clear_up()
		_put(FROM[which])
		_light.place.visible = true
		await _shows.ticked
		await ([_uxie, _azelf, _mesprit][which] as Callable).call()
		await _fly(HOLE, HOLE_STEPS, 0, 1)
		_page.sound(&"SEQ_SE_DP_CLIMAX10")
		await _whiter()
		_light.leave()
		_light = null
		await _shows.ticked
	await _clear_up()


func _turn(light: Gen4FieldPillarModel) -> void:
	while _light == light:
		light.turn(1.0)
		await _shows.ticked


func _clear_up() -> void:
	await _shows.wait(REST)
	await _darker()


func _shine(white: int) -> void:
	_white = white
	_page.top.brightness = white


func _whiter() -> void:
	while _white < WHITE:
		_shine(_white + 2)
		await _shows.ticked


func _darker() -> void:
	while _white > 0:
		_shine(_white - 1)
		await _shows.ticked


func _put(at: Vector2) -> void:
	_at = at
	_light.place.position = Vector3(at.x, HEIGHT, at.y)


## A step to make ready, then a straight way whose part [param first] of [param steps] comes next. [param swing] times the
## cosine of a growing angle is added at each step: [param turn] degrees more every time, [param ahead] times before the
## first. It gets white from part [param whitens] on.
func _fly(to: Vector2, steps: int, first: int = 0, whitens: int = NEVER, swing: Vector2 = Vector2.ZERO, turn: int = 0, ahead: int = 0) -> void:
	var from: Vector2 = _at
	var aside := Vector2.ZERO
	await _shows.ticked
	for part: int in range(first, steps + 1):
		aside += swing * cos(deg_to_rad(turn * (part + ahead)))
		_put(from.lerp(to, part / float(steps)) + aside)
		if part >= whitens:
			_shine(_white + 2)
		await _shows.ticked


func _sway(steps: int, swing: Vector2, turn: int) -> void: ## On the spot, at once.
	for step: int in steps:
		_put(_at + swing * cos(deg_to_rad(turn * step)))
		await _shows.ticked


func _uxie() -> void: ## `ov6_0223EBDC`
	await _fly(Vector2(573, 360), 20, 1)
	_page.sounds.append({"kind": "cry", "species": 480})
	await _fly(Vector2(444, 360), 20, 0, NEVER, Vector2(0, 3), 9)
	await _fly(Vector2(507, 360), 20, 0, NEVER, Vector2(0, -3), 4)
	await _shows.ticked


func _azelf() -> void: ## `ov6_0223F744`
	await _fly(Vector2(606, 370), 8, 1)
	await _fly(Vector2(438, 442), 8, 1)
	_page.sounds.append({"kind": "cry", "species": 482})
	await _fly(Vector2(504, 337), 8, 1)
	await _shows.wait(9)


func _mesprit() -> void: ## `ov6_0223EE5C`
	await _fly(Vector2(555, 347), 32)
	await _fly(Vector2(507, 347), 32, 0, NEVER, Vector2(0, 3), 5)
	await _sway(64, Vector2(0, -2), 11)
	await _fly(Vector2(465, 498), 32, 0, NEVER, Vector2(-4, 0), 5, 2)
	_look_around()
	await _sway(32, Vector2(0, 1), 11)
	await _fly(Vector2(503, 505), 32, 0, NEVER, Vector2(0, 2), 5)
	await _fly(Vector2(503, 484), 8, 0, 3)
	await _appear()
	_fade_back()
	await _fly(Vector2(_at.x, 349), 32, 0, NEVER, Vector2(8, 0), 5, 2)
	await _fly(Vector2(504, 330), 20)
	await _shows.ticked


func _look_around() -> void:
	for row: Vector3i in LOOKS:
		await _shows.wait(row.x)
		_page.field.crowd.find(CYNTHIA).face(row.y)
		_shows.body().face(row.z)


func _appear() -> void:
	var who: Gen4Object = _page.field.crowd.find(MESPRIT)
	await _whiter()
	who.hidden = false
	_light.place.visible = false
	await _shows.ticked
	await _darker()
	_page.sounds.append({"kind": "cry", "species": 481})
	await _shows.wait(SHOWN)
	await _whiter()
	who.hidden = true
	_light.place.visible = true
	await _shows.ticked


func _fade_back() -> void:
	await _shows.ticked
	await _darker()
