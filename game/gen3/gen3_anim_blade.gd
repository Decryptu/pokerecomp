class_name Gen3AnimBlade
extends Gen3AnimMotion # Projectiles, pincers and changes of size, as `battle_anim_*.c` writes them.

const B_SIDE_OPPONENT: int = 1
const SE_M_BLIZZARD2: int = 154
const SE_M_HORN_ATTACK: int = 166
const SE_M_SKETCH: int = 205


func anim_task_withdraw(task_id: int) -> void: # `AnimTask_Withdraw`
	prepare_battler_sprite_for_rot_scale(vm.battler_sprites[vm.attacker], ST_OAM_OBJ_NORMAL)
	tasks[task_id].run = anim_task_withdraw_step


func anim_task_withdraw_step(task_id: int) -> void: # `AnimTask_Withdraw_Step`
	var sprite_id: int = vm.battler_sprites[vm.attacker]
	var rotation: int = 0
	if get_battler_side(vm.attacker) == B_SIDE_PLAYER:
		rotation = -tasks[task_id].data[0]
	else:
		rotation = tasks[task_id].data[0]
	set_sprite_rot_scale(sprite_id, 0x100, 0x100, rotation)
	if tasks[task_id].data[1] == 0:
		tasks[task_id].data[0] += 0xB0
		sprites[sprite_id].y2 += 1
	elif tasks[task_id].data[1] == 1:
		tasks[task_id].data[3] += 1
		if tasks[task_id].data[3] == 30:
			tasks[task_id].data[1] = 2
		return
	else:
		tasks[task_id].data[0] -= 0xB0
		sprites[sprite_id].y2 -= 1
	set_battler_sprite_y_offset_from_rotation(sprite_id)
	if tasks[task_id].data[0] == 0xF20 or tasks[task_id].data[0] == 0:
		if tasks[task_id].data[1] == 2:
			reset_sprite_rot_scale(sprite_id)
			destroy_anim_visual_task(task_id)
		else:
			tasks[task_id].data[1] += 1


func anim_kinesis_zap_energy(sprite: Gen3BattleSprite) -> void: # `AnimKinesisZapEnergy`
	set_sprite_coords_to_anim_attacker_coords(sprite)
	if get_battler_side(vm.attacker) != B_SIDE_PLAYER:
		sprite.x -= vm.args[0]
	else:
		sprite.x += vm.args[0]
	sprite.y += vm.args[1]
	if get_battler_side(vm.attacker) != B_SIDE_PLAYER:
		sprite.h_flip = true
		if vm.args[2] != 0:
			sprite.v_flip = true
	elif vm.args[2] != 0:
		sprite.v_flip = true
	sprite.callback = run_stored_callback_when_anim_ends
	store_sprite_callback_in_data6(sprite, destroy_anim_sprite)


func anim_swords_dance_blade(sprite: Gen3BattleSprite) -> void: # `AnimSwordsDanceBlade`
	init_sprite_pos_to_anim_attacker(sprite, false)
	sprite.callback = run_stored_callback_when_affine_anim_ends
	store_sprite_callback_in_data6(sprite, anim_swords_dance_blade_step)


func anim_swords_dance_blade_step(sprite: Gen3BattleSprite) -> void: # `AnimSwordsDanceBlade_Step`
	sprite.data[0] = 6
	sprite.data[2] = sprite.x
	sprite.data[4] = sprite.y - 32
	sprite.callback = start_anim_linear_translation
	store_sprite_callback_in_data6(sprite, destroy_anim_sprite)


func anim_sonic_boom_projectile(sprite: Gen3BattleSprite) -> void: # `AnimSonicBoomProjectile`
	if is_contest():
		vm.args[2] = -vm.args[2]
	elif get_battler_side(vm.attacker) != B_SIDE_PLAYER:
		vm.args[2] = -vm.args[2]
		vm.args[1] = -vm.args[1]
		vm.args[3] = -vm.args[3]
	init_sprite_pos_to_anim_attacker(sprite, true)
	var target_x_pos: int = get_battler_sprite_coord(vm.target, COORD_X_2) + vm.args[2]
	var target_y_pos: int = get_battler_sprite_coord(vm.target, COORD_Y_PIC_OFFSET) + vm.args[3]
	var rotation: int = arc_tan2_neg(target_x_pos - sprite.x, target_y_pos - sprite.y)
	rotation = (rotation - (0x7000 if is_contest() else 0x1000)) & 0xFFFF
	try_set_sprite_rot_scale(sprite, false, 0x100, 0x100, rotation)
	sprite.data[0] = vm.args[4]
	sprite.data[2] = target_x_pos
	sprite.data[4] = target_y_pos
	sprite.callback = start_anim_linear_translation
	store_sprite_callback_in_data6(sprite, destroy_anim_sprite)


