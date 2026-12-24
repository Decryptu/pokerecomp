class_name Gen3AnimHeart
extends Gen3AnimMotion # Rings, hearts, faces and waves, as `battle_anim_*.c` writes them.

const ANIM_TAG_MUSIC_NOTES_2: int = 10206
const ANIM_TAG_THIN_RING: int = 10203
const B_SIDE_OPPONENT: int = 1
const ANIM_SPRITES_START: int = 10000


func anim_blend_thin_ring(sprite: Gen3BattleSprite) -> void: # `AnimBlendThinRing`
	var battler: int = 0
	var x: int = 0
	var y: int = 0
	if vm.args[2] == 0:
		battler = vm.attacker
	else:
		battler = vm.target
	var r4: int = vm.args[3] ^ 1
	if is_double_battle() and is_battler_sprite_visible(battler ^ 2):
		var found: Vector2i = set_average_battler_positions(battler, r4)
		x = found.x
		y = found.y
		if r4 == 0:
			r4 = get_battler_sprite_coord(battler, COORD_X)
		else:
			r4 = get_battler_sprite_coord(battler, COORD_X_2)
		if get_battler_side(battler) != B_SIDE_PLAYER:
			vm.args[0] -= x - r4 - vm.args[0]
		else:
			vm.args[0] = x - r4
	sprite.callback = anim_sprite_on_mon_pos
	sprite.callback.call(sprite)


func anim_hyper_voice_ring_wait_end(sprite: Gen3BattleSprite) -> void: # `AnimHyperVoiceRing_WaitEnd`
	if anim_translate_linear(sprite):
		destroy_anim_sprite(sprite)


func anim_hyper_voice_ring(sprite: Gen3BattleSprite) -> void: # `AnimHyperVoiceRing`
	var start_x: int = 0
	var start_y: int = 0
	var x: int = 0
	var y: int = 0
	var y_coord_type: int = 0
	var battler1: int = 0
	var battler2: int = 0
	var x_coord_type: int = 0
	if vm.args[5] == 0:
		battler1 = vm.attacker
		battler2 = vm.target
	else:
		battler1 = vm.target
		battler2 = vm.attacker
	if vm.args[6] == 0:
		x_coord_type = COORD_X
		y_coord_type = COORD_Y
	else:
		x_coord_type = COORD_X_2
		y_coord_type = COORD_Y_PIC_OFFSET
	if get_battler_side(battler1) != B_SIDE_PLAYER:
		start_x = get_battler_sprite_coord(battler1, x_coord_type) + vm.args[0]
		if is_battler_sprite_visible(battler2 ^ 2):
			sprite.subpriority = sprites[vm.battler_sprites[battler2 ^ 2]].subpriority - 1
		else:
			sprite.subpriority = sprites[vm.battler_sprites[battler2]].subpriority - 1
	else:
		start_x = get_battler_sprite_coord(battler1, x_coord_type) - vm.args[0]
		if is_battler_sprite_visible(battler1 ^ 2):
			if sprites[vm.battler_sprites[battler1]].x < sprites[vm.battler_sprites[battler1 ^ 2]].x:
				sprite.subpriority = sprites[vm.battler_sprites[battler1 ^ 2]].subpriority + 1
			else:
				sprite.subpriority = sprites[vm.battler_sprites[battler1]].subpriority - 1
		else:
			sprite.subpriority = sprites[vm.battler_sprites[battler1]].subpriority - 1
	start_y = get_battler_sprite_coord(battler1, y_coord_type) + vm.args[1]
	if is_battler_sprite_visible(battler2 ^ 2):
		var found: Vector2i = set_average_battler_positions(battler2, vm.args[6])
		x = found.x
		y = found.y
	else:
		x = get_battler_sprite_coord(battler2, x_coord_type)
		y = get_battler_sprite_coord(battler2, y_coord_type)
	if get_battler_side(battler2) != 0:
		x += vm.args[3]
	else:
		x -= vm.args[3]
	y += vm.args[4]
	sprite.data[1] = start_x
	sprite.x = sprite.data[1]
	sprite.data[3] = start_y
	sprite.y = sprite.data[3]
	sprite.data[2] = x
	sprite.data[4] = y
	sprite.data[0] = vm.args[0]
	init_anim_linear_translation(sprite)
	sprite.callback = anim_hyper_voice_ring_wait_end
	sprite.callback.call(sprite)


func anim_uproar_ring(sprite: Gen3BattleSprite) -> void: # `AnimUproarRing`
	var index: int = palette_of_tag(ANIM_TAG_THIN_RING)
	if index != 0xFF:
		palette.blend(0x100 + index * 16 + 1 & 0xFFFF, 15, vm.args[5], vm.args[4])
	sprite.start_affine(1)
	sprite.callback = anim_sprite_on_mon_pos
	sprite.callback.call(sprite)


func anim_soft_boiled_egg(sprite: Gen3BattleSprite) -> void: # `AnimSoftBoiledEgg`
	init_sprite_pos_to_anim_attacker(sprite, false)
	var r1: int = -160 if get_battler_side(vm.attacker) != B_SIDE_PLAYER else 160
	sprite.data[0] = 0x380
	sprite.data[1] = r1
	sprite.data[7] = vm.args[2]
	sprite.callback = anim_soft_boiled_egg_step1


func anim_soft_boiled_egg_step1(sprite: Gen3BattleSprite) -> void: # `AnimSoftBoiledEgg_Step1`
	sprite.y2 -= sprite.data[0] >> 8
	sprite.x2 = sprite.data[1] >> 8
	sprite.data[0] -= 32
	var add: int = -160 if get_battler_side(vm.attacker) != B_SIDE_PLAYER else 160
	sprite.data[1] += add
	if sprite.y2 > 0:
		sprite.y += sprite.y2
		sprite.x += sprite.x2
		sprite.y2 = 0
		sprite.x2 = 0
		sprite.data[0] = 0
		sprite.start_affine(1)
		sprite.callback = anim_soft_boiled_egg_step2


