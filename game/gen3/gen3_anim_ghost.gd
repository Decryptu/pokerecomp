class_name Gen3AnimGhost
extends Gen3AnimMotion # Ghost moves, as `battle_anim_*.c` writes them.

const SE_M_CONFUSE_RAY: int = 196


func anim_confuse_ray_ball_bounce(sprite: Gen3BattleSprite) -> void: # `AnimConfuseRayBallBounce`
	init_sprite_pos_to_anim_attacker(sprite, true)
	sprite.data[0] = vm.args[2]
	sprite.data[1] = sprite.x
	sprite.data[2] = get_battler_sprite_coord(vm.target, COORD_X_2)
	sprite.data[3] = sprite.y
	sprite.data[4] = get_battler_sprite_coord(vm.target, COORD_Y_PIC_OFFSET)
	init_anim_linear_translation_with_speed(sprite)
	sprite.callback = anim_confuse_ray_ball_bounce_step1
	sprite.data[6] = 16
	set_reg(BLDCNT, 0x3F40)
	set_reg(BLDALPHA, sprite.data[6])


func anim_confuse_ray_ball_bounce_step1(sprite: Gen3BattleSprite) -> void: # `AnimConfuseRayBallBounce_Step1`
	update_confuse_ray_ball_blend(sprite)
	if anim_translate_linear(sprite):
		sprite.callback = anim_confuse_ray_ball_bounce_step2
		return
	sprite.x2 += sine(sprite.data[5], 10)
	sprite.y2 += cosine(sprite.data[5], 15)
	var r2: int = sprite.data[5]
	sprite.data[5] = sprite.data[5] + 5 & 0xFF
	var r0: int = sprite.data[5]
	if r2 != 0 and r2 <= 196:
		return
	if r0 <= 0:
		return
	play(SE_M_CONFUSE_RAY, vm.custom_panning)


func anim_confuse_ray_ball_bounce_step2(sprite: Gen3BattleSprite) -> void: # `AnimConfuseRayBallBounce_Step2`
	sprite.data[0] = 1
	anim_translate_linear(sprite)
	sprite.x2 += sine(sprite.data[5], 10)
	sprite.y2 += cosine(sprite.data[5], 15)
	var r2: int = sprite.data[5]
	sprite.data[5] = sprite.data[5] + 5 & 0xFF
	var r0: int = sprite.data[5]
	if r2 == 0 or r2 > 196:
		if r0 > 0:
			play(SE_M_CONFUSE_RAY)
	if sprite.data[6] == 0:
		sprite.invisible = true
		sprite.callback = destroy_anim_sprite_and_disable_blend
	else:
		update_confuse_ray_ball_blend(sprite)


func update_confuse_ray_ball_blend(sprite: Gen3BattleSprite) -> void: # `UpdateConfuseRayBallBlend`
	if sprite.data[6] > 0xFF:
		sprite.data[6] += 1
		if sprite.data[6] == 0x10D:
			sprite.data[6] = 0
		return
	sprite.data[7] += 1
	if sprite.data[7] - 1 & 0xFF == 0:
		sprite.data[7] &= 0xFF00
		if sprite.data[7] & 0x100 != 0:
			sprite.data[6] += 1
		else:
			sprite.data[6] -= 1
		set_reg(BLDALPHA, (16 - sprite.data[6] << 8 | sprite.data[6]) & 0xFFFF)
		if sprite.data[6] == 0 or sprite.data[6] == 16:
			sprite.data[7] ^= 0x100
		if sprite.data[6] == 0:
			sprite.data[6] = 0x100


func anim_confuse_ray_ball_spiral(sprite: Gen3BattleSprite) -> void: # `AnimConfuseRayBallSpiral`
	init_sprite_pos_to_anim_target(sprite, true)
	sprite.callback = anim_confuse_ray_ball_spiral_step
	sprite.callback.call(sprite)


func anim_confuse_ray_ball_spiral_step(sprite: Gen3BattleSprite) -> void: # `AnimConfuseRayBallSpiral_Step`
	sprite.x2 = sine(sprite.data[0], 32)
	sprite.y2 = cosine(sprite.data[0], 8)
	var temp1: int = sprite.data[0] - 65 & 0xFFFF
	if temp1 <= 130:
		sprite.priority = 2
	else:
		sprite.priority = 1
	sprite.data[0] = sprite.data[0] + 19 & 0xFF
	sprite.data[2] += 80
	sprite.y2 += sprite.data[2] >> 8
	sprite.data[7] += 1
	if sprite.data[7] == 61:
		destroy_anim_sprite(sprite)


func anim_task_night_shade_clone(task_id: int) -> void: # `AnimTask_NightShadeClone`
	set_reg(BLDCNT, 0x3F40)
	set_reg(BLDALPHA, 0x1000)
	var sprite_id: int = get_anim_battler_sprite_id(ANIM_ATTACKER)
	prepare_battler_sprite_for_rot_scale(sprite_id, ST_OAM_OBJ_BLEND)
	set_sprite_rot_scale(sprite_id, 128, 128, 0)
	sprites[sprite_id].invisible = false
	tasks[task_id].data[0] = 128
	tasks[task_id].data[1] = vm.args[0]
	tasks[task_id].data[2] = 0
	tasks[task_id].data[3] = 16
	tasks[task_id].run = anim_task_night_shade_clone_step1


