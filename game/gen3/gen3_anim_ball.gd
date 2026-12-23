class_name Gen3AnimBall
extends Gen3AnimMotion # Balls thrown, opened, shaken and caught, shinies and substitutes, as `battle_anim_*.c` writes them.

const ANIM_TAG_GOLD_STARS: int = 10233
const ANIM_TAG_POKEBLOCK: int = 10269
const BALL_3_SHAKES_SUCCESS: int = 4
const BALL_FALLING: int = 0
const BALL_NEXT_MOVE: int = 5
const BALL_NO_SHAKES: int = 0
const BALL_PIVOT_1: int = 1
const BALL_PIVOT_2: int = 3
const BALL_RISING: int = 1
const BALL_ROLL_1: int = 0
const BALL_ROLL_2: int = 2
const BALL_ROLL_3: int = 4
const BALL_ROTATE_LEFT: int = 2
const BALL_ROTATE_RIGHT: int = 1
const BALL_TRAINER_BLOCK: int = 5
const BALL_GHOST_DODGE: int = 6 # FireRed's.
const CRY_MODE_DOUBLES: int = 1
const CRY_MODE_WEAK: int = 11
const CRY_MODE_WEAK_DOUBLES: int = 12
const MOVE_CLAMP: int = 128
const MOVE_FIRE_SPIN: int = 83
const MOVE_SAND_TOMB: int = 328
const MOVE_WHIRLPOOL: int = 250
const SE_BALL: int = 23
const SE_BALL_BOUNCE_1: int = 56
const SE_BALL_BOUNCE_2: int = 57
const SE_BALL_BOUNCE_3: int = 58
const SE_BALL_BOUNCE_4: int = 59
const SE_BALL_OPEN: int = 15
const SE_BALL_THROW: int = 61
const SE_BALL_TRADE: int = 60
const SE_RG_BALL_CLICK: int = 254
const SE_SHINY: int = 102
const SAFARI_REACTIONS: int = 3
const TAG_HEALTHBOX_PALS_1: int = 55049
const TAG_HEALTHBOX_PALS_2: int = 55050
const BALLS: Dictionary = {1: 4, 2: 3, 3: 1, 5: 2, 6: 5, 7: 6, 8: 7, 9: 8, 10: 9, 11: 10, 12: 11} # Ball numbers by item.
const MASTER_BALL: int = 4
const SEND_OUT_FROM: Array[Vector2i] = [Vector2i(24, 68), Vector2i(48, 70), Vector2i(32, 64)] # Whose hand the ball leaves: the Hoenn players', the Kanto ones' and the Poké Dude's.
const CAUGHT: Dictionary = {&"ruby": 371, &"firered": 319, &"emerald": 531}
const BURSTS: Array[String] = ["poke", "great", "safari", "ultra", "master", "safari", "dive", "ultra", "repeat", "timer", "great", "premier"] # `sBallParticleAnimationFuncs`.


func anim_task_load_healthbox_pals_for_level_up(task_id: int) -> void: # `AnimTask_LoadHealthboxPalsForLevelUp`
	var box: Gen3Healthbox = mons.views[vm.attacker].healthbox
	if box != null:
		var banks := Vector2i(palette.alloc_sprite(TAG_HEALTHBOX_PALS_1) & 15, palette.alloc_sprite(TAG_HEALTHBOX_PALS_2) & 15)
		copy_palette(Gen3Palette.OBJ_OFFSET + box.main.palette * 16, Gen3Palette.OBJ_OFFSET + banks.x * 16, 16)
		copy_palette(Gen3Palette.OBJ_OFFSET + box.bar.palette * 16, Gen3Palette.OBJ_OFFSET + banks.y * 16, 16)
		vm.box_banks = Vector2i(box.main.palette, box.bar.palette)
		_tint_healthbox(box, banks)
	destroy_anim_visual_task(task_id)


func _tint_healthbox(box: Gen3Healthbox, banks: Vector2i) -> void:
	box.main.palette = banks.x
	box.other.palette = banks.x
	box.bar.palette = banks.y


func anim_task_free_healthbox_pals_for_level_up(task_id: int) -> void: # `AnimTask_FreeHealthboxPalsForLevelUp`
	if mons.views[vm.attacker].healthbox != null:
		_tint_healthbox(mons.views[vm.attacker].healthbox, vm.box_banks)
	free_palette(TAG_HEALTHBOX_PALS_1)
	free_palette(TAG_HEALTHBOX_PALS_2)
	destroy_anim_visual_task(task_id)


func anim_task_flash_healthbox_on_level_up(task_id: int) -> void: # `AnimTask_FlashHealthboxOnLevelUp`
	tasks[task_id].data[10] = vm.args[0]
	tasks[task_id].data[11] = vm.args[1]
	tasks[task_id].run = anim_task_flash_healthbox_on_level_up_step


func anim_task_flash_healthbox_on_level_up_step(task_id: int) -> void: # `AnimTask_FlashHealthboxOnLevelUp_Step`
	var palette_num: int = 0
	var palette_offset: int = 0
	var color_offset: int = 0
	tasks[task_id].data[0] += 1
	tasks[task_id].data[0] += 1
	if tasks[task_id].data[0] - 1 >= tasks[task_id].data[11]:
		tasks[task_id].data[0] = 0
		palette_num = palette_of_tag(TAG_HEALTHBOX_PALS_1)
		color_offset = 6 if tasks[task_id].data[10] == 0 else 2
		match tasks[task_id].data[1]:
			0:
				tasks[task_id].data[2] += 2
				if tasks[task_id].data[2] > 16:
					tasks[task_id].data[2] = 16
				palette_offset = 0x100 + palette_num * 16
				palette.blend(palette_offset + color_offset & 0xFFFF, 1, tasks[task_id].data[2], 0x7F74)
				if tasks[task_id].data[2] == 16:
					tasks[task_id].data[1] += 1
			1:
				tasks[task_id].data[2] -= 2
				if tasks[task_id].data[2] < 0:
					tasks[task_id].data[2] = 0
				palette_offset = 0x100 + palette_num * 16
				palette.blend(palette_offset + color_offset & 0xFFFF, 1, tasks[task_id].data[2], 0x7F74)
				if tasks[task_id].data[2] == 0:
					destroy_anim_visual_task(task_id)


