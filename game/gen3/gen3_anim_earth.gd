class_name Gen3AnimEarth
extends Gen3AnimMotion # Ground and rock moves and the sandstorm, as `battle_anim_*.c` writes them.

const B_SIDE_OPPONENT: int = 1
const SE_M_DIG: int = 175
const SE_M_HEADBUTT: int = 162


func anim_bonemerang_projectile(sprite: Gen3BattleSprite) -> void: # `AnimBonemerangProjectile`
	sprite.x = get_battler_sprite_coord(vm.attacker, COORD_X_2)
	sprite.y = get_battler_sprite_coord(vm.attacker, COORD_Y_PIC_OFFSET)
	sprite.data[0] = 20
	sprite.data[2] = get_battler_sprite_coord(vm.target, COORD_X_2)
	sprite.data[4] = get_battler_sprite_coord(vm.target, COORD_Y_PIC_OFFSET)
	sprite.data[5] = -40
	init_anim_arc_translation(sprite)
	sprite.callback = anim_bonemerang_projectile_step


func anim_bonemerang_projectile_step(sprite: Gen3BattleSprite) -> void: # `AnimBonemerangProjectile_Step`
	if translate_anim_horizontal_arc(sprite):
		sprite.x += sprite.x2
		sprite.y += sprite.y2
		sprite.y2 = 0
		sprite.x2 = 0
		sprite.data[0] = 20
		sprite.data[2] = get_battler_sprite_coord(vm.attacker, COORD_X_2)
		sprite.data[4] = get_battler_sprite_coord(vm.attacker, COORD_Y_PIC_OFFSET)
		sprite.data[5] = 40
		init_anim_arc_translation(sprite)
		sprite.callback = anim_bonemerang_projectile_end


func anim_bonemerang_projectile_end(sprite: Gen3BattleSprite) -> void: # `AnimBonemerangProjectile_End`
	if translate_anim_horizontal_arc(sprite):
		destroy_anim_sprite(sprite)


func anim_bone_hit_projectile(sprite: Gen3BattleSprite) -> void: # `AnimBoneHitProjectile`
	init_sprite_pos_to_anim_target(sprite, true)
	if get_battler_side(vm.attacker) != B_SIDE_PLAYER:
		vm.args[2] = -vm.args[2]
	sprite.data[0] = vm.args[4]
	sprite.data[2] = get_battler_sprite_coord(vm.target, COORD_X_2) + vm.args[2]
	sprite.data[4] = get_battler_sprite_coord(vm.target, COORD_Y_PIC_OFFSET) + vm.args[3]
	sprite.callback = start_anim_linear_translation
	store_sprite_callback_in_data6(sprite, destroy_anim_sprite)


func anim_dirt_scatter(sprite: Gen3BattleSprite) -> void: # `AnimDirtScatter`
	init_sprite_pos_to_anim_attacker(sprite, true)
	var target_x_pos: int = get_battler_sprite_coord2(vm.target, COORD_X_2)
	var target_y_pos: int = get_battler_sprite_coord2(vm.target, COORD_Y_PIC_OFFSET)
	var x_offset: int = random() & 0x1F
	var y_offset: int = random() & 0x1F
	if x_offset > 16:
		x_offset = 16 - x_offset
	if y_offset > 16:
		y_offset = 16 - y_offset
	sprite.data[0] = vm.args[2]
	sprite.data[2] = target_x_pos + x_offset
	sprite.data[4] = target_y_pos + y_offset
	sprite.callback = start_anim_linear_translation
	store_sprite_callback_in_data6(sprite, destroy_sprite_and_matrix)


func anim_mud_sport_dirt(sprite: Gen3BattleSprite) -> void: # `AnimMudSportDirt`
	sprite.tile += 1
	if vm.args[0] == 0:
		sprite.x = get_battler_sprite_coord(vm.attacker, COORD_X_2) + vm.args[1]
		sprite.y = get_battler_sprite_coord(vm.attacker, COORD_Y_PIC_OFFSET) + vm.args[2]
		sprite.data[0] = 1 if vm.args[1] > 0 else -1
		sprite.callback = anim_mud_sport_dirt_rising
	else:
		sprite.x = vm.args[1]
		sprite.y = vm.args[2]
		sprite.y2 = -vm.args[2]
		sprite.callback = anim_mud_sport_dirt_falling


