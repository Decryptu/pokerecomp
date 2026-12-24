class_name Gen3AnimPosture
extends Gen3AnimMotion # Squashed, shaken and copied battlers, as `battle_anim_*.c` writes them.

const B_SIDE_OPPONENT: int = 1


func anim_task_strong_frustration_grow_and_shrink(task_id: int) -> void: # `AnimTask_StrongFrustrationGrowAndShrink`
	if tasks[task_id].data[0] == 0:
		prepare_affine_anim_in_task_data(tasks[task_id], get_anim_battler_sprite_id(ANIM_ATTACKER), vm.table("gStrongFrustrationAffineAnimCmds"))
		tasks[task_id].data[0] += 1
	elif not run_affine_anim_from_task_data(tasks[task_id]):
		destroy_anim_visual_task(task_id)


func anim_weak_frustration_anger_mark(sprite: Gen3BattleSprite) -> void: # `AnimWeakFrustrationAngerMark`
	if sprite.data[0] == 0:
		init_sprite_pos_to_anim_attacker(sprite, false)
		sprite.data[0] += 1
	else:
		sprite.data[0] += 1
		if sprite.data[0] - 1 > 20:
			sprite.data[1] += 160
			sprite.data[2] += 128
			if get_battler_side(vm.attacker) != B_SIDE_PLAYER:
				sprite.x2 = -(sprite.data[1] >> 8)
			else:
				sprite.x2 = sprite.data[1] >> 8
			sprite.y2 += sprite.data[2] >> 8
			if sprite.y2 > 64:
				destroy_anim_sprite(sprite)


func anim_task_rock_mon_back_and_forth(task_id: int) -> void: # `AnimTask_RockMonBackAndForth`
	var side: int = 0
	var task: Gen3BattleTask = tasks[task_id]
	if vm.args[1] == 0:
		destroy_anim_visual_task(task_id)
		return
	if vm.args[2] < 0:
		vm.args[2] = 0
	if vm.args[2] > 2:
		vm.args[2] = 2
	task.data[0] = 0
	task.data[1] = 0
	task.data[2] = 0
	task.data[3] = 8 - 2 * vm.args[2]
	task.data[4] = 0x100 + vm.args[2] * 128
	task.data[5] = vm.args[2] + 2
	task.data[6] = vm.args[1] - 1
	task.data[15] = get_anim_battler_sprite_id(vm.args[0])
	if vm.args[0] == ANIM_ATTACKER:
		side = get_battler_side(vm.attacker)
	else:
		side = get_battler_side(vm.target)
	if side == B_SIDE_OPPONENT:
		task.data[4] *= -1
		task.data[5] *= -1
	prepare_battler_sprite_for_rot_scale(task.data[15], ST_OAM_OBJ_NORMAL)
	task.run = anim_task_rock_mon_back_and_forth_step


func anim_task_rock_mon_back_and_forth_step(task_id: int) -> void: # `AnimTask_RockMonBackAndForth_Step`
	var task: Gen3BattleTask = tasks[task_id]
	match task.data[0]:
		0:
			sprites[task.data[15]].x2 += task.data[5]
			task.data[2] -= task.data[4]
			set_sprite_rot_scale(task.data[15], 0x100, 0x100, task.data[2])
			set_battler_sprite_y_offset_from_rotation(task.data[15])
			task.data[1] += 1
			if task.data[1] >= task.data[3]:
				task.data[1] = 0
				task.data[0] += 1
		1:
			sprites[task.data[15]].x2 -= task.data[5]
			task.data[2] += task.data[4]
			set_sprite_rot_scale(task.data[15], 0x100, 0x100, task.data[2])
			set_battler_sprite_y_offset_from_rotation(task.data[15])
			task.data[1] += 1
			if task.data[1] >= task.data[3] * 2:
				task.data[1] = 0
				task.data[0] += 1
		2:
			sprites[task.data[15]].x2 += task.data[5]
			task.data[2] -= task.data[4]
			set_sprite_rot_scale(task.data[15], 0x100, 0x100, task.data[2])
			set_battler_sprite_y_offset_from_rotation(task.data[15])
			task.data[1] += 1
			if task.data[1] >= task.data[3]:
				if task.data[6] != 0:
					task.data[6] -= 1
					task.data[1] = 0
					task.data[0] = 0
				else:
					task.data[0] += 1
		3:
			reset_sprite_rot_scale(task.data[15])
			destroy_anim_visual_task(task_id)


func anim_sweet_scent_petal(sprite: Gen3BattleSprite) -> void: # `AnimSweetScentPetal`
	if get_battler_side(vm.attacker) == B_SIDE_PLAYER:
		sprite.x = 0
		sprite.y = vm.args[0]
	else:
		sprite.x = 240
		sprite.y = vm.args[0] - 30
	sprite.data[2] = vm.args[2]
	sprite.start_anim(vm.args[1])
	sprite.callback = anim_sweet_scent_petal_step


func anim_sweet_scent_petal_step(sprite: Gen3BattleSprite) -> void: # `AnimSweetScentPetal_Step`
	sprite.data[0] += 3
	if get_battler_side(vm.attacker) == B_SIDE_PLAYER:
		sprite.x += 5
		sprite.y -= 1
		if sprite.x > 240:
			destroy_anim_sprite(sprite)
		sprite.y2 = sine(sprite.data[0] & 0xFF, 16)
	else:
		sprite.x -= 5
		sprite.y += 1
		if sprite.x < 0:
			destroy_anim_sprite(sprite)
		sprite.y2 = cosine(sprite.data[0] & 0xFF, 16)


