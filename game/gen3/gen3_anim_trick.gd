class_name Gen3AnimTrick
extends Gen3AnimMotion # Salts, claps, substitutes and thefts, as `battle_anim_*.c` writes them.

const ANIM_WEATHER_HAIL: int = 4
const ANIM_WEATHER_NONE: int = 0
const ANIM_WEATHER_RAIN: int = 2
const ANIM_WEATHER_SANDSTORM: int = 3
const ANIM_WEATHER_SUN: int = 1
const B_SIDE_OPPONENT: int = 1
const SE_M_BUBBLE2: int = 125
const SE_M_LEER: int = 192
const SE_M_SKETCH: int = 205


func anim_task_barrage_ball(task_id: int) -> void: # `AnimTask_BarrageBall`
	var task: Gen3BattleTask = tasks[task_id]
	task.data[11] = get_battler_sprite_coord(vm.attacker, COORD_X_2)
	task.data[12] = get_battler_sprite_coord(vm.attacker, COORD_Y_PIC_OFFSET)
	task.data[13] = get_battler_sprite_coord(vm.target, COORD_X_2)
	task.data[14] = get_battler_sprite_coord(vm.target, COORD_Y_PIC_OFFSET) + get_battler_sprite_coord_attr(vm.target, COORD_ATTR_HEIGHT) / 4
	task.data[15] = create_sprite(vm.template("gBarrageBallSpriteTemplate"), task.data[11], task.data[12], get_battler_sprite_subpriority(vm.target) - 5 & 0xFF)
	if task.data[15] != 64:
		sprites[task.data[15]].data[0] = 16
		sprites[task.data[15]].data[2] = task.data[13]
		sprites[task.data[15]].data[4] = task.data[14]
		sprites[task.data[15]].data[5] = -32
		init_anim_arc_translation(sprites[task.data[15]])
		if get_battler_side(vm.attacker) == B_SIDE_OPPONENT:
			sprites[task.data[15]].start_affine(1)
		task.run = anim_task_barrage_ball_step
	else:
		destroy_anim_visual_task(task_id)


func anim_task_barrage_ball_step(task_id: int) -> void: # `AnimTask_BarrageBall_Step`
	var task: Gen3BattleTask = tasks[task_id]
	match task.data[0]:
		0:
			task.data[1] += 1
			if task.data[1] > 1:
				task.data[1] = 0
				translate_anim_horizontal_arc(sprites[task.data[15]])
				task.data[2] += 1
				if task.data[2] > 7:
					task.data[0] += 1
		1:
			if translate_anim_horizontal_arc(sprites[task.data[15]]):
				task.data[1] = 0
				task.data[2] = 0
				task.data[0] += 1
		2:
			task.data[1] += 1
			if task.data[1] > 1:
				task.data[1] = 0
				task.data[2] += 1
				sprites[task.data[15]].invisible = task.data[2] & 1 != 0
				if task.data[2] == 16:
					stage.destroy_sprite(sprites[task.data[15]])
					task.data[0] += 1
		3:
			destroy_anim_visual_task(task_id)


func anim_smelling_salts_hand(sprite: Gen3BattleSprite) -> void: # `AnimSmellingSaltsHand`
	var battler: int = 0
	if vm.args[0] == ANIM_ATTACKER:
		battler = vm.attacker
	else:
		battler = vm.target
	sprite.tile = (sprite.tile + 16) & 0xFFFF
	sprite.data[6] = vm.args[2]
	sprite.data[7] = -1 if vm.args[1] == 0 else 1
	sprite.y = get_battler_sprite_coord(battler, COORD_Y_PIC_OFFSET)
	if vm.args[1] == 0:
		sprite.mirror = Gen3BattleSprite.FLIP_H
		sprite.x = get_battler_sprite_coord_attr(battler, COORD_ATTR_LEFT) - 8
	else:
		sprite.x = get_battler_sprite_coord_attr(battler, COORD_ATTR_RIGHT) + 8
	sprite.callback = anim_smelling_salts_hand_step


func anim_smelling_salts_hand_step(sprite: Gen3BattleSprite) -> void: # `AnimSmellingSaltsHand_Step`
	match sprite.data[0]:
		0:
			sprite.data[1] += 1
			if sprite.data[1] > 1:
				sprite.data[1] = 0
				sprite.x2 += sprite.data[7]
				sprite.data[2] += 1
				if sprite.data[2] == 12:
					sprite.data[0] += 1
		1:
			sprite.data[1] += 1
			if sprite.data[1] == 8:
				sprite.data[1] = 0
				sprite.data[0] += 1
		2:
			sprite.x2 -= sprite.data[7] * 4
			sprite.data[1] += 1
			if sprite.data[1] == 6:
				sprite.data[1] = 0
				sprite.data[0] += 1
		3:
			sprite.x2 += sprite.data[7] * 3
			sprite.data[1] += 1
			if sprite.data[1] == 8:
				sprite.data[6] -= 1
				if sprite.data[6] != 0:
					sprite.data[1] = 0
					sprite.data[0] -= 1
				else:
					destroy_anim_sprite(sprite)


