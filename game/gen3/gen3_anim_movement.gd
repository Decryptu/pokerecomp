class_name Gen3AnimMovement
extends Gen3AnimMotion # The battlers' own movements, as `battle_anim_*.c` writes them.

const B_POSITION_OPPONENT_LEFT: int = 1
const B_POSITION_OPPONENT_RIGHT: int = 3
const B_POSITION_PLAYER_LEFT: int = 0
const B_POSITION_PLAYER_RIGHT: int = 2
const B_SIDE_PLAYER: int = 0


func anim_task_shake_mon(task_id: int) -> void: # `AnimTask_ShakeMon`
	var sprite_id: int = get_anim_battler_sprite_id(vm.args[0])
	if sprite_id == 255:
		destroy_anim_visual_task(task_id)
		return
	sprites[sprite_id].x2 = vm.args[1]
	sprites[sprite_id].y2 = vm.args[2]
	tasks[task_id].data[0] = sprite_id
	tasks[task_id].data[1] = vm.args[3]
	tasks[task_id].data[2] = vm.args[4]
	tasks[task_id].data[3] = vm.args[4]
	tasks[task_id].data[4] = vm.args[1]
	tasks[task_id].data[5] = vm.args[2]
	tasks[task_id].run = anim_task_shake_mon_step
	tasks[task_id].run.call(task_id)


func anim_task_shake_mon_step(task_id: int) -> void: # `AnimTask_ShakeMon_Step`
	if tasks[task_id].data[3] == 0:
		if sprites[tasks[task_id].data[0]].x2 == 0:
			sprites[tasks[task_id].data[0]].x2 = tasks[task_id].data[4]
		else:
			sprites[tasks[task_id].data[0]].x2 = 0
		if sprites[tasks[task_id].data[0]].y2 == 0:
			sprites[tasks[task_id].data[0]].y2 = tasks[task_id].data[5]
		else:
			sprites[tasks[task_id].data[0]].y2 = 0
		tasks[task_id].data[3] = tasks[task_id].data[2]
		tasks[task_id].data[1] -= 1
		if tasks[task_id].data[1] == 0:
			sprites[tasks[task_id].data[0]].x2 = 0
			sprites[tasks[task_id].data[0]].y2 = 0
			destroy_anim_visual_task(task_id)
			return
	else:
		tasks[task_id].data[3] -= 1


func anim_task_shake_mon2(task_id: int) -> void: # `AnimTask_ShakeMon2`
	var sprite_id: int = 0
	var abort: bool = false
	var battler: int = 0
	if vm.args[0] < 4:
		sprite_id = get_anim_battler_sprite_id(vm.args[0])
		if sprite_id == 255:
			abort = true
	elif vm.args[0] != 8:
		match vm.args[0]:
			4:
				battler = get_battler_at_position(B_POSITION_PLAYER_LEFT)
			5:
				battler = get_battler_at_position(B_POSITION_PLAYER_RIGHT)
			6:
				battler = get_battler_at_position(B_POSITION_OPPONENT_LEFT)
			_:
				battler = get_battler_at_position(B_POSITION_OPPONENT_RIGHT)
		if not is_battler_sprite_visible(battler):
			abort = true
		sprite_id = vm.battler_sprites[battler]
	else:
		sprite_id = vm.battler_sprites[vm.attacker]
	if abort:
		destroy_anim_visual_task(task_id)
		return
	sprites[sprite_id].x2 = vm.args[1]
	sprites[sprite_id].y2 = vm.args[2]
	tasks[task_id].data[0] = sprite_id
	tasks[task_id].data[1] = vm.args[3]
	tasks[task_id].data[2] = vm.args[4]
	tasks[task_id].data[3] = vm.args[4]
	tasks[task_id].data[4] = vm.args[1]
	tasks[task_id].data[5] = vm.args[2]
	tasks[task_id].run = anim_task_shake_mon2_step
	tasks[task_id].run.call(task_id)


