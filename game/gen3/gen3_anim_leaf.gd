class_name Gen3AnimLeaf
extends Gen3AnimMotion # Leaf Blade, slices, shields, bottles, letters and aiming, as `battle_anim_*.c` writes them.

const B_SIDE_OPPONENT: int = 1
const SE_M_LEER: int = 192
const SE_M_LOCK_ON: int = 210


func anim_task_leaf_blade(task_id: int) -> void: # `AnimTask_LeafBlade`
	var task: Gen3BattleTask = tasks[task_id]
	task.data[4] = get_battler_sprite_subpriority(vm.target) - 1
	task.data[6] = get_battler_sprite_coord(vm.target, COORD_X_2)
	task.data[7] = get_battler_sprite_coord(vm.target, COORD_Y_PIC_OFFSET)
	task.data[10] = get_battler_sprite_coord_attr(vm.target, COORD_ATTR_WIDTH)
	task.data[11] = get_battler_sprite_coord_attr(vm.target, COORD_ATTR_HEIGHT)
	task.data[5] = 1 if get_battler_side(vm.target) == B_SIDE_OPPONENT else -1
	task.data[9] = 56 - task.data[5] * 64
	task.data[8] = task.data[7] - task.data[9] + task.data[6]
	task.data[2] = create_sprite(vm.template("gLeafBladeSpriteTemplate"), task.data[8], task.data[9], task.data[4])
	if task.data[2] == 64:
		destroy_anim_visual_task(task_id)
	sprites[task.data[2]].data[0] = 10
	sprites[task.data[2]].data[1] = task.data[8]
	sprites[task.data[2]].data[2] = task.data[6] - (task.data[10] / 2 + 10) * task.data[5]
	sprites[task.data[2]].data[3] = task.data[9]
	sprites[task.data[2]].data[4] = task.data[7] + (task.data[11] / 2 + 10) * task.data[5]
	sprites[task.data[2]].data[5] = leaf_blade_get_pos_factor(sprites[task.data[2]])
	init_anim_arc_translation(sprites[task.data[2]])
	task.run = anim_task_leaf_blade_step


func anim_task_leaf_blade_step(task_id: int) -> void: # `AnimTask_LeafBlade_Step`
	var task: Gen3BattleTask = tasks[task_id]
	var sprite: Gen3BattleSprite = sprites[task.data[2]]
	var a: int = task.data[0]
	match a:
		4:
			anim_task_leaf_blade_step2(task, task_id)
			if translate_anim_horizontal_arc(sprite):
				task.data[15] = 5
				task.data[0] = 0xFF
		8:
			anim_task_leaf_blade_step2(task, task_id)
			if translate_anim_horizontal_arc(sprite):
				task.data[15] = 9
				task.data[0] = 0xFF
		0:
			anim_task_leaf_blade_step2(task, task_id)
			if translate_anim_horizontal_arc(sprite):
				task.data[15] = 1
				task.data[0] = 0xFF
		1:
			sprite.x += sprite.x2
			sprite.y += sprite.y2
			sprite.x2 = 0
			sprite.y2 = 0
			sprite.data[0] = 10
			sprite.data[1] = sprite.x
			sprite.data[2] = task.data[6]
			sprite.data[3] = sprite.y
			sprite.data[4] = task.data[7]
			sprite.data[5] = leaf_blade_get_pos_factor(sprite)
			task.data[4] += 2
			task.data[3] = a
			sprite.subpriority = task.data[4]
			sprite.start_anim(task.data[3])
			init_anim_arc_translation(sprite)
			task.data[0] += 1
		2:
			anim_task_leaf_blade_step2(task, task_id)
			if translate_anim_horizontal_arc(sprite):
				task.data[15] = 3
				task.data[0] = 0xFF
		3:
			sprite.x += sprite.x2
			sprite.y += sprite.y2
			sprite.x2 = 0
			sprite.y2 = 0
			sprite.data[0] = 10
			sprite.data[1] = sprite.x
			sprite.data[2] = task.data[6] - (task.data[10] / 2 + 10) * task.data[5]
			sprite.data[3] = sprite.y
			sprite.data[4] = task.data[7] - (task.data[11] / 2 + 10) * task.data[5]
			sprite.data[5] = leaf_blade_get_pos_factor(sprite)
			task.data[3] = 2
			sprite.subpriority = task.data[4]
			sprite.start_anim(task.data[3])
			init_anim_arc_translation(sprite)
			task.data[0] += 1
		5:
			sprite.x += sprite.x2
			sprite.y += sprite.y2
			sprite.x2 = 0
			sprite.y2 = 0
			sprite.data[0] = 10
			sprite.data[1] = sprite.x
			sprite.data[2] = task.data[6] + (task.data[10] / 2 + 10) * task.data[5]
			sprite.data[3] = sprite.y
			sprite.data[4] = task.data[7] + (task.data[11] / 2 + 10) * task.data[5]
			sprite.data[5] = leaf_blade_get_pos_factor(sprite)
			task.data[4] -= 2
			task.data[3] = 3
			sprite.subpriority = task.data[4]
			sprite.start_anim(task.data[3])
			init_anim_arc_translation(sprite)
			task.data[0] += 1
		_:
			_anim_task_leaf_blade_step_1(task_id, task, sprite, a)