func anim_task_flail_movement(task_id: int) -> void: # `AnimTask_FlailMovement`
	var task: Gen3BattleTask = tasks[task_id]
	task.data[0] = 0
	task.data[1] = 0
	task.data[2] = 0
	task.data[3] = 0
	task.data[12] = 0x20
	task.data[13] = 0x40
	task.data[14] = 0x800
	task.data[15] = get_anim_battler_sprite_id(vm.args[0])
	prepare_battler_sprite_for_rot_scale(task.data[15], ST_OAM_OBJ_NORMAL)
	task.run = anim_task_flail_movement_step


func anim_task_flail_movement_step(task_id: int) -> void: # `AnimTask_FlailMovement_Step`
	var task: Gen3BattleTask = tasks[task_id]
	match task.data[0]:
		0:
			task.data[2] += 0x200
			if task.data[2] >= task.data[14]:
				var diff: int = task.data[14] - task.data[2]
				var div: int = diff / (task.data[14] * 2)
				var mod: int = diff % (task.data[14] * 2)
				if div & 1 == 0:
					task.data[2] = task.data[14] - mod
					task.data[0] = 1
				else:
					task.data[2] = mod - task.data[14]
		1:
			task.data[2] -= 0x200
			if task.data[2] <= -task.data[14]:
				var diff: int = task.data[14] - task.data[2]
				var div: int = diff / (task.data[14] * 2)
				var mod: int = diff % (task.data[14] * 2)
				if 1 & div == 0:
					task.data[2] = mod - task.data[14]
					task.data[0] = 0
				else:
					task.data[2] = task.data[14] - mod
		2:
			reset_sprite_rot_scale(task.data[15])
			destroy_anim_visual_task(task_id)
			return
	set_sprite_rot_scale(task.data[15], 0x100, 0x100, task.data[2])
	set_battler_sprite_y_offset_from_rotation(task.data[15])
	var temp: int = task.data[2]
	sprites[task.data[15]].x2 = -((task.data[2] if temp >= 0 else temp + 63) >> 6)
	task.data[1] += 1
	if task.data[1] > 8:
		if task.data[12] != 0:
			task.data[12] -= 1
			task.data[14] -= task.data[13]
			if task.data[14] < 16:
				task.data[14] = 16
		else:
			task.data[0] = 2


func anim_pain_split_projectile(sprite: Gen3BattleSprite) -> void: # `AnimPainSplitProjectile`
	if sprite.data[0] == 0:
		if vm.args[2] == ANIM_ATTACKER:
			sprite.x = get_battler_sprite_coord(vm.attacker, COORD_X_2)
			sprite.y = get_battler_sprite_coord(vm.attacker, COORD_Y_PIC_OFFSET)
		sprite.x += vm.args[0]
		sprite.y += vm.args[1]
		sprite.data[1] = 0x80
		sprite.data[2] = 0x300
		sprite.data[3] = vm.args[1]
		sprite.data[0] += 1
	else:
		sprite.x2 = sprite.data[1] >> 8
		sprite.y2 += sprite.data[2] >> 8
		if sprite.data[4] == 0 and sprite.y2 > -sprite.data[3]:
			sprite.data[4] = 1
			sprite.data[2] = -sprite.data[2] / 3 * 2
		sprite.data[1] += 192
		sprite.data[2] += 128
		if sprite.anim.ended:
			destroy_anim_sprite(sprite)


func anim_task_pain_split_movement(task_id: int) -> void: # `AnimTask_PainSplitMovement`
	var sprite_id: int = 0
	if tasks[task_id].data[0] == 0:
		if vm.args[0] == ANIM_ATTACKER:
			tasks[task_id].data[11] = vm.attacker
		else:
			tasks[task_id].data[11] = vm.target
		sprite_id = get_anim_battler_sprite_id(vm.args[0])
		tasks[task_id].data[10] = sprite_id
		prepare_battler_sprite_for_rot_scale(sprite_id, ST_OAM_OBJ_NORMAL)
		match vm.args[1]:
			0:
				set_sprite_rot_scale(sprite_id, 0xE0, 0x140, 0)
				set_battler_sprite_y_offset_from_y_scale(sprite_id)
			1:
				set_sprite_rot_scale(sprite_id, 0xD0, 0x130, 0xF00)
				set_battler_sprite_y_offset_from_y_scale(sprite_id)
				if is_contest() or get_battler_side(tasks[task_id].data[11]) == B_SIDE_PLAYER:
					sprites[sprite_id].y2 += 16
			2:
				set_sprite_rot_scale(sprite_id, 0xD0, 0x130, 0xF100)
				set_battler_sprite_y_offset_from_y_scale(sprite_id)
				if is_contest() or get_battler_side(tasks[task_id].data[11]) == B_SIDE_PLAYER:
					sprites[sprite_id].y2 += 16
		sprites[sprite_id].x2 = 2
		tasks[task_id].data[0] += 1
	else:
		sprite_id = tasks[task_id].data[10] & 0xFF
		tasks[task_id].data[2] += 1
		if tasks[task_id].data[2] == 3:
			tasks[task_id].data[2] = 0
			sprites[sprite_id].x2 = -sprites[sprite_id].x2
		tasks[task_id].data[1] += 1
		if tasks[task_id].data[1] == 13:
			reset_sprite_rot_scale(sprite_id)
			sprites[sprite_id].x2 = 0
			sprites[sprite_id].y2 = 0
			destroy_anim_visual_task(task_id)


