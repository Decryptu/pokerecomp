class_name Gen3AnimSpotlight
extends Gen3AnimMotion # Eyes, spotlights, sunbeams and swallowing, as `battle_anim_*.c` writes them.

const B_SIDE_OPPONENT: int = 1
const SE_M_ENCORE: int = 222
const SE_M_METRONOME: int = 186
const SE_M_MORNING_SUN: int = 228


func anim_black_smoke(sprite: Gen3BattleSprite) -> void: # `AnimBlackSmoke`
	sprite.x += vm.args[0]
	sprite.y += vm.args[1]
	if vm.args[3] == 0:
		sprite.data[0] = vm.args[2]
	else:
		sprite.data[0] = -vm.args[2]
	sprite.data[1] = vm.args[4]
	sprite.callback = anim_black_smoke_step


func anim_black_smoke_step(sprite: Gen3BattleSprite) -> void: # `AnimBlackSmoke_Step`
	if sprite.data[1] > 0:
		sprite.x2 = sprite.data[2] >> 8
		sprite.data[2] += sprite.data[0]
		sprite.invisible = not sprite.invisible
		sprite.data[1] -= 1
	else:
		destroy_anim_sprite(sprite)


func anim_task_smokescreen_impact(task_id: int) -> void: # `AnimTask_SmokescreenImpact`
	vm.of(&"impact").smokescreen_impact(get_battler_sprite_coord(vm.target, COORD_X_2) + 8, get_battler_sprite_coord(vm.target, COORD_Y_PIC_OFFSET) + 8, false)
	destroy_anim_visual_task(task_id)


func anim_white_halo(sprite: Gen3BattleSprite) -> void: # `AnimWhiteHalo`
	sprite.data[0] = 90
	sprite.callback = wait_anim_for_duration
	sprite.data[1] = 7
	store_sprite_callback_in_data6(sprite, anim_white_halo_step1)
	set_reg(BLDCNT, 0x3F40)
	set_reg(BLDALPHA, (16 - sprite.data[1] << 8 | sprite.data[1]) & 0xFFFF)


func anim_white_halo_step1(sprite: Gen3BattleSprite) -> void: # `AnimWhiteHalo_Step1`
	set_reg(BLDALPHA, (16 - sprite.data[1] << 8 | sprite.data[1]) & 0xFFFF)
	sprite.data[1] -= 1
	if sprite.data[1] < 0:
		sprite.invisible = true
		sprite.callback = anim_white_halo_step2


func anim_white_halo_step2(sprite: Gen3BattleSprite) -> void: # `AnimWhiteHalo_Step2`
	set_reg(BLDCNT, 0)
	set_reg(BLDALPHA, 0)
	destroy_anim_sprite(sprite)


func anim_teal_alert(sprite: Gen3BattleSprite) -> void: # `AnimTealAlert`
	var x: int = get_battler_sprite_coord(vm.target, COORD_X_2)
	var y: int = get_battler_sprite_coord(vm.target, COORD_Y_PIC_OFFSET)
	init_sprite_pos_to_anim_target(sprite, true)
	var rotation: int = arc_tan2_neg(sprite.x - x, sprite.y - y)
	rotation = (rotation + (0xA000 if is_contest() else 0x6000)) & 0xFFFF
	try_set_sprite_rot_scale(sprite, false, 0x100, 0x100, rotation)
	sprite.data[0] = vm.args[2]
	sprite.data[2] = x
	sprite.data[4] = y
	sprite.callback = start_anim_linear_translation
	store_sprite_callback_in_data6(sprite, destroy_anim_sprite)


func anim_mean_look_eye(sprite: Gen3BattleSprite) -> void: # `AnimMeanLookEye`
	set_reg(BLDCNT, 0x3F40)
	set_reg(BLDALPHA, 0x1000)
	sprite.data[0] = 4
	sprite.callback = anim_mean_look_eye_step1


func anim_mean_look_eye_step1(sprite: Gen3BattleSprite) -> void: # `AnimMeanLookEye_Step1`
	set_reg(BLDALPHA, (16 - sprite.data[0] << 8 | sprite.data[0]) & 0xFFFF)
	if sprite.data[1] != 0:
		sprite.data[0] -= 1
	else:
		sprite.data[0] += 1
	if sprite.data[0] == 15 or sprite.data[0] == 4:
		sprite.data[1] ^= 1
	sprite.data[2] += 1
	if sprite.data[2] - 1 > 70:
		set_reg(BLDCNT, 0)
		set_reg(BLDALPHA, 0)
		sprite.start_affine(1)
		sprite.data[2] = 0
		sprite.invisible = true
		sprite.affine.paused = true
		sprite.callback = anim_mean_look_eye_step2


func anim_mean_look_eye_step2(sprite: Gen3BattleSprite) -> void: # `AnimMeanLookEye_Step2`
	sprite.data[2] += 1
	if sprite.data[2] - 1 > 9:
		sprite.invisible = false
		sprite.affine.paused = false
		if sprite.affine.ended:
			sprite.callback = anim_mean_look_eye_step3


func anim_mean_look_eye_step3(sprite: Gen3BattleSprite) -> void: # `AnimMeanLookEye_Step3`
	match sprite.data[3]:
		0, 1:
			sprite.x2 = 1
			sprite.y2 = 0
		2, 3:
			sprite.x2 = -1
			sprite.y2 = 0
		4, 5:
			sprite.x2 = 0
			sprite.y2 = 1
		_:
			sprite.x2 = 0
			sprite.y2 = -1
	sprite.data[3] += 1
	if sprite.data[3] > 7:
		sprite.data[3] = 0
	sprite.data[4] += 1
	if sprite.data[4] - 1 > 15:
		sprite.data[0] = 16
		sprite.data[1] = 0
		set_reg(BLDCNT, 0x3F40)
		set_reg(BLDALPHA, (0 | sprite.data[0]) & 0xFFFF)
		sprite.callback = anim_mean_look_eye_step4