func anim_air_wave_projectile_step2(sprite: Gen3BattleSprite) -> void: # `AnimAirWaveProjectile_Step2`
	sprite.data[0] -= 1
	if sprite.data[0] + 1 <= 0:
		tasks[sprite.data[7]].data[1] -= 1
		stage.destroy_sprite(sprite)


func anim_air_wave_projectile_step1(sprite: Gen3BattleSprite) -> void: # `AnimAirWaveProjectile_Step1`
	var task: Gen3BattleTask = tasks[sprite.data[7]]
	if sprite.data[0] > task.data[5]:
		sprite.data[5] += sprite.data[3]
		sprite.data[6] += sprite.data[4]
	else:
		sprite.data[5] -= sprite.data[3]
		sprite.data[6] -= sprite.data[4]
	sprite.data[1] += sprite.data[5]
	sprite.data[2] += sprite.data[6]
	if 1 & task.data[7] != 0:
		sprite.x2 = ((sprite.data[1] & 0xFFFF) >> 8) * -1
	else:
		sprite.x2 = (sprite.data[1] & 0xFFFF) >> 8
	if 1 & task.data[8] != 0:
		sprite.y2 = ((sprite.data[2] & 0xFFFF) >> 8) * -1
	else:
		sprite.y2 = (sprite.data[2] & 0xFFFF) >> 8
	sprite.data[0] -= 1
	if sprite.data[0] + 1 <= 0:
		sprite.data[0] = 30
		sprite.callback = anim_air_wave_projectile_step2


func anim_air_wave_projectile(sprite: Gen3BattleSprite) -> void: # `AnimAirWaveProjectile`
	var a: int = 0
	var b: int = 0
	var c: int = 0
	var task: Gen3BattleTask = tasks[sprite.data[7]]
	sprite.data[1] += -2 & task.data[7]
	sprite.data[2] += -2 & task.data[8]
	if task.data[7] & 1 != 0:
		sprite.x2 = ((sprite.data[1] & 0xFFFF) >> 8) * -1
	else:
		sprite.x2 = (sprite.data[1] & 0xFFFF) >> 8
	if task.data[8] & 1 != 0:
		sprite.y2 = ((sprite.data[2] & 0xFFFF) >> 8) * -1
	else:
		sprite.y2 = (sprite.data[2] & 0xFFFF) >> 8
	sprite.data[0] -= 1
	if sprite.data[0] + 1 <= 0:
		sprite.data[0] = 8
		task.data[5] = 4
		a = inv16(0x1000)
		sprite.x += sprite.x2
		sprite.y += sprite.y2
		sprite.y2 = 0
		sprite.x2 = 0
		if task.data[11] >= sprite.x:
			b = task.data[11] - sprite.x << 8
		else:
			b = sprite.x - task.data[11] << 8
		if task.data[12] >= sprite.y:
			c = task.data[12] - sprite.y << 8
		else:
			c = sprite.y - task.data[12] << 8
		sprite.data[2] = 0
		sprite.data[1] = 0
		sprite.data[6] = 0
		sprite.data[5] = 0
		sprite.data[3] = mul16(mul16(b, a), inv16(s16(1.75 * 0x100)))
		sprite.data[4] = mul16(mul16(c, a), inv16(s16(1.75 * 0x100)))
		sprite.callback = anim_air_wave_projectile_step1


func air_cutter_projectile_step2(task_id: int) -> void: # `AirCutterProjectileStep2`
	if tasks[task_id].data[1] == 0:
		destroy_anim_visual_task(task_id)


func air_cutter_projectile_step1(task_id: int) -> void: # `AirCutterProjectileStep1`
	tasks[task_id].data[0] -= 1
	if tasks[task_id].data[0] + 1 <= 0:
		var sprite_id: int = create_sprite(vm.template("gAirWaveProjectileSpriteTemplate"), tasks[task_id].data[9], tasks[task_id].data[10], tasks[task_id].data[2] - tasks[task_id].data[1] & 0xFF)
		var sprite: Gen3BattleSprite = sprites[sprite_id]
		match tasks[task_id].data[4]:
			1: sprite.mirror = Gen3BattleSprite.FLIP_H | Gen3BattleSprite.FLIP_V
			2: sprite.mirror = Gen3BattleSprite.FLIP_H
		sprite.data[0] = tasks[task_id].data[5] - tasks[task_id].data[6]
		sprite.data[7] = task_id
		tasks[task_id].data[tasks[task_id].data[1] + 13] = sprite_id
		tasks[task_id].data[0] = tasks[task_id].data[3]
		tasks[task_id].data[1] += 1
		play(SE_M_BLIZZARD2, battle_anim_adjust_panning(-63))
		if tasks[task_id].data[1] > 2:
			tasks[task_id].run = air_cutter_projectile_step2


