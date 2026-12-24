class_name Gen3AnimElectric
extends Gen3AnimMotion # Electric moves, as `battle_anim_*.c` writes them.

const B_SIDE_OPPONENT: int = 1
const SE_M_THUNDERBOLT: int = 118


func anim_lightning(sprite: Gen3BattleSprite) -> void: # `AnimLightning`
	if get_battler_side(vm.attacker) != B_SIDE_PLAYER:
		sprite.x -= vm.args[0]
	else:
		sprite.x += vm.args[0]
	sprite.y += vm.args[1]
	sprite.callback = anim_lightning_step


func anim_lightning_step(sprite: Gen3BattleSprite) -> void: # `AnimLightning_Step`
	if sprite.anim.ended:
		destroy_anim_sprite(sprite)


func anim_spark_electricity(sprite: Gen3BattleSprite) -> void: # `AnimSparkElectricity`
	var battler: int = 0
	match vm.args[4]:
		ANIM_ATTACKER:
			battler = vm.attacker
		ANIM_ATK_PARTNER:
			if not is_battler_sprite_visible(vm.attacker ^ 2):
				battler = vm.attacker
			else:
				battler = vm.attacker ^ 2
		ANIM_DEF_PARTNER:
			if is_battler_sprite_visible(vm.attacker ^ 2):
				battler = vm.target ^ 2
			else:
				battler = vm.target
		_:
			battler = vm.target
	if vm.args[5] == 0:
		sprite.x = get_battler_sprite_coord(battler, COORD_X)
		sprite.y = get_battler_sprite_coord(battler, COORD_Y)
	else:
		sprite.x = get_battler_sprite_coord(battler, COORD_X_2)
		sprite.y = get_battler_sprite_coord(battler, COORD_Y_PIC_OFFSET)
	sprite.x2 = SINE[vm.args[0]] * vm.args[1] >> 8
	sprite.y2 = SINE[vm.args[0] + 64] * vm.args[1] >> 8
	if vm.args[6] & 1 != 0:
		sprite.priority = get_battler_sprite_bg_priority(battler) + 1
	var sine_val: int = SINE[vm.args[2]]
	sprite.matrix.w = SINE[vm.args[2] + 64]
	sprite.matrix.x = sprite.matrix.w
	sprite.matrix.y = sine_val
	sprite.matrix.z = -sine_val
	sprite.data[0] = vm.args[3]
	sprite.callback = vm.of(&"flying").destroy_anim_sprite_after_timer


func anim_zap_cannon_spark(sprite: Gen3BattleSprite) -> void: # `AnimZapCannonSpark`
	init_sprite_pos_to_anim_attacker(sprite, true)
	sprite.data[0] = vm.args[3]
	sprite.data[1] = sprite.x
	sprite.data[2] = get_battler_sprite_coord(vm.target, COORD_X_2)
	sprite.data[3] = sprite.y
	sprite.data[4] = get_battler_sprite_coord(vm.target, COORD_Y_PIC_OFFSET)
	init_anim_linear_translation(sprite)
	sprite.data[5] = vm.args[2]
	sprite.data[6] = vm.args[5]
	sprite.data[7] = vm.args[4]
	sprite.tile = (sprite.tile + vm.args[6] * 4) & 0xFFFF
	sprite.callback = anim_zap_cannon_spark_step
	sprite.callback.call(sprite)


func anim_zap_cannon_spark_step(sprite: Gen3BattleSprite) -> void: # `AnimZapCannonSpark_Step`
	if not anim_translate_linear(sprite):
		sprite.x2 += sine(sprite.data[7], sprite.data[5])
		sprite.y2 += cosine(sprite.data[7], sprite.data[5])
		sprite.data[7] = sprite.data[7] + sprite.data[6] & 0xFF
		if sprite.data[7] % 3 == 0:
			sprite.invisible = not sprite.invisible
	else:
		destroy_anim_sprite(sprite)


