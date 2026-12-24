class_name Gen3AnimNature
extends Gen3AnimMotion # Seeds, spores, petals, roots and things carried off, as `battle_anim_*.c` writes them.

const SE_M_BUBBLE2: int = 125


func anim_move_powder_particle(sprite: Gen3BattleSprite) -> void: # `AnimMovePowderParticle`
	sprite.x += vm.args[0]
	sprite.y += vm.args[1]
	sprite.data[0] = vm.args[2]
	sprite.data[1] = vm.args[3]
	if get_battler_side(vm.attacker) != 0:
		sprite.data[3] = -vm.args[4]
	else:
		sprite.data[3] = vm.args[4]
	sprite.data[4] = vm.args[5]
	sprite.callback = anim_move_powder_particle_step


func anim_move_powder_particle_step(sprite: Gen3BattleSprite) -> void: # `AnimMovePowderParticle_Step`
	if sprite.data[0] > 0:
		sprite.data[0] -= 1
		sprite.y2 = sprite.data[2] >> 8
		sprite.data[2] += sprite.data[1]
		sprite.x2 = sine(sprite.data[5], sprite.data[3])
		sprite.data[5] = sprite.data[5] + sprite.data[4] & 0xFF
	else:
		destroy_anim_sprite(sprite)


func anim_power_absorption_orb(sprite: Gen3BattleSprite) -> void: # `AnimPowerAbsorptionOrb`
	init_sprite_pos_to_anim_attacker(sprite, true)
	sprite.data[0] = vm.args[2]
	sprite.data[2] = get_battler_sprite_coord(vm.attacker, COORD_X_2)
	sprite.data[4] = get_battler_sprite_coord(vm.attacker, COORD_Y_PIC_OFFSET)
	sprite.callback = start_anim_linear_translation
	store_sprite_callback_in_data6(sprite, destroy_sprite_and_matrix)


func anim_solar_beam_big_orb(sprite: Gen3BattleSprite) -> void: # `AnimSolarBeamBigOrb`
	init_sprite_pos_to_anim_attacker(sprite, true)
	sprite.start_anim(vm.args[3])
	sprite.data[0] = vm.args[2]
	sprite.data[2] = get_battler_sprite_coord(vm.target, COORD_X_2)
	sprite.data[4] = get_battler_sprite_coord(vm.target, COORD_Y_PIC_OFFSET)
	sprite.callback = start_anim_linear_translation
	store_sprite_callback_in_data6(sprite, destroy_anim_sprite)


func anim_solar_beam_small_orb(sprite: Gen3BattleSprite) -> void: # `AnimSolarBeamSmallOrb`
	init_sprite_pos_to_anim_attacker(sprite, true)
	sprite.data[0] = vm.args[2]
	sprite.data[1] = sprite.x
	sprite.data[2] = get_battler_sprite_coord(vm.target, COORD_X_2)
	sprite.data[3] = sprite.y
	sprite.data[4] = get_battler_sprite_coord(vm.target, COORD_Y_PIC_OFFSET)
	init_anim_linear_translation(sprite)
	sprite.data[5] = vm.args[3]
	sprite.callback = anim_solar_beam_small_orb_step
	sprite.callback.call(sprite)


func anim_solar_beam_small_orb_step(sprite: Gen3BattleSprite) -> void: # `AnimSolarBeamSmallOrb_Step`
	if anim_translate_linear(sprite):
		stage.destroy_sprite(sprite)
	else:
		if sprite.data[5] > 0x7F:
			sprite.subpriority = get_battler_sprite_subpriority(vm.target) + 1
		else:
			sprite.subpriority = get_battler_sprite_subpriority(vm.target) + 6
		sprite.x2 += sine(sprite.data[5], 5)
		sprite.y2 += cosine(sprite.data[5], 14)
		sprite.data[5] = sprite.data[5] + 15 & 0xFF


func anim_task_create_small_solar_beam_orbs(task_id: int) -> void: # `AnimTask_CreateSmallSolarBeamOrbs`
	tasks[task_id].data[0] -= 1
	if tasks[task_id].data[0] == -1:
		tasks[task_id].data[1] += 1
		tasks[task_id].data[0] = 6
		vm.args[0] = 15
		vm.args[1] = 0
		vm.args[2] = 80
		vm.args[3] = 0
		create_sprite_and_animate(vm.template("gSolarBeamSmallOrbSpriteTemplate"), 0, 0, get_battler_sprite_subpriority(vm.target) + 1 & 0xFF)
	if tasks[task_id].data[1] == 15:
		destroy_anim_visual_task(task_id)


