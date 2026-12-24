class_name Gen3AnimGesture
extends Gen3AnimMotion # Poses, the moon, music and pointing fingers, as `battle_anim_*.c` writes them.

const ANIM_TAG_GREEN_SPARKLE: int = 10195
const ANIM_TAG_MOON: int = 10194
const B_SIDE_OPPONENT: int = 1
const SE_M_SWAGGER2: int = 194
const MOONLIGHT: int = 0x7FBB


func anim_bow_mon(sprite: Gen3BattleSprite) -> void: # `AnimBowMon`
	sprite.invisible = true
	sprite.data[0] = 0
	match vm.args[0]:
		0:
			sprite.callback = anim_bow_mon_step1
		1:
			sprite.callback = anim_bow_mon_step2
		2:
			sprite.callback = anim_bow_mon_step3
		_:
			sprite.callback = anim_bow_mon_step4


func anim_bow_mon_step1(sprite: Gen3BattleSprite) -> void: # `AnimBowMon_Step1`
	sprite.data[0] = 6
	sprite.data[1] = 2 if get_battler_side(vm.attacker) != 0 else -2
	sprite.data[2] = 0
	sprite.data[3] = vm.battler_sprites[vm.attacker]
	store_sprite_callback_in_data6(sprite, anim_bow_mon_step1_callback)
	sprite.callback = translate_sprite_linear_by_id


func anim_bow_mon_step1_callback(sprite: Gen3BattleSprite) -> void: # `AnimBowMon_Step1_Callback`
	if sprite.data[0] == 0:
		sprite.data[3] = vm.battler_sprites[vm.attacker]
		prepare_battler_sprite_for_rot_scale(sprite.data[3], ST_OAM_OBJ_NORMAL)
		sprite.data[6] = get_battler_side(vm.attacker)
		sprite.data[4] = 0x300 if sprite.data[6] != 0 else -768
		sprite.data[5] = 0
	sprite.data[5] += sprite.data[4]
	set_sprite_rot_scale(sprite.data[3], 0x100, 0x100, sprite.data[5])
	set_battler_sprite_y_offset_from_rotation(sprite.data[3])
	sprite.data[0] += 1
	if sprite.data[0] > 3:
		sprite.data[0] = 0
		sprite.callback = anim_bow_mon_step4


func anim_bow_mon_step2(sprite: Gen3BattleSprite) -> void: # `AnimBowMon_Step2`
	sprite.data[0] = 4
	sprite.data[1] = -3 if get_battler_side(vm.attacker) != 0 else 3
	sprite.data[2] = 0
	sprite.data[3] = vm.battler_sprites[vm.attacker]
	store_sprite_callback_in_data6(sprite, anim_bow_mon_step4)
	sprite.callback = translate_sprite_linear_by_id


func anim_bow_mon_step3(sprite: Gen3BattleSprite) -> void: # `AnimBowMon_Step3`
	sprite.data[0] += 1
	if sprite.data[0] > 8:
		sprite.data[0] = 0
		sprite.callback = anim_bow_mon_step3_callback


func anim_bow_mon_step3_callback(sprite: Gen3BattleSprite) -> void: # `AnimBowMon_Step3_Callback`
	if sprite.data[0] == 0:
		sprite.data[3] = vm.battler_sprites[vm.attacker]
		sprite.data[6] = get_battler_side(vm.attacker)
		if get_battler_side(vm.attacker) != B_SIDE_PLAYER:
			sprite.data[4] = -1024
			sprite.data[5] = 0xC00
		else:
			sprite.data[4] = 0x400
			sprite.data[5] = -3072
	sprite.data[5] += sprite.data[4]
	set_sprite_rot_scale(sprite.data[3], 0x100, 0x100, sprite.data[5])
	set_battler_sprite_y_offset_from_rotation(sprite.data[3])
	sprite.data[0] += 1
	if sprite.data[0] > 2:
		reset_sprite_rot_scale(sprite.data[3])
		sprite.callback = anim_bow_mon_step4


func anim_bow_mon_step4(sprite: Gen3BattleSprite) -> void: # `AnimBowMon_Step4`
	destroy_anim_sprite(sprite)