func anim_task_shake_mon2_step(task_id: int) -> void: # `AnimTask_ShakeMon2_Step`
	if tasks[task_id].data[3] == 0:
		if sprites[tasks[task_id].data[0]].x2 == tasks[task_id].data[4]:
			sprites[tasks[task_id].data[0]].x2 = -tasks[task_id].data[4]
		else:
			sprites[tasks[task_id].data[0]].x2 = tasks[task_id].data[4]
		if sprites[tasks[task_id].data[0]].y2 == tasks[task_id].data[5]:
			sprites[tasks[task_id].data[0]].y2 = -tasks[task_id].data[5]
		else:
			sprites[tasks[task_id].data[0]].y2 = tasks[task_id].data[5]
		tasks[task_id].data[3] = tasks[task_id].data[2]
		tasks[task_id].data[1] -= 1
		if tasks[task_id].data[1] == 0:
			sprites[tasks[task_id].data[0]].x2 = 0
			sprites[tasks[task_id].data[0]].y2 = 0
			destroy_anim_visual_task(task_id)
			return
	else:
		tasks[task_id].data[3] -= 1


func anim_task_shake_mon_in_place(task_id: int) -> void: # `AnimTask_ShakeMonInPlace`
	var sprite_id: int = get_anim_battler_sprite_id(vm.args[0])
	if sprite_id == 255:
		destroy_anim_visual_task(task_id)
		return
	sprites[sprite_id].x2 += vm.args[1]
	sprites[sprite_id].y2 += vm.args[2]
	tasks[task_id].data[0] = sprite_id
	tasks[task_id].data[1] = 0
	tasks[task_id].data[2] = vm.args[3]
	tasks[task_id].data[3] = 0
	tasks[task_id].data[4] = vm.args[4]
	tasks[task_id].data[5] = vm.args[1] * 2
	tasks[task_id].data[6] = vm.args[2] * 2
	tasks[task_id].run = anim_task_shake_mon_in_place_step
	tasks[task_id].run.call(task_id)


func anim_task_shake_mon_in_place_step(task_id: int) -> void: # `AnimTask_ShakeMonInPlace_Step`
	if tasks[task_id].data[3] == 0:
		if tasks[task_id].data[1] & 1 != 0:
			sprites[tasks[task_id].data[0]].x2 += tasks[task_id].data[5]
			sprites[tasks[task_id].data[0]].y2 += tasks[task_id].data[6]
		else:
			sprites[tasks[task_id].data[0]].x2 -= tasks[task_id].data[5]
			sprites[tasks[task_id].data[0]].y2 -= tasks[task_id].data[6]
		tasks[task_id].data[3] = tasks[task_id].data[4]
		tasks[task_id].data[1] += 1
		if tasks[task_id].data[1] >= tasks[task_id].data[2]:
			if tasks[task_id].data[1] & 1 != 0:
				sprites[tasks[task_id].data[0]].x2 += tasks[task_id].data[5] / 2
				sprites[tasks[task_id].data[0]].y2 += tasks[task_id].data[6] / 2
			else:
				sprites[tasks[task_id].data[0]].x2 -= tasks[task_id].data[5] / 2
				sprites[tasks[task_id].data[0]].y2 -= tasks[task_id].data[6] / 2
			destroy_anim_visual_task(task_id)
			return
	else:
		tasks[task_id].data[3] -= 1


func anim_task_shake_and_sink_mon(task_id: int) -> void: # `AnimTask_ShakeAndSinkMon`
	var sprite_id: int = get_anim_battler_sprite_id(vm.args[0])
	sprites[sprite_id].x2 = vm.args[1]
	tasks[task_id].data[0] = sprite_id
	tasks[task_id].data[1] = vm.args[1]
	tasks[task_id].data[2] = vm.args[2]
	tasks[task_id].data[3] = vm.args[3]
	tasks[task_id].data[4] = vm.args[4]
	tasks[task_id].run = anim_task_shake_and_sink_mon_step
	tasks[task_id].run.call(task_id)


