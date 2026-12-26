class_name Gen4MoveScript
extends RefCounted

## Reads the script of a [Gen4MoveAnimation] (`battle_anim_system.c`), the same words in the three
## families; HeartGold only adds the last three commands.

const COMMANDS: Dictionary = { ## By number: what does it, and how many words follow. The others are single words that do nothing, as do those no script of the cartridges has.
	0: [&"_delay", 1], 1: [&"_wait_for_effects", 0], 2: [&"_begin_loop", 1], 3: [&"_end_loop", 0], 4: [&"_end", 0], 5: [&"_sound_alone", 1], 8: [&"_nothing", 2],
	10: [&"_call_part", 1], 11: [&"_return", 0], 12: [&"_set_number", 2], 13: [&"_jump_by_chance", 2], 14: [&"_nothing", 2], 15: [&"_jump", 1], 16: [&"_change_ground", 2],
	17: [&"_set_ground_number", 2], 18: [&"_restore_ground", 2], 19: [&"_wait_for_ground", 0], 20: [&"_wait_for_field", 0], 21: [&"_nothing", 1], 22: [&"_sound", 2], 23: [&"_pan_sounds", 1],
	24: [&"_moving_sound", 5], 25: [&"_repeated_sound", 4], 26: [&"_late_sound", 3], 29: [&"_wait_for_sounds", 0], 30: [&"_nothing", 3], 31: [&"_mon_behind", 2],
	32: [&"_no_mon_behind", 1], 33: [&"_nothing", 1], 34: [&"_nothing", 3], 35: [&"_nothing", 5], 36: [&"_nothing", 5], 44: [&"_stop_sound", 1], 45: [&"_effect", 0],
	46: [&"_emit", 3], 47: [&"_emit_into", 4], 48: [&"_emit_by_place", 8], 49: [&"_emit_at_friend", 6], 50: [&"_wait_for_emitters", 0], 51: [&"_open_particles", 2], 52: [&"_nothing", 3],
	53: [&"_close_particles", 1], 55: [&"_skip_numbers", 0], 57: [&"_nothing", 1], 58: [&"_copy_mon", 4], 59: [&"_drop_copies", 0], 60: [&"_drop_copy", 1], 61: [&"_nothing", 1],
	62: [&"_see_particles", 2], 63: [&"_nothing", 2], 64: [&"_jump_by_side", 3], 65: [&"_cry", 3], 66: [&"_wait_for_cry", 1], 67: [&"_clear_numbers", 0], 68: [&"_dress", 1], 69: [&"_undress", 1],
	70: [&"_jump_by_weather", 5], 71: [&"_jump_in_contest", 1], 72: [&"_jump_at_friend", 1], 73: [&"_nothing", 8], 74: [&"_nothing", 2], 75: [&"_nothing", 3], 76: [&"_nothing", 2], 77: [&"_nothing", 2],
	78: [&"_sprite_with_effect", 0], 79: [&"_sprite", 8], 80: [&"_drop_sprites", 1], 81: [&"_show_copy", 2], 82: [&"_order_copy", 3], 83: [&"_nothing", 1], 85: [&"_flash", 1], 86: [&"_change_ground", 3],
	87: [&"_nothing", 1],
}
const LAST: int = 87
const NUMBERS: int = 55
const LOOPS: int = 3
const LAST_WAIT: int = 90 ## Steps for the sounds to end.
const WEATHERS: Array[int] = [ ## Rain, sandstorm, sun and hail, in the engine's field conditions.
	Gen4BattleIds.FIELD_CONDITION_RAINING, Gen4BattleIds.FIELD_CONDITION_SANDSTORM, Gen4BattleIds.FIELD_CONDITION_SUNNY, Gen4BattleIds.FIELD_CONDITION_HAILING,
]
const BY_PLACE: Dictionary = {[0, 1]: 0, [1, 0]: 3, [2, 3]: 2, [2, 5]: 0, [3, 2]: 5, [3, 4]: 3, [4, 3]: 0, [4, 5]: 1, [5, 2]: 3, [5, 4]: 4} ## Which of six emitters, by the battler types of both.
const AT_FRIEND: Dictionary = {[2, 4]: 0, [3, 5]: 1, [4, 2]: 1, [5, 3]: 0}

