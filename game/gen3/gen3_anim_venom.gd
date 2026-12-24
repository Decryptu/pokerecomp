class_name Gen3AnimVenom
extends Gen3AnimMotion # Bug, poison, dark and dragon moves, as `battle_anim_*.c` writes them.


func anim_megahorn_horn(sprite: Gen3BattleSprite) -> void: # `AnimMegahornHorn`
	if is_contest():
		sprite.start_affine(2)
		vm.args[2] = -vm.args[2]
		vm.args[0] = -vm.args[0]
	elif get_battler_side(vm.target) == B_SIDE_PLAYER:
		sprite.start_affine(1)
		vm.args[1] = -vm.args[1]
		vm.args[2] = -vm.args[2]
		vm.args[3] = -vm.args[3]
		vm.args[0] = -vm.args[0]
	sprite.x = get_battler_sprite_coord2(vm.target, COORD_X_2) + vm.args[0]
	sprite.y = get_battler_sprite_coord2(vm.target, COORD_Y_PIC_OFFSET) + vm.args[1]
	sprite.data[0] = vm.args[4]
	sprite.data[2] = get_battler_sprite_coord(vm.target, COORD_X_2) + vm.args[2]
	sprite.data[4] = get_battler_sprite_coord(vm.target, COORD_Y_PIC_OFFSET) + vm.args[3]
	sprite.callback = start_anim_linear_translation
	store_sprite_callback_in_data6(sprite, destroy_anim_sprite)


func anim_leech_life_needle(sprite: Gen3BattleSprite) -> void: # `AnimLeechLifeNeedle`
	if is_contest():
		vm.args[0] = -vm.args[0]
		sprite.start_affine(2)
	elif get_battler_side(vm.target) == B_SIDE_PLAYER:
		vm.args[1] = -vm.args[1]
		vm.args[0] = -vm.args[0]
		sprite.start_affine(1)
	sprite.x = get_battler_sprite_coord2(vm.target, COORD_X_2) + vm.args[0]
	sprite.y = get_battler_sprite_coord2(vm.target, COORD_Y_PIC_OFFSET) + vm.args[1]
	sprite.data[0] = vm.args[2]
	sprite.data[2] = get_battler_sprite_coord(vm.target, COORD_X_2)
	sprite.data[4] = get_battler_sprite_coord(vm.target, COORD_Y_PIC_OFFSET)
	sprite.callback = start_anim_linear_translation
	store_sprite_callback_in_data6(sprite, destroy_anim_sprite)


func anim_translate_web_thread(sprite: Gen3BattleSprite) -> void: # `AnimTranslateWebThread`
	if is_contest():
		vm.args[2] /= 2
	init_sprite_pos_to_anim_attacker(sprite, true)
	sprite.data[0] = vm.args[2]
	sprite.data[1] = sprite.x
	sprite.data[3] = sprite.y
	if vm.args[4] == 0:
		sprite.data[2] = get_battler_sprite_coord(vm.target, COORD_X_2)
		sprite.data[4] = get_battler_sprite_coord(vm.target, COORD_Y_PIC_OFFSET)
	else:
		var found: Vector2i = set_average_battler_positions(vm.target, 1)
		sprite.data[2] = found.x
		sprite.data[4] = found.y
	init_anim_linear_translation_with_speed(sprite)
	sprite.data[5] = vm.args[3]
	sprite.callback = anim_translate_web_thread_step


func anim_translate_web_thread_step(sprite: Gen3BattleSprite) -> void: # `AnimTranslateWebThread_Step`
	if anim_translate_linear(sprite):
		destroy_anim_sprite(sprite)
		return
	sprite.x2 += sine(sprite.data[6], sprite.data[5])
	sprite.data[6] = sprite.data[6] + 13 & 0xFF


func anim_string_wrap(sprite: Gen3BattleSprite) -> void: # `AnimStringWrap`
	var found: Vector2i = set_average_battler_positions(vm.target, 0)
	sprite.x = found.x
	sprite.y = found.y
	if get_battler_side(vm.attacker) != 0:
		sprite.x -= vm.args[0]
	else:
		sprite.x += vm.args[0]
	sprite.y += vm.args[1]
	if get_battler_side(vm.target) == B_SIDE_PLAYER:
		sprite.y += 8
	sprite.callback = anim_string_wrap_step


func anim_string_wrap_step(sprite: Gen3BattleSprite) -> void: # `AnimStringWrap_Step`
	sprite.data[0] += 1
	if sprite.data[0] == 3:
		sprite.data[0] = 0
		sprite.invisible = not sprite.invisible
	sprite.data[1] += 1
	if sprite.data[1] == 51:
		destroy_anim_sprite(sprite)


func anim_spider_web(sprite: Gen3BattleSprite) -> void: # `AnimSpiderWeb`
	set_reg(BLDCNT, 0x3F40)
	set_reg(BLDALPHA, 16)
	sprite.data[0] = 16
	sprite.callback = anim_spider_web_step


func anim_spider_web_step(sprite: Gen3BattleSprite) -> void: # `AnimSpiderWeb_Step`
	if sprite.data[2] < 20:
		sprite.data[2] += 1
	else:
		sprite.data[1] += 1
		if sprite.data[1] - 1 & 1 != 0:
			sprite.data[0] -= 1
			set_reg(BLDALPHA, (16 - sprite.data[0] << 8 | sprite.data[0]) & 0xFFFF)
			if sprite.data[0] == 0:
				sprite.invisible = true
				sprite.callback = anim_spider_web_end


