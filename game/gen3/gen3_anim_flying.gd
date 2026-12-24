class_name Gen3AnimFlying
extends Gen3AnimMotion # Flying moves, as `battle_anim_*.c` writes them.

const ANIM_TAG_GUST: int = 10009


func anim_elliptical_gust(sprite: Gen3BattleSprite) -> void: # `AnimEllipticalGust`
	init_sprite_pos_to_anim_target(sprite, false)
	sprite.y += 20
	sprite.data[1] = 191
	sprite.callback = anim_elliptical_gust_step
	sprite.callback.call(sprite)


func anim_elliptical_gust_step(sprite: Gen3BattleSprite) -> void: # `AnimEllipticalGust_Step`
	sprite.x2 = sine(sprite.data[1], 32)
	sprite.y2 = cosine(sprite.data[1], 8)
	sprite.data[1] += 5
	sprite.data[1] &= 0xFF
	sprite.data[0] += 1
	if sprite.data[0] == 71:
		destroy_anim_sprite(sprite)


func anim_task_animate_gust_tornado_palette(task_id: int) -> void: # `AnimTask_AnimateGustTornadoPalette`
	tasks[task_id].data[0] = vm.args[1]
	tasks[task_id].data[1] = vm.args[0]
	tasks[task_id].data[2] = palette_of_tag(ANIM_TAG_GUST)
	tasks[task_id].run = anim_task_animate_gust_tornado_palette_step


func anim_task_animate_gust_tornado_palette_step(task_id: int) -> void: # `AnimTask_AnimateGustTornadoPalette_Step`
	var data2: int = 0
	var temp: int = 0
	var i: int = 0
	var base: int = 0
	tasks[task_id].data[10] += 1
	if tasks[task_id].data[10] - 1 == tasks[task_id].data[1]:
		tasks[task_id].data[10] = 0
		data2 = tasks[task_id].data[2] & 0xFF
		temp = palette.faded_color(0x100 + data2 * 16 + 8)
		i = 7
		base = data2 * 16
		while true:
			palette.set_faded(base + 0x100 + 1 + i, palette.faded_color(base + 0x100 + i))
			i -= 1
			if i <= 0:
				break
		palette.set_faded(base + 0x100 + 1, temp)
	tasks[task_id].data[0] -= 1
	if tasks[task_id].data[0] == 0:
		destroy_anim_visual_task(task_id)


func anim_gust_to_target(sprite: Gen3BattleSprite) -> void: # `AnimGustToTarget`
	init_sprite_pos_to_anim_attacker(sprite, true)
	if get_battler_side(vm.attacker) != B_SIDE_PLAYER:
		vm.args[2] = -vm.args[2]
	sprite.data[0] = vm.args[4]
	sprite.data[1] = sprite.x
	sprite.data[2] = get_battler_sprite_coord(vm.target, COORD_X_2) + vm.args[2]
	sprite.data[3] = sprite.y
	sprite.data[4] = get_battler_sprite_coord(vm.target, COORD_Y_PIC_OFFSET) + vm.args[3]
	init_anim_linear_translation(sprite)
	sprite.callback = run_stored_callback_when_affine_anim_ends
	store_sprite_callback_in_data6(sprite, anim_gust_to_target_step)


func anim_gust_to_target_step(sprite: Gen3BattleSprite) -> void: # `AnimGustToTarget_Step`
	if anim_translate_linear(sprite):
		destroy_anim_sprite(sprite)


