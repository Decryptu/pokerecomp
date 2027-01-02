class_name Gen3AnimScreen
extends Gen3AnimMotion # Palette, background and visibility tasks, as `battle_anim_*.c` writes them.

const BATTLE_ENVIRONMENT_BUILDING: int = 8
const BATTLE_ENVIRONMENT_CAVE: int = 7
const BATTLE_ENVIRONMENT_GRASS: int = 0
const BATTLE_ENVIRONMENT_LONG_GRASS: int = 1
const BATTLE_ENVIRONMENT_MOUNTAIN: int = 6
const BATTLE_ENVIRONMENT_PLAIN: int = 9
const BATTLE_ENVIRONMENT_POND: int = 5
const BATTLE_ENVIRONMENT_SAND: int = 2
const BATTLE_ENVIRONMENT_UNDERWATER: int = 3
const BATTLE_ENVIRONMENT_WATER: int = 4
const SE_M_STAT_DECREASE: int = 245
const SE_M_STAT_INCREASE: int = 239
const STAT_PALETTES: Array[String] = ["Attack", "Defense", "Accuracy", "Speed", "Evasion", "SpAttack", "SpDefense"] # By `STAT_ANIM_PAL_*`.


func anim_task_blend_battle_anim_pal(task_id: int) -> void: # `AnimTask_BlendBattleAnimPal`
	var selected_palettes: int = vm.of(&"impact").unpack_selected_battle_palettes(vm.args[0])
	selected_palettes |= get_battle_mon_sprite_palettes_mask(vm.args[0] >> 7 & 1, vm.args[0] >> 8 & 1, vm.args[0] >> 9 & 1, vm.args[0] >> 10 & 1)
	start_blend_anim_sprite_color(task_id, selected_palettes)


func anim_task_blend_battle_anim_pal_exclude(task_id: int) -> void: # `AnimTask_BlendBattleAnimPalExclude`
	var anim_battlers: Array[int] = [0, 0]
	anim_battlers[1] = 0xFF
	var selected_palettes: int = vm.of(&"impact").unpack_selected_battle_palettes(1)
	match vm.args[0]:
		2:
			selected_palettes = 0
			anim_battlers[0] = vm.attacker
		3:
			selected_palettes = 0
			anim_battlers[0] = vm.target
		ANIM_TARGET:
			anim_battlers[0] = vm.target
		4:
			anim_battlers[0] = vm.attacker
			anim_battlers[1] = vm.target
		5:
			anim_battlers[0] = 0xFF
		6:
			selected_palettes = 0
			anim_battlers[0] = vm.attacker ^ 2
		7:
			selected_palettes = 0
			anim_battlers[0] = vm.target ^ 2
		_:
			anim_battlers[0] = vm.attacker
	for battler: int in 4:
		if battler != anim_battlers[0] and battler != anim_battlers[1] and is_battler_sprite_visible(battler):
			selected_palettes |= 0x10000 << get_sprite_pal_idx_by_battler(battler)
	start_blend_anim_sprite_color(task_id, selected_palettes)


func anim_task_set_camouflage_blend(task_id: int) -> void: # `AnimTask_SetCamouflageBlend`
	var selected_palettes: int = vm.of(&"impact").unpack_selected_battle_palettes(vm.args[0])
	match vm.environment:
		BATTLE_ENVIRONMENT_GRASS:
			vm.args[4] = 0x0B0C
		BATTLE_ENVIRONMENT_LONG_GRASS:
			vm.args[4] = 0x09E0
		BATTLE_ENVIRONMENT_SAND:
			vm.args[4] = 0x2F1E
		BATTLE_ENVIRONMENT_UNDERWATER:
			vm.args[4] = 0x4800
		BATTLE_ENVIRONMENT_WATER:
			vm.args[4] = 0x7ECB
		BATTLE_ENVIRONMENT_POND:
			vm.args[4] = 0x7ECB
		BATTLE_ENVIRONMENT_MOUNTAIN:
			vm.args[4] = 0x2A16
		BATTLE_ENVIRONMENT_CAVE:
			vm.args[4] = 0x0D2E
		BATTLE_ENVIRONMENT_BUILDING:
			vm.args[4] = 0x7FFF
		BATTLE_ENVIRONMENT_PLAIN:
			vm.args[4] = 0x7FFF
	start_blend_anim_sprite_color(task_id, selected_palettes)