func anim_spider_web_end(sprite: Gen3BattleSprite) -> void: # `AnimSpiderWeb_End`
	set_reg(BLDCNT, 0)
	set_reg(BLDALPHA, 0)
	destroy_anim_sprite(sprite)


func anim_translate_stinger(sprite: Gen3BattleSprite) -> void: # `AnimTranslateStinger`
	if is_contest():
		vm.args[2] = -vm.args[2]
	elif get_battler_side(vm.attacker) != 0:
		vm.args[2] = -vm.args[2]
		vm.args[1] = -vm.args[1]
		vm.args[3] = -vm.args[3]
	if not is_contest() and get_battler_side(vm.attacker) == get_battler_side(vm.target):
		if get_battler_position(vm.target) == B_POSITION_PLAYER_LEFT or get_battler_position(vm.target) == B_POSITION_OPPONENT_LEFT:
			vm.args[2] *= -1
			vm.args[0] *= -1
	init_sprite_pos_to_anim_attacker(sprite, true)
	var l_var_x: int = get_battler_sprite_coord(vm.target, COORD_X_2) + vm.args[2]
	var l_var_y: int = get_battler_sprite_coord(vm.target, COORD_Y_PIC_OFFSET) + vm.args[3]
	var rot: int = arc_tan2_neg(l_var_x - sprite.x, l_var_y - sprite.y)
	rot = (rot - 0x4000) & 0xFFFF
	try_set_sprite_rot_scale(sprite, false, 0x100, 0x100, rot)
	sprite.data[0] = vm.args[4]
	sprite.data[2] = l_var_x
	sprite.data[4] = l_var_y
	sprite.callback = start_anim_linear_translation
	store_sprite_callback_in_data6(sprite, destroy_anim_sprite)


func anim_missile_arc(sprite: Gen3BattleSprite) -> void: # `AnimMissileArc`
	init_sprite_pos_to_anim_attacker(sprite, true)
	if get_battler_side(vm.attacker) != 0:
		vm.args[2] = -vm.args[2]
	sprite.data[0] = vm.args[4]
	sprite.data[2] = get_battler_sprite_coord(vm.target, COORD_X_2) + vm.args[2]
	sprite.data[4] = get_battler_sprite_coord(vm.target, COORD_Y_PIC_OFFSET) + vm.args[3]
	sprite.data[5] = vm.args[5]
	init_anim_arc_translation(sprite)
	sprite.callback = anim_missile_arc_step
	sprite.invisible = true


func anim_missile_arc_step(sprite: Gen3BattleSprite) -> void: # `AnimMissileArc_Step`
	sprite.invisible = false
	if translate_anim_horizontal_arc(sprite):
		destroy_anim_sprite(sprite)
	else:
		var temp_data: PackedInt32Array = sprite.data.duplicate()
		var x2: int = sprite.x + sprite.x2
		var y2: int = sprite.y + sprite.y2
		if not translate_anim_horizontal_arc(sprite):
			var rotation: int = arc_tan2_neg(sprite.x + sprite.x2 - x2, sprite.y + sprite.y2 - y2)
			rotation = (rotation - 0x4000) & 0xFFFF
			try_set_sprite_rot_scale(sprite, false, 0x100, 0x100, rotation)
			for i: int in 8:
				sprite.data[i] = temp_data[i]


func anim_tail_glow_orb(sprite: Gen3BattleSprite) -> void: # `AnimTailGlowOrb`
	if vm.args[0] == ANIM_ATTACKER:
		sprite.x = get_battler_sprite_coord(vm.attacker, COORD_X_2)
		sprite.y = get_battler_sprite_coord(vm.attacker, COORD_Y_PIC_OFFSET) + 18
	else:
		sprite.x = get_battler_sprite_coord(vm.target, COORD_X_2)
		sprite.y = get_battler_sprite_coord(vm.target, COORD_Y_PIC_OFFSET) + 18
	store_sprite_callback_in_data6(sprite, destroy_sprite_and_matrix)
	sprite.callback = run_stored_callback_when_affine_anim_ends


func anim_task_attacker_fade_to_invisible(task_id: int) -> void: # `AnimTask_AttackerFadeToInvisible`
	tasks[task_id].data[0] = vm.args[0]
	var battler: int = vm.attacker
	tasks[task_id].data[1] = 16
	set_reg(BLDALPHA, 16)
	if get_battler_sprite_bg_priority_rank(battler) == 1:
		set_reg(BLDCNT, 0x3F42)
	else:
		set_reg(BLDCNT, 0x3F44)
	tasks[task_id].run = anim_task_attacker_fade_to_invisible_step


func anim_task_attacker_fade_to_invisible_step(task_id: int) -> void: # `AnimTask_AttackerFadeToInvisible_Step`
	var blend_a: int = tasks[task_id].data[1] >> 8
	var blend_b: int = tasks[task_id].data[1] & 0xFF
	if tasks[task_id].data[2] == tasks[task_id].data[0] & 0xFF:
		blend_a += 1
		blend_b -= 1
		tasks[task_id].data[1] = blend_a << 8 | blend_b
		set_reg(BLDALPHA, tasks[task_id].data[1])
		tasks[task_id].data[2] = 0
		if blend_a == 16:
			sprites[vm.battler_sprites[vm.attacker]].invisible = true
			destroy_anim_visual_task(task_id)
	else:
		tasks[task_id].data[2] += 1


func anim_task_attacker_fade_from_invisible(task_id: int) -> void: # `AnimTask_AttackerFadeFromInvisible`
	tasks[task_id].data[0] = vm.args[0]
	tasks[task_id].data[1] = 0x1000
	tasks[task_id].run = anim_task_attacker_fade_from_invisible_step
	set_reg(BLDALPHA, tasks[task_id].data[1])


