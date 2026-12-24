class_name Gen3AnimImpact
extends Gen3AnimMotion # Hits, fighting moves and the smokescreen, as `battle_anim_*.c` writes them.

const SMOKESCREEN: int = 55019 # `TAG_SMOKESCREEN`.


func anim_slide_hand_or_foot_to_target(sprite: Gen3BattleSprite) -> void: # `AnimSlideHandOrFootToTarget`
	if vm.args[7] == 1 and get_battler_side(vm.attacker) != B_SIDE_PLAYER:
		vm.args[1] = -vm.args[1]
		vm.args[3] = -vm.args[3]
	sprite.start_anim(vm.args[6])
	vm.args[6] = 0
	anim_travel_diagonally(sprite)


func anim_jump_kick(sprite: Gen3BattleSprite) -> void: # `AnimJumpKick`
	if is_contest():
		vm.args[1] = -vm.args[1]
		vm.args[3] = -vm.args[3]
	anim_slide_hand_or_foot_to_target(sprite)


func anim_basic_fist_or_foot(sprite: Gen3BattleSprite) -> void: # `AnimBasicFistOrFoot`
	sprite.start_anim(vm.args[4])
	if vm.args[3] == 0:
		init_sprite_pos_to_anim_attacker(sprite, true)
	else:
		init_sprite_pos_to_anim_target(sprite, true)
	sprite.data[0] = vm.args[2]
	sprite.callback = wait_anim_for_duration
	store_sprite_callback_in_data6(sprite, destroy_anim_sprite)


func anim_fist_or_foot_random_pos(sprite: Gen3BattleSprite) -> void: # `AnimFistOrFootRandomPos`
	var battler: int = 0
	if vm.args[0] == 0:
		battler = vm.attacker
	else:
		battler = vm.target
	if vm.args[2] < 0:
		vm.args[2] = random() % 5
	sprite.start_anim(vm.args[2])
	sprite.x = get_battler_sprite_coord(battler, COORD_X_2)
	sprite.y = get_battler_sprite_coord(battler, COORD_Y_PIC_OFFSET)
	var x_mod: int = get_battler_sprite_coord_attr(battler, COORD_ATTR_WIDTH) / 2
	var y_mod: int = get_battler_sprite_coord_attr(battler, COORD_ATTR_HEIGHT) / 4
	var x: int = random() % x_mod
	var y: int = random() % y_mod
	if random() & 1 != 0:
		x *= -1
	if random() & 1 != 0:
		y *= -1
	if battler & 1 == B_SIDE_PLAYER:
		y -= 16
	sprite.x += x
	sprite.y += y
	sprite.data[0] = vm.args[1]
	sprite.data[7] = create_sprite(vm.template("gBasicHitSplatSpriteTemplate"), sprite.x, sprite.y, sprite.subpriority + 1 & 0xFF)
	if sprite.data[7] != 64:
		sprites[sprite.data[7]].start_affine(0)
		sprites[sprite.data[7]].callback = Callable()
	sprite.callback = anim_fist_or_foot_random_pos_step


func anim_fist_or_foot_random_pos_step(sprite: Gen3BattleSprite) -> void: # `AnimFistOrFootRandomPos_Step`
	if sprite.data[0] == 0:
		if sprite.data[7] != 64:
			stage.destroy_sprite(sprites[sprite.data[7]])
		destroy_anim_sprite(sprite)
	else:
		sprite.data[0] -= 1


func anim_cross_chop_hand(sprite: Gen3BattleSprite) -> void: # `AnimCrossChopHand`
	init_sprite_pos_to_anim_target(sprite, true)
	sprite.data[0] = 30
	if vm.args[2] == 0:
		sprite.data[2] = sprite.x - 20
	else:
		sprite.data[2] = sprite.x + 20
		sprite.h_flip = true
	sprite.data[4] = sprite.y - 20
	sprite.callback = start_anim_linear_translation
	store_sprite_callback_in_data6(sprite, anim_cross_chop_hand_step)


func anim_cross_chop_hand_step(sprite: Gen3BattleSprite) -> void: # `AnimCrossChopHand_Step`
	sprite.data[5] += 1
	if sprite.data[5] == 11:
		sprite.data[2] = sprite.x - sprite.x2
		sprite.data[4] = sprite.y - sprite.y2
		sprite.data[0] = 8
		sprite.x += sprite.x2
		sprite.y += sprite.y2
		sprite.y2 = 0
		sprite.x2 = 0
		sprite.callback = start_anim_linear_translation
		store_sprite_callback_in_data6(sprite, destroy_anim_sprite)


func anim_sliding_kick(sprite: Gen3BattleSprite) -> void: # `AnimSlidingKick`
	if vm.attacker ^ 2 == vm.target and get_battler_position(vm.target) < B_POSITION_PLAYER_RIGHT:
		vm.args[0] *= -1
	init_sprite_pos_to_anim_target(sprite, true)
	if get_battler_side(vm.attacker) != B_SIDE_PLAYER:
		vm.args[2] = -vm.args[2]
	sprite.data[0] = vm.args[3]
	sprite.data[1] = sprite.x
	sprite.data[2] = sprite.x + vm.args[2]
	sprite.data[3] = sprite.y
	sprite.data[4] = sprite.y
	init_anim_linear_translation(sprite)
	sprite.data[5] = vm.args[5]
	sprite.data[6] = vm.args[4]
	sprite.data[7] = 0
	sprite.callback = anim_sliding_kick_step