func anim_task_air_cutter_projectile(task_id: int) -> void: # `AnimTask_AirCutterProjectile`
	var attacker_y: int = 0
	var attacker_x: int = 0
	var target_x: int = 0
	var target_y: int = 0
	var x_diff: int = 0
	if is_contest() or vm.target & 1 == B_SIDE_PLAYER:
		tasks[task_id].data[4] = 2 if is_contest() else 1
		vm.args[0] = -vm.args[0]
		if not is_contest():
			vm.args[1] = -vm.args[1]
		vm.args[2] ^= 1
	tasks[task_id].data[9] = get_battler_sprite_coord(vm.attacker, COORD_X)
	attacker_x = tasks[task_id].data[9]
	tasks[task_id].data[10] = get_battler_sprite_coord(vm.attacker, COORD_Y)
	attacker_y = tasks[task_id].data[10]
	if vm.flags & 1 != 0 and is_battler_sprite_visible(vm.target ^ 2):
		var found: Vector2i = set_average_battler_positions(vm.target, 0)
		target_x = found.x
		target_y = found.y
	else:
		target_x = get_battler_sprite_coord(vm.target, COORD_X)
		target_y = get_battler_sprite_coord(vm.target, COORD_Y)
	tasks[task_id].data[11] = target_x + vm.args[0]
	target_x = tasks[task_id].data[11]
	tasks[task_id].data[12] = target_y + vm.args[1]
	target_y = tasks[task_id].data[12]
	if target_x >= attacker_x:
		x_diff = target_x - attacker_x
	else:
		x_diff = attacker_x - target_x
	tasks[task_id].data[5] = mul16(x_diff, inv16(vm.args[2] & -2))
	tasks[task_id].data[6] = mul16(tasks[task_id].data[5], s16(0.5 * 0x100))
	tasks[task_id].data[7] = vm.args[2]
	if target_y >= attacker_y:
		tasks[task_id].data[8] = mul16(target_y - attacker_y, inv16(tasks[task_id].data[5])) & -2
	else:
		tasks[task_id].data[8] = mul16(attacker_y - target_y, inv16(tasks[task_id].data[5])) | 1
	tasks[task_id].data[3] = vm.args[3]
	if vm.args[4] & 0x80 != 0:
		vm.args[4] ^= 0x80
		if vm.args[4] >= 64:
			var var_value: int = get_battler_sprite_subpriority(vm.target) + (vm.args[4] - 64) & 0xFFFF
			tasks[task_id].data[2] = s16(var_value)
		else:
			var var_value: int = get_battler_sprite_subpriority(vm.target) - vm.args[4] & 0xFFFF
			tasks[task_id].data[2] = s16(var_value)
	elif vm.args[4] >= 64:
		var var_value: int = get_battler_sprite_subpriority(vm.target) + (vm.args[4] - 64) & 0xFFFF
		tasks[task_id].data[2] = s16(var_value)
	else:
		var var_value: int = get_battler_sprite_subpriority(vm.target) - vm.args[4] & 0xFFFF
		tasks[task_id].data[2] = s16(var_value)
	if tasks[task_id].data[2] < 3:
		tasks[task_id].data[2] = 3
	tasks[task_id].run = air_cutter_projectile_step1


func anim_coin_throw(sprite: Gen3BattleSprite) -> void: # `AnimCoinThrow`
	init_sprite_pos_to_anim_attacker(sprite, true)
	var r6: int = get_battler_sprite_coord(vm.target, COORD_X_2)
	var r7: int = get_battler_sprite_coord(vm.target, COORD_Y_PIC_OFFSET) + vm.args[3]
	if get_battler_side(vm.attacker) != B_SIDE_PLAYER:
		vm.args[2] = -vm.args[2]
	r6 += vm.args[2]
	var var_value: int = arc_tan2_neg(r6 - sprite.x, r7 - sprite.y)
	var_value = (var_value - 0x4000) & 0xFFFF
	try_set_sprite_rot_scale(sprite, false, 0x100, 0x100, var_value)
	sprite.data[0] = vm.args[4]
	sprite.data[2] = r6
	sprite.data[4] = r7
	sprite.callback = init_anim_linear_translation_with_speed_and_pos
	store_sprite_callback_in_data6(sprite, destroy_anim_sprite)


func anim_falling_coin(sprite: Gen3BattleSprite) -> void: # `AnimFallingCoin`
	sprite.data[2] = -16
	sprite.y += 8
	sprite.callback = anim_falling_coin_step


