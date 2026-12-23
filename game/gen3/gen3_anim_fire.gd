class_name Gen3AnimFire
extends Gen3AnimMotion # Fire moves, as `battle_anim_*.c` writes them.

const B_POSITION_OPPONENT_RIGHT: int = 3
const B_POSITION_PLAYER_RIGHT: int = 2
const B_SIDE_PLAYER: int = 0
const SE_M_FLAME_WHEEL: int = 144


func anim_fire_spiral_inward(sprite: Gen3BattleSprite) -> void: # `AnimFireSpiralInward`
	sprite.data[0] = vm.args[0]
	sprite.data[1] = 0x3C
	sprite.data[2] = 0x9
	sprite.data[3] = 0x1E
	sprite.data[4] = -512
	store_sprite_callback_in_data6(sprite, destroy_anim_sprite)
	sprite.callback = translate_sprite_in_growing_circle
	sprite.callback.call(sprite)


func anim_fire_spread(sprite: Gen3BattleSprite) -> void: # `AnimFireSpread`
	set_anim_sprite_initial_x_offset(sprite, vm.args[0])
	sprite.y += vm.args[1]
	sprite.data[0] = vm.args[4]
	sprite.data[1] = vm.args[2]
	sprite.data[2] = vm.args[3]
	sprite.callback = translate_sprite_linear_fixed_point
	store_sprite_callback_in_data6(sprite, destroy_anim_sprite)


func anim_fire_plume(sprite: Gen3BattleSprite) -> void: # `AnimFirePlume`
	set_sprite_coords_to_anim_attacker_coords(sprite)
	if get_battler_side(vm.attacker) != 0:
		sprite.x -= vm.args[0]
		sprite.y += vm.args[1]
		sprite.data[2] = -vm.args[4]
	else:
		sprite.x += vm.args[0]
		sprite.y += vm.args[1]
		sprite.data[2] = vm.args[4]
	sprite.data[1] = vm.args[2]
	sprite.data[4] = vm.args[3]
	sprite.data[3] = vm.args[5]
	sprite.callback = anim_large_flame_step


func anim_large_flame(sprite: Gen3BattleSprite) -> void: # `AnimLargeFlame`
	if get_battler_side(vm.attacker) != 0:
		sprite.x -= vm.args[0]
		sprite.y += vm.args[1]
		sprite.data[2] = vm.args[4]
	else:
		sprite.x += vm.args[0]
		sprite.y += vm.args[1]
		sprite.data[2] = -vm.args[4]
	sprite.data[1] = vm.args[2]
	sprite.data[4] = vm.args[3]
	sprite.data[3] = vm.args[5]
	sprite.callback = anim_large_flame_step


func anim_large_flame_step(sprite: Gen3BattleSprite) -> void: # `AnimLargeFlame_Step`
	sprite.data[0] += 1
	if sprite.data[0] < sprite.data[4]:
		sprite.x2 += sprite.data[2]
		sprite.y2 += sprite.data[3]
	if sprite.data[0] == sprite.data[1]:
		destroy_sprite_and_matrix(sprite)


func anim_sunlight(sprite: Gen3BattleSprite) -> void: # `AnimSunlight`
	sprite.x = 0
	sprite.y = 0
	sprite.data[0] = 60
	sprite.data[2] = 140
	sprite.data[4] = 80
	sprite.callback = start_anim_linear_translation
	store_sprite_callback_in_data6(sprite, destroy_anim_sprite)


func anim_ember_flare(sprite: Gen3BattleSprite) -> void: # `AnimEmberFlare`
	if get_battler_side(vm.attacker) == get_battler_side(vm.target) and (vm.attacker == get_battler_at_position(B_POSITION_PLAYER_RIGHT) or vm.attacker == get_battler_at_position(B_POSITION_OPPONENT_RIGHT)):
		vm.args[2] = -vm.args[2]
	sprite.callback = anim_travel_diagonally
	sprite.callback.call(sprite)


func anim_burn_flame(sprite: Gen3BattleSprite) -> void: # `AnimBurnFlame`
	vm.args[0] = -vm.args[0]
	vm.args[2] = -vm.args[2]
	sprite.callback = anim_travel_diagonally