func anim_mud_sport_dirt_rising(sprite: Gen3BattleSprite) -> void: # `AnimMudSportDirtRising`
	sprite.data[1] += 1
	if sprite.data[1] > 1:
		sprite.data[1] = 0
		sprite.x += sprite.data[0]
	sprite.y -= 4
	if sprite.y < -4:
		destroy_anim_sprite(sprite)


func anim_mud_sport_dirt_falling(sprite: Gen3BattleSprite) -> void: # `AnimMudSportDirtFalling`
	match sprite.data[0]:
		0:
			sprite.y2 += 4
			if sprite.y2 >= 0:
				sprite.y2 = 0
				sprite.data[0] += 1
		1:
			sprite.data[1] += 1
			if sprite.data[1] > 0:
				sprite.data[1] = 0
				sprite.invisible = not sprite.invisible
				sprite.data[2] += 1
				if sprite.data[2] == 10:
					destroy_anim_sprite(sprite)


func anim_task_dig_down_movement(task_id: int) -> void: # `AnimTask_DigDownMovement`
	var task: Gen3BattleTask = tasks[task_id]
	if vm.args[0] == 0:
		task.run = anim_task_dig_bounce_movement
	else:
		task.run = anim_task_dig_end_bounce_movement_set_invisible
	task.run.call(task_id)


func anim_task_dig_bounce_movement(task_id: int) -> void: # `AnimTask_DigBounceMovement`
	var y: int = 0
	var task: Gen3BattleTask = tasks[task_id]
	match task.data[0]:
		0:
			task.data[10] = get_anim_battler_sprite_id(ANIM_ATTACKER)
			task.data[11] = get_battler_sprite_bg_priority_rank(vm.attacker)
			if task.data[11] == 1:
				task.data[12] = s16(layers[1].x)
				task.data[13] = s16(layers[1].y)
			else:
				task.data[12] = s16(layers[2].x)
				task.data[13] = s16(layers[2].y)
			y = get_battler_y_coord_with_elevation(vm.attacker)
			task.data[14] = y - 32
			task.data[15] = y + 32
			if task.data[14] < 0:
				task.data[14] = 0
			sprites[task.data[10]].invisible = true
			task.data[0] += 1
		1:
			set_dig_scanline_effect(task.data[11], task.data[14], task.data[15])
			task.data[0] += 1
		2:
			task.data[2] = task.data[2] + 6 & 0x7F
			task.data[4] += 1
			if task.data[4] > 2:
				task.data[4] = 0
				task.data[3] += 1
			task.data[5] = task.data[3] + (SINE[task.data[2]] >> 4)
			if task.data[11] == 1:
				layers[1].y = task.data[13] - task.data[5] & 0xFFFF
			else:
				layers[2].y = task.data[13] - task.data[5] & 0xFFFF
			if task.data[5] > 63:
				task.data[5] = 120 - task.data[14]
				if task.data[11] == 1:
					layers[1].y = task.data[13] - task.data[5] & 0xFFFF
				else:
					layers[2].y = task.data[13] - task.data[5] & 0xFFFF
				sprites[task.data[10]].x2 = 272 - sprites[task.data[10]].x
				task.data[0] += 1
		3:
			vm.scanlines.state = 3
			task.data[0] += 1
		4:
			destroy_anim_visual_task(task_id)
			sprites[task.data[10]].invisible = true


func anim_task_dig_end_bounce_movement_set_invisible(task_id: int) -> void: # `AnimTask_DigEndBounceMovementSetInvisible`
	var sprite_id: int = get_anim_battler_sprite_id(ANIM_ATTACKER)
	sprites[sprite_id].invisible = true
	sprites[sprite_id].x2 = 0
	sprites[sprite_id].y2 = 0
	if get_battler_sprite_bg_priority_rank(vm.attacker) == 1:
		layers[1].y = 0
	else:
		layers[2].y = 0
	destroy_anim_visual_task(task_id)


func anim_task_dig_up_movement(task_id: int) -> void: # `AnimTask_DigUpMovement`
	var task: Gen3BattleTask = tasks[task_id]
	if vm.args[0] == 0:
		task.run = anim_task_dig_set_visible_underground
	else:
		task.run = anim_task_dig_rise_up_from_hole
	task.run.call(task_id)


func anim_task_dig_set_visible_underground(task_id: int) -> void: # `AnimTask_DigSetVisibleUnderground`
	var task: Gen3BattleTask = tasks[task_id]
	match task.data[0]:
		0:
			task.data[10] = get_anim_battler_sprite_id(ANIM_ATTACKER)
			sprites[task.data[10]].invisible = false
			sprites[task.data[10]].x2 = 0
			sprites[task.data[10]].y2 = 160 - sprites[task.data[10]].y
			task.data[0] += 1
		1:
			destroy_anim_visual_task(task_id)