func anim_task_smelling_salts_squish(task_id: int) -> void: # `AnimTask_SmellingSaltsSquish`
	if vm.args[0] == ANIM_ATTACKER:
		destroy_anim_visual_task(task_id)
	else:
		tasks[task_id].data[0] = vm.args[1]
		tasks[task_id].data[15] = get_anim_battler_sprite_id(vm.args[0])
		prepare_affine_anim_in_task_data(tasks[task_id], tasks[task_id].data[15], vm.table("gSmellingSaltsSquishAffineAnimCmds"))
		tasks[task_id].run = anim_task_smelling_salts_squish_step


func anim_task_smelling_salts_squish_step(task_id: int) -> void: # `AnimTask_SmellingSaltsSquish_Step`
	var task: Gen3BattleTask = tasks[task_id]
	task.data[1] += 1
	if task.data[1] > 1:
		task.data[1] = 0
		if task.data[2] & 1 == 0:
			sprites[task.data[15]].x2 = 2
		else:
			sprites[task.data[15]].x2 = -2
	if not run_affine_anim_from_task_data(task):
		sprites[task.data[15]].x2 = 0
		task.data[0] -= 1
		if task.data[0] != 0:
			prepare_affine_anim_in_task_data(tasks[task_id], tasks[task_id].data[15], vm.table("gSmellingSaltsSquishAffineAnimCmds"))
			task.data[1] = 0
			task.data[2] = 0
		else:
			destroy_anim_visual_task(task_id)


func anim_smelling_salt_exclamation(sprite: Gen3BattleSprite) -> void: # `AnimSmellingSaltExclamation`
	if vm.args[0] == ANIM_ATTACKER:
		sprite.x = get_battler_sprite_coord(vm.attacker, COORD_X_2)
		sprite.y = get_battler_sprite_coord_attr(vm.attacker, COORD_ATTR_TOP)
	else:
		sprite.x = get_battler_sprite_coord(vm.target, COORD_X_2)
		sprite.y = get_battler_sprite_coord_attr(vm.target, COORD_ATTR_TOP)
	if sprite.y < 8:
		sprite.y = 8
	sprite.data[0] = 0
	sprite.data[1] = vm.args[1]
	sprite.data[2] = 0
	sprite.data[3] = vm.args[2]
	sprite.callback = anim_smelling_salt_exclamation_step


func anim_smelling_salt_exclamation_step(sprite: Gen3BattleSprite) -> void: # `AnimSmellingSaltExclamation_Step`
	sprite.data[0] += 1
	if sprite.data[0] >= sprite.data[1]:
		sprite.data[0] = 0
		sprite.data[2] = sprite.data[2] + 1 & 1
		sprite.invisible = sprite.data[2] != 0
		if sprite.data[2] != 0:
			sprite.data[3] -= 1
			if sprite.data[3] == 0:
				destroy_anim_sprite(sprite)


func anim_helping_hand_clap(sprite: Gen3BattleSprite) -> void: # `AnimHelpingHandClap`
	if vm.args[0] == 0:
		sprite.mirror = Gen3BattleSprite.FLIP_H
		sprite.x = 100
		sprite.data[7] = 1
	else:
		sprite.x = 140
		sprite.data[7] = -1
	sprite.y = 56
	sprite.callback = anim_helping_hand_clap_step


func anim_helping_hand_clap_step(sprite: Gen3BattleSprite) -> void: # `AnimHelpingHandClap_Step`
	match sprite.data[0]:
		0:
			sprite.y -= sprite.data[7] * 2
			if sprite.data[1] & 1 != 0:
				sprite.x -= sprite.data[7] * 2
			sprite.data[1] += 1
			if sprite.data[1] == 9:
				sprite.data[1] = 0
				sprite.data[0] += 1
		1:
			sprite.data[1] += 1
			if sprite.data[1] == 4:
				sprite.data[1] = 0
				sprite.data[0] += 1
		2:
			sprite.data[1] += 1
			sprite.y += sprite.data[7] * 3
			sprite.x2 = sprite.data[7] * (SINE[sprite.data[1] * 10] >> 3)
			if sprite.data[1] == 12:
				sprite.data[1] = 0
				sprite.data[0] += 1
		3:
			sprite.data[1] += 1
			if sprite.data[1] == 2:
				sprite.data[1] = 0
				sprite.data[0] += 1
		4:
			sprite.data[1] += 1
			sprite.y -= sprite.data[7] * 3
			sprite.x2 = sprite.data[7] * (SINE[sprite.data[1] * 10] >> 3)
			if sprite.data[1] == 12:
				sprite.data[0] += 1
		5:
			_anim_helping_hand_clap_step_1(sprite)
		6:
			sprite.x += sprite.data[7] * 6
			sprite.data[1] += 1
			if sprite.data[1] == 9:
				sprite.data[1] = 0
				sprite.data[0] += 1
		7:
			sprite.x += sprite.data[7] * 2
			sprite.data[1] += 1
			if sprite.data[1] == 1:
				sprite.data[1] = 0
				sprite.data[0] += 1
		8:
			sprite.x -= sprite.data[7] * 3
			sprite.data[1] += 1
			if sprite.data[1] == 5:
				destroy_anim_sprite(sprite)