func anim_thunderbolt_orb_step(sprite: Gen3BattleSprite) -> void: # `AnimThunderboltOrb_Step`
	sprite.data[5] -= 1
	if sprite.data[5] == -1:
		sprite.invisible = not sprite.invisible
		sprite.data[5] = sprite.data[4]
	sprite.data[3] -= 1
	if sprite.data[3] + 1 <= 0:
		destroy_anim_sprite(sprite)


func anim_thunderbolt_orb(sprite: Gen3BattleSprite) -> void: # `AnimThunderboltOrb`
	if is_contest() or get_battler_side(vm.target) == B_SIDE_PLAYER:
		vm.args[1] = -vm.args[1]
	sprite.x = get_battler_sprite_coord(vm.target, COORD_X_2) + vm.args[1]
	sprite.y = get_battler_sprite_coord(vm.target, COORD_Y_PIC_OFFSET) + vm.args[2]
	sprite.data[3] = vm.args[0]
	sprite.data[4] = vm.args[3]
	sprite.data[5] = vm.args[3]
	sprite.callback = anim_thunderbolt_orb_step


func anim_spark_electricity_flashing(sprite: Gen3BattleSprite) -> void: # `AnimSparkElectricityFlashing`
	var battler: int = 0
	sprite.data[0] = vm.args[3]
	if vm.args[7] & 0x8000 != 0:
		battler = vm.target
	else:
		battler = vm.attacker
	if is_contest() or get_battler_side(battler) == B_SIDE_PLAYER:
		vm.args[0] = -vm.args[0]
	sprite.x = get_battler_sprite_coord(battler, COORD_X_2) + vm.args[0]
	sprite.y = get_battler_sprite_coord(battler, COORD_Y_PIC_OFFSET) + vm.args[1]
	sprite.data[4] = vm.args[7] & 0x7FFF
	sprite.data[5] = vm.args[2]
	sprite.data[6] = vm.args[5]
	sprite.data[7] = vm.args[4]
	sprite.tile = (sprite.tile + vm.args[6] * 4) & 0xFFFF
	sprite.callback = anim_spark_electricity_flashing_step
	sprite.callback.call(sprite)


func anim_spark_electricity_flashing_step(sprite: Gen3BattleSprite) -> void: # `AnimSparkElectricityFlashing_Step`
	sprite.x2 = sine(sprite.data[7], sprite.data[5])
	sprite.y2 = cosine(sprite.data[7], sprite.data[5])
	sprite.data[7] = sprite.data[7] + sprite.data[6] & 0xFF
	if sprite.data[4] == 0 or sprite.data[7] % sprite.data[4] == 0:
		sprite.invisible = not sprite.invisible
	sprite.data[0] -= 1
	if sprite.data[0] + 1 <= 0:
		destroy_anim_sprite(sprite)


func anim_electricity(sprite: Gen3BattleSprite) -> void: # `AnimElectricity`
	init_sprite_pos_to_anim_target(sprite, false)
	sprite.tile = (sprite.tile + vm.args[3] * 4) & 0xFFFF
	if vm.args[3] == 1:
		sprite.mirror = Gen3BattleSprite.FLIP_H
	elif vm.args[3] == 2:
		sprite.mirror = Gen3BattleSprite.FLIP_V
	sprite.data[0] = vm.args[2]
	sprite.callback = wait_anim_for_duration
	store_sprite_callback_in_data6(sprite, destroy_anim_sprite)


func anim_task_electric_bolt(task_id: int) -> void: # `AnimTask_ElectricBolt`
	tasks[task_id].data[0] = get_battler_sprite_coord(vm.target, COORD_X) + vm.args[0]
	tasks[task_id].data[1] = get_battler_sprite_coord(vm.target, COORD_Y) + vm.args[1]
	tasks[task_id].data[2] = vm.args[2]
	tasks[task_id].run = anim_task_electric_bolt_step