func anim_task_dig_rise_up_from_hole(task_id: int) -> void: # `AnimTask_DigRiseUpFromHole`
	var y: int = 0
	var task: Gen3BattleTask = tasks[task_id]
	match task.data[0]:
		0:
			task.data[10] = get_anim_battler_sprite_id(ANIM_ATTACKER)
			task.data[11] = get_battler_sprite_bg_priority_rank(vm.attacker)
			if task.data[11] == 1:
				task.data[12] = s16(layers[1].x)
			else:
				task.data[12] = s16(layers[2].x)
			y = get_battler_y_coord_with_elevation(vm.attacker)
			task.data[14] = y - 32
			task.data[15] = y + 32
			task.data[0] += 1
		1:
			set_dig_scanline_effect(task.data[11], 0, task.data[15])
			task.data[0] += 1
		2:
			sprites[task.data[10]].y2 = 96
			task.data[0] += 1
		3:
			sprites[task.data[10]].y2 -= 8
			if sprites[task.data[10]].y2 == 0:
				vm.scanlines.state = 3
				task.data[0] += 1
		4:
			destroy_anim_visual_task(task_id)


func set_dig_scanline_effect(use_bg1: int, y: int, end_y: int) -> void: # `SetDigScanlineEffect`
	var bg_x: int = 0
	var scanline_params: int = 0
	if use_bg1 == 1:
		bg_x = s16(layers[1].x)
		scanline_params = BG1HOFS
	else:
		bg_x = s16(layers[2].x)
		scanline_params = BG2HOFS
	if y < 0:
		y = 0
	while y < end_y:
		vm.scanlines.lines[0][y] = bg_x & 0xFFFF
		vm.scanlines.lines[1][y] = bg_x & 0xFFFF
		y += 1
	while y < 160:
		vm.scanlines.lines[0][y] = bg_x + 240 & 0xFFFF
		vm.scanlines.lines[1][y] = bg_x + 240 & 0xFFFF
		y += 1
	set_scanline(scanline_params)


func anim_dirt_plume_particle(sprite: Gen3BattleSprite) -> void: # `AnimDirtPlumeParticle`
	var battler: int = 0
	if vm.args[0] == 0:
		battler = vm.attacker
	else:
		battler = vm.target
	var x_offset: int = 24
	if vm.args[1] == 1:
		x_offset *= -1
		vm.args[2] *= -1
	sprite.x = get_battler_sprite_coord(battler, COORD_X_2) + x_offset
	sprite.y = get_battler_y_coord_with_elevation(battler) + 30
	sprite.data[0] = vm.args[5]
	sprite.data[2] = sprite.x + vm.args[2]
	sprite.data[4] = sprite.y + vm.args[3]
	sprite.data[5] = vm.args[4]
	init_anim_arc_translation(sprite)
	sprite.callback = anim_dirt_plume_particle_step


func anim_dirt_plume_particle_step(sprite: Gen3BattleSprite) -> void: # `AnimDirtPlumeParticle_Step`
	if translate_anim_horizontal_arc(sprite):
		destroy_anim_sprite(sprite)


func anim_dig_dirt_mound(sprite: Gen3BattleSprite) -> void: # `AnimDigDirtMound`
	var battler: int = 0
	if vm.args[0] == 0:
		battler = vm.attacker
	else:
		battler = vm.target
	sprite.x = get_battler_sprite_coord(battler, COORD_X) - 16 + vm.args[1] * 32
	sprite.y = get_battler_y_coord_with_elevation(battler) + 32
	sprite.tile = (sprite.tile + vm.args[1] * 8) & 0xFFFF
	store_sprite_callback_in_data6(sprite, destroy_anim_sprite)
	sprite.data[0] = vm.args[2]
	sprite.callback = wait_anim_for_duration


func anim_task_horizontal_shake(task_id: int) -> void: # `AnimTask_HorizontalShake`
	var task: Gen3BattleTask = tasks[task_id]
	if vm.args[1] != 0:
		task.data[15] = vm.args[1] + 3
		task.data[14] = task.data[15]
	else:
		task.data[15] = s16(vm.power / 10 + 3)
		task.data[14] = s16(task.data[15])
	task.data[3] = vm.args[2]
	match vm.args[0]:
		5:
			task.data[13] = s16(layers[3].x)
			task.run = anim_task_shake_platforms
		4:
			task.data[13] = 0
			for i: int in 4:
				if is_battler_sprite_visible(i):
					task.data[9 + task.data[13]] = vm.battler_sprites[i]
					task.data[13] += 1
			task.run = anim_task_shake_battlers
		_:
			task.data[9] = get_anim_battler_sprite_id(vm.args[0])
			if task.data[9] == 255:
				destroy_anim_visual_task(task_id)
			else:
				task.data[13] = 1
				task.run = anim_task_shake_battlers


