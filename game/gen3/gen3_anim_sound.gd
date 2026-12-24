class_name Gen3AnimSound
extends Gen3AnimMotion # Sound tasks, as `battle_anim_*.c` writes them.

const CRY_MODE_ECHO_END: int = 6
const CRY_MODE_ECHO_START: int = 4
const CRY_MODE_GROWL_1: int = 9
const CRY_MODE_GROWL_2: int = 10
const CRY_MODE_HIGH_PITCH: int = 3
const CRY_MODE_ROAR_1: int = 7
const CRY_MODE_ROAR_2: int = 8
const SPECIES_NONE: int = 0


func sound_task_fire_blast(task_id: int) -> void: # `SoundTask_FireBlast`
	tasks[task_id].data[0] = vm.args[0]
	tasks[task_id].data[1] = vm.args[1]
	var pan1: int = battle_anim_adjust_panning(SOUND_PAN_ATTACKER)
	var pan2: int = battle_anim_adjust_panning(SOUND_PAN_TARGET)
	var pan_increment: int = calculate_pan_increment(pan1, pan2, 2)
	tasks[task_id].data[2] = pan1
	tasks[task_id].data[3] = pan2
	tasks[task_id].data[4] = pan_increment
	tasks[task_id].data[10] = 10
	tasks[task_id].run = sound_task_fire_blast_step1


func sound_task_fire_blast_step1(task_id: int) -> void: # `SoundTask_FireBlast_Step1`
	var pan: int = tasks[task_id].data[2]
	var pan_increment: int = tasks[task_id].data[4]
	tasks[task_id].data[11] += 1
	if tasks[task_id].data[11] == 111:
		tasks[task_id].data[10] = 5
		tasks[task_id].data[11] = 0
		tasks[task_id].run = sound_task_fire_blast_step2
	else:
		tasks[task_id].data[10] += 1
		if tasks[task_id].data[10] == 11:
			tasks[task_id].data[10] = 0
			play(tasks[task_id].data[0], pan)
		pan += pan_increment
		tasks[task_id].data[2] = keep_pan_in_range(pan, pan_increment)


func sound_task_fire_blast_step2(task_id: int) -> void: # `SoundTask_FireBlast_Step2`
	tasks[task_id].data[10] += 1
	if tasks[task_id].data[10] == 6:
		tasks[task_id].data[10] = 0
		var pan: int = battle_anim_adjust_panning(SOUND_PAN_TARGET)
		play(tasks[task_id].data[1], pan)
		tasks[task_id].data[11] += 1
		if tasks[task_id].data[11] == 2:
			destroy_anim_sound_task(task_id)


func sound_task_loop_se_adjust_panning(task_id: int) -> void: # `SoundTask_LoopSEAdjustPanning`
	var song_id: int = vm.args[0] & 0xFFFF
	var target_pan: int = vm.args[2]
	var pan_increment: int = vm.args[3]
	var r10: int = vm.args[4] & 0xFF
	var r7: int = vm.args[5] & 0xFF
	var r9: int = vm.args[6] & 0xFF
	var source_pan: int = battle_anim_adjust_panning(vm.args[1])
	target_pan = battle_anim_adjust_panning(target_pan)
	pan_increment = calculate_pan_increment(source_pan, target_pan, pan_increment)
	tasks[task_id].data[0] = s16(song_id)
	tasks[task_id].data[1] = source_pan
	tasks[task_id].data[2] = target_pan
	tasks[task_id].data[3] = pan_increment
	tasks[task_id].data[4] = r10
	tasks[task_id].data[5] = r7
	tasks[task_id].data[6] = r9
	tasks[task_id].data[10] = 0
	tasks[task_id].data[11] = source_pan
	tasks[task_id].data[12] = r9
	tasks[task_id].run = sound_task_loop_se_adjust_panning_step
	tasks[task_id].run.call(task_id)


func sound_task_loop_se_adjust_panning_step(task_id: int) -> void: # `SoundTask_LoopSEAdjustPanning_Step`
	tasks[task_id].data[12] += 1
	if tasks[task_id].data[12] - 1 == tasks[task_id].data[6]:
		tasks[task_id].data[12] = 0
		play(tasks[task_id].data[0], tasks[task_id].data[11])
		tasks[task_id].data[4] -= 1
		if tasks[task_id].data[4] == 0:
			destroy_anim_sound_task(task_id)
			return
	tasks[task_id].data[10] += 1
	if tasks[task_id].data[10] - 1 == tasks[task_id].data[5]:
		tasks[task_id].data[10] = 0
		var d_pan: int = tasks[task_id].data[3] & 0xFFFF
		var old_pan: int = tasks[task_id].data[11] & 0xFFFF
		tasks[task_id].data[11] = s16(d_pan + old_pan)
		tasks[task_id].data[11] = keep_pan_in_range(tasks[task_id].data[11], old_pan)


func sound_task_play_cry_high_pitch(task_id: int) -> void: # `SoundTask_PlayCryHighPitch`
	var battler: int = _cry_battler()
	if battler >= 0:
		play_cry(vm.own_species(battler), battle_anim_adjust_panning(SOUND_PAN_ATTACKER), CRY_MODE_HIGH_PITCH)
	destroy_anim_visual_task(task_id)


func sound_task_play_attacker_cry(task_id: int) -> void: # Ruby's `sub_812B2B8`.
	var species: int = vm.own_species(vm.attacker)
	if species != 0:
		play_cry(species, battle_anim_adjust_panning(SOUND_PAN_ATTACKER), CRY_MODE_ECHO_START)
	destroy_anim_visual_task(task_id)