func anim_air_wave_crescent(sprite: Gen3BattleSprite) -> void: # `AnimAirWaveCrescent`
	if is_contest():
		vm.args[1] = -vm.args[1]
		vm.args[3] = -vm.args[3]
	if get_battler_side(vm.attacker) != B_SIDE_PLAYER:
		vm.args[0] = -vm.args[0]
		vm.args[1] = -vm.args[1]
		vm.args[2] = -vm.args[2]
		vm.args[3] = -vm.args[3]
	sprite.x = get_battler_sprite_coord(vm.attacker, COORD_X_2)
	sprite.y = get_battler_sprite_coord(vm.attacker, COORD_Y_PIC_OFFSET)
	sprite.x += vm.args[0]
	sprite.y += vm.args[1]
	sprite.data[0] = vm.args[4]
	if vm.args[6] == 0:
		sprite.data[2] = get_battler_sprite_coord(vm.target, COORD_X_2)
		sprite.data[4] = get_battler_sprite_coord(vm.target, COORD_Y_PIC_OFFSET)
	else:
		var found: Vector2i = set_average_battler_positions(vm.target, 1)
		sprite.data[2] = found.x
		sprite.data[4] = found.y
	sprite.data[2] = sprite.data[2] + vm.args[2]
	sprite.data[4] = sprite.data[4] + vm.args[3]
	sprite.callback = start_anim_linear_translation
	store_sprite_callback_in_data6(sprite, destroy_anim_sprite)
	sprite.anim.seek(vm.args[5])


func anim_fly_ball_up(sprite: Gen3BattleSprite) -> void: # `AnimFlyBallUp`
	init_sprite_pos_to_anim_attacker(sprite, true)
	sprite.data[0] = vm.args[2]
	sprite.data[1] = vm.args[3]
	sprite.callback = anim_fly_ball_up_step
	sprites[get_anim_battler_sprite_id(ANIM_ATTACKER)].invisible = true


func anim_fly_ball_up_step(sprite: Gen3BattleSprite) -> void: # `AnimFlyBallUp_Step`
	if sprite.data[0] > 0:
		sprite.data[0] -= 1
	else:
		sprite.data[2] += sprite.data[1]
		sprite.y2 -= sprite.data[2] >> 8
	if sprite.y + sprite.y2 < -32:
		destroy_anim_sprite(sprite)


func anim_fly_ball_attack(sprite: Gen3BattleSprite) -> void: # `AnimFlyBallAttack`
	if get_battler_side(vm.attacker) != B_SIDE_PLAYER:
		sprite.x = 272
		sprite.y = -32
		sprite.start_affine(1)
	else:
		sprite.x = -32
		sprite.y = -32
	sprite.data[0] = vm.args[0]
	sprite.data[1] = sprite.x
	sprite.data[2] = get_battler_sprite_coord(vm.target, COORD_X_2)
	sprite.data[3] = sprite.y
	sprite.data[4] = get_battler_sprite_coord(vm.target, COORD_Y_PIC_OFFSET)
	init_anim_linear_translation(sprite)
	sprite.callback = anim_fly_ball_attack_step


func anim_fly_ball_attack_step(sprite: Gen3BattleSprite) -> void: # `AnimFlyBallAttack_Step`
	sprite.data[0] = 1
	anim_translate_linear(sprite)
	if (sprite.data[3] & 0xFFFF) >> 8 > 200:
		sprite.x += sprite.x2
		sprite.x2 = 0
		sprite.data[3] &= 0xFF
	if sprite.x + sprite.x2 < -32 or sprite.x + sprite.x2 > 272 or sprite.y + sprite.y2 > 160:
		sprites[get_anim_battler_sprite_id(ANIM_ATTACKER)].invisible = false
		destroy_anim_sprite(sprite)


func destroy_anim_sprite_after_timer(sprite: Gen3BattleSprite) -> void: # `DestroyAnimSpriteAfterTimer`
	sprite.data[0] -= 1
	if sprite.data[0] + 1 <= 0:
		if sprite.affine_mode & ST_OAM_AFFINE_ON_MASK != 0:
			sprite.affine_mode = ST_OAM_AFFINE_OFF
		stage.destroy_sprite(sprite)
		vm.visual_tasks -= 1


