class_name Gen3AnimPsychic
extends Gen3AnimMotion # Psychic moves, as `battle_anim_*.c` writes them.

const B_SIDE_OPPONENT: int = 1
const SE_M_TELEPORT: int = 203


func anim_defensive_wall(sprite: Gen3BattleSprite) -> void: # `AnimDefensiveWall`
	if get_battler_side(vm.attacker) == B_SIDE_PLAYER or is_contest():
		sprite.priority = 2
		sprite.subpriority = 200
	if not is_contest():
		var battler_copy: int = get_battler_at_position(B_POSITION_OPPONENT_LEFT)
		var battler: int = battler_copy
		var rank: int = get_battler_sprite_bg_priority_rank(battler)
		var var0: int = 1
		var to_bg_2: int = int(rank ^ var0 != 0)
		if is_battler_sprite_visible(battler):
			move_battler_sprite_to_bg(battler, to_bg_2 != 0, false)
		battler = battler_copy ^ 2
		if is_battler_sprite_visible(battler):
			move_battler_sprite_to_bg(battler, to_bg_2 ^ var0 != 0, false)
	if is_double_battle():
		if get_battler_side(vm.attacker) == B_SIDE_PLAYER:
			sprite.x = 72
			sprite.y = 80
		else:
			sprite.x = 176
			sprite.y = 40
	else:
		if get_battler_side(vm.attacker) != B_SIDE_PLAYER:
			vm.args[0] = -vm.args[0]
		sprite.x = get_battler_sprite_coord(vm.attacker, COORD_X) + vm.args[0]
		sprite.y = get_battler_sprite_coord(vm.attacker, COORD_Y) + vm.args[1]
	sprite.data[0] = 0x100 + palette_of_tag(vm.args[2]) * 16
	if is_contest():
		sprite.y += 9
		sprite.callback = anim_defensive_wall_step2
		sprite.callback.call(sprite)
	else:
		sprite.callback = anim_defensive_wall_step1


func anim_defensive_wall_step1(sprite: Gen3BattleSprite) -> void: # `AnimDefensiveWall_Step1`
	var battler: int = get_battler_at_position(B_POSITION_OPPONENT_LEFT)
	if sprite.data[7] == 0:
		sprite.data[7] = 1
		return
	if is_battler_sprite_visible(battler):
		sprites[vm.battler_sprites[battler]].invisible = true
	battler = battler ^ 2
	if is_battler_sprite_visible(battler):
		sprites[vm.battler_sprites[battler]].invisible = true
	sprite.callback = anim_defensive_wall_step2
	sprite.callback.call(sprite)


func anim_defensive_wall_step2(sprite: Gen3BattleSprite) -> void: # `AnimDefensiveWall_Step2`
	set_reg(BLDALPHA, (16 - sprite.data[3] << 8 | sprite.data[3]) & 0xFFFF)
	if sprite.data[3] == 13:
		sprite.callback = anim_defensive_wall_step3
	else:
		sprite.data[3] += 1


func anim_defensive_wall_step3(sprite: Gen3BattleSprite) -> void: # `AnimDefensiveWall_Step3`
	var color_value: int = 0
	var start_offset: int = 0
	sprite.data[1] += 1
	if sprite.data[1] == 2:
		sprite.data[1] = 0
		start_offset = sprite.data[0] & 0xFFFF
		color_value = palette.faded_color(start_offset + 8)
		for i: int in range(8, 0, -1):
			palette.set_faded(start_offset + i, palette.faded_color(start_offset + i - 1))
		palette.set_faded(start_offset + 1, color_value)
		sprite.data[2] += 1
		if sprite.data[2] == 16:
			sprite.callback = anim_defensive_wall_step4