func anim_task_switch_out_shrink_mon(task_id: int) -> void: # `AnimTask_SwitchOutShrinkMon`
	var sprite_id: int = vm.battler_sprites[vm.attacker]
	match tasks[task_id].data[0]:
		0:
			prepare_battler_sprite_for_rot_scale(sprite_id, ST_OAM_OBJ_NORMAL)
			tasks[task_id].data[10] = 0x100
			tasks[task_id].data[0] += 1
		1:
			tasks[task_id].data[10] += 0x30
			set_sprite_rot_scale(sprite_id, tasks[task_id].data[10], tasks[task_id].data[10], 0)
			set_battler_sprite_y_offset_from_y_scale(sprite_id)
			if tasks[task_id].data[10] >= 0x2D0:
				tasks[task_id].data[0] += 1
		2:
			reset_sprite_rot_scale(sprite_id)
			sprites[sprite_id].invisible = true
			destroy_anim_visual_task(task_id)


func anim_task_switch_out_ball_effect(task_id: int) -> void: # `AnimTask_SwitchOutBallEffect`
	var task: Gen3BattleTask = tasks[task_id]
	if task.data[0] == 0:
		var own: Gen3BattleSprite = sprites[vm.battler_sprites[vm.attacker]]
		var ball: int = vm.ball_of(vm.attacker)
		task.data[10] = animate_ball_open_particles(get_battler_sprite_coord(vm.attacker, COORD_X), get_battler_sprite_coord(vm.attacker, COORD_Y) + 32, own.priority, own.subpriority, ball)
		task.data[11] = launch_ball_fade_mon_task(false, vm.attacker, 14, ball)
		task.data[0] += 1
	elif not tasks[task.data[10]].active and not tasks[task.data[11]].active:
		destroy_anim_visual_task(task_id)


func anim_task_load_ball_gfx(task_id: int) -> void: # `AnimTask_LoadBallGfx`
	vm.load_ball(item_id_to_ball_id(vm.item))
	destroy_anim_visual_task(task_id)


func anim_task_free_ball_gfx(task_id: int) -> void: # `AnimTask_FreeBallGfx`
	vm.free_ball(item_id_to_ball_id(vm.item))
	destroy_anim_visual_task(task_id)


func anim_task_is_ball_blocked_by_trainer(task_id: int) -> void: # `AnimTask_IsBallBlockedByTrainer`
	if vm.throw_case == BALL_TRAINER_BLOCK:
		vm.args[7] = -1
	elif vm.throw_case == BALL_GHOST_DODGE:
		vm.args[7] = -2
	else:
		vm.args[7] = 0
	destroy_anim_visual_task(task_id)


func item_id_to_ball_id(item: int) -> int: # `ItemIdToBallId`: an item that is no ball counts as a Poké Ball.
	return BALLS.get(item, 0)


func anim_task_throw_ball(task_id: int) -> void: # `AnimTask_ThrowBall`
	_throw(task_id, Vector2i(32, 80), Vector2i(get_battler_sprite_coord(vm.target, COORD_X), get_battler_sprite_coord(vm.target, COORD_Y) - 16))
	sprites[tasks[task_id].data[0]].callback = ball_throw
	vm.wild_invisible = sprites[vm.battler_sprites[vm.target]].invisible
	tasks[task_id].run = anim_task_throw_ball_step


func _throw(task_id: int, from: Vector2i, to: Vector2i) -> void:
	var ball: int = item_id_to_ball_id(vm.item)
	vm.load_ball(ball)
	var id: int = create_sprite(vm.ball_template(ball), from.x, from.y, 29)
	sprites[id].data[0] = 34
	sprites[id].data[1] = to.x
	sprites[id].data[2] = to.y
	tasks[task_id].data[0] = id


func anim_task_throw_ball_step(task_id: int) -> void: # `AnimTask_ThrowBall_Step`
	var sprite_id: int = tasks[task_id].data[0] & 0xFF
	if sprites[sprite_id].data[0] & 0xFFFF == 0xFFFF:
		destroy_anim_visual_task(task_id)


func anim_task_throw_ball_standing_trainer(task_id: int) -> void: # `AnimTask_ThrowBall_StandingTrainer`
	var x: int = 0
	var y: int = 0
	if vm.flags & 0x200 != 0:
		x = 32
		y = 11
	else:
		x = 23
		y = 5
	var ball_id: int = item_id_to_ball_id(vm.item)
	var subpriority: int = get_battler_sprite_subpriority(get_battler_at_position(B_POSITION_OPPONENT_LEFT)) + 1 & 0xFF
	var sprite_id: int = create_sprite(vm.ball_template(ball_id), x + 32, y | 80, subpriority)
	sprites[sprite_id].data[0] = 34
	sprites[sprite_id].data[1] = get_battler_sprite_coord(vm.target, COORD_X)
	sprites[sprite_id].data[2] = get_battler_sprite_coord(vm.target, COORD_Y) - 16
	sprites[sprite_id].callback = Callable()
	sprites[vm.battler_sprites[get_battler_at_position(B_POSITION_PLAYER_LEFT)]].callback = trainer_throw_object
	tasks[task_id].data[0] = sprite_id
	tasks[task_id].run = anim_task_throw_ball_standing_trainer_step


func anim_task_throw_ball_standing_trainer_step(task_id: int) -> void: # `AnimTask_ThrowBall_StandingTrainer_Step`
	if sprites[vm.battler_sprites[get_battler_at_position(B_POSITION_PLAYER_LEFT)]].anim.cmd_index == 1:
		play(SE_BALL_THROW, 0)
		sprites[tasks[task_id].data[0]].callback = ball_throw
		stage.create_task(task_player_throw_wait, 10)
		tasks[task_id].run = anim_task_throw_ball_step


func task_player_throw_wait(task_id: int) -> void: # `Task_PlayerThrow_Wait`
	if sprites[vm.battler_sprites[get_battler_at_position(B_POSITION_PLAYER_LEFT)]].anim.ended:
		sprites[vm.battler_sprites[get_battler_at_position(B_POSITION_PLAYER_LEFT)]].start_anim(0)
		stage.destroy_task(task_id)


func ball_throw(sprite: Gen3BattleSprite) -> void: # `SpriteCB_Ball_Throw`
	var target_x: int = sprite.data[1] & 0xFFFF
	var target_y: int = sprite.data[2] & 0xFFFF
	sprite.data[1] = sprite.x
	sprite.data[2] = s16(target_x)
	sprite.data[3] = sprite.y
	sprite.data[4] = s16(target_y)
	sprite.data[5] = -40
	init_anim_arc_translation(sprite)
	sprite.callback = ball_arc