func _anim_task_leaf_blade_step_1(task_id: int, task: Gen3BattleTask, sprite: Gen3BattleSprite, a: int) -> void:
	match a:
		6:
			anim_task_leaf_blade_step2(task, task_id)
			if translate_anim_horizontal_arc(sprite):
				task.data[15] = 7
				task.data[0] = 0xFF
		7:
			sprite.x += sprite.x2
			sprite.y += sprite.y2
			sprite.x2 = 0
			sprite.y2 = 0
			sprite.data[0] = 10
			sprite.data[1] = sprite.x
			sprite.data[2] = task.data[6]
			sprite.data[3] = sprite.y
			sprite.data[4] = task.data[7]
			sprite.data[5] = leaf_blade_get_pos_factor(sprite)
			task.data[4] += 2
			task.data[3] = 4
			sprite.subpriority = task.data[4]
			sprite.start_anim(task.data[3])
			init_anim_arc_translation(sprite)
			task.data[0] += 1
		9:
			sprite.x += sprite.x2
			sprite.y += sprite.y2
			sprite.x2 = 0
			sprite.y2 = 0
			sprite.data[0] = 10
			sprite.data[1] = sprite.x
			sprite.data[2] = task.data[6] - (task.data[10] / 2 + 10) * task.data[5]
			sprite.data[3] = sprite.y
			sprite.data[4] = task.data[7] + (task.data[11] / 2 + 10) * task.data[5]
			sprite.data[5] = leaf_blade_get_pos_factor(sprite)
			task.data[3] = 5
			sprite.subpriority = task.data[4]
			sprite.start_anim(task.data[3])
			init_anim_arc_translation(sprite)
			task.data[0] += 1
		10:
			anim_task_leaf_blade_step2(task, task_id)
			if translate_anim_horizontal_arc(sprite):
				task.data[15] = 11
				task.data[0] = 0xFF
		11:
			sprite.x += sprite.x2
			sprite.y += sprite.y2
			sprite.x2 = 0
			sprite.y2 = 0
			sprite.data[0] = 10
			sprite.data[1] = sprite.x
			sprite.data[2] = task.data[8]
			sprite.data[3] = sprite.y
			sprite.data[4] = task.data[9]
			sprite.data[5] = leaf_blade_get_pos_factor(sprite)
			task.data[4] -= 2
			task.data[3] = 6
			sprite.subpriority = task.data[4]
			sprite.start_anim(task.data[3])
			init_anim_arc_translation(sprite)
			task.data[0] += 1
		12:
			anim_task_leaf_blade_step2(task, task_id)
			if translate_anim_horizontal_arc(sprite):
				stage.destroy_sprite(sprite)
				task.data[0] += 1
		13:
			if task.data[12] == 0:
				destroy_anim_visual_task(task_id)
		0xFF:
			task.data[1] += 1
			if task.data[1] > 5:
				task.data[1] = 0
				task.data[0] = task.data[15]


