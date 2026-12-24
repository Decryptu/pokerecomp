class_name Gen3AnimWater
extends Gen3AnimMotion # Water moves, as `battle_anim_*.c` writes them.


func anim_task_create_raindrops(task_id: int) -> void: # `AnimTask_CreateRaindrops`
	var x: int = 0
	var y: int = 0
	if tasks[task_id].data[0] == 0:
		tasks[task_id].data[1] = vm.args[0]
		tasks[task_id].data[2] = vm.args[1]
		tasks[task_id].data[3] = vm.args[2]
	tasks[task_id].data[0] += 1
	if tasks[task_id].data[0] % tasks[task_id].data[2] == 1:
		x = random() % 240
		y = random() % 80
		create_sprite(vm.template("gRainDropSpriteTemplate"), x, y, 4)
	if tasks[task_id].data[0] == tasks[task_id].data[3]:
		destroy_anim_visual_task(task_id)


func anim_rain_drop(sprite: Gen3BattleSprite) -> void: # `AnimRainDrop`
	sprite.callback = anim_rain_drop_step


func anim_rain_drop_step(sprite: Gen3BattleSprite) -> void: # `AnimRainDrop_Step`
	sprite.data[0] += 1
	if sprite.data[0] <= 13:
		sprite.x2 += 1
		sprite.y2 += 4
	if sprite.anim.ended:
		stage.destroy_sprite(sprite)


func anim_water_bubble_projectile(sprite: Gen3BattleSprite) -> void: # `AnimWaterBubbleProjectile`
	if get_battler_side(vm.attacker) != B_SIDE_PLAYER:
		sprite.x = get_battler_sprite_coord(vm.attacker, COORD_X_2) - vm.args[0]
		sprite.y = get_battler_sprite_coord(vm.attacker, COORD_Y_PIC_OFFSET) + vm.args[1]
		sprite.anim.paused = true
	else:
		sprite.x = get_battler_sprite_coord(vm.attacker, COORD_X_2) + vm.args[0]
		sprite.y = get_battler_sprite_coord(vm.attacker, COORD_Y_PIC_OFFSET) + vm.args[1]
		sprite.anim.paused = true
	if get_battler_side(vm.attacker) != B_SIDE_PLAYER:
		vm.args[2] = -vm.args[2]
	sprite.data[0] = vm.args[6]
	sprite.data[1] = sprite.x
	sprite.data[2] = get_battler_sprite_coord(vm.target, COORD_X_2)
	sprite.data[3] = sprite.y
	sprite.data[4] = get_battler_sprite_coord(vm.target, COORD_Y_PIC_OFFSET)
	init_anim_linear_translation(sprite)
	var sprite_id: int = create_invisible_sprite(Callable())
	sprite.data[5] = sprite_id
	sprite.x -= sine(vm.args[4] & 0xFF, vm.args[2])
	sprite.y -= cosine(vm.args[4] & 0xFF, vm.args[3])
	sprites[sprite_id].data[0] = vm.args[2]
	sprites[sprite_id].data[1] = vm.args[3]
	sprites[sprite_id].data[2] = vm.args[5]
	sprites[sprite_id].data[3] = (vm.args[4] & 0xFF) * 256
	sprites[sprite_id].data[4] = vm.args[6]
	sprite.callback = anim_water_bubble_projectile_step1
	sprite.callback.call(sprite)


func anim_water_bubble_projectile_step1(sprite: Gen3BattleSprite) -> void: # `AnimWaterBubbleProjectile_Step1`
	var other_sprite_id: int = sprite.data[5] & 0xFF
	var timer: int = sprites[other_sprite_id].data[4] & 0xFF
	var trig_index: int = sprites[other_sprite_id].data[3] & 0xFFFF
	sprite.data[0] = 1
	anim_translate_linear(sprite)
	sprite.x2 += sine(trig_index >> 8, sprites[other_sprite_id].data[0])
	sprite.y2 += cosine(trig_index >> 8, sprites[other_sprite_id].data[1])
	sprites[other_sprite_id].data[3] = s16(trig_index + sprites[other_sprite_id].data[2])
	timer -= 1
	if timer != 0:
		sprites[other_sprite_id].data[4] = timer
	else:
		sprite.callback = anim_water_bubble_projectile_step2
		stage.destroy_sprite(sprites[other_sprite_id])


func anim_water_bubble_projectile_step2(sprite: Gen3BattleSprite) -> void: # `AnimWaterBubbleProjectile_Step2`
	sprite.anim.paused = false
	sprite.callback = run_stored_callback_when_anim_ends
	store_sprite_callback_in_data6(sprite, anim_water_bubble_projectile_step3)


