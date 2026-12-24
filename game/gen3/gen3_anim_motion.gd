class_name Gen3AnimMotion
extends Gen3AnimLibrary # `battle_anim_mons.c`: how a sprite or a battler travels, spins and fades.

const ANIM_TAG_BENT_SPOON: int = 10097
const B_POSITION_OPPONENT_LEFT: int = 1
const B_POSITION_OPPONENT_RIGHT: int = 3
const B_POSITION_PLAYER_LEFT: int = 0
const B_POSITION_PLAYER_RIGHT: int = 2
const B_SIDE_PLAYER: int = 0


func translate_sprite_in_circle(sprite: Gen3BattleSprite) -> void: # `TranslateSpriteInCircle`
	if sprite.data[3] != 0:
		sprite.x2 = sine(sprite.data[0], sprite.data[1])
		sprite.y2 = cosine(sprite.data[0], sprite.data[1])
		sprite.data[0] += sprite.data[2]
		if sprite.data[0] >= 0x100:
			sprite.data[0] -= 0x100
		elif sprite.data[0] < 0:
			sprite.data[0] += 0x100
		sprite.data[3] -= 1
	else:
		set_callback_to_stored_in_data6(sprite)


func translate_sprite_in_growing_circle(sprite: Gen3BattleSprite) -> void: # `TranslateSpriteInGrowingCircle`
	if sprite.data[3] != 0:
		sprite.x2 = sine(sprite.data[0], (sprite.data[5] >> 8) + sprite.data[1])
		sprite.y2 = cosine(sprite.data[0], (sprite.data[5] >> 8) + sprite.data[1])
		sprite.data[0] += sprite.data[2]
		sprite.data[5] += sprite.data[4]
		if sprite.data[0] >= 0x100:
			sprite.data[0] -= 0x100
		elif sprite.data[0] < 0:
			sprite.data[0] += 0x100
		sprite.data[3] -= 1
	else:
		set_callback_to_stored_in_data6(sprite)


func translate_sprite_in_ellipse(sprite: Gen3BattleSprite) -> void: # `TranslateSpriteInEllipse`
	if sprite.data[3] != 0:
		sprite.x2 = sine(sprite.data[0], sprite.data[1])
		sprite.y2 = cosine(sprite.data[0], sprite.data[4])
		sprite.data[0] += sprite.data[2]
		if sprite.data[0] >= 0x100:
			sprite.data[0] -= 0x100
		elif sprite.data[0] < 0:
			sprite.data[0] += 0x100
		sprite.data[3] -= 1
	else:
		set_callback_to_stored_in_data6(sprite)


func wait_anim_for_duration(sprite: Gen3BattleSprite) -> void: # `WaitAnimForDuration`
	if sprite.data[0] > 0:
		sprite.data[0] -= 1
	else:
		set_callback_to_stored_in_data6(sprite)


func translate_sprite_linear(sprite: Gen3BattleSprite) -> void: # `TranslateSpriteLinear`
	if sprite.data[0] > 0:
		sprite.data[0] -= 1
		sprite.x2 += sprite.data[1]
		sprite.y2 += sprite.data[2]
	else:
		set_callback_to_stored_in_data6(sprite)


func translate_sprite_linear_fixed_point(sprite: Gen3BattleSprite) -> void: # `TranslateSpriteLinearFixedPoint`
	if sprite.data[0] > 0:
		sprite.data[0] -= 1
		sprite.data[3] += sprite.data[1]
		sprite.data[4] += sprite.data[2]
		sprite.x2 = sprite.data[3] >> 8
		sprite.y2 = sprite.data[4] >> 8
	else:
		set_callback_to_stored_in_data6(sprite)


func translate_sprite_linear_by_id(sprite: Gen3BattleSprite) -> void: # `TranslateSpriteLinearById`
	if sprite.data[0] > 0:
		sprite.data[0] -= 1
		sprites[sprite.data[3]].x2 += sprite.data[1]
		sprites[sprite.data[3]].y2 += sprite.data[2]
	else:
		set_callback_to_stored_in_data6(sprite)