func leaf_blade_get_pos_factor(sprite: Gen3BattleSprite) -> int: # `LeafBladeGetPosFactor`
	var var_value: int = 8
	if sprite.data[4] < sprite.y:
		var_value = -var_value
	return var_value


func anim_task_leaf_blade_step2(task: Gen3BattleTask, task_id: int) -> void: # `AnimTask_LeafBlade_Step2`
	task.data[14] += 1
	if task.data[14] > 0:
		task.data[14] = 0
		var sprite_x: int = sprites[task.data[2]].x + sprites[task.data[2]].x2
		var sprite_y: int = sprites[task.data[2]].y + sprites[task.data[2]].y2
		var sprite_id: int = create_sprite(vm.template("gLeafBladeSpriteTemplate"), sprite_x, sprite_y, task.data[4])
		if sprite_id != 64:
			sprites[sprite_id].data[6] = task_id
			sprites[sprite_id].data[7] = 12
			tasks[task_id].data[12] += 1
			sprites[sprite_id].data[0] = task.data[13] & 1
			tasks[task_id].data[13] += 1
			sprites[sprite_id].start_anim(task.data[3])
			sprites[sprite_id].subpriority = task.data[4]
			sprites[sprite_id].callback = anim_task_leaf_blade_step2_callback


func anim_task_leaf_blade_step2_callback(sprite: Gen3BattleSprite) -> void: # `AnimTask_LeafBlade_Step2_Callback`
	sprite.data[0] += 1
	if sprite.data[0] > 1:
		sprite.data[0] = 0
		sprite.invisible = not sprite.invisible
		sprite.data[1] += 1
		if sprite.data[1] > 8:
			tasks[sprite.data[6]].data[sprite.data[7]] -= 1
			stage.destroy_sprite(sprite)


func anim_flying_particle(sprite: Gen3BattleSprite) -> void: # `AnimFlyingParticle`
	var battler: int = 0
	if vm.args[6] == 0:
		battler = vm.attacker
	else:
		battler = vm.target
	if get_battler_side(battler) != B_SIDE_PLAYER:
		sprite.data[4] = 0
		sprite.data[2] = vm.args[3]
		sprite.x = -16
	else:
		sprite.data[4] = 1
		sprite.data[2] = -vm.args[3]
		sprite.x = 0x100
	sprite.data[1] = vm.args[1]
	sprite.data[0] = vm.args[2]
	sprite.data[3] = vm.args[4]
	match vm.args[5]:
		0:
			sprite.y = vm.args[0]
			sprite.priority = get_battler_sprite_bg_priority(battler)
		1:
			sprite.y = vm.args[0]
			sprite.priority = get_battler_sprite_bg_priority(battler) + 1
		2:
			sprite.y = get_battler_sprite_coord(battler, COORD_Y_PIC_OFFSET) + vm.args[0]
			sprite.priority = get_battler_sprite_bg_priority(battler)
		3:
			sprite.y = get_battler_sprite_coord(vm.target, COORD_Y_PIC_OFFSET) + vm.args[0]
			get_anim_battler_sprite_id(ANIM_TARGET)
			sprite.priority = get_battler_sprite_bg_priority(battler) + 1
	sprite.callback = anim_flying_particle_step


func anim_flying_particle_step(sprite: Gen3BattleSprite) -> void: # `AnimFlyingParticle_Step`
	var a: int = sprite.data[7]
	sprite.data[7] += 1
	sprite.y2 = sprite.data[1] * SINE[sprite.data[0]] >> 8
	sprite.x2 = sprite.data[2] * a
	sprite.data[0] = sprite.data[3] * a & 0xFF
	if sprite.data[4] == 0:
		if sprite.x2 + sprite.x < 248:
			return
	elif sprite.x2 + sprite.x > -16:
		return
	destroy_sprite_and_matrix(sprite)


