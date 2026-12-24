class_name Gen3AnimIce
extends Gen3AnimMotion # Ice moves and hail, as `battle_anim_*.c` writes them.


func anim_ice_punch_swirling_particle(sprite: Gen3BattleSprite) -> void: # `AnimIcePunchSwirlingParticle`
	sprite.data[0] = vm.args[0]
	sprite.data[1] = 60
	sprite.data[2] = 9
	sprite.data[3] = 30
	sprite.data[4] = -512
	store_sprite_callback_in_data6(sprite, destroy_anim_sprite)
	sprite.callback = translate_sprite_in_growing_circle
	sprite.callback.call(sprite)


func anim_ice_beam_particle(sprite: Gen3BattleSprite) -> void: # `AnimIceBeamParticle`
	init_sprite_pos_to_anim_attacker(sprite, true)
	sprite.data[2] = get_battler_sprite_coord(vm.target, COORD_X_2)
	if get_battler_side(vm.attacker) != B_SIDE_PLAYER:
		sprite.data[2] -= vm.args[2]
	else:
		sprite.data[2] += vm.args[2]
	sprite.data[4] = get_battler_sprite_coord(vm.target, COORD_Y_PIC_OFFSET) + vm.args[3]
	sprite.data[0] = vm.args[4]
	store_sprite_callback_in_data6(sprite, destroy_anim_sprite)
	sprite.callback = start_anim_linear_translation


func anim_ice_effect_particle(sprite: Gen3BattleSprite) -> void: # `AnimIceEffectParticle`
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
	store_sprite_callback_in_data6(sprite, anim_flicker_ice_effect_particle)
	sprite.callback = run_stored_callback_when_affine_anim_ends


func anim_flicker_ice_effect_particle(sprite: Gen3BattleSprite) -> void: # `AnimFlickerIceEffectParticle`
	sprite.invisible = not sprite.invisible
	sprite.data[0] += 1
	if sprite.data[0] == 20:
		destroy_sprite_and_matrix(sprite)


func anim_swirling_snowball(sprite: Gen3BattleSprite) -> void: # `AnimSwirlingSnowball`
	var temp_data_holder: Array[int] = [0, 0, 0, 0, 0, 0, 0, 0]
	init_sprite_pos_to_anim_attacker(sprite, true)
	sprite.data[0] = vm.args[4]
	sprite.data[1] = sprite.x
	sprite.data[3] = sprite.y
	if vm.args[5] == 0:
		sprite.data[2] = get_battler_sprite_coord(vm.target, COORD_X_2)
		sprite.data[4] = get_battler_sprite_coord(vm.target, COORD_Y_PIC_OFFSET) + vm.args[3]
	else:
		var found: Vector2i = set_average_battler_positions(vm.target, 1)
		sprite.data[2] = found.x
		sprite.data[4] = found.y
	if get_battler_side(vm.attacker) != B_SIDE_PLAYER:
		sprite.data[2] -= vm.args[2]
	else:
		sprite.data[2] += vm.args[2]
	for i: int in 8:
		temp_data_holder[i] = sprite.data[i]
	init_anim_fast_linear_translation_with_speed(sprite)
	sprite.data[1] ^= 1
	sprite.data[2] ^= 1
	while true:
		sprite.data[0] = 1
		anim_fast_translate_linear(sprite)
		if sprite.x + sprite.x2 > 0x100 or sprite.x + sprite.x2 < -16 or sprite.y + sprite.y2 > 160 or sprite.y + sprite.y2 < -16:
			break
	sprite.x += sprite.x2
	sprite.y += sprite.y2
	sprite.y2 = 0
	sprite.x2 = 0
	for i: int in 8:
		sprite.data[i] = temp_data_holder[i]
	sprite.callback = init_anim_fast_linear_translation_with_speed_and_pos
	store_sprite_callback_in_data6(sprite, anim_swirling_snowball_step1)


