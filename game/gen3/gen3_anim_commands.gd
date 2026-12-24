class_name Gen3AnimCommands
extends RefCounted # `battle_anim.c`'s script commands, for [Gen3AnimVm].

const COMMANDS: Array[StringName] = [
	&"_load_gfx", &"_unload_gfx", &"_create_sprite", &"_create_task", &"_delay", &"_wait_for_visuals", &"_nothing", &"_nothing", &"_end", &"_play", &"_mon_bg", &"_clear_mon_bg",
	&"_set_alpha", &"_blend_off", &"_call", &"_return", &"_set_arg", &"_fork", &"_jump_if_turn", &"_goto", &"_fade_to_bg", &"_restore_bg", &"_wait_fade_out", &"_wait_fade_in", &"_change_bg",
	&"_play_panned", &"_set_pan", &"_pan", &"_loop_sound", &"_play_later", &"_set_blend", &"_create_sound_task", &"_wait_sound", &"_jump_if_arg", &"_mon_bg_static", &"_clear_mon_bg_static",
	&"_skip_contest", &"_fade_to_bg_by_side", &"_pan_exact", &"_pan_exact", &"_split_priority", &"_split_priority_all", &"_split_priority_foes", &"_hide", &"_show", &"_team_back", &"_team_forward",
	&"_stop_sound",
]
const FADE_TARGETS: int = 0xE8 # Darkens background 3 and the backdrop.
const SOUND_PATIENCE: int = 90
const COMMAND_LIMIT: int = 400 # In one frame: a script that jumps in a ring gives the frame back.
const MON_BG_PRIORITY: int = 10
const BACK_PRIORITY: int = 5
const NOT_FADING: int = 0
const FADING: int = 1
const FADED: int = 2

var vm: Gen3AnimVm
var bytes := PackedByteArray()
var base: int = 0
var at: int = 0
var wait: int = 0 # `sAnimFramesToWait`.
var fade_state: int = NOT_FADING # `sAnimBackgroundFadeState`.
var mon_tasks: Array[int] = [Gen3BattleTask.NONE, Gen3BattleTask.NONE] # `sMonAnimTaskIdArray`.
var _back: int = 0
var _sound_wait: int = 0
var _loaded: Dictionary = {} # `sAnimSpriteIndexArray`.
var _ended: bool = false


func _init(player: Gen3AnimVm) -> void:
	vm = player
	if vm.assets.has("scripts"):
		bytes = vm.assets.bytes("scripts")
		base = vm.assets.base("scripts")


func close() -> void:
	vm = null


func script_start(kind: StringName, index: int, game: int) -> int: # Where a script lies in [member bytes], or -1.
	var row: Array = Gen3BattleAnimAssets.SCRIPTS[kind]
	var entry: int = int(row[game]) + index * 4 - base
	if index >= int(row[5]) or entry < 0 or entry + 4 > bytes.size():
		return -1
	return _inside(bytes.decode_u32(entry))


func _inside(pointer: int) -> int:
	var place: int = (pointer & 0x1FFFFFF) - base
	return place if pointer >> 25 == 4 and place >= 0 and place < bytes.size() else -1


func begin(start: int) -> void:
	reset()
	at = start


func reset() -> void:
	at = 0
	wait = 0
	fade_state = NOT_FADING
	mon_tasks = [Gen3BattleTask.NONE, Gen3BattleTask.NONE]
	_back = 0
	_sound_wait = 0
	for tag: int in _loaded:
		vm.free_gfx(tag)
	_loaded.clear()


func frame() -> void: # `WaitAnimFrameCount`, then `RunAnimScriptCommand`.
	if wait > 0:
		wait -= 1
		return
	wait = 0
	_ended = false
	for _command: int in COMMAND_LIMIT:
		_step()
		if wait != 0 or _ended:
			return


func _step() -> void:
	var command: int = _u8(0)
	if at < 0 or at >= bytes.size() or command >= COMMANDS.size():
		vm.missing["command %d" % command] = int(vm.missing.get("command %d" % command, 0)) + 1
		vm.give_up()
		_ended = true
		return
	call(COMMANDS[command])