func anim_water_bubble_projectile_step3(sprite: Gen3BattleSprite) -> void: # `AnimWaterBubbleProjectile_Step3`
	sprite.data[0] = 10
	sprite.callback = wait_anim_for_duration
	store_sprite_callback_in_data6(sprite, destroy_sprite_and_matrix)


func anim_aurora_beam_rings(sprite: Gen3BattleSprite) -> void: # `AnimAuroraBeamRings`
	var unk_arg: int = 0
	init_sprite_pos_to_anim_attacker(sprite, true)
	if get_battler_side(vm.attacker) != B_SIDE_PLAYER:
		unk_arg = -vm.args[2]
	else:
		unk_arg = vm.args[2]
	sprite.data[0] = vm.args[4]
	sprite.data[1] = sprite.x
	sprite.data[2] = get_battler_sprite_coord(vm.target, COORD_X_2) + unk_arg
	sprite.data[3] = sprite.y
	sprite.data[4] = get_battler_sprite_coord(vm.target, COORD_Y_PIC_OFFSET) + vm.args[3]
	init_anim_linear_translation(sprite)
	sprite.callback = anim_aurora_beam_rings_step
	sprite.affine.paused = true
	sprite.callback.call(sprite)


func anim_aurora_beam_rings_step(sprite: Gen3BattleSprite) -> void: # `AnimAuroraBeamRings_Step`
	if vm.args[7] & 0xFFFF == 0xFFFF:
		sprite.start_anim(1)
		sprite.affine.paused = false
	if anim_translate_linear(sprite):
		destroy_anim_sprite(sprite)


func anim_task_rotate_aurora_ring_colors(task_id: int) -> void: # `AnimTask_RotateAuroraRingColors`
	tasks[task_id].data[0] = vm.args[0]
	tasks[task_id].data[2] = 0x100 + palette_of_tag(0x279C) * 16
	tasks[task_id].run = anim_task_rotate_aurora_ring_colors_step


func anim_task_rotate_aurora_ring_colors_step(task_id: int) -> void: # `AnimTask_RotateAuroraRingColors_Step`
	var pal_index: int = 0
	tasks[task_id].data[10] += 1
	if tasks[task_id].data[10] == 3:
		tasks[task_id].data[10] = 0
		pal_index = tasks[task_id].data[2] + 1 & 0xFFFF
		var rgb_buffer: int = palette.faded_color(pal_index)
		for i: int in range(1, 8):
			palette.set_faded(pal_index + i - 1, palette.faded_color(pal_index + i))
		palette.set_faded(pal_index + 7, rgb_buffer)
	tasks[task_id].data[11] += 1
	if tasks[task_id].data[11] == tasks[task_id].data[0]:
		destroy_anim_visual_task(task_id)


func anim_to_target_in_sin_wave(sprite: Gen3BattleSprite) -> void: # `AnimToTargetInSinWave`
	init_sprite_pos_to_anim_attacker(sprite, true)
	sprite.data[0] = 30
	sprite.data[1] = sprite.x
	sprite.data[2] = get_battler_sprite_coord(vm.target, COORD_X_2)
	sprite.data[3] = sprite.y
	sprite.data[4] = get_battler_sprite_coord(vm.target, COORD_Y_PIC_OFFSET)
	init_anim_linear_translation(sprite)
	sprite.data[5] = 0xD200 / sprite.data[0]
	sprite.data[7] = vm.args[3]
	var ret_arg: int = vm.args[7] & 0xFFFF
	if vm.args[7] > 127:
		sprite.data[6] = s16((ret_arg - 127) * 256)
		sprite.data[7] = -sprite.data[7]
	else:
		sprite.data[6] = s16(ret_arg * 256)
	sprite.callback = anim_to_target_in_sin_wave_step
	sprite.callback.call(sprite)


func anim_to_target_in_sin_wave_step(sprite: Gen3BattleSprite) -> void: # `AnimToTargetInSinWave_Step`
	if anim_translate_linear(sprite):
		destroy_anim_sprite(sprite)
	sprite.y2 += sine(sprite.data[6] >> 8, sprite.data[7])
	if sprite.data[6] + sprite.data[5] >> 8 > 127:
		sprite.data[6] = 0
		sprite.data[7] = -sprite.data[7]
	else:
		sprite.data[6] += sprite.data[5]


func anim_task_start_sin_anim_timer(task_id: int) -> void: # `AnimTask_StartSinAnimTimer`
	tasks[task_id].data[0] = vm.args[0]
	vm.args[7] = 0
	tasks[task_id].run = anim_task_run_sin_anim_timer


func anim_task_run_sin_anim_timer(task_id: int) -> void: # `AnimTask_RunSinAnimTimer`
	vm.args[7] = vm.args[7] + 3 & 0xFF
	tasks[task_id].data[0] -= 1
	if tasks[task_id].data[0] == 0:
		destroy_anim_visual_task(task_id)