func anim_defensive_wall_step4(sprite: Gen3BattleSprite) -> void: # `AnimDefensiveWall_Step4`
	set_reg(BLDALPHA, (16 - sprite.data[3] << 8 | sprite.data[3]) & 0xFFFF)
	sprite.data[3] -= 1
	if sprite.data[3] == -1:
		var battler_copy: int = get_battler_at_position(B_POSITION_OPPONENT_LEFT)
		var battler: int = battler_copy
		if is_battler_sprite_visible(battler):
			sprites[vm.battler_sprites[battler]].invisible = false
		battler = battler_copy ^ 2
		if is_battler_sprite_visible(battler):
			sprites[vm.battler_sprites[battler]].invisible = false
		sprite.invisible = true
		sprite.callback = anim_defensive_wall_step5


func anim_defensive_wall_step5(sprite: Gen3BattleSprite) -> void: # `AnimDefensiveWall_Step5`
	var battler_copy: int = get_battler_at_position(B_POSITION_OPPONENT_LEFT)
	var battler: int = battler_copy
	var rank: int = get_battler_sprite_bg_priority_rank(battler)
	var var0: int = 1
	var to_bg2: bool = rank ^ var0 != 0
	if is_battler_sprite_visible(battler):
		reset_battle_anim_bg(to_bg2)
	battler = battler_copy ^ 2
	if is_battler_sprite_visible(battler):
		reset_battle_anim_bg(int(to_bg2) ^ var0 != 0)
	sprite.callback = destroy_anim_sprite


func anim_wall_sparkle(sprite: Gen3BattleSprite) -> void: # `AnimWallSparkle`
	if sprite.data[0] == 0:
		var ignore_offsets: bool = vm.args[3] != 0
		var respect_mon_pic_offsets: bool = false
		if not ignore_offsets:
			respect_mon_pic_offsets = true
		if is_double_battle():
			if get_battler_side(vm.attacker) == B_SIDE_PLAYER:
				sprite.x = 72 - vm.args[0]
				sprite.y = vm.args[1] + 80
			else:
				sprite.x = vm.args[0] + 176
				sprite.y = vm.args[1] + 40
		elif vm.args[2] == ANIM_ATTACKER:
			init_sprite_pos_to_anim_attacker(sprite, respect_mon_pic_offsets)
		else:
			init_sprite_pos_to_anim_target(sprite, respect_mon_pic_offsets)
		sprite.data[0] += 1
	elif sprite.anim.ended or sprite.affine.ended:
		destroy_sprite_and_matrix(sprite)


func anim_bent_spoon(sprite: Gen3BattleSprite) -> void: # `AnimBentSpoon`
	sprite.x = get_battler_sprite_coord(vm.attacker, COORD_X_2)
	sprite.y = get_battler_sprite_coord(vm.attacker, COORD_Y_PIC_OFFSET)
	if get_battler_side(vm.attacker) != B_SIDE_PLAYER:
		sprite.start_anim(1)
		sprite.x -= 40
		sprite.y += 10
		sprite.data[1] = -1
	else:
		sprite.x += 40
		sprite.y -= 10
		sprite.data[1] = 1
	store_sprite_callback_in_data6(sprite, destroy_anim_sprite)
	sprite.callback = run_stored_callback_when_anim_ends


func anim_question_mark(sprite: Gen3BattleSprite) -> void: # `AnimQuestionMark`
	var x: int = get_battler_sprite_coord_attr(vm.attacker, COORD_ATTR_WIDTH) / 2
	var y: int = get_battler_sprite_coord_attr(vm.attacker, COORD_ATTR_HEIGHT) / -2
	if get_battler_side(vm.attacker) == B_SIDE_OPPONENT:
		x = -x
	sprite.x = get_battler_sprite_coord(vm.attacker, COORD_X_2) + x
	sprite.y = get_battler_sprite_coord(vm.attacker, COORD_Y_PIC_OFFSET) + y
	if sprite.y < 16:
		sprite.y = 16
	store_sprite_callback_in_data6(sprite, anim_question_mark_step1)
	sprite.callback = run_stored_callback_when_anim_ends