func anim_task_shake_platforms(task_id: int) -> void: # `AnimTask_ShakePlatforms`
	var task: Gen3BattleTask = tasks[task_id]
	match task.data[0]:
		0:
			task.data[1] += 1
			if task.data[1] > 1:
				task.data[1] = 0
				if task.data[2] & 1 == 0:
					layers[3].x = task.data[13] + task.data[15] & 0xFFFF
				else:
					layers[3].x = task.data[13] - task.data[15] & 0xFFFF
				task.data[2] += 1
				if task.data[2] == task.data[3]:
					task.data[2] = 0
					task.data[14] -= 1
					task.data[0] += 1
		1:
			task.data[1] += 1
			if task.data[1] > 1:
				task.data[1] = 0
				if task.data[2] & 1 == 0:
					layers[3].x = task.data[13] + task.data[14] & 0xFFFF
				else:
					layers[3].x = task.data[13] - task.data[14] & 0xFFFF
				task.data[2] += 1
				if task.data[2] == 4:
					task.data[2] = 0
					task.data[14] -= 1
					if task.data[14] == 0:
						task.data[0] += 1
		2:
			layers[3].x = task.data[13] & 0xFFFF
			destroy_anim_visual_task(task_id)


func anim_task_shake_battlers(task_id: int) -> void: # `AnimTask_ShakeBattlers`
	var task: Gen3BattleTask = tasks[task_id]
	match task.data[0]:
		0:
			task.data[1] += 1
			if task.data[1] > 1:
				task.data[1] = 0
				set_battlers_x_offset_for_shake(task)
				task.data[2] += 1
				if task.data[2] == task.data[3]:
					task.data[2] = 0
					task.data[14] -= 1
					task.data[0] += 1
		1:
			task.data[1] += 1
			if task.data[1] > 1:
				task.data[1] = 0
				set_battlers_x_offset_for_shake(task)
				task.data[2] += 1
				if task.data[2] == 4:
					task.data[2] = 0
					task.data[14] -= 1
					if task.data[14] == 0:
						task.data[0] += 1
		2:
			for i: int in range(task.data[13]):
				sprites[task.data[9 + i]].x2 = 0
			destroy_anim_visual_task(task_id)


func set_battlers_x_offset_for_shake(task: Gen3BattleTask) -> void: # `SetBattlersXOffsetForShake`
	var x_offset: int = 0
	if task.data[2] & 1 == 0:
		x_offset = task.data[14] / 2 + (task.data[14] & 1)
	else:
		x_offset = -(task.data[14] / 2)
	for i: int in range(task.data[13]):
		sprites[task.data[9 + i]].x2 = x_offset


func anim_task_is_power_over99(task_id: int) -> void: # `AnimTask_IsPowerOver99`
	vm.args[7] = s16(int(vm.power > 99))
	destroy_anim_visual_task(task_id)


func anim_task_position_fissure_bg_on_battler(task_id: int) -> void: # `AnimTask_PositionFissureBgOnBattler`
	var battler: int = vm.target if vm.args[0] & ANIM_TARGET != 0 else vm.attacker
	if vm.args[0] > ANIM_TARGET:
		battler = battler ^ 2
	var new_task: Gen3BattleTask = tasks[stage.create_task(wait_for_fissure_completion, vm.args[1])]
	new_task.data[1] = 32 - get_battler_sprite_coord(battler, COORD_X_2) & 0x1FF
	new_task.data[2] = 64 - get_battler_sprite_coord(battler, COORD_Y_PIC_OFFSET) & 0xFF
	layers[3].x = new_task.data[1] & 0xFFFF
	layers[3].y = new_task.data[2] & 0xFFFF
	new_task.data[3] = vm.args[2]
	destroy_anim_visual_task(task_id)


func wait_for_fissure_completion(task_id: int) -> void: # `WaitForFissureCompletion`
	var task: Gen3BattleTask = tasks[task_id]
	if vm.args[7] == task.data[3]:
		layers[3].x = 0
		layers[3].y = 0
		stage.destroy_task(task_id)
	else:
		layers[3].x = task.data[1] & 0xFFFF
		layers[3].y = task.data[2] & 0xFFFF