func anim_hydro_cannon_charge(sprite: Gen3BattleSprite) -> void: # `AnimHydroCannonCharge`
	sprite.x = get_battler_sprite_coord(vm.attacker, COORD_X)
	sprite.y = get_battler_sprite_coord(vm.attacker, COORD_Y)
	sprite.y2 = -10
	var priority: int = get_battler_sprite_subpriority(vm.attacker)
	if get_battler_side(vm.attacker) == B_SIDE_PLAYER and not is_contest():
		sprite.x2 = 10
		sprite.subpriority = priority + 2
	else:
		sprite.x2 = -10
		sprite.subpriority = priority - 2
	sprite.callback = anim_hydro_cannon_charge_step


func anim_hydro_cannon_charge_step(sprite: Gen3BattleSprite) -> void: # `AnimHydroCannonCharge_Step`
	if sprite.affine.ended:
		destroy_anim_sprite(sprite)


func anim_hydro_cannon_beam(sprite: Gen3BattleSprite) -> void: # `AnimHydroCannonBeam`
	var respect_mon_pic_offsets: bool = false
	var coord_type: int = 0
	if get_battler_side(vm.attacker) == get_battler_side(vm.target):
		vm.args[0] *= -1
		if get_battler_position(vm.attacker) == B_POSITION_PLAYER_LEFT or get_battler_position(vm.attacker) == B_POSITION_OPPONENT_LEFT:
			vm.args[0] *= -1
	if vm.args[5] & 0xFF00 == 0:
		respect_mon_pic_offsets = true
	else:
		respect_mon_pic_offsets = false
	if vm.args[5] & 0xFF == 0:
		coord_type = COORD_Y_PIC_OFFSET
	else:
		coord_type = COORD_Y
	init_sprite_pos_to_anim_attacker(sprite, respect_mon_pic_offsets)
	if get_battler_side(vm.attacker) != B_SIDE_PLAYER:
		vm.args[2] = -vm.args[2]
	sprite.data[0] = vm.args[4]
	sprite.data[2] = get_battler_sprite_coord(vm.target, COORD_X_2) + vm.args[2]
	sprite.data[4] = get_battler_sprite_coord(vm.target, coord_type) + vm.args[3]
	sprite.callback = start_anim_linear_translation
	store_sprite_callback_in_data6(sprite, destroy_anim_sprite)


func anim_water_gun_droplet(sprite: Gen3BattleSprite) -> void: # `AnimWaterGunDroplet`
	init_sprite_pos_to_anim_target(sprite, true)
	sprite.data[0] = vm.args[4]
	sprite.data[2] = sprite.x + vm.args[2]
	sprite.data[4] = sprite.y + vm.args[4]
	sprite.callback = start_anim_linear_translation
	store_sprite_callback_in_data6(sprite, destroy_anim_sprite)


func anim_small_bubble_pair(sprite: Gen3BattleSprite) -> void: # `AnimSmallBubblePair`
	if vm.args[3] != ANIM_ATTACKER:
		init_sprite_pos_to_anim_target(sprite, true)
	else:
		init_sprite_pos_to_anim_attacker(sprite, true)
	sprite.data[7] = vm.args[2]
	sprite.callback = anim_small_bubble_pair_step


func anim_small_bubble_pair_step(sprite: Gen3BattleSprite) -> void: # `AnimSmallBubblePair_Step`
	sprite.data[0] = sprite.data[0] + 11 & 0xFF
	sprite.x2 = sine(sprite.data[0], 4)
	sprite.data[1] += 48
	sprite.y2 = -(sprite.data[1] >> 8)
	sprite.data[7] -= 1
	if sprite.data[7] == -1:
		destroy_anim_sprite(sprite)


func anim_task_create_surf_wave(task_id: int) -> void: # `AnimTask_CreateSurfWave`
	var task: Gen3BattleTask = tasks[task_id]
	var foe: bool = get_battler_side(vm.attacker) == 1 and not is_contest()
	set_reg(BLDCNT, 0x3F42)
	stage.set_alpha(0, 16)
	set_anim_bg_attribute(1, BG_ANIM_PRIORITY, 1)
	set_anim_bg_attribute(1, BG_ANIM_SCREEN_SIZE, 1)
	var anim_bg: Vector3i = get_battle_anim_bg1_data()
	anim_load_compressed_bg_tilemap_handle_contest(anim_bg, vm.table("gBattleAnimBgTilemap_SurfContest" if is_contest() else ("gBattleAnimBgTilemap_SurfOpponent" if foe else "gBattleAnimBgTilemap_SurfPlayer")))
	anim_load_compressed_bg_gfx(anim_bg.x, vm.table("gBattleAnimBgImage_Surf"))
	load_palette(vm.table("gBattleAnimBgPalette_Surf" if vm.args[0] == 0 else "gBattleAnimBackgroundImageMuddyWater_Pal"), anim_bg.z * 16, 32)
	var lines: int = stage.create_task(anim_task_surf_wave_scanline_effect, task.priority + 1)
	task.data[15] = lines
	tasks[lines].data[1] = 0x1000
	tasks[lines].data[2] = 0x1000
	tasks[lines].data[3] = int(foe)
	tasks[lines].data[4] = 0 if foe else 48
	tasks[lines].data[5] = 0 if foe else 112
	layers[1].x = -80 if is_contest() else (-224 if foe else 0)
	layers[1].y = 256 if foe else -48
	task.data[0] = 2 if foe or is_contest() else -2
	task.data[1] = -1 if foe else 1
	task.data[6] = 1
	task.run = anim_task_create_surf_wave_step1