func anim_soft_boiled_egg_step2(sprite: Gen3BattleSprite) -> void: # `AnimSoftBoiledEgg_Step2`
	sprite.data[0] += 1
	if sprite.data[0] - 1 > 19:
		sprite.start_affine(2)
		sprite.callback = anim_soft_boiled_egg_step3


func anim_soft_boiled_egg_step3(sprite: Gen3BattleSprite) -> void: # `AnimSoftBoiledEgg_Step3`
	if sprite.affine.ended:
		sprite.start_affine(1)
		sprite.data[0] = 0
		if sprite.data[7] == 0:
			sprite.tile = (sprite.tile + 16) & 0xFFFF
			sprite.callback = anim_soft_boiled_egg_step3_callback1
		else:
			sprite.tile = (sprite.tile + 32) & 0xFFFF
			sprite.callback = anim_soft_boiled_egg_step4


func anim_soft_boiled_egg_step3_callback1(sprite: Gen3BattleSprite) -> void: # `AnimSoftBoiledEgg_Step3_Callback1`
	sprite.y2 -= 2
	sprite.data[0] += 1
	if sprite.data[0] == 9:
		sprite.data[0] = 16
		sprite.data[1] = 0
		set_reg(BLDCNT, 0x3F40)
		set_reg(BLDALPHA, (0 | sprite.data[0] & 0xFFFF) & 0xFFFF)
		sprite.callback = anim_soft_boiled_egg_step3_callback2


func anim_soft_boiled_egg_step3_callback2(sprite: Gen3BattleSprite) -> void: # `AnimSoftBoiledEgg_Step3_Callback2`
	sprite.data[1] += 1
	if (sprite.data[1] - 1) % 3 == 0:
		sprite.data[0] -= 1
		set_reg(BLDALPHA, (16 - sprite.data[0] << 8 | sprite.data[0]) & 0xFFFF)
		if sprite.data[0] == 0:
			sprite.callback = anim_soft_boiled_egg_step4


func anim_soft_boiled_egg_step4(sprite: Gen3BattleSprite) -> void: # `AnimSoftBoiledEgg_Step4`
	if vm.args[7] & 0xFFFF == 0xFFFF:
		sprite.invisible = true
		if sprite.data[7] == 0:
			sprite.callback = anim_soft_boiled_egg_step4_callback
		else:
			sprite.callback = destroy_anim_sprite


func anim_soft_boiled_egg_step4_callback(sprite: Gen3BattleSprite) -> void: # `AnimSoftBoiledEgg_Step4_Callback`
	set_reg(BLDCNT, 0)
	set_reg(BLDALPHA, 0)
	destroy_anim_sprite(sprite)


func anim_task_attacker_stretch_and_disappear(task_id: int) -> void: # `AnimTask_AttackerStretchAndDisappear`
	var task: Gen3BattleTask = tasks[task_id]
	var sprite_id: int = get_anim_battler_sprite_id(ANIM_ATTACKER)
	task.data[0] = sprite_id
	prepare_affine_anim_in_task_data(task, sprite_id, vm.table("gStretchAttackerAffineAnimCmds"))
	task.run = anim_task_attacker_stretch_and_disappear_step


func anim_task_attacker_stretch_and_disappear_step(task_id: int) -> void: # `AnimTask_AttackerStretchAndDisappear_Step`
	var task: Gen3BattleTask = tasks[task_id]
	if not run_affine_anim_from_task_data(task):
		sprites[task.data[0]].y2 = 0
		sprites[task.data[0]].invisible = true
		destroy_anim_visual_task(task_id)


func anim_task_extreme_speed_impact(task_id: int) -> void: # `AnimTask_ExtremeSpeedImpact`
	var task: Gen3BattleTask = tasks[task_id]
	task.data[0] = 0
	task.data[1] = 0
	task.data[2] = 0
	task.data[3] = 0
	task.data[12] = 3
	if get_battler_side(vm.target) == B_SIDE_PLAYER:
		task.data[13] = -1
		task.data[14] = 8
	else:
		task.data[13] = 1
		task.data[14] = -8
	task.data[15] = get_anim_battler_sprite_id(ANIM_TARGET)
	task.run = anim_task_extreme_speed_impact_step


func anim_task_extreme_speed_impact_step(task_id: int) -> void: # `AnimTask_ExtremeSpeedImpact_Step`
	var task: Gen3BattleTask = tasks[task_id]
	match task.data[0]:
		0:
			sprites[task.data[15]].x2 += task.data[14]
			task.data[1] = 0
			task.data[2] = 0
			task.data[3] = 0
			task.data[0] += 1
		1:
			task.data[1] += 1
			if task.data[1] > 1:
				task.data[1] = 0
				task.data[2] += 1
				if task.data[2] & 1 != 0:
					sprites[task.data[15]].x2 += 6
				else:
					sprites[task.data[15]].x2 -= 6
				task.data[3] += 1
				if task.data[3] > 4:
					if task.data[2] & 1 != 0:
						sprites[task.data[15]].x2 -= 6
					task.data[0] += 1
		2:
			task.data[12] -= 1
			if task.data[12] != 0:
				task.data[0] = 0
			else:
				task.data[0] += 1
		3:
			sprites[task.data[15]].x2 += task.data[13]
			if sprites[task.data[15]].x2 == 0:
				destroy_anim_visual_task(task_id)