func anim_task_night_shade_clone_step1(task_id: int) -> void: # `AnimTask_NightShadeClone_Step1`
	tasks[task_id].data[10] += 1
	if tasks[task_id].data[10] == 3:
		tasks[task_id].data[10] = 0
		tasks[task_id].data[2] += 1
		tasks[task_id].data[3] -= 1
		set_reg(BLDALPHA, (tasks[task_id].data[3] << 8 | tasks[task_id].data[2]) & 0xFFFF)
		if tasks[task_id].data[2] != 9:
			return
		tasks[task_id].run = anim_task_night_shade_clone_step2


func anim_task_night_shade_clone_step2(task_id: int) -> void: # `AnimTask_NightShadeClone_Step2`
	if tasks[task_id].data[1] > 0:
		tasks[task_id].data[1] -= 1
		return
	var sprite_id: int = get_anim_battler_sprite_id(ANIM_ATTACKER)
	tasks[task_id].data[0] += 8
	if tasks[task_id].data[0] <= 0xFF:
		set_sprite_rot_scale(sprite_id, tasks[task_id].data[0], tasks[task_id].data[0], 0)
	else:
		reset_sprite_rot_scale(sprite_id)
		destroy_anim_visual_task(task_id)
		set_reg(BLDCNT, 0)
		set_reg(BLDALPHA, 0)


func anim_shadow_ball(sprite: Gen3BattleSprite) -> void: # `AnimShadowBall`
	var old_pos_x: int = sprite.x
	var old_pos_y: int = sprite.y
	sprite.x = get_battler_sprite_coord(vm.attacker, COORD_X_2)
	sprite.y = get_battler_sprite_coord(vm.attacker, COORD_Y_PIC_OFFSET)
	sprite.data[0] = 0
	sprite.data[1] = vm.args[0]
	sprite.data[2] = vm.args[1]
	sprite.data[3] = vm.args[2]
	sprite.data[4] = sprite.x << 4
	sprite.data[5] = sprite.y << 4
	sprite.data[6] = (old_pos_x - sprite.x << 4) / (vm.args[0] << 1)
	sprite.data[7] = (old_pos_y - sprite.y << 4) / (vm.args[0] << 1)
	sprite.callback = anim_shadow_ball_step


func anim_shadow_ball_step(sprite: Gen3BattleSprite) -> void: # `AnimShadowBall_Step`
	match sprite.data[0]:
		0:
			sprite.data[4] += sprite.data[6]
			sprite.data[5] += sprite.data[7]
			sprite.x = sprite.data[4] >> 4
			sprite.y = sprite.data[5] >> 4
			sprite.data[1] -= 1
			if sprite.data[1] <= 0:
				sprite.data[0] += 1
		1:
			sprite.data[2] -= 1
			if sprite.data[2] <= 0:
				sprite.data[1] = get_battler_sprite_coord(vm.target, COORD_X_2)
				sprite.data[2] = get_battler_sprite_coord(vm.target, COORD_Y_PIC_OFFSET)
				sprite.data[4] = sprite.x << 4
				sprite.data[5] = sprite.y << 4
				sprite.data[6] = (sprite.data[1] - sprite.x << 4) / sprite.data[3]
				sprite.data[7] = (sprite.data[2] - sprite.y << 4) / sprite.data[3]
				sprite.data[0] += 1
		2:
			sprite.data[4] += sprite.data[6]
			sprite.data[5] += sprite.data[7]
			sprite.x = sprite.data[4] >> 4
			sprite.y = sprite.data[5] >> 4
			sprite.data[3] -= 1
			if sprite.data[3] <= 0:
				sprite.x = get_battler_sprite_coord(vm.target, COORD_X_2)
				sprite.y = get_battler_sprite_coord(vm.target, COORD_Y_PIC_OFFSET)
				sprite.data[0] += 1
		3:
			destroy_sprite_and_matrix(sprite)


func anim_lick(sprite: Gen3BattleSprite) -> void: # `AnimLick`
	init_sprite_pos_to_anim_target(sprite, true)
	sprite.callback = anim_lick_step


func anim_lick_step(sprite: Gen3BattleSprite) -> void: # `AnimLick_Step`
	var r5: bool = false
	var r6: bool = false
	if sprite.anim.ended:
		if not sprite.invisible:
			sprite.invisible = true
		match sprite.data[0]:
			0:
				if sprite.data[1] == 2:
					r5 = true
			1:
				if sprite.data[1] == 4:
					r5 = true
			_:
				r6 = true
		if r5:
			sprite.invisible = not sprite.invisible
			sprite.data[2] += 1
			sprite.data[1] = 0
			if sprite.data[2] == 5:
				sprite.data[2] = 0
				sprite.data[0] += 1
		elif r6:
			destroy_anim_sprite(sprite)
		else:
			sprite.data[1] += 1