func anim_mean_look_eye_step4(sprite: Gen3BattleSprite) -> void: # `AnimMeanLookEye_Step4`
	set_reg(BLDALPHA, (16 - sprite.data[0] << 8 | sprite.data[0]) & 0xFFFF)
	sprite.data[1] += 1
	if sprite.data[1] - 1 > 1:
		sprite.data[0] -= 1
		sprite.data[1] = 0
	if sprite.data[0] == 0:
		sprite.invisible = true
	if sprite.data[0] < 0:
		set_reg(BLDCNT, 0)
		set_reg(BLDALPHA, 0)
		destroy_anim_sprite(sprite)


func anim_task_set_psychic_background(task_id: int) -> void: # `AnimTask_SetPsychicBackground`
	tasks[task_id].run = set_psychic_background_step
	vm.visual_tasks -= 1


func set_psychic_background_step(task_id: int) -> void: # `SetPsychicBackground_Step`
	var last_color: int = 0
	var palette_index: int = get_battle_bg_palette_num()
	tasks[task_id].data[5] += 1
	if tasks[task_id].data[5] == 4:
		last_color = palette.faded_color(0 + palette_index * 16 + 11)
		for i: int in range(10, 0, -1):
			palette.set_faded(0 + palette_index * 16 + i + 1, palette.faded_color(0 + palette_index * 16 + i))
		palette.set_faded(0 + palette_index * 16 + 1, last_color)
		tasks[task_id].data[5] = 0
	if vm.args[7] & 0xFFFF == 0xFFFF:
		stage.destroy_task(task_id)


func anim_task_fade_screen_to_white(task_id: int) -> void: # `AnimTask_FadeScreenToWhite`
	tasks[task_id].run = fade_screen_to_white_step
	vm.visual_tasks -= 1


func fade_screen_to_white_step(task_id: int) -> void: # `FadeScreenToWhite_Step`
	var last_color: int = 0
	var palette_index: int = get_battle_bg_palette_num()
	tasks[task_id].data[5] += 1
	if tasks[task_id].data[5] == 4:
		last_color = palette.faded_color(0 + palette_index * 16 + 11)
		for i: int in range(10, 0, -1):
			palette.set_faded(0 + palette_index * 16 + i + 1, palette.faded_color(0 + palette_index * 16 + i))
		palette.set_faded(0 + palette_index * 16 + 1, last_color)
		last_color = palette.unfaded_color(0 + palette_index * 16 + 11)
		for i: int in range(10, 0, -1):
			palette.set_unfaded(0 + palette_index * 16 + i + 1, palette.unfaded_color(0 + palette_index * 16 + i))
		palette.set_unfaded(0 + palette_index * 16 + 1, last_color)
		tasks[task_id].data[5] = 0
	if vm.args[7] & 0xFFFF == 0xFFFF:
		stage.destroy_task(task_id)


func anim_spikes(sprite: Gen3BattleSprite) -> void: # `AnimSpikes`
	init_sprite_pos_to_anim_attacker(sprite, true)
	var found: Vector2i = set_average_battler_positions(vm.target, 0)
	var x: int = found.x
	var y: int = found.y
	if get_battler_side(vm.attacker) != B_SIDE_PLAYER:
		vm.args[2] = -vm.args[2]
	sprite.data[0] = vm.args[4]
	sprite.data[2] = x + vm.args[2]
	sprite.data[4] = y + vm.args[3]
	sprite.data[5] = -50
	init_anim_arc_translation(sprite)
	sprite.callback = anim_spikes_step1


func anim_spikes_step1(sprite: Gen3BattleSprite) -> void: # `AnimSpikes_Step1`
	if translate_anim_horizontal_arc(sprite):
		sprite.data[0] = 30
		sprite.data[1] = 0
		sprite.callback = wait_anim_for_duration
		store_sprite_callback_in_data6(sprite, anim_spikes_step2)


func anim_spikes_step2(sprite: Gen3BattleSprite) -> void: # `AnimSpikes_Step2`
	if sprite.data[1] & 1 != 0:
		sprite.invisible = not sprite.invisible
	sprite.data[1] += 1
	if sprite.data[1] == 16:
		destroy_anim_sprite(sprite)


func anim_leer(sprite: Gen3BattleSprite) -> void: # `AnimLeer`
	set_sprite_coords_to_anim_attacker_coords(sprite)
	set_anim_sprite_initial_x_offset(sprite, vm.args[0])
	sprite.y += vm.args[1]
	sprite.callback = run_stored_callback_when_anim_ends
	store_sprite_callback_in_data6(sprite, destroy_anim_sprite)


func anim_letter_z(sprite: Gen3BattleSprite) -> void: # `AnimLetterZ`
	if sprite.data[0] == 0:
		set_sprite_coords_to_anim_attacker_coords(sprite)
		set_anim_sprite_initial_x_offset(sprite, vm.args[0])
		if get_battler_side(vm.attacker) == B_SIDE_PLAYER:
			sprite.data[1] = vm.args[2]
			sprite.data[2] = vm.args[3]
		else:
			sprite.data[1] = -1 * vm.args[2]
			sprite.data[2] = vm.args[3] if is_contest() else -1 * vm.args[3]
	sprite.data[0] += 1
	var var0: int = sprite.data[0] * 20 & 0xFF
	sprite.data[3] += sprite.data[1]
	sprite.data[4] += sprite.data[2]
	sprite.x2 = sprite.data[3] / 2
	sprite.y2 = sine(var0 & 0xFF, 5) + sprite.data[4] / 2
	if sprite.x + sprite.x2 & 0xFFFF > 240:
		destroy_anim_sprite(sprite)