var words: PackedInt32Array
var at: int = 0
var active: bool = false
var _show: Gen4MoveAnimation
var _given: PackedInt32Array ## What follows the command that is being done.
var _start: int = 0 ## Where that begins.
var _wait: int = 0
var _delays: bool = false
var _held: bool = false ## The command is done again on the next step.
var _loops: Array[Vector2i] = [] ## Where one begins, and how often it is still gone through.
var _calls: Array[int] = []
var _ended: bool = false
var _quiet: int = 0


func _init(show: Gen4MoveAnimation, source: PackedInt32Array) -> void:
	_show = show
	words = source
	active = not words.is_empty()


func step() -> void:
	if _delays:
		_delays = _wait != 0
		_wait -= 1
		return
	_held = false
	while active and not _held and not _delays:
		_do()


func _do() -> void:
	var word: int = words[at] if at < words.size() else 4
	if word < 0 or word > LAST:
		push_warning("No move animation has command %d." % word)
		active = false
		return
	var command: Array = COMMANDS.get(word, [&"_nothing", 0])
	var before: int = at
	_start = at + 1
	_given = words.slice(_start, _start + int(command[1]))
	_given.resize(command[1])
	at = _start + int(command[1])
	call(command[0])
	if _held:
		at = before


func numbers(count: int) -> PackedInt32Array: ## `BattleAnimSystem_GetExtraParams`: those that wait in the script for whoever needs them.
	if at + 1 >= words.size() or words[at] != NUMBERS or words[at + 1] != count:
		return PackedInt32Array()
	at += 2 + count
	return words.slice(at - count, at)


func _nothing() -> void:
	pass


func _delay() -> void:
	_wait = _given[0] & 0xFF
	_delays = _wait != 0


func _wait_for_effects() -> void:
	_held = _show.effects > 0


func _wait_for_emitters() -> void:
	_held = _show.particles.busy()


func _wait_for_ground() -> void:
	_held = _show.ground.state != Gen4MoveGround.State.SHOWN


func _wait_for_field() -> void:
	_held = _show.ground.state != Gen4MoveGround.State.IDLE


func _wait_for_cry() -> void:
	_held = _show.view.page.playing(&"cry")
	if not _held:
		_show.view.page.sounds.append({"kind": "stop_cry", "frames": _given[0]})


func _wait_for_sounds() -> void:
	_held = _sounding()


func _sounding() -> bool:
	if _show.sounds > 0:
		_quiet = 0
		return true
	_quiet += 1
	if _quiet <= LAST_WAIT and _show.view.page.playing(&"effect"):
		return true
	_quiet = 0
	return false


func _begin_loop() -> void:
	if _loops.size() < LOOPS:
		_loops.append(Vector2i(at, _given[0]))


func _end_loop() -> void:
	if _loops.is_empty():
		return
	_loops[-1].y -= 1
	if _loops[-1].y == 0:
		_loops.pop_back()
	else:
		at = _loops[-1].x


func _end() -> void:
	if not _ended:
		_ended = true
		_held = true
		return
	_held = _show.effects > 0 or _show.particles.busy() or _sounding()
	active = _held


func _go(number: int) -> void: ## Offsets count from their own word.
	at = _start + number + _given[number]


func _jump() -> void:
	_go(0)


func _call_part() -> void:
	_calls.append(at)
	_go(0)


func _return() -> void:
	if not _calls.is_empty():
		at = _calls.pop_back()


func _jump_by_chance() -> void:
	_go(int(_show.row.get("chance", 0)) & 1)


func _jump_by_side() -> void:
	_go(2 if _show.theirs(_show.attacker if _given[0] == 0 else _show.defender) else 1)


func _jump_by_weather() -> void:
	for index: int in WEATHERS.size():
		if int(_show.row.get("weather", 0)) & WEATHERS[index] != 0:
			_go(index + 1)
			return
	_go(0)


func _jump_in_contest() -> void:
	if _show.view.contest:
		_go(0)


func _jump_at_friend() -> void:
	if _show.theirs(_show.attacker) == _show.theirs(_show.defender):
		_go(0)