func anim_task_attacker_fade_from_invisible_step(task_id: int) -> void: # `AnimTask_AttackerFadeFromInvisible_Step`
	var blend_a: int = tasks[task_id].data[1] >> 8
	var blend_b: int = tasks[task_id].data[1] & 0xFF
	if tasks[task_id].data[2] == tasks[task_id].data[0] & 0xFF:
		blend_a -= 1
		blend_b += 1
		tasks[task_id].data[1] = blend_a << 8 | blend_b
		set_reg(BLDALPHA, tasks[task_id].data[1])
		tasks[task_id].data[2] = 0
		if blend_a == 0:
			set_reg(BLDCNT, 0)
			set_reg(BLDALPHA, 0)
			destroy_anim_visual_task(task_id)
	else:
		tasks[task_id].data[2] += 1


func anim_task_init_attacker_fade_from_invisible(task_id: int) -> void: # `AnimTask_InitAttackerFadeFromInvisible`
	set_reg(BLDALPHA, 0x1000)
	if get_battler_sprite_bg_priority_rank(vm.attacker) == 1:
		set_reg(BLDCNT, 0x3F42)
	else:
		set_reg(BLDCNT, 0x3F44)
	destroy_anim_visual_task(task_id)


func anim_bite(sprite: Gen3BattleSprite) -> void: # `AnimBite`
	sprite.x += vm.args[0]
	sprite.y += vm.args[1]
	sprite.start_affine(vm.args[2])
	sprite.data[0] = vm.args[3]
	sprite.data[1] = vm.args[4]
	sprite.data[2] = vm.args[5]
	sprite.callback = anim_bite_step1


func anim_bite_step1(sprite: Gen3BattleSprite) -> void: # `AnimBite_Step1`
	sprite.data[4] += sprite.data[0]
	sprite.data[5] += sprite.data[1]
	sprite.x2 = sprite.data[4] >> 8
	sprite.y2 = sprite.data[5] >> 8
	sprite.data[3] += 1
	if sprite.data[3] == sprite.data[2]:
		sprite.callback = anim_bite_step2


func anim_bite_step2(sprite: Gen3BattleSprite) -> void: # `AnimBite_Step2`
	sprite.data[4] -= sprite.data[0]
	sprite.data[5] -= sprite.data[1]
	sprite.x2 = sprite.data[4] >> 8
	sprite.y2 = sprite.data[5] >> 8
	sprite.data[3] -= 1
	if sprite.data[3] == 0:
		destroy_sprite_and_matrix(sprite)


func anim_tear_drop(sprite: Gen3BattleSprite) -> void: # `AnimTearDrop`
	var battler: int = 0
	if vm.args[0] == ANIM_ATTACKER:
		battler = vm.attacker
	else:
		battler = vm.target
	var x_offset: int = 20
	sprite.tile = (sprite.tile + 4) & 0xFFFF
	match vm.args[1]:
		0:
			sprite.x = get_battler_sprite_coord_attr(battler, COORD_ATTR_RIGHT) - 8
			sprite.y = get_battler_sprite_coord_attr(battler, COORD_ATTR_TOP) + 8
		1:
			sprite.x = get_battler_sprite_coord_attr(battler, COORD_ATTR_RIGHT) - 14
			sprite.y = get_battler_sprite_coord_attr(battler, COORD_ATTR_TOP) + 16
		2:
			sprite.x = get_battler_sprite_coord_attr(battler, COORD_ATTR_LEFT) + 8
			sprite.y = get_battler_sprite_coord_attr(battler, COORD_ATTR_TOP) + 8
			sprite.start_affine(1)
			x_offset = -20
		3:
			sprite.x = get_battler_sprite_coord_attr(battler, COORD_ATTR_LEFT) + 14
			sprite.y = get_battler_sprite_coord_attr(battler, COORD_ATTR_TOP) + 16
			sprite.start_affine(1)
			x_offset = -20
	sprite.data[0] = 32
	sprite.data[2] = sprite.x + x_offset
	sprite.data[4] = sprite.y + 12
	sprite.data[5] = -12
	init_anim_arc_translation(sprite)
	sprite.callback = anim_tear_drop_step


func anim_tear_drop_step(sprite: Gen3BattleSprite) -> void: # `AnimTearDrop_Step`
	if translate_anim_horizontal_arc(sprite):
		destroy_sprite_and_matrix(sprite)


func anim_task_move_attacker_memento_shadow(task_id: int) -> void: # `AnimTask_MoveAttackerMementoShadow`
	var scanline_params: int = 0
	var anim_bg: Vector3i = Vector3i.ZERO
	var var0: int = 0
	var task: Gen3BattleTask = tasks[task_id]
	task.data[7] = get_battler_sprite_coord(vm.attacker, COORD_Y) + 31
	task.data[6] = get_battler_sprite_coord_attr(vm.attacker, COORD_ATTR_TOP) - 7
	task.data[5] = task.data[7]
	task.data[4] = task.data[6]
	task.data[13] = task.data[7] - task.data[6] << 8
	var pos: int = get_battler_sprite_coord(vm.attacker, COORD_X)
	task.data[14] = pos - 32
	task.data[15] = pos + 32
	if get_battler_side(vm.attacker) == B_SIDE_PLAYER:
		task.data[8] = -12
	else:
		task.data[8] = -64
	task.data[3] = get_battler_sprite_bg_priority_rank(vm.attacker)
	if task.data[3] == 1:
		anim_bg = get_battle_anim_bg1_data()
		task.data[10] = s16(layers[1].y)
		set_reg(BLDCNT, 0x3F42)
		fill_palette(0x0000, 0 + anim_bg.z * 16 & 0xFFFF, 32)
		scanline_params = BG1VOFS
		var0 = 2
		if not is_contest():
			layers[2].x += 240
	else:
		task.data[10] = s16(layers[2].y)
		set_reg(BLDCNT, 0x3F44)
		fill_palette(0x0000, 144, 32)
		scanline_params = BG2VOFS
		var0 = 4
		layers[1].x += 240
	task.data[11] = 0
	task.data[12] = 16
	task.data[0] = 0
	task.data[1] = 0
	task.data[2] = 0
	set_all_battlers_sprite_priority(3)
	for i: int in 112:
		vm.scanlines.lines[0][i] = task.data[10] & 0xFFFF
		vm.scanlines.lines[1][i] = task.data[10] & 0xFFFF
	set_scanline(scanline_params)
	set_reg(WINOUT, (0x3F00 | var0 ^ 63) & 0xFFFF)
	set_reg(WININ, 0x3F3F)
	stage.win_h[0] = (task.data[14] << 8 | task.data[15]) & 0xFFFF
	stage.win_v[0] = 160
	task.run = anim_task_move_attacker_memento_shadow_step