func anim_task_blend_particle(task_id: int) -> void: # `AnimTask_BlendParticle`
	var palette_index: int = palette_of_tag(vm.args[0])
	var selected_palettes: int = 1 << palette_index + 16
	start_blend_anim_sprite_color(task_id, selected_palettes)


func start_blend_anim_sprite_color(task_id: int, selected_palettes: int) -> void: # `StartBlendAnimSpriteColor`
	tasks[task_id].data[0] = s16(selected_palettes)
	tasks[task_id].data[1] = s16(selected_palettes >> 16)
	tasks[task_id].data[2] = vm.args[1]
	tasks[task_id].data[3] = vm.args[2]
	tasks[task_id].data[4] = vm.args[3]
	tasks[task_id].data[5] = vm.args[4]
	tasks[task_id].data[10] = vm.args[2]
	tasks[task_id].run = anim_task_blend_sprite_color_step2
	tasks[task_id].run.call(task_id)


func anim_task_blend_sprite_color_step2(task_id: int) -> void: # `AnimTask_BlendSpriteColor_Step2`
	var selected_palettes: int = 0
	var single_palette_offset: int = 0
	if tasks[task_id].data[9] == tasks[task_id].data[2]:
		tasks[task_id].data[9] = 0
		selected_palettes = (tasks[task_id].data[0] | tasks[task_id].data[1] << 16) & 0xFFFFFFFF
		while selected_palettes != 0:
			if selected_palettes & 1 != 0:
				palette.blend(single_palette_offset, 16, tasks[task_id].data[10], tasks[task_id].data[5])
			single_palette_offset = (single_palette_offset + 16) & 0xFFFF
			selected_palettes >>= 1
		if tasks[task_id].data[10] < tasks[task_id].data[4]:
			tasks[task_id].data[10] += 1
		elif tasks[task_id].data[10] > tasks[task_id].data[4]:
			tasks[task_id].data[10] -= 1
		else:
			destroy_anim_visual_task(task_id)
	else:
		tasks[task_id].data[9] += 1


func anim_task_hardware_palette_fade(task_id: int) -> void: # `AnimTask_HardwarePaletteFade`
	begin_hardware_fade(vm.args[0], vm.args[1], vm.args[2], vm.args[3], vm.args[4])
	tasks[task_id].run = anim_task_hardware_palette_fade_step


func anim_task_hardware_palette_fade_step(task_id: int) -> void: # `AnimTask_HardwarePaletteFade_Step`
	if not fading():
		destroy_anim_visual_task(task_id)


func anim_task_trace_mon_blended(task_id: int) -> void: # `AnimTask_TraceMonBlended`
	var task: Gen3BattleTask = tasks[task_id]
	task.data[0] = vm.args[0]
	task.data[1] = 0
	task.data[2] = vm.args[1]
	task.data[3] = vm.args[2]
	task.data[4] = vm.args[3]
	task.data[5] = 0
	task.run = anim_task_trace_mon_blended_step


func anim_task_trace_mon_blended_step(task_id: int) -> void: # `AnimTask_TraceMonBlended_Step`
	var task: Gen3BattleTask = tasks[task_id]
	if task.data[4] != 0:
		if task.data[1] != 0:
			task.data[1] -= 1
		else:
			task.data[6] = clone_battler_sprite_with_blend(task.data[0])
			if task.data[6] >= 0:
				sprites[task.data[6]].priority = 1 if task.data[0] != 0 else 2
				sprites[task.data[6]].data[0] = task.data[3]
				sprites[task.data[6]].data[1] = task_id
				sprites[task.data[6]].data[2] = 5
				sprites[task.data[6]].callback = anim_mon_trace
				task.data[5] += 1
			task.data[4] -= 1
			task.data[1] = task.data[2]
	elif task.data[5] == 0:
		destroy_anim_visual_task(task_id)


