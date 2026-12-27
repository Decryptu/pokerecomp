class_name Gen5MapViewMount
extends Gen4MapViewMount
## The Pokémon that carries a player over the water of Unova, and the wake that grows behind it the further it swims one
## way (`effect_surf_pokemon.c`).

const RIDER := Vector3(0.0, 1.0, 5.0)
const RIDER_ON_RAIL := Vector3(0.0, 5.0, 7.0) ## Its last number is how far away from the camera's side.
const STANDING: Array[int] = [160, 161] ## Those of the sequels who stand on its back,
const STANDS: float = 7.0 ## so much higher.
const LONGEST: float = 64.0
const SHORTENS: float = 4.0
const GROWTH: float = 40.0 / 2621.0
const LEAST: float = 0.64
const BEHIND: float = 14.0
const BELOW: float = 4.0

const SPLASHES: int = Gen5MapViewEffect.Sort.LANDS
const SPLASH_LOWER: Array[float] = [0.0, 0.0, 4.0, 0.0]

var _wake: Gen4ObjectSprite
var _spray: Gen4ObjectSprite
var _sprays: int = -1 ## Which of [enum Gen5FieldMount.Splash].
var _way: int = -1
var _tail := Vector3.ZERO ## Where the wake begins.
var _last := Vector3.ZERO


func _init(view: Gen4MapView, person: Gen4MapViewPerson) -> void:
	super(view, person, true, Vector2i.ZERO, Vector3.ZERO)
	_wake = Gen5ActorSprite.new(view, Gen4MapViewEffect.look(Gen5MapViewEffect.Sort.WAKE as Gen4MapViewEffect.Kind))
	_wake.visible = false
	view.add_child(_wake)


func _make_sprite(view: Gen4MapView, _swims: bool) -> Gen4ObjectSprite:
	return Gen5ActorSprite.new(view, Gen4MapViewEffect.look(Gen5MapViewEffect.Sort.MOUNT as Gen4MapViewEffect.Kind))


func drop() -> void:
	super()
	_wake.queue_free()
	_spray_with(-1)


func follow(from: Gen5FieldMount) -> void: ## Once a step, while there is one.
	var rides: Gen5FieldMount.Rides = from.rides()
	if rides == Gen5FieldMount.Rides.WAITS:
		_person.seat = Vector3.ZERO
		_wake.visible = false
		if not _carries:
			_sprite.position = Vector3(from.at) / Gen4MapViewPerson.UNITS
			_sprite.rotation.y = TURNS[from.way]
	else:
		_carries = true
		_carry(rides == Gen5FieldMount.Rides.CLIMBS, from)
	_spray_with(from.splash)
	if _spray != null:
		_spray.position = _sprite.position - Vector3(0.0, SPLASH_LOWER[_sprays], 0.0)
		_spray.advance(1.0)


func _carry(climbs: bool, from: Gen5FieldMount) -> void:
	var who := _person.who as Gen5Actor
	var ahead: Vector3 = _flat(who.looks(who.facing))
	var up: float = float(from.shake)
	if not climbs:
		_rock()
		up = _height
	_person.seat = RIDER + Vector3(0.0, up + (STANDS if who.gfx in STANDING else 0.0), 0.0)
	if who.rail:
		_person.seat = -_flat(who.looks(Gen4Object.Way.NORTH)) * RIDER_ON_RAIL.z + Vector3(0.0, RIDER_ON_RAIL.y + up, 0.0)
	var at: Vector3 = _person.stand()
	_sprite.rotation.y = atan2(ahead.x, ahead.z)
	_sprite.position = at + Vector3(0.0, 0.0 if climbs else up - 1.0, 0.0)
	_draw_out(who.facing, at, ahead, climbs or from.is_calm() or _person.who.under >= 0 and Gen5FieldTiles.CURRENTS.has(Gen5FieldTiles.kind(who.under)))


static func _flat(way: Vector3) -> Vector3:
	return Vector3(way.x, 0.0, way.z).normalized()


func _draw_out(way: int, at: Vector3, ahead: Vector3, flows: bool) -> void:
	if way != _way or flows:
		_way = way
		_tail = at
	elif at == _last:
		_tail = _tail.move_toward(at, SHORTENS)
	_last = at
	var long: float = clampf((at - _tail).dot(ahead), 0.0, LONGEST)
	_tail = at - ahead * long
	_wake.visible = long >= LEAST
	_wake.scale = Vector3.ONE * maxf(long, LEAST) * GROWTH
	_wake.rotation.y = _sprite.rotation.y + PI
	_wake.position = _sprite.position - ahead * BEHIND - Vector3(0.0, BELOW, 0.0)
	_wake.advance(1.0)


func _spray_with(which: int) -> void:
	if which == _sprays:
		return
	_sprays = which
	if _spray != null:
		_spray.queue_free()
		_spray = null
	if which >= 0:
		_spray = Gen5ActorSprite.new(_view, Gen4MapViewEffect.look((SPLASHES + which) as Gen4MapViewEffect.Kind))
		_view.add_child(_spray)