func ball_arc(sprite: Gen3BattleSprite) -> void: # `SpriteCB_Ball_Arc`
	var ball_id: int = 0
	if translate_anim_horizontal_arc(sprite):
		if vm.throw_case == BALL_TRAINER_BLOCK:
			sprite.callback = ball_block
		elif vm.throw_case == BALL_GHOST_DODGE:
			sprite.callback = ghost_ball_dodge
		else:
			sprite.start_anim(1)
			sprite.x += sprite.x2
			sprite.y += sprite.y2
			sprite.x2 = 0
			sprite.y2 = 0
			for i: int in 8:
				sprite.data[i] = 0
			sprite.data[5] = 0
			sprite.callback = ball_mon_shrink
			ball_id = item_id_to_ball_id(vm.item)
			animate_ball_open_particles(sprite.x, sprite.y - 5 & 0xFF, 1, 28, ball_id)
			launch_ball_fade_mon_task(false, vm.target, 14, ball_id)


func ball_mon_shrink(sprite: Gen3BattleSprite) -> void: # `SpriteCB_Ball_MonShrink`
	sprite.data[5] += 1
	if sprite.data[5] == 10:
		sprite.data[5] = stage.create_task(Callable(), 50)
		sprite.callback = ball_mon_shrink_step
		sprites[vm.battler_sprites[vm.target]].data[1] = 0


func ball_mon_shrink_step(sprite: Gen3BattleSprite) -> void: # `SpriteCB_Ball_MonShrink_Step`
	var sprite_id: int = vm.battler_sprites[vm.target]
	var task_id: int = sprite.data[5] & 0xFF
	tasks[task_id].data[1] += 1
	if tasks[task_id].data[1] == 11:
		play(SE_BALL_TRADE)
	match tasks[task_id].data[0]:
		0:
			prepare_battler_sprite_for_rot_scale(sprite_id, ST_OAM_OBJ_NORMAL)
			tasks[task_id].data[10] = 256
			tasks[task_id].data[2] = ((sprites[sprite_id].y + sprites[sprite_id].y2 - sprite.y - sprite.y2) * 256 & 0xFFFFFFFF) / 28 & 0xFFFF
			tasks[task_id].data[0] += 1
		1:
			tasks[task_id].data[10] += 32
			set_sprite_rot_scale(sprite_id, tasks[task_id].data[10], tasks[task_id].data[10], 0)
			tasks[task_id].data[3] += tasks[task_id].data[2]
			sprites[sprite_id].y2 = -tasks[task_id].data[3] >> 8
			if tasks[task_id].data[10] >= 1152:
				tasks[task_id].data[0] += 1
		2:
			reset_sprite_rot_scale(sprite_id)
			sprites[sprite_id].invisible = true
			tasks[task_id].data[0] += 1
		_:
			if tasks[task_id].data[1] > 10:
				stage.destroy_task(task_id)
				sprite.start_anim(2)
				sprite.data[5] = 0
				sprite.callback = ball_bounce


func ball_bounce(sprite: Gen3BattleSprite) -> void: # `SpriteCB_Ball_Bounce`
	var phase: int = 0
	if sprite.anim.ended:
		sprite.data[3] = 0
		sprite.data[4] = 40
		sprite.data[5] = 0
		phase = 0
		sprite.y += cosine(phase, 40)
		sprite.y2 = -cosine(phase, sprite.data[4])
		sprite.callback = ball_bounce_step


func ball_bounce_step(sprite: Gen3BattleSprite) -> void: # `SpriteCB_Ball_Bounce_Step`
	var bounce_count: int = 0
	var last_bounce: bool = false
	match sprite.data[3] & 255:
		BALL_FALLING:
			sprite.y2 = -cosine(sprite.data[5], sprite.data[4])
			sprite.data[5] += (sprite.data[3] >> 8) + 4
			if sprite.data[5] >= 64:
				sprite.data[4] -= 10
				sprite.data[3] += 0x101
				bounce_count = sprite.data[3] >> 8
				if bounce_count == 4:
					last_bounce = true
				match bounce_count:
					1:
						play(SE_BALL_BOUNCE_1)
					2:
						play(SE_BALL_BOUNCE_2)
					3:
						play(SE_BALL_BOUNCE_3)
					_:
						play(SE_BALL_BOUNCE_4)
		BALL_RISING:
			sprite.y2 = -cosine(sprite.data[5], sprite.data[4])
			sprite.data[5] -= (sprite.data[3] >> 8) + 4
			if sprite.data[5] <= 0:
				sprite.data[5] = 0
				sprite.data[3] &= -256
	if last_bounce:
		sprite.data[3] = 0
		sprite.y += cosine(64, 40)
		sprite.y2 = 0
		if vm.throw_case == BALL_NO_SHAKES:
			sprite.data[5] = 0
			sprite.callback = ball_release
		else:
			sprite.callback = ball_wobble
			sprite.data[4] = 1
			sprite.data[5] = 0


func ball_wobble(sprite: Gen3BattleSprite) -> void: # `SpriteCB_Ball_Wobble`
	sprite.data[3] += 1
	if sprite.data[3] == 31:
		sprite.data[3] = 0
		sprite.affine.paused = true
		sprite.start_affine(BALL_ROTATE_RIGHT)
		vm.ball_subpixels = 0
		sprite.callback = ball_wobble_step
		play(SE_BALL)