func anim_task_electric_bolt_step(task_id: int) -> void: # `AnimTask_ElectricBolt_Step`
	var r8: int = 0
	var r2: int = 0
	var r12: int = 0
	var sprite_id: int = 0
	var r7: int = 0
	var sp: int = tasks[task_id].data[2] & 0xFF
	var x: int = tasks[task_id].data[0]
	var y: int = tasks[task_id].data[1]
	if tasks[task_id].data[2] == 0:
		r8 = 0
		r2 = 1
		r12 = 16
	else:
		r12 = 16
		r8 = 8
		r2 = 4
	match tasks[task_id].data[10]:
		0:
			r12 *= 1
			sprite_id = create_sprite(vm.template("gElectricBoltSegmentSpriteTemplate"), x, y + r12, 2)
			r7 += 1
		2:
			r12 *= 2
			r8 = (r8 + r2) & 0xFFFF
			sprite_id = create_sprite(vm.template("gElectricBoltSegmentSpriteTemplate"), x, y + r12, 2)
			r7 += 1
		4:
			r12 *= 3
			r8 = (r8 + r2 * 2) & 0xFFFF
			sprite_id = create_sprite(vm.template("gElectricBoltSegmentSpriteTemplate"), x, y + r12, 2)
			r7 += 1
		6:
			r12 *= 4
			r8 = (r8 + r2 * 3) & 0xFFFF
			sprite_id = create_sprite(vm.template("gElectricBoltSegmentSpriteTemplate"), x, y + r12, 2)
			r7 += 1
		8:
			r12 *= 5
			sprite_id = create_sprite(vm.template("gElectricBoltSegmentSpriteTemplate"), x, y + r12, 2)
			r7 += 1
		10:
			destroy_anim_visual_task(task_id)
			return
	if r7 != 0:
		sprites[sprite_id].tile = (sprites[sprite_id].tile + r8) & 0xFFFF
		sprites[sprite_id].data[0] = sp
		sprites[sprite_id].callback.call(sprites[sprite_id])
	tasks[task_id].data[10] += 1


func anim_electric_bolt_segment(sprite: Gen3BattleSprite) -> void: # `AnimElectricBoltSegment`
	if sprite.data[0] == 0:
		sprite.shape = 2
		sprite.size = 0
	else:
		sprite.shape = 0
		sprite.size = 1
	sprite.data[1] += 1
	if sprite.data[1] == 15:
		stage.destroy_sprite(sprite)


func anim_thunder_wave(sprite: Gen3BattleSprite) -> void: # `AnimThunderWave`
	sprite.x += vm.args[0]
	sprite.y += vm.args[1]
	var sprite_id: int = create_sprite(vm.template("gThunderWaveSpriteTemplate"), sprite.x + 32, sprite.y, sprite.subpriority)
	sprites[sprite_id].tile = (sprites[sprite_id].tile + 8) & 0xFFFF
	vm.visual_tasks += 1
	sprites[sprite_id].callback = anim_thunder_wave_step
	sprite.callback = anim_thunder_wave_step


func anim_thunder_wave_step(sprite: Gen3BattleSprite) -> void: # `AnimThunderWave_Step`
	sprite.data[0] += 1
	if sprite.data[0] == 3:
		sprite.data[0] = 0
		sprite.invisible = not sprite.invisible
	sprite.data[1] += 1
	if sprite.data[1] == 51:
		destroy_anim_sprite(sprite)