func anim_swirling_snowball_step1(sprite: Gen3BattleSprite) -> void: # `AnimSwirlingSnowball_Step1`
	sprite.x += sprite.x2
	sprite.y += sprite.y2
	sprite.y2 = 0
	sprite.x2 = 0
	sprite.data[0] = 128
	var temp_var: int = 20 if get_battler_side(vm.attacker) != B_SIDE_PLAYER else -20
	sprite.data[3] = sine(sprite.data[0], temp_var)
	sprite.data[4] = cosine(sprite.data[0], 0xF)
	sprite.data[5] = 0
	sprite.callback = anim_swirling_snowball_step2
	sprite.callback.call(sprite)


func anim_swirling_snowball_step2(sprite: Gen3BattleSprite) -> void: # `AnimSwirlingSnowball_Step2`
	var temp_var: int = 20 if get_battler_side(vm.attacker) != B_SIDE_PLAYER else -20
	if sprite.data[5] <= 31:
		sprite.x2 = sine(sprite.data[0], temp_var) - sprite.data[3]
		sprite.y2 = cosine(sprite.data[0], 15) - sprite.data[4]
		sprite.data[0] = sprite.data[0] + 16 & 0xFF
		sprite.data[5] += 1
	else:
		sprite.x += sprite.x2
		sprite.y += sprite.y2
		sprite.y2 = 0
		sprite.x2 = 0
		sprite.data[4] = 0
		sprite.data[3] = 0
		sprite.callback = anim_swirling_snowball_end


func anim_swirling_snowball_end(sprite: Gen3BattleSprite) -> void: # `AnimSwirlingSnowball_End`
	sprite.data[0] = 1
	anim_fast_translate_linear(sprite)
	if sprite.x + sprite.x2 > 256 or sprite.x + sprite.x2 < -16 or sprite.y + sprite.y2 > 256 or sprite.y + sprite.y2 < -16:
		destroy_anim_sprite(sprite)


func anim_move_particle_beyond_target(sprite: Gen3BattleSprite) -> void: # `AnimMoveParticleBeyondTarget`
	var temp_data_holder: Array[int] = [0, 0, 0, 0, 0, 0, 0, 0]
	init_sprite_pos_to_anim_attacker(sprite, true)
	sprite.data[0] = vm.args[4]
	sprite.data[1] = sprite.x
	sprite.data[3] = sprite.y
	if vm.args[7] == 0:
		sprite.data[2] = get_battler_sprite_coord(vm.target, COORD_X_2)
		sprite.data[4] = get_battler_sprite_coord(vm.target, COORD_Y_PIC_OFFSET)
	else:
		var found: Vector2i = set_average_battler_positions(vm.target, 1)
		sprite.data[2] = found.x
		sprite.data[4] = found.y
	if get_battler_side(vm.attacker) != B_SIDE_PLAYER:
		sprite.data[2] -= vm.args[2]
	else:
		sprite.data[2] += vm.args[2]
	sprite.data[4] += vm.args[3]
	init_anim_fast_linear_translation_with_speed(sprite)
	for i: int in 8:
		temp_data_holder[i] = sprite.data[i]
	sprite.data[1] ^= 1
	sprite.data[2] ^= 1
	while true:
		sprite.data[0] = 1
		anim_fast_translate_linear(sprite)
		if sprite.x + sprite.x2 > 0x100 or sprite.x + sprite.x2 < -16 or sprite.y + sprite.y2 > 160 or sprite.y + sprite.y2 < -16:
			break
	sprite.x += sprite.x2
	sprite.y += sprite.y2
	sprite.y2 = 0
	sprite.x2 = 0
	for i: int in 8:
		sprite.data[i] = temp_data_holder[i]
	sprite.data[5] = vm.args[5]
	sprite.data[6] = vm.args[6]
	sprite.callback = anim_wiggle_particle_towards_target


func anim_wiggle_particle_towards_target(sprite: Gen3BattleSprite) -> void: # `AnimWiggleParticleTowardsTarget`
	anim_fast_translate_linear(sprite)
	if sprite.data[0] == 0:
		sprite.data[0] = 1
	sprite.y2 += sine(sprite.data[7], sprite.data[5])
	sprite.data[7] = sprite.data[7] + sprite.data[6] & 0xFF
	if sprite.data[0] == 1:
		if sprite.x + sprite.x2 > 0x100 or sprite.x + sprite.x2 < -16 or sprite.y + sprite.y2 > 160 or sprite.y + sprite.y2 < -16:
			destroy_anim_sprite(sprite)