func _set_number() -> void:
	if _given[0] < _show.vars.size():
		_show.vars[_given[0]] = _given[1]


func _clear_numbers() -> void:
	_show.vars.fill(0)


func _give(from: int, count: int) -> void: ## The numbers of an effect, the rest nothing.
	_show.vars.fill(0)
	for index: int in mini(count, _show.vars.size()):
		_show.vars[index] = words[from + index]
	at = from + count


func _effect() -> void:
	_give(at + 2, words[at + 1])
	_show.start(words[_start])


func _skip_numbers() -> void:
	at += 1 + words[at]


func _sprite_with_effect() -> void:
	var given: PackedInt32Array = words.slice(at, at + 8)
	_give(at + 9, words[at + 8])
	_show.start_sprite(given[1], _show.add_sprite(given[0], given.slice(2, 6)))


func _sprite() -> void:
	_show.sprites[_given[1]] = _show.add_sprite(_given[0], _given.slice(2, 6))


func _drop_sprites() -> void:
	_show.drop_sprites(_given[0])


func _copy_mon() -> void:
	_show.copy_mon(_show.battler_of(_given[0]), _given[2], _given[1] == 1)


func _drop_copies() -> void:
	_show.drop_sprites(Gen4MoveAnimation.COPIES)


func _drop_copy() -> void:
	_show.drop_copy(_given[0])


func _show_copy() -> void:
	if _show.copies.has(_given[0]):
		_show.copies[_given[0]].away = _given[1] == 0


func _order_copy() -> void:
	_show.order_copy(_given[0], _given[2])


func _mon_behind() -> void:
	_show.ground.show_mon(_show.mon(_show.battler_of(_given[0])), _given[1] == 1)


func _no_mon_behind() -> void:
	_show.ground.clear_over()


func _change_ground() -> void:
	_show.ground.change(_given[0], _given[1], _show.vars.duplicate())


func _restore_ground() -> void:
	_show.ground.restore(_given[1], _show.vars.duplicate())


func _set_ground_number() -> void: ## Its last number sets X too, on the cartridge.
	match _given[0]:
		0:
			_show.ground.pace.x = _given[1]
		1:
			_show.ground.pace.y = _given[1]
		2, 3:
			_show.ground.offset.x = _given[1]


func _open_particles() -> void:
	_show.particles.open(_given[0], _given[1])
	_wait = 2
	_delays = true


func _close_particles() -> void:
	_show.particles.close(_given[0])


func _see_particles() -> void:
	_show.particles.see(_given[0], _given[1])


func _emit() -> void:
	_show.particles.emit(_given[0], 0, _given[1], _given[2])


func _emit_into() -> void:
	_show.particles.emit(_given[0], _given[1], _given[2], _given[3])


func _emit_by_place() -> void:
	_show.particles.emit(_given[0], 0, _given[1 + int(BY_PLACE.get(_show.types(), 0))], _given[7])


func _emit_at_friend() -> void:
	_show.particles.emit(_given[0], 0, _given[1 + int(AT_FRIEND.get(_show.types(), 0))], _given[5])


func _dress() -> void:
	_show.dress_battler(_given[0])


func _undress() -> void:
	_show.undress_battler()


func _flash() -> void:
	_show.flash(_given[0])


func _sound_alone() -> void:
	_show.play_sound(_given[0], 0)


func _sound() -> void:
	_show.play_sound(_given[0], _show.pan(_given[1]))


func _pan_sounds() -> void:
	_show.view.page.sounds.append({"kind": "pan_sounds", "pan": _show.pan(_given[0])})


func _stop_sound() -> void:
	_show.view.page.sounds.append({"kind": "stop_sound", "id": _given[0]})


func _moving_sound() -> void:
	_show.move_sound(_given[0], _show.pan(_given[1]), _show.pan(_given[2]), absi(_given[3]), _given[4])


func _repeated_sound() -> void:
	_show.repeat_sound(_given[0], _show.pan(_given[1]), _given[2], _given[3])


func _late_sound() -> void:
	_show.delay_sound(_given[0], _show.pan(_given[1]), _given[2])


func _cry() -> void:
	_show.cry(_given[0], _show.pan(_given[1]), _given[2])