func anim_absorption_orb(sprite: Gen3BattleSprite) -> void: # `AnimAbsorptionOrb`
	init_sprite_pos_to_anim_target(sprite, true)
	sprite.data[0] = vm.args[3]
	sprite.data[2] = get_battler_sprite_coord(vm.attacker, COORD_X_2)
	sprite.data[4] = get_battler_sprite_coord(vm.attacker, COORD_Y_PIC_OFFSET)
	sprite.data[5] = vm.args[2]
	init_anim_arc_translation(sprite)
	sprite.callback = anim_absorption_orb_step


func anim_absorption_orb_step(sprite: Gen3BattleSprite) -> void: # `AnimAbsorptionOrb_Step`
	if translate_anim_horizontal_arc(sprite):
		destroy_anim_sprite(sprite)


func anim_hyper_beam_orb(sprite: Gen3BattleSprite) -> void: # `AnimHyperBeamOrb`
	var anim_num: int = random()
	sprite.start_anim(anim_num % 8)
	sprite.x = get_battler_sprite_coord(vm.attacker, COORD_X_2)
	sprite.y = get_battler_sprite_coord(vm.attacker, COORD_Y_PIC_OFFSET)
	if get_battler_side(vm.attacker) != B_SIDE_PLAYER:
		sprite.x -= 20
	else:
		sprite.x += 20
	var speed: int = random()
	sprite.data[0] = s16((speed & 31) + 64)
	sprite.data[1] = sprite.x
	sprite.data[2] = get_battler_sprite_coord(vm.target, COORD_X_2)
	sprite.data[3] = sprite.y
	sprite.data[4] = get_battler_sprite_coord(vm.target, COORD_Y_PIC_OFFSET)
	init_anim_fast_linear_translation_with_speed(sprite)
	sprite.data[5] = random() & 0xFF
	sprite.data[6] = sprite.subpriority
	sprite.callback = anim_hyper_beam_orb_step
	sprite.callback.call(sprite)


func anim_hyper_beam_orb_step(sprite: Gen3BattleSprite) -> void: # `AnimHyperBeamOrb_Step`
	if anim_fast_translate_linear(sprite):
		destroy_anim_sprite(sprite)
	else:
		sprite.y2 += cosine(sprite.data[5], 12)
		if sprite.data[5] < 0x7F:
			sprite.subpriority = sprite.data[6]
		else:
			sprite.subpriority = sprite.data[6] + 1
		sprite.data[5] += 24
		sprite.data[5] &= 0xFF


func anim_leech_seed(sprite: Gen3BattleSprite) -> void: # `AnimLeechSeed`
	init_sprite_pos_to_anim_attacker(sprite, true)
	if get_battler_side(vm.attacker) != B_SIDE_PLAYER:
		vm.args[2] = -vm.args[2]
	sprite.data[0] = vm.args[4]
	sprite.data[2] = get_battler_sprite_coord(vm.target, COORD_X) + vm.args[2]
	sprite.data[4] = get_battler_sprite_coord(vm.target, COORD_Y) + vm.args[3]
	sprite.data[5] = vm.args[5]
	init_anim_arc_translation(sprite)
	sprite.callback = anim_leech_seed_step


func anim_leech_seed_step(sprite: Gen3BattleSprite) -> void: # `AnimLeechSeed_Step`
	if translate_anim_horizontal_arc(sprite):
		sprite.invisible = true
		sprite.data[0] = 10
		sprite.callback = wait_anim_for_duration
		store_sprite_callback_in_data6(sprite, anim_leech_seed_sprouts)


func anim_leech_seed_sprouts(sprite: Gen3BattleSprite) -> void: # `AnimLeechSeedSprouts`
	sprite.invisible = false
	sprite.start_anim(1)
	sprite.data[0] = 60
	sprite.callback = wait_anim_for_duration
	store_sprite_callback_in_data6(sprite, destroy_anim_sprite)


func anim_spore_particle(sprite: Gen3BattleSprite) -> void: # `AnimSporeParticle`
	init_sprite_pos_to_anim_target(sprite, true)
	sprite.start_anim(vm.args[4])
	if vm.args[4] == 1:
		sprite.blend = ST_OAM_OBJ_BLEND
	sprite.data[0] = vm.args[3]
	sprite.data[1] = vm.args[2]
	sprite.callback = anim_spore_particle_step
	sprite.callback.call(sprite)


