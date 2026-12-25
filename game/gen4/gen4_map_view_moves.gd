class_name Gen4MapViewMoves
extends RefCounted

## What moves do to the field (`ov6_02248050.c`, HeartGold's `ov02_0224D0C8` and after): the leaves
## of a cut tree, the rubble of a rock and of a climb, a waterfall's foam, a whirlpool, and the
## pink of Sweet Scent (`ov5_021F007C.c`).

enum Kind { LEAVES, RUBBLE, SPRAY, FOAM, WHIRLPOOL, HEADBUTT }

const ARCHIVE: StringName = &"hiden_effect"
const MODELS: Array[Vector3i] = [Vector3i(3, 0, 3), Vector3i(8, 4, 4), Vector3i(14, 12, 2), Vector3i(11, 9, 2), Vector3i(16, 15, 1), Vector3i(19, 17, 2)] ## The model, its first animation and how many.
const BURSTS: Array[Kind] = [Kind.LEAVES, Kind.RUBBLE, Kind.RUBBLE, Kind.LEAVES, Kind.HEADBUTT, Kind.HEADBUTT] ## By the number a script gives.
const SAND_AT := Vector3(0.0, 1.0, 3.0)
const PUFF: int = 5 ## Steps from one puff of a climb to the next.
const UP := Vector3(0.0, 32.0, 16.0)
const DOWN := Vector3(0.0, 0.0, 32.0)
const TURNS: Array[float] = [PI, 0.0, -PI / 2.0, PI / 2.0] ## Of a whirlpool, by the way faced.
const PINK := Color(1.0, 10.0 / 31.0, 23.0 / 31.0)
const PINKEST: int = 10
const BLUSH: int = 19
const LINGER: int = 22
const PALE: int = 15

var _view: Gen4MapView
var _people: Gen4MapViewPeople
var _screen: Gen4Surface
var _atlas: NdsModelAtlas
var _known: Dictionary[int, Array] = {} ## The model and its texture set, by [enum Kind].
var _bursts: Array[Gen4MapViewBurst] = []
var _puffs: Array[Gen4MapViewBurst] = [] ## Of the climb, which takes them along when it ends.
var _ride: Gen4MapViewBurst ## The foam or the whirlpool under the player.
var _riding := Kind.SPRAY
var _puff: int = -1
var _last := Vector3.ZERO ## Where the player was a step ago, and at the last puff.
var _puffed := Vector3.ZERO
var _scent: Dictionary = {}
var _veil: ColorRect
var _scented: int = 0


func _init(view: Gen4MapView, people: Gen4MapViewPeople, screen: Gen4Surface) -> void:
	_view = view
	_people = people
	_screen = screen


func take(row: Dictionary) -> bool:
	if row["kind"] == "sweet_scent" and _screen != null:
		_scent = row
		_scented = 0
		return true
	if row["kind"] != "field_effect":
		return false
	match String(row["effect"]):
		"obstacle":
			var who: Gen4Object = row["object"]
			var burst: Gen4MapViewBurst = _made(BURSTS[int(row["what"])], 1)
			burst.position = Vector3(int(row["x"]) + 0.5, who.position.y / Gen4MapView.TILE / Gen4MapViewPerson.UNITS, int(row["z"]) + 0.5) * Gen4MapView.TILE
			_bursts.append(burst)
		"sand":
			var sand: Gen4MapViewBurst = _made(Kind.RUBBLE, 1)
			sand.position = Vector3((row["object"] as Gen4Object).position) / Gen4MapViewPerson.UNITS + SAND_AT
			_bursts.append(sand)
		"whirlpool":
			_begin_ride(Kind.WHIRLPOOL, NdsModelPlayer.FOREVER)
			_ride.rotation.y = TURNS[(row["object"] as Gen4Object).facing]
		_:
			return false
	return true


func busy(row: Dictionary) -> bool: ## Sweet Scent, until it has worked; what is left of the pink then fades by itself.
	return is_same(row, _scent) and _scented <= BLUSH + LINGER