func anim_falling_coin_step(sprite: Gen3BattleSprite) -> void: # `AnimFallingCoin_Step`
	sprite.data[0] += 0x80
	sprite.x2 = sprite.data[0] >> 8
	if get_battler_side(vm.attacker) == B_SIDE_PLAYER:
		sprite.x2 = -sprite.x2
	sprite.y2 = sine(sprite.data[1], sprite.data[2])
	sprite.data[1] += 5
	if sprite.data[1] > 126:
		sprite.data[1] = 0
		sprite.data[2] /= 2
		sprite.data[3] += 1
		if sprite.data[3] == 2:
			destroy_anim_sprite(sprite)


func anim_bullet_seed(sprite: Gen3BattleSprite) -> void: # `AnimBulletSeed`
	init_sprite_pos_to_anim_attacker(sprite, true)
	sprite.data[0] = 20
	sprite.data[2] = get_battler_sprite_coord(vm.target, COORD_X_2)
	sprite.data[4] = get_battler_sprite_coord(vm.target, COORD_Y_PIC_OFFSET)
	sprite.callback = start_anim_linear_translation
	sprite.affine.paused = true
	store_sprite_callback_in_data6(sprite, anim_bullet_seed_step1)


func anim_bullet_seed_step1(sprite: Gen3BattleSprite) -> void: # `AnimBulletSeed_Step1`
	play(SE_M_HORN_ATTACK, battle_anim_adjust_panning(SOUND_PAN_TARGET))
	sprite.x += sprite.x2
	sprite.y += sprite.y2
	sprite.y2 = 0
	sprite.x2 = 0
	sprite.data.fill(0)
	sprite.data[6] = -12 - (random() & 7)
	sprite.data[7] = random() % 0xA0 + 0xA0
	sprite.callback = anim_bullet_seed_step2
	sprite.affine.paused = false


func anim_bullet_seed_step2(sprite: Gen3BattleSprite) -> void: # `AnimBulletSeed_Step2`
	sprite.data[0] += sprite.data[7]
	sprite.x2 = sprite.data[0] >> 8
	if sprite.data[7] & 1 != 0:
		sprite.x2 = -sprite.x2
	sprite.y2 = sine(sprite.data[1], sprite.data[6])
	sprite.data[1] += 8
	if sprite.data[1] > 126:
		sprite.data[1] = 0
		sprite.data[2] /= 2
		sprite.data[3] += 1
		if sprite.data[3] == 1:
			destroy_anim_sprite(sprite)


func anim_razor_wind_tornado(sprite: Gen3BattleSprite) -> void: # `AnimRazorWindTornado`
	init_sprite_pos_to_anim_attacker(sprite, false)
	if get_battler_side(vm.attacker) == B_SIDE_PLAYER:
		sprite.y += 16
	sprite.data[0] = vm.args[4]
	sprite.data[1] = vm.args[2]
	sprite.data[2] = vm.args[5]
	sprite.data[3] = vm.args[6]
	sprite.data[4] = vm.args[3]
	sprite.callback = translate_sprite_in_circle
	store_sprite_callback_in_data6(sprite, destroy_anim_sprite)
	sprite.callback.call(sprite)


func anim_vice_grip_pincer(sprite: Gen3BattleSprite) -> void: # `AnimViceGripPincer`
	var start_x_offset: int = 32
	var start_y_offset: int = -32
	var end_x_offset: int = 16
	var end_y_offset: int = -16
	if vm.args[0] != 0:
		start_x_offset = -32
		start_y_offset = 32
		end_x_offset = -16
		end_y_offset = 16
		sprite.start_anim(1)
	sprite.x += start_x_offset
	sprite.y += start_y_offset
	sprite.data[0] = 6
	sprite.data[2] = get_battler_sprite_coord(vm.target, COORD_X_2) + end_x_offset
	sprite.data[4] = get_battler_sprite_coord(vm.target, COORD_Y_PIC_OFFSET) + end_y_offset
	sprite.callback = start_anim_linear_translation
	store_sprite_callback_in_data6(sprite, anim_vice_grip_pincer_step)


func anim_vice_grip_pincer_step(sprite: Gen3BattleSprite) -> void: # `AnimViceGripPincer_Step`
	if sprite.anim.ended:
		destroy_anim_sprite(sprite)