func anim_task_skull_bash_position(task_id: int) -> void: # `AnimTask_SkullBashPosition`
	tasks[task_id].data[0] = vm.battler_sprites[vm.attacker]
	var side: int = get_battler_side(vm.attacker)
	tasks[task_id].data[1] = side
	tasks[task_id].data[2] = 0
	match vm.args[0]:
		0:
			tasks[task_id].data[2] = 0
			tasks[task_id].data[3] = 8
			tasks[task_id].data[4] = 0
			tasks[task_id].data[5] = 3
			if side == B_SIDE_PLAYER:
				tasks[task_id].data[5] *= -1
			tasks[task_id].run = anim_task_skull_bash_position_set
		1:
			tasks[task_id].data[3] = 8
			tasks[task_id].data[4] = 0x600
			tasks[task_id].data[5] = 0xC0
			if side == B_SIDE_PLAYER:
				tasks[task_id].data[4] = -tasks[task_id].data[4]
				tasks[task_id].data[5] = -tasks[task_id].data[5]
			tasks[task_id].run = anim_task_skull_bash_position_reset
		_:
			destroy_anim_visual_task(task_id)


func anim_task_skull_bash_position_set(task_id: int) -> void: # `AnimTask_SkullBashPositionSet`
	var task: Gen3BattleTask = tasks[task_id]
	match task.data[2]:
		0:
			if task.data[3] != 0:
				task.data[4] += task.data[5]
				sprites[task.data[0]].x2 = task.data[4]
				task.data[3] -= 1
			else:
				task.data[3] = 8
				task.data[4] = 0
				task.data[5] = -192 if task.data[1] == 0 else 0xC0
				prepare_battler_sprite_for_rot_scale(task.data[0], ST_OAM_OBJ_NORMAL)
				task.data[2] += 1
		1:
			if task.data[3] != 0:
				task.data[4] += task.data[5]
				set_sprite_rot_scale(task.data[0], 0x100, 0x100, task.data[4])
				set_battler_sprite_y_offset_from_rotation(task.data[0])
				task.data[3] -= 1
			else:
				task.data[3] = 8
				task.data[4] = sprites[task.data[0]].x2
				task.data[5] = 0x2 if task.data[1] == 0 else -2
				task.data[6] = 1
				task.data[2] += 1
		2:
			if task.data[3] != 0:
				if task.data[6] != 0:
					task.data[6] -= 1
				else:
					if task.data[3] & 1 != 0:
						sprites[task.data[0]].x2 = task.data[4] + task.data[5]
					else:
						sprites[task.data[0]].x2 = task.data[4] - task.data[5]
					task.data[6] = 1
					task.data[3] -= 1
			else:
				sprites[task.data[0]].x2 = task.data[4]
				task.data[3] = 12
				task.data[2] += 1
		3:
			if task.data[3] != 0:
				task.data[3] -= 1
			else:
				task.data[3] = 3
				task.data[4] = sprites[task.data[0]].x2
				task.data[5] = 8 if task.data[1] == 0 else -8
				task.data[2] += 1
		4:
			if task.data[3] != 0:
				task.data[4] += task.data[5]
				sprites[task.data[0]].x2 = task.data[4]
				task.data[3] -= 1
			else:
				destroy_anim_visual_task(task_id)


func anim_task_skull_bash_position_reset(task_id: int) -> void: # `AnimTask_SkullBashPositionReset`
	var task: Gen3BattleTask = tasks[task_id]
	if task.data[3] != 0:
		task.data[4] -= task.data[5]
		set_sprite_rot_scale(task.data[0], 0x100, 0x100, task.data[4])
		set_battler_sprite_y_offset_from_rotation(task.data[0])
		task.data[3] -= 1
	else:
		reset_sprite_rot_scale(task.data[0])
		destroy_anim_visual_task(task_id)


func anim_slash_slice(sprite: Gen3BattleSprite) -> void: # `AnimSlashSlice`
	if vm.args[0] == 0:
		sprite.x = get_battler_sprite_coord(vm.attacker, COORD_X_2) + vm.args[1]
		sprite.y = get_battler_sprite_coord(vm.attacker, COORD_Y_PIC_OFFSET) + vm.args[2]
	else:
		sprite.x = get_battler_sprite_coord(vm.target, COORD_X_2) + vm.args[1]
		sprite.y = get_battler_sprite_coord(vm.target, COORD_Y_PIC_OFFSET) + vm.args[2]
	sprite.data[0] = 0
	sprite.data[1] = 0
	store_sprite_callback_in_data6(sprite, anim_false_swipe_slice_step3)
	sprite.callback = run_stored_callback_when_anim_ends


func anim_false_swipe_slice(sprite: Gen3BattleSprite) -> void: # `AnimFalseSwipeSlice`
	sprite.x = get_battler_sprite_coord(vm.target, COORD_X_2) + 0xFFD0
	sprite.y = get_battler_sprite_coord(vm.target, COORD_Y_PIC_OFFSET)
	store_sprite_callback_in_data6(sprite, anim_false_swipe_slice_step1)
	sprite.callback = run_stored_callback_when_anim_ends