func anim_question_mark_step1(sprite: Gen3BattleSprite) -> void: # `AnimQuestionMark_Step1`
	sprite.affine_mode = ST_OAM_AFFINE_NORMAL
	sprite.affine.anims = vm.table("sAffineAnims_QuestionMark")
	sprite.data[0] = 0
	sprite.init_affine()
	sprite.callback = anim_question_mark_step2


func anim_question_mark_step2(sprite: Gen3BattleSprite) -> void: # `AnimQuestionMark_Step2`
	match sprite.data[0]:
		0:
			if sprite.affine.ended:
				sprite.affine_mode = ST_OAM_AFFINE_OFF
				sprite.data[1] = 18
				sprite.data[0] += 1
		1:
			sprite.data[1] -= 1
			if sprite.data[1] == -1:
				destroy_anim_sprite(sprite)


func anim_task_meditate_stretch_attacker(task_id: int) -> void: # `AnimTask_MeditateStretchAttacker`
	var task: Gen3BattleTask = tasks[task_id]
	var sprite_id: int = get_anim_battler_sprite_id(ANIM_ATTACKER)
	task.data[0] = sprite_id
	prepare_affine_anim_in_task_data(task, sprite_id, vm.table("sAffineAnim_MeditateStretchAttacker"))
	task.run = anim_task_meditate_stretch_attacker_step


func anim_task_meditate_stretch_attacker_step(task_id: int) -> void: # `AnimTask_MeditateStretchAttacker_Step`
	if not run_affine_anim_from_task_data(tasks[task_id]):
		destroy_anim_visual_task(task_id)


func anim_task_teleport(task_id: int) -> void: # `AnimTask_Teleport`
	var task: Gen3BattleTask = tasks[task_id]
	var sprite_id: int = get_anim_battler_sprite_id(ANIM_ATTACKER)
	task.data[0] = sprite_id
	task.data[1] = 0
	task.data[2] = 0
	task.data[3] = 4 if get_battler_side(vm.attacker) != B_SIDE_PLAYER else 8
	prepare_affine_anim_in_task_data(task, task.data[0], vm.table("sAffineAnim_Teleport"))
	task.run = anim_task_teleport_step


func anim_task_teleport_step(task_id: int) -> void: # `AnimTask_Teleport_Step`
	var task: Gen3BattleTask = tasks[task_id]
	match task.data[1]:
		0:
			run_affine_anim_from_task_data(task)
			task.data[2] += 1
			if task.data[2] > 19:
				task.data[1] += 1
		1:
			if task.data[3] != 0:
				sprites[task.data[0]].y2 -= 8
				task.data[3] -= 1
			else:
				sprites[task.data[0]].invisible = true
				sprites[task.data[0]].x = 272
				reset_sprite_rot_scale(task.data[0])
				destroy_anim_visual_task(task_id)


func anim_task_imprison_orbs(task_id: int) -> void: # `AnimTask_ImprisonOrbs`
	var task: Gen3BattleTask = tasks[task_id]
	task.data[3] = 16
	task.data[4] = 0
	task.data[13] = get_battler_sprite_coord(vm.attacker, COORD_X_2)
	task.data[14] = get_battler_sprite_coord(vm.attacker, COORD_Y_PIC_OFFSET)
	var var0: int = get_battler_sprite_coord_attr(vm.attacker, COORD_ATTR_WIDTH) / 3
	var var1: int = get_battler_sprite_coord_attr(vm.attacker, COORD_ATTR_HEIGHT) / 3
	task.data[12] = s16(var0 if var0 > var1 else var1)
	set_reg(BLDCNT, 0x3F40)
	set_reg(BLDALPHA, 16)
	task.run = anim_task_imprison_orbs_step