func anim_sliding_kick_step(sprite: Gen3BattleSprite) -> void: # `AnimSlidingKick_Step`
	if not anim_translate_linear(sprite):
		sprite.y2 += sine(sprite.data[7] >> 8, sprite.data[5])
		sprite.data[7] += sprite.data[6]
	else:
		destroy_anim_sprite(sprite)


func anim_spinning_kick_or_punch(sprite: Gen3BattleSprite) -> void: # `AnimSpinningKickOrPunch`
	init_sprite_pos_to_anim_target(sprite, true)
	sprite.start_anim(vm.args[2])
	sprite.data[0] = vm.args[3]
	sprite.callback = wait_anim_for_duration
	store_sprite_callback_in_data6(sprite, anim_spinning_kick_or_punch_finish)


func anim_spinning_kick_or_punch_finish(sprite: Gen3BattleSprite) -> void: # `AnimSpinningKickOrPunchFinish`
	sprite.start_affine(0)
	sprite.affine.paused = true
	sprite.data[0] = 20
	sprite.callback = wait_anim_for_duration
	store_sprite_callback_in_data6(sprite, destroy_anim_sprite)


func anim_stomp_foot(sprite: Gen3BattleSprite) -> void: # `AnimStompFoot`
	init_sprite_pos_to_anim_target(sprite, true)
	sprite.data[0] = vm.args[2]
	sprite.callback = anim_stomp_foot_step


func anim_stomp_foot_step(sprite: Gen3BattleSprite) -> void: # `AnimStompFoot_Step`
	sprite.data[0] -= 1
	if sprite.data[0] == -1:
		sprite.data[0] = 6
		sprite.data[2] = get_battler_sprite_coord(vm.target, COORD_X_2)
		sprite.data[4] = get_battler_sprite_coord(vm.target, COORD_Y_PIC_OFFSET)
		sprite.callback = start_anim_linear_translation
		store_sprite_callback_in_data6(sprite, anim_stomp_foot_end)


func anim_stomp_foot_end(sprite: Gen3BattleSprite) -> void: # `AnimStompFoot_End`
	sprite.data[0] = 15
	sprite.callback = wait_anim_for_duration
	store_sprite_callback_in_data6(sprite, destroy_anim_sprite)


func anim_dizzy_punch_duck(sprite: Gen3BattleSprite) -> void: # `AnimDizzyPunchDuck`
	if sprite.data[0] == 0:
		init_sprite_pos_to_anim_target(sprite, true)
		sprite.data[1] = vm.args[2]
		sprite.data[2] = vm.args[3]
		sprite.data[0] += 1
	else:
		sprite.data[4] += sprite.data[1]
		sprite.x2 = sprite.data[4] >> 8
		sprite.y2 = sine(sprite.data[3], sprite.data[2])
		sprite.data[3] = sprite.data[3] + 3 & 0xFF
		if sprite.data[3] > 100:
			sprite.invisible = sprite.data[3] % 2 != 0
		if sprite.data[3] > 120:
			destroy_anim_sprite(sprite)


func anim_brick_break_wall(sprite: Gen3BattleSprite) -> void: # `AnimBrickBreakWall`
	if vm.args[0] == ANIM_ATTACKER:
		sprite.x = get_battler_sprite_coord(vm.attacker, COORD_X)
		sprite.y = get_battler_sprite_coord(vm.attacker, COORD_Y)
	else:
		sprite.x = get_battler_sprite_coord(vm.target, COORD_X)
		sprite.y = get_battler_sprite_coord(vm.target, COORD_Y)
	sprite.x += vm.args[1]
	sprite.y += vm.args[2]
	sprite.data[0] = 0
	sprite.data[1] = vm.args[3]
	sprite.data[2] = vm.args[4]
	sprite.data[3] = 0
	sprite.callback = anim_brick_break_wall_step


func anim_brick_break_wall_step(sprite: Gen3BattleSprite) -> void: # `AnimBrickBreakWall_Step`
	match sprite.data[0]:
		0:
			sprite.data[1] -= 1
			if sprite.data[1] == 0:
				if sprite.data[2] == 0:
					destroy_anim_sprite(sprite)
				else:
					sprite.data[0] += 1
		1:
			sprite.data[1] += 1
			if sprite.data[1] > 1:
				sprite.data[1] = 0
				sprite.data[3] += 1
				if sprite.data[3] & 1 != 0:
					sprite.x2 = 2
				else:
					sprite.x2 = -2
			sprite.data[2] -= 1
			if sprite.data[2] == 0:
				destroy_anim_sprite(sprite)


func anim_brick_break_wall_shard(sprite: Gen3BattleSprite) -> void: # `AnimBrickBreakWallShard`
	if vm.args[0] == ANIM_ATTACKER:
		sprite.x = get_battler_sprite_coord(vm.attacker, COORD_X) + vm.args[2]
		sprite.y = get_battler_sprite_coord(vm.attacker, COORD_Y) + vm.args[3]
	else:
		sprite.x = get_battler_sprite_coord(vm.target, COORD_X) + vm.args[2]
		sprite.y = get_battler_sprite_coord(vm.target, COORD_Y) + vm.args[3]
	sprite.tile = (sprite.tile + vm.args[1] * 16) & 0xFFFF
	sprite.data[0] = 0
	match vm.args[1]:
		0:
			sprite.data[6] = -3
			sprite.data[7] = -3
		1:
			sprite.data[6] = 3
			sprite.data[7] = -3
		2:
			sprite.data[6] = -3
			sprite.data[7] = 3
		3:
			sprite.data[6] = 3
			sprite.data[7] = 3
		_:
			destroy_anim_sprite(sprite)
			return
	sprite.callback = anim_brick_break_wall_shard_step