func translate_sprite_linear_by_id_fixed_point(sprite: Gen3BattleSprite) -> void: # `TranslateSpriteLinearByIdFixedPoint`
	if sprite.data[0] > 0:
		sprite.data[0] -= 1
		sprite.data[3] += sprite.data[1]
		sprite.data[4] += sprite.data[2]
		sprites[sprite.data[5]].x2 = sprite.data[3] >> 8
		sprites[sprite.data[5]].y2 = sprite.data[4] >> 8
	else:
		set_callback_to_stored_in_data6(sprite)


func translate_sprite_linear_and_flicker(sprite: Gen3BattleSprite) -> void: # `TranslateSpriteLinearAndFlicker`
	if sprite.data[0] > 0:
		sprite.data[0] -= 1
		sprite.x2 = sprite.data[2] >> 8
		sprite.data[2] += sprite.data[1]
		sprite.y2 = sprite.data[4] >> 8
		sprite.data[4] += sprite.data[3]
		if sprite.data[0] % sprite.data[5] == 0:
			if sprite.data[5] != 0:
				sprite.invisible = not sprite.invisible
	else:
		set_callback_to_stored_in_data6(sprite)


func destroy_sprite_and_matrix(sprite: Gen3BattleSprite) -> void: # `DestroySpriteAndMatrix`
	destroy_anim_sprite(sprite)


func run_stored_callback_when_affine_anim_ends(sprite: Gen3BattleSprite) -> void: # `RunStoredCallbackWhenAffineAnimEnds`
	if sprite.affine.ended:
		set_callback_to_stored_in_data6(sprite)


func run_stored_callback_when_anim_ends(sprite: Gen3BattleSprite) -> void: # `RunStoredCallbackWhenAnimEnds`
	if sprite.anim.ended:
		set_callback_to_stored_in_data6(sprite)


func destroy_anim_sprite_and_disable_blend(sprite: Gen3BattleSprite) -> void: # `DestroyAnimSpriteAndDisableBlend`
	set_reg(BLDCNT, 0)
	set_reg(BLDALPHA, 0)
	destroy_anim_sprite(sprite)


func destroy_anim_visual_task_and_disable_blend(task_id: int) -> void: # `DestroyAnimVisualTaskAndDisableBlend`
	set_reg(BLDCNT, 0)
	set_reg(BLDALPHA, 0)
	destroy_anim_visual_task(task_id)


func set_sprite_coords_to_anim_attacker_coords(sprite: Gen3BattleSprite) -> void: # `SetSpriteCoordsToAnimAttackerCoords`
	sprite.x = get_battler_sprite_coord(vm.attacker, COORD_X_2)
	sprite.y = get_battler_sprite_coord(vm.attacker, COORD_Y_PIC_OFFSET)


func set_anim_sprite_initial_x_offset(sprite: Gen3BattleSprite, x_offset: int) -> void: # `SetAnimSpriteInitialXOffset`
	var attacker_x: int = get_battler_sprite_coord(vm.attacker, COORD_X)
	var target_x: int = get_battler_sprite_coord(vm.target, COORD_X)
	if attacker_x > target_x:
		sprite.x -= x_offset
	elif attacker_x < target_x:
		sprite.x += x_offset
	elif get_battler_side(vm.attacker) != B_SIDE_PLAYER:
		sprite.x -= x_offset
	else:
		sprite.x += x_offset


func init_anim_arc_translation(sprite: Gen3BattleSprite) -> void: # `InitAnimArcTranslation`
	sprite.data[1] = sprite.x
	sprite.data[3] = sprite.y
	init_anim_linear_translation(sprite)
	sprite.data[6] = 0x8000 / sprite.data[0]
	sprite.data[7] = 0


func translate_anim_horizontal_arc(sprite: Gen3BattleSprite) -> bool: # `TranslateAnimHorizontalArc`
	if anim_translate_linear(sprite):
		return true
	sprite.data[7] += sprite.data[6]
	sprite.y2 += sine(sprite.data[7] >> 8 & 0xFF, sprite.data[5])
	return false


func translate_anim_vertical_arc(sprite: Gen3BattleSprite) -> bool: # `TranslateAnimVerticalArc`
	if anim_translate_linear(sprite):
		return true
	sprite.data[7] += sprite.data[6]
	sprite.x2 += sine(sprite.data[7] >> 8 & 0xFF, sprite.data[5])
	return false