func anim_task_extreme_speed_mon_reappear(task_id: int) -> void: # `AnimTask_ExtremeSpeedMonReappear`
	var task: Gen3BattleTask = tasks[task_id]
	task.data[0] = 0
	task.data[1] = 0
	task.data[2] = 0
	task.data[3] = 0
	task.data[4] = 1
	task.data[13] = 14
	task.data[14] = 2
	task.data[15] = get_anim_battler_sprite_id(ANIM_ATTACKER)
	task.run = anim_task_extreme_speed_mon_reappear_step


func anim_task_extreme_speed_mon_reappear_step(task_id: int) -> void: # `AnimTask_ExtremeSpeedMonReappear_Step`
	var task: Gen3BattleTask = tasks[task_id]
	if task.data[0] == 0:
		task.data[1] += 1
		if task.data[1] > task.data[4]:
			task.data[1] = 0
			task.data[2] += 1
			if task.data[2] & 1 != 0:
				sprites[task.data[15]].invisible = false
			else:
				sprites[task.data[15]].invisible = true
			task.data[3] += 1
			if task.data[3] >= task.data[13]:
				task.data[4] += 1
				if task.data[4] < task.data[14]:
					task.data[1] = 0
					task.data[2] = 0
					task.data[3] = 0
				else:
					sprites[task.data[15]].invisible = false
					destroy_anim_visual_task(task_id)


func anim_task_speed_dust(task_id: int) -> void: # `AnimTask_SpeedDust`
	var task: Gen3BattleTask = tasks[task_id]
	task.data[0] = 0
	task.data[1] = 4
	task.data[2] = 0
	task.data[3] = 0
	task.data[4] = 0
	task.data[5] = 0
	task.data[6] = 0
	task.data[7] = 0
	task.data[8] = 0
	task.data[13] = 0
	task.data[14] = get_battler_sprite_coord(vm.attacker, COORD_X)
	task.data[15] = get_battler_sprite_coord(vm.attacker, COORD_Y)
	task.run = anim_task_speed_dust_step


func anim_task_speed_dust_step(task_id: int) -> void: # `AnimTask_SpeedDust_Step`
	var task: Gen3BattleTask = tasks[task_id]
	match task.data[8]:
		0:
			task.data[4] += 1
			if task.data[4] > 1:
				task.data[4] = 0
				task.data[5] = task.data[5] + 1 & 1
				task.data[6] += 1
				if task.data[6] > 20:
					if task.data[7] == 0:
						task.data[6] = 0
						task.data[8] = 1
					else:
						task.data[8] = 2
		1:
			task.data[5] = 0
			task.data[4] += 1
			if task.data[4] > 20:
				task.data[7] = 1
				task.data[8] = 0
		2:
			task.data[5] = 1
	match task.data[0]:
		0:
			task.data[1] += 1
			if task.data[1] > 4:
				task.data[1] = 0
				var sprite_id: int = create_sprite(vm.template("gSpeedDustSpriteTemplate"), task.data[14], task.data[15], 0)
				if sprite_id != 64:
					sprites[sprite_id].data[0] = task_id
					sprites[sprite_id].data[1] = 13
					sprites[sprite_id].x2 = vm.table("gSpeedDustPosTable")[task.data[2]][0]
					sprites[sprite_id].y2 = vm.table("gSpeedDustPosTable")[task.data[2]][1]
					task.data[13] += 1
					task.data[2] += 1
					if task.data[2] > 3:
						task.data[2] = 0
						task.data[3] += 1
						if task.data[3] > 5:
							task.data[0] += 1
		1:
			if task.data[13] == 0:
				destroy_anim_visual_task(task_id)


func anim_speed_dust(sprite: Gen3BattleSprite) -> void: # `AnimSpeedDust`
	sprite.invisible = tasks[sprite.data[0]].data[5] != 0
	if sprite.anim.ended:
		tasks[sprite.data[0]].data[sprite.data[1]] -= 1
		stage.destroy_sprite(sprite)


func anim_task_load_music_notes_pals(task_id: int) -> void: # `AnimTask_LoadMusicNotesPals`
	var colors: PackedByteArray = vm.table("gBattleAnimSpritePal_MusicNotes2")
	for index: int in (vm.table("sMusicNotePaletteTagsTable") as Array).size(): # Five in Ruby, three later.
		var bank: int = palette_of_tag(ANIM_TAG_MUSIC_NOTES_2) if index == 0 else palette.alloc_sprite(ANIM_SPRITES_START - index)
		load_palette(colors.slice(index * 32), Gen3Palette.OBJ_OFFSET + (bank & 15) * 16, 32)
	destroy_anim_visual_task(task_id)


func anim_task_free_music_notes_pals(task_id: int) -> void: # `AnimTask_FreeMusicNotesPals`
	for tag: int in vm.table("sMusicNotePaletteTagsTable"):
		free_palette(tag)
	destroy_anim_visual_task(task_id)


func set_music_note_palette(sprite: Gen3BattleSprite, a: int, b: int) -> void: # `SetMusicNotePalette`
	var tile: int = 32 if b & 1 != 0 else 0
	sprite.tile = (sprite.tile + (tile + a * 4)) & 0xFFFF
	sprite.palette = palette_of_tag(vm.table("sMusicNotePaletteTagsTable")[b >> 1])