func anim_task_nightmare_clone(task_id: int) -> void: # `AnimTask_NightmareClone`
	var task: Gen3BattleTask = tasks[task_id]
	task.data[0] = clone_battler_sprite_with_blend(ANIM_TARGET)
	if task.data[0] < 0:
		destroy_anim_visual_task(task_id)
		return
	task.data[1] = 0
	task.data[2] = 15
	task.data[3] = 2
	task.data[4] = 0
	set_reg(BLDCNT, 0x3F40)
	set_reg(BLDALPHA, (task.data[3] << 8 | task.data[2]) & 0xFFFF)
	sprites[task.data[0]].data[0] = 80
	if get_battler_side(vm.target) == B_SIDE_PLAYER:
		sprites[task.data[0]].data[1] = -144
		sprites[task.data[0]].data[2] = 112
	else:
		sprites[task.data[0]].data[1] = 144
		sprites[task.data[0]].data[2] = -112
	sprites[task.data[0]].data[3] = 0
	sprites[task.data[0]].data[4] = 0
	store_sprite_callback_in_data6(sprites[task.data[0]], Callable())
	sprites[task.data[0]].callback = translate_sprite_linear_fixed_point
	task.run = anim_task_nightmare_clone_step


func anim_task_nightmare_clone_step(task_id: int) -> void: # `AnimTask_NightmareClone_Step`
	var task: Gen3BattleTask = tasks[task_id]
	match task.data[4]:
		0:
			task.data[1] += 1
			task.data[5] = task.data[1] & 3
			if task.data[5] == 1:
				if task.data[2] > 0:
					task.data[2] -= 1
			if task.data[5] == 3:
				if task.data[3] <= 15:
					task.data[3] += 1
			set_reg(BLDALPHA, (task.data[3] << 8 | task.data[2]) & 0xFFFF)
			if not (task.data[3] != 16 or task.data[2] != 0):
				if task.data[1] > 80:
					destroy_sprite_with_active_sheet(sprites[task.data[0]])
					task.data[4] = 1
		1:
			task.data[6] += 1
			if task.data[6] > 1:
				set_reg(BLDCNT, 0)
				set_reg(BLDALPHA, 0)
				task.data[4] += 1
		2:
			destroy_anim_visual_task(task_id)


func anim_task_spite_target_shadow(task_id: int) -> void: # `AnimTask_SpiteTargetShadow`
	var task: Gen3BattleTask = tasks[task_id]
	task.data[15] = 0
	task.run = anim_task_spite_target_shadow_step1
	task.run.call(task_id)


func anim_task_spite_target_shadow_step1(task_id: int) -> void: # `AnimTask_SpiteTargetShadow_Step1`
	var start_line: int = 0
	var task: Gen3BattleTask = tasks[task_id]
	var position: int = get_battler_sprite_bg_priority_rank(vm.target)
	match task.data[15]:
		0:
			task.data[14] = palette.alloc_sprite(ANIM_TAG_BENT_SPOON)
			if task.data[14] == 0xFF or task.data[14] == 0xF:
				destroy_anim_visual_task(task_id)
			else:
				task.data[0] = clone_battler_sprite_with_blend(ANIM_TARGET)
				if task.data[0] < 0:
					free_palette(ANIM_TAG_BENT_SPOON)
					destroy_anim_visual_task(task_id)
				else:
					var mask2: int = 0
					sprites[task.data[0]].palette = task.data[14]
					sprites[task.data[0]].blend = ST_OAM_OBJ_NORMAL
					sprites[task.data[0]].priority = 3
					sprites[task.data[0]].invisible = vm.battlers[vm.target].invisible
					task.data[1] = 0
					task.data[2] = 0
					task.data[3] = 16
					task.data[13] = get_anim_battler_sprite_id(ANIM_TARGET)
					task.data[4] = (sprites[task.data[13]].palette + 16) * 16
					if position == 1:
						var mask: int = 0x200
						mask2 = s16(mask)
					else:
						var mask: int = 0x400
						mask2 = s16(mask)
					clear_reg_bits(DISPCNT, mask2)
					task.data[15] += 1
		1:
			task.data[14] = (task.data[14] + 16) * 16
			show_palette(task.data[4], task.data[14], 16)
			palette.blend(task.data[4], 16, 10, 0x3C0D)
			task.data[15] += 1
		2:
			start_line = sprites[task.data[13]].y + sprites[task.data[13]].y2 - 32
			if start_line < 0:
				start_line = 0
			if position == 1:
				task.data[10] = vm.scanlines.wave(start_line, start_line + 64 & 0xFF, 2, 6, 0, 4, 1)
			else:
				task.data[10] = vm.scanlines.wave(start_line, start_line + 64 & 0xFF, 2, 6, 0, 8, 1)
			task.data[15] += 1
		3:
			if position == 1:
				set_reg(BLDCNT, 0x3F42)
			else:
				set_reg(BLDCNT, 0x3F44)
			set_reg(BLDALPHA, 0x1000)
			task.data[15] += 1
		4:
			if position == 1:
				set_reg_bits(DISPCNT, 0x200)
			else:
				set_reg_bits(DISPCNT, 0x400)
			task.run = anim_task_spite_target_shadow_step2
			task.data[15] += 1
		_:
			task.data[15] += 1