func anim_flatter_confetti(sprite: Gen3BattleSprite) -> void: # `AnimFlatterConfetti`
	var tile_offset: int = random() % 12
	sprite.tile = (sprite.tile + tile_offset) & 0xFFFF
	var rand1: int = random() & 0x1FF
	var rand2: int = random() & 0xFF
	if rand1 & 1 != 0:
		sprite.data[0] = 0x5E0 + rand1
	else:
		sprite.data[0] = 0x5E0 - rand1
	if rand2 & 1 != 0:
		sprite.data[1] = 0x480 + rand2
	else:
		sprite.data[1] = 0x480 - rand2
	sprite.data[2] = vm.args[0]
	if sprite.data[2] == ANIM_ATTACKER:
		sprite.x = -8
	else:
		sprite.x = 248
	sprite.y = 104
	sprite.callback = anim_flatter_confetti_step


func anim_flatter_confetti_step(sprite: Gen3BattleSprite) -> void: # `AnimFlatterConfetti_Step`
	if sprite.data[2] == 0:
		sprite.x2 += sprite.data[0] >> 8
		sprite.y2 -= sprite.data[1] >> 8
	else:
		sprite.x2 -= sprite.data[0] >> 8
		sprite.y2 -= sprite.data[1] >> 8
	sprite.data[0] -= 22
	sprite.data[1] -= 48
	if sprite.data[0] < 0:
		sprite.data[0] = 0
	sprite.data[3] += 1
	if sprite.data[3] == 31:
		destroy_anim_sprite(sprite)


func anim_flatter_spotlight(sprite: Gen3BattleSprite) -> void: # `AnimFlatterSpotlight`
	set_reg(WINOUT, 0x1F3F)
	set_reg_bits(DISPCNT, 0x8000)
	stage.win_h[0] = 0
	stage.win_v[0] = 0
	set_reg(WIN0H, stage.win_h[0])
	set_reg(WIN0V, stage.win_v[0])
	sprite.data[0] = vm.args[2]
	init_sprite_pos_to_anim_target(sprite, false)
	sprite.blend = ST_OAM_OBJ_WINDOW
	sprite.invisible = true
	sprite.callback = anim_flatter_spotlight_step


func anim_flatter_spotlight_step(sprite: Gen3BattleSprite) -> void: # `AnimFlatterSpotlight_Step`
	match sprite.data[1]:
		0:
			sprite.invisible = false
			if sprite.affine.ended:
				sprite.data[1] += 1
		1:
			sprite.data[0] -= 1
			if sprite.data[0] == 0:
				sprite.affine.change(1)
				sprite.data[1] += 1
		2:
			if sprite.affine.ended:
				sprite.invisible = true
				sprite.data[1] += 1
		3:
			set_reg(WINOUT, 0x3F3F)
			set_reg(DISPCNT, get_reg(DISPCNT) ^ 0x8000)
			destroy_anim_sprite(sprite)


func anim_reversal_orb(sprite: Gen3BattleSprite) -> void: # `AnimReversalOrb`
	sprite.x = get_battler_sprite_coord(vm.attacker, COORD_X_2)
	sprite.y = get_battler_sprite_coord(vm.attacker, COORD_Y_PIC_OFFSET)
	sprite.data[0] = vm.args[0]
	sprite.data[1] = vm.args[1]
	sprite.callback = anim_reversal_orb_step
	sprite.callback.call(sprite)


func anim_reversal_orb_step(sprite: Gen3BattleSprite) -> void: # `AnimReversalOrb_Step`
	sprite.x2 = sine(sprite.data[1], sprite.data[2] >> 8)
	sprite.y2 = cosine(sprite.data[1], sprite.data[3] >> 8)
	sprite.data[1] = sprite.data[1] + 9 & 0xFF
	if sprite.data[1] & 0xFFFF < 64 or sprite.data[1] > 195:
		sprite.subpriority = get_battler_sprite_subpriority(vm.attacker) - 1
	else:
		sprite.subpriority = get_battler_sprite_subpriority(vm.attacker) + 1
	if sprite.data[5] == 0:
		sprite.data[2] += 0x400
		sprite.data[3] += 0x100
		sprite.data[4] += 1
		if sprite.data[4] == sprite.data[0]:
			sprite.data[4] = 0
			sprite.data[5] = 1
	elif sprite.data[5] == 1:
		sprite.data[2] -= 0x400
		sprite.data[3] -= 0x100
		sprite.data[4] += 1
		if sprite.data[4] == sprite.data[0]:
			destroy_anim_sprite(sprite)