func ball_wobble_step(sprite: Gen3BattleSprite) -> void: # `SpriteCB_Ball_Wobble_Step`
	var shakes: int = 0
	var frame: int = 0
	match sprite.data[3] & 255:
		BALL_ROLL_1:
			if vm.ball_subpixels > 255:
				sprite.x2 += sprite.data[4]
				vm.ball_subpixels &= 0xFF
			else:
				vm.ball_subpixels += 176
			sprite.data[5] += 1
			sprite.affine.paused = false
			frame = sprite.data[5] + 7 & 0xFFFF
			if frame > 14:
				vm.ball_subpixels = 0
				sprite.data[3] += 1
				sprite.data[5] = 0
		BALL_PIVOT_1:
			sprite.data[5] += 1
			if sprite.data[5] == 1:
				sprite.data[5] = 0
				sprite.data[4] = -sprite.data[4]
				sprite.data[3] += 1
				sprite.affine.paused = false
				if sprite.data[4] < 0:
					sprite.affine.change(BALL_ROTATE_LEFT)
				else:
					sprite.affine.change(BALL_ROTATE_RIGHT)
			else:
				sprite.affine.paused = true
		BALL_ROLL_2:
			if vm.ball_subpixels > 255:
				sprite.x2 += sprite.data[4]
				vm.ball_subpixels &= 0xFF
			else:
				vm.ball_subpixels += 176
			sprite.data[5] += 1
			sprite.affine.paused = false
			frame = sprite.data[5] + 12 & 0xFFFF
			if frame > 24:
				vm.ball_subpixels = 0
				sprite.data[3] += 1
				sprite.data[5] = 0
		BALL_PIVOT_2:
			_ball_wobble_step_1(sprite, frame)
		BALL_ROLL_3:
			if vm.ball_subpixels > 0xFF:
				sprite.x2 += sprite.data[4]
				vm.ball_subpixels &= 0xFF
			else:
				vm.ball_subpixels += 176
			sprite.data[5] += 1
			sprite.affine.paused = false
			frame = sprite.data[5] + 4 & 0xFFFF
			if frame > 8:
				vm.ball_subpixels = 0
				sprite.data[3] += 1
				sprite.data[5] = 0
				sprite.data[4] = -sprite.data[4]
		BALL_NEXT_MOVE:
			_ball_wobble_step_2(sprite)
		_:
			sprite.data[5] += 1
			if sprite.data[5] == 31:
				sprite.data[5] = 0
				sprite.data[3] &= -256
				sprite.start_affine(3)
				if sprite.data[4] < 0:
					sprite.start_affine(BALL_ROTATE_LEFT)
				else:
					sprite.start_affine(BALL_ROTATE_RIGHT)
				play(SE_BALL)


func _ball_wobble_step_1(sprite: Gen3BattleSprite, frame: int) -> void:
	sprite.data[5] += 1
	if sprite.data[5] - 1 < 0:
		sprite.affine.paused = true
	else:
		sprite.data[5] = 0
		sprite.data[4] = -sprite.data[4]
		sprite.data[3] += 1
		sprite.affine.paused = false
		if sprite.data[4] < 0:
			sprite.affine.change(BALL_ROTATE_LEFT)
		else:
			sprite.affine.change(BALL_ROTATE_RIGHT)
		if vm.ball_subpixels > 0xFF:
			sprite.x2 += sprite.data[4]
			vm.ball_subpixels &= 0xFF
		else:
			vm.ball_subpixels += 176
		sprite.data[5] += 1
		sprite.affine.paused = false
		frame = sprite.data[5] + 4 & 0xFFFF
		if frame > 8:
			vm.ball_subpixels = 0
			sprite.data[3] += 1
			sprite.data[5] = 0
			sprite.data[4] = -sprite.data[4]


func _ball_wobble_step_2(sprite: Gen3BattleSprite) -> void:
	var shakes: int = 0
	sprite.data[3] += 0x100
	shakes = sprite.data[3] >> 8
	if shakes == vm.throw_case:
		sprite.affine.paused = true
		sprite.callback = ball_release
	elif vm.throw_case == BALL_3_SHAKES_SUCCESS and shakes == 3:
		sprite.callback = ball_capture
		sprite.affine.paused = true
	else:
		sprite.data[3] += 1
		sprite.affine.paused = true


func ball_release(sprite: Gen3BattleSprite) -> void: # `SpriteCB_Ball_Release`
	sprite.data[5] += 1
	if sprite.data[5] == 31:
		sprite.data[5] = 0
		sprite.callback = ball_release_step


func ball_capture(sprite: Gen3BattleSprite) -> void: # `SpriteCB_Ball_Capture`
	sprite.anim.paused = true
	sprite.callback = ball_capture_step
	sprite.data[3] = 0
	sprite.data[4] = 0
	sprite.data[5] = 0


func ball_capture_step(sprite: Gen3BattleSprite) -> void: # `SpriteCB_Ball_Capture_Step`
	sprite.data[4] += 1
	var selected: int = 0x10000 << sprite.palette
	match sprite.data[4]:
		40:
			if scene.engine != &"ruby":
				play(SE_RG_BALL_CLICK)
				blend_palettes(selected, 6, 0)
				make_capture_stars(sprite)
		60:
			if scene.engine != &"ruby":
				palette.begin_fade(selected, 2, 6, 0, 0)
		95:
			vm.doing = false
			set_healthbox_priority(1)
			scene.sounds.append({"kind": "fanfare", "id": CAUGHT[scene.engine]})
		315:
			mons.views[vm.target].invisible = true
			mons.leave(vm.target)
			sprite.data[0] = 0
			sprite.callback = ball_fade_out


func ball_fade_out(sprite: Gen3BattleSprite) -> void: # `SpriteCB_Ball_FadeOut`
	match sprite.data[0]:
		0:
			sprite.data[1] = 0
			sprite.data[2] = 0
			sprite.blend = ST_OAM_OBJ_BLEND
			set_reg(BLDCNT, 0x3F40)
			stage.set_alpha(16, 0)
			palette.begin_fade(0x10000 << sprite.palette, 0, 0, 16, 0x7FFF)
			sprite.data[0] += 1
		1:
			sprite.data[1] += 1
			if sprite.data[1] > 1:
				sprite.data[1] = 0
				sprite.data[2] += 1
				stage.set_alpha(16 - sprite.data[2], sprite.data[2])
				if sprite.data[2] == 16:
					sprite.data[0] += 1
		2:
			sprite.invisible = true
			sprite.data[0] += 1
		_:
			if not fading():
				set_reg(BLDCNT, 0)
				set_reg(BLDALPHA, 0)
				sprite.data[0] = 0
				sprite.callback = destroy_sprite_after_one_frame


func destroy_sprite_after_one_frame(sprite: Gen3BattleSprite) -> void: # `DestroySpriteAfterOneFrame`
	if sprite.data[0] == 0:
		sprite.data[0] = -1
	else:
		stage.destroy_sprite(sprite)


func make_capture_stars(sprite: Gen3BattleSprite) -> void: # `MakeCaptureStars`
	sprite.subpriority = maxi(sprite.subpriority, 1)
	vm.load_particles(MASTER_BALL)
	for star: Array in vm.table("sCaptureStars"):
		var id: int = create_sprite(vm.particle_template(MASTER_BALL), sprite.x, sprite.y, sprite.subpriority - 1)
		sprites[id].data[0] = 24
		sprites[id].data[2] = sprite.x + int(star[0])
		sprites[id].data[4] = sprite.y + int(star[1])
		sprites[id].data[5] = int(star[2])
		init_anim_arc_translation(sprites[id])
		sprites[id].callback = capture_star_flicker
		sprites[id].start_anim(1)


