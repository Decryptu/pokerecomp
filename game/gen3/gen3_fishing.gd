class_name Gen3Fishing
extends RefCounted

enum Text { ADVICE, ON_HOOK, NO_BITE, GOT_AWAY, BITE }
enum Phase { INIT, CAST, START_ROUND, DOTS, BITE, REEL, CHECK_ROUNDS, HOOKED, MISSED, RESULT, ENCOUNTER, DONE }

const RODS: Array[StringName] = [&"old_rod", &"good_rod", &"super_rod"]
const ITEM_OLD_ROD: int = 262
const MAX_MIN_ROUNDS: Array[int] = [1, 3, 6]
const REEL_TIMEOUT: Array[int] = [36, 33, 30]
const EXTRA_ROUND_CHANCE: Array[int] = [0, 10, 30]

var phase: int = Phase.INIT
var landed: bool = false
var rod: StringName:
	get:
		return RODS[_rod]
var _avatar: Gen3PlayerAvatar
var _wild: Gen3WildEncounter
var _map: Vector2i
var _text: Array
var _rod: int
var _can_cast: bool
var _original_graphics: int
var _sprite_active: bool = false
var _frames: int = 0
var _rounds: int = 0
var _min_rounds: int = 0
var _dots: int = 0
var _dots_required: int = 0


func _init(avatar: Gen3PlayerAvatar, wild: Gen3WildEncounter, item: int, placeholders: Dictionary) -> void:
	_avatar = avatar
	_wild = wild
	_rod = item - ITEM_OLD_ROD
	var camera: Gen3FieldCamera = avatar.objects.camera
	_map = Vector2i(camera.group, camera.number)
	_text = camera.data.world_fishing_text().duplicate()
	if not _text.is_empty():
		_text[Text.ADVICE] = Gen3Text.expand_placeholders(_text[Text.ADVICE], placeholders)
	_can_cast = avatar.can_fish()


func step(pressed_a: bool, printing: bool) -> Dictionary:
	if _sprite_active:
		_align_sprite()
	match phase:
		Phase.INIT: return _start()
		Phase.CAST:
			_frames += 1
			if _frames == 60:
				phase = Phase.START_ROUND
		Phase.START_ROUND:
			_frames = 0
			_dots = 0
			_dots_required = mini(10, _random() % 10 + (4 if _rounds == 0 else 1))
			phase = Phase.DOTS
			var request: Dictionary = _step_dots(pressed_a)
			return _show_dots() if request.is_empty() else request
		Phase.DOTS: return _step_dots(pressed_a)
		Phase.BITE: return _check_bite()
		Phase.REEL: _step_reel(pressed_a)
		Phase.CHECK_ROUNDS: _check_rounds()
		Phase.HOOKED:
			landed = true
			phase = Phase.RESULT
			return _message(Text.ON_HOOK)
		Phase.MISSED: return _miss(Text.GOT_AWAY)
		Phase.RESULT: return _step_result(printing)
		Phase.ENCOUNTER: phase = Phase.DONE
	return {}


func _start() -> Dictionary:
	if not _can_cast:
		phase = Phase.RESULT
		return _message(Text.ADVICE)
	var player: Gen3ObjectEvents.ObjectEvent = _avatar.object()
	_original_graphics = player.graphics_id
	_avatar.prevent_step = true
	Gen3ObjectEvents.clear_held_movement(player)
	_avatar.objects.set_graphics_id(player, _avatar.graphics_for(Gen3PlayerAvatar.State.FISHING))
	player.anim.paused = false
	player.anim.start(player.facing - 1)
	_sprite_active = true
	_min_rounds = 1 + _random() % MAX_MIN_ROUNDS[_rod]
	phase = Phase.CAST
	return {}


func _step_dots(pressed_a: bool) -> Dictionary: # FRLG's Fishing5 has no early-reel branch.
	if pressed_a and not _avatar.frlg:
		return _miss(Text.NO_BITE if _rounds == 0 else Text.GOT_AWAY)
	_frames += 1
	if _frames < 20:
		return {}
	_frames = 0
	if _dots < _dots_required:
		_dots += 1
		return _show_dots()
	phase = Phase.BITE if _rounds == 0 else Phase.REEL
	_rounds += 1
	return {}


func _check_bite() -> Dictionary:
	if not _wild.fishing_bite(_map, rod):
		return _miss(Text.NO_BITE)
	var player: Gen3ObjectEvents.ObjectEvent = _avatar.object()
	player.anim.start(8 + player.facing - 1)
	phase = Phase.HOOKED if _avatar.frlg else Phase.REEL
	return {} if _avatar.frlg else _show_dots(true)


func _step_reel(pressed_a: bool) -> void:
	_frames += 1
	if _frames >= REEL_TIMEOUT[_rod]:
		phase = Phase.MISSED
	elif pressed_a:
		phase = Phase.CHECK_ROUNDS


func _check_rounds() -> void:
	var more: bool = _rounds < _min_rounds or (_rounds == 1 and _random() % 100 < EXTRA_ROUND_CHANCE[_rod])
	phase = Phase.START_ROUND if more else Phase.HOOKED


func _miss(dialogue: int) -> Dictionary:
	var player: Gen3ObjectEvents.ObjectEvent = _avatar.object()
	player.anim.start(4 + player.facing - 1)
	phase = Phase.RESULT
	return _message(dialogue)


func _step_result(printing: bool) -> Dictionary:
	if _sprite_active and (landed and not printing or not landed and _rod_put_away()):
		_restore_sprite()
	if printing or _sprite_active:
		return {}
	phase = Phase.ENCOUNTER if landed else Phase.DONE
	return {"kind": "close_message"}


func _rod_put_away() -> bool:
	var anim: Gen3SpriteAnim = _avatar.object().anim
	return anim.ended or anim.anim_num >= anim.anims.size()


func _restore_sprite() -> void:
	var player: Gen3ObjectEvents.ObjectEvent = _avatar.object()
	_avatar.objects.set_graphics_id(player, _original_graphics)
	player.anim.start(player.facing - 1)
	player.x2 = 0
	player.jump_y = 0
	player.field_effect_sprite.erase("player_offset")
	_avatar.prevent_step = false
	_sprite_active = false


func _align_sprite() -> void: # AlignFishingAnimationFrames uses the current rod image for pos2.
	var player: Gen3ObjectEvents.ObjectEvent = _avatar.object()
	var frame: int = player.anim.image
	player.x2 = Gen3FieldCamera.DIRECTIONS[player.facing].x * 8 if frame in [1, 2, 3] else 0
	player.jump_y = -8 if frame == 5 else (8 if frame in [10, 11] else 0)
	if _avatar.flags & Gen3PlayerAvatar.Flag.SURFING and not player.field_effect_sprite.is_empty():
		player.field_effect_sprite["player_offset"] = player.jump_y


func _show_dots(bite: bool = false) -> Dictionary:
	var text: String = ""
	for index: int in _dots:
		text += "<SHIFT_RIGHT %d>·" % (index * (12 if _avatar.frlg else 8))
	if bite:
		text += "\n" + String(_text[Text.BITE] if _text.size() > Text.BITE else "")
	return {"kind": "message", "mode": "messageinstant", "color": 3, "text": text}


func _message(index: int) -> Dictionary:
	var color: int = 0 if index == Text.ADVICE and _avatar.frlg else 3
	var text: String = _text[index] if index < _text.size() else ""
	return {"kind": "message", "mode": "message", "color": color, "text": text}


func _random() -> int:
	return _avatar.objects.events.random.next()