func anim_task_spite_target_shadow_step2(task_id: int) -> void: # `AnimTask_SpiteTargetShadow_Step2`
	var task: Gen3BattleTask = tasks[task_id]
	task.data[1] += 1
	task.data[5] = task.data[1] & 1
	if task.data[5] == 0:
		task.data[2] = SINE[task.data[1]] / 18
	if task.data[5] == 1:
		task.data[3] = 16 - SINE[task.data[1]] / 18
	set_reg(BLDALPHA, (task.data[3] << 8 | task.data[2]) & 0xFFFF)
	if task.data[1] == 128:
		task.data[15] = 0
		task.run = anim_task_spite_target_shadow_step3
		task.run.call(task_id)


func anim_task_spite_target_shadow_step3(task_id: int) -> void: # `AnimTask_SpiteTargetShadow_Step3`
	var task: Gen3BattleTask = tasks[task_id]
	var rank: int = get_battler_sprite_bg_priority_rank(vm.target)
	match task.data[15]:
		0:
			vm.scanlines.state = 3
			task.data[14] = get_anim_battler_sprite_id(ANIM_TARGET)
			if rank == 1:
				clear_reg_bits(DISPCNT, 0x200)
			else:
				clear_reg_bits(DISPCNT, 0x400)
		1:
			palette.blend(task.data[4], 16, 0, 0x3C0D)
		2:
			sprites[task.data[14]].invisible = true
			destroy_sprite_with_active_sheet(sprites[task.data[0]])
			free_palette(ANIM_TAG_BENT_SPOON)
			set_reg(BLDCNT, 0)
			set_reg(BLDALPHA, 0)
			if rank == 1:
				set_reg_bits(DISPCNT, 0x200)
			else:
				set_reg_bits(DISPCNT, 0x400)
			destroy_anim_visual_task(task_id)
	task.data[15] += 1


func anim_task_ghost_get_out(task_id: int) -> void: # `AnimTask_GhostGetOut`
	var task: Gen3BattleTask = tasks[task_id]
	task.data[15] = 0
	task.run = anim_task_ghost_get_out_step1
	task.run.call(task_id)


func anim_task_ghost_get_out_step1(task_id: int) -> void: # `AnimTask_GhostGetOut_Step1`
	var task: Gen3BattleTask = tasks[task_id]
	var first: bool = get_battler_sprite_bg_priority_rank(vm.attacker) == 1
	match task.data[15]:
		0:
			_begin_get_out(task)
		1:
			task.data[1] += 1
			if task.data[1] & 1 != 0:
				return
			_blend_ghost(task, task.data[2])
			if task.data[2] <= 11:
				task.data[2] += 1
				return
			_blend_layer(task, 0x3F44, 0, 16)
		2:
			_load_scary_face()
		4:
			task.data[1] += 1
			if task.data[1] & 1 != 0:
				return
			task.data[2] += 1
			task.data[3] -= 1
			set_reg(BLDALPHA, task.data[3] << 8 | task.data[2])
			if task.data[3] != 0:
				return
			_blend_layer(task, 0x3F42, 0, 16)
			set_anim_bg_attribute(1, BG_ANIM_PRIORITY, 1)
			set_anim_bg_attribute(2, BG_ANIM_PRIORITY, 2)
		5:
			clear_reg_bits(DISPCNT, 0x200 if first else 0x400)
		6:
			var top: int = maxi(sprites[task.data[4]].y + sprites[task.data[4]].y2 - 32, 0)
			task.data[10] = vm.scanlines.wave(top, top + 64 & 0xFF, 4, 8, 0, 4 if first else 8, 1)
		7:
			palette.blend(task.data[7], 16, 12, 0x77FF)
			set_reg_bits(DISPCNT, 0x200 if first else 0x400)
			task.run = anim_task_ghost_get_out_step2
			task.data[15] = 0
	task.data[15] += 1


func _begin_get_out(task: Gen3BattleTask) -> void:
	set_anim_bg_attribute(1, BG_ANIM_PRIORITY, 2)
	set_anim_bg_attribute(2, BG_ANIM_PRIORITY, 1)
	task.data[1] = 0
	task.data[2] = 0
	task.data[3] = 16
	task.data[4] = get_anim_battler_sprite_id(ANIM_ATTACKER)
	var ghost: Gen3BattleSprite = sprites[task.data[4]]
	task.data[5] = ghost.priority
	task.data[6] = (ghost.palette + 16) * 16
	task.data[7] = 8 * 16
	ghost.blend = ST_OAM_OBJ_BLEND
	ghost.priority = 3


func _blend_ghost(task: Gen3BattleTask, coefficient: int) -> void:
	palette.blend(task.data[6], 16, coefficient, 0x66E0)
	palette.blend(task.data[7], 16, coefficient, 0x66E0)


func _blend_layer(task: Gen3BattleTask, control: int, over: int, under: int) -> void:
	task.data[1] = 0
	task.data[2] = over
	task.data[3] = under
	set_reg(BLDCNT, control)
	set_reg(BLDALPHA, under << 8 | over)