func anim_falling_feather(sprite: Gen3BattleSprite) -> void: # `AnimFallingFeather`: the bit fields of its struct are kept in `links`.
	var battler: int = vm.attacker if vm.args[7] & 0x100 != 0 else vm.target
	if get_battler_side(battler) == 0:
		vm.args[0] = -vm.args[0]
	var top: int = get_battler_sprite_coord(battler, COORD_Y)
	sprite.x = get_battler_sprite_coord(battler, COORD_X) + vm.args[0]
	sprite.y = top + vm.args[1]
	sprite.data[1] = vm.args[2] & 0xFF
	sprite.data[2] = vm.args[3]
	sprite.data[3] = vm.args[4]
	sprite.data[5] = vm.args[2] >> 8 & 0xFF
	var behind: bool = sprite.data[1] >= 64 and sprite.data[1] <= 191
	sprite.priority = get_battler_sprite_bg_priority(battler) + int(behind and not is_contest())
	sprite.links = {"height": sprite.y << 8, "floor": top + vm.args[6], "sway": [vm.args[5] & 0xFF, vm.args[5] >> 8 & 0xFF], "side": 0, "front": not behind, "turn": false, "held": false, "quadrant": sprite.data[1] >> 6}
	if behind == (vm.args[3] & 0x8000 == 0):
		_flip_feather(sprite)
	_swing_feather(sprite)
	sprite.callback = anim_falling_feather_step


func _flip_feather(sprite: Gen3BattleSprite) -> void:
	sprite.h_flip = not sprite.h_flip
	sprite.start_anim(int(sprite.h_flip))


func _swing_feather(sprite: Gen3BattleSprite) -> void:
	sprite.x2 = int(sprite.links["sway"][int(sprite.links["side"])]) * SINE[sprite.data[1]] >> 8
	var angle: int = ((-sprite.x2 >> 1) + sprite.data[5]) & 0xFF
	sprite.matrix = Vector4i(SINE[angle + 64], SINE[angle], -SINE[angle], SINE[angle + 64])


func anim_falling_feather_step(sprite: Gen3BattleSprite) -> void: # `AnimFallingFeather_Step`
	var state: Dictionary = sprite.links
	if state["held"]:
		state["held"] = false
		return
	var quadrant: int = sprite.data[1] >> 6
	var before: int = int(state["quadrant"])
	if before == quadrant ^ 1:
		state["turn"] = true
		state["held"] = quadrant != 3
	elif before == 3 - quadrant:
		state["held"] = true
		if quadrant == 0 or quadrant == 3:
			state["side"] = int(state["side"]) ^ 1
	elif state["turn"]:
		_flip_feather(sprite)
		if not is_contest():
			sprite.priority += 1 if state["front"] else -1
			state["front"] = not state["front"]
		state["turn"] = false
	state["quadrant"] = quadrant
	_swing_feather(sprite)
	state["height"] = int(state["height"]) + sprite.data[3]
	sprite.y = int(state["height"]) >> 8
	var speed: int = sprite.data[2] & 0x7FFF
	sprite.data[1] = (sprite.data[1] + (-speed if sprite.data[2] & 0x8000 != 0 else speed)) & 0xFF
	if sprite.y + sprite.y2 >= int(state["floor"]):
		sprite.data[0] = 0
		sprite.callback = destroy_anim_sprite_after_timer


func anim_whirlwind_line(sprite: Gen3BattleSprite) -> void: # `AnimWhirlwindLine`
	if vm.args[2] == ANIM_ATTACKER:
		init_sprite_pos_to_anim_attacker(sprite, false)
	else:
		init_sprite_pos_to_anim_target(sprite, false)
	if vm.args[2] == ANIM_ATTACKER and get_battler_side(vm.attacker) == B_SIDE_PLAYER or vm.args[2] == ANIM_TARGET and get_battler_side(vm.target) == B_SIDE_PLAYER:
		sprite.x += 8
	sprite.anim.seek(vm.args[4])
	sprite.x -= 32
	sprite.data[1] = 0x0CCC
	var offset: int = vm.args[4] & 0xFFFF
	var mult: int = 12
	sprite.x2 += mult * offset
	sprite.data[0] = s16(offset)
	sprite.data[7] = vm.args[3]
	sprite.callback = anim_whirlwind_line_step