func _anim_helping_hand_clap_step_1(sprite: Gen3BattleSprite) -> void:
	sprite.data[1] += 1
	sprite.y += sprite.data[7] * 3
	sprite.x2 = sprite.data[7] * (SINE[sprite.data[1] * 10] >> 3)
	if sprite.data[1] == 15:
		sprite.tile = (sprite.tile + 16) & 0xFFFF
	if sprite.data[1] == 18:
		sprite.data[1] = 0
		sprite.data[0] += 1


func anim_task_helping_hand_attacker_movement(task_id: int) -> void: # `AnimTask_HelpingHandAttackerMovement`
	var task: Gen3BattleTask = tasks[task_id]
	task.data[15] = get_anim_battler_sprite_id(ANIM_ATTACKER)
	if is_double_battle():
		var attacker_x: int = get_battler_sprite_coord(vm.attacker, COORD_X)
		var partner_x: int = get_battler_sprite_coord(vm.attacker ^ 2, COORD_X)
		if attacker_x > partner_x:
			task.data[14] = 1
		else:
			task.data[14] = -1
	elif get_battler_side(vm.attacker) == B_SIDE_PLAYER:
		task.data[14] = -1
	else:
		task.data[14] = 1
	task.run = anim_task_helping_hand_attacker_movement_step


func anim_task_helping_hand_attacker_movement_step(task_id: int) -> void: # `AnimTask_HelpingHandAttackerMovement_Step`
	var task: Gen3BattleTask = tasks[task_id]
	match task.data[0]:
		0:
			task.data[1] += 1
			if task.data[1] == 13:
				task.data[1] = 0
				task.data[0] += 1
		1:
			sprites[task.data[15]].x2 -= task.data[14] * 3
			task.data[1] += 1
			if task.data[1] == 6:
				task.data[1] = 0
				task.data[0] += 1
		2:
			sprites[task.data[15]].x2 += task.data[14] * 3
			task.data[1] += 1
			if task.data[1] == 6:
				task.data[1] = 0
				task.data[0] += 1
		3:
			task.data[1] += 1
			if task.data[1] == 2:
				task.data[1] = 0
				if task.data[2] == 0:
					task.data[2] += 1
					task.data[0] = 1
				else:
					task.data[0] += 1
		4:
			sprites[task.data[15]].x2 += task.data[14]
			task.data[1] += 1
			if task.data[1] == 3:
				task.data[1] = 0
				task.data[0] += 1
		5:
			task.data[1] += 1
			if task.data[1] == 6:
				task.data[1] = 0
				task.data[0] += 1
		6:
			sprites[task.data[15]].x2 -= task.data[14] * 4
			task.data[1] += 1
			if task.data[1] == 5:
				task.data[1] = 0
				task.data[0] += 1
		7:
			sprites[task.data[15]].x2 += task.data[14] * 4
			task.data[1] += 1
			if task.data[1] == 5:
				task.data[1] = 0
				task.data[0] += 1
		8:
			sprites[task.data[15]].x2 = 0
			destroy_anim_visual_task(task_id)


func anim_foresight_magnifying_glass(sprite: Gen3BattleSprite) -> void: # `AnimForesightMagnifyingGlass`
	if vm.args[0] == ANIM_ATTACKER:
		init_sprite_pos_to_anim_attacker(sprite, true)
		sprite.data[7] = vm.attacker
	else:
		sprite.data[7] = vm.target
	if get_battler_side(sprite.data[7]) == B_SIDE_OPPONENT:
		sprite.mirror = Gen3BattleSprite.FLIP_H
	sprite.priority = get_battler_sprite_bg_priority(sprite.data[7])
	sprite.blend = ST_OAM_OBJ_BLEND
	sprite.callback = anim_foresight_magnifying_glass_step