func anim_mon_trace(sprite: Gen3BattleSprite) -> void: # `AnimMonTrace`
	if sprite.data[0] != 0:
		sprite.data[0] -= 1
	else:
		tasks[sprite.data[1]].data[sprite.data[2]] -= 1
		destroy_sprite_with_active_sheet(sprite)


func anim_task_draw_falling_white_lines_on_attacker(task_id: int) -> void: # `AnimTask_DrawFallingWhiteLinesOnAttacker`
	open_mask(8, 12, 0)
	tasks[task_id].data[6] = int(raise_partner(vm.attacker))
	var sprite_id: int = get_anim_battler_sprite_id(ANIM_ATTACKER)
	tasks[task_id].data[0] = create_invisible_sprite_copy(vm.attacker, sprite_id, 0)
	var anim_bg: Vector3i = get_battle_anim_bg1_data()
	anim_load_compressed_bg_tilemap_handle_contest(anim_bg, vm.table("gBattleAnimMaskTilemap_Curse"))
	anim_load_compressed_bg_gfx(anim_bg.x, vm.table("gBattleAnimMaskImage_Curse"))
	fill_palette(0x7FFF, anim_bg.z * 16 + 1, 2)
	layers[1].x = -sprites[sprite_id].x + 32
	layers[1].y = -sprites[sprite_id].y + 32
	tasks[task_id].run = anim_task_draw_falling_white_lines_on_attacker_step


func anim_task_draw_falling_white_lines_on_attacker_step(task_id: int) -> void: # `AnimTask_DrawFallingWhiteLinesOnAttacker_Step`
	var task: Gen3BattleTask = tasks[task_id]
	task.data[10] += 4
	layers[1].y -= 4
	if task.data[10] != 64:
		return
	task.data[10] = 0
	layers[1].y += 64
	task.data[11] += 1
	if task.data[11] == 4:
		close_mask()
		stage.destroy_sprite(sprites[task.data[0]])
		if task.data[6] == 1:
			sprites[vm.battler_sprites[vm.attacker ^ 2]].priority += 1
		destroy_anim_visual_task(task_id)


func init_stats_change_animation(task_id: int) -> void: # `InitStatsChangeAnimation`
	tasks[task_id].links["row"] = vm.args.duplicate()
	tasks[task_id].run = stats_change_animation_step1


func stats_change_animation_step1(task_id: int) -> void: # `StatsChangeAnimation_Step1`
	var row: PackedInt32Array = tasks[task_id].links["row"]
	var battler: int = vm.target if row[2] != 0 else vm.attacker
	if row[3] != 0 and not is_battler_sprite_visible(battler ^ 2):
		row[3] = 0
	open_mask(0, 16, 0)
	row[5] = battler
	row[6] = int(row[3] == 0 and raise_partner(battler))
	tasks[task_id].links["row"] = row
	tasks[task_id].run = stats_change_animation_step2


func stats_change_animation_step2(task_id: int) -> void: # `StatsChangeAnimation_Step2`
	var task: Gen3BattleTask = tasks[task_id]
	var row: PackedInt32Array = task.links["row"]
	var down: bool = row[0] != 0
	var partner: int = vm.battler_sprites[row[5] ^ 2]
	task.data[0] = create_invisible_sprite_copy(row[5], vm.battler_sprites[row[5]], 0)
	task.data[3] = create_invisible_sprite_copy(row[5] ^ 2, partner, 0) if row[3] != 0 else 0
	var anim_bg: Vector3i = get_battle_anim_bg1_data()
	anim_load_compressed_bg_tilemap_handle_contest(anim_bg, vm.table("gStatAnim_Decrease_Tilemap" if down else "gStatAnim_Increase_Tilemap"))
	anim_load_compressed_bg_gfx(anim_bg.x, vm.table("gStatAnim_Gfx"))
	load_palette(vm.table("gStatAnim_%s_Pal" % (STAT_PALETTES[row[1]] if row[1] < STAT_PALETTES.size() else "Multiple")), anim_bg.z * 16, 32)
	layers[1].x = 64 if down else 0
	layers[1].y = 0
	task.data[1] = -3 if down else 3
	task.data[4] = 10 if row[4] == 0 else 13
	task.data[5] = 20 if row[4] == 0 else 30
	task.data[2] = row[3]
	task.data[6] = row[6]
	task.data[7] = partner
	task.run = stats_change_animation_step3
	play(SE_M_STAT_DECREASE if down else SE_M_STAT_INCREASE, battle_anim_adjust_panning2(SOUND_PAN_ATTACKER))