func anim_wave_from_center_of_target(sprite: Gen3BattleSprite) -> void: # `AnimWaveFromCenterOfTarget`
	if sprite.data[0] == 0:
		if vm.args[2] == 0:
			init_sprite_pos_to_anim_target(sprite, false)
		else:
			var found: Vector2i = set_average_battler_positions(vm.target, 0)
			sprite.x = found.x
			sprite.y = found.y
			if get_battler_side(vm.attacker) != B_SIDE_PLAYER:
				vm.args[0] = -vm.args[0]
			sprite.x += vm.args[0]
			sprite.y += vm.args[1]
		sprite.data[0] += 1
	elif sprite.anim.ended:
		destroy_anim_sprite(sprite)


func init_swirling_fog_anim(sprite: Gen3BattleSprite) -> void: # `InitSwirlingFogAnim`
	var temp_var: int = 0
	var battler: int = 0
	if vm.args[4] == 0:
		if vm.args[5] == 0:
			init_sprite_pos_to_anim_attacker(sprite, false)
		else:
			var found: Vector2i = set_average_battler_positions(vm.attacker, 0)
			sprite.x = found.x
			sprite.y = found.y
			if get_battler_side(vm.attacker) != B_SIDE_PLAYER:
				sprite.x -= vm.args[0]
			else:
				sprite.x += vm.args[0]
			sprite.y += vm.args[1]
		battler = vm.attacker
	else:
		if vm.args[5] == 0:
			init_sprite_pos_to_anim_target(sprite, false)
		else:
			var found_2: Vector2i = set_average_battler_positions(vm.target, 0)
			sprite.x = found_2.x
			sprite.y = found_2.y
			if get_battler_side(vm.target) != B_SIDE_PLAYER:
				sprite.x -= vm.args[0]
			else:
				sprite.x += vm.args[0]
			sprite.y += vm.args[1]
		battler = vm.target
	sprite.data[7] = battler
	if vm.args[5] == 0 or not is_double_battle():
		temp_var = 0x20
	else:
		temp_var = 0x40
	sprite.data[6] = temp_var
	if get_battler_side(vm.target) == B_SIDE_PLAYER:
		sprite.y += 8
	sprite.data[0] = vm.args[3]
	sprite.data[1] = sprite.x
	sprite.data[2] = sprite.x
	sprite.data[3] = sprite.y
	sprite.data[4] = sprite.y + vm.args[2]
	init_anim_linear_translation(sprite)
	sprite.data[5] = 64
	sprite.callback = anim_swirling_fog_anim
	sprite.callback.call(sprite)


func anim_swirling_fog_anim(sprite: Gen3BattleSprite) -> void: # `AnimSwirlingFogAnim`
	if not anim_translate_linear(sprite):
		sprite.x2 += sine(sprite.data[5], sprite.data[6])
		sprite.y2 += cosine(sprite.data[5], -6)
		if sprite.data[5] - 64 & 0xFFFF <= 0x7F:
			sprite.priority = get_battler_sprite_bg_priority(sprite.data[7])
		else:
			sprite.priority = get_battler_sprite_bg_priority(sprite.data[7]) + 1
		sprite.data[5] = sprite.data[5] + 3 & 0xFF
	else:
		destroy_anim_sprite(sprite)


func anim_task_haze_scrolling_fog(task_id: int) -> void: # `AnimTask_HazeScrollingFog`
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
	load_bg_tiles(anim_bg.x, vm.table("gWeatherFogHorizontalTiles"), 0x800, anim_bg.y)
	anim_load_compressed_bg_tilemap_handle_contest(anim_bg, vm.table("gBattleAnimFogTilemap"), 0)
	load_palette(vm.table("gFogPalette"), 0 + anim_bg.z * 16 & 0xFFFF, 32)
	tasks[task_id].run = anim_task_haze_scrolling_fog_step


