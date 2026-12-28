class_name Gen5MapViewPerson
extends Gen4MapViewPerson
## One [Gen5Actor] on the map view: which animation it plays, for how it moves and looks (`FIELD_ACTOR_MAIN_VTABLES`).

enum Motion {
	NONE, WALKS, WALKS_TOO, STROLLS, TURNS, LEANS, TWO_POSES, THREE_POSES, ONE_POSE, ACTS, TROTS, STOMPS, MODEL, FISHES, STANDS, SITS, PATTERN,
	TWO_PATTERNS, THREE_PATTERNS, ACTS_TOO, LIES,
}
enum Way { NORTH, SOUTH, WEST, EAST }

const NOWHERE: int = 8
const NUMBERED: int = 10 ## From here on what it does is an animation's number.
const ACTS_FROM: int = 30
const FIRST: Dictionary[int, int] = {Motion.SITS: 4, Motion.LEANS: 8, Motion.LIES: 16} ## The animation for the north.
const POSES: Dictionary[int, int] = {Motion.TWO_POSES: 2, Motion.THREE_POSES: 3, Motion.TWO_PATTERNS: 2}
## By code: the animations of the numbered acts, and those that show its back and its face, where that counts.
const PATTERNS: Dictionary[int, Array] = {
	211: [[1, 2, 3], []], 213: [[1, 2, 3], []], 212: [[2, 3], [0, 1]], 214: [[2, 3], [0, 1]], 364: [[2], [1, 0]], 365: [[2], [1, 0]],
	367: [[2], []], 368: [[2], []], 121: [[2], []], 123: [[1, 2, 3], []], 374: [[0, 0, 0, 4], []],
}
const RESTLESS: Array[int] = [204] ## Goes on while everybody waits.
const SECTORS: Array[int] = [1, 3, 3, 3, 3, 3, 3, 0, 0, 2, 2, 2, 2, 2, 2, 1] ## Which way each sixteenth of a turn is, from the south to the east.
const AFTER_STOP: Array[int] = [0, 2, 2, 0] ## With which step it sets off again.
const LOWEST: float = -2.0
const LEAN: float = 4.0
const BOB: float = 1.5
const APART: float = 0x219A / 4096.0 ## How far before or behind their squares the Pokémon of the Entree Forest stand, by column.
const BEHIND: float = -2.0
const TAIL: float = 2.0
const ROD_DOWN: float = 13.0

var _motion: Motion = Motion.NONE
var _view: Gen5MapView
var _way: int = NOWHERE
var _did: int = 0
var _from: int = 0 ## The step that its next walk starts with.
var _stops: bool = false


func _init(view: Gen5MapView, object: Gen5Actor, look: int) -> void:
	_view = view
	super(view, object, look)


func _make_sprite(view: Gen4MapView, look: int) -> Gen4ObjectSprite:
	return Gen5ActorSprite.new(view, look)


func follows() -> bool:
	return _motion in [Motion.TROTS, Motion.STOMPS]


func swims() -> bool:
	return false


func size() -> int: ## 0 for a picture of 32 texels, 1 for 16, 2 for 64.
	return (sprite.sheet as Gen5MapViewSheet).looks.size if sprite.sheet != null else 0


func stand() -> Vector3:
	return super() + (Vector3((sprite.sheet as Gen5MapViewSheet).looks.aside) if sprite.sheet != null else Vector3.ZERO)


func _dress() -> void:
	_motion = (sprite.sheet as Gen5MapViewSheet).looks.motion as Motion if sprite.sheet != null else Motion.NONE
	_way = NOWHERE
	_did = 0
	_from = 0
	_stops = false
	_phase = 0
	_offset = Vector3.ZERO


func step(look: int, unseen: bool) -> void:
	super(look, unseen)
	(sprite as Gen5ActorSprite).turn_shadow(_view.turn())
	(sprite as Gen5ActorSprite).dim((who as Gen5Actor).shaded)


func _animate(still: bool) -> void:
	_offset = Vector3(0.0, maxf(_view.flatness() * LEAN - LEAN, LOWEST), 0.0)
	if follows():
		_walk_along(still)
		return
	var seen: int = _seen_way()
	var anew: bool = _choose(seen)
	if anew or not (who.frozen if _motion in [Motion.FISHES, Motion.PATTERN] or who.gfx in RESTLESS else still):
		sprite.advance(1.0)
	if _motion == Motion.FISHES:
		_offset -= _view.camera.global_basis.y * ROD_DOWN