func anim_falling_rock(sprite: Gen3BattleSprite) -> void: # `AnimFallingRock`
	if vm.args[3] != 0:
		var found: Vector2i = set_average_battler_positions(vm.target, 0)
		sprite.x = found.x
		sprite.y = found.y
	sprite.x += vm.args[0]
	sprite.y += 14
	sprite.start_anim(vm.args[1])
	sprite.animate()
	sprite.data[0] = 0
	sprite.data[1] = 0
	sprite.data[2] = 4
	sprite.data[3] = 16
	sprite.data[4] = -70
	sprite.data[5] = vm.args[2]
	store_sprite_callback_in_data6(sprite, anim_falling_rock_step)
	sprite.callback = translate_sprite_in_ellipse
	sprite.callback.call(sprite)


func anim_falling_rock_step(sprite: Gen3BattleSprite) -> void: # `AnimFallingRock_Step`
	sprite.x += sprite.data[5]
	sprite.data[0] = 192
	sprite.data[1] = sprite.data[5]
	sprite.data[2] = 4
	sprite.data[3] = 32
	sprite.data[4] = -24
	store_sprite_callback_in_data6(sprite, destroy_sprite_and_matrix)
	sprite.callback = translate_sprite_in_ellipse
	sprite.callback.call(sprite)


func anim_rock_fragment(sprite: Gen3BattleSprite) -> void: # `AnimRockFragment`
	sprite.start_anim(vm.args[5])
	sprite.animate()
	if get_battler_side(vm.attacker) != B_SIDE_PLAYER:
		sprite.x -= vm.args[0]
	else:
		sprite.x += vm.args[0]
	sprite.y += vm.args[1]
	sprite.data[0] = vm.args[4]
	sprite.data[1] = sprite.x
	sprite.data[2] = sprite.x + vm.args[2]
	sprite.data[3] = sprite.y
	sprite.data[4] = sprite.y + vm.args[3]
	init_sprite_data_for_linear_translation(sprite)
	sprite.data[3] = 0
	sprite.data[4] = 0
	sprite.callback = translate_sprite_linear_fixed_point
	store_sprite_callback_in_data6(sprite, destroy_sprite_and_matrix)


func anim_particle_in_vortex(sprite: Gen3BattleSprite) -> void: # `AnimParticleInVortex`
	if vm.args[6] == ANIM_ATTACKER:
		init_sprite_pos_to_anim_attacker(sprite, false)
	else:
		init_sprite_pos_to_anim_target(sprite, false)
	sprite.data[0] = vm.args[3]
	sprite.data[1] = vm.args[2]
	sprite.data[2] = vm.args[4]
	sprite.data[3] = vm.args[5]
	sprite.callback = anim_particle_in_vortex_step


func anim_particle_in_vortex_step(sprite: Gen3BattleSprite) -> void: # `AnimParticleInVortex_Step`
	sprite.data[4] += sprite.data[1]
	sprite.y2 = -(sprite.data[4] >> 8)
	sprite.x2 = sine(sprite.data[5], sprite.data[3])
	sprite.data[5] = sprite.data[5] + sprite.data[2] & 0xFF
	sprite.data[0] -= 1
	if sprite.data[0] == -1:
		destroy_anim_sprite(sprite)


func anim_task_load_sandstorm_background(task_id: int) -> void: # `AnimTask_LoadSandstormBackground`
	var var0: int = 0
	set_reg(BLDCNT, 0x3F42)
	set_reg(BLDALPHA, 0x1000)
	set_anim_bg_attribute(1, BG_ANIM_PRIORITY, 1)
	set_anim_bg_attribute(1, BG_ANIM_SCREEN_SIZE, 0)
	set_anim_bg_attribute(1, BG_ANIM_CHAR_BASE_BLOCK, 1)
	layers[1].x = 0
	layers[1].y = 0
	set_reg(BG1HOFS, layers[1].x)
	set_reg(BG1VOFS, layers[1].y)
	var anim_bg: Vector3i = get_battle_anim_bg1_data()
	anim_load_compressed_bg_gfx(anim_bg.x, vm.table("gBattleAnimBgImage_Sandstorm"), anim_bg.y)
	anim_load_compressed_bg_tilemap_handle_contest(anim_bg, vm.table("gBattleAnimBgTilemap_Sandstorm"), 0)
	load_palette(vm.table("gBattleAnimSpritePal_FlyingDirt"), 0 + anim_bg.z * 16 & 0xFFFF, 32)
	if vm.args[0] != 0 and get_battler_side(vm.attacker) != B_SIDE_PLAYER:
		var0 = 1
	tasks[task_id].data[0] = var0
	tasks[task_id].run = anim_task_load_sandstorm_background_step