func anim_spore_particle_step(sprite: Gen3BattleSprite) -> void: # `AnimSporeParticle_Step`
	sprite.x2 = sine(sprite.data[1], 32)
	sprite.data[2] += 24
	sprite.y2 = cosine(sprite.data[1], -3) + (sprite.data[2] >> 8)
	if sprite.data[1] - 0x40 & 0xFFFF < 0x80:
		sprite.priority = get_battler_sprite_bg_priority(vm.target)
	else:
		var priority: int = get_battler_sprite_bg_priority(vm.target) + 1 & 0xFF
		if priority > 3:
			priority = 3
		sprite.priority = priority
	sprite.data[1] += 2
	sprite.data[1] &= 0xFF
	sprite.data[0] -= 1
	if sprite.data[0] == -1:
		destroy_anim_sprite(sprite)


func anim_task_spore_double_battle(task_id: int) -> void: # `AnimTask_SporeDoubleBattle`
	if not is_double_battle():
		destroy_anim_visual_task(task_id)
	else:
		if get_battler_sprite_bg_priority_rank(vm.target) == 1:
			set_anim_bg_attribute(2, BG_ANIM_PRIORITY, 3)
		else:
			set_anim_bg_attribute(1, BG_ANIM_PRIORITY, 1)
		destroy_anim_visual_task(task_id)


func anim_petal_dance_big_flower(sprite: Gen3BattleSprite) -> void: # `AnimPetalDanceBigFlower`
	init_sprite_pos_to_anim_attacker(sprite, false)
	sprite.data[0] = vm.args[3]
	sprite.data[1] = sprite.x
	sprite.data[2] = sprite.x
	sprite.data[3] = sprite.y
	sprite.data[4] = get_battler_sprite_coord(vm.attacker, COORD_Y_PIC_OFFSET) + vm.args[2]
	init_anim_linear_translation(sprite)
	sprite.data[5] = 0x40
	sprite.callback = anim_petal_dance_big_flower_step
	sprite.callback.call(sprite)


func anim_petal_dance_big_flower_step(sprite: Gen3BattleSprite) -> void: # `AnimPetalDanceBigFlower_Step`
	if not anim_translate_linear(sprite):
		sprite.x2 += sine(sprite.data[5], 32)
		sprite.y2 += cosine(sprite.data[5], -5)
		if sprite.data[5] - 0x40 & 0xFFFF < 0x80:
			sprite.subpriority = get_battler_sprite_subpriority(vm.attacker) - 1
		else:
			sprite.subpriority = get_battler_sprite_subpriority(vm.attacker) + 1
		sprite.data[5] = sprite.data[5] + 5 & 0xFF
	else:
		destroy_anim_sprite(sprite)


func anim_petal_dance_small_flower(sprite: Gen3BattleSprite) -> void: # `AnimPetalDanceSmallFlower`
	init_sprite_pos_to_anim_attacker(sprite, true)
	sprite.data[0] = vm.args[3]
	sprite.data[1] = sprite.x
	sprite.data[2] = sprite.x
	sprite.data[3] = sprite.y
	sprite.data[4] = get_battler_sprite_coord(vm.attacker, COORD_Y_PIC_OFFSET) + vm.args[2]
	init_anim_linear_translation(sprite)
	sprite.data[5] = 0x40
	sprite.callback = anim_petal_dance_small_flower_step
	sprite.callback.call(sprite)


func anim_petal_dance_small_flower_step(sprite: Gen3BattleSprite) -> void: # `AnimPetalDanceSmallFlower_Step`
	if not anim_translate_linear(sprite):
		sprite.x2 += sine(sprite.data[5], 8)
		if sprite.data[5] - 59 & 0xFFFF < 5 or sprite.data[5] - 187 & 0xFFFF < 5:
			sprite.mirror ^= Gen3BattleSprite.FLIP_H
		sprite.data[5] += 5
		sprite.data[5] &= 0xFF
	else:
		destroy_anim_sprite(sprite)


func anim_razor_leaf_particle(sprite: Gen3BattleSprite) -> void: # `AnimRazorLeafParticle`
	sprite.x = get_battler_sprite_coord(vm.attacker, COORD_X_2)
	sprite.y = get_battler_sprite_coord(vm.attacker, COORD_Y_PIC_OFFSET)
	sprite.data[0] = vm.args[0]
	sprite.data[1] = vm.args[1]
	sprite.data[2] = vm.args[2]
	sprite.callback = anim_razor_leaf_particle_step1