func set_sprite_primary_coords_from_secondary_coords(sprite: Gen3BattleSprite) -> void: # `SetSpritePrimaryCoordsFromSecondaryCoords`
	sprite.x += sprite.x2
	sprite.y += sprite.y2
	sprite.x2 = 0
	sprite.y2 = 0


func init_sprite_pos_to_anim_target(sprite: Gen3BattleSprite, respect_mon_pic_offsets: bool) -> void: # `InitSpritePosToAnimTarget`
	if not respect_mon_pic_offsets:
		sprite.x = get_battler_sprite_coord2(vm.target, COORD_X)
		sprite.y = get_battler_sprite_coord2(vm.target, COORD_Y)
	set_anim_sprite_initial_x_offset(sprite, vm.args[0])
	sprite.y += vm.args[1]


func init_sprite_pos_to_anim_attacker(sprite: Gen3BattleSprite, respect_mon_pic_offsets: bool) -> void: # `InitSpritePosToAnimAttacker`
	if not respect_mon_pic_offsets:
		sprite.x = get_battler_sprite_coord2(vm.attacker, COORD_X)
		sprite.y = get_battler_sprite_coord2(vm.attacker, COORD_Y)
	else:
		sprite.x = get_battler_sprite_coord2(vm.attacker, COORD_X_2)
		sprite.y = get_battler_sprite_coord2(vm.attacker, COORD_Y_PIC_OFFSET)
	set_anim_sprite_initial_x_offset(sprite, vm.args[0])
	sprite.y += vm.args[1]


func init_sprite_data_for_linear_translation(sprite: Gen3BattleSprite) -> void: # `InitSpriteDataForLinearTranslation`
	var x: int = sprite.data[2] - sprite.data[1] << 8
	var y: int = sprite.data[4] - sprite.data[3] << 8
	sprite.data[1] = x / sprite.data[0]
	sprite.data[2] = y / sprite.data[0]
	sprite.data[4] = 0
	sprite.data[3] = 0


func init_anim_linear_translation(sprite: Gen3BattleSprite) -> void: # `InitAnimLinearTranslation`
	var x: int = sprite.data[2] - sprite.data[1]
	var y: int = sprite.data[4] - sprite.data[3]
	var moving_left: bool = x < 0
	var moving_up: bool = y < 0
	var x_delta: int = (-x if x < 0 else x) << 8 & 0xFFFF
	var y_delta: int = (-y if y < 0 else y) << 8 & 0xFFFF
	x_delta = x_delta / sprite.data[0]
	y_delta = y_delta / sprite.data[0]
	if moving_left:
		x_delta |= 1
	else:
		x_delta &= -2
	if moving_up:
		y_delta |= 1
	else:
		y_delta &= -2
	sprite.data[1] = s16(x_delta)
	sprite.data[2] = s16(y_delta)
	sprite.data[4] = 0
	sprite.data[3] = 0


func start_anim_linear_translation(sprite: Gen3BattleSprite) -> void: # `StartAnimLinearTranslation`
	sprite.data[1] = sprite.x
	sprite.data[3] = sprite.y
	init_anim_linear_translation(sprite)
	sprite.callback = anim_translate_linear_with_followup
	sprite.callback.call(sprite)


func anim_translate_linear(sprite: Gen3BattleSprite) -> bool: # `AnimTranslateLinear`
	if sprite.data[0] == 0:
		return true
	var v1: int = sprite.data[1] & 0xFFFF
	var v2: int = sprite.data[2] & 0xFFFF
	var x: int = sprite.data[3] & 0xFFFF
	var y: int = sprite.data[4] & 0xFFFF
	x = (x + v1) & 0xFFFF
	y = (y + v2) & 0xFFFF
	if v1 & 1 != 0:
		sprite.x2 = s16(-(x >> 8))
	else:
		sprite.x2 = s16(x >> 8)
	if v2 & 1 != 0:
		sprite.y2 = s16(-(y >> 8))
	else:
		sprite.y2 = s16(y >> 8)
	sprite.data[3] = s16(x)
	sprite.data[4] = s16(y)
	sprite.data[0] -= 1
	return false