func anim_brick_break_wall_shard_step(sprite: Gen3BattleSprite) -> void: # `AnimBrickBreakWallShard_Step`
	sprite.x += sprite.data[6]
	sprite.y += sprite.data[7]
	sprite.data[0] += 1
	if sprite.data[0] > 40:
		destroy_anim_sprite(sprite)


func anim_superpower_orb(sprite: Gen3BattleSprite) -> void: # `AnimSuperpowerOrb`
	if vm.args[0] == ANIM_ATTACKER:
		sprite.x = get_battler_sprite_coord(vm.attacker, COORD_X_2)
		sprite.y = get_battler_sprite_coord(vm.attacker, COORD_Y_PIC_OFFSET)
		sprite.priority = get_battler_sprite_bg_priority(vm.attacker)
		sprite.data[7] = vm.target
	else:
		sprite.priority = get_battler_sprite_bg_priority(vm.target)
		sprite.data[7] = vm.attacker
	sprite.data[0] = 0
	sprite.data[1] = 12
	sprite.data[2] = 8
	sprite.callback = anim_superpower_orb_step


func anim_superpower_orb_step(sprite: Gen3BattleSprite) -> void: # `AnimSuperpowerOrb_Step`
	sprite.data[0] += 1
	if sprite.data[0] == 180:
		set_reg(BLDCNT, 0)
		sprite.data[0] = 16
		sprite.data[1] = sprite.x
		sprite.data[2] = get_battler_sprite_coord(sprite.data[7], COORD_X_2)
		sprite.data[3] = sprite.y
		sprite.data[4] = get_battler_sprite_coord(sprite.data[7], COORD_Y_PIC_OFFSET)
		init_anim_linear_translation(sprite)
		store_sprite_callback_in_data6(sprite, destroy_sprite_and_matrix)
		sprite.callback = anim_translate_linear_with_followup


func anim_superpower_rock(sprite: Gen3BattleSprite) -> void: # `AnimSuperpowerRock`
	sprite.x = vm.args[0]
	sprite.y = 120
	sprite.data[0] = vm.args[3]
	sprite.links["height"] = sprite.y << 8
	sprite.data[6] = vm.args[1]
	sprite.tile += vm.args[2] * 4
	sprite.callback = anim_superpower_rock_step1


func anim_superpower_rock_step1(sprite: Gen3BattleSprite) -> void: # `AnimSuperpowerRock_Step1`
	if sprite.data[0] != 0:
		sprite.links["height"] = int(sprite.links["height"]) - sprite.data[6]
		sprite.y = int(sprite.links["height"]) >> 8
		if sprite.y < -8:
			destroy_anim_sprite(sprite)
		else:
			sprite.data[0] -= 1
		return
	sprite.data[0] = get_battler_sprite_coord(vm.target, COORD_X_2) - get_battler_sprite_coord(vm.attacker, COORD_X_2)
	sprite.data[1] = get_battler_sprite_coord(vm.target, COORD_Y_PIC_OFFSET) - get_battler_sprite_coord(vm.attacker, COORD_Y_PIC_OFFSET)
	sprite.data[2] = sprite.x << 4
	sprite.data[3] = sprite.y << 4
	sprite.callback = anim_superpower_rock_step2


func anim_superpower_rock_step2(sprite: Gen3BattleSprite) -> void: # `AnimSuperpowerRock_Step2`
	sprite.data[2] += sprite.data[0]
	sprite.data[3] += sprite.data[1]
	sprite.x = sprite.data[2] >> 4
	sprite.y = sprite.data[3] >> 4
	var edge_x: int = sprite.x + 8 & 0xFFFF
	if edge_x > 256 or sprite.y < -8 or sprite.y > 120:
		destroy_anim_sprite(sprite)


func anim_superpower_fireball(sprite: Gen3BattleSprite) -> void: # `AnimSuperpowerFireball`
	var battler: int = 0
	if vm.args[0] == ANIM_ATTACKER:
		sprite.x = get_battler_sprite_coord(vm.attacker, COORD_X_2)
		sprite.y = get_battler_sprite_coord(vm.attacker, COORD_Y_PIC_OFFSET)
		battler = vm.target
		sprite.priority = get_battler_sprite_bg_priority(vm.attacker)
	else:
		battler = vm.attacker
		sprite.priority = get_battler_sprite_bg_priority(vm.target)
	if is_contest():
		sprite.mirror = Gen3BattleSprite.FLIP_H
	elif get_battler_side(battler) == B_SIDE_PLAYER:
		sprite.mirror = Gen3BattleSprite.FLIP_H | Gen3BattleSprite.FLIP_V
	sprite.data[0] = 16
	sprite.data[1] = sprite.x
	sprite.data[2] = get_battler_sprite_coord(battler, COORD_X_2)
	sprite.data[3] = sprite.y
	sprite.data[4] = get_battler_sprite_coord(battler, COORD_Y_PIC_OFFSET)
	init_anim_linear_translation(sprite)
	store_sprite_callback_in_data6(sprite, destroy_anim_sprite)
	sprite.callback = anim_translate_linear_with_followup