func anim_false_swipe_positioned_slice(sprite: Gen3BattleSprite) -> void: # `AnimFalseSwipePositionedSlice`
	sprite.x = get_battler_sprite_coord(vm.target, COORD_X_2) - 48 + vm.args[0]
	sprite.y = get_battler_sprite_coord(vm.target, COORD_Y_PIC_OFFSET)
	sprite.start_anim(1)
	sprite.data[0] = 0
	sprite.data[1] = 0
	sprite.callback = anim_false_swipe_slice_step3


func anim_false_swipe_slice_step1(sprite: Gen3BattleSprite) -> void: # `AnimFalseSwipeSlice_Step1`
	sprite.data[0] += 1
	if sprite.data[0] > 8:
		sprite.data[0] = 12
		sprite.data[1] = 8
		sprite.data[2] = 0
		store_sprite_callback_in_data6(sprite, anim_false_swipe_slice_step2)
		sprite.callback = translate_sprite_linear


func anim_false_swipe_slice_step2(sprite: Gen3BattleSprite) -> void: # `AnimFalseSwipeSlice_Step2`
	sprite.data[0] = 0
	sprite.data[1] = 0
	sprite.callback = anim_false_swipe_slice_step3


func anim_false_swipe_slice_step3(sprite: Gen3BattleSprite) -> void: # `AnimFalseSwipeSlice_Step3`
	sprite.data[0] += 1
	if sprite.data[0] > 1:
		sprite.data[0] = 0
		sprite.invisible = not sprite.invisible
		sprite.data[1] += 1
		if sprite.data[1] > 8:
			destroy_anim_sprite(sprite)


func anim_endure_energy(sprite: Gen3BattleSprite) -> void: # `AnimEndureEnergy`
	if vm.args[0] == 0:
		sprite.x = get_battler_sprite_coord(vm.attacker, COORD_X) + vm.args[1]
		sprite.y = get_battler_sprite_coord(vm.attacker, COORD_Y) + vm.args[2]
	else:
		sprite.x = get_battler_sprite_coord(vm.target, COORD_X) + vm.args[1]
		sprite.y = get_battler_sprite_coord(vm.target, COORD_Y) + vm.args[2]
	sprite.data[0] = 0
	sprite.data[1] = vm.args[3]
	sprite.callback = anim_endure_energy_step


func anim_endure_energy_step(sprite: Gen3BattleSprite) -> void: # `AnimEndureEnergy_Step`
	sprite.data[0] += 1
	if sprite.data[0] > sprite.data[1]:
		sprite.data[0] = 0
		sprite.y -= 1
	sprite.y -= sprite.data[0]
	if sprite.anim.ended:
		destroy_anim_sprite(sprite)


func anim_sharpen_sphere(sprite: Gen3BattleSprite) -> void: # `AnimSharpenSphere`
	sprite.x = get_battler_sprite_coord(vm.attacker, COORD_X_2)
	sprite.y = get_battler_sprite_coord(vm.attacker, COORD_Y_PIC_OFFSET) - 12
	sprite.data[0] = 0
	sprite.data[1] = 2
	sprite.data[2] = 0
	sprite.data[3] = 0
	sprite.data[4] = 0
	sprite.data[5] = battle_anim_adjust_panning(SOUND_PAN_ATTACKER)
	sprite.callback = anim_sharpen_sphere_step


func anim_sharpen_sphere_step(sprite: Gen3BattleSprite) -> void: # `AnimSharpenSphere_Step`
	sprite.data[0] += 1
	if sprite.data[0] >= sprite.data[1]:
		sprite.invisible = not sprite.invisible
		if not sprite.invisible:
			sprite.data[4] += 1
			if sprite.data[4] & 1 == 0:
				play(SE_M_SWAGGER2, sprite.data[5])
		sprite.data[0] = 0
		sprite.data[2] += 1
		if sprite.data[2] > 1:
			sprite.data[2] = 0
			sprite.data[1] += 1
	if sprite.anim.ended and sprite.data[1] > 16 and sprite.invisible:
		destroy_anim_sprite(sprite)


func anim_conversion(sprite: Gen3BattleSprite) -> void: # `AnimConversion`
	if sprite.data[0] == 0:
		sprite.x = get_battler_sprite_coord(vm.attacker, COORD_X) + vm.args[0]
		sprite.y = get_battler_sprite_coord(vm.attacker, COORD_Y) + vm.args[1] + (10 if is_contest() else 0)
		sprite.data[0] += 1
	if vm.args[7] & 0xFFFF == 0xFFFF:
		destroy_anim_sprite(sprite)