func anim_razor_leaf_particle_step1(sprite: Gen3BattleSprite) -> void: # `AnimRazorLeafParticle_Step1`
	if sprite.data[2] == 0:
		if sprite.data[1] & 1 != 0:
			sprite.data[0] = 0x80
			sprite.data[1] = 0
			sprite.data[2] = 0
		else:
			sprite.data[0] = 0
			sprite.data[1] = 0
			sprite.data[2] = 0
		sprite.callback = anim_razor_leaf_particle_step2
	else:
		sprite.data[2] -= 1
		sprite.x += sprite.data[0]
		sprite.y += sprite.data[1]


func anim_razor_leaf_particle_step2(sprite: Gen3BattleSprite) -> void: # `AnimRazorLeafParticle_Step2`
	if get_battler_side(vm.attacker) != 0:
		sprite.x2 = -sine(sprite.data[0], 25)
	else:
		sprite.x2 = sine(sprite.data[0], 25)
	sprite.data[0] += 2
	sprite.data[0] &= 0xFF
	sprite.data[1] += 1
	if sprite.data[1] & 1 == 0:
		sprite.y2 += 1
	if sprite.data[1] > 80:
		destroy_anim_sprite(sprite)


func anim_translate_linear_single_sine_wave(sprite: Gen3BattleSprite) -> void: # `AnimTranslateLinearSingleSineWave`
	init_sprite_pos_to_anim_attacker(sprite, true)
	if get_battler_side(vm.attacker) != B_SIDE_PLAYER:
		vm.args[2] = -vm.args[2]
	sprite.data[0] = vm.args[4]
	if vm.args[6] == 0:
		sprite.data[2] = get_battler_sprite_coord(vm.target, COORD_X_2) + vm.args[2]
		sprite.data[4] = get_battler_sprite_coord(vm.target, COORD_Y_PIC_OFFSET) + vm.args[3]
	else:
		var found: Vector2i = set_average_battler_positions(vm.target, 1)
		sprite.data[2] = found.x
		sprite.data[4] = found.y
		sprite.data[2] += vm.args[2]
		sprite.data[4] += vm.args[3]
	sprite.data[5] = vm.args[5]
	init_anim_arc_translation(sprite)
	if get_battler_side(vm.attacker) == get_battler_side(vm.target):
		sprite.data[0] = 1
	else:
		sprite.data[0] = 0
	sprite.callback = anim_translate_linear_single_sine_wave_step


func anim_translate_linear_single_sine_wave_step(sprite: Gen3BattleSprite) -> void: # `AnimTranslateLinearSingleSineWave_Step`
	var destroy: bool = false
	var a: int = sprite.data[0]
	var b: int = sprite.data[7]
	sprite.data[0] = 1
	translate_anim_horizontal_arc(sprite)
	var r0: int = sprite.data[7]
	sprite.data[0] = a
	if b > 200 and r0 < 56 and sprite.affine_param == 0:
		sprite.affine_param += 1
	if sprite.affine_param != 0 and sprite.data[0] != 0:
		sprite.invisible = not sprite.invisible
		sprite.affine_param += 1
		if sprite.affine_param == 30:
			destroy = true
	if sprite.x + sprite.x2 > 0x100 or sprite.x + sprite.x2 < -16 or sprite.y + sprite.y2 > 160 or sprite.y + sprite.y2 < -16:
		destroy = true
	if destroy:
		destroy_anim_sprite(sprite)


func anim_move_twister_particle(sprite: Gen3BattleSprite) -> void: # `AnimMoveTwisterParticle`
	if is_double_battle():
		var found: Vector2i = set_average_battler_positions(vm.target, 1)
		sprite.x = found.x
		sprite.y = found.y
	sprite.y += 32
	sprite.data[0] = vm.args[0]
	sprite.data[1] = vm.args[1]
	sprite.data[2] = vm.args[2]
	sprite.data[3] = vm.args[3]
	sprite.data[4] = vm.args[4]
	sprite.callback = anim_move_twister_particle_step


func anim_move_twister_particle_step(sprite: Gen3BattleSprite) -> void: # `AnimMoveTwisterParticle_Step`
	if sprite.data[1] == 0xFF:
		sprite.y -= 2
	elif sprite.data[1] > 0:
		sprite.y -= 2
		sprite.data[1] -= 2
	sprite.data[5] += sprite.data[2]
	if sprite.data[0] < sprite.data[4]:
		sprite.data[5] += sprite.data[2]
	sprite.data[5] &= 0xFF
	sprite.x2 = cosine(sprite.data[5], sprite.data[3])
	sprite.y2 = sine(sprite.data[5], 5)
	if sprite.data[5] < 0x80:
		sprite.priority = get_battler_sprite_bg_priority(vm.target) - 1
	else:
		sprite.priority = get_battler_sprite_bg_priority(vm.target) + 1
	sprite.data[0] -= 1
	if sprite.data[0] == 0:
		destroy_anim_sprite(sprite)