func anim_task_create_surf_wave_step1(task_id: int) -> void: # `AnimTask_CreateSurfWave_Step1`
	var task: Gen3BattleTask = tasks[task_id]
	var lines: Gen3BattleTask = tasks[task.data[15]]
	layers[1].x += task.data[0]
	layers[1].y += task.data[1]
	task.data[2] += task.data[1]
	task.data[5] += 1
	if task.data[5] == 4:
		_turn_wave_colors(get_battle_anim_bg1_data().z * 16)
		task.data[5] = 0
	task.data[6] += 1
	if task.data[6] > 1:
		task.data[6] = 0
		task.data[3] += 1
		if task.data[3] <= 13:
			lines.data[1] = task.data[3] | (16 - task.data[3]) << 8
			task.data[4] += 1
		if task.data[3] > 54:
			task.data[4] -= 1
			lines.data[1] = task.data[4] | (16 - task.data[4]) << 8
	if lines.data[1] & 0x1F == 0:
		task.data[0] = 0
		task.run = anim_task_create_surf_wave_step2


func _turn_wave_colors(first: int) -> void:
	var last: int = palette.faded_color(first + 7)
	for index: int in range(7, 1, -1):
		palette.set_faded(first + index, palette.faded_color(first + index - 1))
	palette.set_faded(first + 1, last)


func anim_task_create_surf_wave_step2(task_id: int) -> void: # `AnimTask_CreateSurfWave_Step2`
	var task: Gen3BattleTask = tasks[task_id]
	if task.data[0] == 0:
		clear_battle_anim_bg(1)
		clear_battle_anim_bg(2)
		task.data[0] += 1
		return
	layers[1].x = 0
	layers[1].y = 0
	set_reg(BLDCNT, 0)
	set_reg(BLDALPHA, 0)
	tasks[task.data[15]].data[15] = -1
	destroy_anim_visual_task(task_id)


func anim_task_surf_wave_scanline_effect(task_id: int) -> void: # `AnimTask_SurfWaveScanlineEffect`
	var task: Gen3BattleTask = tasks[task_id]
	if task.data[0] == 0:
		set_scanline(BLDALPHA)
		task.data[0] += 1
	elif task.data[0] == 1:
		if task.data[3] == 0:
			task.data[4] = maxi(task.data[4] - 1, 0)
			task.data[0] += int(task.data[4] == 0)
		else:
			task.data[5] += 1
			task.data[0] += int(task.data[5] > 111)
	elif task.data[15] == -1:
		vm.scanlines.stop()
		stage.destroy_task(task_id)
		return
	for line: int in 160:
		vm.scanlines.lines[vm.scanlines.source][line] = task.data[1] if line >= task.data[4] and line < task.data[5] else task.data[2]


func anim_small_drifting_bubbles(sprite: Gen3BattleSprite) -> void: # `AnimSmallDriftingBubbles`
	sprite.tile = (sprite.tile + 8) & 0xFFFF
	init_sprite_pos_to_anim_target(sprite, true)
	var rand_data: int = random() & 0xFF | 256
	var rand_data2: int = random() & 0x1FF
	if rand_data2 > 255:
		rand_data2 = 256 - rand_data2
	sprite.data[1] = rand_data
	sprite.data[2] = rand_data2
	sprite.callback = anim_small_drifting_bubbles_step


func anim_small_drifting_bubbles_step(sprite: Gen3BattleSprite) -> void: # `AnimSmallDriftingBubbles_Step`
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


func anim_task_water_spout_launch(task_id: int) -> void: # `AnimTask_WaterSpoutLaunch`
	var task: Gen3BattleTask = tasks[task_id]
	task.data[15] = get_anim_battler_sprite_id(ANIM_ATTACKER)
	task.data[5] = sprites[task.data[15]].y
	task.data[1] = get_water_spout_power_for_anim()
	prepare_battler_sprite_for_rot_scale(task.data[15], ST_OAM_OBJ_NORMAL)
	task.run = anim_task_water_spout_launch_step