func anim_fang(sprite: Gen3BattleSprite) -> void: # `AnimFang`
	if sprite.anim.ended:
		destroy_anim_sprite(sprite)


func anim_task_is_target_player_side(task_id: int) -> void: # `AnimTask_IsTargetPlayerSide`
	if get_battler_side(vm.target) == B_SIDE_OPPONENT:
		vm.args[7] = 0
	else:
		vm.args[7] = 1
	destroy_anim_visual_task(task_id)


func anim_task_is_healing_move(task_id: int) -> void: # `AnimTask_IsHealingMove`
	if vm.damage > 0:
		vm.args[7] = 0
	else:
		vm.args[7] = 1
	destroy_anim_visual_task(task_id)


func anim_spotlight(sprite: Gen3BattleSprite) -> void: # `AnimSpotlight`
	set_reg(WINOUT, 0x1F3F)
	set_reg_bits(DISPCNT, 0x8000)
	stage.win_h[0] = 0
	stage.win_v[0] = 0
	set_reg(WIN0H, stage.win_h[0])
	set_reg(WIN0V, stage.win_v[0])
	init_sprite_pos_to_anim_target(sprite, false)
	sprite.blend = ST_OAM_OBJ_WINDOW
	sprite.invisible = true
	sprite.callback = anim_spotlight_step1


func anim_spotlight_step1(sprite: Gen3BattleSprite) -> void: # `AnimSpotlight_Step1`
	match sprite.data[0]:
		0:
			sprite.invisible = false
			if sprite.affine.ended:
				sprite.data[0] += 1
		1, 3:
			sprite.data[1] += 117
			sprite.x2 = sprite.data[1] >> 8
			sprite.data[2] += 1
			if sprite.data[2] == 21:
				sprite.data[2] = 0
				sprite.data[0] += 1
		2:
			sprite.data[1] -= 117
			sprite.x2 = sprite.data[1] >> 8
			sprite.data[2] += 1
			if sprite.data[2] == 41:
				sprite.data[2] = 0
				sprite.data[0] += 1
		4:
			sprite.affine.change(1)
			sprite.data[0] += 1
		5:
			if sprite.affine.ended:
				sprite.invisible = true
				sprite.callback = anim_spotlight_step2


func anim_spotlight_step2(sprite: Gen3BattleSprite) -> void: # `AnimSpotlight_Step2`
	set_reg(WINOUT, 0x3F3F)
	set_reg(DISPCNT, get_reg(DISPCNT) ^ 0x8000)
	destroy_anim_sprite(sprite)


func anim_clapping_hand(sprite: Gen3BattleSprite) -> void: # `AnimClappingHand`
	if vm.args[3] == 0:
		sprite.x = get_battler_sprite_coord(vm.attacker, COORD_X)
		sprite.y = get_battler_sprite_coord(vm.attacker, COORD_Y)
	sprite.x += vm.args[0]
	sprite.y += vm.args[1]
	sprite.tile = (sprite.tile + 16) & 0xFFFF
	if vm.args[2] == 0:
		sprite.mirror = Gen3BattleSprite.FLIP_H
		sprite.x2 = -12
		sprite.data[1] = 2
	else:
		sprite.x2 = 12
		sprite.data[1] = -2
	sprite.data[0] = vm.args[4]
	if sprite.data[3] != 255:
		sprite.data[3] = vm.args[2]
	sprite.callback = anim_clapping_hand_step


func anim_clapping_hand_step(sprite: Gen3BattleSprite) -> void: # `AnimClappingHand_Step`
	if sprite.data[2] == 0:
		sprite.x2 += sprite.data[1]
		if sprite.x2 == 0:
			sprite.data[2] += 1
			if sprite.data[3] == 0:
				play(SE_M_ENCORE, battle_anim_adjust_panning(SOUND_PAN_ATTACKER))
	else:
		sprite.x2 -= sprite.data[1]
		if (-sprite.x2 if sprite.x2 < 0 else sprite.x2) == 12:
			sprite.data[0] -= 1
			sprite.data[2] -= 1
	if sprite.data[0] == 0:
		destroy_anim_sprite(sprite)


func anim_clapping_hand2(sprite: Gen3BattleSprite) -> void: # `AnimClappingHand2`
	sprite.blend = ST_OAM_OBJ_WINDOW
	sprite.data[3] = 255
	anim_clapping_hand(sprite)


func anim_task_create_spotlight(task_id: int) -> void: # `AnimTask_CreateSpotlight`
	set_reg(WININ, 0x1F3F)
	stage.win_h[1] = 0x98F0 if is_contest() else 240
	stage.win_v[1] = 160 if is_contest() else 0x78A0
	set_reg_bits(DISPCNT, 0x4000)
	destroy_anim_visual_task(task_id)


func anim_task_remove_spotlight(task_id: int) -> void: # `AnimTask_RemoveSpotlight`
	set_reg(WININ, 0x3F3F)
	stage.win_h[1] = 0
	stage.win_v[1] = 0
	if not is_contest():
		clear_reg_bits(DISPCNT, 0x4000)
	destroy_anim_visual_task(task_id)


func anim_rapid_spin(sprite: Gen3BattleSprite) -> void: # `AnimRapidSpin`
	if vm.args[0] == 0:
		sprite.x = get_battler_sprite_coord(vm.attacker, COORD_X) + vm.args[1]
		sprite.y = get_battler_sprite_coord(vm.attacker, COORD_Y)
	else:
		sprite.x = get_battler_sprite_coord(vm.target, COORD_X) + vm.args[1]
		sprite.y = get_battler_sprite_coord(vm.target, COORD_Y)
	sprite.y2 = vm.args[2]
	sprite.data[0] = int(sprite.y2 > vm.args[3])
	sprite.data[1] = 0
	sprite.data[2] = vm.args[4]
	sprite.data[3] = vm.args[5]
	sprite.data[4] = vm.args[3]
	sprite.callback = anim_rapid_spin_step