func anim_task_shake_and_sink_mon_step(task_id: int) -> void: # `AnimTask_ShakeAndSinkMon_Step`
	var sprite_id: int = tasks[task_id].data[0]
	var x: int = tasks[task_id].data[1]
	tasks[task_id].data[8] += 1
	if tasks[task_id].data[2] == tasks[task_id].data[8] - 1:
		tasks[task_id].data[8] = 0
		if sprites[sprite_id].x2 == x:
			x = -x
		sprites[sprite_id].x2 += x
	tasks[task_id].data[1] = x
	tasks[task_id].data[9] += tasks[task_id].data[3]
	sprites[sprite_id].y2 = tasks[task_id].data[9] >> 8
	tasks[task_id].data[4] -= 1
	if tasks[task_id].data[4] == 0:
		destroy_anim_visual_task(task_id)
		return


func anim_task_translate_mon_elliptical(task_id: int) -> void: # `AnimTask_TranslateMonElliptical`
	var wave_period: int = 1
	var sprite_id: int = get_anim_battler_sprite_id(vm.args[0])
	if vm.args[4] > 5:
		vm.args[4] = 5
	for i: int in range(vm.args[4]):
		wave_period = (wave_period << 1) & 0xFF
	tasks[task_id].data[0] = sprite_id
	tasks[task_id].data[1] = vm.args[1]
	tasks[task_id].data[2] = vm.args[2]
	tasks[task_id].data[3] = vm.args[3]
	tasks[task_id].data[4] = wave_period
	tasks[task_id].run = anim_task_translate_mon_elliptical_step
	tasks[task_id].run.call(task_id)


func anim_task_translate_mon_elliptical_step(task_id: int) -> void: # `AnimTask_TranslateMonElliptical_Step`
	var sprite_id: int = tasks[task_id].data[0]
	sprites[sprite_id].x2 = sine(tasks[task_id].data[5], tasks[task_id].data[1])
	sprites[sprite_id].y2 = -cosine(tasks[task_id].data[5], tasks[task_id].data[2])
	sprites[sprite_id].y2 += tasks[task_id].data[2]
	tasks[task_id].data[5] += tasks[task_id].data[4]
	tasks[task_id].data[5] &= 0xFF
	if tasks[task_id].data[5] == 0:
		tasks[task_id].data[3] -= 1
	if tasks[task_id].data[3] == 0:
		sprites[sprite_id].x2 = 0
		sprites[sprite_id].y2 = 0
		destroy_anim_visual_task(task_id)
		return


func anim_task_translate_mon_elliptical_respect_side(task_id: int) -> void: # `AnimTask_TranslateMonEllipticalRespectSide`
	if get_battler_side(vm.attacker) != B_SIDE_PLAYER:
		vm.args[1] = -vm.args[1]
	anim_task_translate_mon_elliptical(task_id)


func do_horizontal_lunge(sprite: Gen3BattleSprite) -> void: # `DoHorizontalLunge`
	sprite.invisible = true
	if get_battler_side(vm.attacker) != B_SIDE_PLAYER:
		sprite.data[1] = -vm.args[1]
	else:
		sprite.data[1] = vm.args[1]
	sprite.data[0] = vm.args[0]
	sprite.data[2] = 0
	sprite.data[3] = vm.battler_sprites[vm.attacker]
	sprite.data[4] = vm.args[0]
	store_sprite_callback_in_data6(sprite, reverse_horizontal_lunge_direction)
	sprite.callback = translate_sprite_linear_by_id


func reverse_horizontal_lunge_direction(sprite: Gen3BattleSprite) -> void: # `ReverseHorizontalLungeDirection`
	sprite.data[0] = sprite.data[4]
	sprite.data[1] = -sprite.data[1]
	sprite.callback = translate_sprite_linear_by_id
	store_sprite_callback_in_data6(sprite, destroy_anim_sprite)