func anim_foresight_magnifying_glass_step(sprite: Gen3BattleSprite) -> void: # `AnimForesightMagnifyingGlass_Step`
	var x: int = 0
	var y: int = 0
	match sprite.data[5]:
		0:
			_anim_foresight_magnifying_glass_step_1(sprite, x, y)
		1:
			if anim_translate_linear(sprite):
				match sprite.data[6]:
					4:
						sprite.x += sprite.x2
						sprite.y += sprite.y2
						sprite.y2 = 0
						sprite.x2 = 0
						sprite.data[5] = 0
						sprite.data[6] += 1
					5:
						sprite.data[0] = 0
						sprite.data[1] = 16
						sprite.data[2] = 0
						sprite.data[5] = 3
					_:
						sprite.x += sprite.x2
						sprite.y += sprite.y2
						sprite.y2 = 0
						sprite.x2 = 0
						sprite.data[0] = 0
						sprite.data[5] += 1
						sprite.data[6] += 1
		2:
			sprite.data[0] += 1
			if sprite.data[0] == 4:
				sprite.data[5] = 0
		3:
			if sprite.data[0] & 1 == 0:
				sprite.data[1] -= 1
			else:
				sprite.data[2] += 1
			set_reg(BLDALPHA, (sprite.data[2] << 8 | sprite.data[1]) & 0xFFFF)
			sprite.data[0] += 1
			if sprite.data[0] == 32:
				sprite.invisible = true
				sprite.data[5] += 1
		4:
			destroy_anim_sprite(sprite)


func _anim_foresight_magnifying_glass_step_1(sprite: Gen3BattleSprite, x: int, y: int) -> void:
	match sprite.data[6]:
		0, 4:
			x = get_battler_sprite_coord_attr(sprite.data[7], COORD_ATTR_RIGHT) - 4 & 0xFFFF
			y = get_battler_sprite_coord_attr(sprite.data[7], COORD_ATTR_BOTTOM) - 4 & 0xFFFF
		1:
			x = get_battler_sprite_coord_attr(sprite.data[7], COORD_ATTR_RIGHT) - 4 & 0xFFFF
			y = get_battler_sprite_coord_attr(sprite.data[7], COORD_ATTR_TOP) + 4 & 0xFFFF
		2:
			x = get_battler_sprite_coord_attr(sprite.data[7], COORD_ATTR_LEFT) + 4 & 0xFFFF
			y = get_battler_sprite_coord_attr(sprite.data[7], COORD_ATTR_BOTTOM) - 4 & 0xFFFF
		3:
			x = get_battler_sprite_coord_attr(sprite.data[7], COORD_ATTR_LEFT) + 4 & 0xFFFF
			y = get_battler_sprite_coord_attr(sprite.data[7], COORD_ATTR_TOP) - 4 & 0xFFFF
		5:
			x = get_battler_sprite_coord(sprite.data[7], COORD_X_2)
			y = get_battler_sprite_coord(sprite.data[7], COORD_Y_PIC_OFFSET)
		_:
			sprite.data[6] = 0
			x = get_battler_sprite_coord_attr(sprite.data[7], COORD_ATTR_RIGHT) - 4 & 0xFFFF
			y = get_battler_sprite_coord_attr(sprite.data[7], COORD_ATTR_BOTTOM) - 4 & 0xFFFF
	if sprite.data[6] == 4:
		sprite.data[0] = 24
	elif sprite.data[6] == 5:
		sprite.data[0] = 6
	else:
		sprite.data[0] = 12
	sprite.data[1] = sprite.x
	sprite.data[2] = s16(x)
	sprite.data[3] = sprite.y
	sprite.data[4] = s16(y)
	init_anim_linear_translation(sprite)
	sprite.data[5] += 1


func anim_meteor_mash_star_step(sprite: Gen3BattleSprite) -> void: # `AnimMeteorMashStar_Step`
	sprite.x2 = (sprite.data[2] - sprite.data[0]) * sprite.data[5] / sprite.data[4]
	sprite.y2 = (sprite.data[3] - sprite.data[1]) * sprite.data[5] / sprite.data[4]
	if sprite.data[5] & 1 == 0:
		create_sprite(vm.template("gMiniTwinklingStarSpriteTemplate"), sprite.x + sprite.x2, sprite.y + sprite.y2, 5)
	if sprite.data[5] == sprite.data[4]:
		destroy_anim_sprite(sprite)
	sprite.data[5] += 1


func anim_meteor_mash_star(sprite: Gen3BattleSprite) -> void: # `AnimMeteorMashStar`
	var y: int = get_battler_sprite_coord(vm.target, COORD_X_2)
	var x: int = get_battler_sprite_coord(vm.target, COORD_Y_PIC_OFFSET)
	if is_contest() or get_battler_side(vm.target) == B_SIDE_PLAYER:
		sprite.data[0] = sprite.x - vm.args[0]
		sprite.data[2] = sprite.x - vm.args[2]
	else:
		sprite.data[0] = sprite.x + vm.args[0]
		sprite.data[2] = sprite.x + vm.args[2]
	sprite.data[1] = sprite.y + vm.args[1]
	sprite.data[3] = sprite.y + vm.args[3]
	sprite.data[4] = vm.args[4]
	sprite.x = sprite.data[0]
	sprite.y = sprite.data[1]
	sprite.callback = anim_meteor_mash_star_step