func anim_task_haze_scrolling_fog_step(task_id: int) -> void: # `AnimTask_HazeScrollingFog_Step`
	var anim_bg: Vector3i = Vector3i.ZERO
	layers[1].x += -1
	layers[1].y += 0
	match tasks[task_id].data[12]:
		0:
			tasks[task_id].data[10] += 1
			if tasks[task_id].data[10] == 4:
				tasks[task_id].data[10] = 0
				tasks[task_id].data[9] += 1
				tasks[task_id].data[11] = vm.table("sHazeBlendAmounts")[tasks[task_id].data[9]]
				set_reg(BLDALPHA, (16 - tasks[task_id].data[11] << 8 | tasks[task_id].data[11]) & 0xFFFF)
				if tasks[task_id].data[11] == 9:
					tasks[task_id].data[12] += 1
					tasks[task_id].data[11] = 0
		1:
			tasks[task_id].data[11] += 1
			if tasks[task_id].data[11] == 0x51:
				tasks[task_id].data[11] = 9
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
			clear_battle_anim_bg(1)
			clear_battle_anim_bg(2)
			tasks[task_id].data[12] += 1
			set_anim_bg_attribute(1, BG_ANIM_CHAR_BASE_BLOCK, 0)
			layers[1].x = 0
			layers[1].y = 0
			set_reg(BLDCNT, 0)
			set_reg(BLDALPHA, 0)
			set_anim_bg_attribute(1, BG_ANIM_PRIORITY, 1)
			destroy_anim_visual_task(task_id)
		4:
			set_anim_bg_attribute(1, BG_ANIM_CHAR_BASE_BLOCK, 0)
			layers[1].x = 0
			layers[1].y = 0
			set_reg(BLDCNT, 0)
			set_reg(BLDALPHA, 0)
			set_anim_bg_attribute(1, BG_ANIM_PRIORITY, 1)
			destroy_anim_visual_task(task_id)


func anim_throw_mist_ball(sprite: Gen3BattleSprite) -> void: # `AnimThrowMistBall`
	sprite.x = get_battler_sprite_coord(vm.attacker, COORD_X_2)
	sprite.y = get_battler_sprite_coord(vm.attacker, COORD_Y_PIC_OFFSET)
	sprite.callback = translate_anim_sprite_to_target_mon_location


func anim_task_mist_ball_fog(task_id: int) -> void: # `AnimTask_MistBallFog`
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
	load_bg_tiles(anim_bg.x, vm.table("gWeatherFogHorizontalTiles"), 0x800, anim_bg.y)
	anim_load_compressed_bg_tilemap_handle_contest(anim_bg, vm.table("gBattleAnimFogTilemap"), 0)
	load_palette(vm.table("gFogPalette"), 0 + anim_bg.z * 16 & 0xFFFF, 32)
	tasks[task_id].data[15] = -1
	tasks[task_id].run = anim_task_mist_ball_fog_step


func anim_task_mist_ball_fog_step(task_id: int) -> void: # `AnimTask_MistBallFog_Step`
	var anim_bg: Vector3i = Vector3i.ZERO
	layers[1].x += tasks[task_id].data[15]
	layers[1].y += 0
	match tasks[task_id].data[12]:
		0:
			tasks[task_id].data[9] += 1
			tasks[task_id].data[11] = vm.table("sMistBlendAmounts")[tasks[task_id].data[9]]
			set_reg(BLDALPHA, (17 - tasks[task_id].data[11] << 8 | tasks[task_id].data[11]) & 0xFFFF)
			if tasks[task_id].data[11] == 5:
				tasks[task_id].data[12] += 1
				tasks[task_id].data[11] = 0
		1:
			tasks[task_id].data[11] += 1
			if tasks[task_id].data[11] == 0x51:
				tasks[task_id].data[11] = 5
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
			clear_battle_anim_bg(1)
			clear_battle_anim_bg(2)
			tasks[task_id].data[12] += 1
			set_anim_bg_attribute(1, BG_ANIM_CHAR_BASE_BLOCK, 0)
			layers[1].x = 0
			layers[1].y = 0
			set_reg(BLDCNT, 0)
			set_reg(BLDALPHA, 0)
			set_anim_bg_attribute(1, BG_ANIM_PRIORITY, 1)
			destroy_anim_visual_task(task_id)
		4:
			set_anim_bg_attribute(1, BG_ANIM_CHAR_BASE_BLOCK, 0)
			layers[1].x = 0
			layers[1].y = 0
			set_reg(BLDCNT, 0)
			set_reg(BLDALPHA, 0)
			set_anim_bg_attribute(1, BG_ANIM_PRIORITY, 1)
			destroy_anim_visual_task(task_id)