func capture_star_flicker(sprite: Gen3BattleSprite) -> void: # `SpriteCB_CaptureStar_Flicker`
	sprite.invisible = not sprite.invisible
	if translate_anim_horizontal_arc(sprite):
		stage.destroy_sprite(sprite)


func ball_release_step(sprite: Gen3BattleSprite) -> void: # `SpriteCB_Ball_Release_Step`
	sprite.start_anim(1)
	sprite.start_affine(0)
	sprite.callback = ball_release_wait
	var ball_id: int = item_id_to_ball_id(vm.item)
	animate_ball_open_particles(sprite.x, sprite.y - 5 & 0xFF, 1, 28, ball_id)
	launch_ball_fade_mon_task(true, vm.target, 14, ball_id)
	sprites[vm.battler_sprites[vm.target]].invisible = false
	sprites[vm.battler_sprites[vm.target]].start_affine(1)
	sprites[vm.battler_sprites[vm.target]].animate()
	sprites[vm.battler_sprites[vm.target]].data[1] = 0x1000


func ball_release_wait(sprite: Gen3BattleSprite) -> void: # `SpriteCB_Ball_Release_Wait`
	var released: bool = false
	if sprite.anim.ended:
		sprite.invisible = true
	if sprites[vm.battler_sprites[vm.target]].affine.ended:
		sprites[vm.battler_sprites[vm.target]].start_affine(0)
		released = true
	else:
		sprites[vm.battler_sprites[vm.target]].data[1] -= 288
		sprites[vm.battler_sprites[vm.target]].y2 = sprites[vm.battler_sprites[vm.target]].data[1] >> 8
	if sprite.anim.ended and released:
		sprites[vm.battler_sprites[vm.target]].y2 = 0
		sprites[vm.battler_sprites[vm.target]].invisible = vm.wild_invisible
		sprite.data[0] = 0
		sprite.callback = destroy_sprite_after_one_frame
		vm.doing = false
		set_healthbox_priority(1)


func ball_block(sprite: Gen3BattleSprite) -> void: # `SpriteCB_Ball_Block`
	sprite.x += sprite.x2
	sprite.y += sprite.y2
	sprite.y2 = 0
	sprite.x2 = 0
	for i: int in 6:
		sprite.data[i] = 0
	sprite.callback = ball_block_step


func ball_block_step(sprite: Gen3BattleSprite) -> void: # `SpriteCB_Ball_Block_Step`
	var dy: int = sprite.data[0] + 0x800
	var dx: int = sprite.data[1] + 0x680
	sprite.x2 -= dx >> 8
	sprite.y2 += dy >> 8
	sprite.data[0] = sprite.data[0] + 0x800 & 0xFF
	sprite.data[1] = sprite.data[1] + 0x680 & 0xFF
	if sprite.y + sprite.y2 > 160 or sprite.x + sprite.x2 < -8:
		sprite.data[0] = 0
		sprite.callback = destroy_sprite_after_one_frame
		vm.doing = false
		set_healthbox_priority(1)


func ghost_ball_dodge(sprite: Gen3BattleSprite) -> void: # `GhostBallDodge`
	sprite.x += sprite.x2
	sprite.y += sprite.y2
	sprite.x2 = 0
	sprite.y2 = 0
	sprite.data[0] = 34
	sprite.data[1] = sprite.x
	sprite.data[2] = sprite.x - 8
	sprite.data[3] = sprite.y
	sprite.data[4] = 144
	sprite.data[5] = 32
	init_anim_arc_translation(sprite)
	translate_anim_vertical_arc(sprite)
	sprite.callback = ghost_ball_dodge_2


func ghost_ball_dodge_2(sprite: Gen3BattleSprite) -> void: # `GhostBallDodge2`
	if translate_anim_vertical_arc(sprite) or sprite.y + sprite.y2 >= 65:
		sprite.data[0] = 0
		sprite.callback = destroy_sprite_after_one_frame
		vm.doing = false
		set_healthbox_priority(1)


func load_ball_particle_gfx(ball: int) -> void: # `LoadBallParticleGfx`
	vm.load_particles(ball)


func animate_ball_open_particles(x: int, y: int, priority: int, subpriority: int, ball_id: int) -> int: # `AnimateBallOpenParticles`
	load_ball_particle_gfx(ball_id)
	var task_id: int = stage.create_task(Callable(vm.of(&"burst"), BURSTS[ball_id] + "_ball_open_particle_animation"), 5)
	tasks[task_id].data[1] = x
	tasks[task_id].data[2] = y
	tasks[task_id].data[3] = priority
	tasks[task_id].data[4] = subpriority
	tasks[task_id].data[15] = ball_id
	play(SE_BALL_OPEN)
	return task_id


func incr_ball_particle_count() -> void: # `IncrBallParticleCount`
	vm.ball_particles += 1


func destroy_ball_open_animation_particle(sprite: Gen3BattleSprite) -> void: # `DestroyBallOpenAnimationParticle`
	vm.ball_particles -= 1
	if vm.ball_particles == 0 and not BURSTS.any(func(kind: String) -> bool: return stage.has_task(Callable(vm.of(&"burst"), kind + "_ball_open_particle_animation"))):
		for ball: int in BURSTS.size():
			vm.free_particles(ball)
	stage.destroy_sprite(sprite)


func launch_ball_fade_mon_task(unfade_later: bool, sprite_pal_num: int, selected_palettes: int, ball_id: int) -> int: # `LaunchBallFadeMonTask`
	var task_id: int = stage.create_task(task_fade_mon_to_ball_color, 5)
	tasks[task_id].data[15] = ball_id
	tasks[task_id].data[3] = sprite_pal_num
	tasks[task_id].data[10] = s16(selected_palettes)
	tasks[task_id].data[11] = s16(selected_palettes >> 16)
	if not unfade_later:
		palette.blend(0x100 + sprite_pal_num * 16 & 0xFFFF, 16, 0, vm.table("gBallOpenFadeColors")[ball_id])
		tasks[task_id].data[1] = 1
	else:
		palette.blend(0x100 + sprite_pal_num * 16 & 0xFFFF, 16, 16, vm.table("gBallOpenFadeColors")[ball_id])
		tasks[task_id].data[0] = 16
		tasks[task_id].data[1] = -1
		tasks[task_id].run = task_fade_mon_to_normal
	palette.begin_fade(selected_palettes, 0, 0, 16, 0x7FFF)
	return task_id