func anim_task_water_spout_launch_step(task_id: int) -> void: # `AnimTask_WaterSpoutLaunch_Step`
	var task: Gen3BattleTask = tasks[task_id]
	match task.data[0]:
		0:
			prepare_erupt_anim_task_data(task, task.data[15], 0x100, 0x100, 0xE0, 0x200, 32)
			task.data[0] += 1
			task.data[3] += 1
			if task.data[3] > 1:
				task.data[3] = 0
				task.data[4] += 1
				if task.data[4] & 1 != 0:
					sprites[task.data[15]].x2 = 3
					sprites[task.data[15]].y += 1
				else:
					sprites[task.data[15]].x2 = -3
			if update_erupt_anim_task(task) == 0:
				set_battler_sprite_y_offset_from_y_scale(task.data[15])
				sprites[task.data[15]].x2 = 0
				task.data[3] = 0
				task.data[4] = 0
				task.data[0] += 1
		1:
			task.data[3] += 1
			if task.data[3] > 1:
				task.data[3] = 0
				task.data[4] += 1
				if task.data[4] & 1 != 0:
					sprites[task.data[15]].x2 = 3
					sprites[task.data[15]].y += 1
				else:
					sprites[task.data[15]].x2 = -3
			if update_erupt_anim_task(task) == 0:
				set_battler_sprite_y_offset_from_y_scale(task.data[15])
				sprites[task.data[15]].x2 = 0
				task.data[3] = 0
				task.data[4] = 0
				task.data[0] += 1
		2:
			task.data[3] += 1
			if task.data[3] > 4:
				prepare_erupt_anim_task_data(task, task.data[15], 0xE0, 0x200, 0x180, 0xE0, 8)
				task.data[3] = 0
				task.data[0] += 1
		3:
			if update_erupt_anim_task(task) == 0:
				task.data[3] = 0
				task.data[4] = 0
				task.data[0] += 1
		4:
			_anim_task_water_spout_launch_step_2(task_id, task)
		5:
			_anim_task_water_spout_launch_step_1(task)
		6:
			sprites[task.data[15]].y -= 1
			if update_erupt_anim_task(task) == 0:
				reset_sprite_rot_scale(task.data[15])
				sprites[task.data[15]].y = task.data[5]
				task.data[4] = 0
				task.data[0] += 1
		7:
			if task.data[2] == 0:
				destroy_anim_visual_task(task_id)


func _anim_task_water_spout_launch_step_1(task: Gen3BattleTask) -> void:
	task.data[3] += 1
	if task.data[3] > 1:
		task.data[3] = 0
		task.data[4] += 1
		if task.data[4] & 1 != 0:
			sprites[task.data[15]].y2 += 2
		else:
			sprites[task.data[15]].y2 -= 2
		if task.data[4] == 10:
			prepare_erupt_anim_task_data(task, task.data[15], 0x180, 0xE0, 0x100, 0x100, 8)
			task.data[3] = 0
			task.data[4] = 0
			task.data[0] += 1


func _anim_task_water_spout_launch_step_2(task_id: int, task: Gen3BattleTask) -> void:
	create_water_spout_launch_droplets(task, task_id)
	task.data[0] += 1
	task.data[3] += 1
	if task.data[3] > 1:
		task.data[3] = 0
		task.data[4] += 1
		if task.data[4] & 1 != 0:
			sprites[task.data[15]].y2 += 2
		else:
			sprites[task.data[15]].y2 -= 2
		if task.data[4] == 10:
			prepare_erupt_anim_task_data(task, task.data[15], 0x180, 0xE0, 0x100, 0x100, 8)
			task.data[3] = 0
			task.data[4] = 0
			task.data[0] += 1


func get_water_spout_power_for_anim() -> int: # `GetWaterSpoutPowerForAnim`
	var mon: Dictionary = mons.views[vm.attacker].mon
	var quarter: int = int(mon.get("max_hp", 4)) / 4
	for step: int in 3:
		if int(mon.get("hp", 0)) < quarter * (step + 1):
			return step
	return 3