func anim_arm_thrust_hit_step(sprite: Gen3BattleSprite) -> void: # `AnimArmThrustHit_Step`
	if sprite.data[0] == sprite.data[4]:
		destroy_anim_sprite(sprite)
	sprite.data[0] += 1


func anim_arm_thrust_hit(sprite: Gen3BattleSprite) -> void: # `AnimArmThrustHit`
	sprite.x = get_battler_sprite_coord(vm.target, COORD_X_2)
	sprite.y = get_battler_sprite_coord(vm.target, COORD_Y_PIC_OFFSET)
	sprite.data[1] = vm.args[3]
	sprite.data[2] = vm.args[0]
	sprite.data[3] = vm.args[1]
	sprite.data[4] = vm.args[2]
	var turn: int = vm.turn
	if get_battler_side(vm.target) == B_SIDE_PLAYER:
		turn += 1
	if turn & 1 != 0:
		sprite.data[2] = -sprite.data[2]
		sprite.data[1] += 1
	sprite.start_anim(sprite.data[1])
	sprite.x2 = sprite.data[2]
	sprite.y2 = sprite.data[3]
	sprite.callback = anim_arm_thrust_hit_step


func anim_revenge_scratch(sprite: Gen3BattleSprite) -> void: # `AnimRevengeScratch`
	if vm.args[2] == ANIM_ATTACKER:
		init_sprite_pos_to_anim_attacker(sprite, false)
	else:
		init_sprite_pos_to_anim_target(sprite, false)
	if is_contest():
		sprite.start_anim(2)
	elif get_battler_side(vm.attacker) != B_SIDE_PLAYER:
		sprite.start_anim(1)
	sprite.callback = run_stored_callback_when_anim_ends
	store_sprite_callback_in_data6(sprite, destroy_anim_sprite)


func anim_focus_punch_fist(sprite: Gen3BattleSprite) -> void: # `AnimFocusPunchFist`
	if sprite.affine.ended:
		sprite.data[1] = sprite.data[1] + 40 & 0xFF
		sprite.x2 = sine(sprite.data[1], 2)
		sprite.data[0] += 1
		if sprite.data[0] > 40:
			destroy_anim_sprite(sprite)


func anim_task_move_sky_uppercut_bg(task_id: int) -> void: # `AnimTask_MoveSkyUppercutBg`
	var task: Gen3BattleTask = tasks[task_id]
	match task.data[0]:
		0:
			update_anim_bg3_screen_size(false)
			task.data[8] = vm.args[0]
			task.data[0] += 1
		1:
			task.data[8] -= 1
			if task.data[8] == -1:
				task.data[0] += 1
		_:
			task.data[9] += 1280
	task.data[10] += 2816
	if get_battler_side(vm.target) == B_SIDE_PLAYER:
		layers[3].x += task.data[9] >> 8
	else:
		layers[3].x -= task.data[9] >> 8
	layers[3].y += task.data[10] >> 8
	task.data[9] &= 0xFF
	task.data[10] &= 0xFF
	if vm.args[7] == -1:
		layers[3].x = 0
		layers[3].y = 0
		update_anim_bg3_screen_size(true)
		destroy_anim_visual_task(task_id)


func anim_confusion_duck(sprite: Gen3BattleSprite) -> void: # `AnimConfusionDuck`
	sprite.x += vm.args[0]
	sprite.y += vm.args[1]
	sprite.data[0] = vm.args[2]
	if get_battler_side(vm.attacker) != B_SIDE_PLAYER:
		sprite.data[1] = -vm.args[3]
		sprite.data[4] = 1
	else:
		sprite.data[1] = vm.args[3]
		sprite.data[4] = 0
		sprite.start_anim(1)
	sprite.data[3] = vm.args[4]
	sprite.callback = anim_confusion_duck_step
	sprite.callback.call(sprite)


func anim_confusion_duck_step(sprite: Gen3BattleSprite) -> void: # `AnimConfusionDuck_Step`
	sprite.x2 = cosine(sprite.data[0], 30)
	sprite.y2 = sine(sprite.data[0], 10)
	if sprite.data[0] & 0xFFFF < 128:
		sprite.priority = 1
	else:
		sprite.priority = 3
	sprite.data[0] = sprite.data[0] + sprite.data[1] & 0xFF
	sprite.data[2] += 1
	if sprite.data[2] == sprite.data[3]:
		destroy_anim_sprite(sprite)


func anim_simple_palette_blend(sprite: Gen3BattleSprite) -> void: # `AnimSimplePaletteBlend`
	var selected_palettes: int = unpack_selected_battle_palettes(vm.args[0])
	palette.begin_fade(selected_palettes, vm.args[1], vm.args[2], vm.args[3], vm.args[4])
	sprite.invisible = true
	sprite.callback = anim_simple_palette_blend_step


func unpack_selected_battle_palettes(selector: int) -> int: # `UnpackSelectedBattlePalettes`
	var battle_background: bool = selector & 1 != 0
	var attacker: bool = selector >> 1 & 1 != 0
	var target: bool = selector >> 2 & 1 != 0
	var attacker_partner: bool = selector >> 3 & 1 != 0
	var target_partner: bool = selector >> 4 & 1 != 0
	var anim1: bool = selector >> 5 & 1 != 0
	var anim2: bool = selector >> 6 & 1 != 0
	return get_battle_palettes_mask(battle_background, attacker, target, attacker_partner, target_partner, anim1, anim2)