func anim_task_cycle_magical_leaf_pal(task_id: int) -> void: # `AnimTask_CycleMagicalLeafPal`
	var task: Gen3BattleTask = tasks[task_id]
	match task.data[0]:
		0:
			task.data[8] = 0x100 + palette_of_tag(0x274F) * 16
			task.data[12] = 0x100 + palette_of_tag(0x27B0) * 16
			task.data[0] += 1
		1:
			task.data[9] += 1
			if task.data[9] >= 0:
				task.data[9] = 0
				palette.blend(task.data[8], 16, task.data[10], vm.table("gMagicalLeafBlendColors")[task.data[11]])
				palette.blend(task.data[12], 16, task.data[10], vm.table("gMagicalLeafBlendColors")[task.data[11]])
				task.data[10] += 1
				if task.data[10] == 17:
					task.data[10] = 0
					task.data[11] += 1
					if task.data[11] == 7:
						task.data[11] = 0
	if vm.args[7] == -1:
		destroy_anim_visual_task(task_id)


func anim_needle_arm_spike(sprite: Gen3BattleSprite) -> void: # `AnimNeedleArmSpike`
	var a: int = 0
	var b: int = 0
	var c: int = 0
	var x: int = 0
	var y: int = 0
	if vm.args[4] == 0:
		destroy_anim_sprite(sprite)
	else:
		if vm.args[0] == 0:
			a = get_battler_sprite_coord(vm.attacker, COORD_X_2)
			b = get_battler_sprite_coord(vm.attacker, COORD_Y_PIC_OFFSET)
		else:
			a = get_battler_sprite_coord(vm.target, COORD_X_2)
			b = get_battler_sprite_coord(vm.target, COORD_Y_PIC_OFFSET)
		sprite.data[0] = vm.args[4]
		if vm.args[1] == 0:
			sprite.x = vm.args[2] + a
			sprite.y = vm.args[3] + b
			sprite.data[5] = a
			sprite.data[6] = b
		else:
			sprite.x = a
			sprite.y = b
			sprite.data[5] = vm.args[2] + a
			sprite.data[6] = vm.args[3] + b
		x = sprite.x & 0xFFFF
		sprite.data[1] = s16(x * 16)
		y = sprite.y & 0xFFFF
		sprite.data[2] = s16(y * 16)
		sprite.data[3] = (sprite.data[5] - sprite.x) * 16 / vm.args[4]
		sprite.data[4] = (sprite.data[6] - sprite.y) * 16 / vm.args[4]
		c = arc_tan2_neg(sprite.data[5] - x, sprite.data[6] - y) - (0x8000 if is_contest() else 0) & 0xFFFF
		try_set_sprite_rot_scale(sprite, false, 0x100, 0x100, c)
		sprite.callback = anim_needle_arm_spike_step


func anim_needle_arm_spike_step(sprite: Gen3BattleSprite) -> void: # `AnimNeedleArmSpike_Step`
	if sprite.data[0] != 0:
		sprite.data[1] += sprite.data[3]
		sprite.data[2] += sprite.data[4]
		sprite.x = sprite.data[1] >> 4
		sprite.y = sprite.data[2] >> 4
		sprite.data[0] -= 1
	else:
		destroy_sprite_and_matrix(sprite)


func anim_whip_hit_wait_end(sprite: Gen3BattleSprite) -> void: # `AnimWhipHit_WaitEnd`
	if sprite.anim.ended:
		destroy_anim_sprite(sprite)


func anim_whip_hit(sprite: Gen3BattleSprite) -> void: # `AnimWhipHit`
	if get_battler_side(vm.attacker) == B_SIDE_PLAYER:
		sprite.start_anim(1)
	sprite.callback = anim_whip_hit_wait_end
	set_anim_sprite_initial_x_offset(sprite, vm.args[0])
	sprite.y += vm.args[1]


func anim_cutting_slice(sprite: Gen3BattleSprite) -> void: # `AnimCuttingSlice`
	sprite.x = get_battler_sprite_coord(vm.target, COORD_X)
	sprite.y = get_battler_sprite_coord(vm.target, COORD_Y)
	if get_battler_side(vm.target) == B_SIDE_PLAYER:
		sprite.y += 8
	sprite.callback = anim_slice_step
	if vm.args[2] == 0:
		sprite.x += vm.args[0]
	else:
		sprite.x -= vm.args[0]
		sprite.h_flip = true
	sprite.y += vm.args[1]
	sprite.data[1] -= 0x400
	sprite.data[2] += 0x400
	sprite.data[5] = vm.args[2]
	if sprite.data[5] == 1:
		sprite.data[1] = -sprite.data[1]