func do_vertical_dip(sprite: Gen3BattleSprite) -> void: # `DoVerticalDip`
	sprite.invisible = true
	var sprite_id: int = get_anim_battler_sprite_id(vm.args[2])
	sprite.data[0] = vm.args[0]
	sprite.data[1] = 0
	sprite.data[2] = vm.args[1]
	sprite.data[3] = sprite_id
	sprite.data[4] = vm.args[0]
	store_sprite_callback_in_data6(sprite, reverse_vertical_dip_direction)
	sprite.callback = translate_sprite_linear_by_id


func reverse_vertical_dip_direction(sprite: Gen3BattleSprite) -> void: # `ReverseVerticalDipDirection`
	sprite.data[0] = sprite.data[4]
	sprite.data[2] = -sprite.data[2]
	sprite.callback = translate_sprite_linear_by_id
	store_sprite_callback_in_data6(sprite, destroy_anim_sprite)


func slide_mon_to_original_pos(sprite: Gen3BattleSprite) -> void: # `SlideMonToOriginalPos`
	var mon_sprite_id: int = 0
	if vm.args[0] == 0:
		mon_sprite_id = vm.battler_sprites[vm.attacker]
	else:
		mon_sprite_id = vm.battler_sprites[vm.target]
	sprite.data[0] = vm.args[2]
	sprite.data[1] = sprites[mon_sprite_id].x + sprites[mon_sprite_id].x2
	sprite.data[2] = sprites[mon_sprite_id].x
	sprite.data[3] = sprites[mon_sprite_id].y + sprites[mon_sprite_id].y2
	sprite.data[4] = sprites[mon_sprite_id].y
	init_sprite_data_for_linear_translation(sprite)
	sprite.data[3] = 0
	sprite.data[4] = 0
	sprite.data[5] = sprites[mon_sprite_id].x2
	sprite.data[6] = sprites[mon_sprite_id].y2
	sprite.invisible = true
	if vm.args[1] == 1:
		sprite.data[2] = 0
	elif vm.args[1] == 2:
		sprite.data[1] = 0
	sprite.data[7] = vm.args[1]
	sprite.data[7] |= mon_sprite_id << 8
	sprite.callback = slide_mon_to_original_pos_step


func slide_mon_to_original_pos_step(sprite: Gen3BattleSprite) -> void: # `SlideMonToOriginalPos_Step`
	var lo: int = sprite.data[7] & 0xFF
	var mon_sprite_id: int = sprite.data[7] >> 8
	var mon_sprite: Gen3BattleSprite = sprites[mon_sprite_id]
	if sprite.data[0] == 0:
		if lo < 2:
			mon_sprite.x2 = 0
		if lo == 2 or lo == 0:
			mon_sprite.y2 = 0
		destroy_anim_sprite(sprite)
	else:
		sprite.data[0] -= 1
		sprite.data[3] += sprite.data[1]
		sprite.data[4] += sprite.data[2]
		mon_sprite.x2 = s8(sprite.data[3] >> 8) + sprite.data[5]
		mon_sprite.y2 = s8(sprite.data[4] >> 8) + sprite.data[6]


func slide_mon_to_offset(sprite: Gen3BattleSprite) -> void: # `SlideMonToOffset`
	var battler: int = 0
	if vm.args[0] == 0:
		battler = vm.attacker
	else:
		battler = vm.target
	var mon_sprite_id: int = vm.battler_sprites[battler]
	if get_battler_side(battler) != B_SIDE_PLAYER:
		vm.args[1] = -vm.args[1]
		if vm.args[3] == 1:
			vm.args[2] = -vm.args[2]
	sprite.data[0] = vm.args[4]
	sprite.data[1] = sprites[mon_sprite_id].x
	sprite.data[2] = sprites[mon_sprite_id].x + vm.args[1]
	sprite.data[3] = sprites[mon_sprite_id].y
	sprite.data[4] = sprites[mon_sprite_id].y + vm.args[2]
	init_sprite_data_for_linear_translation(sprite)
	sprite.data[3] = 0
	sprite.data[4] = 0
	sprite.data[5] = mon_sprite_id
	sprite.invisible = true
	store_sprite_callback_in_data6(sprite, destroy_anim_sprite)
	sprite.callback = translate_sprite_linear_by_id_fixed_point