func anim_rapid_spin_step(sprite: Gen3BattleSprite) -> void: # `AnimRapidSpin_Step`
	sprite.data[1] = sprite.data[1] + sprite.data[2] & 0xFF
	sprite.x2 = SINE[sprite.data[1]] >> 4
	sprite.y2 += sprite.data[3]
	if sprite.data[0] != 0:
		if sprite.y2 < sprite.data[4]:
			destroy_anim_sprite(sprite)
	elif sprite.y2 > sprite.data[4]:
		destroy_anim_sprite(sprite)


func anim_task_rapin_spin_mon_elevation(task_id: int) -> void: # `AnimTask_RapinSpinMonElevation`
	var var0: int = 0
	var to_bg2: int = 0
	var var2: int = 0
	var var3: int = 0
	var var4: int = 0
	var scanline_params: int = 0
	var task: Gen3BattleTask = tasks[task_id]
	if vm.args[0] == 0:
		var0 = get_battler_y_coord_with_elevation(vm.attacker)
		to_bg2 = get_battler_sprite_bg_priority_rank(vm.attacker)
	else:
		var0 = get_battler_y_coord_with_elevation(vm.target)
		to_bg2 = get_battler_sprite_bg_priority_rank(vm.target)
	task.data[0] = var0 + 36
	task.data[1] = task.data[0]
	task.data[2] = var0 - 33
	if task.data[2] < 0:
		task.data[2] = 0
	task.data[3] = task.data[0]
	task.data[4] = 8
	task.data[5] = vm.args[1]
	task.data[6] = 0
	task.data[7] = 0
	if to_bg2 == 1:
		var3 = layers[1].x
		task.data[8] = var3
		var4 = var3 + 240
	else:
		var3 = layers[2].x
		task.data[8] = var3
		var4 = var3 + 240
	task.data[9] = var4
	task.data[10] = vm.args[2]
	if vm.args[2] == 0:
		task.data[11] = var4
		var2 = task.data[8]
	else:
		task.data[11] = var3
		var2 = task.data[9]
	task.data[15] = 0
	var i: int = task.data[2]
	while i <= task.data[3]:
		vm.scanlines.lines[0][i] = var2 & 0xFFFF
		vm.scanlines.lines[1][i] = var2 & 0xFFFF
		i += 1
	if to_bg2 == 1:
		scanline_params = BG1HOFS
	else:
		scanline_params = BG2HOFS
	set_scanline(scanline_params)
	task.run = rapin_spin_mon_elevation_step


func rapin_spin_mon_elevation_step(task_id: int) -> void: # `RapinSpinMonElevation_Step`
	var task: Gen3BattleTask = tasks[task_id]
	task.data[0] -= task.data[5]
	if task.data[0] < task.data[2]:
		task.data[0] = task.data[2]
	if task.data[4] == 0:
		task.data[1] -= task.data[5]
		if task.data[1] < task.data[2]:
			task.data[1] = task.data[2]
			task.data[15] = 1
	else:
		task.data[4] -= 1
	task.data[6] += 1
	if task.data[6] > 1:
		task.data[6] = 0
		task.data[7] = 1 if task.data[7] == 0 else 0
		if task.data[7] != 0:
			task.data[12] = task.data[8]
		else:
			task.data[12] = task.data[9]
	var i: int = task.data[0]
	while i < task.data[1]:
		vm.scanlines.lines[0][i] = task.data[12] & 0xFFFF
		vm.scanlines.lines[1][i] = task.data[12] & 0xFFFF
		i += 1
	i = task.data[1]
	while i <= task.data[3]:
		vm.scanlines.lines[0][i] = task.data[11] & 0xFFFF
		vm.scanlines.lines[1][i] = task.data[11] & 0xFFFF
		i += 1
	if task.data[15] != 0:
		if task.data[10] != 0:
			vm.scanlines.state = 3
		destroy_anim_visual_task(task_id)


func anim_task_torment_attacker(task_id: int) -> void: # `AnimTask_TormentAttacker`
	var task: Gen3BattleTask = tasks[task_id]
	task.data[0] = 0
	task.data[1] = 0
	task.data[2] = get_battler_sprite_coord(vm.attacker, COORD_X_2)
	task.data[3] = get_battler_sprite_coord(vm.attacker, COORD_Y_PIC_OFFSET)
	task.data[4] = 32
	task.data[5] = -20
	task.data[6] = 0
	task.data[15] = get_anim_battler_sprite_id(ANIM_ATTACKER)
	task.run = torment_attacker_step