func anim_constrict_binding(sprite: Gen3BattleSprite) -> void: # `AnimConstrictBinding`
	init_sprite_pos_to_anim_target(sprite, false)
	sprite.affine.paused = true
	sprite.start_affine(vm.args[2])
	sprite.data[6] = vm.args[2]
	sprite.data[7] = vm.args[3]
	sprite.callback = anim_constrict_binding_step1


func anim_constrict_binding_step1(sprite: Gen3BattleSprite) -> void: # `AnimConstrictBinding_Step1`
	var sprite_id: int = 0
	if vm.args[7] & 0xFFFF == 0xFFFF:
		sprite.affine.paused = false
		sprite_id = get_anim_battler_sprite_id(ANIM_TARGET)
		sprite.data[0] = 0x100
		sprite.callback = anim_constrict_binding_step2


func anim_constrict_binding_step2(sprite: Gen3BattleSprite) -> void: # `AnimConstrictBinding_Step2`
	var sprite_id: int = get_anim_battler_sprite_id(ANIM_TARGET)
	if sprite.data[2] == 0:
		sprite.data[0] += 11
	else:
		sprite.data[0] -= 11
	sprite.data[1] += 1
	if sprite.data[1] == 6:
		sprite.data[1] = 0
		sprite.data[2] ^= 1
	if sprite.affine.ended:
		sprite.data[7] -= 1
		if sprite.data[7] > 0:
			sprite.start_affine(sprite.data[6])
		else:
			destroy_anim_sprite(sprite)


func anim_task_shrink_target_copy(task_id: int) -> void: # `AnimTask_ShrinkTargetCopy`
	var sprite_id: int = get_anim_battler_sprite_id(ANIM_TARGET)
	if sprites[sprite_id].invisible:
		destroy_anim_visual_task(task_id)
	else:
		prepare_battler_sprite_for_rot_scale(sprite_id, ST_OAM_OBJ_BLEND)
		tasks[task_id].data[14] = sprites[sprite_id].priority
		sprites[sprite_id].priority = get_battler_sprite_bg_priority(vm.target)
		sprite_id = get_anim_battler_sprite_id(ANIM_DEF_PARTNER)
		tasks[task_id].data[15] = sprites[sprite_id].priority
		sprites[sprite_id].priority = get_battler_sprite_bg_priority(vm.target ^ 2)
		tasks[task_id].data[0] = vm.args[0]
		tasks[task_id].data[1] = vm.args[1]
		tasks[task_id].data[11] = 0x100
		tasks[task_id].run = anim_task_duplicate_and_shrink_to_pos_step1


func anim_task_duplicate_and_shrink_to_pos_step1(task_id: int) -> void: # `AnimTask_DuplicateAndShrinkToPos_Step1`
	var sprite_id: int = get_anim_battler_sprite_id(ANIM_TARGET)
	tasks[task_id].data[10] += tasks[task_id].data[0]
	sprites[sprite_id].x2 = tasks[task_id].data[10] >> 8
	if get_battler_side(vm.target) != B_SIDE_PLAYER:
		sprites[sprite_id].x2 = -sprites[sprite_id].x2
	tasks[task_id].data[11] += 16
	set_sprite_rot_scale(sprite_id, tasks[task_id].data[11], tasks[task_id].data[11], 0)
	set_battler_sprite_y_offset_from_y_scale(sprite_id)
	tasks[task_id].data[1] -= 1
	if tasks[task_id].data[1] == 0:
		tasks[task_id].data[0] = 0
		tasks[task_id].run = anim_task_duplicate_and_shrink_to_pos_step2


func anim_task_duplicate_and_shrink_to_pos_step2(task_id: int) -> void: # `AnimTask_DuplicateAndShrinkToPos_Step2`
	if vm.args[7] & 0xFFFF == 0xFFFF:
		if tasks[task_id].data[0] == 0:
			var sprite_id: int = get_anim_battler_sprite_id(ANIM_TARGET)
			reset_sprite_rot_scale(sprite_id)
			sprites[sprite_id].x2 = 0
			sprites[sprite_id].y2 = 0
			sprites[sprite_id].priority = tasks[task_id].data[14]
			sprite_id = get_anim_battler_sprite_id(ANIM_DEF_PARTNER)
			sprites[sprite_id].priority = tasks[task_id].data[15]
			tasks[task_id].data[0] += 1
			return
	elif tasks[task_id].data[0] == 0:
		return
	tasks[task_id].data[0] += 1
	if tasks[task_id].data[0] == 3:
		destroy_anim_visual_task(task_id)