func anim_fire_ring(sprite: Gen3BattleSprite) -> void: # `AnimFireRing`
	init_sprite_pos_to_anim_attacker(sprite, true)
	sprite.data[7] = vm.args[2]
	sprite.data[0] = 0
	sprite.callback = anim_fire_ring_step1


func anim_fire_ring_step1(sprite: Gen3BattleSprite) -> void: # `AnimFireRing_Step1`
	update_fire_ring_circle_offset(sprite)
	sprite.data[0] += 1
	if sprite.data[0] == 0x12:
		sprite.data[0] = 0x19
		sprite.data[1] = sprite.x
		sprite.data[2] = get_battler_sprite_coord(vm.target, COORD_X_2)
		sprite.data[3] = sprite.y
		sprite.data[4] = get_battler_sprite_coord(vm.target, COORD_Y_PIC_OFFSET)
		init_anim_linear_translation(sprite)
		sprite.callback = anim_fire_ring_step2


func anim_fire_ring_step2(sprite: Gen3BattleSprite) -> void: # `AnimFireRing_Step2`
	if anim_translate_linear(sprite):
		sprite.data[0] = 0
		sprite.x = get_battler_sprite_coord(vm.target, COORD_X_2)
		sprite.y = get_battler_sprite_coord(vm.target, COORD_Y_PIC_OFFSET)
		sprite.y2 = 0
		sprite.x2 = 0
		sprite.callback = anim_fire_ring_step3
		sprite.callback.call(sprite)
	else:
		sprite.x2 += sine(sprite.data[7], 28)
		sprite.y2 += cosine(sprite.data[7], 28)
		sprite.data[7] = sprite.data[7] + 20 & 0xFF


func anim_fire_ring_step3(sprite: Gen3BattleSprite) -> void: # `AnimFireRing_Step3`
	update_fire_ring_circle_offset(sprite)
	sprite.data[0] += 1
	if sprite.data[0] == 0x1F:
		destroy_anim_sprite(sprite)


func update_fire_ring_circle_offset(sprite: Gen3BattleSprite) -> void: # `UpdateFireRingCircleOffset`
	sprite.x2 = sine(sprite.data[7], 28)
	sprite.y2 = cosine(sprite.data[7], 28)
	sprite.data[7] = sprite.data[7] + 20 & 0xFF


func anim_fire_cross(sprite: Gen3BattleSprite) -> void: # `AnimFireCross`
	sprite.x += vm.args[0]
	sprite.y += vm.args[1]
	sprite.data[0] = vm.args[2]
	sprite.data[1] = vm.args[3]
	sprite.data[2] = vm.args[4]
	store_sprite_callback_in_data6(sprite, destroy_anim_sprite)
	sprite.callback = translate_sprite_linear


func anim_fire_spiral_outward(sprite: Gen3BattleSprite) -> void: # `AnimFireSpiralOutward`
	init_sprite_pos_to_anim_attacker(sprite, true)
	sprite.data[1] = vm.args[2]
	sprite.data[0] = vm.args[3]
	sprite.invisible = true
	sprite.callback = wait_anim_for_duration
	store_sprite_callback_in_data6(sprite, anim_fire_spiral_outward_step1)


func anim_fire_spiral_outward_step1(sprite: Gen3BattleSprite) -> void: # `AnimFireSpiralOutward_Step1`
	sprite.invisible = false
	sprite.data[0] = sprite.data[1]
	sprite.data[1] = 0
	sprite.callback = anim_fire_spiral_outward_step2
	sprite.callback.call(sprite)


func anim_fire_spiral_outward_step2(sprite: Gen3BattleSprite) -> void: # `AnimFireSpiralOutward_Step2`
	sprite.x2 = sine(sprite.data[1], sprite.data[2] >> 8)
	sprite.y2 = cosine(sprite.data[1], sprite.data[2] >> 8)
	sprite.data[1] = sprite.data[1] + 10 & 0xFF
	sprite.data[2] += 0xD0
	sprite.data[0] -= 1
	if sprite.data[0] == -1:
		destroy_anim_sprite(sprite)


func anim_task_eruption_launch_rocks(task_id: int) -> void: # `AnimTask_EruptionLaunchRocks`
	var task: Gen3BattleTask = tasks[task_id]
	task.data[15] = get_anim_battler_sprite_id(ANIM_ATTACKER)
	task.data[0] = 0
	task.data[1] = 0
	task.data[2] = 0
	task.data[3] = 0
	task.data[4] = sprites[task.data[15]].y
	task.data[5] = get_battler_side(vm.attacker)
	task.data[6] = 0
	prepare_battler_sprite_for_rot_scale(task.data[15], ST_OAM_OBJ_NORMAL)
	task.run = anim_task_eruption_launch_rocks_step