func anim_task_load_sandstorm_background_step(task_id: int) -> void: # `AnimTask_LoadSandstormBackground_Step`
	var anim_bg: Vector3i = Vector3i.ZERO
	if tasks[task_id].data[0] == 0:
		layers[1].x += -6
	else:
		layers[1].x += 6
	layers[1].y += -1
	match tasks[task_id].data[12]:
		0:
			tasks[task_id].data[10] += 1
			if tasks[task_id].data[10] == 4:
				tasks[task_id].data[10] = 0
				tasks[task_id].data[11] += 1
				set_reg(BLDALPHA, (16 - tasks[task_id].data[11] << 8 | tasks[task_id].data[11]) & 0xFFFF)
				if tasks[task_id].data[11] == 7:
					tasks[task_id].data[12] += 1
					tasks[task_id].data[11] = 0
		1:
			tasks[task_id].data[11] += 1
			if tasks[task_id].data[11] == 101:
				tasks[task_id].data[11] = 7
				tasks[task_id].data[12] += 1
		2:
			tasks[task_id].data[10] += 1
			if tasks[task_id].data[10] == 4:
				tasks[task_id].data[10] = 0
				tasks[task_id].data[11] -= 1
				set_reg(BLDALPHA, (16 - tasks[task_id].data[11] << 8 | tasks[task_id].data[11]) & 0xFFFF)
				if tasks[task_id].data[11] == 0:
					tasks[task_id].data[12] += 1
					tasks[task_id].data[11] = 0
		3:
			anim_bg = get_battle_anim_bg1_data()
			clear_battle_anim_bg(anim_bg.x)
			tasks[task_id].data[12] += 1
		4:
			set_anim_bg_attribute(1, BG_ANIM_CHAR_BASE_BLOCK, 0)
			layers[1].x = 0
			layers[1].y = 0
			set_reg(BLDCNT, 0)
			set_reg(BLDALPHA, 0)
			set_anim_bg_attribute(1, BG_ANIM_PRIORITY, 1)
			destroy_anim_visual_task(task_id)


func anim_flying_sand_crescent(sprite: Gen3BattleSprite) -> void: # `AnimFlyingSandCrescent`
	if sprite.data[0] == 0:
		if vm.args[3] != 0 and get_battler_side(vm.attacker) != B_SIDE_PLAYER:
			sprite.x = 304
			vm.args[1] = -vm.args[1]
			sprite.data[5] = 1
			sprite.mirror = Gen3BattleSprite.FLIP_H
		else:
			sprite.x = -64
		sprite.y = vm.args[0]
		set_subsprites(sprite, "sFlyingSandSubsprites")
		sprite.data[1] = vm.args[1]
		sprite.data[2] = vm.args[2]
		sprite.data[0] += 1
	else:
		sprite.data[3] += sprite.data[1]
		sprite.data[4] += sprite.data[2]
		sprite.x2 += sprite.data[3] >> 8
		sprite.y2 += sprite.data[4] >> 8
		sprite.data[3] &= 0xFF
		sprite.data[4] &= 0xFF
		if sprite.data[5] == 0:
			if sprite.x + sprite.x2 > 272:
				sprite.callback = destroy_anim_sprite
		elif sprite.x + sprite.x2 < -32:
			sprite.callback = destroy_anim_sprite


func anim_raise_sprite(sprite: Gen3BattleSprite) -> void: # `AnimRaiseSprite`
	sprite.start_anim(vm.args[4])
	init_sprite_pos_to_anim_attacker(sprite, false)
	sprite.data[0] = vm.args[3]
	sprite.data[2] = sprite.x
	sprite.data[4] = sprite.y + vm.args[2]
	sprite.callback = start_anim_linear_translation
	store_sprite_callback_in_data6(sprite, destroy_anim_sprite)


