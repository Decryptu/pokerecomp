class_name Gen5MapViewEffects
extends RefCounted
## What the field's rows show on the map view for a while; a row waits for the next [method step], when whoever it is about is there.

const SIMPLE: Dictionary[String, int] = {"leaves": Gen5MapViewEffect.Sort.LEAVES, "sparks": Gen5MapViewEffect.Sort.SPARKS}
const GRASS_AT := Vector3(8.0, 9.0, 6.0) ## From the corner of its square, on the ground.
const GRASS_ON_RAIL := Vector3(0.0, 7.0, -2.0)
const RIPPLE_AT := Vector3(0.0, -8.0, -5.0) ## From the middle.
const MUD_RIPPLE_AT := Vector3(0.0, -14.0, -10.0)
const SPLASH_AT := Vector3(0.0, 0.0, 8.0)
const EARTH_AT := Vector3(0.0, 1.0, 12.0)
const DUST_AWAY: float = 6.0 ## Towards the camera.
const LEAF_TURNS: Array[float] = [-PI / 2.0, PI / 2.0, 0.0, PI]
const BITING: int = 3 ## So much faster the lure moves.
const LINE_ASIDE: float = 3.0 ## When it is cast across, at one's own height.
const BENDS: Array[Array] = [[4, 4, 9, 8], [4, 4, 7, 6], [6, 8, 5, 5], [7, 9, 5, 5]] ## Of wheels, by the way before and the way now.
const SNOW: int = 10 ## Where its pictures start, those of wheels in it, and those of deep sand.
const SNOW_BENDS: int = 10
const DEEP_BENDS: int = 16
const BREATHS: int = 6
const BREATH_EVERY: int = 120
const BREATH_TURNS: int = 5 ## Or as often as somebody under water has set off or stopped so many times.
const BREATH_AWAY := Vector2(14.0, 4.0) ## Before the mouth, to the north and else.
const BREATH_UP: float = 7.0
const COVER_SOUNDS: Array[StringName] = [&"SEQ_SE_TB_START", &"SEQ_SE_FLD_149", &"SEQ_SE_OCHIBA_01"]
const SPARK_SOUND: StringName = &"SEQ_SE_FLD_49"
const SPOT_SOUNDS: Array[StringName] = [ ## By [enum Gen5Phenomenon.Kind].
	&"SEQ_SE_FLD_70", &"SEQ_SE_FLD_70", &"SEQ_SE_FLD_70", &"SEQ_SE_FLD_70", &"SEQ_SE_FLD_73", &"SEQ_SE_FLD_71", &"SEQ_SE_FLD_71", &"SEQ_SE_FLD_72",
]
const SPOT_VOLUMES: Array[int] = [127, 90, 60, 40] ## One less every five squares.

var _view: Gen5MapView
var _people: Gen5MapViewPeople
var _due: Array[Array] = [] ## A row, and which way whoever it is about looked before.
var _live: Array[Gen4MapViewEffect] = []
var _line: Gen4MapViewEffect
var _mount: Gen5MapViewMount
var _covers: Dictionary[Gen4Object, Gen5MapViewEffect] = {}
var _spot: Gen5MapViewEffect
var _spotted: Dictionary = {} ## [member Gen5Phenomenon.spot], as [member _spot] shows it.
var _sparkles: Array[Gen5MapViewEffect] = [] ## Of a Funfest Mission.
var _laid: bool = false
var _since: int = BREATH_EVERY
var _turns: int = BREATH_TURNS
var _rested: bool = false


func _init(view: Gen5MapView, people: Gen5MapViewPeople) -> void:
	_view = view
	_people = people


func take(row: Dictionary) -> void:
	_laid = _laid and row.kind != "sparkles"
	if row.kind in ["field_effect", "emote", "emotion", "fishing_line"]:
		var person: Gen4MapViewPerson = _people.person_of(row.get("object"))
		_due.append([row, person.way if person != null else -1])