func _load_scary_face() -> void:
	set_anim_bg_attribute(2, BG_ANIM_CHAR_BASE_BLOCK, 1)
	set_anim_bg_attribute(2, BG_ANIM_SCREEN_SIZE, 0)
	layers[2].x = 0
	layers[2].y = 0
	var anim_bg: Vector3i = get_battle_anim_bg_data(2)
	anim_load_compressed_bg_tilemap_handle_contest(anim_bg, vm.table("gBattleAnimBgTilemap_ScaryFacePlayer"))
	anim_load_compressed_bg_gfx(anim_bg.x, vm.table("gBattleAnimBgImage_ScaryFace"), anim_bg.y)
	load_palette(vm.table("gBattleAnimBgPalette_ScaryFace"), anim_bg.z * 16, 32)


func anim_task_ghost_get_out_step2(task_id: int) -> void: # `AnimTask_GhostGetOut_Step2`
	var task: Gen3BattleTask = tasks[task_id]
	task.data[1] += 1
	task.data[8] = task.data[1] & 1
	if task.data[8] == 0:
		task.data[2] = SINE[task.data[1]] / 18
	else:
		task.data[3] = 16 - SINE[task.data[1]] / 18
	set_reg(BLDALPHA, (task.data[3] << 8 | task.data[2]) & 0xFFFF)
	if task.data[1] == 128:
		task.data[15] = 0
		task.run = anim_task_ghost_get_out_step3
		task.run.call(task_id)


func anim_task_ghost_get_out_step3(task_id: int) -> void: # `AnimTask_GhostGetOut_Step3`
	var task: Gen3BattleTask = tasks[task_id]
	match task.data[15]:
		0:
			vm.scanlines.state = 3
			palette.blend(task.data[7], 16, 12, 0x66E0)
		1:
			_blend_layer(task, 0x3F44, 16, 0)
		2:
			task.data[2] -= 1
			task.data[3] += 1
			set_reg(BLDALPHA, task.data[3] << 8 | task.data[2])
			if task.data[3] <= 15:
				return
			set_anim_bg_attribute(1, BG_ANIM_PRIORITY, 2)
			set_anim_bg_attribute(2, BG_ANIM_PRIORITY, 2)
		3:
			clear_battle_anim_bg(2)
			fill_palette(0, 9 * 16, 32)
			set_anim_bg_attribute(2, BG_ANIM_CHAR_BASE_BLOCK, 0)
			task.data[1] = 12
		4:
			_blend_ghost(task, task.data[1])
			if task.data[1] != 0:
				task.data[1] -= 1
				return
			_blend_layer(task, 0x3F44, 0, 16)
		5:
			sprites[task.data[4]].priority = task.data[5]
			sprites[task.data[4]].blend = ST_OAM_OBJ_NORMAL
			set_anim_bg_attribute(1, BG_ANIM_PRIORITY, 1)
			set_anim_bg_attribute(2, BG_ANIM_PRIORITY, 1)
			set_reg(BLDCNT, 0)
			set_reg(BLDALPHA, 0)
			destroy_anim_visual_task(task_id)
	task.data[15] += 1


func anim_destiny_bond_white_shadow(sprite: Gen3BattleSprite) -> void: # `AnimDestinyBondWhiteShadow`
	var battler1_x: int = 0
	var battler1_y: int = 0
	var battler2_x: int = 0
	var battler2_y: int = 0
	if vm.args[0] == 0:
		battler1_x = get_battler_sprite_coord(vm.attacker, COORD_X)
		battler1_y = get_battler_sprite_coord(vm.attacker, COORD_Y) + 28
		battler2_x = get_battler_sprite_coord(vm.target, COORD_X)
		battler2_y = get_battler_sprite_coord(vm.target, COORD_Y) + 28
	else:
		battler1_x = get_battler_sprite_coord(vm.target, COORD_X)
		battler1_y = get_battler_sprite_coord(vm.target, COORD_Y) + 28
		battler2_x = get_battler_sprite_coord(vm.attacker, COORD_X)
		battler2_y = get_battler_sprite_coord(vm.attacker, COORD_Y) + 28
	var y_diff: int = battler2_y - battler1_y
	sprite.data[0] = battler1_x * 16
	sprite.data[1] = battler1_y * 16
	sprite.data[2] = (battler2_x - battler1_x) * 16 / vm.args[1]
	sprite.data[3] = y_diff * 16 / vm.args[1]
	sprite.data[4] = vm.args[1]
	sprite.data[5] = battler2_x
	sprite.data[6] = battler2_y
	sprite.data[7] = sprite.data[4] / 2
	sprite.priority = 2
	sprite.x = battler1_x
	sprite.y = battler1_y
	sprite.callback = anim_destiny_bond_white_shadow_step
	sprite.invisible = true


func anim_destiny_bond_white_shadow_step(sprite: Gen3BattleSprite) -> void: # `AnimDestinyBondWhiteShadow_Step`
	if sprite.data[4] != 0:
		sprite.data[0] += sprite.data[2]
		sprite.data[1] += sprite.data[3]
		sprite.x = sprite.data[0] >> 4
		sprite.y = sprite.data[1] >> 4
		sprite.data[4] -= 1
		if sprite.data[4] == 0:
			sprite.data[0] = 0