func anim_mimic_orb(sprite: Gen3BattleSprite) -> void: # `AnimMimicOrb`
	match sprite.data[0]:
		0:
			if get_battler_side(vm.target) == B_SIDE_PLAYER:
				vm.args[0] *= -1
			sprite.x = get_battler_sprite_coord(vm.target, COORD_X) + vm.args[0]
			sprite.y = get_battler_sprite_coord(vm.target, COORD_Y) + vm.args[1]
			sprite.invisible = true
			sprite.data[0] += 1
		1:
			sprite.invisible = false
			if sprite.affine.ended:
				sprite.affine.change(1)
				sprite.data[0] = 25
				sprite.data[2] = get_battler_sprite_coord(vm.attacker, COORD_X_2)
				sprite.data[4] = get_battler_sprite_coord(vm.attacker, COORD_Y_PIC_OFFSET)
				sprite.callback = init_and_run_anim_fast_linear_translation
				store_sprite_callback_in_data6(sprite, destroy_anim_sprite)


func anim_ingrain_root(sprite: Gen3BattleSprite) -> void: # `AnimIngrainRoot`
	if sprite.data[0] == 0:
		sprite.x = get_battler_sprite_coord(vm.attacker, COORD_X_2)
		sprite.y = get_battler_sprite_coord(vm.attacker, COORD_Y)
		sprite.x2 = vm.args[0]
		sprite.y2 = vm.args[1]
		sprite.subpriority = vm.args[2] + 30
		sprite.start_anim(vm.args[3])
		sprite.data[2] = vm.args[4]
		sprite.data[0] += 1
		if sprite.y + sprite.y2 > 120:
			sprite.y += sprite.y2 + sprite.y - 120
	sprite.callback = anim_root_flicker_out


func anim_frenzy_plant_root(sprite: Gen3BattleSprite) -> void: # `AnimFrenzyPlantRoot`
	var attacker_x: int = get_battler_sprite_coord(vm.attacker, COORD_X_2)
	var attacker_y: int = get_battler_sprite_coord(vm.attacker, COORD_Y_PIC_OFFSET)
	var target_x: int = get_battler_sprite_coord(vm.target, COORD_X_2)
	var target_y: int = get_battler_sprite_coord(vm.target, COORD_Y_PIC_OFFSET)
	target_x -= attacker_x
	target_y -= attacker_y
	sprite.x = attacker_x + target_x * vm.args[0] / 100
	sprite.y = attacker_y + target_y * vm.args[0] / 100
	sprite.x2 = vm.args[1]
	sprite.y2 = vm.args[2]
	sprite.subpriority = vm.args[3] + 30
	sprite.start_anim(vm.args[4])
	sprite.data[2] = vm.args[5]
	sprite.callback = anim_root_flicker_out


func anim_root_flicker_out(sprite: Gen3BattleSprite) -> void: # `AnimRootFlickerOut`
	sprite.data[0] += 1
	if sprite.data[0] > sprite.data[2] - 10:
		sprite.invisible = sprite.data[0] % 2 != 0
	if sprite.data[0] > sprite.data[2]:
		destroy_anim_sprite(sprite)


func anim_ingrain_orb(sprite: Gen3BattleSprite) -> void: # `AnimIngrainOrb`
	if sprite.data[0] == 0:
		sprite.x = get_battler_sprite_coord(vm.attacker, COORD_X_2) + vm.args[0]
		sprite.y = get_battler_sprite_coord(vm.attacker, COORD_Y) + vm.args[1]
		sprite.data[1] = vm.args[2]
		sprite.data[2] = vm.args[3]
		sprite.data[3] = vm.args[4]
	sprite.data[0] += 1
	sprite.x2 = sprite.data[1] * sprite.data[0]
	sprite.y2 = sine(sprite.data[0] * 20 & 0xFF, sprite.data[2])
	if sprite.data[0] > sprite.data[3]:
		destroy_anim_sprite(sprite)


