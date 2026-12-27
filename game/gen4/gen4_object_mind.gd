class_name Gen4ObjectMind
extends RefCounted
## What people do when nobody tells them anything (`unk_020EDBAC.c`'s table: `unk_0206450C.c` for looking round and
## walking to and fro, `unk_02069BE0.c` for following, `unk_020673B8.c` for trainers that look about as they walk).

const PLAYER: int = 1
const ROTATE_LEFT: int = 18
const ROTATE_RIGHT: int = 19
const BACK_AND_FORTH: int = 20
const FOLLOW_PLAYER: int = 48
const FOLLOW_SCRIPTED: int = 55 ## HeartGold: while a script leads the player.
const COPY_SCRIPTED: int = 56 ## HeartGold: takes the very steps a script gives the player.
const LEFT_BEHIND: int = 4 ## Of what a follower remembers: it has seen the player go, which brings HeartGold's out of its ball.
const SPIN: int = 49
const FOLLOW_PARTNER: int = 50
const DISGUISES: int = 51 ## Snow, sand, rock and grass.
const HIDDEN_DEPTH: int = -32 * Gen4Object.UNIT

const WAITS: Array[int] = [16, 32, 48, 64]
const LOOKS: Dictionary[int, Array] = {
	2: [0, 1, 2, 3], 6: [0, 2], 7: [0, 3], 8: [1, 2], 9: [1, 3], 10: [0, 1, 2], 11: [0, 1, 3], 12: [0, 2, 3], 13: [1, 2, 3], 45: [0, 1], 46: [2, 3],
}
const WANDERS: Dictionary[int, Array] = {3: [0, 1, 2, 3], 4: [0, 1], 5: [2, 3]}
const TURNS: Array[Array] = [[0, 2, 1, 3], [0, 3, 1, 2]] ## Counterclockwise and clockwise.

## The four ways of a round, by movement type from 21: sixteen that turn back on themselves, eight that go round.
const ROUNDS: Array[Array] = [
	[0, 3, 2, 1], [3, 2, 1, 0], [1, 0, 3, 2], [2, 1, 0, 3], [2, 3, 1, 0], [2, 3, 1, 0], [1, 0, 2, 3], [3, 1, 0, 2],
	[2, 0, 1, 3], [0, 1, 3, 2], [3, 2, 0, 1], [1, 3, 2, 0], [3, 0, 1, 2], [0, 1, 2, 3], [2, 3, 0, 1], [1, 2, 3, 0],
	[0, 2, 1, 3], [1, 3, 0, 2], [2, 1, 3, 0], [3, 0, 2, 1], [0, 3, 1, 2], [1, 2, 0, 3], [2, 0, 3, 1], [3, 1, 2, 0],
]
const FIRST_ROUND: int = 21
const ALONG_X: Array[int] = [21, 22, 25, 26, 31, 32, 35, 36, 39, 40, 43, 44] ## The rounds whose third side ends on the first column.
const NOTICES: Array[int] = [2, 6, 7, 8, 9, 10, 11, 12, 13, 45, 46, 18, 19] ## `Unk_020EEAD0`: who turns to a runner.
const LOOK_FRAMES: int = 8
const SPIN_FRAMES: int = 24
const SPINNERS: Array[int] = [7, 8] ## Trainer types that turn round with every step.

var _random: Gen3Random
var _actions: Gen4ObjectAction
var _ground: Gen4FieldGround


func _init(random: Gen3Random, actions: Gen4ObjectAction, ground: Gen4FieldGround) -> void:
	_random = random
	_actions = actions
	_ground = ground


func begin(who: Gen4Object) -> void:
	who.mind.fill(0)
	who.watch.fill(0)
	who.walking = false
	who.disguise = who.movement - DISGUISES if who.movement >= DISGUISES and who.movement < DISGUISES + 4 else -1
	if LOOKS.has(who.movement):
		who.mind[1] = _pick(WAITS)
	elif who.movement == ROTATE_RIGHT or who.movement == SPIN:
		who.mind[2] = 1
	elif who.movement == FOLLOW_PLAYER or is_scripted(who.movement):
		who.solid = false
	elif who.disguise >= 0:
		cover(who)
	who.stay()