func anim_simple_palette_blend_step(sprite: Gen3BattleSprite) -> void: # `AnimSimplePaletteBlend_Step`
	if not fading():
		destroy_anim_sprite(sprite)


func anim_complex_palette_blend(sprite: Gen3BattleSprite) -> void: # `AnimComplexPaletteBlend`
	sprite.data[0] = vm.args[1]
	sprite.data[1] = vm.args[1]
	sprite.data[2] = vm.args[2]
	sprite.data[3] = vm.args[3]
	sprite.data[4] = vm.args[4]
	sprite.data[5] = vm.args[5]
	sprite.data[6] = vm.args[6]
	sprite.data[7] = vm.args[0]
	var selected_palettes: int = unpack_selected_battle_palettes(sprite.data[7])
	blend_palettes(selected_palettes, vm.args[4], vm.args[3])
	sprite.invisible = true
	sprite.callback = anim_complex_palette_blend_step1


func anim_complex_palette_blend_step1(sprite: Gen3BattleSprite) -> void: # `AnimComplexPaletteBlend_Step1`
	if sprite.data[0] > 0:
		sprite.data[0] -= 1
		return
	if fading():
		return
	if sprite.data[2] == 0:
		sprite.callback = anim_complex_palette_blend_step2
		return
	var selected_palettes: int = unpack_selected_battle_palettes(sprite.data[7])
	if sprite.data[1] & 0x100 != 0:
		blend_palettes(selected_palettes, sprite.data[4], sprite.data[3])
	else:
		blend_palettes(selected_palettes, sprite.data[6], sprite.data[5])
	sprite.data[1] ^= 0x100
	sprite.data[0] = sprite.data[1] & 0xFF
	sprite.data[2] -= 1


func anim_complex_palette_blend_step2(sprite: Gen3BattleSprite) -> void: # `AnimComplexPaletteBlend_Step2`
	var selected_palettes: int = 0
	if not fading():
		selected_palettes = unpack_selected_battle_palettes(sprite.data[7])
		blend_palettes(selected_palettes, 0, 0)
		destroy_anim_sprite(sprite)


func anim_task_blend_color_cycle(task_id: int) -> void: # `AnimTask_BlendColorCycle`
	tasks[task_id].data[0] = vm.args[0]
	tasks[task_id].data[1] = vm.args[1]
	tasks[task_id].data[2] = vm.args[2]
	tasks[task_id].data[3] = vm.args[3]
	tasks[task_id].data[4] = vm.args[4]
	tasks[task_id].data[5] = vm.args[5]
	tasks[task_id].data[8] = 0
	blend_color_cycle(task_id, 0, tasks[task_id].data[4])
	tasks[task_id].run = anim_task_blend_color_cycle_loop


func blend_color_cycle(task_id: int, start_blend_amount: int, target_blend_amount: int) -> void: # `BlendColorCycle`
	var selected_palettes: int = unpack_selected_battle_palettes(tasks[task_id].data[0])
	palette.begin_fade(selected_palettes, tasks[task_id].data[1], start_blend_amount, target_blend_amount, tasks[task_id].data[5])
	tasks[task_id].data[2] -= 1
	tasks[task_id].data[8] ^= 1


func anim_task_blend_color_cycle_loop(task_id: int) -> void: # `AnimTask_BlendColorCycleLoop`
	var start_blend_amount: int = 0
	var target_blend_amount: int = 0
	if not fading():
		if tasks[task_id].data[2] > 0:
			if tasks[task_id].data[8] == 0:
				start_blend_amount = tasks[task_id].data[3] & 0xFF
				target_blend_amount = tasks[task_id].data[4] & 0xFF
			else:
				start_blend_amount = tasks[task_id].data[4] & 0xFF
				target_blend_amount = tasks[task_id].data[3] & 0xFF
			if tasks[task_id].data[2] == 1:
				target_blend_amount = 0
			blend_color_cycle(task_id, start_blend_amount, target_blend_amount)
		else:
			destroy_anim_visual_task(task_id)


func anim_task_blend_color_cycle_exclude(task_id: int) -> void: # `AnimTask_BlendColorCycleExclude`
	var selected_palettes: int = 0
	tasks[task_id].data[0] = vm.args[0]
	tasks[task_id].data[1] = vm.args[1]
	tasks[task_id].data[2] = vm.args[2]
	tasks[task_id].data[3] = vm.args[3]
	tasks[task_id].data[4] = vm.args[4]
	tasks[task_id].data[5] = vm.args[5]
	tasks[task_id].data[8] = 0
	for battler: int in range(mons.count()):
		if battler != vm.attacker and battler != vm.target:
			selected_palettes |= 1 << battler + 16
	if vm.args[0] == 1:
		selected_palettes |= 0xE
	tasks[task_id].data[9] = s16(selected_palettes >> 16)
	tasks[task_id].data[10] = s16(selected_palettes & 0xFF)
	blend_color_cycle_exclude(task_id, 0, tasks[task_id].data[4])
	tasks[task_id].run = anim_task_blend_color_cycle_exclude_loop