func create_water_spout_launch_droplets(task: Gen3BattleTask, task_id: int) -> void: # `CreateWaterSpoutLaunchDroplets`
	var attacker_coord_x: int = get_battler_sprite_coord(vm.attacker, COORD_X_2)
	var attacker_coord_y: int = get_battler_sprite_coord(vm.attacker, COORD_Y_PIC_OFFSET)
	var trig_index: int = 172
	var subpriority: int = get_battler_sprite_subpriority(vm.attacker) - 1 & 0xFF
	var increment: int = 4 - task.data[1]
	var sprite_id: int = 0
	if increment <= 0:
		increment = 1
	var i: int = 0
	while i < 20:
		sprite_id = create_sprite(vm.template("gSmallWaterOrbSpriteTemplate"), attacker_coord_x, attacker_coord_y, subpriority)
		if sprite_id != 64:
			sprites[sprite_id].data[1] = i
			sprites[sprite_id].data[2] = attacker_coord_x * 16
			sprites[sprite_id].data[3] = attacker_coord_y * 16
			sprites[sprite_id].data[4] = cosine(trig_index, 64)
			sprites[sprite_id].data[5] = sine(trig_index, 64)
			sprites[sprite_id].data[6] = task_id
			sprites[sprite_id].data[7] = 2
			if task.data[2] & 1 != 0:
				anim_small_water_orb(sprites[sprite_id])
			task.data[2] += 1
		trig_index = trig_index + increment * 2
		trig_index &= 0xFF
		i += increment


func anim_small_water_orb(sprite: Gen3BattleSprite) -> void: # `AnimSmallWaterOrb`
	match sprite.data[0]:
		0:
			sprite.data[4] += sprite.data[1] % 6 * 3
			sprite.data[5] += sprite.data[1] % 3 * 3
			sprite.data[0] += 1
			sprite.data[2] += sprite.data[4]
			sprite.data[3] += sprite.data[5]
			sprite.x = sprite.data[2] >> 4
			sprite.y = sprite.data[3] >> 4
			if sprite.x < -8 or sprite.x > 248 or sprite.y < -8 or sprite.y > 120:
				tasks[sprite.data[6]].data[sprite.data[7]] -= 1
				stage.destroy_sprite(sprite)
		1:
			sprite.data[2] += sprite.data[4]
			sprite.data[3] += sprite.data[5]
			sprite.x = sprite.data[2] >> 4
			sprite.y = sprite.data[3] >> 4
			if sprite.x < -8 or sprite.x > 248 or sprite.y < -8 or sprite.y > 120:
				tasks[sprite.data[6]].data[sprite.data[7]] -= 1
				stage.destroy_sprite(sprite)


func anim_task_water_spout_rain(task_id: int) -> void: # `AnimTask_WaterSpoutRain`
	var task: Gen3BattleTask = tasks[task_id]
	task.data[1] = get_water_spout_power_for_anim()
	if get_battler_side(vm.attacker) == B_SIDE_PLAYER:
		task.data[4] = 136
		task.data[6] = 40
	else:
		task.data[4] = 16
		task.data[6] = 80
	task.data[5] = 98
	task.data[7] = task.data[4] + 49
	task.data[12] = task.data[1] * 5 + 5
	task.run = anim_task_water_spout_rain_step


func anim_task_water_spout_rain_step(task_id: int) -> void: # `AnimTask_WaterSpoutRain_Step`
	var task: Gen3BattleTask = tasks[task_id]
	var task_id2: int = 0
	match task.data[0]:
		0:
			task.data[2] += 1
			if task.data[2] > 2:
				task.data[2] = 0
				create_water_spout_rain_droplet(task, task_id)
			if task.data[10] != 0 and task.data[13] == 0:
				vm.args[0] = ANIM_TARGET
				vm.args[1] = 0
				vm.args[2] = 12
				task_id2 = stage.create_task(vm.of(&"earth").anim_task_horizontal_shake, 80)
				if task_id2 != 255:
					tasks[task_id2].run.call(task_id2)
					vm.visual_tasks += 1
				vm.args[0] = ANIM_DEF_PARTNER
				task_id2 = stage.create_task(vm.of(&"earth").anim_task_horizontal_shake, 80)
				if task_id2 != 255:
					tasks[task_id2].run.call(task_id2)
					vm.visual_tasks += 1
				task.data[13] = 1
			if task.data[11] >= task.data[12]:
				task.data[0] += 1
		1:
			if task.data[9] == 0:
				destroy_anim_visual_task(task_id)


func create_water_spout_rain_droplet(task: Gen3BattleTask, task_id: int) -> void: # `CreateWaterSpoutRainDroplet`
	var y_pos_arg: int = (SINE[task.data[8]] + 3 >> 4) + task.data[6] & 0xFFFF
	var sprite_id: int = create_sprite(vm.template("gSmallWaterOrbSpriteTemplate"), task.data[7], 0, 0)
	if sprite_id != 64:
		sprites[sprite_id].callback = anim_water_spout_rain
		sprites[sprite_id].data[5] = s16(y_pos_arg)
		sprites[sprite_id].data[6] = task_id
		sprites[sprite_id].data[7] = 9
		task.data[9] += 1
	task.data[11] += 1
	task.data[8] = task.data[8] + 39 & 0xFF
	task.data[7] = (0x41C64E6D * task.data[7] + 0x3039) % task.data[5] + task.data[4]