func _choose(seen: int) -> bool: ## Its animation; true when that is another, which shows even while nothing moves.
	match _motion:
		Motion.WALKS, Motion.WALKS_TOO, Motion.STROLLS:
			return _stride(seen)
		Motion.ACTS, Motion.ACTS_TOO:
			if who.pace < NUMBERED:
				return _stride(seen)
			return _change(seen, who.pace != _did, ACTS_FROM + who.pace) or _motion == Motion.ACTS_TOO
		Motion.TURNS:
			var turned: bool = seen != _way
			return _change(seen, turned or who.pace != _did, seen) and turned
		Motion.FISHES:
			return _change(seen, seen != _way or who.pace != _did, seen + who.pace * 4)
		Motion.STANDS, Motion.SITS, Motion.LEANS, Motion.LIES:
			return _change(seen, seen != _way, seen + int(FIRST.get(_motion, 0)))
		Motion.TWO_POSES, Motion.THREE_POSES, Motion.TWO_PATTERNS:
			return who.pace < POSES[_motion] and _change(seen, who.pace != _did, who.pace)
		Motion.PATTERN, Motion.THREE_PATTERNS:
			return _choose_pattern(seen)
	return false


func _change(seen: int, needed: bool, animation: int) -> bool:
	if needed:
		_way = seen
		_did = who.pace
		_from = 0
		sprite.play(animation)
	return needed


func _choose_pattern(seen: int) -> bool:
	var row: Array = PATTERNS.get(who.gfx, [[], []])
	var acts: Array = row[0]
	var ways: Array = row[1]
	var number: int = who.pace - NUMBERED
	var animation: int = 0
	if number >= 0 and number < acts.size():
		animation = acts[number]
	elif not ways.is_empty() and seen <= Way.SOUTH:
		animation = ways[seen]
	return _change(seen, who.pace != _did or not ways.is_empty() and who.pace < NUMBERED and seen != _way, animation)


func _stride(seen: int) -> bool: ## `RailActorAnim_Update`: a stop shows a step later than it comes, so that a walk goes on as one.
	var pace: int = who.pace
	var stopped: bool = _stops
	_stops = false
	if seen != _way:
		return _change(seen, true, seen + pace * 4)
	if pace == _did:
		return false
	if pace == Gen4Object.Pace.STILL and not stopped:
		_stops = true
		return false
	if pace == Gen4Object.Pace.STILL:
		_from = AFTER_STOP[int(sprite.progress())] if sprite.progress() < AFTER_STOP.size() else 0
		sprite.play(seen)
	else:
		if _did != Gen4Object.Pace.STILL:
			_from = 0 if sprite.progress() >= 2.0 else 2
		sprite.play(seen + pace * 4)
		sprite.seek(_from)
	_did = pace
	return true


func _seen_way() -> int:
	var ahead: Vector3 = (who as Gen5Actor).looks(who.facing)
	return SECTORS[posmod(roundi((atan2(ahead.x, ahead.z) - _view.turn()) / TAU * 0x10000), 0x10000) >> 12]


func _walk_along(still: bool) -> void: ## `RailActorAnim_DrawWalking`: Pokémon look where they do whatever the camera's way, and bob.
	if who.facing != _way:
		_way = who.facing
		_phase = 0
		sprite.play(who.facing)
		sprite.advance(1.0)
	elif not still:
		sprite.advance(1.0)
	var player: bool = who == _view.field().player.body
	if not still and not _is_low(_phase % STRIDE) and (not player or who.walking):
		_offset.y += BOB
	var in_forest: bool = _view.field().zone in range(Gen5FieldPuzzle.FOREST + 1, Gen5FieldPuzzle.FOREST_END)
	_offset.z = 0.0 if player else BEHIND + (APART * (who.tile.x % 3 - 1) if in_forest else 0.0)
	_offset.x = [0.0, 0.0, -TAIL, TAIL][who.facing]
	sprite.shade_aside = Vector3(_offset.x if in_forest else 0.0, -0.5 if size() == 0 else 0.0, _offset.z if in_forest else 0.0)
	_phase = (_phase + 1) % STRIDE


func _is_low(at: int) -> bool:
	if _motion == Motion.STOMPS:
		return at < 5 or at >= 15 if who.facing == Way.SOUTH else at < 10
	return at >= 5 and at < 10 or at >= 15