func anim_task_mon_to_substitute(task_id: int) -> void: # `AnimTask_MonToSubstitute`
	var sprite_id: int = get_anim_battler_sprite_id(ANIM_ATTACKER)
	if tasks[task_id].data[0] == 0:
		prepare_battler_sprite_for_rot_scale(sprite_id, ST_OAM_OBJ_NORMAL)
		tasks[task_id].data[1] = 0x100
		tasks[task_id].data[2] = 0x100
		tasks[task_id].data[0] += 1
	elif tasks[task_id].data[0] == 1:
		tasks[task_id].data[1] += 0x60
		tasks[task_id].data[2] -= 0xD
		set_sprite_rot_scale(sprite_id, tasks[task_id].data[1], tasks[task_id].data[2], 0)
		tasks[task_id].data[3] += 1
		if tasks[task_id].data[3] == 9:
			tasks[task_id].data[3] = 0
			reset_sprite_rot_scale(sprite_id)
			sprites[sprite_id].invisible = true
			tasks[task_id].data[0] += 1
	else:
		load_battle_mon_gfx_and_animate(vm.attacker, 0, sprite_id)
		for i: int in 16:
			tasks[task_id].data[i] = 0
		tasks[task_id].run = anim_task_mon_to_substitute_doll


func anim_task_mon_to_substitute_doll(task_id: int) -> void: # `AnimTask_MonToSubstituteDoll`
	var sprite_id: int = get_anim_battler_sprite_id(ANIM_ATTACKER)
	match tasks[task_id].data[0]:
		0:
			sprites[sprite_id].y2 = -200
			sprites[sprite_id].x2 = 200
			sprites[sprite_id].invisible = false
			tasks[task_id].data[10] = 0
			tasks[task_id].data[0] += 1
		1:
			tasks[task_id].data[10] += 112
			sprites[sprite_id].y2 += tasks[task_id].data[10] >> 8
			if sprites[sprite_id].y + sprites[sprite_id].y2 >= -32:
				sprites[sprite_id].x2 = 0
			if sprites[sprite_id].y2 > 0:
				sprites[sprite_id].y2 = 0
			if sprites[sprite_id].y2 == 0:
				play(SE_M_BUBBLE2, battle_anim_adjust_panning(SOUND_PAN_ATTACKER))
				tasks[task_id].data[10] -= 0x800
				tasks[task_id].data[0] += 1
		2:
			tasks[task_id].data[10] -= 112
			if tasks[task_id].data[10] < 0:
				tasks[task_id].data[10] = 0
			sprites[sprite_id].y2 -= tasks[task_id].data[10] >> 8
			if tasks[task_id].data[10] == 0:
				tasks[task_id].data[0] += 1
		3:
			tasks[task_id].data[10] += 112
			sprites[sprite_id].y2 += tasks[task_id].data[10] >> 8
			if sprites[sprite_id].y2 > 0:
				sprites[sprite_id].y2 = 0
			if sprites[sprite_id].y2 == 0:
				play(SE_M_BUBBLE2, battle_anim_adjust_panning(SOUND_PAN_ATTACKER))
				destroy_anim_visual_task(task_id)


func anim_block_x(sprite: Gen3BattleSprite) -> void: # `AnimBlockX`
	var y: int = 0
	if get_battler_side(vm.target) == B_SIDE_PLAYER:
		sprite.subpriority = get_battler_sprite_subpriority(vm.target) - 2
		y = -144
	else:
		sprite.subpriority = get_battler_sprite_subpriority(vm.target) + 2
		y = -96
	sprite.y = get_battler_sprite_coord(vm.target, COORD_Y_PIC_OFFSET)
	sprite.y2 = y
	sprite.callback = anim_block_x_step


func anim_block_x_step(sprite: Gen3BattleSprite) -> void: # `AnimBlockX_Step`
	match sprite.data[0]:
		0:
			sprite.y2 += 10
			if sprite.y2 >= 0:
				play(SE_M_SKETCH, battle_anim_adjust_panning(SOUND_PAN_TARGET))
				sprite.y2 = 0
				sprite.data[0] += 1
		1:
			sprite.data[1] += 4
			sprite.y2 = -(SINE[sprite.data[1]] >> 3)
			if sprite.data[1] > 0x7F:
				play(SE_M_SKETCH, battle_anim_adjust_panning(SOUND_PAN_TARGET))
				sprite.data[1] = 0
				sprite.y2 = 0
				sprite.data[0] += 1
		2:
			sprite.data[1] += 6
			sprite.y2 = -(SINE[sprite.data[1]] >> 4)
			if sprite.data[1] > 0x7F:
				sprite.data[1] = 0
				sprite.y2 = 0
				sprite.data[0] += 1
		3:
			sprite.data[1] += 1
			if sprite.data[1] > 8:
				play(SE_M_LEER, battle_anim_adjust_panning(SOUND_PAN_TARGET))
				sprite.data[1] = 0
				sprite.data[0] += 1
		4:
			sprite.data[1] += 1
			if sprite.data[1] > 8:
				sprite.data[1] = 0
				sprite.data[2] += 1
				sprite.invisible = sprite.data[2] & 1 != 0
				if sprite.data[2] == 7:
					destroy_anim_sprite(sprite)