func anim_task_conversion_alpha_blend(task_id: int) -> void: # `AnimTask_ConversionAlphaBlend`
	if tasks[task_id].data[2] == 1:
		vm.args[7] = -1
		tasks[task_id].data[2] += 1
	elif tasks[task_id].data[2] == 2:
		destroy_anim_visual_task(task_id)
	else:
		tasks[task_id].data[0] += 1
		if tasks[task_id].data[0] == 4:
			tasks[task_id].data[0] = 0
			tasks[task_id].data[1] += 1
			set_reg(BLDALPHA, (tasks[task_id].data[1] << 8 | 16 - tasks[task_id].data[1]) & 0xFFFF)
			if tasks[task_id].data[1] == 16:
				tasks[task_id].data[2] += 1


func anim_conversion2(sprite: Gen3BattleSprite) -> void: # `AnimConversion2`
	init_sprite_pos_to_anim_target(sprite, false)
	sprite.anim.paused = true
	sprite.data[0] = vm.args[2]
	sprite.callback = anim_conversion2_step


func anim_conversion2_step(sprite: Gen3BattleSprite) -> void: # `AnimConversion2_Step`
	if sprite.data[0] != 0:
		sprite.data[0] -= 1
	else:
		sprite.anim.paused = false
		sprite.data[0] = 30
		sprite.data[2] = get_battler_sprite_coord(vm.attacker, COORD_X_2)
		sprite.data[4] = get_battler_sprite_coord(vm.attacker, COORD_Y_PIC_OFFSET)
		sprite.callback = start_anim_linear_translation
		store_sprite_callback_in_data6(sprite, destroy_anim_sprite)


func anim_task_conversion2_alpha_blend(task_id: int) -> void: # `AnimTask_Conversion2AlphaBlend`
	tasks[task_id].data[0] += 1
	if tasks[task_id].data[0] == 4:
		tasks[task_id].data[0] = 0
		tasks[task_id].data[1] += 1
		set_reg(BLDALPHA, (16 - tasks[task_id].data[1] << 8 | tasks[task_id].data[1]) & 0xFFFF)
		if tasks[task_id].data[1] == 16:
			destroy_anim_visual_task(task_id)


func anim_moon(sprite: Gen3BattleSprite) -> void: # `AnimMoon`
	sprite.x = 48 if is_contest() else vm.args[0]
	sprite.y = 40 if is_contest() else vm.args[1]
	sprite.shape = 0
	sprite.size = 3
	sprite.data[0] = 0
	sprite.callback = anim_moon_step


func anim_moon_step(sprite: Gen3BattleSprite) -> void: # `AnimMoon_Step`
	if sprite.data[0] != 0:
		destroy_anim_sprite(sprite)


func anim_moonlight_sparkle(sprite: Gen3BattleSprite) -> void: # `AnimMoonlightSparkle`
	sprite.x = get_battler_sprite_coord(vm.attacker, COORD_X_2) + vm.args[0]
	sprite.y = vm.args[1]
	sprite.data[0] = 0
	sprite.data[1] = 0
	sprite.data[2] = 0
	sprite.data[3] = 0
	sprite.data[4] = 1
	sprite.callback = anim_moonlight_sparkle_step


func anim_moonlight_sparkle_step(sprite: Gen3BattleSprite) -> void: # `AnimMoonlightSparkle_Step`
	sprite.data[1] += 1
	if sprite.data[1] > 1:
		sprite.data[1] = 0
		if sprite.data[2] < 120:
			sprite.y += 1
			sprite.data[2] += 1
	if sprite.data[0] != 0:
		destroy_anim_sprite(sprite)


func anim_task_moonlight_end_fade(task_id: int) -> void: # `AnimTask_MoonlightEndFade`
	var task: Gen3BattleTask = tasks[task_id]
	task.data[3] = 14
	task.data[7] = 13
	task.data[8] = 14
	task.data[9] = 15
	var mons_mask: int = get_battle_mon_sprite_palettes_mask(1, 1, 1, 1)
	task.links[14] = 14 | mons_mask
	palette.begin_fade(0x10000 << palette_of_tag(ANIM_TAG_GREEN_SPARKLE) | 0x10000 << palette_of_tag(ANIM_TAG_MOON) | mons_mask, 0, 0, 16, MOONLIGHT)
	task.run = anim_task_moonlight_end_fade_step
	anim_task_moonlight_end_fade_step(task_id)


func anim_task_moonlight_end_fade_step(task_id: int) -> void: # `AnimTask_MoonlightEndFade_Step`
	var task: Gen3BattleTask = tasks[task_id]
	match task.data[0]:
		0: _whiten_backdrop(task)
		1:
			if not fading():
				for sprite: Gen3BattleSprite in sprites:
					if is_same(sprite.template, vm.template("gMoonSpriteTemplate")) or is_same(sprite.template, vm.template("gMoonlightSparkleSpriteTemplate")):
						sprite.data[0] = 1
				task.data[1] = 0
				task.data[0] += 1
		2:
			task.data[1] += 1
			if task.data[1] > 30:
				palette.begin_fade(int(task.links[14]), 0, 16, 0, MOONLIGHT)
				task.data[0] += 1
		3:
			if not fading():
				destroy_anim_visual_task(task_id)