func anim_task_eruption_launch_rocks_step(task_id: int) -> void: # `AnimTask_EruptionLaunchRocks_Step`
	var task: Gen3BattleTask = tasks[task_id]
	match task.data[0]:
		0:
			prepare_erupt_anim_task_data(task, task.data[15], 0x100, 0x100, 0xE0, 0x200, 32)
			task.data[0] += 1
			task.data[1] += 1
			if task.data[1] > 1:
				task.data[1] = 0
				task.data[2] += 1
				if task.data[2] & 1 != 0:
					sprites[task.data[15]].x2 = 3
				else:
					sprites[task.data[15]].x2 = -3
			if task.data[5] != B_SIDE_PLAYER:
				task.data[3] += 1
				if task.data[3] > 4:
					task.data[3] = 0
					sprites[task.data[15]].y += 1
			if update_erupt_anim_task(task) == 0:
				set_battler_sprite_y_offset_from_y_scale(task.data[15])
				sprites[task.data[15]].x2 = 0
				task.data[1] = 0
				task.data[2] = 0
				task.data[3] = 0
				task.data[0] += 1
		1:
			_anim_task_eruption_launch_rocks_step_2(task)
		2:
			task.data[1] += 1
			if task.data[1] > 4:
				if task.data[5] != B_SIDE_PLAYER:
					prepare_erupt_anim_task_data(task, task.data[15], 0xE0, 0x200, 0x180, 0xF0, 6)
				else:
					prepare_erupt_anim_task_data(task, task.data[15], 0xE0, 0x200, 0x180, 0xC0, 6)
				task.data[1] = 0
				task.data[0] += 1
		3:
			if update_erupt_anim_task(task) == 0:
				create_eruption_launch_rocks(task.data[15], task_id, 6)
				task.data[0] += 1
		4:
			_anim_task_eruption_launch_rocks_step_1(task)
		5:
			if task.data[5] != B_SIDE_PLAYER:
				sprites[task.data[15]].y -= 1
			if update_erupt_anim_task(task) == 0:
				sprites[task.data[15]].y = task.data[4]
				reset_sprite_rot_scale(task.data[15])
				task.data[2] = 0
				task.data[0] += 1
		6:
			if task.data[6] == 0:
				destroy_anim_visual_task(task_id)


func _anim_task_eruption_launch_rocks_step_1(task: Gen3BattleTask) -> void:
	task.data[1] += 1
	if task.data[1] > 1:
		task.data[1] = 0
		task.data[2] += 1
		if task.data[2] & 1 != 0:
			sprites[task.data[15]].y2 += 3
		else:
			sprites[task.data[15]].y2 -= 3
	task.data[3] += 1
	if task.data[3] > 24:
		if task.data[5] != B_SIDE_PLAYER:
			prepare_erupt_anim_task_data(task, task.data[15], 0x180, 0xF0, 0x100, 0x100, 8)
		else:
			prepare_erupt_anim_task_data(task, task.data[15], 0x180, 0xC0, 0x100, 0x100, 8)
		if task.data[2] & 1 != 0:
			sprites[task.data[15]].y2 -= 3
		task.data[1] = 0
		task.data[2] = 0
		task.data[3] = 0
		task.data[0] += 1


func _anim_task_eruption_launch_rocks_step_2(task: Gen3BattleTask) -> void:
	task.data[1] += 1
	if task.data[1] > 1:
		task.data[1] = 0
		task.data[2] += 1
		if task.data[2] & 1 != 0:
			sprites[task.data[15]].x2 = 3
		else:
			sprites[task.data[15]].x2 = -3
	if task.data[5] != B_SIDE_PLAYER:
		task.data[3] += 1
		if task.data[3] > 4:
			task.data[3] = 0
			sprites[task.data[15]].y += 1
	if update_erupt_anim_task(task) == 0:
		set_battler_sprite_y_offset_from_y_scale(task.data[15])
		sprites[task.data[15]].x2 = 0
		task.data[1] = 0
		task.data[2] = 0
		task.data[3] = 0
		task.data[0] += 1