func anim_task_move_attacker_memento_shadow_step(task_id: int) -> void: # `AnimTask_MoveAttackerMementoShadow_Step`
	var task: Gen3BattleTask = tasks[task_id]
	match task.data[0]:
		0:
			task.data[1] += 1
			if task.data[1] > 1:
				task.data[1] = 0
				task.data[2] += 1
				if task.data[2] & 1 != 0:
					if task.data[11] != 12:
						task.data[11] += 1
				elif task.data[12] != 8:
					task.data[12] -= 1
				set_reg(BLDALPHA, (task.data[12] << 8 | task.data[11]) & 0xFFFF)
				if task.data[11] == 12 and task.data[12] == 8:
					task.data[0] += 1
		1:
			task.data[4] -= 8
			do_memento_shadow_effect(task)
			if task.data[4] < task.data[8]:
				task.data[0] += 1
		2:
			task.data[4] -= 8
			do_memento_shadow_effect(task)
			task.data[14] += 4
			task.data[15] -= 4
			if task.data[14] >= task.data[15]:
				task.data[14] = task.data[15]
			stage.win_h[0] = (task.data[14] << 8 | task.data[15]) & 0xFFFF
			if task.data[14] == task.data[15]:
				task.data[0] += 1
		3:
			vm.scanlines.state = 3
			task.data[0] += 1
		4:
			destroy_anim_visual_task(task_id)


func anim_task_move_target_memento_shadow(task_id: int) -> void: # `AnimTask_MoveTargetMementoShadow`
	var anim_bg: Vector3i = Vector3i.ZERO
	var scanline_params: int = 0
	var x: int = 0
	var task: Gen3BattleTask = tasks[task_id]
	match task.data[0]:
		0 when is_contest():
			stage.win_h[0] = 0
			stage.win_v[0] = 0
			set_reg(WININ, 0x3F3F)
			set_reg(WINOUT, 0x3F3F)
			destroy_anim_visual_task(task_id)
		0:
			task.data[3] = get_battler_sprite_bg_priority_rank(vm.target)
			if task.data[3] == 1:
				set_reg(BLDCNT, 0x3F42)
				layers[2].x += 240
			else:
				set_reg(BLDCNT, 0x3F44)
				layers[1].x += 240
			task.data[0] += 1
		1:
			if task.data[3] == 1:
				anim_bg = get_battle_anim_bg1_data()
				task.data[10] = s16(layers[1].y)
				fill_palette(0x0000, 0 + anim_bg.z * 16 & 0xFFFF, 32)
			else:
				task.data[10] = s16(layers[2].y)
				fill_palette(0x0000, 144, 32)
			set_all_battlers_sprite_priority(3)
			task.data[0] += 1
		2:
			task.data[7] = get_battler_sprite_coord(vm.target, COORD_Y) + 31
			task.data[6] = get_battler_sprite_coord_attr(vm.target, COORD_ATTR_TOP) - 7
			task.data[13] = task.data[7] - task.data[6] << 8
			x = get_battler_sprite_coord(vm.target, COORD_X)
			task.data[14] = x - 4
			task.data[15] = x + 4
			if get_battler_side(vm.target) == B_SIDE_PLAYER:
				task.data[8] = -12
			else:
				task.data[8] = -64
			task.data[4] = task.data[8]
			task.data[5] = task.data[8]
			task.data[11] = 12
			task.data[12] = 8
			task.data[0] += 1
		3:
			if task.data[3] == 1:
				scanline_params = BG1VOFS
			else:
				scanline_params = BG2VOFS
			for i: int in 112:
				vm.scanlines.lines[0][i] = task.data[10] + (159 - i) & 0xFFFF
				vm.scanlines.lines[1][i] = task.data[10] + (159 - i) & 0xFFFF
			set_scanline(scanline_params)
			task.data[0] += 1
		4:
			if task.data[3] == 1:
				set_reg(WINOUT, 0x3F3D)
			else:
				set_reg(WINOUT, 0x3F3B)
			set_reg(WININ, 0x3F3F)
			stage.win_h[0] = (task.data[14] << 8 | task.data[15]) & 0xFFFF
			stage.win_v[0] = 160
			task.data[0] = 0
			task.data[1] = 0
			task.data[2] = 0
			set_reg(BLDALPHA, 0x80C)
			task.run = anim_task_move_target_memento_shadow_step