func anim_translate_linear_with_followup(sprite: Gen3BattleSprite) -> void: # `AnimTranslateLinear_WithFollowup`
	if anim_translate_linear(sprite):
		set_callback_to_stored_in_data6(sprite)


func init_anim_linear_translation_with_speed(sprite: Gen3BattleSprite) -> void: # `InitAnimLinearTranslationWithSpeed`
	var v1: int = (-(sprite.data[2] - sprite.data[1]) if sprite.data[2] - sprite.data[1] < 0 else sprite.data[2] - sprite.data[1]) << 8
	sprite.data[0] = v1 / sprite.data[0]
	init_anim_linear_translation(sprite)


func init_anim_linear_translation_with_speed_and_pos(sprite: Gen3BattleSprite) -> void: # `InitAnimLinearTranslationWithSpeedAndPos`
	sprite.data[1] = sprite.x
	sprite.data[3] = sprite.y
	init_anim_linear_translation_with_speed(sprite)
	sprite.callback = anim_translate_linear_with_followup
	sprite.callback.call(sprite)


func init_anim_fast_linear_translation(sprite: Gen3BattleSprite) -> void: # `InitAnimFastLinearTranslation`
	var x_diff: int = sprite.data[2] - sprite.data[1]
	var y_diff: int = sprite.data[4] - sprite.data[3]
	var x_sign: bool = x_diff < 0
	var y_sign: bool = y_diff < 0
	var x2: int = (-x_diff if x_diff < 0 else x_diff) << 4 & 0xFFFF
	var y2: int = (-y_diff if y_diff < 0 else y_diff) << 4 & 0xFFFF
	x2 /= sprite.data[0]
	y2 /= sprite.data[0]
	if x_sign:
		x2 |= 1
	else:
		x2 &= -2
	if y_sign:
		y2 |= 1
	else:
		y2 &= -2
	sprite.data[1] = s16(x2)
	sprite.data[2] = s16(y2)
	sprite.data[4] = 0
	sprite.data[3] = 0


func init_and_run_anim_fast_linear_translation(sprite: Gen3BattleSprite) -> void: # `InitAndRunAnimFastLinearTranslation`
	sprite.data[1] = sprite.x
	sprite.data[3] = sprite.y
	init_anim_fast_linear_translation(sprite)
	sprite.callback = anim_fast_translate_linear_wait_end
	sprite.callback.call(sprite)


func anim_fast_translate_linear(sprite: Gen3BattleSprite) -> bool: # `AnimFastTranslateLinear`
	if sprite.data[0] == 0:
		return true
	var v1: int = sprite.data[1] & 0xFFFF
	var v2: int = sprite.data[2] & 0xFFFF
	var x: int = sprite.data[3] & 0xFFFF
	var y: int = sprite.data[4] & 0xFFFF
	x = (x + v1) & 0xFFFF
	y = (y + v2) & 0xFFFF
	if v1 & 1 != 0:
		sprite.x2 = s16(-(x >> 4))
	else:
		sprite.x2 = s16(x >> 4)
	if v2 & 1 != 0:
		sprite.y2 = s16(-(y >> 4))
	else:
		sprite.y2 = s16(y >> 4)
	sprite.data[3] = s16(x)
	sprite.data[4] = s16(y)
	sprite.data[0] -= 1
	return false


func anim_fast_translate_linear_wait_end(sprite: Gen3BattleSprite) -> void: # `AnimFastTranslateLinearWaitEnd`
	if anim_fast_translate_linear(sprite):
		set_callback_to_stored_in_data6(sprite)


func init_anim_fast_linear_translation_with_speed(sprite: Gen3BattleSprite) -> void: # `InitAnimFastLinearTranslationWithSpeed`
	var x_diff: int = (-(sprite.data[2] - sprite.data[1]) if sprite.data[2] - sprite.data[1] < 0 else sprite.data[2] - sprite.data[1]) << 4
	sprite.data[0] = x_diff / sprite.data[0]
	init_anim_fast_linear_translation(sprite)


func init_anim_fast_linear_translation_with_speed_and_pos(sprite: Gen3BattleSprite) -> void: # `InitAnimFastLinearTranslationWithSpeedAndPos`
	sprite.data[1] = sprite.x
	sprite.data[3] = sprite.y
	init_anim_fast_linear_translation_with_speed(sprite)
	sprite.callback = anim_fast_translate_linear_wait_end
	sprite.callback.call(sprite)