func slide_mon_to_offset_and_back(sprite: Gen3BattleSprite) -> void: # `SlideMonToOffsetAndBack`
	var battler: int = 0
	sprite.invisible = true
	if vm.args[0] == ANIM_ATTACKER:
		battler = vm.attacker
	else:
		battler = vm.target
	var sprite_id: int = vm.battler_sprites[battler]
	if get_battler_side(battler) != 0:
		vm.args[1] = -vm.args[1]
		if vm.args[3] == 1:
			vm.args[2] = -vm.args[2]
	sprite.data[0] = vm.args[4]
	sprite.data[1] = sprites[sprite_id].x + sprites[sprite_id].x2
	sprite.data[2] = sprite.data[1] + vm.args[1]
	sprite.data[3] = sprites[sprite_id].y + sprites[sprite_id].y2
	sprite.data[4] = sprite.data[3] + vm.args[2]
	init_sprite_data_for_linear_translation(sprite)
	sprite.data[3] = sprites[sprite_id].x2 << 8
	sprite.data[4] = sprites[sprite_id].y2 << 8
	sprite.data[5] = sprite_id
	sprite.data[6] = vm.args[5]
	if vm.args[5] == 0:
		store_sprite_callback_in_data6(sprite, destroy_anim_sprite)
	else:
		store_sprite_callback_in_data6(sprite, slide_mon_to_offset_and_back_end)
	sprite.callback = translate_sprite_linear_by_id_fixed_point


func slide_mon_to_offset_and_back_end(sprite: Gen3BattleSprite) -> void: # `SlideMonToOffsetAndBack_End`
	sprites[sprite.data[5]].x2 = 0
	sprites[sprite.data[5]].y2 = 0
	destroy_anim_sprite(sprite)


func anim_task_wind_up_lunge(task_id: int) -> void: # `AnimTask_WindUpLunge`
	var wave_period: int = 0x8000 / vm.args[3]
	if get_battler_side(vm.attacker) != B_SIDE_PLAYER:
		vm.args[1] = -vm.args[1]
		vm.args[5] = -vm.args[5]
	tasks[task_id].data[0] = get_anim_battler_sprite_id(vm.args[0])
	tasks[task_id].data[1] = (vm.args[1] << 8) / vm.args[3]
	tasks[task_id].data[2] = vm.args[2]
	tasks[task_id].data[3] = vm.args[3]
	tasks[task_id].data[4] = vm.args[4]
	tasks[task_id].data[5] = (vm.args[5] << 8) / vm.args[6]
	tasks[task_id].data[6] = vm.args[6]
	tasks[task_id].data[7] = wave_period
	tasks[task_id].run = anim_task_wind_up_lunge_step1


func anim_task_wind_up_lunge_step1(task_id: int) -> void: # `AnimTask_WindUpLunge_Step1`
	var sprite_id: int = tasks[task_id].data[0]
	tasks[task_id].data[11] += tasks[task_id].data[1]
	sprites[sprite_id].x2 = tasks[task_id].data[11] >> 8
	sprites[sprite_id].y2 = sine(tasks[task_id].data[10] >> 8 & 0xFF, tasks[task_id].data[2])
	tasks[task_id].data[10] += tasks[task_id].data[7]
	tasks[task_id].data[3] -= 1
	if tasks[task_id].data[3] == 0:
		tasks[task_id].run = anim_task_wind_up_lunge_step2