func anim_air_cutter_slice(sprite: Gen3BattleSprite) -> void: # `AnimAirCutterSlice`
	var x: int = 0
	var y: int = 0
	match vm.args[3]:
		1:
			x = get_battler_sprite_coord(vm.target ^ 2, COORD_X)
			y = get_battler_sprite_coord(vm.target ^ 2, COORD_Y)
		2:
			x = get_battler_sprite_coord(vm.target, COORD_X)
			y = get_battler_sprite_coord(vm.target, COORD_Y)
			if is_battler_sprite_visible(vm.target ^ 2):
				x = (get_battler_sprite_coord(vm.target ^ 2, COORD_X) + x) / 2 & 0xFF
				y = (get_battler_sprite_coord(vm.target ^ 2, COORD_Y) + y) / 2 & 0xFF
		_:
			x = get_battler_sprite_coord(vm.target, COORD_X)
			y = get_battler_sprite_coord(vm.target, COORD_Y)
	sprite.x = x
	sprite.y = y
	if get_battler_side(vm.target) == B_SIDE_PLAYER:
		sprite.y += 8
	sprite.callback = anim_slice_step
	if vm.args[2] == 0:
		sprite.x += vm.args[0]
	else:
		sprite.x -= vm.args[0]
		sprite.h_flip = true
	sprite.y += vm.args[1]
	sprite.data[1] -= 0x400
	sprite.data[2] += 0x400
	sprite.data[5] = vm.args[2]
	if sprite.data[5] == 1:
		sprite.data[1] = -sprite.data[1]


func anim_slice_step(sprite: Gen3BattleSprite) -> void: # `AnimSlice_Step`
	sprite.data[3] += sprite.data[1]
	sprite.data[4] += sprite.data[2]
	if sprite.data[5] == 0:
		sprite.data[1] += 0x18
	else:
		sprite.data[1] -= 0x18
	sprite.data[2] -= 0x18
	sprite.x2 = sprite.data[3] >> 8
	sprite.y2 = sprite.data[4] >> 8
	sprite.data[0] += 1
	if sprite.data[0] == 20:
		store_sprite_callback_in_data6(sprite, destroy_anim_sprite)
		sprite.data[0] = 3
		sprite.callback = wait_anim_for_duration


func anim_protect(sprite: Gen3BattleSprite) -> void: # `AnimProtect`
	sprite.x = get_battler_sprite_coord2(vm.attacker, COORD_X) + vm.args[0]
	sprite.y = get_battler_sprite_coord2(vm.attacker, COORD_Y) + vm.args[1] + (8 if is_contest() else 0)
	if get_battler_side(vm.attacker) == B_SIDE_PLAYER or is_contest():
		sprite.priority = get_battler_sprite_bg_priority(vm.attacker) + 1
	else:
		sprite.priority = get_battler_sprite_bg_priority(vm.attacker)
	sprite.data[0] = vm.args[2]
	sprite.data[2] = 0x100 + palette_of_tag(0x2828) * 16
	sprite.data[7] = 16
	set_reg(BLDCNT, 0x3F40)
	set_reg(BLDALPHA, (sprite.data[7] << 8 | 16 - sprite.data[7]) & 0xFFFF)
	sprite.callback = anim_protect_step


func anim_protect_step(sprite: Gen3BattleSprite) -> void: # `AnimProtect_Step`
	var i: int = 0
	var id: int = 0
	var saved_pal: int = 0
	sprite.data[5] += 96
	sprite.x2 = -(sprite.data[5] >> 8)
	sprite.data[1] += 1
	if sprite.data[1] > 1:
		sprite.data[1] = 0
		saved_pal = palette.faded_color(sprite.data[2] + 1)
		i = 0
		while i < 6:
			i += 1
			id = sprite.data[2] + i
			palette.set_faded(id, palette.faded_color(id + 1))
		palette.set_faded(sprite.data[2] + 7, saved_pal)
	if sprite.data[7] > 6 and sprite.data[0] > 0:
		sprite.data[6] += 1
		if sprite.data[6] > 1:
			sprite.data[6] = 0
			sprite.data[7] -= 1
			set_reg(BLDALPHA, (sprite.data[7] << 8 | 16 - sprite.data[7]) & 0xFFFF)
	if sprite.data[0] > 0:
		sprite.data[0] -= 1
	else:
		sprite.data[6] += 1
		if sprite.data[6] > 1:
			sprite.data[6] = 0
			sprite.data[7] += 1
			set_reg(BLDALPHA, (sprite.data[7] << 8 | 16 - sprite.data[7]) & 0xFFFF)
			if sprite.data[7] == 16:
				sprite.invisible = true
				sprite.callback = destroy_anim_sprite_and_disable_blend