func anim_task_move_target_memento_shadow_step(task_id: int) -> void: # `AnimTask_MoveTargetMementoShadow_Step`
	var task: Gen3BattleTask = tasks[task_id]
	match task.data[0]:
		0:
			task.data[5] += 8
			if task.data[5] >= task.data[7]:
				task.data[5] = task.data[7]
			do_memento_shadow_effect(task)
			if task.data[5] == task.data[7]:
				task.data[0] += 1
		1:
			if task.data[15] - task.data[14] < 0x40:
				task.data[14] -= 4
				task.data[15] += 4
			else:
				task.data[1] = 1
			stage.win_h[0] = (task.data[14] << 8 | task.data[15]) & 0xFFFF
			task.data[4] += 8
			if task.data[4] >= task.data[6]:
				task.data[4] = task.data[6]
			do_memento_shadow_effect(task)
			if task.data[4] == task.data[6] and task.data[1] != 0:
				task.data[1] = 0
				task.data[0] += 1
		2:
			task.data[1] += 1
			if task.data[1] > 1:
				task.data[1] = 0
				task.data[2] += 1
				if task.data[2] & 1 != 0:
					if task.data[11] != 0:
						task.data[11] -= 1
				elif task.data[12] < 16:
					task.data[12] += 1
				set_reg(BLDALPHA, (task.data[12] << 8 | task.data[11]) & 0xFFFF)
				if task.data[11] == 0 and task.data[12] == 16:
					task.data[0] += 1
		3:
			vm.scanlines.state = 3
			task.data[0] += 1
		4:
			stage.win_h[0] = 0
			stage.win_v[0] = 0
			set_reg(WININ, 0x3F3F)
			set_reg(WINOUT, 0x3F3F)
			destroy_anim_visual_task(task_id)


func do_memento_shadow_effect(task: Gen3BattleTask) -> void: # `DoMementoShadowEffect`
	var var0: int = 0
	var var1: int = 0
	var i: int = 0
	var var4: int = 0
	var var2: int = task.data[5] - task.data[4]
	if var2 != 0:
		var0 = task.data[13] / var2
		var1 = task.data[6] << 8
		for line: int in range(task.data[4]):
			vm.scanlines.lines[vm.scanlines.source][line] = task.data[10] - (line - 159) & 0xFFFF
		i = task.data[4]
		while i <= task.data[5]:
			if i >= 0:
				var var3: int = (var1 >> 8) - i
				vm.scanlines.lines[vm.scanlines.source][i] = var3 + task.data[10] & 0xFFFF
			var1 += var0
			i += 1
		var4 = task.data[10] - (i - 159)
		for line: int in range(i, task.data[7]):
			if line >= 0:
				vm.scanlines.lines[vm.scanlines.source][line] = var4 & 0xFFFF
				var4 -= 1
	else:
		var4 = task.data[10] + 159
		for line: int in 112:
			vm.scanlines.lines[0][line] = var4 & 0xFFFF
			vm.scanlines.lines[1][line] = var4 & 0xFFFF
			var4 -= 1


func set_all_battlers_sprite_priority(priority: int) -> void: # `SetAllBattlersSpritePriority`
	for i: int in 4:
		var sprite_id: int = get_anim_battler_sprite_id(i)
		if sprite_id != 255:
			sprites[sprite_id].priority = priority


func anim_task_init_memento_shadow(task_id: int) -> void: # `AnimTask_InitMementoShadow`
	var to_bg2: int = 1 if get_battler_sprite_bg_priority_rank(vm.attacker) ^ 1 != 0 else 0
	move_battler_sprite_to_bg(vm.attacker, to_bg2 != 0, true)
	sprites[vm.battler_sprites[vm.attacker]].invisible = false
	if is_battler_sprite_visible(vm.attacker ^ 2):
		move_battler_sprite_to_bg(vm.attacker ^ 2, to_bg2 ^ 1 != 0, true)
		sprites[vm.battler_sprites[vm.attacker ^ 2]].invisible = false
	destroy_anim_visual_task(task_id)


func anim_task_memento_handle_bg(task_id: int) -> void: # `AnimTask_MementoHandleBg`
	var to_bg2: bool = (1 if get_battler_sprite_bg_priority_rank(vm.attacker) ^ 1 != 0 else 0) != 0
	reset_battle_anim_bg(to_bg2)
	if is_battler_sprite_visible(vm.attacker ^ 2):
		reset_battle_anim_bg(int(to_bg2) ^ 1 != 0)
	destroy_anim_visual_task(task_id)


func anim_claw_slash(sprite: Gen3BattleSprite) -> void: # `AnimClawSlash`
	sprite.x += vm.args[0]
	sprite.y += vm.args[1]
	sprite.start_anim(vm.args[2])
	sprite.callback = run_stored_callback_when_anim_ends
	store_sprite_callback_in_data6(sprite, destroy_anim_sprite)


func anim_task_metallic_shine(task_id: int) -> void: # `AnimTask_MetallicShine`
	var task: Gen3BattleTask = tasks[task_id]
	open_mask(8, 12, 0)
	task.data[6] = int(raise_partner(vm.attacker))
	var sprite_id: int = get_anim_battler_sprite_id(ANIM_ATTACKER)
	task.data[0] = create_invisible_sprite_copy(vm.attacker, sprite_id, 0)
	var anim_bg: Vector3i = get_battle_anim_bg1_data()
	anim_load_compressed_bg_tilemap_handle_contest(anim_bg, vm.table("gMetalShineTilemap"))
	anim_load_compressed_bg_gfx(anim_bg.x, vm.table("gMetalShineGfx"))
	load_palette(vm.table("gMetalShinePalette"), anim_bg.z * 16, 32)
	layers[1].x = -sprites[sprite_id].x + 96
	layers[1].y = -sprites[sprite_id].y + 32
	var bank: int = 16 + sprites[sprite_id].palette
	if vm.args[1] == 0:
		set_grayscale_or_original_palette(bank, false)
	else:
		palette.blend(bank * 16, 16, 11, vm.args[2])
	task.data[1] = vm.args[0]
	task.data[2] = vm.args[1]
	task.data[3] = vm.args[2]
	task.run = anim_task_metallic_shine_step