func anim_task_role_play_silhouette(task_id: int) -> void: # `AnimTask_RolePlaySilhouette`
	var back: bool = is_contest() or get_battler_side(vm.attacker) == 0
	var x: int = get_battler_sprite_coord(vm.attacker, COORD_X) + (-20 if back and not is_contest() else 20)
	var id: int = create_additional_mon_sprite_for_move_anim(vm.target, back, x, get_battler_sprite_coord(vm.attacker, COORD_Y), 5)
	sprites[id].priority = get_battler_sprite_bg_priority(vm.attacker)
	sprites[id].blend = ST_OAM_OBJ_BLEND
	fill_palette(0x7FFF, Gen3Palette.OBJ_OFFSET + sprites[id].palette * 16, 32)
	set_reg(BLDCNT, 0x3F40)
	stage.set_alpha(tasks[task_id].data[1], 16 - tasks[task_id].data[1])
	tasks[task_id].data[0] = id
	tasks[task_id].run = anim_task_role_play_silhouette_step1


func anim_task_role_play_silhouette_step1(task_id: int) -> void: # `AnimTask_RolePlaySilhouette_Step1`
	tasks[task_id].data[10] += 1
	if tasks[task_id].data[10] - 1 > 1:
		tasks[task_id].data[10] = 0
		tasks[task_id].data[1] += 1
		set_reg(BLDALPHA, (16 - tasks[task_id].data[1] << 8 | tasks[task_id].data[1]) & 0xFFFF)
		if tasks[task_id].data[1] == 10:
			tasks[task_id].data[10] = 256
			tasks[task_id].data[11] = 256
			tasks[task_id].run = anim_task_role_play_silhouette_step2


func anim_task_role_play_silhouette_step2(task_id: int) -> void: # `AnimTask_RolePlaySilhouette_Step2`
	var sprite_id: int = tasks[task_id].data[0] & 0xFF
	tasks[task_id].data[10] -= 16
	tasks[task_id].data[11] += 128
	sprites[sprite_id].affine_mode |= ST_OAM_AFFINE_DOUBLE_MASK
	try_set_sprite_rot_scale(sprites[sprite_id], true, tasks[task_id].data[10], tasks[task_id].data[11], 0)
	tasks[task_id].data[12] += 1
	if tasks[task_id].data[12] == 9:
		reset_sprite_rot_scale_preserve_affine(sprites[sprite_id])
		destroy_sprite_and_free_resources(sprites[sprite_id])
		tasks[task_id].run = destroy_anim_visual_task_and_disable_blend


func anim_task_acid_armor(task_id: int) -> void: # `AnimTask_AcidArmor`
	var battler: int = 0
	var bg_x: int = 0
	var bg_y: int = 0
	var scanline_params: int = 0
	var task: Gen3BattleTask = tasks[task_id]
	if vm.args[0] == ANIM_ATTACKER:
		battler = vm.attacker
	else:
		battler = vm.target
	task.data[0] = 0
	task.data[1] = 0
	task.data[2] = 0
	task.data[3] = 16
	task.data[4] = 0
	task.data[5] = battler
	task.data[6] = 32
	task.data[7] = 0
	task.data[8] = 24
	if get_battler_side(battler) == B_SIDE_OPPONENT:
		task.data[8] *= -1
	task.data[13] = get_battler_y_coord_with_elevation(battler) - 34
	if task.data[13] < 0:
		task.data[13] = 0
	task.data[14] = task.data[13] + 66
	task.data[15] = get_anim_battler_sprite_id(vm.args[0])
	if get_battler_sprite_bg_priority_rank(battler) == 1:
		scanline_params = BG1HOFS
		set_reg(BLDCNT, 0x3F42)
		bg_x = layers[1].x
		bg_y = layers[1].y
	else:
		scanline_params = BG2HOFS
		set_reg(BLDCNT, 0x3F44)
		bg_x = layers[2].x
		bg_y = layers[2].y
	var y: int = 0
	var i: int = 0
	while y < 160:
		vm.scanlines.lines[0][i] = bg_x
		vm.scanlines.lines[1][i] = bg_x
		vm.scanlines.lines[0][i + 1] = bg_y
		vm.scanlines.lines[1][i + 1] = bg_y
		y += 1
		i += 2
	set_scanline(scanline_params)
	task.run = anim_task_acid_armor_step