func anim_heal_bell_music_note(sprite: Gen3BattleSprite) -> void: # `AnimHealBellMusicNote`
	init_sprite_pos_to_anim_attacker(sprite, false)
	if get_battler_side(vm.attacker) != B_SIDE_PLAYER:
		vm.args[2] = -vm.args[2]
	sprite.data[0] = vm.args[4]
	sprite.data[2] = get_battler_sprite_coord(vm.attacker, COORD_X) + vm.args[2]
	sprite.data[4] = get_battler_sprite_coord(vm.attacker, COORD_Y) + vm.args[3]
	sprite.callback = start_anim_linear_translation
	store_sprite_callback_in_data6(sprite, destroy_anim_sprite)
	set_music_note_palette(sprite, vm.args[5], vm.args[6])


func anim_magenta_heart(sprite: Gen3BattleSprite) -> void: # `AnimMagentaHeart`
	sprite.data[0] += 1
	if sprite.data[0] == 1:
		init_sprite_pos_to_anim_attacker(sprite, false)
	sprite.x2 = sine(sprite.data[1], 8)
	sprite.y2 = sprite.data[2] >> 8
	sprite.data[1] = sprite.data[1] + 7 & 0xFF
	sprite.data[2] -= 0x80
	if sprite.data[0] == 60:
		destroy_anim_sprite(sprite)


func anim_task_fake_out(task_id: int) -> void: # `AnimTask_FakeOut`
	var win0h: int = 152 if is_contest() else 240
	var win0v: int = 0
	stage.win_h[0] = win0h
	stage.win_v[0] = 160
	set_reg(WIN0H, stage.win_h[0])
	set_reg(WIN0V, stage.win_v[0])
	set_reg(WININ, 0x3F1F)
	set_reg(WINOUT, 0x3F3F)
	set_reg(BLDCNT, 200)
	set_reg(BLDY, 16)
	tasks[task_id].data[0] = s16(win0v)
	tasks[task_id].data[1] = s16(win0h)
	tasks[task_id].run = anim_task_fake_out_step1


func anim_task_fake_out_step1(task_id: int) -> void: # `AnimTask_FakeOut_Step1`
	tasks[task_id].data[0] += 13
	tasks[task_id].data[1] -= 13
	if tasks[task_id].data[0] >= tasks[task_id].data[1]:
		stage.win_h[0] = 0
		tasks[task_id].run = anim_task_fake_out_step2
	else:
		stage.win_h[0] = (tasks[task_id].data[0] << 8 | tasks[task_id].data[1]) & 0xFFFF


func anim_task_fake_out_step2(task_id: int) -> void: # `AnimTask_FakeOut_Step2`
	tasks[task_id].data[10] += 1
	if tasks[task_id].data[10] == 5:
		tasks[task_id].data[11] = 0x88
		set_reg(BLDCNT, 136)
		blend_palettes(get_battle_palettes_mask(true, false, false, false, false, false, false), 16, 0x7FFF)
	elif tasks[task_id].data[10] > 4:
		stage.win_h[0] = 0
		stage.win_v[0] = 0
		set_reg(WININ, 0x3F3F)
		set_reg(WINOUT, 0x3F3F)
		set_reg(BLDCNT, 0)
		set_reg(BLDY, 0)
		destroy_anim_visual_task(task_id)


func anim_task_stretch_target_up(task_id: int) -> void: # `AnimTask_StretchTargetUp`
	var sprite_id: int = get_anim_battler_sprite_id(ANIM_TARGET)
	tasks[task_id].data[0] += 1
	if tasks[task_id].data[0] == 1:
		prepare_affine_anim_in_task_data(tasks[task_id], get_anim_battler_sprite_id(ANIM_TARGET), vm.table("sAffineAnims_StretchBattlerUp"))
		sprites[sprite_id].x2 = 4
	else:
		sprites[sprite_id].x2 = -sprites[sprite_id].x2
		if not run_affine_anim_from_task_data(tasks[task_id]):
			sprites[sprite_id].x2 = 0
			sprites[sprite_id].y2 = 0
			destroy_anim_visual_task(task_id)


func anim_task_stretch_attacker_up(task_id: int) -> void: # `AnimTask_StretchAttackerUp`
	var sprite_id: int = get_anim_battler_sprite_id(ANIM_ATTACKER)
	tasks[task_id].data[0] += 1
	if tasks[task_id].data[0] == 1:
		prepare_affine_anim_in_task_data(tasks[task_id], get_anim_battler_sprite_id(ANIM_ATTACKER), vm.table("sAffineAnims_StretchBattlerUp"))
		sprites[sprite_id].x2 = 4
	else:
		sprites[sprite_id].x2 = -sprites[sprite_id].x2
		if not run_affine_anim_from_task_data(tasks[task_id]):
			sprites[sprite_id].x2 = 0
			sprites[sprite_id].y2 = 0
			destroy_anim_visual_task(task_id)


func anim_red_heart_projectile(sprite: Gen3BattleSprite) -> void: # `AnimRedHeartProjectile`
	init_sprite_pos_to_anim_attacker(sprite, true)
	sprite.data[0] = 95
	sprite.data[1] = sprite.x
	sprite.data[2] = get_battler_sprite_coord(vm.target, COORD_X_2)
	sprite.data[3] = sprite.y
	sprite.data[4] = get_battler_sprite_coord(vm.target, COORD_Y_PIC_OFFSET)
	init_anim_linear_translation(sprite)
	sprite.callback = anim_red_heart_projectile_step


func anim_red_heart_projectile_step(sprite: Gen3BattleSprite) -> void: # `AnimRedHeartProjectile_Step`
	if not anim_translate_linear(sprite):
		sprite.y2 += sine(sprite.data[5], 14)
		sprite.data[5] = sprite.data[5] + 4 & 0xFF
	else:
		destroy_anim_sprite(sprite)