func anim_task_metallic_shine_step(task_id: int) -> void: # `AnimTask_MetallicShine_Step`
	var task: Gen3BattleTask = tasks[task_id]
	task.data[10] += 4
	layers[1].x -= 4
	if task.data[10] != 128:
		return
	task.data[10] = 0
	layers[1].x += 128
	task.data[11] += 1
	if task.data[11] == 2:
		if task.data[1] == 0:
			set_grayscale_or_original_palette(16 + sprites[get_anim_battler_sprite_id(ANIM_ATTACKER)].palette, true)
		stage.destroy_sprite(sprites[task.data[0]])
		clear_battle_anim_bg(1)
		if task.data[6] == 1:
			sprites[vm.battler_sprites[vm.attacker ^ 2]].priority += 1
	elif task.data[11] == 3:
		close_mask()
		destroy_anim_visual_task(task_id)


func anim_task_set_grayscale_or_original_pal(task_id: int) -> void: # `AnimTask_SetGrayscaleOrOriginalPal`
	var sprite_id: int = 0
	var battler: int = 0
	var calc_sprite_id: bool = false
	var position: int = B_POSITION_PLAYER_LEFT
	match vm.args[0]:
		ANIM_ATTACKER, ANIM_TARGET, ANIM_ATK_PARTNER, ANIM_DEF_PARTNER:
			sprite_id = get_anim_battler_sprite_id(vm.args[0])
		4:
			position = B_POSITION_PLAYER_LEFT
			calc_sprite_id = true
		5:
			position = B_POSITION_PLAYER_RIGHT
			calc_sprite_id = true
		6:
			position = B_POSITION_OPPONENT_LEFT
			calc_sprite_id = true
		7:
			position = B_POSITION_OPPONENT_RIGHT
			calc_sprite_id = true
		_:
			sprite_id = 255
	if calc_sprite_id:
		battler = get_battler_at_position(position)
		if is_battler_sprite_visible(battler):
			sprite_id = vm.battler_sprites[battler]
		else:
			sprite_id = 255
	if sprite_id != 255:
		set_grayscale_or_original_palette(sprites[sprite_id].palette + 16 & 0xFFFF, vm.args[1] != 0)
	destroy_anim_visual_task(task_id)


func get_is_doom_desire_hit_turn(task_id: int) -> void: # `GetIsDoomDesireHitTurn`
	if vm.turn < 2:
		vm.args[7] = 0
	if vm.turn == 2:
		vm.args[7] = 1
	destroy_anim_visual_task(task_id)


func anim_outrage_flame(sprite: Gen3BattleSprite) -> void: # `AnimOutrageFlame`
	sprite.x = get_battler_sprite_coord(vm.attacker, COORD_X_2)
	sprite.y = get_battler_sprite_coord(vm.attacker, COORD_Y_PIC_OFFSET)
	if get_battler_side(vm.attacker) != B_SIDE_PLAYER:
		sprite.x -= vm.args[0]
		vm.args[3] = -vm.args[3]
		vm.args[4] = -vm.args[4]
	else:
		sprite.x += vm.args[0]
	sprite.y += vm.args[1]
	sprite.data[0] = vm.args[2]
	sprite.data[1] = vm.args[3]
	sprite.data[3] = vm.args[4]
	sprite.data[5] = vm.args[5]
	sprite.invisible = true
	store_sprite_callback_in_data6(sprite, destroy_sprite_and_matrix)
	sprite.callback = translate_sprite_linear_and_flicker


func start_dragon_fire_translation(sprite: Gen3BattleSprite) -> void: # `StartDragonFireTranslation`
	set_sprite_coords_to_anim_attacker_coords(sprite)
	sprite.data[2] = get_battler_sprite_coord(vm.target, COORD_X_2)
	sprite.data[4] = get_battler_sprite_coord(vm.target, COORD_Y_PIC_OFFSET)
	if get_battler_side(vm.attacker) != B_SIDE_PLAYER:
		sprite.x -= vm.args[1]
		sprite.y += vm.args[1]
		sprite.data[2] -= vm.args[2]
		sprite.data[4] += vm.args[3]
	else:
		sprite.x += vm.args[0]
		sprite.y += vm.args[1]
		sprite.data[2] += vm.args[2]
		sprite.data[4] += vm.args[3]
		sprite.start_anim(1)
	sprite.data[0] = vm.args[4]
	sprite.callback = start_anim_linear_translation
	store_sprite_callback_in_data6(sprite, destroy_sprite_and_matrix)


func anim_dragon_rage_fire_plume(sprite: Gen3BattleSprite) -> void: # `AnimDragonRageFirePlume`
	if vm.args[0] == ANIM_ATTACKER:
		sprite.x = get_battler_sprite_coord(vm.attacker, COORD_X)
		sprite.y = get_battler_sprite_coord(vm.attacker, COORD_Y)
	else:
		sprite.x = get_battler_sprite_coord(vm.target, COORD_X)
		sprite.y = get_battler_sprite_coord(vm.target, COORD_Y)
	set_anim_sprite_initial_x_offset(sprite, vm.args[1])
	sprite.y += vm.args[2]
	sprite.callback = run_stored_callback_when_anim_ends
	store_sprite_callback_in_data6(sprite, destroy_sprite_and_matrix)