func anim_milk_bottle(sprite: Gen3BattleSprite) -> void: # `AnimMilkBottle`
	sprite.x = get_battler_sprite_coord(vm.target, COORD_X_2)
	sprite.y = get_battler_sprite_coord(vm.target, COORD_Y_PIC_OFFSET) + 0xFFE8
	sprite.data[0] = 0
	sprite.data[1] = 0
	sprite.data[2] = 0
	sprite.data[3] = 0
	sprite.data[4] = 0
	sprite.data[6] = 0
	sprite.data[7] = 16
	set_reg(BLDCNT, 0x3F40)
	set_reg(BLDALPHA, (sprite.data[7] << 8 | sprite.data[6]) & 0xFFFF)
	sprite.callback = anim_milk_bottle_step1


func anim_milk_bottle_step1(sprite: Gen3BattleSprite) -> void: # `AnimMilkBottle_Step1`
	match sprite.data[0]:
		0:
			sprite.data[2] += 1
			if sprite.data[2] > 0:
				sprite.data[2] = 0
				sprite.data[1] += 1
				if sprite.data[1] & 1 != 0:
					if sprite.data[6] <= 15:
						sprite.data[6] += 1
				elif sprite.data[7] > 0:
					sprite.data[7] -= 1
				set_reg(BLDALPHA, (sprite.data[7] << 8 | sprite.data[6]) & 0xFFFF)
				if sprite.data[6] == 16 and sprite.data[7] == 0:
					sprite.data[1] = 0
					sprite.data[0] += 1
		1:
			sprite.data[1] += 1
			if sprite.data[1] > 8:
				sprite.data[1] = 0
				sprite.start_affine(1)
				sprite.data[0] += 1
		2:
			anim_milk_bottle_step2(sprite, 16, 4)
			sprite.data[1] += 1
			if sprite.data[1] > 2:
				sprite.data[1] = 0
				sprite.y += 1
			sprite.data[2] += 1
			if sprite.data[2] > 29:
				if sprite.data[2] & 1 != 0:
					if sprite.data[6] > 0:
						sprite.data[6] -= 1
				elif sprite.data[7] <= 15:
					sprite.data[7] += 1
				set_reg(BLDALPHA, (sprite.data[7] << 8 | sprite.data[6]) & 0xFFFF)
				if sprite.data[6] == 0 and sprite.data[7] == 16:
					sprite.data[1] = 0
					sprite.data[2] = 0
					sprite.data[0] += 1
		3:
			sprite.invisible = true
			sprite.data[0] += 1
		4:
			set_reg(BLDCNT, 0)
			set_reg(BLDALPHA, 0)
			destroy_anim_sprite(sprite)


func anim_milk_bottle_step2(sprite: Gen3BattleSprite, unk1: int, unk2: int) -> void: # `AnimMilkBottle_Step2`
	if sprite.data[3] <= 11:
		sprite.data[4] += 2
	if sprite.data[3] - 0x12 & 0xFFFF <= 0x17:
		sprite.data[4] -= 2
	if sprite.data[3] > 0x2F:
		sprite.data[4] += 2
	sprite.x2 = sprite.data[4] / 9
	sprite.y2 = sprite.data[4] / 14
	if sprite.y2 < 0:
		sprite.y2 *= -1
	sprite.data[3] += 1
	if sprite.data[3] > 0x3B:
		sprite.data[3] = 0