func anim_task_imprison_orbs_step(task_id: int) -> void: # `AnimTask_ImprisonOrbs_Step`
	var sprite_id: int = 0
	var task: Gen3BattleTask = tasks[task_id]
	match task.data[0]:
		0:
			task.data[1] += 1
			if task.data[1] > 8:
				task.data[1] = 0
				sprite_id = create_sprite(vm.template("gImprisonOrbSpriteTemplate"), task.data[13], task.data[14], 0)
				task.data[task.data[2] + 8] = sprite_id
				if sprite_id != 64:
					match task.data[2]:
						0:
							sprites[sprite_id].x2 = task.data[12]
							sprites[sprite_id].y2 = -task.data[12]
						1:
							sprites[sprite_id].x2 = -task.data[12]
							sprites[sprite_id].y2 = task.data[12]
						2:
							sprites[sprite_id].x2 = task.data[12]
							sprites[sprite_id].y2 = task.data[12]
						3:
							sprites[sprite_id].x2 = -task.data[12]
							sprites[sprite_id].y2 = -task.data[12]
				task.data[2] += 1
				if task.data[2] == 5:
					task.data[0] += 1
		1:
			if task.data[1] & 1 != 0:
				task.data[3] -= 1
			else:
				task.data[4] += 1
			set_reg(BLDALPHA, (task.data[4] << 8 | task.data[3]) & 0xFFFF)
			task.data[1] += 1
			if task.data[1] == 32:
				for i: int in range(8, 13):
					if task.data[i] != 64:
						stage.destroy_sprite(sprites[task.data[i]])
				task.data[0] += 1
		2:
			task.data[0] += 1
		3:
			set_reg(BLDALPHA, 0)
			set_reg(BLDCNT, 0)
			destroy_anim_visual_task(task_id)


func anim_red_x_step(sprite: Gen3BattleSprite) -> void: # `AnimRedX_Step`
	if sprite.data[1] > sprite.data[0] - 10:
		sprite.invisible = sprite.data[1] & 1 != 0
	if sprite.data[1] == sprite.data[0]:
		destroy_anim_sprite(sprite)
	sprite.data[1] += 1


func anim_red_x(sprite: Gen3BattleSprite) -> void: # `AnimRedX`
	if vm.args[0] == ANIM_ATTACKER:
		sprite.x = get_battler_sprite_coord(vm.attacker, COORD_X_2)
		sprite.y = get_battler_sprite_coord(vm.attacker, COORD_Y_PIC_OFFSET)
	sprite.data[0] = vm.args[1]
	sprite.callback = anim_red_x_step


func anim_task_skill_swap(task_id: int) -> void: # `AnimTask_SkillSwap`
	var task: Gen3BattleTask = tasks[task_id]
	if is_contest():
		var home: bool = vm.args[0] == ANIM_TARGET
		var side: Vector2i = Vector2i(COORD_ATTR_RIGHT, COORD_ATTR_TOP) if home else Vector2i(COORD_ATTR_LEFT, COORD_ATTR_BOTTOM)
		var inward := Vector2i(-8, 8) if home else Vector2i(8, -8)
		task.data[10] = -10 if home else 10
		for end: int in 2:
			var battler: int = vm.target if home == (end == 0) else vm.attacker
			task.data[11 + end * 2] = get_battler_sprite_coord_attr(battler, side.x) + inward.x
			task.data[12 + end * 2] = get_battler_sprite_coord_attr(battler, side.y) + inward.y
	elif vm.args[0] == 1:
		task.data[10] = -10
		task.data[11] = get_battler_sprite_coord_attr(vm.target, COORD_ATTR_LEFT) + 8
		task.data[12] = get_battler_sprite_coord_attr(vm.target, COORD_ATTR_TOP) + 8
		task.data[13] = get_battler_sprite_coord_attr(vm.attacker, COORD_ATTR_LEFT) + 8
		task.data[14] = get_battler_sprite_coord_attr(vm.attacker, COORD_ATTR_TOP) + 8
	else:
		task.data[10] = 10
		task.data[11] = get_battler_sprite_coord_attr(vm.attacker, COORD_ATTR_RIGHT) - 8
		task.data[12] = get_battler_sprite_coord_attr(vm.attacker, COORD_ATTR_BOTTOM) - 8
		task.data[13] = get_battler_sprite_coord_attr(vm.target, COORD_ATTR_RIGHT) - 8
		task.data[14] = get_battler_sprite_coord_attr(vm.target, COORD_ATTR_BOTTOM) - 8
	task.data[1] = 6
	task.run = anim_task_skill_swap_step