func get_battle_palettes_mask(battle_background: bool, attacker: bool, target: bool, attacker_partner: bool, target_partner: bool, anim1: bool, anim2: bool) -> int: # `GetBattlePalettesMask`
	var selected_palettes: int = 0
	var shift: int = 0
	if battle_background:
		selected_palettes = 1 << get_battle_bg_palette_num() if is_contest() else 0xE
	if attacker:
		shift = vm.attacker + 16
		selected_palettes |= 1 << shift
	if target:
		shift = vm.target + 16
		selected_palettes |= 1 << shift
	if attacker_partner:
		if is_battler_sprite_visible(vm.attacker ^ 2):
			shift = (vm.attacker ^ 2) + 16
			selected_palettes |= 1 << shift
	if target_partner:
		if is_battler_sprite_visible(vm.target ^ 2):
			shift = (vm.target ^ 2) + 16
			selected_palettes |= 1 << shift
	if anim1:
		selected_palettes |= 1 << get_battle_anim_bg1_data().z
	if anim2 and not is_contest():
		selected_palettes |= 0x200
	return selected_palettes


func get_battle_mon_sprite_palettes_mask(player_left: int, player_right: int, opponent_left: int, opponent_right: int) -> int: # `GetBattleMonSpritePalettesMask`
	var selected_palettes: int = 0
	var shift: int = 0
	if is_contest() and player_left != 0:
		return 1 << 16 + Gen3BattleMons.STAR
	if player_left != 0:
		if is_battler_sprite_visible(get_battler_at_position(B_POSITION_PLAYER_LEFT)):
			selected_palettes |= 1 << get_battler_at_position(B_POSITION_PLAYER_LEFT) + 16
	if player_right != 0:
		if is_battler_sprite_visible(get_battler_at_position(B_POSITION_PLAYER_RIGHT)):
			shift = get_battler_at_position(B_POSITION_PLAYER_RIGHT) + 16
			selected_palettes |= 1 << shift
	if opponent_left != 0:
		if is_battler_sprite_visible(get_battler_at_position(B_POSITION_OPPONENT_LEFT)):
			shift = get_battler_at_position(B_POSITION_OPPONENT_LEFT) + 16
			selected_palettes |= 1 << shift
	if opponent_right != 0:
		if is_battler_sprite_visible(get_battler_at_position(B_POSITION_OPPONENT_RIGHT)):
			shift = get_battler_at_position(B_POSITION_OPPONENT_RIGHT) + 16
			selected_palettes |= 1 << shift
	return selected_palettes


func anim_sprite_on_mon_pos(sprite: Gen3BattleSprite) -> void: # `AnimSpriteOnMonPos`
	var respect_mon_pic_offsets: bool = false
	if sprite.data[0] == 0:
		if vm.args[3] == 0:
			respect_mon_pic_offsets = true
		else:
			respect_mon_pic_offsets = false
		if vm.args[2] == 0:
			init_sprite_pos_to_anim_attacker(sprite, respect_mon_pic_offsets)
		else:
			init_sprite_pos_to_anim_target(sprite, respect_mon_pic_offsets)
		sprite.data[0] += 1
	elif sprite.anim.ended or sprite.affine.ended:
		destroy_sprite_and_matrix(sprite)


func translate_anim_sprite_to_target_mon_location(sprite: Gen3BattleSprite) -> void: # `TranslateAnimSpriteToTargetMonLocation`
	var respect_mon_pic_offsets: bool = false
	var coord_type: int = 0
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


func anim_throw_projectile(sprite: Gen3BattleSprite) -> void: # `AnimThrowProjectile`
	init_sprite_pos_to_anim_attacker(sprite, true)
	if get_battler_side(vm.attacker) != 0:
		vm.args[2] = -vm.args[2]
	sprite.data[0] = vm.args[4]
	sprite.data[2] = get_battler_sprite_coord(vm.target, COORD_X_2) + vm.args[2]
	sprite.data[4] = get_battler_sprite_coord(vm.target, COORD_Y_PIC_OFFSET) + vm.args[3]
	sprite.data[5] = vm.args[5]
	init_anim_arc_translation(sprite)
	sprite.callback = anim_throw_projectile_step