func anim_task_destiny_bond_white_shadow(task_id: int) -> void: # `AnimTask_DestinyBondWhiteShadow`
	var sprite_id: int = 0
	var x: int = 0
	var y: int = 0
	var task: Gen3BattleTask = tasks[task_id]
	set_reg(BLDCNT, 0x3F40)
	set_reg(BLDALPHA, 0x1000)
	task.data[5] = 0
	task.data[6] = 0
	task.data[7] = 0
	task.data[8] = 0
	task.data[9] = 16
	task.data[10] = vm.args[0]
	var base_x: int = get_battler_sprite_coord(vm.attacker, COORD_X_2)
	var base_y: int = get_battler_sprite_coord_attr(vm.attacker, COORD_ATTR_BOTTOM)
	for battler: int in 4:
		if not is_contest() and battler != vm.attacker and battler != vm.attacker ^ 2 and is_battler_sprite_visible(battler):
			sprite_id = create_sprite(vm.template("gDestinyBondWhiteShadowSpriteTemplate"), base_x, base_y, 55)
			if sprite_id != 64:
				x = get_battler_sprite_coord(battler, COORD_X_2)
				y = get_battler_sprite_coord_attr(battler, COORD_ATTR_BOTTOM)
				sprites[sprite_id].data[0] = base_x << 4
				sprites[sprite_id].data[1] = base_y << 4
				sprites[sprite_id].data[2] = (x - base_x << 4) / vm.args[1]
				sprites[sprite_id].data[3] = (y - base_y << 4) / vm.args[1]
				sprites[sprite_id].data[4] = vm.args[1]
				sprites[sprite_id].data[5] = x
				sprites[sprite_id].data[6] = y
				sprites[sprite_id].callback = anim_destiny_bond_white_shadow_step
				task.data[task.data[12] + 13] = sprite_id
				task.data[12] += 1
	task.run = anim_task_destiny_bond_white_shadow_step


func anim_task_destiny_bond_white_shadow_step(task_id: int) -> void: # `AnimTask_DestinyBondWhiteShadow_Step`
	var task: Gen3BattleTask = tasks[task_id]
	match task.data[0]:
		0:
			_anim_task_destiny_bond_white_shadow_step_1(task)
		1:
			task.data[5] += 1
			if task.data[5] > 1:
				task.data[5] = 0
				task.data[7] += 1
				if task.data[7] & 1 != 0:
					if task.data[8] != 0:
						task.data[8] -= 1
				elif task.data[9] < 16:
					task.data[9] += 1
				set_reg(BLDALPHA, (task.data[9] << 8 | task.data[8]) & 0xFFFF)
				if task.data[8] == 0 and task.data[9] == 16:
					for i: int in range(task.data[12]):
						stage.destroy_sprite(sprites[task.data[i + 13]])
					task.data[0] += 1
		2:
			task.data[5] += 1
			if task.data[5] > 0:
				task.data[0] += 1
		3:
			set_reg(BLDCNT, 0)
			set_reg(BLDALPHA, 0)
			destroy_anim_visual_task(task_id)


func _anim_task_destiny_bond_white_shadow_step_1(task: Gen3BattleTask) -> void:
	if task.data[6] == 0:
		task.data[5] += 1
		if task.data[5] > 1:
			task.data[5] = 0
			task.data[7] += 1
			if task.data[7] & 1 != 0:
				if task.data[8] < 16:
					task.data[8] += 1
			elif task.data[9] != 0:
				task.data[9] -= 1
			set_reg(BLDALPHA, (task.data[9] << 8 | task.data[8]) & 0xFFFF)
			if task.data[7] >= 24:
				task.data[7] = 0
				task.data[6] = 1
	if task.data[10] != 0:
		task.data[10] -= 1
	elif task.data[6] != 0:
		task.data[0] += 1


func anim_task_curse_stretching_black_bg(task_id: int) -> void: # `AnimTask_CurseStretchingBlackBg`
	var start_x: int = 0
	stage.win_h[0] = 0
	stage.win_v[0] = 0
	set_reg(WININ, 0x3F3F)
	set_reg(WINOUT, 0x3F1F)
	set_reg(BLDCNT, 200)
	set_reg(BLDY, 16)
	if get_battler_side(vm.attacker) != B_SIDE_PLAYER:
		start_x = 40
	else:
		start_x = 200
	stage.win_h[0] = (start_x << 8 | start_x) & 0xFFFF
	var start_y: int = 40
	stage.win_v[0] = (start_y << 8 | start_y) & 0xFFFF
	var left_distance: int = start_x
	var right_distance: int = 240 - start_x
	var top_distance: int = start_y
	var bottom_distance: int = 72
	tasks[task_id].data[1] = left_distance
	tasks[task_id].data[2] = right_distance
	tasks[task_id].data[3] = top_distance
	tasks[task_id].data[4] = bottom_distance
	tasks[task_id].data[5] = start_x
	tasks[task_id].data[6] = start_y
	tasks[task_id].run = anim_task_curse_stretching_black_bg_step1