func anim_water_spout_rain(sprite: Gen3BattleSprite) -> void: # `AnimWaterSpoutRain`
	if sprite.data[0] == 0:
		sprite.y += 8
		if sprite.y >= sprite.data[5]:
			tasks[sprite.data[6]].data[10] = 1
			sprite.data[1] = create_sprite(vm.template("gWaterHitSplatSpriteTemplate"), sprite.x, sprite.y, 1)
			if sprite.data[1] != 64:
				sprites[sprite.data[1]].start_affine(3)
				sprites[sprite.data[1]].data[6] = sprite.data[6]
				sprites[sprite.data[1]].data[7] = sprite.data[7]
				sprites[sprite.data[1]].callback = anim_water_spout_rain_hit
			stage.destroy_sprite(sprite)


func anim_water_spout_rain_hit(sprite: Gen3BattleSprite) -> void: # `AnimWaterSpoutRainHit`
	sprite.data[1] += 1
	if sprite.data[1] > 1:
		sprite.data[1] = 0
		sprite.invisible = not sprite.invisible
		sprite.data[2] += 1
		if sprite.data[2] == 12:
			tasks[sprite.data[6]].data[sprite.data[7]] -= 1
			stage.destroy_sprite(sprite)


func anim_task_water_sport(task_id: int) -> void: # `AnimTask_WaterSport`
	var task: Gen3BattleTask = tasks[task_id]
	task.data[3] = get_battler_sprite_coord(vm.attacker, COORD_X_2)
	task.data[4] = get_battler_sprite_coord(vm.attacker, COORD_Y_PIC_OFFSET)
	task.data[7] = 1 if get_battler_side(vm.attacker) == B_SIDE_PLAYER or is_contest() else -1
	task.data[5] = task.data[3] + task.data[7] * 8
	task.data[6] = task.data[4] - task.data[7] * 8
	task.data[9] = -32
	task.data[1] = 0
	task.data[0] = 0
	task.run = anim_task_water_sport_step


func anim_task_water_sport_step(task_id: int) -> void: # `AnimTask_WaterSport_Step`
	var task: Gen3BattleTask = tasks[task_id]
	match task.data[0]:
		0:
			create_water_sport_droplet(task)
			if task.data[10] != 0:
				task.data[0] += 1
		1:
			create_water_sport_droplet(task)
			task.data[1] += 1
			if task.data[1] > 16:
				task.data[1] = 0
				task.data[0] += 1
		2:
			create_water_sport_droplet(task)
			task.data[5] += task.data[7] * 6
			if not (task.data[5] >= -16 and task.data[5] <= 256):
				task.data[12] += 1
				if task.data[12] > 2:
					task.data[13] = 1
					task.data[0] = 6
					task.data[1] = 0
				else:
					task.data[1] = 0
					task.data[0] += 1
		3:
			create_water_sport_droplet(task)
			task.data[6] -= task.data[7] * 2
			task.data[1] += 1
			if task.data[1] > 7:
				task.data[0] += 1
		4:
			create_water_sport_droplet(task)
			task.data[5] -= task.data[7] * 6
			if not (task.data[5] >= -16 and task.data[5] <= 256):
				task.data[12] += 1
				task.data[1] = 0
				task.data[0] += 1
		5:
			create_water_sport_droplet(task)
			task.data[6] -= task.data[7] * 2
			task.data[1] += 1
			if task.data[1] > 7:
				task.data[0] = 2
		6:
			if task.data[8] == 0:
				task.data[0] += 1
		_:
			destroy_anim_visual_task(task_id)


func create_water_sport_droplet(task: Gen3BattleTask) -> void: # `CreateWaterSportDroplet`
	var sprite_id: int = 0
	task.data[2] += 1
	if task.data[2] > 1:
		task.data[2] = 0
		sprite_id = create_sprite(vm.template("gSmallWaterOrbSpriteTemplate"), task.data[3], task.data[4], 10)
		if sprite_id != 64:
			sprites[sprite_id].data[0] = 16
			sprites[sprite_id].data[2] = task.data[5]
			sprites[sprite_id].data[4] = task.data[6]
			sprites[sprite_id].data[5] = task.data[9]
			init_anim_arc_translation(sprites[sprite_id])
			sprites[sprite_id].callback = anim_water_sport_droplet
			task.data[8] += 1


func anim_water_sport_droplet(sprite: Gen3BattleSprite) -> void: # `AnimWaterSportDroplet`
	if translate_anim_horizontal_arc(sprite):
		sprite.x += sprite.x2
		sprite.y += sprite.y2
		sprite.data[0] = 6
		sprite.data[2] = (random() & 0x1F) - 16 + sprite.x
		sprite.data[4] = (random() & 0x1F) - 16 + sprite.y
		sprite.data[5] = ~(random() & 7)
		init_anim_arc_translation(sprite)
		sprite.callback = anim_water_sport_droplet_step