func anim_task_skill_swap_step(task_id: int) -> void: # `AnimTask_SkillSwap_Step`
	var sprite_id: int = 0
	var task: Gen3BattleTask = tasks[task_id]
	match task.data[0]:
		0:
			task.data[1] += 1
			if task.data[1] > 6:
				task.data[1] = 0
				sprite_id = create_sprite(vm.template("gSkillSwapOrbSpriteTemplate"), task.data[11], task.data[12], 0)
				if sprite_id != 64:
					sprites[sprite_id].data[0] = 16
					sprites[sprite_id].data[2] = task.data[13]
					sprites[sprite_id].data[4] = task.data[14]
					sprites[sprite_id].data[5] = task.data[10]
					init_anim_arc_translation(sprites[sprite_id])
					sprites[sprite_id].start_affine(task.data[2] & 3)
				task.data[2] += 1
				if task.data[2] == 12:
					task.data[0] += 1
		1:
			task.data[1] += 1
			if task.data[1] > 17:
				destroy_anim_visual_task(task_id)


func anim_skill_swap_orb(sprite: Gen3BattleSprite) -> void: # `AnimSkillSwapOrb`
	if translate_anim_horizontal_arc(sprite):
		stage.destroy_sprite(sprite)


func anim_task_extrasensory_distortion(task_id: int) -> void: # `AnimTask_ExtrasensoryDistortion`
	var scanline_params: int = 0
	var task: Gen3BattleTask = tasks[task_id]
	var y_offset: int = get_battler_y_coord_with_elevation(vm.target)
	task.data[14] = y_offset - 32
	match vm.args[0]:
		0:
			task.data[11] = 2
			task.data[12] = 5
			task.data[13] = 64
			task.data[15] = y_offset + 32
		1:
			task.data[11] = 2
			task.data[12] = 5
			task.data[13] = 192
			task.data[15] = y_offset + 32
		2:
			task.data[11] = 4
			task.data[12] = 4
			task.data[13] = 0
			task.data[15] = y_offset + 32
	if task.data[14] < 0:
		task.data[14] = 0
	if get_battler_sprite_bg_priority_rank(vm.target) == 1:
		task.data[10] = s16(layers[1].x)
		scanline_params = BG1HOFS
	else:
		task.data[10] = s16(layers[2].x)
		scanline_params = BG2HOFS
	for i: int in range(task.data[14], task.data[14] + 64 + 1):
		vm.scanlines.lines[0][i] = task.data[10] & 0xFFFF
		vm.scanlines.lines[1][i] = task.data[10] & 0xFFFF
	set_scanline(scanline_params)
	task.run = anim_task_extrasensory_distortion_step


func anim_task_extrasensory_distortion_step(task_id: int) -> void: # `AnimTask_ExtrasensoryDistortion_Step`
	var sine_index: int = 0
	var i: int = 0
	var task: Gen3BattleTask = tasks[task_id]
	match task.data[0]:
		0:
			sine_index = task.data[13]
			i = task.data[14]
			while i <= task.data[15]:
				var var2: int = (SINE[sine_index] if sine_index < SINE.size() else 0) >> task.data[12]
				if var2 > 0:
					var2 += task.data[1] & 3
				elif var2 < 0:
					var2 -= task.data[1] & 3
				vm.scanlines.lines[0][i] = task.data[10] + var2 & 0xFFFF
				vm.scanlines.lines[1][i] = task.data[10] + var2 & 0xFFFF
				sine_index += task.data[11]
				i += 1
			task.data[1] += 1
			if task.data[1] > 23:
				task.data[0] += 1
		1:
			vm.scanlines.state = 3
			task.data[0] += 1
		2:
			destroy_anim_visual_task(task_id)


