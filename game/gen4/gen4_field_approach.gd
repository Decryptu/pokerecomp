class_name Gen4FieldApproach
extends RefCounted
## A trainer who has seen the player walks up to them (`SysTask_ApproachingTrainer`).

enum Step { WAIT_STILL, TURN, TURNED, EXCLAIM, NOTICED, REVEAL, REVEALED, PAUSE, WALK, WALKED, BESIDE, LOOK_BACK, LOOKED_BACK, DONE }

const NOTICE_FRAMES: int = 37 ## The mark over the head comes and goes.
const PAUSE_FRAMES: int = 30
const BESIDE_FRAMES: int = 8

var who: Gen4Object
var trainer: int = 0
var way: int = 0
var distance: int = 0
var number: int = 0 ## 1 for the second of a pair.
var started: bool = false ## The script has let them go.
var paired: bool = false ## Two strangers at once, who both turn the player round.
var _step: int = Step.WAIT_STILL
var _wait: int = 0


static func from_sight(seen: Dictionary, index: int, strangers: bool) -> Gen4FieldApproach:
	var out := Gen4FieldApproach.new()
	out.who = seen.object
	out.trainer = Gen4FieldSight.trainer_of(out.who.script_id)
	out.way = seen.way
	out.distance = seen.distance
	out.number = index
	out.paired = strangers
	return out


func done() -> bool:
	return _step == Step.DONE


func step(crowd: Gen4Objects) -> void:
	while _advance(crowd):
		pass


func _go(next: int) -> bool:
	_step = next
	_wait = 0
	return true


func _count(frames: int) -> bool:
	_wait += 1
	return _wait >= frames


func _advance(crowd: Gen4Objects) -> bool: ## Whether another step follows within the frame.
	if _step <= Step.REVEALED:
		return _notice(crowd)
	match _step:
		Step.PAUSE:
			if _count(PAUSE_FRAMES):
				_go(Step.WALK)
		Step.WALK:
			if distance <= 1:
				return _go(Step.BESIDE)
			if who.ready():
				who.order(Gen4ObjectAction.WALK + way)
				_go(Step.WALKED)
		Step.WALKED:
			if who.finished():
				distance -= 1
				return _go(Step.WALK)
		Step.BESIDE:
			if _count(BESIDE_FRAMES):
				return _go(Step.LOOK_BACK)
		Step.LOOK_BACK:
			_turn_player(crowd)
		Step.LOOKED_BACK:
			if crowd.player.finished():
				crowd.player.release()
				_finish(crowd)
	return false


func _notice(crowd: Gen4Objects) -> bool:
	match _step:
		Step.WAIT_STILL:
			who.paused = not who.walking
			if not who.walking and crowd.player.finished():
				return _go(Step.REVEAL if who.disguise >= 0 else Step.TURN)
		Step.TURN:
			if who.ready():
				who.order(Gen4ObjectAction.FACE + way)
				_go(Step.TURNED)
		Step.TURNED:
			if who.finished():
				return _go(Step.EXCLAIM)
		Step.EXCLAIM:
			crowd.notes.append({"kind": "emote", "object": who, "emote": 0})
			_go(Step.NOTICED)
		Step.NOTICED:
			if _count(NOTICE_FRAMES):
				_go(Step.PAUSE)
		Step.REVEAL:
			who.order(Gen4ObjectAction.REVEAL_TRAINER)
			_go(Step.REVEALED)
		Step.REVEALED:
			if who.finished():
				_go(Step.PAUSE)
	return false


func _turn_player(crowd: Gen4Objects) -> void:
	var player: Gen4Object = crowd.player
	var back: int = Gen4Object.way_between(player.tile, who.tile)
	if player.facing == back or number != 0 and not paired:
		_finish(crowd)
	elif player.ready():
		player.way_locked = false
		player.order(Gen4ObjectAction.FACE + back)
		_go(Step.LOOKED_BACK)


func _finish(crowd: Gen4Objects) -> void:
	who.release()
	crowd.set_movement(who, 0)
	_go(Step.DONE)