func init_poison_gas_cloud_anim(sprite: Gen3BattleSprite) -> void: # `InitPoisonGasCloudAnim`
	sprite.data[0] = vm.args[0]
	if get_battler_sprite_coord(vm.attacker, COORD_X_2) < get_battler_sprite_coord(vm.target, COORD_X_2):
		sprite.data[7] = -32768
	if vm.target & 1 == B_SIDE_PLAYER:
		vm.args[1] = -vm.args[1]
		vm.args[3] = -vm.args[3]
		if sprite.data[7] & 0x8000 != 0 and vm.attacker & 1 == B_SIDE_PLAYER:
			sprite.subpriority = sprites[get_anim_battler_sprite_id(ANIM_TARGET)].subpriority + 1
		sprite.data[6] = 1
	sprite.x = get_battler_sprite_coord(vm.attacker, COORD_X_2)
	sprite.y = get_battler_sprite_coord(vm.attacker, COORD_Y_PIC_OFFSET)
	if vm.args[7] != 0:
		sprite.data[1] = sprite.x + vm.args[1]
		sprite.data[2] = get_battler_sprite_coord(vm.target, COORD_X_2) + vm.args[3]
		sprite.data[3] = sprite.y + vm.args[2]
		sprite.data[4] = get_battler_sprite_coord(vm.target, COORD_Y_PIC_OFFSET) + vm.args[4]
		sprite.data[7] |= get_battler_sprite_bg_priority(vm.target) << 8
	else:
		sprite.data[1] = sprite.x + vm.args[1]
		sprite.data[2] = get_battler_sprite_coord(vm.target, COORD_X) + vm.args[3]
		sprite.data[3] = sprite.y + vm.args[2]
		sprite.data[4] = get_battler_sprite_coord(vm.target, COORD_Y) + vm.args[4]
		sprite.data[7] |= get_battler_sprite_bg_priority(vm.target) << 8
	if is_contest():
		sprite.data[6] = 1
		sprite.subpriority = 0x80
	init_anim_linear_translation(sprite)
	sprite.callback = move_poison_gas_cloud


func move_poison_gas_cloud(sprite: Gen3BattleSprite) -> void: # `MovePoisonGasCloud`
	var value: int = 0
	match sprite.data[7] & 0xFF:
		0:
			anim_translate_linear(sprite)
			value = SINE[sprite.data[5]]
			sprite.x2 += value >> 4
			if sprite.data[6] != 0:
				sprite.data[5] = sprite.data[5] - 8 & 0xFF
			else:
				sprite.data[5] = sprite.data[5] + 8 & 0xFF
			if sprite.data[0] <= 0:
				sprite.data[0] = 80
				sprite.x = get_battler_sprite_coord(vm.target, COORD_X)
				sprite.data[1] = sprite.x
				sprite.data[2] = sprite.x
				sprite.y += sprite.y2
				sprite.data[3] = sprite.y
				sprite.data[4] = sprite.y + 29
				sprite.data[7] += 1
				if vm.target & 1 != B_SIDE_PLAYER and not is_contest():
					sprite.data[5] = 204
				else:
					sprite.data[5] = 80
				sprite.y2 = 0
				value = SINE[sprite.data[5]]
				sprite.x2 = value >> 3
				sprite.data[5] = sprite.data[5] + 2 & 0xFF
				init_anim_linear_translation(sprite)
		1:
			anim_translate_linear(sprite)
			value = SINE[sprite.data[5]]
			sprite.x2 += value >> 3
			sprite.y2 += SINE[sprite.data[5] + 0x40] * -3 >> 8
			var behind: bool = sprite.data[5] - 0x40 & 0xFFFF > 0x7F
			if is_contest():
				sprite.subpriority = 140 if behind else 128
			else:
				sprite.priority = (sprite.data[7] >> 8) + int(behind)
			sprite.data[5] = sprite.data[5] + (-4 if is_contest() else 4) & 0xFF
			if sprite.data[0] <= 0:
				sprite.data[0] = 0x300
				sprite.x += sprite.x2
				sprite.data[1] = sprite.x
				sprite.y += sprite.y2
				sprite.data[3] = sprite.y
				sprite.data[4] = sprite.y + 4
				if vm.target & 1 != B_SIDE_PLAYER and not is_contest():
					sprite.data[2] = 0x100
				else:
					sprite.data[2] = -16
				sprite.data[7] += 1
				sprite.y2 = 0
				sprite.x2 = sprite.y2
				init_anim_linear_translation_with_speed(sprite)
		2:
			if anim_translate_linear(sprite):
				if sprite.affine_mode & 1 != 0:
					sprite.affine_mode = ST_OAM_AFFINE_OFF
				stage.destroy_sprite(sprite)
				vm.visual_tasks -= 1