func _made(kind: Kind, loops: int) -> Gen4MapViewBurst:
	if _atlas != _view.atlas:
		_atlas = _view.atlas
		_known.clear()
	if not _known.has(kind):
		var file: PackedByteArray = _view.files.member(ARCHIVE, MODELS[kind].x)
		_known[kind] = [NdsModel.parse(file), _atlas.add_set(NdsTexture.open(file))]
	var files: Array[PackedByteArray] = []
	for index: int in MODELS[kind].z:
		files.append(_view.files.member(ARCHIVE, MODELS[kind].y + index))
	return Gen4MapViewBurst.new(_view, _known[kind][0], _known[kind][1], files, loops)


func _begin_ride(kind: Kind, loops: int) -> void:
	_let_go()
	_ride = _made(kind, loops)
	_riding = kind


func step() -> void:
	for bursts: Array[Gen4MapViewBurst] in [_bursts, _puffs]:
		for burst: Gen4MapViewBurst in bursts.duplicate():
			if not burst.step():
				burst.drop()
				bursts.erase(burst)
	var player: Gen4MapViewPerson = _people.person_of(_people.crowd.player)
	if player != null:
		_climb(player)
		_ride_water(player)
		_last = player.stand()
	if not _scent.is_empty():
		_blush()


func _climb(player: Gen4MapViewPerson) -> void: ## `ov6_022488D8`, `ov6_02248728`
	var here: int = _people.crowd.ground.behaviour(player.who.tile.x, player.who.tile.z)
	if not here in [Gen4FieldTiles.ROCK_CLIMB_NORTH_SOUTH, Gen4FieldTiles.ROCK_CLIMB_EAST_WEST]:
		_puff = -1
		_drop_all(_puffs)
		return
	var at: Vector3 = player.stand()
	if _puff < 0:
		_puffed = at
	_puff += 1
	if _puff % PUFF == 0:
		var burst: Gen4MapViewBurst = _made(Kind.RUBBLE, 1)
		burst.position = at + (DOWN if at.x == _puffed.x and at.y < _puffed.y and at.z > _puffed.z else UP)
		_puffs.append(burst)
		_puffed = at


func _ride_water(player: Gen4MapViewPerson) -> void: ## `ov6_02248520`: a splash, then foam, as long as the waterfall carries them.
	var who: Gen4Object = player.who
	var ahead: Vector3i = who.ahead(who.facing)
	var next: int = _people.crowd.ground.behaviour(ahead.x, ahead.z)
	var swims: bool = player.swims()
	if swims and _ride == null and not who.walking and next == Gen4FieldTiles.WATERFALL and player.stand() != _last and _last != Vector3.ZERO:
		_begin_ride(Kind.SPRAY, 1)
	if _ride == null:
		return
	var goes_on: bool = _ride.step()
	if _riding == Kind.WHIRLPOOL:
		var here: int = _people.crowd.ground.behaviour(who.tile.x, who.tile.z)
		goes_on = who.walking or here == Gen4FieldTiles.WHIRLPOOL or next == Gen4FieldTiles.WHIRLPOOL
	elif player.stand() == _last:
		goes_on = false
	elif not goes_on:
		_begin_ride(Kind.FOAM, NdsModelPlayer.FOREVER)
		goes_on = true
	_ride.position = player.stand()
	if not goes_on or not swims:
		_let_go()


func _let_go() -> void:
	if _ride != null:
		_ride.drop()
		_ride = null


func _blush() -> void:
	if _veil == null:
		_veil = ColorRect.new()
		_veil.size = Gen4Surface.SIZE
		_veil.z_index = -1
		_screen.add_child(_veil)
	var pale: int = maxi(_scented - BLUSH - LINGER, 0)
	var level: int = PINKEST * mini(_scented, BLUSH) / BLUSH if pale == 0 else PINKEST - PINKEST * pale / PALE
	_veil.color = Color(PINK, level / 16.0)
	_scented += 1
	if pale >= PALE:
		_scent = {}
		_drop_veil()


func _drop_veil() -> void:
	if is_instance_valid(_veil):
		_veil.queue_free()
	_veil = null


static func _drop_all(bursts: Array[Gen4MapViewBurst]) -> void:
	for burst: Gen4MapViewBurst in bursts:
		burst.drop()
	bursts.clear()


func close() -> void:
	_drop_all(_bursts)
	_drop_all(_puffs)
	_let_go()
	_drop_veil()