func busy(row: Dictionary) -> bool:
	return _due.any(func(other: Array) -> bool: return is_same(other[0], row)) \
			or _live.any(func(effect: Gen4MapViewEffect) -> bool: return is_same(effect.row, row))


func step() -> void:
	for effect: Gen4MapViewEffect in _live.duplicate():
		if not effect.step():
			effect.drop()
			_live.erase(effect)
	if _line != null and _people.crowd.player.pace == Gen5FieldFishing.Pose.BITE:
		for again: int in BITING - 1:
			_line.sprite.advance(1.0)
	for next: Array in _due:
		_begin(next[0], next[1])
	_due.clear()
	_hide_people()
	_rustle()
	_shine()
	var person: Gen4MapViewPerson = _people.person_of(_people.crowd.player)
	_ride(person)
	if person != null and _view.field().player.form() == Gen5FieldPlayer.Form.DIVE:
		_breathe(person)
	else:
		_since = BREATH_EVERY
		_turns = BREATH_TURNS


func close() -> void:
	for effect: Gen4MapViewEffect in _live:
		effect.drop()
	_live.clear()
	_due.clear()
	for cover: Gen5MapViewEffect in _covers.values():
		cover.drop()
	_covers.clear()
	_leave_spot()
	_put_out()
	if _mount != null:
		_mount.drop()
		_mount = null


func _hide_people() -> void: ## `HideTask_UpdatePosition`
	for person: Gen4MapViewPerson in _people.everybody():
		var who: Gen4Object = person.who
		if who.disguise >= 0 and not _covers.has(who):
			_covers[who] = Gen5MapViewEffect.new(_view, Gen5MapViewEffect.Sort.COVER + who.disguise, _ground(person))
	for who: Gen4Object in _covers.keys():
		if who.disguise < 0 or _people.person_of(who) == null:
			_covers[who].drop()
			_covers.erase(who)


func _ground(person: Gen4MapViewPerson) -> Vector3:
	var at: Vector3i = person.who.position
	var height: int = _people.crowd.ground.height(at.y, at.x, at.z)
	return Vector3(at.x, at.y if height == Gen4FieldGround.NO_HEIGHT else height, at.z) / Gen4MapViewPerson.UNITS


func _uncover(row: Dictionary, who: Gen4Object) -> void:
	if _covers.has(who):
		var cover: Gen5MapViewEffect = _covers[who]
		_covers.erase(who)
		cover.row = row
		_live.append(cover)
		_view.sounds.append({"kind": "sound", "id": COVER_SOUNDS[cover.kind - Gen5MapViewEffect.Sort.COVER]})


func _rustle() -> void: ## `EncounterTask_Update`
	var from: Dictionary = _view.field().encounters.phenomenon.spot
	if not is_same(from, _spotted):
		_leave_spot()
		_spotted = from
		if not from.is_empty():
			var face: int = int(_view.area().data.outside) if from.kind == Gen5Phenomenon.Kind.WATER else _view.field().season()
			var place: Vector3 = _middle(from.at.x, from.at.z, from.height / Gen4MapViewPerson.UNITS)
			_spot = Gen5MapViewEffect.new(_view, Gen5MapViewEffect.Sort.SPOT + from.kind * Gen5MapViewEffect.SEASONS + face, place)
	if _spot == null:
		return
	if is_zero_approx(_spot.sprite.progress()):
		var here: Vector3i = _people.crowd.player.tile
		var away: int = maxi(absi(from.at.x - here.x), absi(from.at.z - here.z)) / Gen5Phenomenon.REACH
		_view.sounds.append({"kind": "ambience", "id": SPOT_SOUNDS[from.kind], "volume": SPOT_VOLUMES[mini(away, SPOT_VOLUMES.size() - 1)]})
	_spot.step()