func _u8(offset: int) -> int:
	return bytes[at + offset] if at >= 0 and at + offset < bytes.size() else 0


func _s8(offset: int) -> int:
	return (_u8(offset) ^ 0x80) - 0x80


func _u16(offset: int) -> int:
	return _u8(offset) | _u8(offset + 1) << 8


func _pointer(offset: int) -> int:
	return _u16(offset) | _u16(offset + 2) << 16


func _nothing() -> void:
	at += 1


func _skip_contest() -> void: # `jumpifcontest`.
	if vm.scene.mons.contest:
		_jump(1)
	else:
		at += 5


func _library() -> Gen3AnimLibrary:
	return vm.of(&"motion")


func _load_gfx() -> void:
	vm.load_gfx(_u16(1))
	_loaded[_u16(1)] = true
	at += 3
	wait = 1


func _unload_gfx() -> void:
	vm.free_gfx(_u16(1))
	_loaded.erase(_u16(1))
	at += 3


func _read_args(count: int, offset: int) -> void:
	for index: int in count:
		if index < Gen3AnimVm.ARGUMENTS:
			vm.args[index] = Gen3AnimLibrary.s16(_u16(offset + index * 2))


func _create_sprite() -> void:
	var row: Dictionary = vm.template_at(Gen3Layout.rom_offset(_pointer(1)))
	var place: int = _u8(5)
	var count: int = _u8(6)
	_read_args(count, 7)
	at += 7 + count * 2
	if row.is_empty():
		return
	var battler: int = vm.target if place & 0x80 != 0 else vm.attacker
	place &= 0x7F
	var library: Gen3AnimLibrary = _library()
	var subpriority: int = maxi(library.get_battler_sprite_subpriority(battler) + (place - 64 if place >= 64 else -place), 3)
	vm.visual_tasks += 1
	if library.create_sprite_and_animate(row, vm.scene.mons.coord(vm.target, Gen3AnimLibrary.COORD_X_2), vm.scene.mons.coord(vm.target, Gen3AnimLibrary.COORD_Y_PIC_OFFSET), subpriority) >= Gen3BattleStage.MAX_SPRITES:
		vm.visual_tasks -= 1


func _create_task() -> void:
	var run: Callable = vm.resolve(Gen3Layout.rom_offset(_pointer(1)) & ~1)
	var priority: int = _u8(5)
	var count: int = _u8(6)
	_read_args(count, 7)
	at += 7 + count * 2
	if run.is_valid():
		vm.visual_tasks += 1
		_start(run, priority, false)


func _create_sound_task() -> void:
	var run: Callable = vm.resolve(Gen3Layout.rom_offset(_pointer(1)) & ~1)
	var count: int = _u8(5)
	_read_args(count, 6)
	at += 6 + count * 2
	if run.is_valid():
		vm.sound_tasks += 1
		_start(run, 1, true)


func _start(run: Callable, priority: int, heard: bool) -> void: # The task's first run is at once.
	var id: int = vm.scene.stage.create_task(run, priority)
	if id < Gen3BattleStage.MAX_TASKS:
		run.call(id)
	elif heard:
		vm.sound_tasks -= 1
	else:
		vm.visual_tasks -= 1


func _delay() -> void:
	wait = _u8(1) if _u8(1) != 0 else -1
	at += 2


func _wait_for_visuals() -> void:
	if vm.visual_tasks <= 0:
		at += 1
	else:
		wait = 1


func _busy() -> bool:
	return vm.visual_tasks > 0 or vm.sound_tasks > 0 or mon_tasks[0] != Gen3BattleTask.NONE or mon_tasks[1] != Gen3BattleTask.NONE


func _end() -> void:
	if _busy():
		_sound_wait = 0
		wait = 1
		return
	if _still_heard():
		return
	reset()
	_ended = true
	vm.complete()


func _still_heard() -> bool: # `IsSEPlaying`, for ninety frames at most.
	if vm.effect_left > 0:
		_sound_wait += 1
		if _sound_wait <= SOUND_PATIENCE:
			wait = 1
			return true
	_sound_wait = 0
	return false


func _wait_sound() -> void:
	if vm.sound_tasks > 0:
		_sound_wait = 0
		wait = 1
	elif not _still_heard():
		at += 1