func torment_attacker_step(task_id: int) -> void: # `TormentAttacker_Step`
	var var0: int = 0
	var var1: int = 0
	var x: int = 0
	var y: int = 0
	var i: int = 0
	var j: int = 0
	var sprite_id: int = 0
	var task: Gen3BattleTask = tasks[task_id]
	match task.data[0]:
		0:
			var0 = task.data[2]
			if task.data[1] & 1 != 0:
				var1 = task.data[4]
				x = var0 - var1
			else:
				var1 = task.data[4]
				x = var0 + var1
			y = task.data[3] + task.data[5]
			sprite_id = create_sprite(vm.template("gThoughtBubbleSpriteTemplate"), x, y, 6 - task.data[1] & 0xFF)
			play(SE_M_METRONOME, battle_anim_adjust_panning(SOUND_PAN_ATTACKER))
			if sprite_id != 64:
				sprites[sprite_id].h_flip = task.data[1] & 1 != 0
				sprites[sprite_id].callback = Callable()
			if task.data[1] & 1 != 0:
				task.data[4] -= 6
				task.data[5] -= 6
			prepare_affine_anim_in_task_data(task, task.data[15], vm.table("sAffineAnims_Torment"))
			task.data[1] += 1
			task.data[0] = 1
		1:
			if not run_affine_anim_from_task_data(task):
				if task.data[1] == 6:
					task.data[6] = 8
					task.data[0] = 3
				else:
					if task.data[1] <= 2:
						task.data[6] = 10
					else:
						task.data[6] = 0
					task.data[0] = 2
		2:
			if task.data[6] != 0:
				task.data[6] -= 1
			else:
				task.data[0] = 0
		3:
			if task.data[6] != 0:
				task.data[6] -= 1
			else:
				task.data[0] = 4
		4:
			i = 0
			j = 0
			while i < 64:
				if sprites[i].template == vm.template("gThoughtBubbleSpriteTemplate"):
					sprites[i].data[0] = task_id
					sprites[i].data[1] = 6
					sprites[i].start_anim(2)
					sprites[i].callback = torment_attacker_callback
					j += 1
					if j == 6:
						break
				i += 1
			task.data[6] = s16(j)
			task.data[0] = 5
		5:
			if task.data[6] == 0:
				destroy_anim_visual_task(task_id)


func torment_attacker_callback(sprite: Gen3BattleSprite) -> void: # `TormentAttacker_Callback`
	if sprite.anim.ended:
		tasks[sprite.data[0]].data[sprite.data[1]] -= 1
		stage.destroy_sprite(sprite)


func anim_tri_attack_triangle(sprite: Gen3BattleSprite) -> void: # `AnimTriAttackTriangle`
	if sprite.data[0] == 0:
		init_sprite_pos_to_anim_attacker(sprite, false)
	sprite.data[0] += 1
	if sprite.data[0] < 40:
		var var_value: int = sprite.data[0] & 0xFFFF
		if var_value & 1 == 0:
			sprite.invisible = true
		else:
			sprite.invisible = false
	if sprite.data[0] > 30:
		sprite.invisible = false
	if sprite.data[0] == 61:
		store_sprite_callback_in_data6(sprite, destroy_anim_sprite)
		sprite.x += sprite.x2
		sprite.y += sprite.y2
		sprite.x2 = 0
		sprite.y2 = 0
		sprite.data[0] = 20
		sprite.data[2] = get_battler_sprite_coord(vm.target, COORD_X_2)
		sprite.data[4] = get_battler_sprite_coord(vm.target, COORD_Y_PIC_OFFSET)
		sprite.callback = start_anim_linear_translation


func anim_task_defense_curl_deform_mon(task_id: int) -> void: # `AnimTask_DefenseCurlDeformMon`
	match tasks[task_id].data[0]:
		0:
			prepare_affine_anim_in_task_data(tasks[task_id], get_anim_battler_sprite_id(ANIM_ATTACKER), vm.table("DefenseCurlDeformMonAffineAnimCmds"))
			tasks[task_id].data[0] += 1
		1:
			if not run_affine_anim_from_task_data(tasks[task_id]):
				destroy_anim_visual_task(task_id)


func anim_baton_pass_pokeball(sprite: Gen3BattleSprite) -> void: # `AnimBatonPassPokeball`
	var sprite_id: int = get_anim_battler_sprite_id(ANIM_ATTACKER)
	match sprite.data[0]:
		0:
			sprite.x = get_battler_sprite_coord(vm.attacker, COORD_X_2)
			sprite.y = get_battler_sprite_coord(vm.attacker, COORD_Y_PIC_OFFSET)
			prepare_battler_sprite_for_rot_scale(sprite_id, ST_OAM_OBJ_NORMAL)
			sprite.data[1] = 256
			sprite.data[2] = 256
			sprite.data[0] += 1
		1:
			sprite.data[1] += 96
			sprite.data[2] -= 26
			set_sprite_rot_scale(sprite_id, sprite.data[1], sprite.data[2], 0)
			sprite.data[3] += 1
			if sprite.data[3] == 5:
				sprite.data[0] += 1
			sprite.data[1] += 96
			sprite.data[2] += 48
			set_sprite_rot_scale(sprite_id, sprite.data[1], sprite.data[2], 0)
			sprite.data[3] += 1
			if sprite.data[3] == 9:
				sprite.data[3] = 0
				sprites[sprite_id].invisible = true
				reset_sprite_rot_scale(sprite_id)
				sprite.data[0] += 1
		2:
			sprite.data[1] += 96
			sprite.data[2] += 48
			set_sprite_rot_scale(sprite_id, sprite.data[1], sprite.data[2], 0)
			sprite.data[3] += 1
			if sprite.data[3] == 9:
				sprite.data[3] = 0
				sprites[sprite_id].invisible = true
				reset_sprite_rot_scale(sprite_id)
				sprite.data[0] += 1
		3:
			sprite.y2 -= 6
			if sprite.y + sprite.y2 < -32:
				destroy_anim_sprite(sprite)


func anim_wish_star(sprite: Gen3BattleSprite) -> void: # `AnimWishStar`
	if get_battler_side(vm.attacker) != B_SIDE_PLAYER:
		sprite.x = -16
	else:
		sprite.x = 0x100
	sprite.y = 0
	sprite.callback = anim_wish_star_step