func anim_throw_projectile_step(sprite: Gen3BattleSprite) -> void: # `AnimThrowProjectile_Step`
	if translate_anim_horizontal_arc(sprite):
		destroy_anim_sprite(sprite)


func anim_travel_diagonally(sprite: Gen3BattleSprite) -> void: # `AnimTravelDiagonally`
	var respect_mon_pic_offsets: bool = false
	var battler: int = 0
	var coord_type: int = 0
	if vm.args[6] == 0:
		respect_mon_pic_offsets = true
		coord_type = COORD_Y_PIC_OFFSET
	else:
		respect_mon_pic_offsets = false
		coord_type = COORD_Y
	if vm.args[5] == ANIM_ATTACKER:
		init_sprite_pos_to_anim_attacker(sprite, respect_mon_pic_offsets)
		battler = vm.attacker
	else:
		init_sprite_pos_to_anim_target(sprite, respect_mon_pic_offsets)
		battler = vm.target
	if get_battler_side(vm.attacker) != 0:
		vm.args[2] = -vm.args[2]
	init_sprite_pos_to_anim_target(sprite, respect_mon_pic_offsets)
	sprite.data[0] = vm.args[4]
	sprite.data[2] = get_battler_sprite_coord(battler, COORD_X_2) + vm.args[2]
	sprite.data[4] = get_battler_sprite_coord(battler, coord_type) + vm.args[3]
	sprite.callback = start_anim_linear_translation
	store_sprite_callback_in_data6(sprite, destroy_anim_sprite)


func anim_task_alpha_fade_in(task_id: int) -> void: # `AnimTask_AlphaFadeIn`
	var v1: int = 0
	var v2: int = 0
	if vm.args[2] > vm.args[0]:
		v2 = 1
	if vm.args[2] < vm.args[0]:
		v2 = -1
	if vm.args[3] > vm.args[1]:
		v1 = 1
	if vm.args[3] < vm.args[1]:
		v1 = -1
	tasks[task_id].data[0] = 0
	tasks[task_id].data[1] = vm.args[4]
	tasks[task_id].data[2] = 0
	tasks[task_id].data[3] = vm.args[0]
	tasks[task_id].data[4] = vm.args[1]
	tasks[task_id].data[5] = v2
	tasks[task_id].data[6] = v1
	tasks[task_id].data[7] = vm.args[2]
	tasks[task_id].data[8] = vm.args[3]
	set_reg(BLDALPHA, (vm.args[1] << 8 | vm.args[0]) & 0xFFFF)
	tasks[task_id].run = anim_task_alpha_fade_in_step


func anim_task_alpha_fade_in_step(task_id: int) -> void: # `AnimTask_AlphaFadeIn_Step`
	var task: Gen3BattleTask = tasks[task_id]
	task.data[0] += 1
	if task.data[0] > task.data[1]:
		task.data[0] = 0
		task.data[2] += 1
		if task.data[2] & 1 != 0:
			if task.data[3] != task.data[7]:
				task.data[3] += task.data[5]
		elif task.data[4] != task.data[8]:
			task.data[4] += task.data[6]
		set_reg(BLDALPHA, (task.data[4] << 8 | task.data[3]) & 0xFFFF)
		if task.data[3] == task.data[7] and task.data[4] == task.data[8]:
			destroy_anim_visual_task(task_id)
			return


func anim_task_blend_mon_in_and_out(task: int) -> void: # `AnimTask_BlendMonInAndOut`
	var sprite_id: int = get_anim_battler_sprite_id(vm.args[0])
	if sprite_id == 255:
		destroy_anim_visual_task(task)
		return
	tasks[task].data[0] = 0x100 + sprites[sprite_id].palette * 16 + 1
	anim_task_blend_pal_in_and_out_setup(tasks[task])


func anim_task_blend_pal_in_and_out_setup(task: Gen3BattleTask) -> void: # `AnimTask_BlendPalInAndOutSetup`
	task.data[1] = vm.args[1]
	task.data[2] = 0
	task.data[3] = vm.args[2]
	task.data[4] = 0
	task.data[5] = vm.args[3]
	task.data[6] = 0
	task.data[7] = vm.args[4]
	task.run = anim_task_blend_mon_in_and_out_step