func anim_guillotine_pincer(sprite: Gen3BattleSprite) -> void: # `AnimGuillotinePincer`
	var start_x_offset: int = 32
	var start_y_offset: int = -32
	var end_x_offset: int = 16
	var end_y_offset: int = -16
	if vm.args[0] != 0:
		start_x_offset = -32
		start_y_offset = 32
		end_x_offset = -16
		end_y_offset = 16
		sprite.start_anim(vm.args[0])
	sprite.x += start_x_offset
	sprite.y += start_y_offset
	sprite.data[0] = 6
	sprite.data[1] = sprite.x
	sprite.data[2] = get_battler_sprite_coord(vm.target, COORD_X_2) + end_x_offset
	sprite.data[3] = sprite.y
	sprite.data[4] = get_battler_sprite_coord(vm.target, COORD_Y_PIC_OFFSET) + end_y_offset
	init_anim_linear_translation(sprite)
	sprite.data[5] = vm.args[0]
	sprite.data[6] = sprite.data[0]
	sprite.callback = anim_guillotine_pincer_step1


func anim_guillotine_pincer_step1(sprite: Gen3BattleSprite) -> void: # `AnimGuillotinePincer_Step1`
	if anim_translate_linear(sprite) and sprite.anim.ended:
		sprite.anim.seek(0)
		sprite.anim.paused = true
		sprite.x += sprite.x2
		sprite.y += sprite.y2
		sprite.x2 = 2
		sprite.y2 = -2
		sprite.data[0] = sprite.data[6]
		sprite.data[1] ^= 1
		sprite.data[2] ^= 1
		sprite.data[4] = 0
		sprite.data[3] = 0
		sprite.callback = anim_guillotine_pincer_step2


func anim_guillotine_pincer_step2(sprite: Gen3BattleSprite) -> void: # `AnimGuillotinePincer_Step2`
	if sprite.data[3] != 0:
		sprite.x2 = -sprite.x2
		sprite.y2 = -sprite.y2
	sprite.data[3] ^= 1
	sprite.data[4] += 1
	if sprite.data[4] == 51:
		sprite.y2 = 0
		sprite.x2 = 0
		sprite.data[4] = 0
		sprite.data[3] = 0
		sprite.anim.paused = false
		sprite.start_anim(sprite.data[5] ^ 1)
		sprite.callback = anim_guillotine_pincer_step3


func anim_guillotine_pincer_step3(sprite: Gen3BattleSprite) -> void: # `AnimGuillotinePincer_Step3`
	if anim_translate_linear(sprite):
		destroy_anim_sprite(sprite)


func anim_task_grow_and_grayscale(task_id: int) -> void: # `AnimTask_GrowAndGrayscale`
	var sprite_id: int = get_anim_battler_sprite_id(ANIM_TARGET)
	prepare_battler_sprite_for_rot_scale(sprite_id, ST_OAM_OBJ_BLEND)
	set_sprite_rot_scale(sprite_id, 0xD0, 0xD0, 0)
	set_grayscale_or_original_palette(sprites[sprite_id].palette + 16 & 0xFFFF, false)
	tasks[task_id].data[0] = 80
	tasks[task_id].run = anim_task_grow_and_grayscale_step


func anim_task_grow_and_grayscale_step(task_id: int) -> void: # `AnimTask_GrowAndGrayscale_Step`
	tasks[task_id].data[0] -= 1
	if tasks[task_id].data[0] == -1:
		var sprite_id: int = get_anim_battler_sprite_id(ANIM_TARGET)
		reset_sprite_rot_scale(sprite_id)
		set_grayscale_or_original_palette(sprites[sprite_id].palette + 16 & 0xFFFF, true)
		destroy_anim_visual_task(task_id)


func anim_task_minimize(task_id: int) -> void: # `AnimTask_Minimize`
	var task: Gen3BattleTask = tasks[task_id]
	var sprite_id: int = get_anim_battler_sprite_id(ANIM_ATTACKER)
	task.data[0] = sprite_id
	prepare_battler_sprite_for_rot_scale(sprite_id, ST_OAM_OBJ_NORMAL)
	task.data[1] = 0
	task.data[2] = 0
	task.data[3] = 0
	task.data[4] = 0x100
	task.data[5] = 0
	task.data[6] = 0
	task.data[7] = get_battler_sprite_subpriority(vm.attacker)
	task.run = anim_task_minimize_step