func anim_wish_star_step(sprite: Gen3BattleSprite) -> void: # `AnimWishStar_Step`
	sprite.data[0] += 72
	if get_battler_side(vm.attacker) != B_SIDE_PLAYER:
		sprite.x2 = sprite.data[0] >> 4
	else:
		sprite.x2 = -(sprite.data[0] >> 4)
	sprite.data[1] += 16
	sprite.y2 += sprite.data[1] >> 8
	sprite.data[2] += 1
	if sprite.data[2] % 3 == 0:
		create_sprite_and_animate(vm.template("gMiniTwinklingStarSpriteTemplate"), sprite.x + sprite.x2, sprite.y + sprite.y2, sprite.subpriority + 1 & 0xFF)
	var new_x: int = sprite.x + sprite.x2 + 32 & 0xFFFFFFFF
	if new_x > 304:
		destroy_anim_sprite(sprite)


func anim_mini_twinkling_star(sprite: Gen3BattleSprite) -> void: # `AnimMiniTwinklingStar`
	var rand: int = random() & 3
	if rand == 0:
		sprite.tile = (sprite.tile + 4) & 0xFFFF
	else:
		sprite.tile = (sprite.tile + 5) & 0xFFFF
	var y: int = random() & 7
	if y > 3:
		y = -y
	sprite.y2 = y
	sprite.callback = anim_mini_twinkling_star_step


func anim_mini_twinkling_star_step(sprite: Gen3BattleSprite) -> void: # `AnimMiniTwinklingStar_Step`
	sprite.data[0] += 1
	if sprite.data[0] < 30:
		sprite.data[1] += 1
		if sprite.data[1] == 2:
			sprite.invisible = not sprite.invisible
			sprite.data[1] = 0
	else:
		if sprite.data[1] == 2:
			sprite.invisible = false
		if sprite.data[1] == 3:
			sprite.invisible = true
			sprite.data[1] = -1
		sprite.data[1] += 1
	if sprite.data[0] > 60:
		stage.destroy_sprite(sprite)


func anim_task_stockpile_deform_mon(task_id: int) -> void: # `AnimTask_StockpileDeformMon`
	if tasks[task_id].data[0] == 0:
		prepare_affine_anim_in_task_data(tasks[task_id], get_anim_battler_sprite_id(ANIM_ATTACKER), vm.table("gStockpileDeformMonAffineAnimCmds"))
		tasks[task_id].data[0] += 1
	elif not run_affine_anim_from_task_data(tasks[task_id]):
		destroy_anim_visual_task(task_id)


func anim_task_spit_up_deform_mon(task_id: int) -> void: # `AnimTask_SpitUpDeformMon`
	if tasks[task_id].data[0] == 0:
		prepare_affine_anim_in_task_data(tasks[task_id], get_anim_battler_sprite_id(ANIM_ATTACKER), vm.table("gSpitUpDeformMonAffineAnimCmds"))
		tasks[task_id].data[0] += 1
	elif not run_affine_anim_from_task_data(tasks[task_id]):
		destroy_anim_visual_task(task_id)


func anim_swallow_blue_orb(sprite: Gen3BattleSprite) -> void: # `AnimSwallowBlueOrb`
	match sprite.data[0]:
		0:
			init_sprite_pos_to_anim_attacker(sprite, false)
			sprite.data[1] = 0x900
			sprite.data[2] = get_battler_sprite_coord(vm.attacker, COORD_Y_PIC_OFFSET)
			sprite.data[0] += 1
		1:
			sprite.y2 -= sprite.data[1] >> 8
			sprite.data[1] -= 96
			if sprite.y + sprite.y2 > sprite.data[2]:
				destroy_anim_sprite(sprite)


func anim_task_swallow_deform_mon(task_id: int) -> void: # `AnimTask_SwallowDeformMon`
	if tasks[task_id].data[0] == 0:
		prepare_affine_anim_in_task_data(tasks[task_id], get_anim_battler_sprite_id(ANIM_ATTACKER), vm.table("gSwallowDeformMonAffineAnimCmds"))
		tasks[task_id].data[0] += 1
	elif not run_affine_anim_from_task_data(tasks[task_id]):
		destroy_anim_visual_task(task_id)


func anim_task_transform_mon(task_id: int) -> void: # `AnimTask_TransformMon`
	var task: Gen3BattleTask = tasks[task_id]
	var bg: int = mons.bg_rank(vm.attacker)
	match task.data[0]:
		0:
			set_reg(MOSAIC, 0)
			set_anim_bg_attribute(bg, BG_ANIM_MOSAIC, 1)
			task.data[10] = vm.args[0]
			task.data[0] += 1
		1, 3:
			task.data[2] += 1
			if task.data[2] > 2:
				task.data[2] = 0
				task.data[1] += 1 if task.data[0] == 1 else -1
				set_reg(MOSAIC, task.data[1] << 4 | task.data[1])
				if task.data[1] == (15 if task.data[0] == 1 else 0):
					task.data[0] += 1
		2:
			change_species(vm.attacker, vm.target, task.data[10])
			var shown: Gen3BattleSprite = sprites[vm.battler_sprites[vm.attacker]]
			if not layers[bg].mon.is_empty():
				layers[bg].mon["sheet"] = shown.sheet
				layers[bg].mon["tile"] = mons.views[vm.attacker].form * 64
				layers[bg].mon["flip"] = mons.mirrored()
			task.data[0] += 1
		4:
			set_reg(MOSAIC, 0)
			set_anim_bg_attribute(bg, BG_ANIM_MOSAIC, 0)
			destroy_anim_visual_task(task_id)


func anim_task_is_mon_invisible(task_id: int) -> void: # `AnimTask_IsMonInvisible`
	vm.args[7] = int(sprites[vm.battler_sprites[vm.attacker]].invisible)
	destroy_anim_visual_task(task_id)


func anim_task_castform_gfx_data_change(task_id: int) -> void: # `AnimTask_CastformGfxDataChange`
	change_species(vm.attacker, vm.target, 1)
	destroy_anim_visual_task(task_id)