func anim_task_electric_charging_particles(task_id: int) -> void: # `AnimTask_ElectricChargingParticles`
	var task: Gen3BattleTask = tasks[task_id]
	if vm.args[0] == ANIM_ATTACKER:
		task.data[14] = get_battler_sprite_coord(vm.attacker, COORD_X_2)
		task.data[15] = get_battler_sprite_coord(vm.attacker, COORD_Y_PIC_OFFSET)
	else:
		task.data[14] = get_battler_sprite_coord(vm.target, COORD_X_2)
		task.data[15] = get_battler_sprite_coord(vm.target, COORD_Y_PIC_OFFSET)
	task.data[6] = vm.args[1]
	task.data[7] = 0
	task.data[8] = 0
	task.data[9] = 0
	task.data[10] = 0
	task.data[11] = vm.args[3]
	task.data[12] = 0
	task.data[13] = vm.args[2]
	task.run = anim_task_electric_charging_particles_step


func anim_task_electric_charging_particles_step(task_id: int) -> void: # `AnimTask_ElectricChargingParticles_Step`
	var task: Gen3BattleTask = tasks[task_id]
	if task.data[6] != 0:
		task.data[12] += 1
		if task.data[12] > task.data[13]:
			task.data[12] = 0
			var sprite_id: int = create_sprite(vm.template("gElectricChargingParticlesSpriteTemplate"), task.data[14], task.data[15], 2)
			if sprite_id != 64:
				var sprite: Gen3BattleSprite = sprites[sprite_id]
				sprite.x += vm.table("sElectricChargingParticleCoordOffsets")[task.data[9]][0]
				sprite.y += vm.table("sElectricChargingParticleCoordOffsets")[task.data[9]][1]
				sprite.data[0] = 40 - task.data[8] * 5
				sprite.data[1] = sprite.x
				sprite.data[2] = task.data[14]
				sprite.data[3] = sprite.y
				sprite.data[4] = task.data[15]
				sprite.data[5] = task_id
				init_anim_linear_translation(sprite)
				store_sprite_callback_in_data6(sprite, anim_electric_charging_particles)
				sprite.callback = run_stored_callback_when_anim_ends
				task.data[9] += 1
				if task.data[9] > 15:
					task.data[9] = 0
				task.data[10] += 1
				if task.data[10] >= task.data[11]:
					task.data[10] = 0
					if task.data[8] <= 5:
						task.data[8] += 1
				task.data[7] += 1
				task.data[6] -= 1
	elif task.data[7] == 0:
		destroy_anim_visual_task(task_id)


func anim_electric_charging_particles_step(sprite: Gen3BattleSprite) -> void: # `AnimElectricChargingParticles_Step`
	if anim_translate_linear(sprite):
		tasks[sprite.data[5]].data[7] -= 1
		stage.destroy_sprite(sprite)


func anim_electric_charging_particles(sprite: Gen3BattleSprite) -> void: # `AnimElectricChargingParticles`
	sprite.start_anim(1)
	sprite.callback = anim_electric_charging_particles_step


func anim_growing_charge_orb(sprite: Gen3BattleSprite) -> void: # `AnimGrowingChargeOrb`
	if vm.args[0] == ANIM_ATTACKER:
		sprite.x = get_battler_sprite_coord(vm.attacker, COORD_X_2)
		sprite.y = get_battler_sprite_coord(vm.attacker, COORD_Y_PIC_OFFSET)
	else:
		sprite.x = get_battler_sprite_coord(vm.target, COORD_X_2)
		sprite.y = get_battler_sprite_coord(vm.target, COORD_Y_PIC_OFFSET)
	store_sprite_callback_in_data6(sprite, destroy_sprite_and_matrix)
	sprite.callback = run_stored_callback_when_affine_anim_ends


func anim_electric_puff(sprite: Gen3BattleSprite) -> void: # `AnimElectricPuff`
	if vm.args[0] == ANIM_ATTACKER:
		sprite.x = get_battler_sprite_coord(vm.attacker, COORD_X_2)
		sprite.y = get_battler_sprite_coord(vm.attacker, COORD_Y_PIC_OFFSET)
	else:
		sprite.x = get_battler_sprite_coord(vm.target, COORD_X_2)
		sprite.y = get_battler_sprite_coord(vm.target, COORD_Y_PIC_OFFSET)
	sprite.x2 = vm.args[1]
	sprite.y2 = vm.args[2]
	store_sprite_callback_in_data6(sprite, destroy_anim_sprite)
	sprite.callback = run_stored_callback_when_anim_ends