func _stop_sound() -> void:
	vm.effect_left = 0
	vm.scene.sounds.append({"kind": "stop", "id": 0})
	at += 1


func _play() -> void:
	_library().play(_u16(1))
	at += 3


func _play_panned() -> void:
	_library().play(_u16(1), _library().battle_anim_adjust_panning(_s8(3)))
	at += 4


func _set_pan() -> void:
	at += 2


func _pan() -> void:
	var library: Gen3AnimLibrary = _library()
	var from: int = library.battle_anim_adjust_panning(_s8(3))
	var to: int = library.battle_anim_adjust_panning(_s8(4))
	_sweep(from, to, library.calculate_pan_increment(from, to, _s8(5)))


func _pan_exact() -> void:
	_sweep(_s8(3), _s8(4), _s8(5))


func _sweep(from: int, to: int, step: int) -> void: # `Task_PanFromInitialToTarget`, whose place alone is kept: a sound's pan is what it started with.
	var frames: int = _u8(6)
	_library().play(_u16(1), from)
	at += 7
	var state: Array[int] = [0, from]
	vm.sound_tasks += 1
	_sound_task(func(id: int) -> void:
		state[0] += 1
		if state[0] <= frames:
			return
		state[0] = 0
		state[1] += step
		if step == 0 or (state[1] >= to if from < to else state[1] <= to):
			_library().destroy_anim_sound_task(id))


func _loop_sound() -> void: # `Task_LoopAndPlaySE`.
	var number: int = _u16(1)
	var pan: int = _library().battle_anim_adjust_panning(_s8(3))
	var frames: int = _u8(4)
	var state: Array[int] = [frames, maxi(_u8(5), 1)]
	at += 6
	vm.sound_tasks += 1
	_sound_task(func(id: int) -> void:
		state[0] += 1
		if state[0] <= frames:
			return
		state[0] = 0
		state[1] -= 1
		_library().play(number, pan)
		if state[1] == 0:
			_library().destroy_anim_sound_task(id), true)


func _play_later() -> void: # `Task_WaitAndPlaySE`.
	var number: int = _u16(1)
	var pan: int = _library().battle_anim_adjust_panning(_s8(3))
	var state: Array[int] = [_u8(4)]
	at += 5
	vm.sound_tasks += 1
	_sound_task(func(id: int) -> void:
		state[0] -= 1
		if state[0] < 0:
			_library().play(number, pan)
			_library().destroy_anim_sound_task(id))


func _sound_task(run: Callable, now: bool = false) -> void:
	var id: int = vm.scene.stage.create_task(run, 1)
	if id >= Gen3BattleStage.MAX_TASKS:
		vm.sound_tasks -= 1
	elif now:
		run.call(id)


func _set_alpha() -> void:
	vm.scene.stage.set_blend(0, Gen3BattleStage.ALPHA)
	vm.scene.stage.set_alpha(_u8(1), _u8(2))
	at += 3


func _set_blend() -> void:
	_library().set_reg(Gen3AnimLibrary.BLDCNT, _u16(1))
	at += 3


func _blend_off() -> void:
	vm.scene.stage.reset_blend()
	at += 1


func _jump(offset: int) -> void:
	at = _inside(_pointer(offset))


func _goto() -> void:
	_jump(1)


func _call() -> void:
	_back = at + 5
	_jump(1)


func _return() -> void:
	at = _back


func _fork() -> void: # `choosetwoturnanim`.
	_jump(5 if vm.turn & 1 != 0 else 1)


func _jump_if_turn() -> void:
	if _u8(1) == vm.turn:
		_jump(2)
	else:
		at += 6


func _jump_if_arg() -> void:
	if vm.args[_u8(1) & 7] == Gen3AnimLibrary.s16(_u16(2)):
		_jump(4)
	else:
		at += 8


func _set_arg() -> void:
	vm.args[_u8(1) & 7] = Gen3AnimLibrary.s16(_u16(2))
	at += 4


func _battler(argument: int) -> int: # Attacker, target and their partners.
	return vm.attacker if argument & 1 == 0 else vm.target


func on_second(battler: int) -> bool: # Whose picture goes to background 2 and not 1.
	return vm.scene.mons.bg_rank(battler) == 2


