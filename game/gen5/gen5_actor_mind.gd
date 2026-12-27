class_name Gen5ActorMind
extends Gen4ObjectMind
## What people do by themselves (`actor_move_code.c`, `actor_move_code_pair.c`, `actor_event_type.c`): Generation 4's ways and those that
## came after it. Some trainers heed the B button of a player who is near.

const LAST_SHARED: int = 50 ## The ways up to here are Generation 4's.
const HIDES: Dictionary[int, int] = {51: 0, 52: 1, 53: 1, 54: 0, 85: 2}
const TURN_WITH_PLAYER: int = 55
const HUG_WALL: int = 63 ## With the left hand and the right one, then the two that turn back at the edge of their range.
const ALONG_ROW: int = 67 ## No person of the four games has it.
enum Trainer { TURNS_BACK = 10, TURNS_ON_B, WALKS_ON_B, HURRIES, LOOKS_ABOUT, LAST_HURRIED = 19 }
const LOOKS_OF: Dictionary[int, int] = {4: 0, 14: 0, 5: 1, 15: 1, 20: 1, 6: 2, 16: 2}
const SPINS: Dictionary[int, int] = {7: 0, 17: 0, 8: 1, 18: 1}
const QUICK_LOOK: int = 4
const BACKWARDS: Dictionary[int, int] = {37: 43, 43: 37, 38: 44, 44: 38, 39: 42, 42: 39, 40: 41, 41: 40}
const ON_B: Dictionary[int, Array] = { ## The order in which one turns with each press.
	4: [0, 1], 5: [2, 3], 6: [0, 2], 7: [0, 3], 8: [1, 2], 9: [1, 3], 10: [0, 1, 2], 11: [0, 3, 1], 12: [0, 3, 2], 13: [1, 2, 3],
}
const HANDS: Array[Array] = [[2, 3], [3, 2], [1, 0], [0, 1]] ## By way: where the left hand is, and the right.

var pad: Gen4Pad = null
var sees := Callable() ## Whether somebody has the player straight ahead.
var _player: Gen4Object = null


func begin(who: Gen4Object) -> void:
	super(who)
	who.disguise = HIDES.get(who.movement, -1)
	if who.disguise >= 0:
		cover(who)
	elif _turns_along(who):
		who.face(Gen4Object.Way.NORTH)


func think(who: Gen4Object, crowd: Gen4Objects) -> void:
	_player = crowd.player
	super(who, crowd)


func _think_more(who: Gen4Object, crowd: Gen4Objects) -> void:
	if who.movement <= LAST_SHARED:
		super(who, crowd)
	elif _turns_along(who):
		if _player != null:
			who.face(_player.moving)
	elif who.movement >= HUG_WALL and who.movement < ALONG_ROW:
		_hug_wall(who, crowd)


static func _turns_along(who: Gen4Object) -> bool:
	return who.movement >= TURN_WITH_PLAYER and who.movement < TURN_WITH_PLAYER + 8


func _near(who: Gen4Object) -> bool: ## `FieldActor_IsNearPlayer`
	var away: Vector3i = _player.tile - who.tile if _player != null else Vector3i.MAX
	return away.x >= -18 and away.x <= 17 and away.z >= -18 and away.z <= 17


func _hears(who: Gen4Object) -> bool:
	return pad != null and pad.hit(PokeButton.B) and _near(who)


func _hurries(who: Gen4Object) -> bool:
	return pad != null and pad.down(PokeButton.B) and _near(who)


func _spin_of(who: Gen4Object) -> int:
	return SPINS.get(who.trainer, -1)


func _look_of(who: Gen4Object) -> int:
	return LOOKS_OF.get(who.trainer, -1)


func _look_frames(who: Gen4Object) -> int:
	return QUICK_LOOK if who.trainer >= Trainer.LOOKS_ABOUT and who.trainer < Trainer.LAST_HURRIED and _hurries(who) else LOOK_FRAMES


func _gait_of(who: Gen4Object) -> int:
	var may: bool = who.trainer >= Trainer.HURRIES and who.trainer <= Trainer.LAST_HURRIED and who.trainer != Trainer.LOOKS_ABOUT
	return Gen4ObjectAction.WALK_FAST if may and _hurries(who) else Gen4ObjectAction.WALK