func _shine() -> void: ## `FieldEffectFunfestSparkle_Update`
	if not _laid:
		_put_out()
		_laid = true
		for lying: Dictionary in _view.field().funfest.places.lying:
			var on: Vector3 = (_view.field().rails.here.position(Gen5Rails.spot(Vector3i(lying.line, lying.front, lying.side))) if lying.rail
					else _middle(lying.x, lying.z, lying.y))
			_sparkles.append(Gen5MapViewEffect.new(_view, Gen5MapViewEffect.Sort.SPARKLE, on))
	for sparkle: Gen5MapViewEffect in _sparkles:
		sparkle.step()


func _put_out() -> void:
	for sparkle: Gen5MapViewEffect in _sparkles:
		sparkle.drop()
	_sparkles.clear()


func _leave_spot() -> void:
	if _spot != null:
		_spot.drop()
	_spot = null
	_spotted = {}


func _ride(person: Gen4MapViewPerson) -> void:
	var from: Gen5FieldMount = _view.field().mount
	var wanted: bool = person != null and from.rides() != Gen5FieldMount.Rides.NOBODY
	if _mount != null and not wanted:
		_mount.drop()
		_mount = null
	elif _mount == null and wanted:
		_mount = Gen5MapViewMount.new(_view, person)
	if _mount != null:
		_mount.follow(from)


func _breathe(person: Gen4MapViewPerson) -> void: ## `FieldEffectBubble_Update`
	var rests: bool = person.who.finished()
	if _since == BREATH_EVERY:
		_rested = rests
	_since += 1
	_turns += int(rests != _rested)
	_rested = rests
	var due: bool = _since >= BREATH_EVERY or _turns >= BREATH_TURNS
	if _since >= BREATH_EVERY:
		_since = 0
	if _turns >= BREATH_TURNS:
		_turns = 0
	if not due or _live.filter(func(old: Gen4MapViewEffect) -> bool: return old.kind as int == Gen5MapViewEffect.Sort.BREATH).size() >= BREATHS:
		return
	var way: Vector3 = ((person.who as Gen5Actor).looks(person.who.facing) * Vector3(1.0, 0.0, 1.0)).normalized() \
			* (BREATH_AWAY.x if person.who.facing == Gen4Object.Way.NORTH else BREATH_AWAY.y)
	_add({}, Gen5MapViewEffect.Sort.BREATH, person.stand() + way + Vector3(0.0, BREATH_UP, 0.0))


func _begin(row: Dictionary, way: int) -> void:
	if row.kind == "fishing_line":
		_cast(row)
		return
	var person: Gen4MapViewPerson = _people.person_of(row.object)
	if person == null:
		return
	match String(row.kind):
		"emote":
			_add(row, int(row.emote), person.stand(), person)
		"emotion":
			_add(row, int(row.icon), person.stand(), person)
		"field_effect":
			_stir(row, person, way)


func _add(row: Dictionary, sort: int, at: Vector3, person: Gen4MapViewPerson = null) -> Gen5MapViewEffect:
	var effect := Gen5MapViewEffect.new(_view, sort, at, person)
	effect.row = row
	_live.append(effect)
	effect.step()
	return effect