func anim_task_rollout(task_id: int) -> void: # `AnimTask_Rollout`
	var task: Gen3BattleTask = tasks[task_id]
	var var0: int = get_battler_sprite_coord(vm.attacker, COORD_X_2)
	var var1: int = get_battler_sprite_coord(vm.attacker, COORD_Y) + 24 & 0xFFFF
	var var2: int = get_battler_sprite_coord(vm.target, COORD_X_2)
	var var3: int = get_battler_sprite_coord(vm.target, COORD_Y) + 24 & 0xFFFF
	if vm.attacker ^ 2 == vm.target:
		var3 = var1
	var rollout_counter: int = get_rollout_counter()
	if rollout_counter == 1:
		task.data[8] = 32
	else:
		task.data[8] = 48 - rollout_counter * 8
	task.data[0] = 0
	task.data[11] = 0
	task.data[9] = 0
	task.data[12] = 1
	task.data[10] = task.data[8] / 8 - 1
	task.data[2] = s16(var0 * 8)
	task.data[3] = s16(var1 * 8)
	task.data[4] = s16((var2 - var0) * 8 / task.data[8])
	task.data[5] = s16((var3 - var1) * 8 / task.data[8])
	task.data[6] = 0
	task.data[7] = 0
	var pan1: int = battle_anim_adjust_panning(SOUND_PAN_ATTACKER)
	var pan2: int = battle_anim_adjust_panning(SOUND_PAN_TARGET)
	task.data[13] = pan1
	task.data[14] = (pan2 - pan1) / task.data[8]
	task.data[1] = rollout_counter
	task.data[15] = get_anim_battler_sprite_id(ANIM_ATTACKER)
	task.run = anim_task_rollout_step


func anim_task_rollout_step(task_id: int) -> void: # `AnimTask_Rollout_Step`
	var task: Gen3BattleTask = tasks[task_id]
	match task.data[0]:
		0:
			task.data[6] -= task.data[4]
			task.data[7] -= task.data[5]
			sprites[task.data[15]].x2 = task.data[6] >> 3
			sprites[task.data[15]].y2 = task.data[7] >> 3
			task.data[9] += 1
			if task.data[9] == 10:
				task.data[11] = 20
				task.data[0] += 1
			play(SE_M_HEADBUTT, task.data[13])
		1:
			task.data[11] -= 1
			if task.data[11] == 0:
				task.data[0] += 1
		2:
			task.data[9] -= 1
			if task.data[9] != 0:
				task.data[6] += task.data[4]
				task.data[7] += task.data[5]
			else:
				task.data[6] = 0
				task.data[7] = 0
				task.data[0] += 1
			sprites[task.data[15]].x2 = task.data[6] >> 3
			sprites[task.data[15]].y2 = task.data[7] >> 3
		3:
			task.data[2] += task.data[4]
			task.data[3] += task.data[5]
			task.data[9] += 1
			if task.data[9] >= task.data[10]:
				task.data[9] = 0
				create_rollout_dirt_sprite(task)
				task.data[13] += task.data[14]
				play(SE_M_DIG, task.data[13])
			task.data[8] -= 1
			if task.data[8] == 0:
				task.data[0] += 1
		4:
			if task.data[11] == 0:
				destroy_anim_visual_task(task_id)


func create_rollout_dirt_sprite(task: Gen3BattleTask) -> void: # `CreateRolloutDirtSprite`
	var sprite_template: Variant = null
	var tile_offset: int = 0
	match task.data[1]:
		1:
			sprite_template = vm.template("gRolloutMudSpriteTemplate")
			tile_offset = 0
		2, 3:
			sprite_template = vm.template("gRolloutRockSpriteTemplate")
			tile_offset = 80
		4:
			sprite_template = vm.template("gRolloutRockSpriteTemplate")
			tile_offset = 64
		5:
			sprite_template = vm.template("gRolloutRockSpriteTemplate")
			tile_offset = 48
		_:
			return
	var x: int = task.data[2] >> 3
	var y: int = task.data[3] >> 3
	x = (x + task.data[12] * 4) & 0xFFFF
	var sprite_id: int = create_sprite(sprite_template, x, y, 35)
	if sprite_id != 64:
		sprites[sprite_id].data[0] = 18
		sprites[sprite_id].data[2] = s16(task.data[12] * 20 + x + task.data[1] * 3)
		sprites[sprite_id].data[4] = s16(y)
		sprites[sprite_id].data[5] = -16 - task.data[1] * 2
		sprites[sprite_id].tile = (sprites[sprite_id].tile + tile_offset) & 0xFFFF
		init_anim_arc_translation(sprites[sprite_id])
		task.data[11] += 1
	task.data[12] *= -1