func blend_color_cycle_exclude(task_id: int, start_blend_amount: int, target_blend_amount: int) -> void: # `BlendColorCycleExclude`
	var selected_palettes: int = ((tasks[task_id].data[9] & 0xFFFF) << 16 | tasks[task_id].data[10] & 0xFFFF) & 0xFFFFFFFF
	palette.begin_fade(selected_palettes, tasks[task_id].data[1], start_blend_amount, target_blend_amount, tasks[task_id].data[5])
	tasks[task_id].data[2] -= 1
	tasks[task_id].data[8] ^= 1


func anim_task_blend_color_cycle_exclude_loop(task_id: int) -> void: # `AnimTask_BlendColorCycleExcludeLoop`
	var start_blend_amount: int = 0
	var target_blend_amount: int = 0
	if not fading():
		if tasks[task_id].data[2] > 0:
			if tasks[task_id].data[8] == 0:
				start_blend_amount = tasks[task_id].data[3] & 0xFF
				target_blend_amount = tasks[task_id].data[4] & 0xFF
			else:
				start_blend_amount = tasks[task_id].data[4] & 0xFF
				target_blend_amount = tasks[task_id].data[3] & 0xFF
			if tasks[task_id].data[2] == 1:
				target_blend_amount = 0
			blend_color_cycle_exclude(task_id, start_blend_amount, target_blend_amount)
		else:
			destroy_anim_visual_task(task_id)


func anim_task_blend_color_cycle_by_tag(task_id: int) -> void: # `AnimTask_BlendColorCycleByTag`
	tasks[task_id].data[0] = vm.args[0]
	tasks[task_id].data[1] = vm.args[1]
	tasks[task_id].data[2] = vm.args[2]
	tasks[task_id].data[3] = vm.args[3]
	tasks[task_id].data[4] = vm.args[4]
	tasks[task_id].data[5] = vm.args[5]
	tasks[task_id].data[8] = 0
	blend_color_cycle_by_tag(task_id, 0, tasks[task_id].data[4])
	tasks[task_id].run = anim_task_blend_color_cycle_by_tag_loop


func blend_color_cycle_by_tag(task_id: int, start_blend_amount: int, target_blend_amount: int) -> void: # `BlendColorCycleByTag`
	var palette_index: int = palette_of_tag(tasks[task_id].data[0])
	palette.begin_fade(1 << palette_index + 16, tasks[task_id].data[1], start_blend_amount, target_blend_amount, tasks[task_id].data[5])
	tasks[task_id].data[2] -= 1
	tasks[task_id].data[8] ^= 1


func anim_task_blend_color_cycle_by_tag_loop(task_id: int) -> void: # `AnimTask_BlendColorCycleByTagLoop`
	var start_blend_amount: int = 0
	var target_blend_amount: int = 0
	if not fading():
		if tasks[task_id].data[2] > 0:
			if tasks[task_id].data[8] == 0:
				start_blend_amount = tasks[task_id].data[3] & 0xFF
				target_blend_amount = tasks[task_id].data[4] & 0xFF
			else:
				start_blend_amount = tasks[task_id].data[4] & 0xFF
				target_blend_amount = tasks[task_id].data[3] & 0xFF
			if tasks[task_id].data[2] == 1:
				target_blend_amount = 0
			blend_color_cycle_by_tag(task_id, start_blend_amount, target_blend_amount)
		else:
			destroy_anim_visual_task(task_id)


func anim_task_flash_anim_tag_with_color(task_id: int) -> void: # `AnimTask_FlashAnimTagWithColor`
	tasks[task_id].data[0] = vm.args[1]
	tasks[task_id].data[1] = vm.args[1]
	tasks[task_id].data[2] = vm.args[2]
	tasks[task_id].data[3] = vm.args[3]
	tasks[task_id].data[4] = vm.args[4]
	tasks[task_id].data[5] = vm.args[5]
	tasks[task_id].data[6] = vm.args[6]
	tasks[task_id].data[7] = vm.args[0]
	var palette_index: int = palette_of_tag(vm.args[0])
	palette.begin_fade(1 << palette_index + 16, 0, vm.args[4], vm.args[4], vm.args[3])
	tasks[task_id].run = anim_task_flash_anim_tag_with_color_step1


func anim_task_flash_anim_tag_with_color_step1(task_id: int) -> void: # `AnimTask_FlashAnimTagWithColor_Step1`
	if tasks[task_id].data[0] > 0:
		tasks[task_id].data[0] -= 1
		return
	if fading():
		return
	if tasks[task_id].data[2] == 0:
		tasks[task_id].run = anim_task_flash_anim_tag_with_color_step2
		return
	var selected_palettes: int = 1 << palette_of_tag(tasks[task_id].data[7]) + 16
	if tasks[task_id].data[1] & 0x100 != 0:
		palette.begin_fade(selected_palettes, 0, tasks[task_id].data[4], tasks[task_id].data[4], tasks[task_id].data[3])
	else:
		palette.begin_fade(selected_palettes, 0, tasks[task_id].data[6], tasks[task_id].data[6], tasks[task_id].data[5])
	tasks[task_id].data[1] ^= 0x100
	tasks[task_id].data[0] = tasks[task_id].data[1] & 0xFF
	tasks[task_id].data[2] -= 1