func anim_task_blend_mon_in_and_out_step(task_id: int) -> void: # `AnimTask_BlendMonInAndOut_Step`
	var task: Gen3BattleTask = tasks[task_id]
	task.data[4] += 1
	if task.data[4] >= task.data[5]:
		task.data[4] = 0
		if task.data[6] == 0:
			task.data[2] += 1
			palette.blend(task.data[0], 15, task.data[2], task.data[1])
			if task.data[2] == task.data[3]:
				task.data[6] = 1
		else:
			task.data[2] -= 1
			palette.blend(task.data[0], 15, task.data[2], task.data[1])
			if task.data[2] == 0:
				task.data[7] -= 1
				if task.data[7] != 0:
					task.data[4] = 0
					task.data[6] = 0
				else:
					destroy_anim_visual_task(task_id)
					return


func anim_task_blend_pal_in_and_out_by_tag(task: int) -> void: # `AnimTask_BlendPalInAndOutByTag`
	var palette_value: int = palette_of_tag(vm.args[0])
	if palette_value == 0xFF:
		destroy_anim_visual_task(task)
		return
	tasks[task].data[0] = palette_value * 0x10 + 0x101
	anim_task_blend_pal_in_and_out_setup(tasks[task])


func prepare_erupt_anim_task_data(task: Gen3BattleTask, sprite_id: int, x_scale_start: int, y_scale_start: int, x_scale_end: int, y_scale_end: int, duration: int) -> void: # `PrepareEruptAnimTaskData`
	task.data[8] = s16(duration)
	task.data[15] = sprite_id
	task.data[9] = x_scale_start
	task.data[10] = y_scale_start
	task.data[13] = x_scale_end
	task.data[14] = y_scale_end
	task.data[11] = s16((x_scale_end - x_scale_start) / duration)
	task.data[12] = s16((y_scale_end - y_scale_start) / duration)


func update_erupt_anim_task(task: Gen3BattleTask) -> int: # `UpdateEruptAnimTask`
	if task.data[8] == 0:
		return 0
	task.data[8] -= 1
	if task.data[8] != 0:
		task.data[9] += task.data[11]
		task.data[10] += task.data[12]
	else:
		task.data[9] = task.data[13]
		task.data[10] = task.data[14]
	set_sprite_rot_scale(task.data[15], task.data[9], task.data[10], 0)
	if task.data[8] != 0:
		set_battler_sprite_y_offset_from_y_scale(task.data[15])
	else:
		sprites[task.data[15]].y2 = 0
	return task.data[8]


func anim_task_get_frustration_power_level(task_id: int) -> void: # `AnimTask_GetFrustrationPowerLevel`
	var power_level: int = 0
	if vm.friendship <= 30:
		power_level = 0
	elif vm.friendship <= 100:
		power_level = 1
	elif vm.friendship <= 200:
		power_level = 2
	else:
		power_level = 3
	vm.args[7] = s16(power_level)
	destroy_anim_visual_task(task_id)


func anim_spinning_sparkle(sprite: Gen3BattleSprite) -> void: # `AnimSpinningSparkle`
	set_sprite_coords_to_anim_attacker_coords(sprite)
	if get_battler_side(vm.attacker) != 0:
		sprite.x -= vm.args[0]
	else:
		sprite.x += vm.args[0]
	sprite.y += vm.args[1]
	sprite.callback = run_stored_callback_when_anim_ends
	store_sprite_callback_in_data6(sprite, destroy_anim_sprite)