func _mon_bg() -> void:
	var battler: int = _battler(_u8(1))
	for partner: int in 2:
		var shown: int = battler ^ partner * 2
		if _library().is_battler_sprite_visible(shown):
			_library().move_battler_sprite_to_bg(shown, on_second(shown), false)
			vm.visual_tasks += 1
			if vm.scene.stage.create_task(_begin_mon_bg.bind(shown, partner), MON_BG_PRIORITY) >= Gen3BattleStage.MAX_TASKS:
				vm.visual_tasks -= 1
	at += 2
	wait = 1


func _begin_mon_bg(id: int, battler: int, partner: int) -> void: # `Task_InitUpdateMonBg`.
	var sprite: Gen3BattleSprite = vm.scene.mons.sprite(battler)
	sprite.invisible = true
	var layer: Gen3BattleLayer = vm.scene.stage.layers[2 if on_second(battler) else 1]
	var start := Vector2i(sprite.x + sprite.x2 + layer.x, sprite.y + sprite.y2 + layer.y)
	var task: int = vm.scene.stage.create_task(_follow_mon.bind(battler, start), MON_BG_PRIORITY)
	mon_tasks[partner] = task if task < Gen3BattleStage.MAX_TASKS else Gen3BattleTask.NONE
	_library().destroy_anim_visual_task(id)


func _follow_mon(_id: int, battler: int, start: Vector2i) -> void: # `Task_UpdateMonBg`.
	var sprite: Gen3BattleSprite = vm.scene.mons.sprite(battler)
	var bg: int = 2 if on_second(battler) else 1
	vm.scene.stage.layers[bg].x = start.x - sprite.x - sprite.x2
	vm.scene.stage.layers[bg].y = start.y - sprite.y - sprite.y2
	_library().show_faded_bank(Gen3Palette.OBJ_OFFSET + battler * 16, _library().get_battle_anim_bg_data(bg).z * 16)


func _clear_mon_bg() -> void:
	var battler: int = _battler(_u8(1))
	if mon_tasks[0] != Gen3BattleTask.NONE:
		vm.scene.mons.sprite(battler).invisible = false
	var both: bool = mon_tasks[1] != Gen3BattleTask.NONE
	if both:
		vm.scene.mons.sprite(battler ^ 2).invisible = false
	at += 2
	_second_run(func() -> void:
		for partner: int in 2:
			if mon_tasks[partner] != Gen3BattleTask.NONE and (partner == 0 or both):
				_library().reset_battle_anim_bg(on_second(battler ^ partner * 2))
				vm.scene.stage.destroy_task(mon_tasks[partner])
				mon_tasks[partner] = Gen3BattleTask.NONE)


func _second_run(run: Callable) -> void: # `Task_ClearMonBg` waits out the frame it is made in.
	var runs: Array[int] = [0]
	var id: int = vm.scene.stage.create_task(func(task: int) -> void:
		runs[0] += 1
		if runs[0] != 1:
			run.call()
			vm.scene.stage.destroy_task(task), BACK_PRIORITY)
	if id >= Gen3BattleStage.MAX_TASKS:
		run.call()


func _mon_bg_static() -> void:
	var battler: int = _battler(_u8(1))
	for shown: int in [battler, battler ^ 2]:
		if _library().is_battler_sprite_visible(shown):
			_library().move_battler_sprite_to_bg(shown, on_second(shown), false)
	at += 2


func _clear_mon_bg_static() -> void:
	var battler: int = _battler(_u8(1))
	var shown: Array[int] = []
	for each: int in [battler, battler ^ 2]:
		if _library().is_battler_sprite_visible(each):
			vm.scene.mons.sprite(each).invisible = false
			shown.append(each)
	at += 2
	_second_run(func() -> void:
		for each: int in shown:
			_library().reset_battle_anim_bg(on_second(each)))


func _fade_to_bg() -> void:
	_fade_to(_u8(1))
	at += 2


func _fade_to_bg_by_side() -> void:
	_fade_to(_u8(3) if vm.scene.mons.contest else (_u8(2) if vm.target & 1 == 0 else _u8(1)))
	at += 4