func anim_volt_tackle_orb_slide(sprite: Gen3BattleSprite) -> void: # `AnimVoltTackleOrbSlide`
	sprite.start_affine(1)
	sprite.x = get_battler_sprite_coord(vm.attacker, COORD_X_2)
	sprite.y = get_battler_sprite_coord(vm.attacker, COORD_Y_PIC_OFFSET)
	sprite.data[6] = get_anim_battler_sprite_id(ANIM_ATTACKER)
	sprite.data[7] = 16
	if get_battler_side(vm.attacker) == B_SIDE_OPPONENT:
		sprite.data[7] *= -1
	sprite.callback = anim_volt_tackle_orb_slide_step


func anim_volt_tackle_orb_slide_step(sprite: Gen3BattleSprite) -> void: # `AnimVoltTackleOrbSlide_Step`
	match sprite.data[0]:
		0:
			sprite.data[1] += 1
			if sprite.data[1] > 40:
				sprite.data[0] += 1
		1:
			sprite.x += sprite.data[7]
			sprites[sprite.data[6]].x2 += sprite.data[7]
			if sprite.x + 80 & 0xFFFF > 400:
				destroy_sprite_and_matrix(sprite)


func anim_task_volt_tackle_attacker_reappear(task_id: int) -> void: # `AnimTask_VoltTackleAttackerReappear`
	var task: Gen3BattleTask = tasks[task_id]
	match task.data[0]:
		0:
			task.data[15] = get_anim_battler_sprite_id(ANIM_ATTACKER)
			task.data[14] = get_battler_sprite_coord(vm.attacker, COORD_X_2)
			if get_battler_side(vm.attacker) == B_SIDE_PLAYER:
				task.data[14] = -32
				task.data[13] = 2
			else:
				task.data[14] = 32
				task.data[13] = -2
			sprites[task.data[15]].x2 = task.data[14]
			task.data[0] += 1
		1:
			task.data[1] += 1
			if task.data[1] > 1:
				task.data[1] = 0
				sprites[task.data[15]].invisible = not sprites[task.data[15]].invisible
				if task.data[14] != 0:
					task.data[14] += task.data[13]
					sprites[task.data[15]].x2 = task.data[14]
				else:
					task.data[0] += 1
		2:
			task.data[1] += 1
			if task.data[1] > 1:
				task.data[1] = 0
				sprites[task.data[15]].invisible = not sprites[task.data[15]].invisible
				task.data[2] += 1
				if task.data[2] == 8:
					task.data[0] += 1
		3:
			sprites[task.data[15]].invisible = false
			destroy_anim_visual_task(task_id)


func anim_task_volt_tackle_bolt(task_id: int) -> void: # `AnimTask_VoltTackleBolt`
	var task: Gen3BattleTask = tasks[task_id]
	match task.data[0]:
		0:
			task.data[1] = 1 if get_battler_side(vm.attacker) == B_SIDE_PLAYER else -1
			match vm.args[0]:
				0:
					task.data[3] = get_battler_sprite_coord(vm.attacker, COORD_X_2)
					task.data[5] = get_battler_sprite_coord(vm.attacker, COORD_Y_PIC_OFFSET)
					task.data[4] = task.data[1] * 128 + 120
				4:
					task.data[3] = 120 - task.data[1] * 128
					task.data[5] = get_battler_sprite_coord(vm.target, COORD_Y_PIC_OFFSET)
					task.data[4] = get_battler_sprite_coord(vm.target, COORD_X_2) - task.data[1] * 32
				_:
					if vm.args[0] & 1 != 0:
						task.data[3] = 256
						task.data[4] = -16
					else:
						task.data[3] = -16
						task.data[4] = 256
					if task.data[1] == 1:
						task.data[5] = 80 - vm.args[0] * 10
					else:
						task.data[5] = vm.args[0] * 10 + 40
						var temp: int = task.data[3] & 0xFFFF
						task.data[3] = task.data[4]
						task.data[4] = s16(temp)
			if task.data[3] < task.data[4]:
				task.data[1] = 1
				task.data[6] = 0
			else:
				task.data[1] = -1
				task.data[6] = 3
			task.data[0] += 1
		1:
			task.data[2] += 1
			if task.data[2] > 0:
				task.data[2] = 0
				if create_volt_tackle_bolt(task, task_id) or create_volt_tackle_bolt(task, task_id):
					task.data[0] += 1
		2:
			if task.data[7] == 0:
				destroy_anim_visual_task(task_id)