func anim_whirlwind_line_step(sprite: Gen3BattleSprite) -> void: # `AnimWhirlwindLine_Step`
	sprite.x2 += sprite.data[1] >> 8
	sprite.data[0] += 1
	if sprite.data[0] == 6:
		sprite.data[0] = 0
		sprite.x2 = 0
		sprite.start_anim(0)
	sprite.data[7] -= 1
	if sprite.data[7] == -1:
		destroy_anim_sprite(sprite)


func anim_task_drill_peck_hit_splats(task: int) -> void: # `AnimTask_DrillPeckHitSplats`
	if tasks[task].data[0] % 32 == 0:
		vm.visual_tasks += 1
		vm.args[0] = sine(tasks[task].data[0], -13)
		vm.args[1] = cosine(tasks[task].data[0], -13)
		vm.args[2] = 1
		vm.args[3] = 3
		create_sprite_and_animate(vm.template("gFlashingHitSplatSpriteTemplate"), get_battler_sprite_coord(vm.target, COORD_X_2), get_battler_sprite_coord(vm.target, COORD_Y_PIC_OFFSET), 3)
	tasks[task].data[0] += 8
	if tasks[task].data[0] > 255:
		destroy_anim_visual_task(task)


func anim_bounce_ball_shrink(sprite: Gen3BattleSprite) -> void: # `AnimBounceBallShrink`
	match sprite.data[0]:
		0:
			init_sprite_pos_to_anim_attacker(sprite, true)
			sprites[get_anim_battler_sprite_id(ANIM_ATTACKER)].invisible = true
			sprite.data[0] += 1
		1:
			if sprite.affine.ended:
				destroy_anim_sprite(sprite)


func anim_bounce_ball_land(sprite: Gen3BattleSprite) -> void: # `AnimBounceBallLand`
	match sprite.data[0]:
		0:
			sprite.y = get_battler_sprite_coord(vm.target, COORD_Y)
			sprite.y2 = -sprite.y - 32
			sprite.data[0] += 1
		1:
			sprite.y2 += 10
			if sprite.y2 >= 0:
				sprite.data[0] += 1
		2:
			sprite.y2 -= 10
			if sprite.y + sprite.y2 < -32:
				sprites[get_anim_battler_sprite_id(ANIM_ATTACKER)].invisible = false
				destroy_anim_sprite(sprite)


func anim_dive_ball(sprite: Gen3BattleSprite) -> void: # `AnimDiveBall`
	init_sprite_pos_to_anim_attacker(sprite, true)
	sprite.data[0] = vm.args[2]
	sprite.data[1] = vm.args[3]
	sprite.callback = anim_dive_ball_step1
	sprites[get_anim_battler_sprite_id(ANIM_ATTACKER)].invisible = true


func anim_dive_ball_step1(sprite: Gen3BattleSprite) -> void: # `AnimDiveBall_Step1`
	if sprite.data[0] > 0:
		sprite.data[0] -= 1
	elif sprite.y + sprite.y2 > -32:
		sprite.data[2] += sprite.data[1]
		sprite.y2 -= sprite.data[2] >> 8
	else:
		sprite.invisible = true
		sprite.data[3] += 1
		if sprite.data[3] - 1 > 20:
			sprite.callback = anim_dive_ball_step2


func anim_dive_ball_step2(sprite: Gen3BattleSprite) -> void: # `AnimDiveBall_Step2`
	sprite.y2 += sprite.data[2] >> 8
	if sprite.y + sprite.y2 > -32:
		sprite.invisible = false
	if sprite.y2 > 0:
		destroy_anim_sprite(sprite)