func create_eruption_launch_rocks(sprite_id: int, task_id: int, active_sprites_idx: int) -> void: # `CreateEruptionLaunchRocks`
	var sign_value: int = 0
	var y: int = get_eruption_launch_rock_initial_y_pos(sprite_id)
	var x: int = sprites[sprite_id].x
	if get_battler_side(vm.attacker) == B_SIDE_PLAYER:
		x = (x - 12) & 0xFFFF
		sign_value = 1
	else:
		x = (x + 16) & 0xFFFF
		sign_value = -1
	var i: int = 0
	var j: int = 0
	while i <= 6:
		var sprite_id: int = create_sprite(vm.template("gEruptionLaunchRockSpriteTemplate"), x, y, 2)
		if sprite_id != 64:
			sprites[sprite_id].tile = (sprites[sprite_id].tile + (j * 4 + 0x40)) & 0xFFFF
			j += 1
			if j >= 5:
				j = 0
			init_eruption_launch_rock_coord_data(sprites[sprite_id], vm.table("sEruptionLaunchRockSpeeds")[i][0] * sign_value, vm.table("sEruptionLaunchRockSpeeds")[i][1])
			sprites[sprite_id].data[6] = task_id
			sprites[sprite_id].data[7] = active_sprites_idx
			tasks[task_id].data[active_sprites_idx] += 1
		i += 1


func anim_eruption_launch_rock(sprite: Gen3BattleSprite) -> void: # `AnimEruptionLaunchRock`
	update_eruption_launch_rock_pos(sprite)
	if sprite.invisible:
		tasks[sprite.data[6]].data[sprite.data[7]] -= 1
		stage.destroy_sprite(sprite)


func get_eruption_launch_rock_initial_y_pos(sprite_id: int) -> int: # `GetEruptionLaunchRockInitialYPos`
	var y: int = sprites[sprite_id].y + sprites[sprite_id].y2 + sprites[sprite_id].center.y
	if get_battler_side(vm.attacker) == B_SIDE_PLAYER:
		y += 74
	else:
		y += 44
	return y


func init_eruption_launch_rock_coord_data(sprite: Gen3BattleSprite, speed_x: int, speed_y: int) -> void: # `InitEruptionLaunchRockCoordData`
	sprite.data[0] = 0
	sprite.data[1] = 0
	sprite.data[2] = (sprite.x & 0xFFFF) * 8
	sprite.data[3] = (sprite.y & 0xFFFF) * 8
	sprite.data[4] = speed_x * 8
	sprite.data[5] = speed_y * 8


func update_eruption_launch_rock_pos(sprite: Gen3BattleSprite) -> void: # `UpdateEruptionLaunchRockPos`
	var extra_launch_speed: int = 0
	sprite.data[0] += 1
	if sprite.data[0] > 2:
		sprite.data[0] = 0
		sprite.data[1] += 1
		extra_launch_speed = (sprite.data[1] & 0xFFFF) * (sprite.data[1] & 0xFFFF)
		sprite.data[3] += extra_launch_speed
	sprite.data[2] += sprite.data[4]
	sprite.x = sprite.data[2] >> 3
	sprite.data[3] += sprite.data[5]
	sprite.y = sprite.data[3] >> 3
	if sprite.x < -8 or sprite.x > 248 or sprite.y < -8 or sprite.y > 120:
		sprite.invisible = true


func anim_eruption_falling_rock(sprite: Gen3BattleSprite) -> void: # `AnimEruptionFallingRock`
	sprite.x = vm.args[0]
	sprite.y = vm.args[1]
	sprite.data[0] = 0
	sprite.data[1] = 0
	sprite.data[2] = 0
	sprite.data[6] = vm.args[2]
	sprite.data[7] = vm.args[3]
	sprite.tile = (sprite.tile + vm.args[4] * 16) & 0xFFFF
	sprite.callback = anim_eruption_falling_rock_step