func anim_granting_stars(sprite: Gen3BattleSprite) -> void: # `AnimGrantingStars`
	if vm.args[2] == 0:
		set_sprite_coords_to_anim_attacker_coords(sprite)
	set_anim_sprite_initial_x_offset(sprite, vm.args[0])
	sprite.y += vm.args[1]
	sprite.data[0] = vm.args[5]
	sprite.data[1] = vm.args[3]
	sprite.data[2] = vm.args[4]
	store_sprite_callback_in_data6(sprite, destroy_anim_sprite)
	sprite.callback = translate_sprite_linear_fixed_point


func anim_sparkling_stars(sprite: Gen3BattleSprite) -> void: # `AnimSparklingStars`
	var battler: int = 0
	if vm.args[2] == 0:
		battler = vm.attacker
	else:
		battler = vm.target
	if is_double_battle() and is_battler_sprite_visible(battler ^ 2):
		var found: Vector2i = set_average_battler_positions(battler, vm.args[6])
		sprite.x = found.x
		sprite.y = found.y
		set_anim_sprite_initial_x_offset(sprite, vm.args[0])
		sprite.y += vm.args[1]
	else:
		if vm.args[6] == 0:
			sprite.x = get_battler_sprite_coord(battler, COORD_X)
			sprite.y = get_battler_sprite_coord(battler, COORD_Y) + vm.args[1]
		else:
			sprite.x = get_battler_sprite_coord(battler, COORD_X_2)
			sprite.y = get_battler_sprite_coord(battler, COORD_Y_PIC_OFFSET) + vm.args[1]
		set_anim_sprite_initial_x_offset(sprite, vm.args[0])
	sprite.data[0] = vm.args[5]
	sprite.data[1] = vm.args[3]
	sprite.data[2] = vm.args[4]
	store_sprite_callback_in_data6(sprite, destroy_anim_sprite)
	sprite.callback = translate_sprite_linear_fixed_point


func anim_sleep_letter_z(sprite: Gen3BattleSprite) -> void: # `AnimSleepLetterZ`
	set_sprite_coords_to_anim_attacker_coords(sprite)
	if get_battler_side(vm.attacker) == B_SIDE_PLAYER:
		sprite.x += vm.args[0]
		sprite.y += vm.args[1]
		sprite.data[3] = 1
	else:
		sprite.x -= vm.args[0]
		sprite.y += vm.args[1]
		sprite.data[3] = -1
		sprite.start_affine(1)
	sprite.callback = anim_sleep_letter_z_step


func anim_sleep_letter_z_step(sprite: Gen3BattleSprite) -> void: # `AnimSleepLetterZ_Step`
	sprite.y2 = -(sprite.data[0] / 0x28)
	sprite.x2 = sprite.data[4] / 10
	sprite.data[4] += sprite.data[3] * 2
	sprite.data[0] += sprite.data[1]
	sprite.data[1] += 1
	if sprite.data[1] > 60:
		destroy_sprite_and_matrix(sprite)


func anim_lock_on_target(sprite: Gen3BattleSprite) -> void: # `AnimLockOnTarget`
	sprite.x -= 32
	sprite.y -= 32
	sprite.data[0] = 20
	sprite.callback = wait_anim_for_duration
	store_sprite_callback_in_data6(sprite, anim_lock_on_target_step1)


func anim_lock_on_target_step1(sprite: Gen3BattleSprite) -> void: # `AnimLockOnTarget_Step1`
	match sprite.data[5] & 1:
		0:
			sprite.data[0] = 1
			sprite.callback = wait_anim_for_duration
			store_sprite_callback_in_data6(sprite, anim_lock_on_target_step1)
		1:
			sprite.x += sprite.x2
			sprite.y += sprite.y2
			sprite.y2 = 0
			sprite.x2 = 0
			sprite.data[0] = 8
			sprite.data[2] = sprite.x + vm.table("gInclineMonCoordTable")[sprite.data[5] >> 8][0]
			sprite.data[4] = sprite.y + vm.table("gInclineMonCoordTable")[sprite.data[5] >> 8][1]
			sprite.callback = start_anim_linear_translation
			store_sprite_callback_in_data6(sprite, anim_lock_on_target_step2)
			sprite.data[5] += 0x100
			play(SE_M_LOCK_ON, battle_anim_adjust_panning(SOUND_PAN_TARGET))
	sprite.data[5] ^= 1