func anim_task_odor_sleuth_movement(task_id: int) -> void: # `AnimTask_OdorSleuthMovement`
	var sprite_id1: int = clone_battler_sprite_with_blend(ANIM_TARGET) if not is_contest() else -1
	if sprite_id1 < 0:
		destroy_anim_visual_task(task_id)
		return
	var sprite_id2: int = clone_battler_sprite_with_blend(ANIM_TARGET)
	if sprite_id2 < 0:
		destroy_sprite_with_active_sheet(sprites[sprite_id1])
		destroy_anim_visual_task(task_id)
		return
	sprites[sprite_id2].x2 += 24
	sprites[sprite_id1].x2 -= 24
	sprites[sprite_id2].data[0] = 0
	sprites[sprite_id1].data[0] = 0
	sprites[sprite_id2].data[1] = 0
	sprites[sprite_id1].data[1] = 0
	sprites[sprite_id2].data[2] = 0
	sprites[sprite_id1].data[2] = 0
	sprites[sprite_id2].data[3] = 16
	sprites[sprite_id1].data[3] = -16
	sprites[sprite_id2].data[4] = 0
	sprites[sprite_id1].data[4] = 128
	sprites[sprite_id2].data[5] = 24
	sprites[sprite_id1].data[5] = 24
	sprites[sprite_id2].data[6] = task_id
	sprites[sprite_id1].data[6] = task_id
	sprites[sprite_id2].data[7] = 0
	sprites[sprite_id1].data[7] = 0
	tasks[task_id].data[0] = 2
	if not vm.battlers[vm.target].invisible:
		sprites[sprite_id2].invisible = false
		sprites[sprite_id1].invisible = true
	else:
		sprites[sprite_id2].invisible = true
		sprites[sprite_id1].invisible = true
	sprites[sprite_id2].blend = ST_OAM_OBJ_NORMAL
	sprites[sprite_id1].blend = ST_OAM_OBJ_NORMAL
	sprites[sprite_id2].callback = move_odor_sleuth_clone
	sprites[sprite_id1].callback = move_odor_sleuth_clone
	tasks[task_id].run = anim_task_odor_sleuth_movement_wait_finish


func anim_task_odor_sleuth_movement_wait_finish(task_id: int) -> void: # `AnimTask_OdorSleuthMovementWaitFinish`
	if tasks[task_id].data[0] == 0:
		destroy_anim_visual_task(task_id)


func move_odor_sleuth_clone(sprite: Gen3BattleSprite) -> void: # `MoveOdorSleuthClone`
	sprite.data[1] += 1
	if sprite.data[1] > 1:
		sprite.data[1] = 0
		if not vm.battlers[vm.target].invisible:
			sprite.invisible = not sprite.invisible
	sprite.data[4] = sprite.data[4] + sprite.data[3]
	sprite.data[4] &= 0xFF
	sprite.x2 = cosine(sprite.data[4], sprite.data[5])
	match sprite.data[0]:
		0:
			sprite.data[2] += 1
			if sprite.data[2] == 60:
				sprite.data[2] = 0
				sprite.data[0] += 1
		1:
			sprite.data[2] += 1
			if sprite.data[2] > 0:
				sprite.data[2] = 0
				sprite.data[5] -= 2
				if sprite.data[5] < 0:
					tasks[sprite.data[6]].data[sprite.data[7]] -= 1
					destroy_sprite_with_active_sheet(sprite)


func anim_task_get_return_power_level(task_id: int) -> void: # `AnimTask_GetReturnPowerLevel`
	vm.args[7] = 0
	if vm.friendship < 60:
		vm.args[7] = 0
	if vm.friendship > 60 and vm.friendship < 92:
		vm.args[7] = 1
	if vm.friendship > 91 and vm.friendship < 201:
		vm.args[7] = 2
	if vm.friendship > 200:
		vm.args[7] = 3
	destroy_anim_visual_task(task_id)