func anim_particle_burst(sprite: Gen3BattleSprite) -> void: # `AnimParticleBurst`
	if sprite.data[0] == 0:
		sprite.data[1] = vm.args[0]
		sprite.data[2] = vm.args[1]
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


func anim_red_heart_rising(sprite: Gen3BattleSprite) -> void: # `AnimRedHeartRising`
	sprite.x = vm.args[0]
	sprite.y = 160
	sprite.data[0] = vm.args[2]
	sprite.data[1] = vm.args[1]
	sprite.callback = wait_anim_for_duration
	store_sprite_callback_in_data6(sprite, anim_red_heart_rising_step)


func anim_red_heart_rising_step(sprite: Gen3BattleSprite) -> void: # `AnimRedHeartRising_Step`
	sprite.data[2] += sprite.data[1]
	sprite.y2 = -((sprite.data[2] & 0xFFFF) >> 8)
	sprite.x2 = sine(sprite.data[3], 4)
	sprite.data[3] = sprite.data[3] + 3 & 0xFF
	var y: int = sprite.y + sprite.y2
	if y <= 72:
		sprite.invisible = sprite.data[3] % 2 != 0
		if y <= 64:
			destroy_anim_sprite(sprite)


func anim_task_hearts_background(task_id: int) -> void: # `AnimTask_HeartsBackground`
	set_reg(BLDCNT, 0x3F42)
	set_reg(BLDALPHA, 0x1000)
	set_anim_bg_attribute(1, BG_ANIM_PRIORITY, 3)
	set_anim_bg_attribute(1, BG_ANIM_SCREEN_SIZE, 0)
	set_anim_bg_attribute(1, BG_ANIM_CHAR_BASE_BLOCK, 1)
	layers[1].x = 0
	layers[1].y = 0
	set_reg(BG1HOFS, layers[1].x)
	set_reg(BG1VOFS, layers[1].y)
	var anim_bg: Vector3i = get_battle_anim_bg1_data()
	anim_load_compressed_bg_gfx(anim_bg.x, vm.table("gBattleAnimBgImage_Attract"), anim_bg.y)
	anim_load_compressed_bg_tilemap_handle_contest(anim_bg, vm.table("gBattleAnimBgTilemap_Attract"), 0)
	load_palette(vm.table("gBattleAnimBgPalette_Attract"), 0 + anim_bg.z * 16 & 0xFFFF, 32)
	tasks[task_id].run = anim_task_hearts_background_step


func anim_task_hearts_background_step(task_id: int) -> void: # `AnimTask_HeartsBackground_Step`
	var anim_bg: Vector3i = Vector3i.ZERO
	match tasks[task_id].data[12]:
		0:
			tasks[task_id].data[10] += 1
			if tasks[task_id].data[10] == 4:
				tasks[task_id].data[10] = 0
				tasks[task_id].data[11] += 1
				set_reg(BLDALPHA, (16 - tasks[task_id].data[11] << 8 | tasks[task_id].data[11]) & 0xFFFF)
				if tasks[task_id].data[11] == 16:
					tasks[task_id].data[12] += 1
					tasks[task_id].data[11] = 0
		1:
			tasks[task_id].data[11] += 1
			if tasks[task_id].data[11] == 141:
				tasks[task_id].data[11] = 16
				tasks[task_id].data[12] += 1
		2:
			tasks[task_id].data[10] += 1
			if tasks[task_id].data[10] == 4:
				tasks[task_id].data[10] = 0
				tasks[task_id].data[11] -= 1
				set_reg(BLDALPHA, (16 - tasks[task_id].data[11] << 8 | tasks[task_id].data[11]) & 0xFFFF)
				if tasks[task_id].data[11] == 0:
					tasks[task_id].data[12] += 1
					tasks[task_id].data[11] = 0
		3:
			anim_bg = get_battle_anim_bg1_data()
			clear_battle_anim_bg(anim_bg.x)
			tasks[task_id].data[12] += 1
		4:
			set_anim_bg_attribute(1, BG_ANIM_CHAR_BASE_BLOCK, 0)
			set_reg(BLDCNT, 0)
			set_reg(BLDALPHA, 0)
			set_anim_bg_attribute(1, BG_ANIM_PRIORITY, 1)
			destroy_anim_visual_task(task_id)


func anim_task_scary_face(task_id: int) -> void: # `AnimTask_ScaryFace`
	set_reg(BLDCNT, 0x3F42)
	set_reg(BLDALPHA, 0x1000)
	set_anim_bg_attribute(1, BG_ANIM_PRIORITY, 1)
	set_anim_bg_attribute(1, BG_ANIM_SCREEN_SIZE, 0)
	set_anim_bg_attribute(1, BG_ANIM_CHAR_BASE_BLOCK, 1)
	layers[1].x = 0
	layers[1].y = 0
	set_reg(BG1HOFS, layers[1].x)
	set_reg(BG1VOFS, layers[1].y)
	var anim_bg: Vector3i = get_battle_anim_bg1_data()
	if is_contest():
		anim_load_compressed_bg_tilemap_handle_contest(anim_bg, vm.table("gBattleAnimBgTilemap_ScaryFaceContest"), 0)
	elif get_battler_side(vm.target) == B_SIDE_OPPONENT:
		anim_load_compressed_bg_tilemap_handle_contest(anim_bg, vm.table("gBattleAnimBgTilemap_ScaryFacePlayer"), 0)
	else:
		anim_load_compressed_bg_tilemap_handle_contest(anim_bg, vm.table("gBattleAnimBgTilemap_ScaryFaceOpponent"), 0)
	anim_load_compressed_bg_gfx(anim_bg.x, vm.table("gBattleAnimBgImage_ScaryFace"), anim_bg.y)
	load_palette(vm.table("gBattleAnimBgPalette_ScaryFace"), 0 + anim_bg.z * 16 & 0xFFFF, 32)
	tasks[task_id].run = anim_task_scary_face_step