func _stir(row: Dictionary, person: Gen4MapViewPerson, way: int) -> void:
	var who: Gen4Object = person.who
	var foot: Vector3 = person.stand()
	match String(row.effect):
		"reveal":
			_uncover(row, who)
		"grass":
			_grow(row, person)
		"tracks":
			_mark(row, person, way)
		"cut":
			_add(row, Gen5MapViewEffect.Sort.TREE, foot + (who as Gen5Actor).looks(who.facing) * Gen4MapView.TILE)
		"dust":
			var yaw: float = _view.turn()
			_add(row, Gen5MapViewEffect.Sort.DUST, foot + Vector3(sin(yaw) * DUST_AWAY, 1.0, cos(yaw) * DUST_AWAY))
		"earth":
			_add(row, Gen5MapViewEffect.Sort.EARTH, foot + EARTH_AT)
		"splash":
			if not _live.any(func(old: Gen4MapViewEffect) -> bool: return old.who == who and old.life == Gen4MapViewEffect.Life.CLING):
				_add(row, Gen5MapViewEffect.Sort.SPLASH, foot + SPLASH_AT, person)
		"ripple":
			var at: Vector3i = row.at
			_add(row, Gen5MapViewEffect.Sort.RIPPLE, _middle(at.x, at.z, foot.y) + (MUD_RIPPLE_AT if row.get("swamp", false) else RIPPLE_AT))
		var other when SIMPLE.has(other):
			var effect: Gen5MapViewEffect = _add(row, SIMPLE[other], _middle(row.x, row.z, foot.y) if other == "leaves" else foot)
			effect.sprite.rotation.y = LEAF_TURNS[who.facing] if other == "leaves" else 0.0
			if other == "sparks":
				_view.sounds.append({"kind": "sound", "id": SPARK_SOUND})


func shine(person: Gen4MapViewPerson) -> void: ## A mod's Pokémon, whose colours are its own.
	_add({"effect": "sparks"}, Gen5MapViewEffect.Sort.SPARKS, person.stand())


static func _middle(x: int, z: int, height: float) -> Vector3:
	return Vector3(x * Gen4MapView.TILE + 8.0, height, z * Gen4MapView.TILE + 8.0)


func _grow(row: Dictionary, person: Gen4MapViewPerson) -> void:
	var who: Gen4Object = person.who
	var at: Vector3 = person.stand() + GRASS_ON_RAIL
	if not (who as Gen5Actor).rail:
		var ground: int = _people.crowd.ground.height(who.position.y, who.position.x, who.position.z)
		var height: int = who.position.y if ground == Gen4FieldGround.NO_HEIGHT else ground
		at = Vector3(row.x * Gen4MapView.TILE, height / Gen4MapViewPerson.UNITS, row.z * Gen4MapView.TILE) + GRASS_AT
	var effect: Gen5MapViewEffect = _add(row, Gen5MapViewEffect.Sort.GRASS + int(row.grass) * Gen5MapViewEffect.SEASONS + _view.field().season(), at, person)
	if row.still:
		effect.settle()


func _mark(row: Dictionary, person: Gen4MapViewPerson, way: int) -> void: ## `FieldEffectFootmark_Start`
	var feet: int = person.sprite.sheet.tracks if person.sprite.sheet != null else 0
	if feet == 0:
		return
	var facing: int = person.who.facing
	var bend: int = BENDS[way if way >= 0 else facing][facing]
	var across: bool = facing >= Gen4Object.Way.WEST
	var at: Vector3 = _middle(row.from_x, row.from_z, person.stand().y)
	var picture: int = facing
	match int(row.track):
		Gen5Actors.Track.STEPS:
			at.z -= 2.0 if across else 0.0
		Gen5Actors.Track.WHEELS:
			picture = bend
		Gen5Actors.Track.SNOW:
			picture = SNOW + facing
		Gen5Actors.Track.SNOW_WHEELS:
			picture = SNOW_BENDS + bend
		Gen5Actors.Track.DEEP_SAND:
			picture = DEEP_BENDS + bend
			at += Vector3(0.0, -2.0, -2.0 if across else 0.0)
	_add(row, Gen5MapViewEffect.Sort.TRACKS + picture, at)


func _cast(row: Dictionary) -> void:
	if _line != null:
		_live.erase(_line)
		_line.drop()
		_line = null
	if not row.on:
		return
	var at: Vector3i = row.at
	var place: Vector3 = _middle(at.x, at.z, row.height / Gen4MapViewPerson.UNITS)
	var level: bool = _people.crowd.player.position.y == int(row.height)
	place.z += LINE_ASIDE if level and row.way >= Gen4Object.Way.WEST else 0.0
	_line = _add(row, Gen5MapViewEffect.Sort.LINE, place)