func task_fade_mon_to_ball_color(task_id: int) -> void: # `Task_FadeMon_ToBallColor`
	var ball_id: int = tasks[task_id].data[15] & 0xFF
	if tasks[task_id].data[2] <= 16:
		palette.blend(0x100 + tasks[task_id].data[3] * 16 & 0xFFFF, 16, tasks[task_id].data[0], vm.table("gBallOpenFadeColors")[ball_id])
		tasks[task_id].data[0] += tasks[task_id].data[1]
		tasks[task_id].data[2] += 1
	elif not fading():
		var selected_palettes: int = (tasks[task_id].data[10] & 0xFFFF | (tasks[task_id].data[11] & 0xFFFF) << 16) & 0xFFFFFFFF
		palette.begin_fade(selected_palettes, 0, 16, 0, 0x7FFF)
		stage.destroy_task(task_id)


func task_fade_mon_to_normal(task_id: int) -> void: # `Task_FadeMon_ToNormal`
	if not fading():
		var selected_palettes: int = (tasks[task_id].data[10] & 0xFFFF | (tasks[task_id].data[11] & 0xFFFF) << 16) & 0xFFFFFFFF
		palette.begin_fade(selected_palettes, 0, 16, 0, 0x7FFF)
		tasks[task_id].run = task_fade_mon_to_normal_step


func task_fade_mon_to_normal_step(task_id: int) -> void: # `Task_FadeMon_ToNormal_Step`
	var ball_id: int = tasks[task_id].data[15] & 0xFF
	if tasks[task_id].data[2] <= 16:
		palette.blend(0x100 + tasks[task_id].data[3] * 16 & 0xFFFF, 16, tasks[task_id].data[0], vm.table("gBallOpenFadeColors")[ball_id])
		tasks[task_id].data[0] += tasks[task_id].data[1]
		tasks[task_id].data[2] += 1
	else:
		stage.destroy_task(task_id)


func anim_task_swap_mon_sprite_to_from_substitute(task_id: int) -> void: # `AnimTask_SwapMonSpriteToFromSubstitute`: the attacker runs off the screen and what replaces it runs back.
	var task: Gen3BattleTask = tasks[task_id]
	var own: Gen3BattleSprite = sprites[vm.battler_sprites[vm.attacker]]
	var way: int = -1 if get_battler_side(vm.attacker) == 0 else 1
	match task.data[10]:
		0:
			task.data[11] = vm.args[0]
			task.data[0] += 0x500
			own.x2 += (task.data[0] >> 8) * way
			task.data[0] &= 0xFF
			var x: int = own.x + own.x2 + 32
			if x < 0 or x > 304:
				task.data[10] += 1
		1:
			mons.set_substitute(vm.attacker, task.data[11] == 0)
			task.data[10] += 1
		2:
			task.data[0] += 0x500
			own.x2 -= (task.data[0] >> 8) * way
			task.data[0] &= 0xFF
			if own.x2 * way <= 0:
				own.x2 = 0
				destroy_anim_visual_task(task_id)


func anim_task_substitute_fade_to_invisible(task_id: int) -> void: # `AnimTask_SubstituteFadeToInvisible`
	var task: Gen3BattleTask = tasks[task_id]
	match task.data[15]:
		0:
			stage.set_blend(1 << mons.bg_rank(vm.attacker), Gen3BattleStage.ALPHA)
			stage.set_alpha(16, 0)
			task.data[15] += 1
		1:
			task.data[1] += 1
			if task.data[1] > 2:
				task.data[1] = 0
				task.data[0] += 1
				stage.set_alpha(16 - task.data[0], task.data[0])
				if task.data[0] == 16:
					task.data[15] += 1
		2:
			mons.views[vm.attacker].behind_substitute = false
			mons.views[vm.attacker].faded = true
			destroy_anim_visual_task(task_id)


func anim_task_is_attacker_behind_substitute(task_id: int) -> void: # `AnimTask_IsAttackerBehindSubstitute`
	vm.args[7] = int(vm.battlers[vm.attacker].behind_substitute)
	destroy_anim_visual_task(task_id)


func anim_task_set_target_to_effect_battler(task_id: int) -> void: # `AnimTask_SetTargetToEffectBattler`
	vm.target = vm.effect_battler
	destroy_anim_visual_task(task_id)


func try_shiny_animation(battler: int) -> void: # `TryShinyAnimation`
	var view: Gen3BattlerView = mons.views[battler]
	view.tried_shiny = true
	if not is_battler_sprite_visible(battler) or not vm.is_shiny(battler):
		view.finished_shiny = true
		return
	vm.load_gfx(ANIM_TAG_GOLD_STARS)
	for path: int in 2:
		var id: int = stage.create_task(task_shiny_stars, 10)
		tasks[id].data[0] = battler
		tasks[id].data[1] = path


func task_shiny_stars(task_id: int) -> void: # `Task_ShinyStars`
	var sprite_id: int = 0
	var pan: int = 0
	if tasks[task_id].data[13] < 60:
		tasks[task_id].data[13] += 1
		return
	if vm.ball_particles != 0:
		return
	tasks[task_id].data[10] += 1
	var timer: int = tasks[task_id].data[10] - 1
	if timer % 4 != 0:
		return
	var battler: int = tasks[task_id].data[0] & 0xFF
	var x: int = get_battler_sprite_coord(battler, COORD_X)
	var y: int = get_battler_sprite_coord(battler, COORD_Y)
	var star_idx: int = tasks[task_id].data[11]
	if star_idx == 0:
		sprite_id = create_sprite(vm.template("gWishStarSpriteTemplate"), x, y, 5)
	elif star_idx >= 0 and tasks[task_id].data[11] < 4:
		sprite_id = create_sprite(vm.template("gMiniTwinklingStarSpriteTemplate"), x, y, 5)
		sprites[sprite_id].tile = (sprites[sprite_id].tile + 4) & 0xFFFF
	else:
		sprite_id = create_sprite(vm.template("gMiniTwinklingStarSpriteTemplate"), x, y, 5)
		sprites[sprite_id].tile = (sprites[sprite_id].tile + 5) & 0xFFFF
	if tasks[task_id].data[1] == 0:
		sprites[sprite_id].callback = shiny_stars_encircle
	else:
		sprites[sprite_id].callback = shiny_stars_diagonal
		sprites[sprite_id].x2 = -32
		sprites[sprite_id].y2 = 32
		sprites[sprite_id].invisible = true
		if tasks[task_id].data[11] == 0:
			if get_battler_side(battler) == B_SIDE_PLAYER:
				pan = -64 & 0xFF
			else:
				pan = 63
			play(SE_SHINY, pan)
	sprites[sprite_id].data[0] = task_id
	tasks[task_id].data[11] += 1
	if sprite_id != 64:
		tasks[task_id].data[12] += 1
	if tasks[task_id].data[11] == 5:
		tasks[task_id].run = task_shiny_stars_wait