func anim_task_attacker_punch_with_trace(task_id: int) -> void: # `AnimTask_AttackerPunchWithTrace`
	var task: Gen3BattleTask = tasks[task_id]
	task.data[0] = get_anim_battler_sprite_id(ANIM_ATTACKER)
	task.data[1] = -8 if get_battler_side(vm.attacker) != B_SIDE_PLAYER else 8
	task.data[2] = 0
	task.data[3] = 0
	sprites[task.data[0]].x2 -= task.data[0]
	task.data[4] = palette.alloc_sprite(ANIM_TAG_BENT_SPOON)
	task.data[5] = 0
	var dest: int = (task.data[4] + 16) * 16 & 0xFFFF
	var src: int = (sprites[task.data[0]].palette + 16) * 16 & 0xFFFF
	task.data[6] = get_battler_sprite_subpriority(vm.attacker)
	if task.data[6] == 20 or task.data[6] == 40:
		task.data[6] = 2
	else:
		task.data[6] = 3
	show_palette(src, dest, 16)
	palette.blend(dest, 16, vm.args[1], vm.args[0])
	task.run = anim_task_attacker_punch_with_trace_step


func anim_task_attacker_punch_with_trace_step(task_id: int) -> void: # `AnimTask_AttackerPunchWithTrace_Step`
	var task: Gen3BattleTask = tasks[task_id]
	match task.data[2]:
		0:
			create_battler_trace(task, task_id)
			sprites[task.data[0]].x2 += task.data[1]
			task.data[3] += 1
			if task.data[3] == 5:
				task.data[3] -= 1
				task.data[2] += 1
		1:
			create_battler_trace(task, task_id)
			sprites[task.data[0]].x2 -= task.data[1]
			task.data[3] -= 1
			if task.data[3] == 0:
				sprites[task.data[0]].x2 = 0
				task.data[2] += 1
		2:
			if task.data[5] == 0:
				free_palette(ANIM_TAG_BENT_SPOON)
				destroy_anim_visual_task(task_id)


func create_battler_trace(task: Gen3BattleTask, task_id: int) -> void: # `CreateBattlerTrace`
	var sprite_id: int = clone_battler_sprite_with_blend(0)
	if sprite_id >= 0:
		sprites[sprite_id].priority = task.data[6]
		sprites[sprite_id].palette = task.data[4]
		sprites[sprite_id].data[0] = 8
		sprites[sprite_id].data[1] = task_id
		sprites[sprite_id].data[2] = sprite_id
		sprites[sprite_id].x2 = sprites[task.data[0]].x2
		sprites[sprite_id].callback = anim_battler_trace
		task.data[5] += 1


func anim_battler_trace(sprite: Gen3BattleSprite) -> void: # `AnimBattlerTrace`
	sprite.data[0] -= 1
	if sprite.data[0] == 0:
		tasks[sprite.data[1]].data[5] -= 1
		destroy_sprite_with_active_sheet(sprite)


func anim_weather_ball_up(sprite: Gen3BattleSprite) -> void: # `AnimWeatherBallUp`
	sprite.x = get_battler_sprite_coord(vm.attacker, COORD_X_2)
	sprite.y = get_battler_sprite_coord(vm.attacker, COORD_Y_PIC_OFFSET)
	if get_battler_side(vm.attacker) == B_SIDE_PLAYER:
		sprite.data[0] = 5
	else:
		sprite.data[0] = -10
	sprite.data[1] = -40
	sprite.callback = anim_weather_ball_up_step


func anim_weather_ball_up_step(sprite: Gen3BattleSprite) -> void: # `AnimWeatherBallUp_Step`
	sprite.data[2] += sprite.data[0]
	sprite.data[3] += sprite.data[1]
	sprite.x2 = sprite.data[2] / 10
	sprite.y2 = sprite.data[3] / 10
	if sprite.data[1] < -20:
		sprite.data[1] += 1
	if sprite.y + sprite.y2 < -32:
		destroy_anim_sprite(sprite)


func anim_weather_ball_down(sprite: Gen3BattleSprite) -> void: # `AnimWeatherBallDown`
	var x: int = 0
	sprite.data[0] = vm.args[2]
	sprite.data[2] = sprite.x + vm.args[4]
	sprite.data[4] = sprite.y + vm.args[5]
	if get_battler_side(vm.target) == B_SIDE_PLAYER:
		x = (vm.args[4] & 0xFFFF) + 30
		sprite.x += x
		sprite.y = vm.args[5] - 20
	else:
		x = (vm.args[4] & 0xFFFF) - 30
		sprite.x += x
		sprite.y = vm.args[5] - 80
	sprite.callback = start_anim_linear_translation
	store_sprite_callback_in_data6(sprite, destroy_anim_sprite)