func anim_dragon_fire_to_target(sprite: Gen3BattleSprite) -> void: # `AnimDragonFireToTarget`
	if get_battler_side(vm.attacker) != B_SIDE_PLAYER:
		sprite.start_affine(1)
	start_dragon_fire_translation(sprite)


func anim_dragon_dance_orb(sprite: Gen3BattleSprite) -> void: # `AnimDragonDanceOrb`
	sprite.x = get_battler_sprite_coord(vm.attacker, COORD_X_2)
	sprite.y = get_battler_sprite_coord(vm.attacker, COORD_Y_PIC_OFFSET)
	sprite.data[4] = 0
	sprite.data[5] = 1
	sprite.data[6] = vm.args[0]
	var r5: int = get_battler_sprite_coord_attr(vm.attacker, COORD_ATTR_HEIGHT)
	var r0: int = get_battler_sprite_coord_attr(vm.attacker, COORD_ATTR_WIDTH)
	if r5 > r0:
		sprite.data[7] = s16(r5 / 2)
	else:
		sprite.data[7] = s16(r0 / 2)
	sprite.x2 = cosine(sprite.data[6], sprite.data[7])
	sprite.y2 = sine(sprite.data[6], sprite.data[7])
	sprite.callback = anim_dragon_dance_orb_step


func anim_dragon_dance_orb_step(sprite: Gen3BattleSprite) -> void: # `AnimDragonDanceOrb_Step`
	match sprite.data[0]:
		0:
			sprite.data[6] = sprite.data[6] - sprite.data[5] & 0xFF
			sprite.x2 = cosine(sprite.data[6], sprite.data[7])
			sprite.y2 = sine(sprite.data[6], sprite.data[7])
			sprite.data[4] += 1
			if sprite.data[4] > 5:
				sprite.data[4] = 0
				if sprite.data[5] <= 15:
					sprite.data[5] += 1
					if sprite.data[5] > 15:
						sprite.data[5] = 16
			sprite.data[3] += 1
			if sprite.data[3] > 0x3C:
				sprite.data[3] = 0
				sprite.data[0] += 1
		1:
			sprite.data[6] = sprite.data[6] - sprite.data[5] & 0xFF
			if sprite.data[7] <= 0x95:
				sprite.data[7] += 8
				if sprite.data[7] > 0x95:
					sprite.data[7] = 0x96
			sprite.x2 = cosine(sprite.data[6], sprite.data[7])
			sprite.y2 = sine(sprite.data[6], sprite.data[7])
			sprite.data[4] += 1
			if sprite.data[4] > 5:
				sprite.data[4] = 0
				if sprite.data[5] <= 15:
					sprite.data[5] += 1
					if sprite.data[5] > 15:
						sprite.data[5] = 16
			sprite.data[3] += 1
			if sprite.data[3] > 20:
				destroy_anim_sprite(sprite)


func anim_task_dragon_dance_waver(task_id: int) -> void: # `AnimTask_DragonDanceWaver`
	var scanline_params: int = 0
	var task: Gen3BattleTask = tasks[task_id]
	if get_battler_sprite_bg_priority_rank(vm.attacker) == 1:
		scanline_params = BG1HOFS
		task.data[2] = s16(layers[1].x)
	else:
		scanline_params = BG2HOFS
		task.data[2] = s16(layers[2].x)
	var y: int = get_battler_y_coord_with_elevation(vm.attacker)
	task.data[3] = y - 32
	task.data[4] = y + 32
	if task.data[3] < 0:
		task.data[3] = 0
	for i: int in range(task.data[3], task.data[4] + 1):
		vm.scanlines.lines[0][i] = task.data[2] & 0xFFFF
		vm.scanlines.lines[1][i] = task.data[2] & 0xFFFF
	set_scanline(scanline_params)
	task.run = anim_task_dragon_dance_waver_step


func anim_task_dragon_dance_waver_step(task_id: int) -> void: # `AnimTask_DragonDanceWaver_Step`
	var task: Gen3BattleTask = tasks[task_id]
	match task.data[0]:
		0:
			task.data[7] += 1
			if task.data[7] > 1:
				task.data[7] = 0
				task.data[6] += 1
				if task.data[6] == 3:
					task.data[0] += 1
			update_dragon_dance_scanline_effect(task)
		1:
			task.data[1] += 1
			if task.data[1] > 0x3C:
				task.data[0] += 1
			update_dragon_dance_scanline_effect(task)
		2:
			task.data[7] += 1
			if task.data[7] > 1:
				task.data[7] = 0
				task.data[6] -= 1
				if task.data[6] == 0:
					task.data[0] += 1
			update_dragon_dance_scanline_effect(task)
		3:
			vm.scanlines.state = 3
			task.data[0] += 1
		4:
			destroy_anim_visual_task(task_id)


func update_dragon_dance_scanline_effect(task: Gen3BattleTask) -> void: # `UpdateDragonDanceScanlineEffect`
	var sine_index: int = task.data[5] & 0xFFFF
	for i: int in range(task.data[3], task.data[4] + 1):
		vm.scanlines.lines[vm.scanlines.source][i] = (SINE[sine_index] * task.data[6] >> 7) + task.data[2] & 0xFFFF
		sine_index = sine_index + 8 & 0xFF
	task.data[5] = task.data[5] + 9 & 0xFF