static func cover(who: Gen4Object) -> void:
	who.jump.y = HIDDEN_DEPTH
	who.no_shadow = true


func _pick(from: Array) -> int:
	return from[_random.next() % from.size()]


func think(who: Gen4Object, crowd: Gen4Objects) -> void:
	if _looks_about(who):
		return
	if LOOKS.has(who.movement):
		_look(who, crowd)
	elif WANDERS.has(who.movement):
		_wander(who, crowd)
	elif who.movement >= 14 and who.movement <= 17:
		if who.mind[0] == 0:
			who.mind[0] = 1
			who.face(who.movement - 14)
	elif who.movement >= FIRST_ROUND and who.movement < FIRST_ROUND + ROUNDS.size():
		_go_round(who, crowd)
	else:
		_think_more(who, crowd)


func _think_more(who: Gen4Object, crowd: Gen4Objects) -> void:
	match who.movement:
		ROTATE_LEFT, ROTATE_RIGHT, SPIN:
			_rotate(who, crowd)
		BACK_AND_FORTH:
			_pace_about(who, crowd)
		FOLLOW_PLAYER, FOLLOW_SCRIPTED, COPY_SCRIPTED:
			if crowd.player != null:
				_follow(who, crowd.player, crowd)
		FOLLOW_PARTNER:
			var partner: Gen4Object = crowd.partner_of(who)
			if partner != null:
				_follow(who, partner, crowd)


func _look(who: Gen4Object, crowd: Gen4Objects) -> void: ## `sub_020645C0`
	var runner: int = _towards_runner(who, crowd, LOOKS[who.movement])
	if runner >= 0:
		who.face(runner)
	else:
		who.mind[1] -= 1
		if who.mind[1] <= 0:
			who.mind[1] = _pick(WAITS)
			who.face(_pick(LOOKS[who.movement]))
	who.stay()


func _wander(who: Gen4Object, crowd: Gen4Objects) -> void: ## `sub_02064690`
	if who.mind[0] == 0:
		who.walking = false
		who.intend(Gen4ObjectAction.FACE + who.facing)
		who.mind[0] = 1
	if who.mind[0] == 1:
		if not _actions.run_own(who):
			return
		who.mind[1] = _pick(WAITS)
		who.mind[0] = 2
	if who.mind[0] == 2:
		who.mind[1] -= 1
		if who.mind[1] != 0:
			return
		var way: int = _pick(WANDERS[who.movement])
		who.turn(way)
		if who.collision(_ground, crowd.list, way) != 0:
			who.mind[0] = 0
			return
		who.intend(Gen4ObjectAction.WALK + way)
		who.walking = true
		who.mind[0] = 3
	if _actions.run_own(who):
		who.walking = false
		who.mind[0] = 0


func _rotate(who: Gen4Object, crowd: Gen4Objects) -> void: ## `sub_020649A8`, and `sub_02064AFC` for the Vs. Seeker's spin.
	var watches: bool = who.movement != SPIN
	if who.mind[0] == 2:
		if watches and who.mind[1] != 0 and _towards_runner(who, crowd, TURNS[0]) >= 0:
			who.mind[0] = 0
		else:
			who.mind[1] += 1
			if who.mind[1] < SPIN_FRAMES:
				return
			_turn_on(who)
	if who.mind[0] == 0:
		var runner: int = _towards_runner(who, crowd, TURNS[0]) if watches else -1
		who.intend(Gen4ObjectAction.FACE + (runner if runner >= 0 else who.facing))
		who.mind[0] = 1
	if _actions.run_own(who):
		who.mind[1] = 0
		who.mind[0] = 2


func _turn_on(who: Gen4Object) -> void:
	who.face(_next_turn(who.facing, who.mind[2]))
	if who.movement == SPIN and who.facing == who.first_way:
		who.mind[2] = 1 - who.mind[2]
	who.mind[0] = 0


static func _next_turn(way: int, round_way: int) -> int:
	var turns: Array = TURNS[round_way]
	return turns[(turns.find(way) + 1) % turns.size()]