func init_item_bag_data(sprite: Gen3BattleSprite, c: int) -> void: # `InitItemBagData`
	var a: int = sprite.x << 8 | sprite.y
	var b: int = sprite.data[6] << 8 | sprite.data[7]
	c <<= 8
	sprite.data[5] = a
	sprite.data[6] = b
	sprite.data[7] = c


func move_along_linear_path(sprite: Gen3BattleSprite) -> bool: # `moveAlongLinearPath`
	var x_start_pos: int = sprite.data[5] >> 8 & 0xFF
	var y_start_pos: int = sprite.data[5] & 0xFF
	var x_end_pos: int = sprite.data[6] >> 8 & 0xFF
	var y_end_pos: int = sprite.data[6] & 0xFF
	var total_time: int = sprite.data[7] >> 8
	var current_time: int = sprite.data[7] & 0xFF
	if x_end_pos == 0:
		x_end_pos = -32
	elif x_end_pos == 255:
		x_end_pos = 272
	var y_end_pos_2: int = s16(y_end_pos - y_start_pos)
	var r0: int = s16(x_end_pos - x_start_pos)
	var var1: int = r0 * current_time / total_time
	var vax_end_pos: int = y_end_pos_2 * current_time / total_time
	sprite.x = s16(var1 + x_start_pos)
	sprite.y = s16(vax_end_pos + y_start_pos)
	current_time += 1
	if current_time == total_time:
		return true
	sprite.data[7] = total_time << 8 | current_time
	return false


func anim_item_steal_step2(sprite: Gen3BattleSprite) -> void: # `AnimItemSteal_Step2`
	if sprite.data[0] == 10:
		sprite.start_affine(1)
	sprite.data[0] += 1
	if sprite.data[0] > 50:
		destroy_anim_sprite(sprite)


func anim_item_steal_step1(sprite: Gen3BattleSprite) -> void: # `AnimItemSteal_Step1`
	sprite.data[0] += sprite.data[3] * 128 / sprite.data[4]
	if sprite.data[0] >= 128:
		sprite.data[1] += 1
		sprite.data[0] = 0
	sprite.y2 = sine(sprite.data[0] + 128, 30 - sprite.data[1] * 8)
	if move_along_linear_path(sprite):
		sprite.y2 = 0
		sprite.data[0] = 0
		sprite.callback = anim_item_steal_step2


func anim_present(sprite: Gen3BattleSprite) -> void: # `AnimPresent`
	init_sprite_pos_to_anim_attacker(sprite, false)
	var target_x: int = get_battler_sprite_coord(vm.target, COORD_X)
	var target_y: int = get_battler_sprite_coord(vm.target, COORD_Y)
	if vm.attacker ^ 2 == vm.target:
		sprite.data[6] = target_x
		sprite.data[7] = target_y + 10
		init_item_bag_data(sprite, 60)
		sprite.data[3] = 1
	else:
		sprite.data[6] = target_x
		sprite.data[7] = target_y + 10
		init_item_bag_data(sprite, 60)
		sprite.data[3] = 3
	sprite.data[4] = 60
	sprite.callback = anim_item_steal_step1


func anim_knock_off_opponents_item(sprite: Gen3BattleSprite) -> void: # `AnimKnockOffOpponentsItem`
	sprite.data[0] += sprite.data[3] * 128 / sprite.data[4]
	if sprite.data[0] > 0x7F:
		sprite.data[1] += 1
		sprite.data[0] = 0
	sprite.y2 = sine(sprite.data[0] + 0x80, 30 - sprite.data[1] * 8)
	if move_along_linear_path(sprite):
		sprite.y2 = 0
		sprite.data[0] = 0
		destroy_anim_sprite(sprite)


func anim_knock_off_item(sprite: Gen3BattleSprite) -> void: # `AnimKnockOffItem`
	var target_y: int = get_battler_sprite_coord(vm.target, COORD_Y)
	if get_battler_side(vm.target) == B_SIDE_PLAYER:
		sprite.data[6] = 0
		sprite.data[7] = target_y + 10
		init_item_bag_data(sprite, 40)
		sprite.data[3] = 3
		sprite.data[4] = 60
		sprite.callback = anim_item_steal_step1
	else:
		sprite.data[6] = 0 if is_contest() else 255
		sprite.data[7] = target_y + 10
		init_item_bag_data(sprite, 40)
		sprite.data[3] = 3
		sprite.data[4] = 60
		sprite.callback = anim_knock_off_opponents_item