func anim_task_flash_anim_tag_with_color_step2(task_id: int) -> void: # `AnimTask_FlashAnimTagWithColor_Step2`
	var selected_palettes: int = 0
	if not fading():
		selected_palettes = 1 << palette_of_tag(tasks[task_id].data[7]) + 16
		palette.begin_fade(selected_palettes, 0, 0, 0, 0x0000)
		destroy_anim_visual_task(task_id)


func anim_task_invert_screen_color(task_id: int) -> void: # `AnimTask_InvertScreenColor`
	var selected_palettes: int = 0
	var attacker_battler: int = vm.attacker
	var target_battler: int = vm.target
	if vm.args[0] & 0x100 != 0:
		selected_palettes = get_battle_palettes_mask(true, false, false, false, false, false, false)
	if vm.args[1] & 0x100 != 0:
		selected_palettes |= 0x10000 << attacker_battler
	if vm.args[2] & 0x100 != 0:
		selected_palettes |= 0x10000 << target_battler
	invert_pltt_buffer(selected_palettes)
	destroy_anim_visual_task(task_id)


func anim_shake_mon_or_battle_platforms(sprite: Gen3BattleSprite) -> void: # `AnimShakeMonOrBattlePlatforms`
	sprite.invisible = true
	sprite.data[0] = -vm.args[0]
	sprite.data[1] = vm.args[1]
	sprite.data[2] = vm.args[1]
	sprite.data[3] = vm.args[2]
	sprite.data[4] = _shaken(vm.args[3])
	sprite.data[5] = vm.args[3]
	if sprite.data[5] > 1:
		anim_shake_mon_or_battle_platforms_update_coord_offset_enabled()
	sprite.callback = anim_shake_mon_or_battle_platforms_step


func _shaken(kind: int, value: Variant = null) -> int: # The background's or the battlers' offset, written when [param value] is given.
	var layer: Gen3BattleLayer = layers[3]
	match kind:
		0:
			layer.x = layer.x if value == null else int(value)
			return layer.x
		1:
			layer.y = layer.y if value == null else int(value)
			return layer.y
		2:
			stage.coord_offset.x = stage.coord_offset.x if value == null else int(value)
			return stage.coord_offset.x
	stage.coord_offset.y = stage.coord_offset.y if value == null else int(value)
	return stage.coord_offset.y


func anim_shake_mon_or_battle_platforms_step(sprite: Gen3BattleSprite) -> void: # `AnimShakeMonOrBattlePlatforms_Step`
	if sprite.data[3] > 0:
		sprite.data[3] -= 1
		if sprite.data[1] > 0:
			sprite.data[1] -= 1
		else:
			sprite.data[1] = sprite.data[2]
			_shaken(sprite.data[5], _shaken(sprite.data[5]) + sprite.data[0])
			sprite.data[0] = -sprite.data[0]
		return
	_shaken(sprite.data[5], sprite.data[4])
	if sprite.data[5] > 1:
		for id: int in vm.battler_sprites:
			sprites[id].coord_offset = false
	destroy_anim_sprite(sprite)


func anim_shake_mon_or_battle_platforms_update_coord_offset_enabled() -> void: # `AnimShakeMonOrBattlePlatforms_UpdateCoordOffsetEnabled`
	sprites[vm.battler_sprites[vm.attacker]].coord_offset = false
	sprites[vm.battler_sprites[vm.target]].coord_offset = false
	if vm.args[4] == 2:
		sprites[vm.battler_sprites[vm.attacker]].coord_offset = true
		sprites[vm.battler_sprites[vm.target]].coord_offset = true
	elif vm.args[4] == 0:
		sprites[vm.battler_sprites[vm.attacker]].coord_offset = true
	else:
		sprites[vm.battler_sprites[vm.target]].coord_offset = true


func anim_task_shake_battle_platforms(task_id: int) -> void: # `AnimTask_ShakeBattlePlatforms`
	tasks[task_id].data[0] = vm.args[0]
	tasks[task_id].data[1] = vm.args[1]
	tasks[task_id].data[2] = vm.args[2]
	tasks[task_id].data[3] = vm.args[3]
	tasks[task_id].data[8] = vm.args[3]
	layers[3].x = vm.args[0] & 0xFFFF
	layers[3].y = vm.args[1] & 0xFFFF
	tasks[task_id].run = anim_task_shake_battle_platforms_step
	tasks[task_id].run.call(task_id)


func anim_task_shake_battle_platforms_step(task_id: int) -> void: # `AnimTask_ShakeBattlePlatforms_Step`
	if tasks[task_id].data[3] == 0:
		if layers[3].x == tasks[task_id].data[0]:
			layers[3].x = -tasks[task_id].data[0] & 0xFFFF
		else:
			layers[3].x = tasks[task_id].data[0] & 0xFFFF
		if layers[3].y == -tasks[task_id].data[1]:
			layers[3].y = 0
		else:
			layers[3].y = -tasks[task_id].data[1] & 0xFFFF
		tasks[task_id].data[3] = tasks[task_id].data[8]
		tasks[task_id].data[2] -= 1
		if tasks[task_id].data[2] == 0:
			layers[3].x = 0
			layers[3].y = 0
			destroy_anim_visual_task(task_id)
	else:
		tasks[task_id].data[3] -= 1