func anim_task_hail(task_id: int) -> void: # `AnimTask_Hail`
	var task: Gen3BattleTask = tasks[task_id]
	task.run = anim_task_hail2


func anim_task_hail2(task_id: int) -> void: # `AnimTask_Hail2`
	var task: Gen3BattleTask = tasks[task_id]
	match task.data[0]:
		0:
			task.data[4] += 1
			if task.data[4] > 2:
				task.data[4] = 0
				task.data[5] = 0
				task.data[2] = 0
				task.data[0] += 1
		1:
			if task.data[5] == 0:
				if generate_hail_particle(task.data[3], task.data[2], task_id, 1):
					task.data[1] += 1
				task.data[2] += 1
				if task.data[2] == 3:
					task.data[3] += 1
					if task.data[3] == 10:
						task.data[0] += 1
					else:
						task.data[0] -= 1
				else:
					task.data[5] = 1
			else:
				task.data[5] -= 1
		2:
			if task.data[1] == 0:
				destroy_anim_visual_task(task_id)


func generate_hail_particle(hail_struct_id: int, affine_anim_num: int, task_id: int, c: int) -> bool: # `GenerateHailParticle`
	var id: int = 0
	var battler_x: int = 0
	var battler_y: int = 0
	var should_spawn_impact_effect: bool = false
	var type: int = vm.table("sHailCoordData")[hail_struct_id].type
	if type != 2:
		id = get_battler_at_position(vm.table("sHailCoordData")[hail_struct_id].b_position)
		if is_battler_sprite_visible(id):
			should_spawn_impact_effect = true
			battler_x = get_battler_sprite_coord(id, COORD_X_2)
			battler_y = get_battler_sprite_coord(id, COORD_Y_PIC_OFFSET)
			match type:
				0:
					battler_x -= get_battler_sprite_coord_attr(id, COORD_ATTR_WIDTH) / 6
					battler_y -= get_battler_sprite_coord_attr(id, COORD_ATTR_HEIGHT) / 6
				1:
					battler_x += get_battler_sprite_coord_attr(id, COORD_ATTR_WIDTH) / 6
					battler_y += get_battler_sprite_coord_attr(id, COORD_ATTR_HEIGHT) / 6
		else:
			battler_x = vm.table("sHailCoordData")[hail_struct_id].x
			battler_y = vm.table("sHailCoordData")[hail_struct_id].y
	else:
		battler_x = vm.table("sHailCoordData")[hail_struct_id].x
		battler_y = vm.table("sHailCoordData")[hail_struct_id].y
	var sprite_x: int = battler_x - (battler_y + 8) / 2
	id = create_sprite(vm.template("gHailParticleSpriteTemplate"), sprite_x, -8, 18)
	if id == 64:
		return false
	else:
		sprites[id].start_affine(affine_anim_num)
		sprites[id].data[0] = int(should_spawn_impact_effect)
		sprites[id].data[3] = battler_x
		sprites[id].data[4] = battler_y
		sprites[id].data[5] = affine_anim_num
		sprites[id].data[6] = task_id
		sprites[id].data[7] = c
		return true