func anim_task_wind_up_lunge_step2(task_id: int) -> void: # `AnimTask_WindUpLunge_Step2`
	var sprite_id: int = 0
	if tasks[task_id].data[4] > 0:
		tasks[task_id].data[4] -= 1
	else:
		sprite_id = tasks[task_id].data[0]
		tasks[task_id].data[12] += tasks[task_id].data[5]
		sprites[sprite_id].x2 = (tasks[task_id].data[12] >> 8) + (tasks[task_id].data[11] >> 8)
		tasks[task_id].data[6] -= 1
		if tasks[task_id].data[6] == 0:
			destroy_anim_visual_task(task_id)
			return


func anim_task_slide_off_screen(task_id: int) -> void: # `AnimTask_SlideOffScreen`
	var sprite_id: int = 0
	match vm.args[0]:
		ANIM_ATTACKER, ANIM_TARGET:
			sprite_id = get_anim_battler_sprite_id(vm.args[0])
		ANIM_ATK_PARTNER:
			if not is_battler_sprite_visible(vm.attacker ^ 2):
				destroy_anim_visual_task(task_id)
				return
			sprite_id = vm.battler_sprites[vm.attacker ^ 2]
		ANIM_DEF_PARTNER:
			if not is_battler_sprite_visible(vm.target ^ 2):
				destroy_anim_visual_task(task_id)
				return
			sprite_id = vm.battler_sprites[vm.target ^ 2]
		_:
			destroy_anim_visual_task(task_id)
			return
	tasks[task_id].data[0] = sprite_id
	if get_battler_side(vm.target) != B_SIDE_PLAYER:
		tasks[task_id].data[1] = vm.args[1]
	else:
		tasks[task_id].data[1] = -vm.args[1]
	tasks[task_id].run = anim_task_slide_off_screen_step


func anim_task_slide_off_screen_step(task_id: int) -> void: # `AnimTask_SlideOffScreen_Step`
	var sprite_id: int = tasks[task_id].data[0]
	sprites[sprite_id].x2 += tasks[task_id].data[1]
	if sprites[sprite_id].x2 + sprites[sprite_id].x < -32 or sprites[sprite_id].x2 + sprites[sprite_id].x > 272:
		destroy_anim_visual_task(task_id)
		return


func anim_task_sway_mon(task_id: int) -> void: # `AnimTask_SwayMon`
	if get_battler_side(vm.attacker) != B_SIDE_PLAYER:
		vm.args[1] = -vm.args[1]
	var sprite_id: int = get_anim_battler_sprite_id(vm.args[4])
	tasks[task_id].data[0] = vm.args[0]
	tasks[task_id].data[1] = vm.args[1]
	tasks[task_id].data[2] = vm.args[2]
	tasks[task_id].data[3] = vm.args[3]
	tasks[task_id].data[4] = sprite_id
	if vm.args[4] == 0:
		tasks[task_id].data[5] = vm.attacker
	else:
		tasks[task_id].data[5] = vm.target
	tasks[task_id].data[12] = 1
	tasks[task_id].run = anim_task_sway_mon_step


func anim_task_sway_mon_step(task_id: int) -> void: # `AnimTask_SwayMonStep`
	var sprite_id: int = tasks[task_id].data[4]
	var sine_index: int = tasks[task_id].data[10] + tasks[task_id].data[2] & 0xFFFF
	tasks[task_id].data[10] = sine_index
	var wave_index: int = sine_index >> 8
	var sine_value: int = sine(wave_index, tasks[task_id].data[1])
	if tasks[task_id].data[0] == 0:
		sprites[sprite_id].x2 = sine_value
	elif get_battler_side(tasks[task_id].data[5]) == B_SIDE_PLAYER:
		sprites[sprite_id].y2 = sine_value if sine_value >= 0 else -sine_value
	else:
		sprites[sprite_id].y2 = -sine_value if sine_value >= 0 else sine_value
	if wave_index >= 0x80 and tasks[task_id].data[11] == 0 and tasks[task_id].data[12] == 1 or wave_index < 0x7F and tasks[task_id].data[11] == 1 and tasks[task_id].data[12] == 0:
		tasks[task_id].data[11] ^= 1
		tasks[task_id].data[12] ^= 1
		tasks[task_id].data[3] -= 1
		if tasks[task_id].data[3] == 0:
			sprites[sprite_id].x2 = 0
			sprites[sprite_id].y2 = 0
			destroy_anim_visual_task(task_id)
			return