func anim_task_curse_stretching_black_bg_step1(task_id: int) -> void: # `AnimTask_CurseStretchingBlackBg_Step1`
	var left: int = 0
	var right: int = 0
	var top: int = 0
	var bottom: int = 0
	var selected_palettes: int = 0
	var step_value: int = tasks[task_id].data[0]
	tasks[task_id].data[0] += 1
	var left_distance: int = tasks[task_id].data[1]
	var right_distance: int = tasks[task_id].data[2]
	var top_distance: int = tasks[task_id].data[3]
	var bottom_distance: int = tasks[task_id].data[4]
	var start_x: int = tasks[task_id].data[5]
	var start_y: int = tasks[task_id].data[6]
	if step_value < 16:
		left = int(start_x - left_distance * 0.0625 * step_value) & 0xFFFF
		right = int(start_x + right_distance * 0.0625 * step_value) & 0xFFFF
		top = int(start_y - top_distance * 0.0625 * step_value) & 0xFFFF
		bottom = int(start_y + bottom_distance * 0.0625 * step_value) & 0xFFFF
	else:
		left = 0
		right = 240
		top = 0
		bottom = 112
		selected_palettes = get_battle_palettes_mask(true, false, false, false, false, false, false)
		palette.begin_fade(selected_palettes, 0, 16, 16, 0x0000)
		tasks[task_id].run = anim_task_curse_stretching_black_bg_step2
	stage.win_h[0] = (left << 8 | right) & 0xFFFF
	stage.win_v[0] = (top << 8 | bottom) & 0xFFFF


func anim_task_curse_stretching_black_bg_step2(task_id: int) -> void: # `AnimTask_CurseStretchingBlackBg_Step2`
	if not fading():
		stage.win_h[0] = 0
		stage.win_v[0] = 0
		set_reg(WININ, 0x3F3F)
		set_reg(WINOUT, 0x3F3F)
		set_reg(BLDCNT, 0)
		set_reg(BLDY, 0)
		destroy_anim_visual_task(task_id)


func anim_curse_nail(sprite: Gen3BattleSprite) -> void: # `AnimCurseNail`
	var x_delta: int = 0
	var x_delta2: int = 0
	init_sprite_pos_to_anim_attacker(sprite, true)
	if get_battler_side(vm.attacker) == B_SIDE_PLAYER:
		x_delta = 24
		x_delta2 = -2
		sprite.mirror = Gen3BattleSprite.FLIP_H
	else:
		x_delta = -24
		x_delta2 = 2
	sprite.x += x_delta
	sprite.data[1] = x_delta2
	sprite.data[0] = 60
	sprite.callback = anim_curse_nail_step1


func anim_curse_nail_step1(sprite: Gen3BattleSprite) -> void: # `AnimCurseNail_Step1`
	var var0: int = 0
	if sprite.data[0] > 0:
		sprite.data[0] -= 1
	else:
		sprite.x2 += sprite.data[1]
		var0 = sprite.x2 + 7 & 0xFFFF
		if var0 > 14:
			sprite.x += sprite.x2
			sprite.x2 = 0
			sprite.tile = (sprite.tile + 8) & 0xFFFF
			sprite.data[2] += 1
			if sprite.data[2] == 3:
				sprite.data[0] = 30
				sprite.callback = wait_anim_for_duration
				store_sprite_callback_in_data6(sprite, anim_curse_nail_step2)
			else:
				sprite.data[0] = 40


func anim_curse_nail_step2(sprite: Gen3BattleSprite) -> void: # `AnimCurseNail_Step2`
	if sprite.data[0] == 0:
		set_reg(BLDCNT, 0x3F40)
		set_reg(BLDALPHA, 16)
		sprite.data[0] += 1
		sprite.data[1] = 0
		sprite.data[2] = 0
	elif sprite.data[1] < 2:
		sprite.data[1] += 1
	else:
		sprite.data[1] = 0
		sprite.data[2] += 1
		set_reg(BLDALPHA, (16 - sprite.data[2] | sprite.data[2] << 8) & 0xFFFF)
		if sprite.data[2] == 16:
			sprite.invisible = true
			sprite.callback = anim_curse_nail_end


func anim_curse_nail_end(sprite: Gen3BattleSprite) -> void: # `AnimCurseNail_End`
	set_reg(BLDCNT, 0)
	set_reg(BLDALPHA, 0)
	stage.win_h[0] = 0
	stage.win_v[0] = 0
	destroy_anim_sprite(sprite)


