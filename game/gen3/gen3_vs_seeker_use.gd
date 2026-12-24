class_name Gen3VsSeekerUse
extends RefCounted # `Task_VsSeeker_0` and `FldEff_UseVsSeeker`: the player holds the seeker up, it rings twice, and those around answer.

enum Phase { READY, LOWER, STAND, ASK, WAIT }

const RIDING_GRAPHICS: Array[int] = [6, 13] # `sPlayerAvatarVsSeekerBikeGfxIds`.
const POSE: int = 0x45 # `MOVEMENT_ACTION_START_ANIM_IN_DIRECTION`.
const RINGS: Array[int] = [31, 42] # The frames of the task its two sounds are on.

var _actions: Gen3FieldActions
var _host: Gen3ScriptHost
var _seeker: Gen3VsSeeker
var _phase: Phase = Phase.READY
var _clock: int = 0
var _reply: Gen3VsSeeker.Reply = Gen3VsSeeker.Reply.NOBODY


func _init(actions: Gen3FieldActions) -> void:
	_actions = actions
	_host = actions.host
	_seeker = _host.rematches as Gen3VsSeeker


func start() -> void:
	if _seeker.steps_left() > 0:
		_host.services.strings[0] = str(_seeker.steps_left())
		_actions.say("seeker_battery")
		return
	if not _seeker.anybody_near():
		_actions.say("seeker_nobody")
		return
	_host.freeze_for_menu()
	_host.objects.events.controls_locked = true
	_host.avatar.prevent_step = true
	_actions.field.scene = func(requests: Array) -> bool: return _step(requests)


func _step(requests: Array) -> bool:
	_clock += 1
	if _clock in RINGS and _phase < Phase.WAIT:
		requests.append({"kind": "sound", "name": "contest_mons_turn"})
	var player: Gen3ObjectEvents.ObjectEvent = _host.avatar.object()
	match _phase:
		Phase.READY:
			if not Gen3ObjectEvents.movement_overridden(player) or Gen3ObjectEvents.clear_held_movement_if_finished(player) != 0:
				_hold_up(player)
		Phase.LOWER:
			if Gen3ObjectEvents.clear_held_movement_if_finished(player) != 0:
				_host.objects.set_graphics_id(player, _host.avatar.graphics_by_current_state())
				_host.objects.set_held_movement(player, _host.avatar.action(&"face", player.facing))
				_phase = Phase.STAND
		Phase.STAND:
			if Gen3ObjectEvents.clear_held_movement_if_finished(player) != 0:
				_host.avatar.prevent_step = false
				_phase = Phase.ASK
		Phase.ASK: _ask(requests)
		Phase.WAIT: return _answered()
	return false


func _hold_up(player: Gen3ObjectEvents.ObjectEvent) -> void: # `StartPlayerAvatarVsSeekerAnim`.
	var avatar: Gen3PlayerAvatar = _host.avatar
	var riding: bool = avatar.flags & Gen3FieldActions.RIDING != 0
	_host.objects.set_graphics_id(player, RIDING_GRAPHICS[avatar.gender] if riding else avatar.graphics_for(Gen3PlayerAvatar.State.VS_SEEKER))
	player.anim.start(0)
	_host.objects.set_held_movement(player, POSE)
	_phase = Phase.LOWER


func _ask(requests: Array) -> void:
	_reply = _seeker.ask_around()
	if _reply == Gen3VsSeeker.Reply.REMATCHES:
		requests.append({"kind": "sound", "name": "pin"})
	var rows: Dictionary = _seeker.movements.duplicate()
	rows[_host.avatar.object_id] = PackedByteArray(Gen3VsSeeker.PAUSE)
	_host.move_slots(rows)
	_phase = Phase.WAIT


func _answered() -> bool: # Until the player's three pauses are over.
	if not _host.movement_finished(Gen3ObjectEvents.LOCALID_PLAYER, Vector2i.ZERO):
		return false
	if _reply == Gen3VsSeeker.Reply.NOBODY:
		_actions.say("seeker_not_ready")
		return false
	if _reply == Gen3VsSeeker.Reply.REMATCHES:
		_seeker.raise_hands()
	_host.unfreeze_field()
	return true