func anim_task_acid_armor_step(task_id: int) -> void: # `AnimTask_AcidArmor_Step`
	var var1: int = 0
	var var2: int = 0
	var bg_x: int = 0
	var bg_y: int = 0
	var offset: int = 0
	var var0: int = 0
	var i: int = 0
	var sine_index: int = 0
	var var3: int = 0
	var task: Gen3BattleTask = tasks[task_id]
	if get_battler_sprite_bg_priority_rank(task.data[5]) == 1:
		bg_x = s16(layers[1].x)
		bg_y = s16(layers[1].y)
	else:
		bg_x = s16(layers[2].x)
		bg_y = s16(layers[2].y)
	match task.data[0]:
		0:
			offset = task.data[14] * 2
			var1 = 0
			var2 = 0
			i = 0
			task.data[1] = task.data[1] + 2 & 0xFF
			sine_index = task.data[1]
			task.data[9] = 0x7E0 / task.data[6]
			task.data[10] = -(task.data[7] * 2 / task.data[9])
			task.data[11] = task.data[7]
			var3 = task.data[11] >> 5
			task.data[12] = var3
			var0 = task.data[14]
			while var0 > task.data[13]:
				vm.scanlines.lines[vm.scanlines.source][offset + 1] = i - var2 + bg_y & 0xFFFF
				vm.scanlines.lines[vm.scanlines.source][offset] = bg_x + var3 + (SINE[sine_index] >> 5) & 0xFFFF
				sine_index = sine_index + 10 & 0xFF
				task.data[11] += task.data[10]
				var3 = task.data[11] >> 5
				task.data[12] = var3
				i += 1
				offset -= 2
				var1 += task.data[6]
				var2 = var1 >> 5
				var0 -= 1
			var0 *= 2
			while var0 >= 0:
				vm.scanlines.lines[0][var0] = bg_x + 240 & 0xFFFF
				vm.scanlines.lines[1][var0] = bg_x + 240 & 0xFFFF
				var0 -= 2
			task.data[6] += 1
			if task.data[6] > 63:
				task.data[6] = 64
				task.data[2] += 1
				if task.data[2] & 1 != 0:
					task.data[3] -= 1
				else:
					task.data[4] += 1
				set_reg(BLDALPHA, (task.data[4] << 8 | task.data[3]) & 0xFFFF)
				if task.data[3] == 0 and task.data[4] == 16:
					task.data[2] = 0
					task.data[3] = 0
					task.data[0] += 1
			else:
				task.data[7] += task.data[8]
		1:
			task.data[2] += 1
			if task.data[2] > 12:
				vm.scanlines.state = 3
				task.data[2] = 0
				task.data[0] += 1
		2:
			task.data[2] += 1
			if task.data[2] & 1 != 0:
				task.data[3] += 1
			else:
				task.data[4] -= 1
			set_reg(BLDALPHA, (task.data[4] << 8 | task.data[3]) & 0xFFFF)
			if task.data[3] == 16 and task.data[4] == 0:
				task.data[2] = 0
				task.data[3] = 0
				task.data[0] += 1
		3:
			destroy_anim_visual_task(task_id)


func anim_task_deep_inhale(task_id: int) -> void: # `AnimTask_DeepInhale`
	var task: Gen3BattleTask = tasks[task_id]
	task.data[0] = 0
	task.data[15] = get_anim_battler_sprite_id(vm.args[0])
	prepare_affine_anim_in_task_data(tasks[task_id], task.data[15], vm.table("gDeepInhaleAffineAnimCmds"))
	task.run = anim_task_deep_inhale_step


func anim_task_deep_inhale_step(task_id: int) -> void: # `AnimTask_DeepInhale_Step`
	var task: Gen3BattleTask = tasks[task_id]
	var var0: int = task.data[0] & 0xFFFF
	task.data[0] += 1
	var0 = (var0 - 20) & 0xFFFF
	if var0 < 23:
		task.data[1] += 1
		if task.data[1] > 1:
			task.data[1] = 0
			task.data[2] += 1
			if task.data[2] & 1 != 0:
				sprites[task.data[15]].x2 = 1
			else:
				sprites[task.data[15]].x2 = -1
	else:
		sprites[task.data[15]].x2 = 0
	if not run_affine_anim_from_task_data(tasks[task_id]):
		destroy_anim_visual_task(task_id)


func init_yawn_cloud_position(sprite: Gen3BattleSprite, start_x: int, start_y: int, dest_x: int, dest_y: int, duration: int) -> void: # `InitYawnCloudPosition`
	sprite.x = start_x
	sprite.y = start_y
	sprite.data[4] = start_x << 4
	sprite.data[5] = start_y << 4
	sprite.data[6] = s16((dest_x - start_x << 4) / duration)
	sprite.data[7] = s16((dest_y - start_y << 4) / duration)


func update_yawn_cloud_position(sprite: Gen3BattleSprite) -> void: # `UpdateYawnCloudPosition`
	sprite.data[4] += sprite.data[6]
	sprite.data[5] += sprite.data[7]
	sprite.x = sprite.data[4] >> 4
	sprite.y = sprite.data[5] >> 4


func anim_yawn_cloud(sprite: Gen3BattleSprite) -> void: # `AnimYawnCloud`
	var dest_x: int = sprite.x
	var dest_y: int = sprite.y
	set_sprite_coords_to_anim_attacker_coords(sprite)
	sprite.start_affine(vm.args[0])
	init_yawn_cloud_position(sprite, sprite.x, sprite.y, dest_x, dest_y, 64)
	sprite.data[0] = 0
	sprite.callback = anim_yawn_cloud_step


func anim_yawn_cloud_step(sprite: Gen3BattleSprite) -> void: # `AnimYawnCloud_Step`
	sprite.data[0] += 1
	var index: int = sprite.data[0] * 8 & 0xFF
	update_yawn_cloud_position(sprite)
	sprite.y2 = sine(index, 8)
	if sprite.data[0] > 58:
		sprite.data[1] += 1
		if sprite.data[1] > 1:
			sprite.data[1] = 0
			sprite.data[2] += 1
			sprite.invisible = sprite.data[2] & 1 != 0
			if sprite.data[2] > 3:
				destroy_sprite_and_matrix(sprite)


func anim_smoke_ball_escape_cloud(sprite: Gen3BattleSprite) -> void: # `AnimSmokeBallEscapeCloud`
	sprite.data[0] = vm.args[3]
	sprite.start_affine(vm.args[0])
	if get_battler_side(vm.target) != B_SIDE_PLAYER:
		vm.args[1] = -vm.args[1]
	sprite.x = get_battler_sprite_coord(vm.attacker, COORD_X_2) + vm.args[1]
	sprite.y = get_battler_sprite_coord(vm.attacker, COORD_Y_PIC_OFFSET) + vm.args[2]
	sprite.callback = vm.of(&"flying").destroy_anim_sprite_after_timer