func stats_change_animation_step3(task_id: int) -> void: # `StatsChangeAnimation_Step3`
	var task: Gen3BattleTask = tasks[task_id]
	layers[1].y += task.data[1]
	match task.data[15]:
		0, 2:
			task.data[11] += 1
			if task.data[11] > 1:
				task.data[11] = 0
				task.data[12] += 1 if task.data[15] == 0 else -1
				stage.set_alpha(task.data[12], 16 - task.data[12])
				if task.data[12] == (task.data[4] if task.data[15] == 0 else 0):
					task.data[15] += 1
		1:
			task.data[10] += 1
			if task.data[10] == task.data[5]:
				task.data[15] += 1
		3:
			close_mask()
			stage.destroy_sprite(sprites[task.data[0]])
			if task.data[2] != 0:
				stage.destroy_sprite(sprites[task.data[3]])
			if task.data[6] == 1:
				sprites[task.data[7]].priority += 1
			destroy_anim_visual_task(task_id)


func anim_task_flash(task_id: int) -> void: # `AnimTask_Flash`
	var selected_palettes: int = get_battle_mon_sprite_palettes_mask(1, 1, 1, 1)
	set_palettes_to_color(selected_palettes, 0x0000)
	tasks[task_id].data[14] = s16(selected_palettes >> 16)
	selected_palettes = get_battle_palettes_mask(true, false, false, false, false, false, false) & 0xFFFF
	set_palettes_to_color(selected_palettes, 0xFFFF)
	tasks[task_id].data[15] = s16(selected_palettes)
	tasks[task_id].data[0] = 0
	tasks[task_id].data[1] = 0
	tasks[task_id].run = anim_task_flash_step


func anim_task_flash_step(task_id: int) -> void: # `AnimTask_Flash_Step`
	var task: Gen3BattleTask = tasks[task_id]
	match task.data[0]:
		0:
			task.data[1] += 1
			if task.data[1] > 6:
				task.data[1] = 0
				task.data[2] = 16
				task.data[0] += 1
		1:
			task.data[1] += 1
			if task.data[1] > 1:
				task.data[1] = 0
				task.data[2] -= 1
				for i: int in 16:
					if task.data[15] >> i & 1 != 0:
						palette.blend(0 + i * 16 & 0xFFFF, 16, task.data[2], 0xFFFF)
					if task.data[14] >> i & 1 != 0:
						palette.blend(0x100 + i * 16 & 0xFFFF, 16, task.data[2], 0)
				if task.data[2] == 0:
					task.data[0] += 1
		2:
			destroy_anim_visual_task(task_id)


func set_palettes_to_color(selected_palettes: int, color_value: int) -> void: # `SetPalettesToColor`
	for i: int in 32:
		if selected_palettes & 1 != 0:
			var cur_offset: int = i * 16 & 0xFFFF
			var palette_offset: int = cur_offset
			while cur_offset < palette_offset + 16:
				palette.set_faded(cur_offset, color_value)
				cur_offset += 1
		selected_palettes >>= 1


func anim_task_blend_non_attacker_palettes(task_id: int) -> void: # `AnimTask_BlendNonAttackerPalettes`
	var selected_palettes: int = 0
	for battler: int in 4:
		if vm.attacker != battler:
			selected_palettes |= 1 << battler + 16
	for j: int in range(5, 0, -1):
		vm.args[j] = vm.args[j - 1]
	start_blend_anim_sprite_color(task_id, selected_palettes)


func anim_task_start_sliding_bg(task_id: int) -> void: # `AnimTask_StartSlidingBg`
	update_anim_bg3_screen_size(false)
	var new_task_id: int = stage.create_task(anim_task_update_sliding_bg, 5)
	if vm.args[2] != 0 and get_battler_side(vm.attacker) != B_SIDE_PLAYER:
		vm.args[0] = -vm.args[0]
		vm.args[1] = -vm.args[1]
	tasks[new_task_id].data[1] = vm.args[0]
	tasks[new_task_id].data[2] = vm.args[1]
	tasks[new_task_id].data[3] = vm.args[3]
	tasks[new_task_id].data[0] += 1
	destroy_anim_visual_task(task_id)