func anim_eruption_falling_rock_step(sprite: Gen3BattleSprite) -> void: # `AnimEruptionFallingRock_Step`
	match sprite.data[0]:
		0:
			if sprite.data[6] != 0:
				sprite.data[6] -= 1
				return
			sprite.data[0] += 1
			sprite.y += 8
			if sprite.y >= sprite.data[7]:
				sprite.y = sprite.data[7]
				sprite.data[0] += 1
		1:
			sprite.y += 8
			if sprite.y >= sprite.data[7]:
				sprite.y = sprite.data[7]
				sprite.data[0] += 1
		2:
			sprite.data[1] += 1
			if sprite.data[1] > 1:
				sprite.data[1] = 0
				sprite.data[2] += 1
				if sprite.data[2] & 1 != 0:
					sprite.y2 = -3
				else:
					sprite.y2 = 3
			sprite.data[3] += 1
			if sprite.data[3] > 16:
				destroy_anim_sprite(sprite)


func anim_will_o_wisp_orb(sprite: Gen3BattleSprite) -> void: # `AnimWillOWispOrb`
	match sprite.data[0]:
		0:
			init_sprite_pos_to_anim_attacker(sprite, false)
			sprite.start_anim(vm.args[2])
			sprite.data[7] = vm.args[2]
			if get_battler_side(vm.attacker) != B_SIDE_PLAYER:
				sprite.data[4] = 4
			else:
				sprite.data[4] = -4
			sprite.priority = get_battler_sprite_bg_priority(vm.target)
			sprite.data[0] += 1
		1:
			sprite.data[1] += 192
			if get_battler_side(vm.attacker) != B_SIDE_PLAYER:
				sprite.y2 = -(sprite.data[1] >> 8)
			else:
				sprite.y2 = sprite.data[1] >> 8
			sprite.x2 = sine(sprite.data[2], sprite.data[4])
			sprite.data[2] = sprite.data[2] + 4 & 0xFF
			sprite.data[3] += 1
			if sprite.data[3] == 1:
				sprite.data[3] = 0
				sprite.data[0] += 1
		2:
			sprite.x2 = sine(sprite.data[2], sprite.data[4])
			sprite.data[2] = sprite.data[2] + 4 & 0xFF
			sprite.data[3] += 1
			if sprite.data[3] == 31:
				sprite.x += sprite.x2
				sprite.y += sprite.y2
				sprite.y2 = 0
				sprite.x2 = 0
				sprite.data[0] = 256
				sprite.data[1] = sprite.x
				sprite.data[2] = get_battler_sprite_coord(vm.target, COORD_X_2)
				sprite.data[3] = sprite.y
				sprite.data[4] = get_battler_sprite_coord(vm.target, COORD_Y_PIC_OFFSET)
				init_anim_linear_translation_with_speed(sprite)
				sprite.callback = anim_will_o_wisp_orb_step


func anim_will_o_wisp_orb_step(sprite: Gen3BattleSprite) -> void: # `AnimWillOWispOrb_Step`
	var initial_data5: int = 0
	var new_data5: int = 0
	if not anim_translate_linear(sprite):
		sprite.x2 += sine(sprite.data[5], 16)
		initial_data5 = sprite.data[5]
		sprite.data[5] = sprite.data[5] + 4 & 0xFF
		new_data5 = sprite.data[5]
		if (initial_data5 == 0 or initial_data5 > 196) and new_data5 > 0 and sprite.data[7] == 0:
			play(SE_M_FLAME_WHEEL, vm.custom_panning)
	else:
		destroy_anim_sprite(sprite)


func anim_will_o_wisp_fire(sprite: Gen3BattleSprite) -> void: # `AnimWillOWispFire`
	if sprite.data[0] == 0:
		sprite.data[1] = vm.args[0]
		sprite.data[0] += 1
	sprite.data[3] += 384
	sprite.data[4] += 0xA0
	sprite.x2 = sine(sprite.data[1], sprite.data[3] >> 8)
	sprite.y2 = cosine(sprite.data[1], sprite.data[4] >> 8)
	sprite.data[1] = sprite.data[1] + 7 & 0xFF
	if sprite.data[1] < 64 or sprite.data[1] > 195:
		sprite.priority = get_battler_sprite_bg_priority(vm.target)
	else:
		sprite.priority = get_battler_sprite_bg_priority(vm.target) + 1 & 0xFFFF
	sprite.data[2] += 1
	if sprite.data[2] > 0x14:
		sprite.invisible = not sprite.invisible
	if sprite.data[2] == 0x1E:
		destroy_anim_sprite(sprite)