func anim_task_scary_face_step(task_id: int) -> void: # `AnimTask_ScaryFace_Step`
	var anim_bg: Vector3i = Vector3i.ZERO
	match tasks[task_id].data[12]:
		0:
			tasks[task_id].data[10] += 1
			if tasks[task_id].data[10] == 2:
				tasks[task_id].data[10] = 0
				tasks[task_id].data[11] += 1
				set_reg(BLDALPHA, (16 - tasks[task_id].data[11] << 8 | tasks[task_id].data[11]) & 0xFFFF)
				if tasks[task_id].data[11] == 14:
					tasks[task_id].data[12] += 1
					tasks[task_id].data[11] = 0
		1:
			tasks[task_id].data[11] += 1
			if tasks[task_id].data[11] == 21:
				tasks[task_id].data[11] = 14
				tasks[task_id].data[12] += 1
		2:
			tasks[task_id].data[10] += 1
			if tasks[task_id].data[10] == 2:
				tasks[task_id].data[10] = 0
				tasks[task_id].data[11] -= 1
				set_reg(BLDALPHA, (16 - tasks[task_id].data[11] << 8 | tasks[task_id].data[11]) & 0xFFFF)
				if tasks[task_id].data[11] == 0:
					tasks[task_id].data[12] += 1
					tasks[task_id].data[11] = 0
		3:
			anim_bg = get_battle_anim_bg1_data()
			clear_battle_anim_bg(1)
			clear_battle_anim_bg(2)
			tasks[task_id].data[12] += 1
			set_anim_bg_attribute(1, BG_ANIM_CHAR_BASE_BLOCK, 0)
			set_reg(BLDCNT, 0)
			set_reg(BLDALPHA, 0)
			set_anim_bg_attribute(1, BG_ANIM_PRIORITY, 1)
			destroy_anim_visual_task(task_id)
		4:
			set_anim_bg_attribute(1, BG_ANIM_CHAR_BASE_BLOCK, 0)
			set_reg(BLDCNT, 0)
			set_reg(BLDALPHA, 0)
			set_anim_bg_attribute(1, BG_ANIM_PRIORITY, 1)
			destroy_anim_visual_task(task_id)


func anim_orbit_fast(sprite: Gen3BattleSprite) -> void: # `AnimOrbitFast`
	sprite.x = get_battler_sprite_coord(vm.attacker, COORD_X_2)
	sprite.y = get_battler_sprite_coord(vm.attacker, COORD_Y_PIC_OFFSET)
	sprite.affine.paused = true
	sprite.data[0] = vm.args[0]
	sprite.data[1] = vm.args[1]
	sprite.data[7] = get_battler_sprite_subpriority(vm.attacker)
	sprite.callback = anim_orbit_fast_step
	sprite.callback.call(sprite)


func anim_orbit_fast_step(sprite: Gen3BattleSprite) -> void: # `AnimOrbitFast_Step`
	if sprite.data[1] >= 64 and sprite.data[1] <= 191:
		sprite.subpriority = sprite.data[7] + 1
	else:
		sprite.subpriority = sprite.data[7] - 1
	sprite.x2 = sine(sprite.data[1], sprite.data[2] >> 8)
	sprite.y2 = cosine(sprite.data[1], sprite.data[3] >> 8)
	sprite.data[1] = sprite.data[1] + 9 & 0xFF
	match sprite.data[5]:
		1:
			sprite.data[2] -= 0x400
			sprite.data[3] -= 0x100
			sprite.data[4] += 1
			if sprite.data[4] == sprite.data[0]:
				sprite.data[5] = 2
				return
		0:
			sprite.data[2] += 0x400
			sprite.data[3] += 0x100
			sprite.data[4] += 1
			if sprite.data[4] == sprite.data[0]:
				sprite.data[4] = 0
				sprite.data[5] = 1
	if vm.args[7] & 0xFFFF == 0xFFFF:
		destroy_anim_sprite(sprite)


func anim_orbit_scatter(sprite: Gen3BattleSprite) -> void: # `AnimOrbitScatter`
	sprite.x = get_battler_sprite_coord(vm.attacker, COORD_X_2)
	sprite.y = get_battler_sprite_coord(vm.attacker, COORD_Y_PIC_OFFSET)
	sprite.data[0] = sine(vm.args[0], 10)
	sprite.data[1] = cosine(vm.args[0], 7)
	sprite.callback = anim_orbit_scatter_step


func anim_orbit_scatter_step(sprite: Gen3BattleSprite) -> void: # `AnimOrbitScatter_Step`
	sprite.x2 += sprite.data[0]
	sprite.y2 += sprite.data[1]
	if sprite.x + sprite.x2 > 0x100 or sprite.x + sprite.x2 < -16 or sprite.y + sprite.y2 > 160 or sprite.y + sprite.y2 < -16:
		destroy_anim_sprite(sprite)


func anim_spit_up_orb_step(sprite: Gen3BattleSprite) -> void: # `AnimSpitUpOrb_Step`
	sprite.x2 += sprite.data[0]
	sprite.y2 += sprite.data[1]
	sprite.data[3] += 1
	if sprite.data[3] - 1 >= sprite.data[2]:
		destroy_anim_sprite(sprite)


func anim_spit_up_orb(sprite: Gen3BattleSprite) -> void: # `AnimSpitUpOrb`
	sprite.x = get_battler_sprite_coord(vm.attacker, COORD_X_2)
	sprite.y = get_battler_sprite_coord(vm.attacker, COORD_Y_PIC_OFFSET)
	sprite.data[0] = sine(vm.args[0], 10)
	sprite.data[1] = cosine(vm.args[0], 7)
	sprite.data[2] = vm.args[1]
	sprite.callback = anim_spit_up_orb_step