func anim_task_update_sliding_bg(task_id: int) -> void: # `AnimTask_UpdateSlidingBg`
	tasks[task_id].data[10] += tasks[task_id].data[1]
	tasks[task_id].data[11] += tasks[task_id].data[2]
	layers[3].x += tasks[task_id].data[10] >> 8
	layers[3].y += tasks[task_id].data[11] >> 8
	tasks[task_id].data[10] &= 0xFF
	tasks[task_id].data[11] &= 0xFF
	if vm.args[7] == tasks[task_id].data[3]:
		layers[3].x = 0
		layers[3].y = 0
		update_anim_bg3_screen_size(true)
		stage.destroy_task(task_id)


func anim_task_get_attacker_side(task_id: int) -> void: # `AnimTask_GetAttackerSide`
	vm.args[7] = get_battler_side(vm.attacker)
	destroy_anim_visual_task(task_id)


func anim_task_get_target_side(task_id: int) -> void: # `AnimTask_GetTargetSide`
	vm.args[7] = get_battler_side(vm.target)
	destroy_anim_visual_task(task_id)


func anim_task_get_target_is_attacker_partner(task_id: int) -> void: # `AnimTask_GetTargetIsAttackerPartner`
	vm.args[7] = int(vm.attacker ^ 2 == vm.target)
	destroy_anim_visual_task(task_id)


func anim_task_set_all_non_attackers_invisiblity(task_id: int) -> void: # `AnimTask_SetAllNonAttackersInvisiblity`
	for battler: int in 4:
		if battler != vm.attacker and is_battler_sprite_visible(battler):
			sprites[vm.battler_sprites[battler]].invisible = vm.args[0] != 0
	destroy_anim_visual_task(task_id)


func start_mon_scrolling_bg_mask(task_id: int, _unused: int, scroll_speed: int, battler: int, include_partner: bool, num_fade_steps: int, fade_step_delay: int, duration: int, gfx: Variant, tilemap: Variant, colors: Variant) -> void: # `StartMonScrollingBgMask`
	var task: Gen3BattleTask = tasks[task_id]
	var both: bool = include_partner and is_battler_sprite_visible(battler ^ 2)
	open_mask(0, 16, 0)
	task.data[0] = create_invisible_sprite_copy(battler, vm.battler_sprites[battler], 0)
	task.data[3] = create_invisible_sprite_copy(battler ^ 2, vm.battler_sprites[battler ^ 2], 0) if both else 0
	var anim_bg: Vector3i = get_battle_anim_bg1_data()
	anim_load_compressed_bg_tilemap_handle_contest(anim_bg, tilemap)
	anim_load_compressed_bg_gfx(anim_bg.x, gfx)
	load_palette(colors, anim_bg.z * 16, 32)
	layers[1].x = 0
	layers[1].y = 0
	task.data[1] = scroll_speed
	task.data[4] = num_fade_steps
	task.data[5] = duration
	task.data[6] = fade_step_delay
	task.data[2] = int(both)
	task.run = update_mon_scrolling_bg_mask


func update_mon_scrolling_bg_mask(task_id: int) -> void: # `UpdateMonScrollingBgMask`
	var task: Gen3BattleTask = tasks[task_id]
	task.data[13] += absi(task.data[1])
	layers[1].y += (task.data[13] >> 8) * (-1 if task.data[1] < 0 else 1)
	task.data[13] &= 0xFF
	if task.data[15] == 1:
		task.data[10] += 1
		if task.data[10] == task.data[5]:
			task.data[15] += 1
		return
	task.data[11] += 1
	if task.data[11] <= task.data[6]:
		return
	task.data[11] = 0
	task.data[12] += 1 if task.data[15] == 0 else -1
	stage.set_alpha(task.data[12], 16 - task.data[12])
	if task.data[15] == 0:
		task.data[15] = int(task.data[12] == task.data[4])
	elif task.data[12] == 0:
		close_mask()
		stage.destroy_sprite(sprites[task.data[0]])
		if task.data[2] != 0:
			stage.destroy_sprite(sprites[task.data[3]])
		destroy_anim_visual_task(task_id)