func _pace_about(who: Gen4Object, crowd: Gen4Objects) -> void: ## `sub_02064C48`: `mind[1]` is the way back.
	if who.mind[0] == 0:
		if not _sets_off(who):
			return
		_turn_unless_spinning(who, Gen4Object.opposite(who.first_way) if who.mind[1] == 1 else who.first_way)
		if who.mind[1] == 1 and who.at_home():
			_turn_unless_spinning(who, Gen4Object.opposite(who.moving))
			who.mind[1] = 0
		var way: int = who.moving
		var stopped: int = who.collision(_ground, crowd.list, way)
		if stopped & Gen4Object.OUT_OF_RANGE != 0:
			who.mind[1] = 1
			way = Gen4Object.opposite(way)
			stopped = who.collision(_ground, crowd.list, way)
		_walk_or_mark_time(who, way, stopped)
	_finish_walk(who)


func _turn_unless_spinning(who: Gen4Object, way: int) -> void:
	who.moving = way
	if _spin_of(who) < 0:
		who.face(way)


func _spin_of(who: Gen4Object) -> int: ## How a trainer turns round with every step: a row of [constant TURNS], or -1.
	return SPINNERS.find(who.trainer)


func _look_of(who: Gen4Object) -> int: ## How a trainer looks about after a few squares: 0 to both sides, else a row of [constant TURNS] and one, or -1.
	return who.trainer - 4 if who.trainer >= 4 and who.trainer <= 6 else -1


func _gait_of(_who: Gen4Object) -> int:
	return Gen4ObjectAction.WALK


func _look_frames(_who: Gen4Object) -> int:
	return LOOK_FRAMES


func _sets_off(_who: Gen4Object) -> bool: ## Nothing holds it back.
	return true


func _walk_or_mark_time(who: Gen4Object, way: int, stopped: int) -> void:
	who.intend((_gait_of(who) if stopped == 0 else Gen4ObjectAction.SPOT) + way)
	if _spin_of(who) >= 0:
		who.mind[4] = 1 if who.way_locked else 0
		who.face(_next_turn(who.facing, _spin_of(who)))
		who.way_locked = true
	who.walking = true
	who.mind[0] = 1


func _finish_walk(who: Gen4Object) -> void:
	if not _actions.run_own(who):
		return
	who.walking = false
	who.mind[0] = 0
	if _spin_of(who) >= 0 and who.mind[4] == 0:
		who.way_locked = false


func _go_round(who: Gen4Object, crowd: Gen4Objects) -> void: ## `sub_02064EC8` and `sub_020650DC`: `mind[1]` is the side.
	if who.mind[0] == 0:
		if not _sets_off(who):
			return
		var home_x: bool = who.tile.x == who.first.x
		var home_z: bool = who.tile.z == who.first.z
		if who.mind[1] == 2 and (home_x if ALONG_X.has(who.movement) else home_z):
			who.mind[1] += 1
		if who.mind[1] == 3 and home_x and home_z:
			who.mind[1] = 0
		var sides: Array = ROUNDS[who.movement - FIRST_ROUND]
		var way: int = sides[who.mind[1]]
		_turn_unless_spinning(who, way)
		var stopped: int = who.collision(_ground, crowd.list, way)
		if stopped & Gen4Object.OUT_OF_RANGE != 0:
			who.mind[1] = mini(who.mind[1] + 1, 3)
			way = sides[who.mind[1]]
			_turn_unless_spinning(who, way)
			stopped = who.collision(_ground, crowd.list, way)
		_walk_or_mark_time(who, way, stopped)
	_finish_walk(who)


## `sub_02069C0C` for the player, `sub_02069E1C` for a trainer's partner: into the square the other one leaves.
func _follow(who: Gen4Object, leader: Gen4Object, crowd: Gen4Objects) -> void:
	if who.mind[0] == 0:
		who.walking = false
		who.ends = false
		var step: int = _step_after_player(who, crowd) if leader == crowd.player else _step_after_partner(who, leader)
		if step < 0:
			return
		who.intend(step)
		who.walking = true
		who.mind[0] = 1
	if _actions.run_own(who):
		who.walking = false
		who.mind[0] = 0


static func is_scripted(movement: int) -> bool:
	return movement == FOLLOW_SCRIPTED or movement == COPY_SCRIPTED


static func watch_player(who: Gen4Object, player: Gen4Object) -> void: ## `sub_02065CFC`: from where it is when the following begins.
	who.mind[1] = 1
	who.mind[2] = player.tile.x
	who.mind[3] = player.tile.z