func create_volt_tackle_bolt(task: Gen3BattleTask, task_id: int) -> bool: # `CreateVoltTackleBolt`
	var sprite_id: int = create_sprite(vm.template("gVoltTackleBoltSpriteTemplate"), task.data[3], task.data[5], 35)
	if sprite_id != 64:
		sprites[sprite_id].data[6] = task_id
		sprites[sprite_id].data[7] = 7
		task.data[7] += 1
	task.data[6] += task.data[1]
	if task.data[6] < 0:
		task.data[6] = 3
	if task.data[6] > 3:
		task.data[6] = 0
	task.data[3] += task.data[1] * 16
	if task.data[1] == 1 and task.data[3] >= task.data[4] or task.data[1] == -1 and task.data[3] <= task.data[4]:
		return true
	else:
		return false


func anim_volt_tackle_bolt(sprite: Gen3BattleSprite) -> void: # `AnimVoltTackleBolt`
	sprite.data[0] += 1
	if sprite.data[0] > 12:
		tasks[sprite.data[6]].data[sprite.data[7]] -= 1
		stage.destroy_sprite(sprite)


func anim_growing_shock_wave_orb(sprite: Gen3BattleSprite) -> void: # `AnimGrowingShockWaveOrb`
	match sprite.data[0]:
		0:
			sprite.x = get_battler_sprite_coord(vm.attacker, COORD_X_2)
			sprite.y = get_battler_sprite_coord(vm.attacker, COORD_Y_PIC_OFFSET)
			sprite.start_affine(2)
			sprite.data[0] += 1
		1:
			if sprite.affine.ended:
				destroy_sprite_and_matrix(sprite)


func anim_task_shock_wave_progressing_bolt(task_id: int) -> void: # `AnimTask_ShockWaveProgressingBolt`
	var task: Gen3BattleTask = tasks[task_id]
	match task.data[0]:
		0:
			task.data[6] = get_battler_sprite_coord(vm.attacker, COORD_X_2)
			task.data[7] = get_battler_sprite_coord(vm.attacker, COORD_Y_PIC_OFFSET)
			task.data[8] = 4
			task.data[10] = get_battler_sprite_coord(vm.target, COORD_X_2)
			task.data[9] = (task.data[10] - task.data[6]) / 5
			task.data[4] = 7
			task.data[5] = -1
			task.data[11] = 12
			task.data[12] = battle_anim_adjust_panning(SOUND_PAN_ATTACKER)
			task.data[13] = battle_anim_adjust_panning(SOUND_PAN_TARGET)
			task.data[14] = task.data[12]
			task.data[15] = (task.data[13] - task.data[12]) / 3
			task.data[0] += 1
		1:
			task.data[1] += 1
			if task.data[1] > 0:
				task.data[1] = 0
				if create_shock_wave_bolt_sprite(task, task_id):
					if task.data[2] == 5:
						task.data[0] = 3
					else:
						task.data[0] += 1
			if task.data[11] != 0:
				task.data[11] -= 1
		2:
			if task.data[11] != 0:
				task.data[11] -= 1
			task.data[1] += 1
			if task.data[1] > 4:
				task.data[1] = 0
				if task.data[2] & 1 != 0:
					task.data[7] = 4
					task.data[8] = 68
					task.data[4] = 0
					task.data[5] = 1
				else:
					task.data[7] = 68
					task.data[8] = 4
					task.data[4] = 7
					task.data[5] = -1
				if task.data[11] != 0:
					task.data[0] = 4
				else:
					task.data[0] = 1
		3:
			if task.data[3] == 0:
				destroy_anim_visual_task(task_id)
		4:
			if task.data[11] != 0:
				task.data[11] -= 1
			else:
				task.data[0] = 1