func anim_dive_water_splash(sprite: Gen3BattleSprite) -> void: # `AnimDiveWaterSplash`
	var t1: int = 0
	var t2: int = 0
	match sprite.data[0]:
		0:
			if vm.args[0] == 0:
				sprite.x = get_battler_sprite_coord(vm.attacker, COORD_X)
				sprite.y = get_battler_sprite_coord(vm.attacker, COORD_Y)
			else:
				sprite.x = get_battler_sprite_coord(vm.target, COORD_X)
				sprite.y = get_battler_sprite_coord(vm.target, COORD_Y)
			sprite.data[1] = 0x200
			try_set_sprite_rot_scale(sprite, false, 0x100, sprite.data[1], 0)
			sprite.data[0] += 1
		1:
			if sprite.data[2] <= 11:
				sprite.data[1] -= 40
			else:
				sprite.data[1] += 40
			sprite.data[2] += 1
			try_set_sprite_rot_scale(sprite, false, 0x100, sprite.data[1], 0)
			t1 = 0x3D00
			t2 = t1 / sprite.matrix.w + 1
			if t2 > 128:
				t2 = 128
			t2 = (64 - t2) / 2
			sprite.y2 = t2
			if sprite.data[2] == 24:
				reset_sprite_rot_scale_preserve_affine(sprite)
				destroy_anim_sprite(sprite)


func anim_spray_water_droplet(sprite: Gen3BattleSprite) -> void: # `AnimSprayWaterDroplet`
	var v1: int = 0x1FF & random()
	var v2: int = 0x7F & random()
	if v1 % 2 != 0:
		sprite.data[0] = 736 + v1
	else:
		sprite.data[0] = 736 - v1
	if v2 % 2 != 0:
		sprite.data[1] = 896 + v2
	else:
		sprite.data[1] = 896 - v2
	sprite.data[2] = vm.args[0]
	if sprite.data[2] != 0:
		sprite.mirror = Gen3BattleSprite.FLIP_H
	if vm.args[1] == 0:
		sprite.x = get_battler_sprite_coord(vm.attacker, COORD_X)
		sprite.y = get_battler_sprite_coord(vm.attacker, COORD_Y) + 32
	else:
		sprite.x = get_battler_sprite_coord(vm.target, COORD_X)
		sprite.y = get_battler_sprite_coord(vm.target, COORD_Y) + 32
	sprite.callback = anim_spray_water_droplet_step


func anim_spray_water_droplet_step(sprite: Gen3BattleSprite) -> void: # `AnimSprayWaterDroplet_Step`
	if sprite.data[2] == 0:
		sprite.x2 += sprite.data[0] >> 8
		sprite.y2 -= sprite.data[1] >> 8
	else:
		sprite.x2 -= sprite.data[0] >> 8
		sprite.y2 -= sprite.data[1] >> 8
	sprite.data[0] = sprite.data[0]
	sprite.data[1] -= 32
	if sprite.data[0] < 0:
		sprite.data[0] = 0
	sprite.data[3] += 1
	if sprite.data[3] == 31:
		destroy_anim_sprite(sprite)


func anim_sky_attack_bird(sprite: Gen3BattleSprite) -> void: # `AnimSkyAttackBird`
	var posx: int = sprite.x
	var posy: int = sprite.y
	sprite.x = get_battler_sprite_coord(vm.attacker, COORD_X_2)
	sprite.y = get_battler_sprite_coord(vm.attacker, COORD_Y_PIC_OFFSET)
	sprite.data[4] = sprite.x << 4
	sprite.data[5] = sprite.y << 4
	sprite.data[6] = (posx - sprite.x << 4) / 12
	sprite.data[7] = (posy - sprite.y << 4) / 12
	var rotation: int = arc_tan2_neg(posx - sprite.x, posy - sprite.y)
	rotation = (rotation - 0x4000) & 0xFFFF
	try_set_sprite_rot_scale(sprite, true, 0x100, 0x100, rotation)
	sprite.callback = anim_sky_attack_bird_step


func anim_sky_attack_bird_step(sprite: Gen3BattleSprite) -> void: # `AnimSkyAttackBird_Step`
	sprite.data[4] += sprite.data[6]
	sprite.data[5] += sprite.data[7]
	sprite.x = sprite.data[4] >> 4
	sprite.y = sprite.data[5] >> 4
	if sprite.x > 285 or sprite.x < -45 or sprite.y > 157 or sprite.y < -45:
		destroy_sprite_and_matrix(sprite)