func _whiten_backdrop(task: Gen3BattleTask) -> void:
	task.data[2] += 1
	var color: int = MOONLIGHT
	if task.data[2] <= 15:
		for channel: int in 3:
			task.data[4 + channel] += task.data[7 + channel]
		color = (task.data[4] >> 3) | (task.data[5] >> 3) << 5 | (task.data[6] >> 3) << 10
	else:
		task.data[0] += 1
	for index: int in range(16, 64):
		palette.set_faded(index, color)


func anim_horn_hit(sprite: Gen3BattleSprite) -> void: # `AnimHornHit`
	if vm.args[2] < 2:
		vm.args[2] = 2
	if vm.args[2] > 0x7F:
		vm.args[2] = 0x7F
	sprite.data[0] = 0
	sprite.data[1] = vm.args[2]
	sprite.x = get_battler_sprite_coord(vm.target, COORD_X_2) + vm.args[0]
	sprite.y = get_battler_sprite_coord(vm.target, COORD_Y_PIC_OFFSET) + vm.args[1]
	sprite.data[6] = sprite.x
	sprite.data[7] = sprite.y
	if is_contest():
		sprite.mirror = Gen3BattleSprite.FLIP_H
		sprite.x += 40
		sprite.y += 20
		sprite.data[2] = sprite.x << 7
		sprite.data[3] = -5120 / sprite.data[1]
		sprite.data[4] = sprite.y << 7
		sprite.data[5] = -2560 / sprite.data[1]
	elif get_battler_side(vm.attacker) == B_SIDE_PLAYER:
		sprite.x -= 40
		sprite.y += 20
		sprite.data[2] = sprite.x << 7
		sprite.data[3] = 0x1400 / sprite.data[1]
		sprite.data[4] = sprite.y << 7
		sprite.data[5] = -2560 / sprite.data[1]
	else:
		sprite.x += 40
		sprite.y -= 20
		sprite.data[2] = sprite.x << 7
		sprite.data[3] = -5120 / sprite.data[1]
		sprite.data[4] = sprite.y << 7
		sprite.data[5] = 0xA00 / sprite.data[1]
		sprite.mirror = Gen3BattleSprite.FLIP_H | Gen3BattleSprite.FLIP_V
	sprite.callback = anim_horn_hit_step


func anim_horn_hit_step(sprite: Gen3BattleSprite) -> void: # `AnimHornHit_Step`
	sprite.data[2] += sprite.data[3]
	sprite.data[4] += sprite.data[5]
	sprite.x = sprite.data[2] >> 7
	sprite.y = sprite.data[4] >> 7
	sprite.data[1] -= 1
	if sprite.data[1] == 1:
		sprite.x = sprite.data[6]
		sprite.y = sprite.data[7]
	if sprite.data[1] == 0:
		destroy_anim_sprite(sprite)


func anim_task_double_team(task_id: int) -> void: # `AnimTask_DoubleTeam`
	var task: Gen3BattleTask = tasks[task_id]
	task.data[0] = get_anim_battler_sprite_id(ANIM_ATTACKER)
	task.data[1] = palette.alloc_sprite(ANIM_TAG_BENT_SPOON) & 15
	var bank: int = Gen3Palette.OBJ_OFFSET + task.data[1] * 16
	copy_palette(Gen3Palette.OBJ_OFFSET + sprites[task.data[0]].palette * 16, bank, 16)
	palette.blend(bank, 16, 11, 0)
	for copy: int in 2:
		var id: int = clone_battler_sprite_with_blend(ANIM_ATTACKER)
		if id < 0:
			break
		sprites[id].palette = task.data[1]
		sprites[id].data[0] = 0
		sprites[id].data[1] = copy << 7
		sprites[id].data[2] = task_id
		sprites[id].callback = anim_double_team
		task.data[3] += 1
	task.run = anim_task_double_team_step
	clear_reg_bits(DISPCNT, 0x100 << mons.bg_rank(vm.attacker))


func anim_task_double_team_step(task_id: int) -> void: # `AnimTask_DoubleTeam_Step`
	var task: Gen3BattleTask = tasks[task_id]
	if task.data[3] == 0:
		if get_battler_sprite_bg_priority_rank(vm.attacker) == 1:
			set_reg_bits(DISPCNT, 0x200)
		else:
			set_reg_bits(DISPCNT, 0x400)
		free_palette(ANIM_TAG_BENT_SPOON)
		destroy_anim_visual_task(task_id)