func anim_task_transparent_clone_grow_and_shrink(task_id: int) -> void: # `AnimTask_TransparentCloneGrowAndShrink`
	var task: Gen3BattleTask = tasks[task_id]
	var sprite_id: int = clone_battler_sprite_with_blend(vm.args[0])
	if sprite_id < 0:
		destroy_anim_visual_task(task_id)
		return
	sprites[sprite_id].callback = Callable()
	sprites[sprite_id].affine_mode = ST_OAM_AFFINE_DOUBLE
	sprites[sprite_id].affine.paused = true
	sprites[sprite_id].subpriority += 1
	set_sprite_rot_scale(sprite_id, 256, 256, 0)
	sprites[sprite_id].center_to_corner()
	task.data[13] = get_anim_battler_sprite_id(vm.args[0])
	task.data[15] = sprite_id
	task.run = anim_task_transparent_clone_grow_and_shrink_step


func anim_task_transparent_clone_grow_and_shrink_step(task_id: int) -> void: # `AnimTask_TransparentCloneGrowAndShrink_Step`
	var task: Gen3BattleTask = tasks[task_id]
	match task.data[0]:
		0:
			task.data[1] += 4
			task.data[2] = 256 - (SINE[task.data[1]] >> 1)
			set_sprite_rot_scale(task.data[15], task.data[2], task.data[2], 0)
			set_battler_sprite_y_offset_from_other_y_scale(task.data[15], task.data[13])
			if task.data[1] == 48:
				task.data[0] += 1
		1:
			task.data[1] -= 4
			task.data[2] = 256 - (SINE[task.data[1]] >> 1)
			set_sprite_rot_scale(task.data[15], task.data[2], task.data[2], 0)
			set_battler_sprite_y_offset_from_other_y_scale(task.data[15], task.data[13])
			if task.data[1] == 0:
				task.data[0] += 1
		2:
			destroy_sprite_with_active_sheet(sprites[task.data[15]])
			task.data[0] += 1
		3:
			destroy_anim_visual_task(task_id)


func anim_psycho_boost(sprite: Gen3BattleSprite) -> void: # `AnimPsychoBoost`
	match sprite.data[0]:
		0:
			sprite.x = get_battler_sprite_coord(vm.attacker, COORD_X)
			sprite.y = get_battler_sprite_coord(vm.attacker, COORD_Y) + (12 if is_contest() else 0)
			sprite.data[1] = 8
			set_reg(BLDCNT, 0x3F40)
			set_reg(BLDALPHA, (16 - sprite.data[1] << 8 | sprite.data[1]) & 0xFFFF)
			sprite.data[0] += 1
		1:
			if sprite.affine.ended:
				play(SE_M_TELEPORT, battle_anim_adjust_panning(SOUND_PAN_ATTACKER))
				sprite.affine.change(1)
				sprite.data[0] += 1
		2:
			sprite.data[2] += 1
			if sprite.data[2] - 1 > 1:
				sprite.data[2] = 0
				sprite.data[1] -= 1
				set_reg(BLDALPHA, (16 - sprite.data[1] << 8 | sprite.data[1]) & 0xFFFF)
				if sprite.data[1] == 0:
					sprite.data[0] += 1
					sprite.invisible = true
			sprite.data[3] += 0x380
			sprite.y2 -= sprite.data[3] >> 8
			sprite.data[3] &= 0xFF
		3:
			set_reg(BLDCNT, 0)
			set_reg(BLDALPHA, 0)
			destroy_anim_sprite(sprite)