static func _step_after_player(who: Gen4Object, crowd: Gen4Objects) -> int: ## `sub_02069C48`, HeartGold's `sub_02065B70` and `sub_02065BE8` under a script.
	var player: Gen4Object = crowd.player
	var action: int = player.action if is_scripted(who.movement) else crowd.player_action
	if who.mind[1] == 0:
		watch_player(who, player)
	if who.mind[2] == player.tile.x and who.mind[3] == player.tile.z:
		return -1
	who.mind[2] = player.tile.x
	who.mind[3] = player.tile.z
	who.mind[LEFT_BEHIND] = int(who.movement != COPY_SCRIPTED)
	var way: int = Gen4ObjectAction.way_of(action)
	if way < 0:
		return -1
	var gait: int = Gen4ObjectAction.WALK_FAST if action - way == Gen4ObjectAction.RUN else action - way
	if who.movement == COPY_SCRIPTED:
		return gait + way
	if who.tile.x == player.before.x and who.tile.z == player.before.z:
		return -1
	return gait + Gen4Object.way_between(who.tile, player.before)


static func _step_after_partner(who: Gen4Object, leader: Gen4Object) -> int:
	if who.tile.x == leader.before.x and who.tile.z == leader.before.z or not leader.walking and (leader.lost or leader.no_ground or leader.paused):
		return -1
	var way: int = Gen4Object.way_between(who.tile, leader.before)
	var to: Vector3i = who.ahead(way)
	var there: bool = who.tile.x == leader.tile.x and who.tile.z == leader.tile.z or to.x == leader.tile.x and to.z == leader.tile.z
	return -1 if there else Gen4ObjectAction.WALK + way


## `sub_02065448`: the way to a player who runs past close by, out of those this one may look in, or -1.
func _towards_runner(who: Gen4Object, crowd: Gen4Objects, ways: Array) -> int:
	var player: Gen4Object = crowd.player
	if (who.trainer != 1 and who.trainer != 2) or player == null or not crowd.player_runs or not NOTICES.has(who.movement) or player.tile.y != who.tile.y:
		return -1
	var away := Vector2i(player.tile.x - who.tile.x, player.tile.z - who.tile.z)
	if maxi(absi(away.x), absi(away.y)) > who.data[0]:
		return -1
	var straight: int = Gen4Object.way_between(who.tile, player.tile)
	if ways.has(straight):
		return straight
	for way: int in ways:
		var step: Vector2i = Gen4Object.STEPS[way]
		if step.x != 0 and signi(away.x) == step.x or step.y != 0 and signi(away.y) == step.y:
			return way
	return -1


## Trainer types 4 to 6 stop after a few squares to look to both sides, or all round (`sub_020673C0`).
## `watch` holds the state, the squares walked, the way it came, the turn and its frames.
func _looks_about(who: Gen4Object) -> bool:
	if _look_of(who) < 0:
		return false
	var moved: bool = who.tile.x != who.before.x or who.tile.z != who.before.z
	if who.watch[0] == 0 and moved:
		who.watch[0] = 1
	elif who.watch[0] == 1 and not moved:
		who.watch[1] += 1
		who.watch[0] = 2 if who.watch[1] >= who.data[1] else 0
	if who.watch[0] == 2 and not who.walking:
		who.watch = PackedInt32Array([3, 0, who.facing, 0, 0, 0, 0])
		_look_aside(who)
	if who.watch[0] != 3:
		return false
	if who.watch[5] == 0:
		if not _actions.run_own(who):
			return true
		who.watch[5] = 1
	who.watch[4] += 1
	if who.watch[4] < _look_frames(who):
		return true
	who.watch[4] = 0
	who.watch[3] += 1
	if who.watch[3] < 4:
		_look_aside(who)
		return true
	who.face(who.watch[2])
	who.watch[0] = 0
	return false


func _look_aside(who: Gen4Object) -> void:
	var way: int = who.watch[2]
	if _look_of(who) == 0:
		way = (0 if way >= 2 else 2) + who.watch[3] % 2
	else:
		for turn: int in who.watch[3] + 1:
			way = _next_turn(way, _look_of(who) - 1)
	who.watch[5] = 0
	who.intend(Gen4ObjectAction.FACE + way)