func anim_eye_sparkle_step(sprite: Gen3BattleSprite) -> void: # `AnimEyeSparkle_Step`
	if sprite.anim.ended:
		destroy_anim_sprite(sprite)


func anim_eye_sparkle(sprite: Gen3BattleSprite) -> void: # `AnimEyeSparkle`
	init_sprite_pos_to_anim_attacker(sprite, true)
	sprite.callback = anim_eye_sparkle_step


func anim_angel(sprite: Gen3BattleSprite) -> void: # `AnimAngel`
	if sprite.data[0] == 0:
		sprite.x += vm.args[0]
		sprite.y += vm.args[1]
	sprite.data[0] += 1
	var var0: int = sprite.data[0] * 10 & 0xFF
	sprite.x2 = sine(var0, 80) >> 8
	if sprite.data[0] < 80:
		sprite.y2 = sprite.data[0] / 2 + (cosine(var0, 80) >> 8)
	if sprite.data[0] > 90:
		sprite.data[2] += 1
		sprite.x2 -= sprite.data[2] / 2
	if sprite.data[0] > 100:
		destroy_anim_sprite(sprite)


func anim_pink_heart_step(sprite: Gen3BattleSprite) -> void: # `AnimPinkHeart_Step`
	sprite.data[5] += 1
	sprite.x2 = sine(sprite.data[3], 5)
	sprite.y2 = sprite.data[5] / 2
	sprite.data[3] = sprite.data[3] + 3 & 0xFF
	if sprite.data[5] > 20:
		sprite.invisible = sprite.data[5] % 2 != 0
	if sprite.data[5] > 30:
		destroy_anim_sprite(sprite)


func anim_pink_heart(sprite: Gen3BattleSprite) -> void: # `AnimPinkHeart`
	if sprite.data[0] == 0:
		sprite.data[1] = vm.args[0]
		sprite.data[2] = vm.args[1]
		sprite.data[0] += 1
	else:
		sprite.data[4] += sprite.data[1]
		sprite.x2 = sprite.data[4] >> 8
		sprite.y2 = sine(sprite.data[3], sprite.data[2])
		sprite.data[3] = sprite.data[3] + 3 & 0xFF
		if sprite.data[3] > 70:
			sprite.callback = anim_pink_heart_step
			sprite.x += sprite.x2
			sprite.y += sprite.y2
			sprite.x2 = 0
			sprite.y2 = 0
			sprite.data[3] = random() % 180


func anim_devil(sprite: Gen3BattleSprite) -> void: # `AnimDevil`
	if sprite.data[3] == 0:
		sprite.x += vm.args[0]
		sprite.y += vm.args[1]
		sprite.start_anim(0)
		sprite.subpriority = get_battler_sprite_subpriority(vm.target) - 1
		sprite.data[2] = 1
	sprite.data[0] += sprite.data[2]
	sprite.data[1] = sprite.data[0] * 4 % 256
	if sprite.data[1] < 0:
		sprite.data[1] = 0
	sprite.x2 = cosine(sprite.data[1], 30 - sprite.data[0] / 4)
	sprite.y2 = sine(sprite.data[1], 10 - sprite.data[0] / 8)
	if sprite.data[1] > 128 and sprite.data[2] > 0:
		sprite.data[2] = -1
	if sprite.data[1] == 0 and sprite.data[2] < 0:
		sprite.data[2] = 1
	sprite.data[3] += 1
	if sprite.data[3] < 10 or sprite.data[3] > 80:
		sprite.invisible = sprite.data[0] % 2 != 0
	else:
		sprite.invisible = false
	if sprite.data[3] > 90:
		destroy_anim_sprite(sprite)


func anim_fury_swipes(sprite: Gen3BattleSprite) -> void: # `AnimFurySwipes`
	if sprite.data[0] == 0:
		sprite.x += vm.args[0]
		sprite.y += vm.args[1]
		sprite.start_anim(vm.args[2])
		sprite.data[0] += 1
	elif sprite.anim.ended:
		destroy_anim_sprite(sprite)


func anim_movement_waves(sprite: Gen3BattleSprite) -> void: # `AnimMovementWaves`
	if vm.args[2] == 0:
		destroy_anim_sprite(sprite)
	else:
		if vm.args[0] == 0:
			sprite.x = get_battler_sprite_coord(vm.attacker, COORD_X_2)
			sprite.y = get_battler_sprite_coord(vm.attacker, COORD_Y_PIC_OFFSET)
		else:
			sprite.x = get_battler_sprite_coord(vm.target, COORD_X_2)
			sprite.y = get_battler_sprite_coord(vm.target, COORD_Y_PIC_OFFSET)
		if vm.args[1] == 0:
			sprite.x += 32
		else:
			sprite.x -= 32
		sprite.data[0] = vm.args[2]
		sprite.data[1] = vm.args[1]
		sprite.start_anim(sprite.data[1])
		sprite.callback = anim_movement_waves_step


func anim_movement_waves_step(sprite: Gen3BattleSprite) -> void: # `AnimMovementWaves_Step`
	if sprite.anim.ended:
		sprite.data[0] -= 1
		if sprite.data[0] != 0:
			sprite.start_anim(sprite.data[1])
		else:
			destroy_anim_sprite(sprite)