func anim_task_morning_sun_light_beam(task_id: int) -> void: # `AnimTask_MorningSunLightBeam`
	var anim_bg: Vector3i = Vector3i.ZERO
	match tasks[task_id].data[0]:
		0:
			set_reg(BLDCNT, 0x3F42)
			set_reg(BLDALPHA, 0x1000)
			set_anim_bg_attribute(1, BG_ANIM_SCREEN_SIZE, 0)
			set_anim_bg_attribute(1, BG_ANIM_PRIORITY, 1)
			set_anim_bg_attribute(1, BG_ANIM_CHAR_BASE_BLOCK, 1)
			anim_bg = get_battle_anim_bg1_data()
			anim_load_compressed_bg_tilemap_handle_contest(anim_bg, vm.table("gBattleAnimMaskTilemap_LightBeam"), 0)
			if is_contest():
				layers[1].x = -56 & 0xFFFF
			elif get_battler_side(vm.attacker) != B_SIDE_PLAYER:
				layers[1].x = -135 & 0xFFFF
			else:
				layers[1].x = -10 & 0xFFFF
			layers[1].y = 0
			anim_load_compressed_bg_gfx(anim_bg.x, vm.table("gBattleAnimMaskImage_LightBeam"), anim_bg.y)
			load_palette(vm.table("gBattleAnimMaskPalette_LightBeam"), 0 + anim_bg.z * 16 & 0xFFFF, 32)
			tasks[task_id].data[10] = s16(layers[1].x)
			tasks[task_id].data[11] = s16(layers[1].y)
			tasks[task_id].data[0] += 1
			play(SE_M_MORNING_SUN, battle_anim_adjust_panning(SOUND_PAN_ATTACKER))
		1:
			tasks[task_id].data[4] += 1
			if tasks[task_id].data[4] - 1 > 0:
				tasks[task_id].data[4] = 0
				tasks[task_id].data[1] += 1
				if tasks[task_id].data[1] > 12:
					tasks[task_id].data[1] = 12
				set_reg(BLDALPHA, (16 - tasks[task_id].data[1] << 8 | tasks[task_id].data[1]) & 0xFFFF)
				if tasks[task_id].data[1] == 12:
					tasks[task_id].data[0] += 1
		2:
			tasks[task_id].data[1] -= 1
			if tasks[task_id].data[1] < 0:
				tasks[task_id].data[1] = 0
			set_reg(BLDALPHA, (16 - tasks[task_id].data[1] << 8 | tasks[task_id].data[1]) & 0xFFFF)
			if tasks[task_id].data[1] == 0:
				layers[1].x = vm.table("gMorningSunLightBeamCoordsTable")[tasks[task_id].data[2]] + tasks[task_id].data[10] & 0xFFFF
				tasks[task_id].data[2] += 1
				if tasks[task_id].data[2] == 4:
					tasks[task_id].data[0] = 4
				else:
					tasks[task_id].data[0] = 3
		3:
			tasks[task_id].data[3] += 1
			if tasks[task_id].data[3] == 4:
				tasks[task_id].data[3] = 0
				tasks[task_id].data[0] = 1
				play(SE_M_MORNING_SUN, battle_anim_adjust_panning(SOUND_PAN_ATTACKER))
		4:
			anim_bg = get_battle_anim_bg1_data()
			clear_battle_anim_bg(anim_bg.x)
			set_anim_bg_attribute(1, BG_ANIM_CHAR_BASE_BLOCK, 0)
			set_anim_bg_attribute(1, BG_ANIM_PRIORITY, 1)
			layers[1].x = 0
			layers[1].y = 0
			set_reg(BLDCNT, 0)
			set_reg(BLDALPHA, 0)
			destroy_anim_visual_task(task_id)


func anim_green_star(sprite: Gen3BattleSprite) -> void: # `AnimGreenStar`
	var x_offset: int = random()
	x_offset &= 0x3F
	if x_offset > 31:
		x_offset = 32 - x_offset
	sprite.x = get_battler_sprite_coord(vm.attacker, COORD_X) + x_offset
	sprite.y = get_battler_sprite_coord(vm.attacker, COORD_Y) + 32
	sprite.data[1] = vm.args[0]
	sprite.data[2] = vm.args[1]
	var sprite_id1: int = create_sprite(vm.template("gGreenStarSpriteTemplate"), sprite.x, sprite.y, sprite.subpriority + 1 & 0xFF)
	var sprite_id2: int = create_sprite(vm.template("gGreenStarSpriteTemplate"), sprite.x, sprite.y, sprite.subpriority + 1 & 0xFF)
	sprites[sprite_id1].start_anim(1)
	sprites[sprite_id2].start_anim(2)
	sprites[sprite_id1].data[1] = vm.args[0]
	sprites[sprite_id1].data[2] = vm.args[1]
	sprites[sprite_id2].data[1] = vm.args[0]
	sprites[sprite_id2].data[2] = vm.args[1]
	sprites[sprite_id1].data[7] = -1
	sprites[sprite_id2].data[7] = -1
	sprites[sprite_id1].invisible = true
	sprites[sprite_id2].invisible = true
	sprites[sprite_id1].callback = anim_green_star_callback
	sprites[sprite_id2].callback = anim_green_star_callback
	sprite.data[6] = sprite_id1
	sprite.data[7] = sprite_id2
	sprite.callback = anim_green_star_step1