func anim_water_sport_droplet_step(sprite: Gen3BattleSprite) -> void: # `AnimWaterSportDroplet_Step`
	if translate_anim_horizontal_arc(sprite):
		for i: int in 16:
			if tasks[i].run == anim_task_water_sport_step:
				tasks[i].data[10] = 1
				tasks[i].data[8] -= 1
				stage.destroy_sprite(sprite)


func anim_water_pulse_bubble(sprite: Gen3BattleSprite) -> void: # `AnimWaterPulseBubble`
	sprite.x = vm.args[0]
	sprite.y = vm.args[1]
	sprite.data[0] = vm.args[2]
	sprite.data[1] = vm.args[3]
	sprite.data[2] = vm.args[4]
	sprite.data[3] = vm.args[5]
	sprite.callback = anim_water_pulse_bubble_step


func anim_water_pulse_bubble_step(sprite: Gen3BattleSprite) -> void: # `AnimWaterPulseBubble_Step`
	sprite.data[4] -= sprite.data[0]
	sprite.y2 = sprite.data[4] / 10
	sprite.data[5] = sprite.data[5] + sprite.data[1] & 0xFF
	sprite.x2 = sine(sprite.data[5], sprite.data[2])
	sprite.data[3] -= 1
	if sprite.data[3] == 0:
		destroy_anim_sprite(sprite)


func anim_water_pulse_ring_bubble(sprite: Gen3BattleSprite) -> void: # `AnimWaterPulseRingBubble`
	sprite.data[3] += sprite.data[1]
	sprite.data[4] += sprite.data[2]
	sprite.x2 = sprite.data[3] >> 7
	sprite.y2 = sprite.data[4] >> 7
	sprite.data[0] -= 1
	if sprite.data[0] == 0:
		stage.destroy_sprite(sprite)


func anim_water_pulse_ring(sprite: Gen3BattleSprite) -> void: # `AnimWaterPulseRing`
	init_sprite_pos_to_anim_attacker(sprite, true)
	sprite.data[1] = get_battler_sprite_coord(vm.target, COORD_X_2)
	sprite.data[2] = get_battler_sprite_coord(vm.target, COORD_Y_PIC_OFFSET)
	sprite.data[3] = vm.args[2]
	sprite.data[4] = vm.args[3]
	sprite.callback = anim_water_pulse_ring_step


func anim_water_pulse_ring_step(sprite: Gen3BattleSprite) -> void: # `AnimWaterPulseRing_Step`
	var x_diff: int = sprite.data[1] - sprite.x
	var y_diff: int = sprite.data[2] - sprite.y
	sprite.x2 = sprite.data[0] * x_diff / sprite.data[3]
	sprite.y2 = sprite.data[0] * y_diff / sprite.data[3]
	sprite.data[5] += 1
	if sprite.data[5] == sprite.data[4]:
		sprite.data[5] = 0
		create_water_pulse_ring_bubbles(sprite, x_diff, y_diff)
	if sprite.data[3] == sprite.data[0]:
		destroy_anim_sprite(sprite)
	sprite.data[0] += 1


func create_water_pulse_ring_bubbles(sprite: Gen3BattleSprite, x_diff: int, y_diff: int) -> void: # `CreateWaterPulseRingBubbles`
	var unused_var: int = 1
	var sprite_id: int = 0
	var something: int = sprite.data[0] / 2
	var combined_x: int = sprite.x + sprite.x2
	var combined_y: int = sprite.y + sprite.y2
	if y_diff < 0:
		unused_var *= -1
	var random_something_y: int = y_diff + random() % 10 - 5
	var random_something_x: int = -x_diff + random() % 10 - 5
	for i: int in 1:
		sprite_id = create_sprite(vm.template("gWaterPulseRingBubbleSpriteTemplate"), combined_x, combined_y + something, 130)
		sprites[sprite_id].data[0] = 20
		sprites[sprite_id].data[1] = random_something_y
		sprites[sprite_id].subpriority = get_battler_sprite_subpriority(vm.attacker) - 1
		if random_something_x < 0:
			sprites[sprite_id].data[2] = -random_something_x
		else:
			sprites[sprite_id].data[2] = random_something_x
	for i: int in 1:
		sprite_id = create_sprite(vm.template("gWaterPulseRingBubbleSpriteTemplate"), combined_x, combined_y - something, 130)
		sprites[sprite_id].data[0] = 20
		sprites[sprite_id].data[1] = random_something_y
		sprites[sprite_id].subpriority = get_battler_sprite_subpriority(vm.attacker) - 1
		if random_something_x > 0:
			sprites[sprite_id].data[2] = -random_something_x
		else:
			sprites[sprite_id].data[2] = random_something_x