func anim_task_move_heat_wave_targets(task_id: int) -> void: # `AnimTask_MoveHeatWaveTargets`
	var task: Gen3BattleTask = tasks[task_id]
	task.data[12] = 1 if get_battler_side(vm.attacker) == B_SIDE_PLAYER else -1
	task.data[13] = int(is_battler_sprite_visible(vm.target ^ 2)) + 1
	task.data[14] = get_anim_battler_sprite_id(ANIM_TARGET)
	task.data[15] = get_anim_battler_sprite_id(ANIM_DEF_PARTNER)
	task.run = anim_task_move_heat_wave_targets_step


func anim_task_move_heat_wave_targets_step(task_id: int) -> void: # `AnimTask_MoveHeatWaveTargets_Step`
	var task: Gen3BattleTask = tasks[task_id]
	match task.data[0]:
		0:
			task.data[10] += task.data[12] * 2
			task.data[1] += 1
			if task.data[1] >= 2:
				task.data[1] = 0
				task.data[2] += 1
				if task.data[2] & 1 != 0:
					task.data[11] = 2
				else:
					task.data[11] = -2
			task.data[3] = 0
			while task.data[3] < task.data[13]:
				sprites[task.data[task.data[3] + 14]].x2 = task.data[10] + task.data[11]
				task.data[3] += 1
			task.data[9] += 1
			if task.data[9] == 16:
				task.data[9] = 0
				task.data[0] += 1
		1:
			task.data[1] += 1
			if task.data[1] >= 5:
				task.data[1] = 0
				task.data[2] += 1
				if task.data[2] & 1 != 0:
					task.data[11] = 2
				else:
					task.data[11] = -2
			task.data[3] = 0
			while task.data[3] < task.data[13]:
				sprites[task.data[task.data[3] + 14]].x2 = task.data[10] + task.data[11]
				task.data[3] += 1
			task.data[9] += 1
			if task.data[9] == 96:
				task.data[9] = 0
				task.data[0] += 1
		2:
			task.data[10] -= task.data[12] * 2
			task.data[1] += 1
			if task.data[1] >= 2:
				task.data[1] = 0
				task.data[2] += 1
				if task.data[2] & 1 != 0:
					task.data[11] = 2
				else:
					task.data[11] = -2
			task.data[3] = 0
			while task.data[3] < task.data[13]:
				sprites[task.data[task.data[3] + 14]].x2 = task.data[10] + task.data[11]
				task.data[3] += 1
			task.data[9] += 1
			if task.data[9] == 16:
				task.data[0] += 1
		3:
			task.data[3] = 0
			while task.data[3] < task.data[13]:
				sprites[task.data[task.data[3] + 14]].x2 = 0
				task.data[3] += 1
			destroy_anim_visual_task(task_id)


func anim_task_blend_background(task_id: int) -> void: # `AnimTask_BlendBackground`
	var anim_bg: Vector3i = get_battle_anim_bg1_data()
	palette.blend(0 + anim_bg.z * 16 & 0xFFFF, 16, vm.args[0], vm.args[1])
	destroy_anim_visual_task(task_id)


func anim_task_shake_target_in_pattern(task_id: int) -> void: # `AnimTask_ShakeTargetInPattern`
	var dir: int = 0
	if tasks[task_id].data[0] == 0:
		tasks[task_id].data[1] = vm.args[0]
		tasks[task_id].data[2] = vm.args[1]
		tasks[task_id].data[3] = vm.args[2]
		tasks[task_id].data[4] = vm.args[3]
	tasks[task_id].data[0] += 1
	var sprite_id: int = vm.battler_sprites[vm.target]
	if tasks[task_id].data[4] == 0:
		dir = vm.table("sShakeDirsPattern0")[tasks[task_id].data[0] % 10]
	else:
		dir = vm.table("sShakeDirsPattern1")[tasks[task_id].data[0] % 10]
	if tasks[task_id].data[3] == 1:
		sprites[sprite_id].y2 = -(vm.args[1] * dir) if vm.args[1] * dir < 0 else vm.args[1] * dir
	else:
		sprites[sprite_id].x2 = vm.args[1] * dir
	if tasks[task_id].data[0] == tasks[task_id].data[1]:
		sprites[sprite_id].x2 = 0
		sprites[sprite_id].y2 = 0
		destroy_anim_visual_task(task_id)