func anim_double_team(sprite: Gen3BattleSprite) -> void: # `AnimDoubleTeam`
	sprite.data[3] += 1
	if sprite.data[3] > 1:
		sprite.data[3] = 0
		sprite.data[0] += 1
	if sprite.data[0] > 64:
		tasks[sprite.data[2]].data[3] -= 1
		destroy_sprite_with_active_sheet(sprite)
	else:
		sprite.data[4] = SINE[sprite.data[0]] / 6
		sprite.data[5] = SINE[sprite.data[0]] / 13
		sprite.data[1] = sprite.data[1] + sprite.data[5] & 0xFF
		sprite.x2 = sine(sprite.data[1], sprite.data[4])


func anim_super_fang(sprite: Gen3BattleSprite) -> void: # `AnimSuperFang`
	store_sprite_callback_in_data6(sprite, destroy_anim_sprite)
	sprite.callback = run_stored_callback_when_anim_ends


func anim_task_music_notes_rainbow_blend(task_id: int) -> void: # `AnimTask_MusicNotesRainbowBlend`
	var index: int = palette_of_tag(vm.table("gParticlesColorBlendTable")[0][0])
	if index != 0xFF:
		index = 0x100 + index * 16 & 0xFFFF
		for i: int in range(1, 6):
			palette.set_faded(index + i, vm.table("gParticlesColorBlendTable")[0][i])
	for j: int in range(1, 4):
		index = palette.alloc_sprite(vm.table("gParticlesColorBlendTable")[j][0])
		if index != 0xFF:
			index = 0x100 + index * 16 & 0xFFFF
			for i: int in range(1, 6):
				palette.set_faded(index + i, vm.table("gParticlesColorBlendTable")[j][i])
	destroy_anim_visual_task(task_id)


func anim_task_music_notes_clear_rainbow_blend(task_id: int) -> void: # `AnimTask_MusicNotesClearRainbowBlend`
	for i: int in range(1, 4):
		free_palette(vm.table("gParticlesColorBlendTable")[i][0])
	destroy_anim_visual_task(task_id)


func anim_wavy_music_notes(sprite: Gen3BattleSprite) -> void: # `AnimWavyMusicNotes`
	set_sprite_coords_to_anim_attacker_coords(sprite)
	sprite.start_anim(vm.args[0])
	var bank: int = palette_of_tag(vm.table("gParticlesColorBlendTable")[vm.args[1]][0])
	if bank != 0xFF:
		sprite.palette = bank
	sprite.data[1] = vm.args[1]
	sprite.data[2] = 0
	sprite.data[3] = vm.args[2]
	sprite.data[4] = sprite.x << 4
	sprite.data[5] = sprite.y << 4
	var aim := Vector2i(48, 40) if is_contest() else Vector2i(get_battler_sprite_coord(vm.target, COORD_X_2), get_battler_sprite_coord(vm.target, COORD_Y_PIC_OFFSET))
	var speed: Vector2i = anim_wavy_music_notes_calc_velocity(aim.x - sprite.x, aim.y - sprite.y)
	sprite.data[6] = speed.x
	sprite.data[7] = speed.y
	sprite.callback = anim_wavy_music_notes_step


func anim_wavy_music_notes_calc_velocity(x: int, y: int) -> Vector2i: # `AnimWavyMusicNotes_CalcVelocity`
	var time: int = x * 256 / (-40 if x < 0 else 40)
	if time == 0:
		time = 1
	return Vector2i(x * 256 / time, y * 256 / time)


func anim_wavy_music_notes_step(sprite: Gen3BattleSprite) -> void: # `AnimWavyMusicNotes_Step`
	var index: int = 0
	sprite.data[0] += 1
	var trig_idx: int = sprite.data[0] * 5 % 256
	sprite.data[4] += sprite.data[6]
	sprite.data[5] += sprite.data[7]
	sprite.x = sprite.data[4] >> 4
	sprite.y = sprite.data[5] >> 4
	sprite.y2 = sine(trig_idx, 15)
	var y: int = sprite.y
	if sprite.x < -16 or sprite.x > 0x100 or y < -16 or y > 128:
		destroy_sprite_and_matrix(sprite)
	elif sprite.data[3] != 0:
		sprite.data[2] += 1
		if sprite.data[2] > sprite.data[3]:
			sprite.data[2] = 0
			sprite.data[1] += 1
			if sprite.data[1] > 3:
				sprite.data[1] = 0
			index = palette_of_tag(vm.table("gParticlesColorBlendTable")[sprite.data[1]][0])
			if index != 0xFF:
				sprite.palette = index