func _cry_battler() -> int: # The battler a sound task's first argument names, or -1 for one that is not to be heard.
	if is_contest() and vm.args[0] != ANIM_ATTACKER:
		return -1
	var battler: int = (vm.attacker if vm.args[0] & 1 == 0 else vm.target) ^ (0 if vm.args[0] < 2 else 2)
	return -1 if vm.args[0] & 1 == 1 and not is_battler_sprite_visible(battler) else battler


func sound_task_play_double_cry(task_id: int) -> void: # `SoundTask_PlayDoubleCry`
	var battler: int = _cry_battler()
	if battler < 0:
		destroy_anim_visual_task(task_id)
		return
	var task: Gen3BattleTask = tasks[task_id]
	task.data[0] = vm.args[1]
	task.data[1] = vm.own_species(battler)
	task.data[2] = battle_anim_adjust_panning(SOUND_PAN_ATTACKER)
	play_cry(task.data[1], task.data[2], CRY_MODE_GROWL_1 if vm.args[1] == 255 else CRY_MODE_ROAR_1)
	task.run = sound_task_play_double_cry_step


func sound_task_play_double_cry_step(task_id: int) -> void: # `SoundTask_PlayDoubleCry_Step`
	var species: int = tasks[task_id].data[1] & 0xFFFF
	var pan: int = tasks[task_id].data[2]
	if tasks[task_id].data[9] < 2:
		tasks[task_id].data[9] += 1
	elif tasks[task_id].data[0] == 255:
		if not cry_playing():
			play_cry(species, pan, CRY_MODE_GROWL_2)
			destroy_anim_visual_task(task_id)
	elif not cry_playing():
		play_cry(species, pan, CRY_MODE_ROAR_2)
		destroy_anim_visual_task(task_id)


func sound_task_wait_for_cry(task_id: int) -> void: # `SoundTask_WaitForCry`
	if tasks[task_id].data[9] < 2:
		tasks[task_id].data[9] += 1
	elif not cry_playing():
		destroy_anim_visual_task(task_id)


func sound_task_play_cry_with_echo(task_id: int) -> void: # `SoundTask_PlayCryWithEcho`
	tasks[task_id].data[10] = vm.args[0]
	var pan: int = battle_anim_adjust_panning(SOUND_PAN_ATTACKER)
	var species: int = vm.battler_species[vm.attacker]
	tasks[task_id].data[1] = s16(species)
	tasks[task_id].data[2] = pan
	if species != SPECIES_NONE:
		tasks[task_id].run = sound_task_play_cry_with_echo_step
	else:
		destroy_anim_visual_task(task_id)


func sound_task_play_cry_with_echo_step(task_id: int) -> void: # `SoundTask_PlayCryWithEcho_Step`
	var species: int = tasks[task_id].data[1] & 0xFFFF
	var pan: int = tasks[task_id].data[2]
	match tasks[task_id].data[9]:
		2:
			play_cry_ducked(species, pan, CRY_MODE_ECHO_START)
			tasks[task_id].data[9] += 1
		1, 3, 4:
			tasks[task_id].data[9] += 1
		5:
			if not cry_playing():
				stop_cry()
				tasks[task_id].data[9] += 1
		0:
			stop_cry()
			tasks[task_id].data[9] += 1
		_:
			if tasks[task_id].data[10] == 0:
				play_cry_ducked(species, pan, CRY_MODE_ECHO_END)
			else:
				play_cry(species, pan, CRY_MODE_ECHO_END)
			destroy_anim_visual_task(task_id)


func sound_task_play_se1_with_panning(task_id: int) -> void: # `SoundTask_PlaySE1WithPanning`
	var song_id: int = vm.args[0] & 0xFFFF
	var pan: int = battle_anim_adjust_panning(vm.args[1])
	play(song_id, pan)
	destroy_anim_visual_task(task_id)


func sound_task_play_se2_with_panning(task_id: int) -> void: # `SoundTask_PlaySE2WithPanning`
	var song_id: int = vm.args[0] & 0xFFFF
	var pan: int = battle_anim_adjust_panning(vm.args[1])
	play(song_id, pan)
	destroy_anim_visual_task(task_id)


func sound_task_adjust_panning_var(task_id: int) -> void: # `SoundTask_AdjustPanningVar`
	var target_pan: int = vm.args[1]
	var pan_increment: int = vm.args[2]
	var r9: int = vm.args[3] & 0xFFFF
	var source_pan: int = battle_anim_adjust_panning(vm.args[0])
	target_pan = battle_anim_adjust_panning(target_pan)
	pan_increment = calculate_pan_increment(source_pan, target_pan, pan_increment)
	tasks[task_id].data[1] = source_pan
	tasks[task_id].data[2] = target_pan
	tasks[task_id].data[3] = pan_increment
	tasks[task_id].data[5] = s16(r9)
	tasks[task_id].data[10] = 0
	tasks[task_id].data[11] = source_pan
	tasks[task_id].run = sound_task_adjust_panning_var_step
	tasks[task_id].run.call(task_id)


func sound_task_adjust_panning_var_step(task_id: int) -> void: # `SoundTask_AdjustPanningVar_Step`
	var pan_increment: int = tasks[task_id].data[3] & 0xFFFF
	tasks[task_id].data[10] += 1
	if tasks[task_id].data[10] - 1 == tasks[task_id].data[5]:
		tasks[task_id].data[10] = 0
		var old_pan: int = tasks[task_id].data[11] & 0xFFFF
		tasks[task_id].data[11] = s16(pan_increment + old_pan)
		tasks[task_id].data[11] = keep_pan_in_range(tasks[task_id].data[11], old_pan)
	vm.custom_panning = tasks[task_id].data[11] & 0xFF
	if tasks[task_id].data[11] == tasks[task_id].data[2]:
		destroy_anim_visual_task(task_id)