func anim_task_scale_mon_and_restore(task_id: int) -> void: # `AnimTask_ScaleMonAndRestore`
	var sprite_id: int = get_anim_battler_sprite_id(vm.args[3])
	prepare_battler_sprite_for_rot_scale(sprite_id, vm.args[4])
	tasks[task_id].data[0] = vm.args[0]
	tasks[task_id].data[1] = vm.args[1]
	tasks[task_id].data[2] = vm.args[2]
	tasks[task_id].data[3] = vm.args[2]
	tasks[task_id].data[4] = sprite_id
	tasks[task_id].data[10] = 0x100
	tasks[task_id].data[11] = 0x100
	tasks[task_id].run = anim_task_scale_mon_and_restore_step


func anim_task_scale_mon_and_restore_step(task_id: int) -> void: # `AnimTask_ScaleMonAndRestore_Step`
	tasks[task_id].data[10] += tasks[task_id].data[0]
	tasks[task_id].data[11] += tasks[task_id].data[1]
	var sprite_id: int = tasks[task_id].data[4]
	set_sprite_rot_scale(sprite_id, tasks[task_id].data[10], tasks[task_id].data[11], 0)
	tasks[task_id].data[2] -= 1
	if tasks[task_id].data[2] == 0:
		if tasks[task_id].data[3] > 0:
			tasks[task_id].data[0] = -tasks[task_id].data[0]
			tasks[task_id].data[1] = -tasks[task_id].data[1]
			tasks[task_id].data[2] = tasks[task_id].data[3]
			tasks[task_id].data[3] = 0
		else:
			reset_sprite_rot_scale(sprite_id)
			destroy_anim_visual_task(task_id)
			return


func anim_task_rotate_mon_sprite_to_side(task_id: int) -> void: # `AnimTask_RotateMonSpriteToSide`
	var sprite_id: int = get_anim_battler_sprite_id(vm.args[2])
	prepare_battler_sprite_for_rot_scale(sprite_id, ST_OAM_OBJ_NORMAL)
	tasks[task_id].data[1] = 0
	tasks[task_id].data[2] = vm.args[0]
	if vm.args[3] != 1:
		tasks[task_id].data[3] = 0
	else:
		tasks[task_id].data[3] = vm.args[0] * vm.args[1]
	tasks[task_id].data[4] = vm.args[1]
	tasks[task_id].data[5] = sprite_id
	tasks[task_id].data[6] = vm.args[3]
	if vm.args[2] == ANIM_ATTACKER:
		tasks[task_id].data[7] = int(get_battler_side(vm.attacker) == B_SIDE_PLAYER)
	else:
		tasks[task_id].data[7] = int(get_battler_side(vm.target) == B_SIDE_PLAYER)
	if tasks[task_id].data[7] != 0:
		tasks[task_id].data[3] *= -1
		tasks[task_id].data[4] *= -1
	tasks[task_id].run = anim_task_rotate_mon_sprite_to_side_step


func anim_task_rotate_mon_to_side_and_restore(task_id: int) -> void: # `AnimTask_RotateMonToSideAndRestore`
	var sprite_id: int = get_anim_battler_sprite_id(vm.args[2])
	prepare_battler_sprite_for_rot_scale(sprite_id, ST_OAM_OBJ_NORMAL)
	tasks[task_id].data[1] = 0
	tasks[task_id].data[2] = vm.args[0]
	if vm.args[2] == ANIM_ATTACKER:
		if get_battler_side(vm.attacker) != 0:
			vm.args[1] = -vm.args[1]
	elif get_battler_side(vm.target) != 0:
		vm.args[1] = -vm.args[1]
	if vm.args[3] != 1:
		tasks[task_id].data[3] = 0
	else:
		tasks[task_id].data[3] = vm.args[0] * vm.args[1]
	tasks[task_id].data[4] = vm.args[1]
	tasks[task_id].data[5] = sprite_id
	tasks[task_id].data[6] = vm.args[3]
	tasks[task_id].data[7] = 1
	tasks[task_id].data[3] *= -1
	tasks[task_id].data[4] *= -1
	tasks[task_id].run = anim_task_rotate_mon_sprite_to_side_step