func anim_hit_splat_basic(sprite: Gen3BattleSprite) -> void: # `AnimHitSplatBasic`
	sprite.start_affine(vm.args[3])
	if vm.args[2] == ANIM_ATTACKER:
		init_sprite_pos_to_anim_attacker(sprite, true)
	else:
		init_sprite_pos_to_anim_target(sprite, true)
	sprite.callback = run_stored_callback_when_affine_anim_ends
	store_sprite_callback_in_data6(sprite, destroy_anim_sprite)


func anim_hit_splat_persistent(sprite: Gen3BattleSprite) -> void: # `AnimHitSplatPersistent`
	sprite.start_affine(vm.args[3])
	if vm.args[2] == ANIM_ATTACKER:
		init_sprite_pos_to_anim_attacker(sprite, true)
	else:
		init_sprite_pos_to_anim_target(sprite, true)
	sprite.data[0] = vm.args[4]
	sprite.callback = run_stored_callback_when_affine_anim_ends
	store_sprite_callback_in_data6(sprite, vm.of(&"flying").destroy_anim_sprite_after_timer)


func anim_hit_splat_handle_invert(sprite: Gen3BattleSprite) -> void: # `AnimHitSplatHandleInvert`
	if get_battler_side(vm.attacker) != B_SIDE_PLAYER and not is_contest():
		vm.args[1] = -vm.args[1]
	anim_hit_splat_basic(sprite)


func anim_hit_splat_random(sprite: Gen3BattleSprite) -> void: # `AnimHitSplatRandom`
	if vm.args[1] == -1:
		vm.args[1] = random() & 3
	sprite.start_affine(vm.args[1])
	if vm.args[0] == ANIM_ATTACKER:
		init_sprite_pos_to_anim_attacker(sprite, false)
	else:
		init_sprite_pos_to_anim_target(sprite, false)
	sprite.x2 += random() % 48 - 24
	sprite.y2 += random() % 24 - 12
	store_sprite_callback_in_data6(sprite, destroy_sprite_and_matrix)
	sprite.callback = run_stored_callback_when_affine_anim_ends


func anim_hit_splat_on_mon_edge(sprite: Gen3BattleSprite) -> void: # `AnimHitSplatOnMonEdge`
	sprite.data[0] = get_anim_battler_sprite_id(vm.args[0])
	sprite.x = sprites[sprite.data[0]].x + sprites[sprite.data[0]].x2
	sprite.y = sprites[sprite.data[0]].y + sprites[sprite.data[0]].y2
	sprite.x2 = vm.args[1]
	sprite.y2 = vm.args[2]
	sprite.start_affine(vm.args[3])
	store_sprite_callback_in_data6(sprite, destroy_sprite_and_matrix)
	sprite.callback = run_stored_callback_when_affine_anim_ends


func anim_cross_impact(sprite: Gen3BattleSprite) -> void: # `AnimCrossImpact`
	if vm.args[2] == ANIM_ATTACKER:
		init_sprite_pos_to_anim_attacker(sprite, true)
	else:
		init_sprite_pos_to_anim_target(sprite, true)
	sprite.data[0] = vm.args[3]
	store_sprite_callback_in_data6(sprite, destroy_anim_sprite)
	sprite.callback = wait_anim_for_duration


func anim_flashing_hit_splat(sprite: Gen3BattleSprite) -> void: # `AnimFlashingHitSplat`
	sprite.start_affine(vm.args[3])
	if vm.args[2] == ANIM_ATTACKER:
		init_sprite_pos_to_anim_attacker(sprite, true)
	else:
		init_sprite_pos_to_anim_target(sprite, true)
	sprite.callback = anim_flashing_hit_splat_step


func anim_flashing_hit_splat_step(sprite: Gen3BattleSprite) -> void: # `AnimFlashingHitSplat_Step`
	sprite.invisible = not sprite.invisible
	sprite.data[0] += 1
	if sprite.data[0] - 1 > 12:
		destroy_anim_sprite(sprite)


func smokescreen_impact(x: int, y: int, persist: bool) -> int: # `SmokescreenImpact`
	vm.sheets[SMOKESCREEN] = Gen3TileSheet.of_tiles(vm.table("gSmokescreenImpactTiles"))
	if palette.sprite_index(SMOKESCREEN) == 0xFF:
		palette.load(vm.table("gSmokescreenImpactPalette"), Gen3Palette.OBJ_OFFSET + (palette.alloc_sprite(SMOKESCREEN) & 15) * 16)
	var main: int = create_invisible_sprite(smokescreen_impact_main)
	sprites[main].data[1] = int(persist)
	for corner: int in 4:
		var id: int = create_sprite(vm.template("sSmokescreenImpactSpriteTemplate"), x - 16 * int(corner & 1 == 0), y - 16 * int(corner < 2), 2)
		sprites[id].data[0] = main
		sprites[main].data[0] += 1
		sprites[id].start_anim(corner)
		sprites[id].animate()
	return main


func smokescreen_impact_main(sprite: Gen3BattleSprite) -> void: # `SpriteCB_SmokescreenImpactMain`
	if sprite.data[0] != 0:
		return
	free_gfx(SMOKESCREEN)
	free_palette(SMOKESCREEN)
	if sprite.data[1] == 0:
		stage.destroy_sprite(sprite)
	else:
		sprite.callback = Callable()



func smokescreen_puff(sprite: Gen3BattleSprite) -> void: # `SpriteCB_SmokescreenImpact`
	if sprite.anim.ended:
		sprites[sprite.data[0]].data[0] -= 1
		stage.destroy_sprite(sprite)