func anim_ghost_status_sprite(sprite: Gen3BattleSprite) -> void: # `AnimGhostStatusSprite`
	var coeff_b: int = 0
	var coeff_a: int = 0
	sprite.x2 = sine(sprite.data[0], 12)
	if get_battler_side(vm.attacker) != B_SIDE_PLAYER:
		sprite.x2 = -sprite.x2
	sprite.data[0] = sprite.data[0] + 6 & 0xFF
	sprite.data[1] += 0x100
	sprite.y2 = -(sprite.data[1] >> 8)
	sprite.data[7] += 1
	if sprite.data[7] == 1:
		sprite.data[6] = 0x050B
		set_reg(BLDCNT, 0x3F40)
		set_reg(BLDALPHA, sprite.data[6])
	elif sprite.data[7] > 30:
		sprite.data[2] += 1
		coeff_b = sprite.data[6] >> 8
		coeff_a = sprite.data[6] & 0xFF
		coeff_b += 1
		if coeff_b > 16:
			coeff_b = 16
		coeff_a -= 1
		if s16(coeff_a) < 0:
			coeff_a = 0
		set_reg(BLDALPHA, (coeff_b << 8 | coeff_a) & 0xFFFF)
		sprite.data[6] = s16(coeff_b << 8 | coeff_a)
		if coeff_b == 16 and coeff_a == 0:
			sprite.invisible = true
			sprite.callback = anim_ghost_status_sprite_step


func anim_ghost_status_sprite_step(sprite: Gen3BattleSprite) -> void: # `AnimGhostStatusSprite_Step`
	set_reg(BLDCNT, 0)
	set_reg(BLDALPHA, 0)
	destroy_anim_sprite(sprite)


func anim_task_grudge_flames(task_id: int) -> void: # `AnimTask_GrudgeFlames`
	var task: Gen3BattleTask = tasks[task_id]
	task.data[0] = 0
	task.data[1] = 16
	task.data[9] = get_battler_sprite_coord(vm.attacker, COORD_X_2)
	task.data[10] = get_battler_y_coord_with_elevation(vm.attacker)
	task.data[11] = get_battler_sprite_coord_attr(vm.attacker, COORD_ATTR_WIDTH) / 2 + 8
	task.data[7] = 0
	task.data[5] = get_battler_sprite_bg_priority(vm.attacker)
	task.data[6] = get_battler_sprite_subpriority(vm.attacker) - 2
	task.data[3] = 0
	task.data[4] = 16
	set_reg(BLDCNT, 0x3F40)
	set_reg(BLDALPHA, 0x1000)
	task.data[8] = 0
	task.run = anim_task_grudge_flames_step


func anim_task_grudge_flames_step(task_id: int) -> void: # `AnimTask_GrudgeFlames_Step`
	var sprite_id: int = 0
	var task: Gen3BattleTask = tasks[task_id]
	match task.data[0]:
		0:
			for i: int in 6:
				sprite_id = create_sprite(vm.template("gGrudgeFlameSpriteTemplate"), task.data[9], task.data[10], task.data[6])
				if sprite_id != 64:
					sprites[sprite_id].data[0] = task_id
					sprites[sprite_id].data[1] = int(get_battler_side(vm.attacker) == B_SIDE_PLAYER)
					sprites[sprite_id].data[2] = s16(i * 42 & 0xFF)
					sprites[sprite_id].data[3] = task.data[11]
					sprites[sprite_id].data[5] = s16(i * 6)
					task.data[7] += 1
			task.data[0] += 1
		1:
			task.data[1] += 1
			if task.data[1] & 1 != 0:
				if task.data[3] < 14:
					task.data[3] += 1
			elif task.data[4] > 4:
				task.data[4] -= 1
			if task.data[3] == 14 and task.data[4] == 4:
				task.data[1] = 0
				task.data[0] += 1
			set_reg(BLDALPHA, (task.data[4] << 8 | task.data[3]) & 0xFFFF)
		2:
			task.data[1] += 1
			if task.data[1] > 30:
				task.data[1] = 0
				task.data[0] += 1
		3:
			_anim_task_grudge_flames_step_1(task)
		4:
			if task.data[7] == 0:
				task.data[0] += 1
		5:
			set_reg(BLDCNT, 0)
			set_reg(BLDALPHA, 0)
			destroy_anim_visual_task(task_id)


func _anim_task_grudge_flames_step_1(task: Gen3BattleTask) -> void:
	task.data[1] += 1
	if task.data[1] & 1 != 0:
		if task.data[3] > 0:
			task.data[3] -= 1
	elif task.data[4] < 16:
		task.data[4] += 1
	if task.data[3] == 0 and task.data[4] == 16:
		task.data[8] = 1
		task.data[0] += 1
	set_reg(BLDALPHA, (task.data[4] << 8 | task.data[3]) & 0xFFFF)


func anim_grudge_flame(sprite: Gen3BattleSprite) -> void: # `AnimGrudgeFlame`
	if sprite.data[1] == 0:
		sprite.data[2] += 2
	else:
		sprite.data[2] -= 2
	sprite.data[2] &= 0xFF
	sprite.x2 = sine(sprite.data[2], sprite.data[3])
	var index: int = sprite.data[2] - 65 & 0xFFFF
	if index < 127:
		sprite.priority = tasks[sprite.data[0]].data[5] + 1
	else:
		sprite.priority = tasks[sprite.data[0]].data[5]
	sprite.data[5] += 1
	sprite.data[6] = sprite.data[5] * 8 & 0xFF
	sprite.y2 = sine(sprite.data[6], 7)
	if tasks[sprite.data[0]].data[8] != 0:
		tasks[sprite.data[0]].data[7] -= 1
		stage.destroy_sprite(sprite)