func anim_task_rotate_mon_sprite_to_side_step(task_id: int) -> void: # `AnimTask_RotateMonSpriteToSide_Step`
	tasks[task_id].data[3] += tasks[task_id].data[4]
	set_sprite_rot_scale(tasks[task_id].data[5], 0x100, 0x100, tasks[task_id].data[3])
	if tasks[task_id].data[7] != 0:
		set_battler_sprite_y_offset_from_rotation(tasks[task_id].data[5])
	tasks[task_id].data[1] += 1
	if tasks[task_id].data[1] >= tasks[task_id].data[2]:
		match tasks[task_id].data[6]:
			1:
				reset_sprite_rot_scale(tasks[task_id].data[5])
				destroy_anim_visual_task(task_id)
				return
			2:
				tasks[task_id].data[1] = 0
				tasks[task_id].data[4] *= -1
				tasks[task_id].data[6] = 1
			_:
				destroy_anim_visual_task(task_id)
				return


func anim_task_shake_target_based_on_move_power_or_dmg(task_id: int) -> void: # `AnimTask_ShakeTargetBasedOnMovePowerOrDmg`
	if vm.args[0] == 0:
		tasks[task_id].data[15] = vm.power / 12
		if tasks[task_id].data[15] < 1:
			tasks[task_id].data[15] = 1
		if tasks[task_id].data[15] > 16:
			tasks[task_id].data[15] = 16
	else:
		tasks[task_id].data[15] = vm.damage / 12
		if tasks[task_id].data[15] < 1:
			tasks[task_id].data[15] = 1
		if tasks[task_id].data[15] > 16:
			tasks[task_id].data[15] = 16
	tasks[task_id].data[14] = tasks[task_id].data[15] / 2
	tasks[task_id].data[13] = tasks[task_id].data[14] + (tasks[task_id].data[15] & 1)
	tasks[task_id].data[12] = 0
	tasks[task_id].data[10] = vm.args[3]
	tasks[task_id].data[11] = vm.args[4]
	tasks[task_id].data[7] = get_anim_battler_sprite_id(ANIM_TARGET)
	tasks[task_id].data[8] = sprites[tasks[task_id].data[7]].x2
	tasks[task_id].data[9] = sprites[tasks[task_id].data[7]].y2
	tasks[task_id].data[0] = 0
	tasks[task_id].data[1] = vm.args[1]
	tasks[task_id].data[2] = vm.args[2]
	tasks[task_id].run = anim_task_shake_target_based_on_move_power_or_dmg_step


func anim_task_shake_target_based_on_move_power_or_dmg_step(task_id: int) -> void: # `AnimTask_ShakeTargetBasedOnMovePowerOrDmg_Step`
	var task: Gen3BattleTask = tasks[task_id]
	task.data[0] += 1
	if task.data[0] > task.data[1]:
		task.data[0] = 0
		task.data[12] = task.data[12] + 1 & 1
		if task.data[10] != 0:
			if task.data[12] != 0:
				sprites[task.data[7]].x2 = task.data[8] + task.data[13]
			else:
				sprites[task.data[7]].x2 = task.data[8] - task.data[14]
		if task.data[11] != 0:
			if task.data[12] != 0:
				sprites[task.data[7]].y2 = task.data[15]
			else:
				sprites[task.data[7]].y2 = 0
		task.data[2] -= 1
		if task.data[2] == 0:
			sprites[task.data[7]].x2 = 0
			sprites[task.data[7]].y2 = 0
			destroy_anim_visual_task(task_id)
			return