func create_shock_wave_bolt_sprite(task: Gen3BattleTask, task_id: int) -> bool: # `CreateShockWaveBoltSprite`
	var sprite_id: int = create_sprite(vm.template("gShockWaveProgressingBoltSpriteTemplate"), task.data[6], task.data[7], 35)
	if sprite_id != 64:
		sprites[sprite_id].tile = (sprites[sprite_id].tile + task.data[4]) & 0xFFFF
		task.data[4] += task.data[5]
		if task.data[4] < 0:
			task.data[4] = 7
		if task.data[4] > 7:
			task.data[4] = 0
		sprites[sprite_id].data[6] = task_id
		sprites[sprite_id].data[7] = 3
		task.data[3] += 1
	if task.data[4] == 0 and task.data[5] > 0:
		task.data[14] += task.data[15]
		play(SE_M_THUNDERBOLT, task.data[14])
	if task.data[5] < 0 and task.data[7] <= task.data[8] or task.data[5] > 0 and task.data[7] >= task.data[8]:
		task.data[2] += 1
		task.data[6] += task.data[9]
		return true
	else:
		task.data[7] += task.data[5] * 8
		return false


func anim_shock_wave_progressing_bolt(sprite: Gen3BattleSprite) -> void: # `AnimShockWaveProgressingBolt`
	sprite.data[0] += 1
	if sprite.data[0] > 12:
		tasks[sprite.data[6]].data[sprite.data[7]] -= 1
		stage.destroy_sprite(sprite)


func anim_task_shock_wave_lightning(task_id: int) -> void: # `AnimTask_ShockWaveLightning`
	var task: Gen3BattleTask = tasks[task_id]
	match task.data[0]:
		0:
			task.data[15] = get_battler_sprite_coord(vm.target, COORD_Y) + 32
			task.data[14] = task.data[15]
			while task.data[14] > 16:
				task.data[14] -= 32
			task.data[13] = get_battler_sprite_coord(vm.target, COORD_X_2)
			task.data[12] = get_battler_sprite_subpriority(vm.target) - 2
			task.data[0] += 1
		1:
			task.data[1] += 1
			if task.data[1] > 1:
				task.data[1] = 0
				if create_shock_wave_lightning_sprite(task, task_id):
					task.data[0] += 1
		2:
			if task.data[10] == 0:
				destroy_anim_visual_task(task_id)


func create_shock_wave_lightning_sprite(task: Gen3BattleTask, task_id: int) -> bool: # `CreateShockWaveLightningSprite`
	var sprite_id: int = create_sprite(vm.template("gLightningSpriteTemplate"), task.data[13], task.data[14], task.data[12])
	if sprite_id != 64:
		sprites[sprite_id].callback = anim_shock_wave_lightning
		sprites[sprite_id].data[6] = task_id
		sprites[sprite_id].data[7] = 10
		task.data[10] += 1
	if task.data[14] >= task.data[15]:
		return true
	task.data[14] += 32
	return false


func anim_shock_wave_lightning(sprite: Gen3BattleSprite) -> void: # `AnimShockWaveLightning`
	if sprite.anim.ended:
		tasks[sprite.data[6]].data[sprite.data[7]] -= 1
		stage.destroy_sprite(sprite)