func anim_task_slide_mon_for_focus_band_step2(task_id: int) -> void: # `AnimTask_SlideMonForFocusBand_Step2`
	var var0: int = 0
	var var1: int = 0
	tasks[task_id].data[0] -= 1
	if tasks[task_id].data[6] & 0x8000 != 0:
		tasks[task_id].data[1] -= 1
		if tasks[task_id].data[1] == -1:
			if tasks[task_id].data[9] == 0:
				tasks[task_id].data[9] = tasks[task_id].data[4]
				tasks[task_id].data[4] = -tasks[task_id].data[4]
			else:
				tasks[task_id].data[9] = 0
			if tasks[task_id].data[10] == 0:
				tasks[task_id].data[10] = tasks[task_id].data[5]
				tasks[task_id].data[5] = -tasks[task_id].data[5]
			else:
				tasks[task_id].data[10] = 0
			tasks[task_id].data[1] = tasks[task_id].data[13]
	var0 = tasks[task_id].data[7] & 0xFFFF
	var1 = tasks[task_id].data[8] & 0xFFFF
	if tasks[task_id].data[2] & 0x8000 != 0:
		sprites[tasks[task_id].data[15]].x2 = s16(tasks[task_id].data[9] - (var0 >> 8))
	else:
		sprites[tasks[task_id].data[15]].x2 = s16(tasks[task_id].data[9] + (var0 >> 8))
	if tasks[task_id].data[3] & 0x8000 != 0:
		sprites[tasks[task_id].data[15]].y2 = s16(tasks[task_id].data[10] - (var1 >> 8))
	else:
		sprites[tasks[task_id].data[15]].y2 = s16(tasks[task_id].data[10] + (var1 >> 8))
	if tasks[task_id].data[0] < 1:
		stage.destroy_task(task_id)
		vm.visual_tasks -= 1


func anim_task_slide_mon_for_focus_band_step1(task_id: int) -> void: # `AnimTask_SlideMonForFocusBand_Step1`
	var var0: int = 0
	var var1: int = 0
	tasks[task_id].data[0] -= 1
	if tasks[task_id].data[6] & 0x8000 != 0:
		tasks[task_id].data[1] -= 1
		if tasks[task_id].data[1] == -1:
			if tasks[task_id].data[9] == 0:
				tasks[task_id].data[9] = tasks[task_id].data[4]
				tasks[task_id].data[4] = -tasks[task_id].data[4]
			else:
				tasks[task_id].data[9] = s16(var0)
			if tasks[task_id].data[10] == 0:
				tasks[task_id].data[10] = tasks[task_id].data[5]
				tasks[task_id].data[5] = -tasks[task_id].data[5]
			else:
				tasks[task_id].data[10] = 0
			tasks[task_id].data[1] = tasks[task_id].data[13]
	var0 = (tasks[task_id].data[2] & 0x7FFF) + tasks[task_id].data[7] & 0xFFFF
	var1 = (tasks[task_id].data[3] & 0x7FFF) + tasks[task_id].data[8] & 0xFFFF
	if tasks[task_id].data[2] & 0x8000 != 0:
		sprites[tasks[task_id].data[15]].x2 = s16(tasks[task_id].data[9] - (var0 >> 8))
	else:
		sprites[tasks[task_id].data[15]].x2 = s16(tasks[task_id].data[9] + (var0 >> 8))
	if tasks[task_id].data[3] & 0x8000 != 0:
		sprites[tasks[task_id].data[15]].y2 = s16(tasks[task_id].data[10] - (var1 >> 8))
	else:
		sprites[tasks[task_id].data[15]].y2 = s16(tasks[task_id].data[10] + (var1 >> 8))
	tasks[task_id].data[7] = s16(var0)
	tasks[task_id].data[8] = s16(var1)
	if tasks[task_id].data[0] < 1:
		tasks[task_id].data[0] = 30
		tasks[task_id].data[13] = 0
		tasks[task_id].run = anim_task_slide_mon_for_focus_band_step2


func anim_task_slide_mon_for_focus_band(task_id: int) -> void: # `AnimTask_SlideMonForFocusBand`
	tasks[task_id].data[15] = vm.battler_sprites[vm.attacker]
	tasks[task_id].data[14] = vm.args[0]
	tasks[task_id].data[0] = vm.args[0]
	tasks[task_id].data[13] = vm.args[6]
	if vm.args[3] != 0:
		tasks[task_id].data[6] = tasks[task_id].data[6] | -32768
	if get_battler_side(vm.attacker) != B_SIDE_PLAYER:
		tasks[task_id].data[2] = vm.args[1]
		tasks[task_id].data[3] = vm.args[2]
	else:
		if vm.args[1] & 0x8000 != 0:
			tasks[task_id].data[2] = vm.args[1] & 0x7FFF
		else:
			tasks[task_id].data[2] = vm.args[1] | -32768
		if vm.args[2] & 0x8000 != 0:
			tasks[task_id].data[3] = vm.args[2] & 0x7FFF
		else:
			tasks[task_id].data[3] = vm.args[2] | -32768
	tasks[task_id].data[8] = 0
	tasks[task_id].data[7] = 0
	tasks[task_id].data[4] = vm.args[4]
	tasks[task_id].data[5] = vm.args[5]
	tasks[task_id].run = anim_task_slide_mon_for_focus_band_step1