func anim_task_minimize_step(task_id: int) -> void: # `AnimTask_Minimize_Step`
	var task: Gen3BattleTask = tasks[task_id]
	match task.data[1]:
		0:
			if task.data[2] == 0 or task.data[2] == 3 or task.data[2] == 6:
				create_minimize_sprite(task, task_id)
			task.data[2] += 1
			task.data[4] += 0x28
			set_sprite_rot_scale(task.data[0], task.data[4], task.data[4], 0)
			set_battler_sprite_y_offset_from_y_scale(task.data[0])
			if task.data[2] == 32:
				task.data[5] += 1
				task.data[1] += 1
		1:
			if task.data[6] == 0:
				if task.data[5] == 3:
					task.data[2] = 0
					task.data[1] = 3
				else:
					task.data[2] = 0
					task.data[3] = 0
					task.data[4] = 0x100
					set_sprite_rot_scale(task.data[0], task.data[4], task.data[4], 0)
					set_battler_sprite_y_offset_from_y_scale(task.data[0])
					task.data[1] = 2
		2:
			task.data[1] = 0
		3:
			task.data[2] += 1
			if task.data[2] > 32:
				task.data[2] = 0
				task.data[1] += 1
		4:
			task.data[2] += 2
			task.data[4] -= 0x50
			set_sprite_rot_scale(task.data[0], task.data[4], task.data[4], 0)
			set_battler_sprite_y_offset_from_y_scale(task.data[0])
			if task.data[2] == 32:
				task.data[2] = 0
				task.data[1] += 1
		5:
			reset_sprite_rot_scale(task.data[0])
			sprites[task.data[15]].y2 = 0
			destroy_anim_visual_task(task_id)


func create_minimize_sprite(task: Gen3BattleTask, task_id: int) -> void: # `CreateMinimizeSprite`
	var sprite_id: int = clone_battler_sprite_with_blend(ANIM_ATTACKER)
	if sprite_id >= 0:
		sprites[sprite_id].blend = ST_OAM_OBJ_BLEND
		sprites[sprite_id].affine_mode = ST_OAM_AFFINE_DOUBLE
		sprites[sprite_id].affine.paused = true
		sprites[sprite_id].subpriority = task.data[7] - task.data[3]
		task.data[3] += 1
		task.data[6] += 1
		sprites[sprite_id].data[0] = 16
		sprites[sprite_id].data[1] = task_id
		sprites[sprite_id].data[2] = 6
		sprites[sprite_id].callback = cloned_minize_sprite_step
		set_sprite_rot_scale(sprite_id, task.data[4], task.data[4], 0)
		sprites[sprite_id].affine_mode = ST_OAM_AFFINE_NORMAL
		sprites[sprite_id].center_to_corner()


func cloned_minize_sprite_step(sprite: Gen3BattleSprite) -> void: # `ClonedMinizeSprite_Step`
	sprite.data[0] -= 1
	if sprite.data[0] == 0:
		tasks[sprite.data[1]].data[sprite.data[2]] -= 1
		destroy_sprite_with_active_sheet(sprite)


func anim_task_splash(task_id: int) -> void: # `AnimTask_Splash`
	var task: Gen3BattleTask = tasks[task_id]
	if vm.args[1] == 0:
		destroy_anim_visual_task(task_id)
	else:
		var sprite_id: int = get_anim_battler_sprite_id(vm.args[0])
		task.data[0] = sprite_id
		task.data[1] = 0
		task.data[2] = vm.args[1]
		task.data[3] = 0
		task.data[4] = 0
		prepare_affine_anim_in_task_data(task, sprite_id, vm.table("gSplashEffectAffineAnimCmds"))
		task.run = anim_task_splash_step


func anim_task_splash_step(task_id: int) -> void: # `AnimTask_Splash_Step`
	var task: Gen3BattleTask = tasks[task_id]
	match task.data[1]:
		0:
			run_affine_anim_from_task_data(task)
			task.data[4] += 3
			sprites[task.data[0]].y2 += task.data[4]
			task.data[3] += 1
			if task.data[3] > 7:
				task.data[3] = 0
				task.data[1] += 1
		1:
			run_affine_anim_from_task_data(task)
			sprites[task.data[0]].y2 += task.data[4]
			task.data[3] += 1
			if task.data[3] > 7:
				task.data[3] = 0
				task.data[1] += 1
		2:
			if task.data[4] != 0:
				sprites[task.data[0]].y2 -= 2
				task.data[4] -= 2
			else:
				task.data[1] += 1
		3:
			if not run_affine_anim_from_task_data(task):
				task.data[2] -= 1
				if task.data[2] == 0:
					sprites[task.data[0]].y2 = 0
					destroy_anim_visual_task(task_id)
				else:
					prepare_affine_anim_in_task_data(task, task.data[0], vm.table("gSplashEffectAffineAnimCmds"))
					task.data[1] = 0


func anim_task_grow_and_shrink(task_id: int) -> void: # `AnimTask_GrowAndShrink`
	var task: Gen3BattleTask = tasks[task_id]
	var sprite_id: int = get_anim_battler_sprite_id(ANIM_ATTACKER)
	prepare_affine_anim_in_task_data(task, sprite_id, vm.table("gGrowAndShrinkAffineAnimCmds"))
	task.run = anim_task_grow_and_shrink_step