func anim_task_snatch_opposing_mon_move(task_id: int) -> void: # `AnimTask_SnatchOpposingMonMove`
	var task: Gen3BattleTask = tasks[task_id]
	var own: Gen3BattleSprite = sprites[get_anim_battler_sprite_id(ANIM_ATTACKER)]
	var way: int = 1 if get_battler_side(vm.attacker) == 0 else -1
	match task.data[0]:
		0:
			_dash(task, own, way)
		1:
			var depth: int = get_battler_sprite_subpriority(vm.attacker) if is_contest() else sprites[get_anim_battler_sprite_id(ANIM_TARGET)].subpriority + way
			var id: int = create_additional_mon_sprite_for_move_anim(vm.attacker, way < 0 and not is_contest(), 272 if way > 0 else -32, get_battler_sprite_coord(vm.target, COORD_Y), depth)
			if vm.battlers[vm.attacker].transform_species != 0:
				palette.blend(Gen3Palette.OBJ_OFFSET + sprites[id].palette * 16, 16, 6, 0x7FFF)
			task.data[15] = id
			task.data[0] += 1
		2:
			var other: Gen3BattleSprite = sprites[task.data[15]]
			_dash(task, other, -way)
			if task.data[14] == 0 and (other.x + other.x2 - get_battler_sprite_coord(vm.target, COORD_X)) * way < 0:
				task.data[14] += 1
				vm.args[7] = -1
		3:
			destroy_sprite_and_free_resources(sprites[task.data[15]])
			own.x2 = -own.x - 32 if way > 0 else 272 - own.x
			task.data[0] += 1
		4:
			own.x2 += 8 * way
			if (own.x2 + own.x - get_battler_sprite_coord(vm.attacker, COORD_X)) * way >= 0:
				own.x2 = 0
				destroy_anim_visual_task(task_id)


func _dash(task: Gen3BattleTask, sprite: Gen3BattleSprite, way: int) -> void: # Eight pixels a frame until off the screen.
	sprite.x2 += 8 * way
	if sprite.x + sprite.x2 < -32 or sprite.x + sprite.x2 > 272:
		task.data[1] = 0
		task.data[0] += 1


func anim_task_snatch_partner_move(task_id: int) -> void: # `AnimTask_SnatchPartnerMove`
	var attacker_x: int = 0
	var target_x: int = 0
	var sprite_id: int = 0
	match tasks[task_id].data[15]:
		0:
			attacker_x = get_battler_sprite_coord(vm.attacker, COORD_X)
			target_x = get_battler_sprite_coord(vm.target, COORD_X)
			tasks[task_id].data[0] = 6
			if attacker_x > target_x:
				tasks[task_id].data[0] *= -1
			tasks[task_id].data[1] = attacker_x
			tasks[task_id].data[2] = target_x
			tasks[task_id].data[15] += 1
		1:
			sprite_id = vm.battler_sprites[vm.attacker]
			sprites[sprite_id].x2 += tasks[task_id].data[0]
			if tasks[task_id].data[0] > 0:
				if sprites[sprite_id].x + sprites[sprite_id].x2 >= tasks[task_id].data[2]:
					tasks[task_id].data[15] += 1
			elif sprites[sprite_id].x + sprites[sprite_id].x2 <= tasks[task_id].data[2]:
				tasks[task_id].data[15] += 1
		2:
			tasks[task_id].data[0] *= -1
			tasks[task_id].data[15] += 1
		3:
			sprite_id = vm.battler_sprites[vm.attacker]
			sprites[sprite_id].x2 += tasks[task_id].data[0]
			if tasks[task_id].data[0] < 0:
				if sprites[sprite_id].x + sprites[sprite_id].x2 <= tasks[task_id].data[1]:
					tasks[task_id].data[15] += 1
			elif sprites[sprite_id].x + sprites[sprite_id].x2 >= tasks[task_id].data[1]:
				tasks[task_id].data[15] += 1
		_:
			sprite_id = vm.battler_sprites[vm.attacker]
			sprites[sprite_id].x2 = 0
			destroy_anim_visual_task(task_id)


func anim_task_teeter_dance_movement(task_id: int) -> void: # `AnimTask_TeeterDanceMovement`
	var task: Gen3BattleTask = tasks[task_id]
	task.data[3] = get_anim_battler_sprite_id(ANIM_ATTACKER)
	task.data[4] = 1 if get_battler_side(vm.attacker) == B_SIDE_PLAYER else -1
	task.data[6] = sprites[task.data[3]].y
	task.data[5] = sprites[task.data[3]].x
	task.data[9] = 0
	task.data[11] = 0
	task.data[10] = 1
	task.data[12] = 0
	task.run = anim_task_teeter_dance_movement_step


func anim_task_teeter_dance_movement_step(task_id: int) -> void: # `AnimTask_TeeterDanceMovement_Step`
	var task: Gen3BattleTask = tasks[task_id]
	match task.data[0]:
		0:
			task.data[11] += 8
			task.data[11] &= 0xFF
			sprites[task.data[3]].x2 = SINE[task.data[11]] >> 5
			task.data[9] += 2
			task.data[9] &= 0xFF
			sprites[task.data[3]].x = (SINE[task.data[9]] >> 3) * task.data[4] + task.data[5]
			if task.data[9] == 0:
				sprites[task.data[3]].x = task.data[5]
				task.data[0] += 1
		1:
			task.data[11] += 8
			task.data[11] &= 0xFF
			sprites[task.data[3]].x2 = SINE[task.data[11]] >> 5
			if task.data[11] == 0:
				sprites[task.data[3]].x2 = 0
				task.data[0] += 1
		2:
			destroy_anim_visual_task(task_id)