func anim_flying_music_notes(sprite: Gen3BattleSprite) -> void: # `AnimFlyingMusicNotes`
	if get_battler_side(vm.attacker) == B_SIDE_OPPONENT:
		vm.args[1] *= -1
	sprite.x = get_battler_sprite_coord(vm.attacker, COORD_X_2) + vm.args[1]
	sprite.y = get_battler_sprite_coord(vm.attacker, COORD_Y_PIC_OFFSET) + vm.args[2]
	sprite.start_anim(vm.args[0])
	sprite.data[2] = 0
	sprite.data[3] = 0
	sprite.data[4] = sprite.x << 4
	sprite.data[5] = sprite.y << 4
	sprite.data[6] = (vm.args[1] << 4) / 5
	sprite.data[7] = (vm.args[2] << 7) / 5
	sprite.callback = anim_flying_music_notes_step


func anim_flying_music_notes_step(sprite: Gen3BattleSprite) -> void: # `AnimFlyingMusicNotes_Step`
	sprite.data[4] += sprite.data[6]
	sprite.data[5] += sprite.data[7]
	sprite.x = sprite.data[4] >> 4
	sprite.y = sprite.data[5] >> 4
	if sprite.data[0] > 5 and sprite.data[3] == 0:
		sprite.data[2] = sprite.data[2] + 16 & 0xFF
		sprite.x2 = cosine(sprite.data[2], 18)
		sprite.y2 = sine(sprite.data[2], 18)
		if sprite.data[2] == 0:
			sprite.data[3] = 1
	sprite.data[0] += 1
	if sprite.data[0] == 48:
		destroy_sprite_and_matrix(sprite)


func anim_belly_drum_hand(sprite: Gen3BattleSprite) -> void: # `AnimBellyDrumHand`
	var a: int = 0
	if vm.args[0] == 1:
		sprite.mirror = Gen3BattleSprite.FLIP_H
		a = 16
	else:
		a = -16
	sprite.x = get_battler_sprite_coord(vm.attacker, COORD_X_2) + a
	sprite.y = get_battler_sprite_coord(vm.attacker, COORD_Y_PIC_OFFSET) + 8
	sprite.data[0] = 8
	sprite.callback = wait_anim_for_duration
	store_sprite_callback_in_data6(sprite, destroy_anim_sprite)


func anim_slow_flying_music_notes(sprite: Gen3BattleSprite) -> void: # `AnimSlowFlyingMusicNotes`
	set_sprite_coords_to_anim_attacker_coords(sprite)
	sprite.y += 8
	sprite.start_anim(vm.args[1])
	var index: int = palette_of_tag(vm.table("gParticlesColorBlendTable")[vm.args[2]][0])
	if index != 0xFF:
		sprite.palette = index
	var x_diff: int = -32 if vm.args[0] == 0 else 32
	sprite.data[0] = 40
	sprite.data[1] = sprite.x
	sprite.data[2] = x_diff + sprite.data[1]
	sprite.data[3] = sprite.y
	sprite.data[4] = sprite.data[3] - 40
	init_anim_linear_translation(sprite)
	sprite.data[5] = vm.args[3]
	sprite.callback = anim_slow_flying_music_notes_step


func anim_slow_flying_music_notes_step(sprite: Gen3BattleSprite) -> void: # `AnimSlowFlyingMusicNotes_Step`
	if not anim_translate_linear(sprite):
		var x_diff: int = sine(sprite.data[5], 8)
		if sprite.x2 < 0:
			x_diff = -x_diff
		sprite.x2 += x_diff
		sprite.y2 += sine(sprite.data[5], 4)
		sprite.data[5] = sprite.data[5] + 8 & 0xFF
	else:
		destroy_anim_sprite(sprite)


func set_sprite_next_to_mon_head(battler: int, sprite: Gen3BattleSprite) -> void: # `SetSpriteNextToMonHead`
	if get_battler_side(battler) == B_SIDE_PLAYER:
		sprite.x = get_battler_sprite_coord_attr(battler, COORD_ATTR_RIGHT) + 8
	else:
		sprite.x = get_battler_sprite_coord_attr(battler, COORD_ATTR_LEFT) - 8
	sprite.y = get_battler_sprite_coord(battler, COORD_Y_PIC_OFFSET) - s16(get_battler_sprite_coord_attr(battler, COORD_ATTR_HEIGHT)) / 4