func anim_task_grow_and_shrink_step(task_id: int) -> void: # `AnimTask_GrowAndShrink_Step`
	var task: Gen3BattleTask = tasks[task_id]
	if not run_affine_anim_from_task_data(task):
		destroy_anim_visual_task(task_id)


func anim_breath_puff(sprite: Gen3BattleSprite) -> void: # `AnimBreathPuff`
	if get_battler_side(vm.attacker) == B_SIDE_PLAYER:
		sprite.start_anim(0)
		sprite.x = get_battler_sprite_coord(vm.attacker, COORD_X_2) + 32
		sprite.data[1] = 64
	else:
		sprite.start_anim(1)
		sprite.x = get_battler_sprite_coord(vm.attacker, COORD_X_2) - 32
		sprite.data[1] = -64
	sprite.y = get_battler_sprite_coord(vm.attacker, COORD_Y_PIC_OFFSET)
	sprite.data[0] = 52
	sprite.data[2] = 0
	sprite.data[3] = 0
	sprite.data[4] = 0
	store_sprite_callback_in_data6(sprite, destroy_anim_sprite)
	sprite.callback = translate_sprite_linear_fixed_point


func anim_anger_mark(sprite: Gen3BattleSprite) -> void: # `AnimAngerMark`
	var battler: int = 0
	if vm.args[0] == 0:
		battler = vm.attacker
	else:
		battler = vm.target
	if get_battler_side(battler) == B_SIDE_OPPONENT:
		vm.args[1] *= -1
	sprite.x = get_battler_sprite_coord(battler, COORD_X_2) + vm.args[1]
	sprite.y = get_battler_sprite_coord(battler, COORD_Y_PIC_OFFSET) + vm.args[2]
	if sprite.y < 8:
		sprite.y = 8
	store_sprite_callback_in_data6(sprite, destroy_sprite_and_matrix)
	sprite.callback = run_stored_callback_when_affine_anim_ends


func anim_task_thrash_move_mon_horizontal(task_id: int) -> void: # `AnimTask_ThrashMoveMonHorizontal`
	var task: Gen3BattleTask = tasks[task_id]
	var sprite_id: int = get_anim_battler_sprite_id(ANIM_ATTACKER)
	task.data[0] = sprite_id
	task.data[1] = 0
	prepare_affine_anim_in_task_data(task, sprite_id, vm.table("gThrashMoveMonAffineAnimCmds"))
	task.run = anim_task_thrash_move_mon_horizontal_step


func anim_task_thrash_move_mon_horizontal_step(task_id: int) -> void: # `AnimTask_ThrashMoveMonHorizontal_Step`
	var task: Gen3BattleTask = tasks[task_id]
	if not run_affine_anim_from_task_data(task):
		destroy_anim_visual_task(task_id)


func anim_task_thrash_move_mon_vertical(task_id: int) -> void: # `AnimTask_ThrashMoveMonVertical`
	var task: Gen3BattleTask = tasks[task_id]
	task.data[0] = get_anim_battler_sprite_id(ANIM_ATTACKER)
	task.data[1] = 0
	task.data[2] = 4
	task.data[3] = 7
	task.data[4] = 3
	task.data[5] = sprites[task.data[0]].x
	task.data[6] = sprites[task.data[0]].y
	task.data[7] = 0
	task.data[8] = 0
	task.data[9] = 2
	if get_battler_side(vm.attacker) == B_SIDE_OPPONENT:
		task.data[2] *= -1
	task.run = anim_task_thrash_move_mon_vertical_step


func anim_task_thrash_move_mon_vertical_step(task_id: int) -> void: # `AnimTask_ThrashMoveMonVertical_Step`
	var task: Gen3BattleTask = tasks[task_id]
	task.data[7] += 1
	if task.data[7] > 2:
		task.data[7] = 0
		task.data[8] += 1
		if task.data[8] & 1 != 0:
			sprites[task.data[0]].y += task.data[9]
		else:
			sprites[task.data[0]].y -= task.data[9]
	match task.data[1]:
		0:
			sprites[task.data[0]].x += task.data[2]
			task.data[3] -= 1
			if task.data[3] == 0:
				task.data[3] = 14
				task.data[1] = 1
		1:
			sprites[task.data[0]].x -= task.data[2]
			task.data[3] -= 1
			if task.data[3] == 0:
				task.data[3] = 7
				task.data[1] = 2
		2:
			sprites[task.data[0]].x += task.data[2]
			task.data[3] -= 1
			if task.data[3] == 0:
				task.data[4] -= 1
				if task.data[4] != 0:
					task.data[3] = 7
					task.data[1] = 0
				else:
					if task.data[8] & 1 != 0:
						sprites[task.data[0]].y -= task.data[9]
					destroy_anim_visual_task(task_id)