func anim_lock_on_target_step2(sprite: Gen3BattleSprite) -> void: # `AnimLockOnTarget_Step2`
	if sprite.data[5] >> 8 == 4:
		sprite.data[0] = 10
		sprite.callback = wait_anim_for_duration
		store_sprite_callback_in_data6(sprite, anim_lock_on_target_step3)
	else:
		sprite.callback = anim_lock_on_target_step1


func anim_lock_on_target_step3(sprite: Gen3BattleSprite) -> void: # `AnimLockOnTarget_Step3`
	var a: int = 0
	var b: int = 0
	if sprite.affine_param == 0:
		sprite.data[0] = 3
		sprite.data[1] = 0
		sprite.data[2] = 0
		sprite.callback = wait_anim_for_duration
		store_sprite_callback_in_data6(sprite, anim_lock_on_target_step4)
	else:
		match sprite.affine_param:
			1:
				a = -8
				b = -8
			2:
				a = -8
				b = 8
			3:
				a = 8
				b = -8
			_:
				a = 8
				b = 8
		sprite.x += sprite.x2
		sprite.y += sprite.y2
		sprite.y2 = 0
		sprite.x2 = 0
		sprite.data[0] = 6
		sprite.data[2] = get_battler_sprite_coord(vm.target, COORD_X_2) + a
		sprite.data[4] = get_battler_sprite_coord(vm.target, COORD_Y_PIC_OFFSET) + b
		sprite.callback = start_anim_linear_translation
		store_sprite_callback_in_data6(sprite, anim_lock_on_target_step5)


func anim_lock_on_target_step4(sprite: Gen3BattleSprite) -> void: # `AnimLockOnTarget_Step4`
	if sprite.data[2] == 0:
		sprite.data[1] += 3
		if sprite.data[1] > 16:
			sprite.data[1] = 16
	else:
		sprite.data[1] -= 3
		if sprite.data[1] < 0:
			sprite.data[1] = 0
	blend_palettes(get_battle_palettes_mask(true, true, true, true, true, false, false), sprite.data[1], 0x7FFF)
	if sprite.data[1] == 16:
		sprite.data[2] += 1
		var pal: int = sprite.palette
		copy_palette(0x100 + pal * 16 + 8, 0x100 + pal * 16 + 1 & 0xFFFF, 2)
		play(SE_M_LEER, battle_anim_adjust_panning(SOUND_PAN_TARGET))
	elif sprite.data[1] == 0:
		sprite.callback = anim_lock_on_target_step5


func anim_lock_on_target_step5(sprite: Gen3BattleSprite) -> void: # `AnimLockOnTarget_Step5`
	if vm.args[7] & 0xFFFF == 0xFFFF:
		sprite.data[1] = 0
		sprite.data[0] = 0
		sprite.callback = anim_lock_on_target_step6


func anim_lock_on_target_step6(sprite: Gen3BattleSprite) -> void: # `AnimLockOnTarget_Step6`
	if sprite.data[0] % 3 == 0:
		sprite.data[1] += 1
		sprite.invisible = not sprite.invisible
	sprite.data[0] += 1
	if sprite.data[1] == 8:
		destroy_anim_sprite(sprite)


func anim_lock_on_move_target(sprite: Gen3BattleSprite) -> void: # `AnimLockOnMoveTarget`
	sprite.affine_param = vm.args[0] & 0xFFFF
	if vm.args[0] == 1:
		sprite.x -= 0x18
		sprite.y -= 0x18
	elif vm.args[0] == 2:
		sprite.x -= 0x18
		sprite.y += 0x18
		sprite.mirror = Gen3BattleSprite.FLIP_V
	elif vm.args[0] == 3:
		sprite.x += 0x18
		sprite.y -= 0x18
		sprite.mirror = Gen3BattleSprite.FLIP_H
	else:
		sprite.x += 0x18
		sprite.y += 0x18
		sprite.mirror = Gen3BattleSprite.FLIP_H | Gen3BattleSprite.FLIP_V
	sprite.tile = (sprite.tile + 16) & 0xFFFF
	sprite.callback = anim_lock_on_target
	sprite.callback.call(sprite)