func anim_thought_bubble(sprite: Gen3BattleSprite) -> void: # `AnimThoughtBubble`
	var battler: int = 0
	if vm.args[0] == 0:
		battler = vm.attacker
	else:
		battler = vm.target
	set_sprite_next_to_mon_head(battler, sprite)
	var anim_num: int = 0 if get_battler_side(battler) == B_SIDE_PLAYER else 1
	sprite.data[0] = vm.args[1]
	sprite.data[1] = anim_num + 2
	sprite.start_anim(anim_num)
	store_sprite_callback_in_data6(sprite, anim_thought_bubble_step)
	sprite.callback = run_stored_callback_when_anim_ends


func anim_thought_bubble_step(sprite: Gen3BattleSprite) -> void: # `AnimThoughtBubble_Step`
	sprite.data[0] -= 1
	if sprite.data[0] == 0:
		store_sprite_callback_in_data6(sprite, destroy_anim_sprite)
		sprite.start_anim(sprite.data[1])
		sprite.callback = run_stored_callback_when_anim_ends


func anim_metronome_finger(sprite: Gen3BattleSprite) -> void: # `AnimMetronomeFinger`
	var battler: int = 0
	if vm.args[0] == 0:
		battler = vm.attacker
	else:
		battler = vm.target
	set_sprite_next_to_mon_head(battler, sprite)
	sprite.data[0] = 0
	store_sprite_callback_in_data6(sprite, anim_metronome_finger_step)
	sprite.callback = run_stored_callback_when_affine_anim_ends


func anim_metronome_finger_step(sprite: Gen3BattleSprite) -> void: # `AnimMetronomeFinger_Step`
	sprite.data[0] += 1
	if sprite.data[0] > 16:
		sprite.start_affine(1)
		store_sprite_callback_in_data6(sprite, destroy_sprite_and_matrix)
		sprite.callback = run_stored_callback_when_affine_anim_ends


func anim_follow_me_finger(sprite: Gen3BattleSprite) -> void: # `AnimFollowMeFinger`
	var battler: int = 0
	if vm.args[0] == 0:
		battler = vm.attacker
	else:
		battler = vm.target
	sprite.x = get_battler_sprite_coord(battler, COORD_X)
	sprite.y = get_battler_sprite_coord_attr(battler, COORD_ATTR_TOP)
	if sprite.y <= 9:
		sprite.y = 10
	sprite.data[0] = 1
	sprite.data[1] = 0
	sprite.data[2] = sprite.subpriority
	sprite.data[3] = sprite.subpriority + 4
	sprite.data[4] = 0
	store_sprite_callback_in_data6(sprite, anim_follow_me_finger_step1)
	sprite.callback = run_stored_callback_when_affine_anim_ends


func anim_follow_me_finger_step1(sprite: Gen3BattleSprite) -> void: # `AnimFollowMeFinger_Step1`
	sprite.data[4] += 1
	if sprite.data[4] > 12:
		sprite.callback = anim_follow_me_finger_step2


func anim_follow_me_finger_step2(sprite: Gen3BattleSprite) -> void: # `AnimFollowMeFinger_Step2`
	sprite.data[1] += 4
	if sprite.data[1] > 254:
		sprite.data[0] -= 1
		if sprite.data[0] == 0:
			sprite.x2 = 0
			sprite.callback = anim_metronome_finger_step
			return
		else:
			sprite.data[1] &= 0xFF
	if sprite.data[1] > 0x4F:
		sprite.subpriority = sprite.data[3]
	if sprite.data[1] > 0x9F:
		sprite.subpriority = sprite.data[2]
	var x1: int = SINE[sprite.data[1]]
	var x2: int = x1 >> 3
	sprite.x2 = (x1 >> 3) + (x2 >> 1)


func anim_taunt_finger(sprite: Gen3BattleSprite) -> void: # `AnimTauntFinger`
	var battler: int = 0
	if vm.args[0] == 0:
		battler = vm.attacker
	else:
		battler = vm.target
	set_sprite_next_to_mon_head(battler, sprite)
	if get_battler_side(battler) == B_SIDE_PLAYER:
		sprite.start_anim(0)
		sprite.data[0] = 2
	else:
		sprite.start_anim(1)
		sprite.data[0] = 3
	sprite.callback = anim_taunt_finger_step1


func anim_taunt_finger_step1(sprite: Gen3BattleSprite) -> void: # `AnimTauntFinger_Step1`
	sprite.data[1] += 1
	if sprite.data[1] > 10:
		sprite.data[1] = 0
		sprite.start_anim(sprite.data[0])
		store_sprite_callback_in_data6(sprite, anim_taunt_finger_step2)
		sprite.callback = run_stored_callback_when_anim_ends


func anim_taunt_finger_step2(sprite: Gen3BattleSprite) -> void: # `AnimTauntFinger_Step2`
	sprite.data[1] += 1
	if sprite.data[1] > 5:
		destroy_anim_sprite(sprite)