func anim_task_get_battle_environment(task_id: int) -> void: # `AnimTask_GetBattleEnvironment`
	vm.args[0] = vm.environment
	destroy_anim_visual_task(task_id)


func anim_task_alloc_backup_pal_buffer(task_id: int) -> void: # `AnimTask_AllocBackupPalBuffer`
	vm.backup = {}
	destroy_anim_visual_task(task_id)


func anim_task_free_backup_pal_buffer(task_id: int) -> void: # `AnimTask_FreeBackupPalBuffer`
	vm.backup = {}
	destroy_anim_visual_task(task_id)


func anim_task_copy_pal_unfaded_to_backup(task_id: int) -> void: # `AnimTask_CopyPalUnfadedToBackup`
	vm.backup[vm.args[1]] = palette.bank_bytes(_chosen_bank(), true)
	destroy_anim_visual_task(task_id)


func anim_task_copy_pal_unfaded_from_backup(task_id: int) -> void: # `AnimTask_CopyPalUnfadedFromBackup`
	var first: int = _chosen_bank() * 16
	var kept: PackedByteArray = vm.backup.get(vm.args[1], PackedByteArray())
	for index: int in kept.size() / 2:
		palette.set_unfaded(first + index, kept.decode_u16(index * 2))
	destroy_anim_visual_task(task_id)


func anim_task_copy_pal_faded_to_unfaded(task_id: int) -> void: # `AnimTask_CopyPalFadedToUnfaded`
	var first: int = _chosen_bank() * 16
	for index: int in range(first, first + 16):
		palette.set_unfaded(index, palette.faded_color(index))
	destroy_anim_visual_task(task_id)


func _chosen_bank() -> int: # What these tasks' first argument names: the backdrop, the attacker or the target.
	return 1 if vm.args[0] == 0 else 16 + (vm.attacker if vm.args[0] == 1 else vm.target)


func anim_task_is_contest(task_id: int) -> void: # `AnimTask_IsContest`
	vm.args[7] = int(is_contest())
	destroy_anim_visual_task(task_id)


func anim_task_set_anim_attacker_and_target_for_effect_tgt(task_id: int) -> void: # `AnimTask_SetAnimAttackerAndTargetForEffectTgt`
	vm.attacker = vm.battler_target
	vm.target = vm.effect_battler
	destroy_anim_visual_task(task_id)


func anim_task_is_target_same_side(task_id: int) -> void: # `AnimTask_IsTargetSameSide`
	if get_battler_side(vm.attacker) == get_battler_side(vm.target):
		vm.args[7] = 1
	else:
		vm.args[7] = 0
	destroy_anim_visual_task(task_id)


func anim_task_set_anim_target_to_battler_target(task_id: int) -> void: # `AnimTask_SetAnimTargetToBattlerTarget`
	vm.target = vm.battler_target
	destroy_anim_visual_task(task_id)


func anim_task_set_anim_attacker_and_target_for_effect_atk(task_id: int) -> void: # `AnimTask_SetAnimAttackerAndTargetForEffectAtk`
	vm.attacker = vm.battler_attacker
	vm.target = vm.effect_battler
	destroy_anim_visual_task(task_id)


func anim_task_set_attacker_invisible_wait_for_signal(task_id: int) -> void: # `AnimTask_SetAttackerInvisibleWaitForSignal`
	if is_contest():
		destroy_anim_visual_task(task_id)
		return
	tasks[task_id].data[0] = int(vm.battlers[vm.attacker].invisible)
	vm.battlers[vm.attacker].invisible = true
	tasks[task_id].run = anim_task_wait_and_restore_visibility
	vm.visual_tasks -= 1


func anim_task_wait_and_restore_visibility(task_id: int) -> void: # `AnimTask_WaitAndRestoreVisibility`
	if vm.args[7] == 0x1000:
		vm.battlers[vm.attacker].invisible = tasks[task_id].data[0] & 0xFF & 1 != 0
		stage.destroy_task(task_id)