func anim_present_heal_particle(sprite: Gen3BattleSprite) -> void: # `AnimPresentHealParticle`
	if sprite.data[0] == 0:
		init_sprite_pos_to_anim_target(sprite, false)
		sprite.data[1] = vm.args[2]
	sprite.data[0] += 1
	sprite.y2 = sprite.data[1] * sprite.data[0]
	if sprite.anim.ended:
		destroy_anim_sprite(sprite)


func anim_item_steal(sprite: Gen3BattleSprite) -> void: # `AnimItemSteal`
	init_sprite_pos_to_anim_target(sprite, false)
	var attacker_x: int = get_battler_sprite_coord(vm.attacker, COORD_X)
	var attacker_y: int = get_battler_sprite_coord(vm.attacker, COORD_Y)
	if vm.target ^ 2 == vm.attacker:
		sprite.data[6] = attacker_x
		sprite.data[7] = attacker_y + 10
		init_item_bag_data(sprite, 60)
		sprite.data[3] = 1
	else:
		sprite.data[6] = attacker_x
		sprite.data[7] = attacker_y + 10
		init_item_bag_data(sprite, 60)
		sprite.data[3] = 3
	sprite.data[4] = 60
	sprite.callback = anim_item_steal_step3


func anim_item_steal_step3(sprite: Gen3BattleSprite) -> void: # `AnimItemSteal_Step3`
	sprite.data[0] += sprite.data[3] * 128 / sprite.data[4]
	if sprite.data[0] > 127:
		sprite.data[1] += 1
		sprite.data[0] = 0
	sprite.y2 = sine(sprite.data[0] + 0x80, 30 - sprite.data[1] * 8)
	if sprite.y2 == 0:
		play(SE_M_BUBBLE2, battle_anim_adjust_panning(SOUND_PAN_TARGET))
	if move_along_linear_path(sprite):
		sprite.y2 = 0
		sprite.data[0] = 0
		sprite.callback = anim_item_steal_step2
		play(SE_M_BUBBLE2, battle_anim_adjust_panning(SOUND_PAN_ATTACKER))


func anim_trick_bag(sprite: Gen3BattleSprite) -> void: # `AnimTrickBag`
	if sprite.data[0] == 0:
		sprite.data[1] = vm.args[1] if not is_contest() else (vm.args[1] - 32) % 256
		sprite.x = 120 if not is_contest() else 70
		sprite.y = vm.args[0]
		sprite.data[2] = vm.args[0]
		sprite.data[4] = 20
		sprite.x2 = cosine(sprite.data[1], 60)
		sprite.y2 = sine(sprite.data[1], 20)
		sprite.callback = anim_trick_bag_step1
		if sprite.data[1] > 0 and sprite.data[1] < 192:
			sprite.subpriority = 31
		else:
			sprite.subpriority = 29


func anim_trick_bag_step1(sprite: Gen3BattleSprite) -> void: # `AnimTrickBag_Step1`
	match sprite.data[3]:
		0:
			if sprite.data[2] > 78:
				sprite.data[3] = 1
				sprite.start_affine(1)
			else:
				sprite.data[2] += sprite.data[4] / 10
				sprite.data[4] += 3
				sprite.y = sprite.data[2]
		1:
			if sprite.data[3] != 0 and sprite.affine.ended:
				sprite.data[0] = 0
				sprite.data[2] = 0
				sprite.callback = anim_trick_bag_step2


func anim_trick_bag_step2(sprite: Gen3BattleSprite) -> void: # `AnimTrickBag_Step2`
	if sprite.data[2] == vm.table("gTrickBagCoordinates")[sprite.data[0]][1]:
		if vm.table("gTrickBagCoordinates")[sprite.data[0]][2] == 127:
			sprite.data[0] = 0
			sprite.callback = anim_trick_bag_step3
		sprite.data[2] = 0
		sprite.data[0] += 1
	else:
		sprite.data[2] += 1
		sprite.data[1] = vm.table("gTrickBagCoordinates")[sprite.data[0]][0] * vm.table("gTrickBagCoordinates")[sprite.data[0]][2] + sprite.data[1] & 0xFF
		if not is_contest():
			sprite.subpriority = 31 if sprite.data[1] - 1 & 0xFFFF < 191 else 29
		sprite.x2 = cosine(sprite.data[1], 60)
		sprite.y2 = sine(sprite.data[1], 20)


func anim_trick_bag_step3(sprite: Gen3BattleSprite) -> void: # `AnimTrickBag_Step3`
	if sprite.data[0] > 20:
		destroy_anim_sprite(sprite)
	sprite.invisible = sprite.data[0] % 2 != 0
	sprite.data[0] += 1