func anim_hail_begin(sprite: Gen3BattleSprite) -> void: # `AnimHailBegin`
	var sprite_id: int = 0
	sprite.x += 4
	sprite.y += 8
	if sprite.x < sprite.data[3] and sprite.y < sprite.data[4]:
		return
	if sprite.data[0] == 1 and sprite.data[5] == 0:
		sprite_id = create_sprite(vm.template("gIceCrystalHitLargeSpriteTemplate"), sprite.data[3], sprite.data[4], sprite.subpriority)
		sprite.data[0] = sprite_id
		if sprite_id != 64:
			sprites[sprite.data[0]].callback = anim_hail_continue
			sprites[sprite.data[0]].data[6] = sprite.data[6]
			sprites[sprite.data[0]].data[7] = sprite.data[7]
		stage.destroy_sprite(sprite)
	else:
		tasks[sprite.data[6]].data[sprite.data[7]] -= 1
		stage.destroy_sprite(sprite)


func anim_hail_continue(sprite: Gen3BattleSprite) -> void: # `AnimHailContinue`
	sprite.data[0] += 1
	if sprite.data[0] == 20:
		tasks[sprite.data[6]].data[sprite.data[7]] -= 1
		stage.destroy_sprite(sprite)


func init_ice_ball_anim(sprite: Gen3BattleSprite) -> void: # `InitIceBallAnim`
	var anim_num: int = vm.rollout - 1 & 0xFF
	if anim_num > 4:
		anim_num = 4
	sprite.start_affine(anim_num)
	init_sprite_pos_to_anim_attacker(sprite, true)
	sprite.data[0] = vm.args[4]
	if get_battler_side(vm.attacker) != B_SIDE_PLAYER:
		vm.args[2] = -vm.args[2]
	sprite.data[2] = get_battler_sprite_coord(vm.target, COORD_X_2) + vm.args[2]
	sprite.data[4] = get_battler_sprite_coord(vm.target, COORD_Y_PIC_OFFSET) + vm.args[3]
	sprite.data[5] = vm.args[5]
	init_anim_arc_translation(sprite)
	sprite.callback = anim_throw_ice_ball


func anim_throw_ice_ball(sprite: Gen3BattleSprite) -> void: # `AnimThrowIceBall`
	if not translate_anim_horizontal_arc(sprite):
		return
	sprite.start_anim(1)
	sprite.callback = run_stored_callback_when_anim_ends
	store_sprite_callback_in_data6(sprite, destroy_anim_sprite)


func init_ice_ball_particle(sprite: Gen3BattleSprite) -> void: # `InitIceBallParticle`
	sprite.tile = (sprite.tile + 8) & 0xFFFF
	init_sprite_pos_to_anim_target(sprite, true)
	var rand_a: int = (random() & 0xFF) + 256
	var rand_b: int = random() & 0x1FF
	if rand_b > 0xFF:
		rand_b = 256 - rand_b
	sprite.data[1] = rand_a
	sprite.data[2] = rand_b
	sprite.callback = anim_ice_ball_particle


func anim_ice_ball_particle(sprite: Gen3BattleSprite) -> void: # `AnimIceBallParticle`
	sprite.data[3] += sprite.data[1]
	sprite.data[4] += sprite.data[2]
	if sprite.data[1] & 1 != 0:
		sprite.x2 = -(sprite.data[3] >> 8)
	else:
		sprite.x2 = sprite.data[3] >> 8
	sprite.y2 = sprite.data[4] >> 8
	sprite.data[0] += 1
	if sprite.data[0] == 21:
		destroy_anim_sprite(sprite)


func anim_task_get_ice_ball_counter(task_id: int) -> void: # `AnimTask_GetIceBallCounter`
	var arg: int = vm.args[0] & 0xFF
	vm.args[arg] = vm.rollout - 1
	destroy_anim_visual_task(task_id)