func anim_knock_off_strike_step(sprite: Gen3BattleSprite) -> void: # `AnimKnockOffStrike_Step`
	if get_battler_side(vm.target) == B_SIDE_PLAYER:
		sprite.data[1] += sprite.data[0]
		sprite.data[1] &= 0xFF
	else:
		sprite.data[1] += sprite.data[0]
		sprite.data[1] &= 0xFF
	sprite.x2 = cosine(sprite.data[1], 20)
	sprite.y2 = sine(sprite.data[1], 20)
	if sprite.anim.ended:
		destroy_anim_sprite(sprite)
	sprite.data[2] += 1


func anim_knock_off_strike(sprite: Gen3BattleSprite) -> void: # `AnimKnockOffStrike`
	if get_battler_side(vm.target) == B_SIDE_PLAYER:
		sprite.x -= vm.args[0]
		sprite.y += vm.args[1]
		sprite.data[0] = -11
		sprite.data[1] = 192
		sprite.start_affine(1)
	else:
		sprite.data[0] = 11
		sprite.data[1] = 192
		sprite.x += vm.args[0]
		sprite.y += vm.args[1]
	sprite.callback = anim_knock_off_strike_step


func anim_recycle(sprite: Gen3BattleSprite) -> void: # `AnimRecycle`
	sprite.x = get_battler_sprite_coord(vm.attacker, COORD_X_2)
	sprite.y = get_battler_sprite_coord_attr(vm.attacker, COORD_ATTR_TOP)
	if sprite.y < 16:
		sprite.y = 16
	sprite.data[6] = 0
	sprite.data[7] = 16
	sprite.callback = anim_recycle_step
	set_reg(BLDALPHA, (sprite.data[7] << 8 | sprite.data[6]) & 0xFFFF)


func anim_recycle_step(sprite: Gen3BattleSprite) -> void: # `AnimRecycle_Step`
	match sprite.data[2]:
		0:
			sprite.data[0] += 1
			if sprite.data[0] > 1:
				sprite.data[0] = 0
				if sprite.data[1] & 1 == 0:
					if sprite.data[6] < 16:
						sprite.data[6] += 1
				elif sprite.data[7] != 0:
					sprite.data[7] -= 1
				sprite.data[1] += 1
				set_reg(BLDALPHA, (sprite.data[7] << 8 | sprite.data[6]) & 0xFFFF)
				if sprite.data[7] == 0:
					sprite.data[2] += 1
		1:
			sprite.data[0] += 1
			if sprite.data[0] == 10:
				sprite.data[0] = 0
				sprite.data[1] = 0
				sprite.data[2] += 1
		2:
			sprite.data[0] += 1
			if sprite.data[0] > 1:
				sprite.data[0] = 0
				if sprite.data[1] & 1 == 0:
					if sprite.data[6] != 0:
						sprite.data[6] -= 1
				elif sprite.data[7] < 16:
					sprite.data[7] += 1
				sprite.data[1] += 1
				set_reg(BLDALPHA, (sprite.data[7] << 8 | sprite.data[6]) & 0xFFFF)
				if sprite.data[7] == 16:
					sprite.data[2] += 1
		3:
			destroy_sprite_and_matrix(sprite)


func anim_task_get_weather(task_id: int) -> void: # `AnimTask_GetWeather`
	vm.args[7] = ANIM_WEATHER_NONE
	if vm.weather & 96 != 0:
		vm.args[7] = ANIM_WEATHER_SUN
	elif vm.weather & 7 != 0:
		vm.args[7] = ANIM_WEATHER_RAIN
	elif vm.weather & 24 != 0:
		vm.args[7] = ANIM_WEATHER_SANDSTORM
	elif vm.weather & 128 != 0:
		vm.args[7] = ANIM_WEATHER_HAIL
	destroy_anim_visual_task(task_id)


func anim_task_slack_off_squish(task_id: int) -> void: # `AnimTask_SlackOffSquish`
	var task: Gen3BattleTask = tasks[task_id]
	task.data[0] = 0
	task.data[15] = get_anim_battler_sprite_id(vm.args[0])
	prepare_affine_anim_in_task_data(task, task.data[15], vm.table("gSlackOffSquishAffineAnimCmds"))
	task.run = anim_task_slack_off_squish_step


func anim_task_slack_off_squish_step(task_id: int) -> void: # `AnimTask_SlackOffSquish_Step`
	var task: Gen3BattleTask = tasks[task_id]
	tasks[task_id].data[0] += 1
	if tasks[task_id].data[0] > 16 and tasks[task_id].data[0] < 40:
		task.data[1] += 1
		if task.data[1] > 2:
			task.data[1] = 0
			task.data[2] += 1
			if task.data[2] & 1 == 0:
				sprites[task.data[15]].x2 = -1
			else:
				sprites[task.data[15]].x2 = 1
	else:
		sprites[task.data[15]].x2 = 0
	if not run_affine_anim_from_task_data(tasks[task_id]):
		destroy_anim_visual_task(task_id)