func _restore_bg() -> void:
	_fade_to(-1)
	at += 1


func _fade_to(index: int) -> void: # `Task_FadeToBg`.
	fade_state = FADING
	var state: Array[int] = [0]
	var id: int = vm.scene.stage.create_task(func(task: int) -> void:
		var fade: Gen3AnimFade = vm.hardware_fade
		if state[0] == 0:
			fade.begin(FADE_TARGETS, 0, 0, 16, false)
		elif _library().fading():
			return
		elif state[0] == 1:
			fade_state = FADED
		elif state[0] == 2:
			_load_bg(index)
			fade.begin(FADE_TARGETS, 0, 16, 0, true)
		else:
			vm.scene.stage.destroy_task(task)
			fade_state = NOT_FADING
		state[0] += 1, BACK_PRIORITY)
	if id >= Gen3BattleStage.MAX_TASKS:
		_load_bg(index)
		fade_state = NOT_FADING


func _load_bg(index: int) -> void: # `LoadMoveBg`, or `LoadDefaultBg` for -1.
	if index < 0:
		vm.scene.load_backdrop()
		return
	var map: PackedByteArray = vm.background(index, "map")
	var layer: Gen3BattleLayer = vm.scene.stage.layers[3]
	var bank: int = _library().get_battle_bg_palette_num()
	if vm.scene.mons.contest: # `RelocateBattleBgPal`, over a single screen.
		map = map.slice(0, 0x800)
		for word: int in range(0, map.size(), 2):
			map.encode_u16(word, map.decode_u16(word) & 0xFFF | bank << 12)
	layer.fill(vm.background(index, "tiles"), map, Vector2i(64, 32) if map.size() > 0x800 else Vector2i(32, 32))
	vm.scene.stage.palette.load(vm.background(index, "palette").slice(0, 32), bank * 16)


func _change_bg() -> void:
	_load_bg(_u8(1))
	at += 2


func _wait_fade_out() -> void:
	_wait_fade(fade_state == FADED or fade_state == NOT_FADING)


func _wait_fade_in() -> void:
	_wait_fade(fade_state == NOT_FADING)


func _wait_fade(done: bool) -> void:
	if done:
		at += 1
	else:
		wait = 1


func _split_priority() -> void:
	if on_second(_battler(int(_u8(1) != 0))):
		_split()
	at += 2


func _split_priority_foes() -> void:
	if (vm.attacker ^ vm.target) & 1 != 0:
		_split_priority()
	else:
		at += 2


func _split_priority_all() -> void:
	_split()
	at += 1


func _split() -> void:
	if vm.scene.mons.contest:
		return
	vm.scene.stage.layers[1].priority = 1
	vm.scene.stage.layers[2].priority = 2


func _hide() -> void:
	_set_invisible(true)


func _show() -> void:
	_set_invisible(false)


func _set_invisible(hidden: bool) -> void:
	var id: int = _library().get_anim_battler_sprite_id(_u8(1))
	if id != Gen3AnimLibrary.SPRITE_NONE:
		vm.scene.stage.sprites[id].invisible = hidden
	at += 2


func _team_sprite() -> Vector2i: # The sprite and its background's rank, where both sides of a move are partners.
	if not vm.scene.is_double() or (vm.attacker ^ vm.target) & 1 != 0:
		return Vector2i(Gen3AnimLibrary.SPRITE_NONE, 0)
	var which: int = int(_u8(1) != 0)
	return Vector2i(_library().get_anim_battler_sprite_id(which), vm.scene.mons.bg_rank(_battler(which)))


func _team_back() -> void:
	var team: Vector2i = _team_sprite()
	if team.x != Gen3AnimLibrary.SPRITE_NONE:
		var sprite: Gen3BattleSprite = vm.scene.stage.sprites[team.x]
		sprite.invisible = false
		if team.y == 2:
			sprite.priority = 3
		_library().reset_battle_anim_bg(team.y != 1)
	at += 2


func _team_forward() -> void:
	var team: Vector2i = _team_sprite()
	if team.x != Gen3AnimLibrary.SPRITE_NONE and team.y == 2:
		vm.scene.stage.sprites[team.x].priority = 2
	at += 2