func _sets_off(who: Gen4Object) -> bool: ## One press is good for a few squares.
	if who.trainer != Trainer.WALKS_ON_B:
		return true
	if who.watch[0] == 0:
		if not _hears(who):
			return false
		who.watch[0] = who.data[1]
	who.watch[0] = maxi(0, who.watch[0] - 1)
	return true


func _look(who: Gen4Object, crowd: Gen4Objects) -> void:
	if who.trainer != Trainer.TURNS_ON_B:
		super(who, crowd)
		return
	var turns: Array = ON_B.get(who.movement, [])
	if turns.has(who.facing) and _hears(who):
		who.face(turns[(turns.find(who.facing) + 1) % turns.size()])
	who.stay()


func _rotate(who: Gen4Object, crowd: Gen4Objects) -> void:
	if who.trainer != Trainer.TURNS_ON_B or who.mind[0] != 2:
		super(who, crowd)
	elif _hears(who):
		_turn_on(who)


## `RoutePatrolSwapStepLookForPlayer`: whoever sees the player jumps and goes the other way round.
func _go_round(who: Gen4Object, crowd: Gen4Objects) -> void:
	if who.trainer == Trainer.TURNS_BACK and BACKWARDS.has(who.movement):
		if who.mind[0] == 0 and who.mind[5] == 0 and sees.is_valid() and sees.call(who):
			who.intend(Gen4ObjectAction.JUMP_ON_SPOT_FAST + who.facing)
			who.walking = true
			who.mind[0] = 2
		if who.mind[0] == 2:
			if _actions.run_own(who):
				who.movement = BACKWARDS[who.movement]
				who.mind[1] = 3 - who.mind[1]
				who.walking = false
				who.mind[0] = 0
				who.mind[5] = 1
			return
	super(who, crowd)
	who.mind[5] = 0


func _hug_wall(who: Gen4Object, crowd: Gen4Objects) -> void: ## `mind[1]` is whether the hands were changed.
	if who.mind[0] == 0:
		var way: int = _along_wall(who, crowd)
		who.intend((Gen4ObjectAction.SPOT_SLOW + who.moving) if way < 0 else (Gen4ObjectAction.WALK + way))
		who.walking = way >= 0
		who.mind[0] = 1
	if _actions.run_own(who):
		who.walking = false
		who.mind[0] = 0


func _along_wall(who: Gen4Object, crowd: Gen4Objects) -> int: ## `FieldActorMove_WallWalkStepOnce`: the way to go, or -1.
	var hand: int = (who.movement - HUG_WALL + who.mind[1]) % 2
	var way: int = _round_corner(who, who.moving, hand)
	var stopped: int = who.collision(_ground, crowd.list, way) if way >= 0 else 0
	if way >= 0 and stopped & Gen4Object.OUT_OF_RANGE != 0 and who.movement >= HUG_WALL + 2:
		who.mind[1] = 1 - who.mind[1]
		hand = 1 - hand
		way = _round_corner(who, Gen4Object.opposite(who.moving), hand)
		stopped = who.collision(_ground, crowd.list, way) if way >= 0 else 0
	if way >= 0 and stopped & Gen4Object.WALL != 0:
		way = _round_corner(who, Gen4Object.opposite(HANDS[way][hand]), hand)
		stopped = who.collision(_ground, crowd.list, way) if way >= 0 else 0
	return way if stopped == 0 else -1


func _round_corner(who: Gen4Object, way: int, hand: int) -> int: ## Straight on beside the wall, round it where it ends, -1 where there is none.
	var side: int = HANDS[way][hand]
	var beside: Vector2i = Vector2i(who.tile.x, who.tile.z) + Gen4Object.STEPS[side]
	if _is_wall(who, beside):
		return way
	return side if _is_wall(who, beside - Gen4Object.STEPS[way]) else -1


func _is_wall(who: Gen4Object, at: Vector2i) -> bool:
	return Gen5FieldTiles.shut((_ground as Gen5FieldGround).feel(Vector3i(Gen4FieldGround.centre(at.x), who.position.y, Gen4FieldGround.centre(at.y))).y)