func anim_rollout_particle(sprite: Gen3BattleSprite) -> void: # `AnimRolloutParticle`
	if translate_anim_horizontal_arc(sprite):
		var task_id: int = find_task_id_by_func(anim_task_rollout_step)
		if task_id != 255:
			tasks[task_id].data[11] -= 1
		stage.destroy_sprite(sprite)


func get_rollout_counter() -> int: # `GetRolloutCounter`
	var ret_val: int = vm.rollout & 0xFF
	var var0: int = ret_val - 1 & 0xFF
	if var0 > 4:
		ret_val = 1
	return ret_val


func anim_rock_tomb(sprite: Gen3BattleSprite) -> void: # `AnimRockTomb`
	sprite.start_anim(vm.args[4])
	sprite.x2 = vm.args[0]
	sprite.data[2] = vm.args[1]
	sprite.data[3] -= vm.args[2]
	sprite.data[0] = 3
	sprite.data[1] = vm.args[3]
	sprite.callback = anim_rock_tomb_step
	sprite.invisible = true


func anim_rock_tomb_step(sprite: Gen3BattleSprite) -> void: # `AnimRockTomb_Step`
	sprite.invisible = false
	if sprite.data[3] != 0:
		sprite.y2 = sprite.data[2] + sprite.data[3]
		sprite.data[3] += sprite.data[0]
		sprite.data[0] += 1
		if sprite.data[3] > 0:
			sprite.data[3] = 0
	else:
		sprite.data[1] -= 1
		if sprite.data[1] == 0:
			destroy_anim_sprite(sprite)


func anim_rock_blast_rock(sprite: Gen3BattleSprite) -> void: # `AnimRockBlastRock`
	if get_battler_side(vm.attacker) == B_SIDE_OPPONENT:
		sprite.start_affine(1)
	translate_anim_sprite_to_target_mon_location(sprite)


func anim_rock_scatter(sprite: Gen3BattleSprite) -> void: # `AnimRockScatter`
	sprite.x = get_battler_sprite_coord(vm.target, COORD_X)
	sprite.y = get_battler_sprite_coord(vm.target, COORD_Y)
	sprite.x += vm.args[0]
	sprite.y += vm.args[1]
	sprite.data[1] = vm.args[0]
	sprite.data[2] = vm.args[1]
	sprite.data[5] = vm.args[2]
	sprite.start_anim(vm.args[3])
	sprite.callback = anim_rock_scatter_step


func anim_rock_scatter_step(sprite: Gen3BattleSprite) -> void: # `AnimRockScatter_Step`
	sprite.data[0] += 8
	sprite.data[3] += sprite.data[1]
	sprite.data[4] += sprite.data[2]
	sprite.x2 += sprite.data[3] / 40
	sprite.y2 -= sine(sprite.data[0], sprite.data[5])
	if sprite.data[0] > 140:
		destroy_anim_sprite(sprite)


func anim_task_get_seismic_toss_damage_level(task_id: int) -> void: # `AnimTask_GetSeismicTossDamageLevel`
	if vm.damage < 33:
		vm.args[7] = 0
	if vm.damage - 33 < 33:
		vm.args[7] = 1
	if vm.damage > 65:
		vm.args[7] = 2
	destroy_anim_visual_task(task_id)


func anim_task_move_seismic_toss_bg(task_id: int) -> void: # `AnimTask_MoveSeismicTossBg`
	if tasks[task_id].data[0] == 0:
		update_anim_bg3_screen_size(false)
		tasks[task_id].data[1] = 200
	layers[3].y += tasks[task_id].data[1] / 10
	tasks[task_id].data[1] -= 3
	if tasks[task_id].data[0] == 120:
		update_anim_bg3_screen_size(true)
		destroy_anim_visual_task(task_id)
	tasks[task_id].data[0] += 1


func anim_task_seismic_toss_bg_accelerate_down_at_end(task_id: int) -> void: # `AnimTask_SeismicTossBgAccelerateDownAtEnd`
	if tasks[task_id].data[0] == 0:
		update_anim_bg3_screen_size(false)
		tasks[task_id].data[0] += 1
		tasks[task_id].data[2] = s16(layers[3].y)
	tasks[task_id].data[1] += 80
	tasks[task_id].data[1] &= 0xFF
	layers[3].y = tasks[task_id].data[2] + cosine(4, tasks[task_id].data[1]) & 0xFFFF
	if vm.args[7] == 0xFFF:
		layers[3].y = 0
		update_anim_bg3_screen_size(true)
		destroy_anim_visual_task(task_id)