func anim_task_uproar_distortion(task_id: int) -> void: # `AnimTask_UproarDistortion`
	var sprite_id: int = get_anim_battler_sprite_id(vm.args[0])
	prepare_affine_anim_in_task_data(tasks[task_id], sprite_id, vm.table("sAffineAnims_UproarDistortion"))
	tasks[task_id].run = anim_task_uproar_distortion_step


func anim_task_uproar_distortion_step(task_id: int) -> void: # `AnimTask_UproarDistortion_Step`
	if not run_affine_anim_from_task_data(tasks[task_id]):
		destroy_anim_visual_task(task_id)


func anim_jagged_music_note(sprite: Gen3BattleSprite) -> void: # `AnimJaggedMusicNote`
	var battler: int = vm.attacker if vm.args[0] == 0 else vm.target
	if get_battler_side(battler) == B_SIDE_OPPONENT:
		vm.args[1] *= -1
	sprite.x = get_battler_sprite_coord(battler, COORD_X_2) + vm.args[1]
	sprite.y = get_battler_sprite_coord(battler, COORD_Y_PIC_OFFSET) + vm.args[2]
	sprite.data[0] = 0
	sprite.data[1] = sprite.x << 3
	sprite.data[2] = sprite.y << 3
	sprite.data[3] = (vm.args[1] << 3) / 8
	sprite.data[4] = (vm.args[2] << 3) / 8
	sprite.tile = (sprite.tile + vm.args[3] * 16) & 0xFFFF
	sprite.callback = anim_jagged_music_note_step


func anim_jagged_music_note_step(sprite: Gen3BattleSprite) -> void: # `AnimJaggedMusicNote_Step`
	sprite.data[1] += sprite.data[3]
	sprite.data[2] += sprite.data[4]
	sprite.x = sprite.data[1] >> 3
	sprite.y = sprite.data[2] >> 3
	sprite.data[0] += 1
	if sprite.data[0] > 16:
		destroy_anim_sprite(sprite)


func anim_perish_song_music_note2(sprite: Gen3BattleSprite) -> void: # `AnimPerishSongMusicNote2`
	if sprite.data[0] == 0:
		sprite.data[1] = 120 - vm.args[0]
		sprite.invisible = true
	sprite.data[0] += 1
	if sprite.data[0] == sprite.data[1]:
		set_grayscale_or_original_palette(sprite.palette + 16 & 0xFFFF, false)
	if sprite.data[0] == sprite.data[1] + 80:
		destroy_anim_sprite(sprite)


func anim_perish_song_music_note(sprite: Gen3BattleSprite) -> void: # `AnimPerishSongMusicNote`
	if sprite.data[0] == 0:
		sprite.x = 120
		sprite.y = vm.args[0] / 2 - 15
		sprite.start_anim(vm.args[1])
		sprite.data[5] = 120
		sprite.data[3] = vm.args[2]
	sprite.data[0] += 1
	sprite.data[1] = sprite.data[0] / 2
	var index: int = sprite.data[0] * 3 + sprite.data[3] & 0xFF
	sprite.data[6] += 10
	sprite.data[6] &= 0xFF
	sprite.x2 = cosine(index, 100)
	sprite.y2 = sprite.data[1] + sine(index, 10) + cosine(sprite.data[6], 4)
	if sprite.data[0] > sprite.data[5]:
		sprite.callback = anim_perish_song_music_note_step1
		sprite.data[0] = 0
		set_sprite_primary_coords_from_secondary_coords(sprite)
		sprite.data[2] = 5
		sprite.data[4] = 0
		sprite.data[3] = 0
		sprite.start_affine(1)


func anim_perish_song_music_note_step1(sprite: Gen3BattleSprite) -> void: # `AnimPerishSongMusicNote_Step1`
	sprite.data[0] += 1
	if sprite.data[0] > 10:
		sprite.data[0] = 0
		sprite.callback = anim_perish_song_music_note_step2


func anim_perish_song_music_note_step2(sprite: Gen3BattleSprite) -> void: # `AnimPerishSongMusicNote_Step2`
	sprite.data[3] += sprite.data[2]
	sprite.y2 = sprite.data[3]
	sprite.data[2] += 1
	if sprite.data[3] > 48 and sprite.data[2] > 0:
		sprite.data[2] = sprite.data[4] - 5
		sprite.data[4] += 1
	if sprite.data[4] > 3:
		sprite.invisible = sprite.data[2] % 2 != 0
		destroy_anim_sprite(sprite)
	if sprite.data[4] == 4:
		destroy_anim_sprite(sprite)


func anim_guard_ring(sprite: Gen3BattleSprite) -> void: # `AnimGuardRing`
	if vm.flags & 1 != 0 and is_battler_sprite_visible(vm.attacker ^ 2):
		var found: Vector2i = set_average_battler_positions(vm.attacker, 0)
		sprite.x = found.x
		sprite.y = found.y
		sprite.y += 40
		sprite.start_affine(1)
	else:
		sprite.x = get_battler_sprite_coord(vm.attacker, COORD_X)
		sprite.y = get_battler_sprite_coord(vm.attacker, COORD_Y) + 40
	sprite.data[0] = 13
	sprite.data[2] = sprite.x
	sprite.data[4] = sprite.y - 72
	sprite.callback = start_anim_linear_translation
	store_sprite_callback_in_data6(sprite, destroy_anim_sprite)


func anim_task_is_fury_cutter_hit_right(task_id: int) -> void: # `AnimTask_IsFuryCutterHitRight`
	vm.args[7] = vm.fury_cutter & 1
	destroy_anim_visual_task(task_id)


func anim_task_get_fury_cutter_hit_count(task_id: int) -> void: # `AnimTask_GetFuryCutterHitCount`
	vm.args[7] = vm.fury_cutter
	destroy_anim_visual_task(task_id)