func task_shiny_stars_wait(task_id: int) -> void: # `Task_ShinyStars_Wait`
	var battler: int = 0
	if tasks[task_id].data[12] == 0:
		if tasks[task_id].data[1] == 1:
			battler = tasks[task_id].data[0] & 0xFF
			vm.battlers[battler].finished_shiny = true
		stage.destroy_task(task_id)


func shiny_stars_encircle(sprite: Gen3BattleSprite) -> void: # `SpriteCB_ShinyStars_Encircle`
	sprite.x2 = sine(sprite.data[1], 24)
	sprite.y2 = cosine(sprite.data[1], 24)
	sprite.data[1] += 12
	if sprite.data[1] > 255:
		tasks[sprite.data[0]].data[12] -= 1
		stage.destroy_sprite(sprite)


func shiny_stars_diagonal(sprite: Gen3BattleSprite) -> void: # `SpriteCB_ShinyStars_Diagonal`
	if sprite.data[1] < 4:
		sprite.data[1] += 1
	else:
		sprite.invisible = false
		sprite.x2 += 5
		sprite.y2 -= 5
		if sprite.x2 > 32:
			tasks[sprite.data[0]].data[12] -= 1
			stage.destroy_sprite(sprite)


func anim_task_load_pokeblock_gfx(task_id: int) -> void: # `AnimTask_LoadPokeblockGfx`
	vm.load_gfx(ANIM_TAG_POKEBLOCK)
	destroy_anim_visual_task(task_id)


func anim_task_free_pokeblock_gfx(task_id: int) -> void: # `AnimTask_FreePokeblockGfx`
	free_gfx(ANIM_TAG_POKEBLOCK)
	free_palette(ANIM_TAG_POKEBLOCK)
	destroy_anim_visual_task(task_id)


func anim_task_safari_get_reaction(task_id: int) -> void: # `AnimTask_SafariGetReaction`
	vm.args[7] = vm.chooser if vm.chooser < SAFARI_REACTIONS else 0
	destroy_anim_visual_task(task_id)


func poke_block_throw(sprite: Gen3BattleSprite) -> void: # `SpriteCB_PokeBlock_Throw`
	init_sprite_pos_to_anim_attacker(sprite, false)
	sprite.data[0] = 30
	sprite.data[2] = get_battler_sprite_coord(get_battler_at_position(B_POSITION_OPPONENT_LEFT), COORD_X) + vm.args[2]
	sprite.data[4] = get_battler_sprite_coord(get_battler_at_position(B_POSITION_OPPONENT_LEFT), COORD_Y) + vm.args[3]
	sprite.data[5] = -32
	init_anim_arc_translation(sprite)
	sprites[vm.battler_sprites[vm.attacker]].callback = trainer_throw_object
	sprite.callback = poke_block_lift_arm


func poke_block_lift_arm(sprite: Gen3BattleSprite) -> void: # `SpriteCB_PokeBlock_LiftArm`
	if sprites[vm.battler_sprites[vm.attacker]].anim.cmd_index == 1:
		sprite.callback = poke_block_arc


func poke_block_arc(sprite: Gen3BattleSprite) -> void: # `SpriteCB_PokeBlock_Arc`
	if translate_anim_horizontal_arc(sprite):
		sprite.data[0] = 0
		sprite.invisible = true
		sprite.callback = throw_poke_block_free


func throw_poke_block_free(sprite: Gen3BattleSprite) -> void: # `SpriteCB_ThrowPokeBlock_Free`
	if sprites[vm.battler_sprites[vm.attacker]].anim.ended:
		sprite.data[0] += 1
		if sprite.data[0] > 0:
			sprites[vm.battler_sprites[vm.attacker]].start_anim(0)
			destroy_anim_sprite(sprite)


func anim_task_set_attacker_target_left_pos(task_id: int) -> void: # `AnimTask_SetAttackerTargetLeftPos`
	match vm.args[0]:
		0:
			vm.attacker = get_battler_at_position(B_POSITION_PLAYER_LEFT)
			vm.target = get_battler_at_position(B_POSITION_OPPONENT_LEFT)
		1:
			vm.attacker = get_battler_at_position(B_POSITION_OPPONENT_LEFT)
			vm.target = get_battler_at_position(B_POSITION_PLAYER_LEFT)
	destroy_anim_visual_task(task_id)


func anim_task_get_trapped_move_anim_id(task_id: int) -> void: # `AnimTask_GetTrappedMoveAnimId`
	if vm.argument == MOVE_FIRE_SPIN:
		vm.args[0] = 1
	elif vm.argument == MOVE_WHIRLPOOL:
		vm.args[0] = 2
	elif vm.argument == MOVE_CLAMP:
		vm.args[0] = 3
	elif vm.argument == MOVE_SAND_TOMB:
		vm.args[0] = 4
	else:
		vm.args[0] = 0
	destroy_anim_visual_task(task_id)


func anim_task_get_battlers_from_arg(task_id: int) -> void: # `AnimTask_GetBattlersFromArg`
	vm.attacker = vm.argument
	vm.target = vm.argument >> 8
	destroy_anim_visual_task(task_id)


func do_pokeball_send_out_animation(battler: int) -> void: # `DoPokeballSendOutAnimation`
	var ball: int = vm.ball_of(battler)
	mons.views[battler].ball_anim_active = true
	vm.load_ball(ball)
	var player: bool = get_battler_side(battler) == 0
	var from: Vector2i = SEND_OUT_FROM[2 if scene.flags & Gen3BattleScene.POKEDUDE != 0 else int(scene.engine == &"firered")] if player else Vector2i(get_battler_sprite_coord(battler, COORD_X), get_battler_sprite_coord(battler, COORD_Y) + 24)
	var sprite: Gen3BattleSprite = sprites[create_sprite(vm.ball_template(ball), from.x, from.y, 29)]
	sprite.data[6] = battler
	sprite.callback = player_mon_send_out_1 if player else opponent_mon_send_out