func anim_task_sketch_draw_mon(task_id: int) -> void: # `AnimTask_SketchDrawMon`
	var task: Gen3BattleTask = tasks[task_id]
	var params: int = 0
	task.data[0] = get_battler_y_coord_with_elevation(vm.target) + 32
	task.data[1] = 4
	task.data[2] = 0
	task.data[3] = 0
	task.data[4] = 0
	task.data[5] = 0
	task.data[15] = get_battler_sprite_coord_attr(vm.target, COORD_ATTR_HEIGHT)
	if get_battler_sprite_bg_priority_rank(vm.target) == 1:
		task.data[6] = s16(layers[1].x)
		params = BG1HOFS
	else:
		task.data[6] = s16(layers[2].x)
		params = BG2HOFS
	for i: int in range(task.data[0] - 0x40, task.data[0] + 1):
		if i >= 0:
			vm.scanlines.lines[0][i] = task.data[6] + 0xF0 & 0xFFFF
			vm.scanlines.lines[1][i] = task.data[6] + 0xF0 & 0xFFFF
	set_scanline(params)
	task.run = anim_task_sketch_draw_mon_step


func anim_task_sketch_draw_mon_step(task_id: int) -> void: # `AnimTask_SketchDrawMon_Step`
	var task: Gen3BattleTask = tasks[task_id]
	match task.data[4]:
		0:
			task.data[5] += 1
			if task.data[5] > 20:
				task.data[4] += 1
		1:
			task.data[1] += 1
			if task.data[1] > 3:
				task.data[1] = 0
				task.data[2] = task.data[3] & 3
				task.data[5] = task.data[0] - task.data[3]
				match task.data[2]:
					0:
						pass
					1:
						task.data[5] -= 2
					2:
						task.data[5] += 1
					3:
						task.data[5] += 1
				if task.data[5] >= 0:
					vm.scanlines.lines[0][task.data[5]] = task.data[6] & 0xFFFF
					vm.scanlines.lines[1][task.data[5]] = task.data[6] & 0xFFFF
				task.data[3] += 1
				if task.data[3] >= task.data[15]:
					vm.scanlines.state = 3
					destroy_anim_visual_task(task_id)


func anim_pencil(sprite: Gen3BattleSprite) -> void: # `AnimPencil`
	sprite.x = get_battler_sprite_coord(vm.target, COORD_X) - 16
	sprite.y = get_battler_y_coord_with_elevation(vm.target) + 16
	sprite.data[0] = 0
	sprite.data[1] = 0
	sprite.data[2] = 0
	sprite.data[3] = 16
	sprite.data[4] = 0
	sprite.data[5] = get_battler_sprite_coord_attr(vm.target, COORD_ATTR_HEIGHT) + 2
	sprite.data[6] = battle_anim_adjust_panning(SOUND_PAN_TARGET)
	sprite.callback = anim_pencil_step


func anim_pencil_step(sprite: Gen3BattleSprite) -> void: # `AnimPencil_Step`
	match sprite.data[0]:
		0:
			sprite.data[2] += 1
			if sprite.data[2] > 1:
				sprite.data[2] = 0
				sprite.invisible = not sprite.invisible
			sprite.data[1] += 1
			if sprite.data[1] > 16:
				sprite.invisible = false
				sprite.data[0] += 1
		1:
			sprite.data[1] += 1
			if sprite.data[1] > 3 and sprite.data[2] < sprite.data[5]:
				sprite.data[1] = 0
				sprite.y -= 1
				sprite.data[2] += 1
				if sprite.data[2] % 10 == 0:
					play(SE_M_SKETCH, sprite.data[6])
			sprite.data[4] += sprite.data[3]
			if sprite.data[4] > 31:
				sprite.data[4] = 0x40 - sprite.data[4]
				sprite.data[3] *= -1
			elif sprite.data[4] <= -32:
				sprite.data[4] = -64 - sprite.data[4]
				sprite.data[3] *= -1
			sprite.x2 = sprite.data[4]
			if sprite.data[5] == sprite.data[2]:
				sprite.data[1] = 0
				sprite.data[2] = 0
				sprite.data[0] += 1
		2:
			sprite.data[2] += 1
			if sprite.data[2] > 1:
				sprite.data[2] = 0
				sprite.invisible = not sprite.invisible
			sprite.data[1] += 1
			if sprite.data[1] > 16:
				sprite.invisible = false
				destroy_anim_sprite(sprite)