func anim_task_squish_and_sweat_droplets(task_id: int) -> void: # `AnimTask_SquishAndSweatDroplets`
	var battler: int = 0
	var task: Gen3BattleTask = tasks[task_id]
	if vm.args[1] == 0:
		destroy_anim_visual_task(task_id)
	task.data[0] = 0
	task.data[1] = 0
	task.data[2] = 0
	task.data[3] = vm.args[1]
	if vm.args[0] == ANIM_ATTACKER:
		battler = vm.attacker
	else:
		battler = vm.target
	task.data[4] = get_battler_sprite_coord(battler, COORD_X)
	task.data[5] = get_battler_sprite_coord(battler, COORD_Y)
	task.data[6] = get_battler_sprite_subpriority(battler)
	task.data[15] = get_anim_battler_sprite_id(vm.args[0])
	prepare_affine_anim_in_task_data(task, task.data[15], vm.table("gFacadeSquishAffineAnimCmds"))
	task.run = anim_task_squish_and_sweat_droplets_step


func anim_task_squish_and_sweat_droplets_step(task_id: int) -> void: # `AnimTask_SquishAndSweatDroplets_Step`
	var task: Gen3BattleTask = tasks[task_id]
	match task.data[0]:
		0:
			task.data[1] += 1
			if task.data[1] == 6:
				create_sweat_droplets(task_id, true)
			if task.data[1] == 18:
				create_sweat_droplets(task_id, false)
			if not run_affine_anim_from_task_data(task):
				task.data[3] -= 1
				if task.data[3] == 0:
					task.data[0] += 1
				else:
					task.data[1] = 0
					prepare_affine_anim_in_task_data(task, task.data[15], vm.table("gFacadeSquishAffineAnimCmds"))
		1:
			if task.data[2] == 0:
				destroy_anim_visual_task(task_id)


func create_sweat_droplets(task_id: int, lower_droplets: bool) -> void: # `CreateSweatDroplets`
	var x_offset: int = 0
	var y_offset: int = 0
	var x_coords: Array[int] = [0, 0, 0, 0]
	var y_coords: Array[int] = [0, 0]
	var task: Gen3BattleTask = tasks[task_id]
	if not lower_droplets:
		x_offset = 18
		y_offset = -20
	else:
		x_offset = 30
		y_offset = 20
	x_coords[0] = task.data[4] - x_offset
	x_coords[1] = task.data[4] - x_offset - 4
	x_coords[2] = task.data[4] + x_offset
	x_coords[3] = task.data[4] + x_offset + 4
	y_coords[0] = task.data[5] + y_offset
	y_coords[1] = task.data[5] + y_offset + 6
	for i: int in 4:
		var sprite_id: int = create_sprite(vm.template("gFacadeSweatDropSpriteTemplate"), x_coords[i], y_coords[i & 1], task.data[6] - 5 & 0xFF)
		if sprite_id != 64:
			sprites[sprite_id].data[0] = 0
			sprites[sprite_id].data[1] = -2 if i < 2 else 2
			sprites[sprite_id].data[2] = -1
			sprites[sprite_id].data[3] = task_id
			sprites[sprite_id].data[4] = 2
			task.data[2] += 1


func anim_facade_sweat_drop(sprite: Gen3BattleSprite) -> void: # `AnimFacadeSweatDrop`
	sprite.x += sprite.data[1]
	sprite.y += sprite.data[2]
	sprite.data[0] += 1
	if sprite.data[0] > 6:
		tasks[sprite.data[3]].data[sprite.data[4]] -= 1
		stage.destroy_sprite(sprite)


func anim_task_facade_color_blend(task_id: int) -> void: # `AnimTask_FacadeColorBlend`
	tasks[task_id].data[0] = 0
	tasks[task_id].data[1] = vm.args[1]
	var sprite_id: int = get_anim_battler_sprite_id(vm.args[0])
	tasks[task_id].data[2] = 0x100 + sprites[sprite_id].palette * 16
	tasks[task_id].run = anim_task_facade_color_blend_step


func anim_task_facade_color_blend_step(task_id: int) -> void: # `AnimTask_FacadeColorBlend_Step`
	if tasks[task_id].data[1] != 0:
		palette.blend(tasks[task_id].data[2], 16, 8, vm.table("gFacadeBlendColors")[tasks[task_id].data[0]])
		tasks[task_id].data[0] += 1
		if tasks[task_id].data[0] > 23:
			tasks[task_id].data[0] = 0
		tasks[task_id].data[1] -= 1
	else:
		palette.blend(tasks[task_id].data[2], 16, 0, 0x0000)
		destroy_anim_visual_task(task_id)


func anim_task_status_cleared_effect(task_id: int) -> void: # `AnimTask_StatusClearedEffect`
	vm.of(&"screen").start_mon_scrolling_bg_mask(task_id, 0, 0x1A0, vm.attacker, vm.args[0] != 0, 10, 2, 30, vm.table("gCureBubblesGfx"), vm.table("gCureBubblesTilemap"), vm.table("gCureBubblesPal"))