func anim_green_star_step1(sprite: Gen3BattleSprite) -> void: # `AnimGreenStar_Step1`
	var delta: int = sprite.data[3] + sprite.data[2]
	sprite.y2 -= delta >> 8
	sprite.data[3] += sprite.data[2]
	sprite.data[3] &= 0xFF
	if sprite.data[4] == 0 and sprite.y2 < -8:
		sprites[sprite.data[6]].invisible = false
		sprite.data[4] += 1
	if sprite.data[4] == 1 and sprite.y2 < -16:
		sprites[sprite.data[7]].invisible = false
		sprite.data[4] += 1
	sprite.data[1] -= 1
	if sprite.data[1] == -1:
		sprite.invisible = true
		sprite.callback = anim_green_star_step2


func anim_green_star_step2(sprite: Gen3BattleSprite) -> void: # `AnimGreenStar_Step2`
	if sprites[sprite.data[6]].callback == Callable() and sprites[sprite.data[7]].callback == Callable():
		stage.destroy_sprite(sprites[sprite.data[6]])
		stage.destroy_sprite(sprites[sprite.data[7]])
		destroy_anim_sprite(sprite)


func anim_green_star_callback(sprite: Gen3BattleSprite) -> void: # `AnimGreenStar_Callback`
	if not sprite.invisible:
		var delta: int = sprite.data[3] + sprite.data[2]
		sprite.y2 -= delta >> 8
		sprite.data[3] += sprite.data[2]
		sprite.data[3] &= 0xFF
		sprite.data[1] -= 1
		if sprite.data[1] == -1:
			sprite.invisible = true
			sprite.callback = Callable()


func anim_task_doom_desire_light_beam(task_id: int) -> void: # `AnimTask_DoomDesireLightBeam`
	var anim_bg: Vector3i = Vector3i.ZERO
	match tasks[task_id].data[0]:
		0:
			_anim_task_doom_desire_light_beam_1(task_id)
		1:
			tasks[task_id].data[3] = 0
			if get_battler_side(vm.target) == B_SIDE_OPPONENT:
				layers[1].x = tasks[task_id].data[10] + vm.table("gDoomDesireLightBeamCoordTable")[tasks[task_id].data[2]] & 0xFFFF
			else:
				layers[1].x = tasks[task_id].data[10] - vm.table("gDoomDesireLightBeamCoordTable")[tasks[task_id].data[2]] & 0xFFFF
			tasks[task_id].data[2] += 1
			if tasks[task_id].data[2] == 5:
				tasks[task_id].data[0] = 5
			else:
				tasks[task_id].data[0] += 1
		2:
			tasks[task_id].data[1] -= 1
			if tasks[task_id].data[1] <= 4:
				tasks[task_id].data[1] = 5
			set_reg(BLDALPHA, (tasks[task_id].data[1] << 8 | 3) & 0xFFFF)
			if tasks[task_id].data[1] == 5:
				tasks[task_id].data[0] += 1
		3:
			tasks[task_id].data[3] += 1
			if tasks[task_id].data[3] > vm.table("gDoomDesireLightBeamDelayTable")[tasks[task_id].data[2]]:
				tasks[task_id].data[0] += 1
		4:
			tasks[task_id].data[1] += 1
			if tasks[task_id].data[1] > 13:
				tasks[task_id].data[1] = 13
			set_reg(BLDALPHA, (tasks[task_id].data[1] << 8 | 3) & 0xFFFF)
			if tasks[task_id].data[1] == 13:
				tasks[task_id].data[0] = 1
		5:
			anim_bg = get_battle_anim_bg1_data()
			clear_battle_anim_bg(anim_bg.x)
			set_anim_bg_attribute(1, BG_ANIM_CHAR_BASE_BLOCK, 0)
			set_anim_bg_attribute(1, BG_ANIM_PRIORITY, 1)
			layers[1].x = 0
			layers[1].y = 0
			set_reg(BLDCNT, 0)
			set_reg(BLDALPHA, 0)
			destroy_anim_visual_task(task_id)


func _anim_task_doom_desire_light_beam_1(task_id: int) -> void:
	var anim_bg := Vector3i.ZERO
	set_reg(BLDCNT, 0x3F42)
	set_reg(BLDALPHA, 0xD03)
	set_anim_bg_attribute(1, BG_ANIM_SCREEN_SIZE, 0)
	set_anim_bg_attribute(1, BG_ANIM_PRIORITY, 1)
	set_anim_bg_attribute(1, BG_ANIM_CHAR_BASE_BLOCK, 1)
	anim_bg = get_battle_anim_bg1_data()
	anim_load_compressed_bg_tilemap_handle_contest(anim_bg, vm.table("gBattleAnimMaskTilemap_LightBeam"), 0)
	var position: int = get_battler_position(vm.target)
	if is_contest():
		layers[1].x = -56 & 0xFFFF
	elif is_double_battle():
		if position == B_POSITION_OPPONENT_LEFT:
			layers[1].x = -155 & 0xFFFF
		if position == B_POSITION_OPPONENT_RIGHT:
			layers[1].x = -115 & 0xFFFF
		if position == B_POSITION_PLAYER_LEFT:
			layers[1].x = 14
		if position == B_POSITION_PLAYER_RIGHT:
			layers[1].x = -20 & 0xFFFF
	else:
		if position == B_POSITION_OPPONENT_LEFT:
			layers[1].x = -135 & 0xFFFF
		if position == B_POSITION_PLAYER_LEFT:
			layers[1].x = -10 & 0xFFFF
	layers[1].y = 0
	anim_load_compressed_bg_gfx(anim_bg.x, vm.table("gBattleAnimMaskImage_LightBeam"), anim_bg.y)
	load_palette(vm.table("gBattleAnimMaskPalette_LightBeam"), 0 + anim_bg.z * 16 & 0xFFFF, 32)
	tasks[task_id].data[10] = s16(layers[1].x)
	tasks[task_id].data[11] = s16(layers[1].y)
	tasks[task_id].data[0] += 1