func anim_overheat_flame(sprite: Gen3BattleSprite) -> void: # `AnimOverheatFlame`
	var y_amplitude: int = vm.args[2] * 3 / 5
	sprite.x = get_battler_sprite_coord(vm.attacker, COORD_X_2)
	sprite.y = get_battler_sprite_coord(vm.attacker, COORD_Y_PIC_OFFSET) + vm.args[4]
	sprite.data[1] = cosine(vm.args[1], vm.args[2])
	sprite.data[2] = sine(vm.args[1], y_amplitude)
	sprite.x += sprite.data[1] * vm.args[0]
	sprite.y += sprite.data[2] * vm.args[0]
	sprite.data[3] = vm.args[3]
	sprite.callback = anim_overheat_flame_step


func anim_overheat_flame_step(sprite: Gen3BattleSprite) -> void: # `AnimOverheatFlame_Step`
	sprite.data[4] += sprite.data[1]
	sprite.data[5] += sprite.data[2]
	sprite.x2 = sprite.data[4] / 10
	sprite.y2 = sprite.data[5] / 10
	sprite.data[0] += 1
	if sprite.data[0] > sprite.data[3]:
		destroy_anim_sprite(sprite)


func anim_sludge_projectile(sprite: Gen3BattleSprite) -> void: # `AnimSludgeProjectile`
	if vm.args[3] == 0:
		sprite.start_anim(2)
	init_sprite_pos_to_anim_attacker(sprite, true)
	sprite.data[0] = vm.args[2]
	sprite.data[2] = get_battler_sprite_coord(vm.target, COORD_X_2)
	sprite.data[4] = get_battler_sprite_coord(vm.target, COORD_Y_PIC_OFFSET)
	sprite.data[5] = -30
	init_anim_arc_translation(sprite)
	sprite.callback = anim_sludge_projectile_step


func anim_sludge_projectile_step(sprite: Gen3BattleSprite) -> void: # `AnimSludgeProjectile_Step`
	if translate_anim_horizontal_arc(sprite):
		destroy_anim_sprite(sprite)


func anim_acid_poison_bubble(sprite: Gen3BattleSprite) -> void: # `AnimAcidPoisonBubble`
	if vm.args[3] == 0:
		sprite.start_anim(2)
	init_sprite_pos_to_anim_attacker(sprite, true)
	var found: Vector2i = set_average_battler_positions(vm.target, 1)
	var l1: int = found.x
	var l2: int = found.y
	if get_battler_side(vm.attacker) != 0:
		vm.args[4] = -vm.args[4]
	sprite.data[0] = vm.args[2]
	sprite.data[2] = l1 + vm.args[4]
	sprite.data[4] = l2 + vm.args[5]
	sprite.data[5] = -30
	init_anim_arc_translation(sprite)
	sprite.callback = anim_acid_poison_bubble_step


func anim_acid_poison_bubble_step(sprite: Gen3BattleSprite) -> void: # `AnimAcidPoisonBubble_Step`
	if translate_anim_horizontal_arc(sprite):
		destroy_anim_sprite(sprite)


func anim_sludge_bomb_hit_particle(sprite: Gen3BattleSprite) -> void: # `AnimSludgeBombHitParticle`
	sprite.data[0] = vm.args[2]
	sprite.data[1] = sprite.x
	sprite.data[2] = sprite.x + vm.args[0]
	sprite.data[3] = sprite.y
	sprite.data[4] = sprite.y + vm.args[1]
	init_sprite_data_for_linear_translation(sprite)
	sprite.data[5] = sprite.data[1] / vm.args[2]
	sprite.data[6] = sprite.data[2] / vm.args[2]
	sprite.callback = anim_sludge_bomb_hit_particle_step


func anim_sludge_bomb_hit_particle_step(sprite: Gen3BattleSprite) -> void: # `AnimSludgeBombHitParticle_Step`
	translate_sprite_linear_fixed_point(sprite)
	sprite.data[1] -= sprite.data[5]
	sprite.data[2] -= sprite.data[6]
	if sprite.data[0] == 0:
		destroy_anim_sprite(sprite)


func anim_acid_poison_droplet(sprite: Gen3BattleSprite) -> void: # `AnimAcidPoisonDroplet`
	var found: Vector2i = set_average_battler_positions(vm.target, 1)
	sprite.x = found.x
	sprite.y = found.y
	if get_battler_side(vm.attacker) != B_SIDE_PLAYER:
		vm.args[0] = -vm.args[0]
	sprite.x += vm.args[0]
	sprite.y += vm.args[1]
	sprite.data[0] = vm.args[4]
	sprite.data[2] = sprite.x + vm.args[2]
	sprite.data[4] = sprite.y + sprite.data[0]
	sprite.callback = start_anim_linear_translation
	store_sprite_callback_in_data6(sprite, destroy_anim_sprite)


func anim_bubble_effect(sprite: Gen3BattleSprite) -> void: # `AnimBubbleEffect`
	if vm.args[2] == 0:
		init_sprite_pos_to_anim_target(sprite, true)
	else:
		var found: Vector2i = set_average_battler_positions(vm.target, 1)
		sprite.x = found.x
		sprite.y = found.y
		if get_battler_side(vm.attacker) != B_SIDE_PLAYER:
			vm.args[0] = -vm.args[0]
		sprite.x += vm.args[0]
		sprite.y += vm.args[1]
	sprite.callback = anim_bubble_effect_step


func anim_bubble_effect_step(sprite: Gen3BattleSprite) -> void: # `AnimBubbleEffect_Step`
	sprite.data[0] = sprite.data[0] + 0xB & 0xFF
	sprite.x2 = sine(sprite.data[0], 4)
	sprite.data[1] += 0x30
	sprite.y2 = -(sprite.data[1] >> 8)
	if sprite.affine.ended:
		destroy_anim_sprite(sprite)