func task_play_cry_when_released_from_ball(task_id: int) -> void: # `Task_PlayCryWhenReleasedFromBall`: one alone, the first of a pair cut short, or the second once that is over.
	var task: Gen3BattleTask = tasks[task_id]
	match task.data[15]:
		0:
			if sprites[vm.battler_sprites[task.data[3]]].affine.ended:
				task.data[15] = task.data[2] + 1
		1: _release_cry(task_id, 0, CRY_MODE_WEAK)
		2:
			stop_cry()
			task.data[10] = 3
			task.data[15] = 20
		20:
			if task.data[10] == 0:
				_release_cry(task_id, CRY_MODE_DOUBLES, CRY_MODE_WEAK_DOUBLES)
			task.data[10] -= 1
		3:
			task.data[10] = 6
			task.data[15] = 30
		30:
			task.data[10] -= 1
			if task.data[10] <= 0 and not cry_playing():
				task.data[10] = 3
				task.data[15] = 32
		32:
			if task.data[10] == 0:
				_release_cry(task_id, 0, CRY_MODE_WEAK)
			task.data[10] -= 1


func _release_cry(task_id: int, healthy: int, weak: int) -> void:
	var battler: int = tasks[task_id].data[3]
	play_cry(mons.species(battler), tasks[task_id].data[1], healthy if vm.is_healthy(battler) else weak)
	mons.views[battler].wait_for_cry = false
	stage.destroy_task(task_id)


func release_mon_from_ball(sprite: Gen3BattleSprite) -> void: # `SpriteCB_ReleaseMonFromBall`
	var battler: int = sprite.data[6]
	var ball: int = vm.ball_of(battler)
	var own: Gen3BattleSprite = sprites[vm.battler_sprites[battler]]
	sprite.start_anim(1)
	animate_ball_open_particles(sprite.x, sprite.y - 5, 1, 28, ball)
	sprite.data[0] = launch_ball_fade_mon_task(true, battler, 14, ball)
	sprite.callback = handle_ball_anim_end
	mons.views[battler].wait_for_cry = true
	var id: int = stage.create_task(task_play_cry_when_released_from_ball, 3)
	tasks[id].data[1] = 25 if get_battler_side(battler) == 1 else -25
	tasks[id].data[2] = 0 if not is_double_battle() or not vm.intro_active else (1 if battler < 2 else 2)
	tasks[id].data[3] = battler
	own.start_affine(1)
	own.animate()
	own.data[1] = 0x1000


func handle_ball_anim_end(sprite: Gen3BattleSprite) -> void: # `HandleBallAnimEnd`
	var battler: int = sprite.data[6]
	var own: Gen3BattleSprite = sprites[vm.battler_sprites[battler]]
	var landed: bool = own.affine.ended
	own.invisible = false
	if sprite.anim.ended:
		sprite.invisible = true
	if landed:
		own.start_affine(0)
	else:
		own.data[1] -= 288
		own.y2 = own.data[1] >> 8
	if landed and sprite.anim.ended:
		own.y2 = 0
		mons.views[battler].ball_anim_active = false
		stage.destroy_sprite(sprite)


func player_mon_send_out_1(sprite: Gen3BattleSprite) -> void: # `SpriteCB_PlayerMonSendOut_1`
	sprite.links = {"battler": sprite.data[6], "count": 0}
	sprite.data[0] = 25
	sprite.data[2] = get_battler_sprite_coord(sprite.data[6], COORD_X_2)
	sprite.data[4] = get_battler_sprite_coord(sprite.data[6], COORD_Y_PIC_OFFSET) + 24
	sprite.data[5] = -30
	init_anim_arc_translation(sprite)
	sprite.callback = player_mon_send_out_2


func player_mon_send_out_2(sprite: Gen3BattleSprite) -> void: # `SpriteCB_PlayerMonSendOut_2`, a third as fast over the top of its arc.
	var phase: int = sprite.data[7] >> 8 & 0xFF
	if phase >= 35 and phase < 80:
		_spin_ball(sprite)
	elif translate_anim_horizontal_arc(sprite):
		sprite.x += sprite.x2
		sprite.y += sprite.y2
		sprite.y2 = 0
		sprite.x2 = 0
		sprite.data[6] = int(sprite.links["battler"])
		sprite.data[0] = 0
		sprite.callback = release_mon2_from_ball if _enters_second(sprite) else release_mon_from_ball
		sprite.start_affine(0)


func _spin_ball(sprite: Gen3BattleSprite) -> void:
	if int(sprite.links["count"]) == 0:
		for axis: int in [1, 2]:
			sprite.data[axis] = (sprite.data[axis] / 3) & ~1 | sprite.data[axis] & 1
		sprite.start_affine(4)
	var left: int = sprite.data[0]
	anim_translate_linear(sprite)
	sprite.data[7] += sprite.data[6] / 3
	sprite.y2 += sine(sprite.data[7] >> 8, sprite.data[5])
	sprite.links["count"] = int(sprite.links["count"]) + 1
	sprite.data[0] = left if int(sprite.links["count"]) % 3 != 0 else left - 1
	if sprite.data[7] >> 8 & 0xFF >= 80:
		for axis: int in [1, 2]:
			sprite.data[axis] = (sprite.data[axis] * 3) & ~1 | sprite.data[axis] & 1


func _enters_second(sprite: Gen3BattleSprite) -> bool:
	return is_double_battle() and vm.intro_active and sprite.data[6] >= 2


func release_mon2_from_ball(sprite: Gen3BattleSprite) -> void: # `SpriteCB_ReleaseMon2FromBall`
	sprite.data[0] += 1
	if sprite.data[0] > 25:
		sprite.data[0] = 0
		sprite.callback = release_mon_from_ball


func opponent_mon_send_out(sprite: Gen3BattleSprite) -> void: # `SpriteCB_OpponentMonSendOut`
	sprite.data[0] += 1
	if sprite.data[0] > 15:
		sprite.data[0] = 0
		sprite.callback = release_mon2_from_ball if _enters_second(sprite) else release_mon_from_ball