func anim_roar_noise_line(sprite: Gen3BattleSprite) -> void: # `AnimRoarNoiseLine`
	if get_battler_side(vm.attacker) == B_SIDE_OPPONENT:
		vm.args[0] = -vm.args[0]
	sprite.x = get_battler_sprite_coord(vm.attacker, COORD_X) + vm.args[0]
	sprite.y = get_battler_sprite_coord(vm.attacker, COORD_Y) + vm.args[1]
	if vm.args[2] == 0:
		sprite.data[0] = 0x280
		sprite.data[1] = -640
	elif vm.args[2] == 1:
		sprite.v_flip = true
		sprite.data[0] = 0x280
		sprite.data[1] = 0x280
	else:
		sprite.start_anim(1)
		sprite.data[0] = 0x280
	if get_battler_side(vm.attacker) != B_SIDE_PLAYER:
		sprite.data[0] = -sprite.data[0]
		sprite.h_flip = true
	sprite.callback = anim_roar_noise_line_step


func anim_roar_noise_line_step(sprite: Gen3BattleSprite) -> void: # `AnimRoarNoiseLine_Step`
	sprite.data[6] += sprite.data[0]
	sprite.data[7] += sprite.data[1]
	sprite.x2 = sprite.data[6] >> 8
	sprite.y2 = sprite.data[7] >> 8
	sprite.data[5] += 1
	if sprite.data[5] == 14:
		destroy_anim_sprite(sprite)


func anim_task_glare_eye_dots(task_id: int) -> void: # `AnimTask_GlareEyeDots`
	var task: Gen3BattleTask = tasks[task_id]
	task.data[5] = 8 if is_contest() else 12
	task.data[6] = 3
	task.data[7] = int(is_contest())
	if get_battler_side(vm.attacker) == B_SIDE_PLAYER:
		task.data[11] = get_battler_sprite_coord(vm.attacker, COORD_X_2) + get_battler_sprite_coord_attr(vm.attacker, COORD_ATTR_HEIGHT) / 4
	else:
		task.data[11] = get_battler_sprite_coord(vm.attacker, COORD_X_2) - get_battler_sprite_coord_attr(vm.attacker, COORD_ATTR_HEIGHT) / 4
	task.data[12] = get_battler_sprite_coord(vm.attacker, COORD_Y_PIC_OFFSET) - get_battler_sprite_coord_attr(vm.attacker, COORD_ATTR_HEIGHT) / 4
	task.data[13] = get_battler_sprite_coord(vm.target, COORD_X_2)
	task.data[14] = get_battler_sprite_coord(vm.target, COORD_Y_PIC_OFFSET)
	task.run = anim_task_glare_eye_dots_step


func anim_task_glare_eye_dots_step(task_id: int) -> void: # `AnimTask_GlareEyeDots_Step`
	var x: int = 0
	var y: int = 0
	var task: Gen3BattleTask = tasks[task_id]
	match task.data[0]:
		0:
			task.data[1] += 1
			if task.data[1] > 3:
				task.data[1] = 0
				var found: Vector2i = get_glare_eye_dot_coords(Vector2i(task.data[11], task.data[12]), Vector2i(task.data[13], task.data[14]), task.data[5], task.data[2])
				x = found.x
				y = found.y
				for i: int in 2:
					var sprite_id: int = create_sprite(vm.template("gGlareEyeDotSpriteTemplate"), x, y, 35)
					if sprite_id != 64:
						if task.data[7] == 0:
							if i == 0:
								sprites[sprite_id].y2 = -task.data[6]
								sprites[sprite_id].x2 = sprites[sprite_id].y2
							else:
								sprites[sprite_id].y2 = task.data[6]
								sprites[sprite_id].x2 = sprites[sprite_id].y2
						elif i == 0:
							sprites[sprite_id].x2 = -task.data[6]
							sprites[sprite_id].y2 = task.data[6]
						else:
							sprites[sprite_id].x2 = task.data[6]
							sprites[sprite_id].y2 = -task.data[6]
						sprites[sprite_id].data[0] = 0
						sprites[sprite_id].data[1] = task_id
						sprites[sprite_id].data[2] = 10
						task.data[10] += 1
				if task.data[2] == task.data[5]:
					task.data[0] += 1
				task.data[2] += 1
		1:
			if task.data[10] == 0:
				destroy_anim_visual_task(task_id)


func get_glare_eye_dot_coords(from: Vector2i, to: Vector2i, count: int, index: int) -> Vector2i: # `GetGlareEyeDotCoords`
	if index == 0:
		return from
	if index >= count:
		return to
	return Vector2i(((from.x << 8) + index * (((to.x - from.x) << 8) / (count - 1))) >> 8, ((from.y << 8) + index * (((to.y - from.y) << 8) / (count - 1))) >> 8)


func anim_glare_eye_dot(sprite: Gen3BattleSprite) -> void: # `AnimGlareEyeDot`
	sprite.data[0] += 1
	if sprite.data[0] > 36:
		tasks[sprite.data[1]].data[sprite.data[2]] -= 1
		stage.destroy_sprite(sprite)


func anim_assist_pawprint(sprite: Gen3BattleSprite) -> void: # `AnimAssistPawprint`
	sprite.x = vm.args[0]
	sprite.y = vm.args[1]
	sprite.data[2] = vm.args[2]
	sprite.data[4] = vm.args[3]
	sprite.data[0] = vm.args[4]
	store_sprite_callback_in_data6(sprite, destroy_anim_sprite)
	sprite.callback = init_and_run_anim_fast_linear_translation
