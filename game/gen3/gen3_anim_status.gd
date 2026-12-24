class_name Gen3AnimStatus
extends Gen3AnimMotion # Status conditions and stat changes, as `battle_anim_*.c` writes them.

const ANIM_TAG_ICE_CUBE: int = 10010
const STAT_FIRSTS: Array[int] = [15, 22, 39, 46] # `STAT_ANIM_PLUS1`, `MINUS1`, `PLUS2` and `MINUS2`, seven stats each.
const STAT_BANKS: Array[int] = [0, 1, 3, 5, 6, 2, 4] # `STAT_ANIM_PAL_*` by battle stat.
const STAT_ANIMS: Dictionary = {55: [0, 0xFF, 0], 56: [0, 0xFF, 1], 57: [1, 0xFF, 0], 58: [1, 0xFF, 1]} # `STAT_ANIM_MULTIPLE_*`.


func anim_task_frozen_ice_cube(task_id: int) -> void: # `AnimTask_FrozenIceCube`
	var x: int = get_battler_sprite_coord(vm.target, COORD_X_2) - (38 if is_contest() else 32)
	var y: int = get_battler_sprite_coord(vm.target, COORD_Y_PIC_OFFSET) - 36
	set_reg(BLDCNT, 0x3F40)
	set_reg(BLDALPHA, 0x1000)
	var sprite_id: int = create_sprite(vm.template("sFrozenIceCubeSpriteTemplate"), x, y, 4)
	if not has_gfx(ANIM_TAG_ICE_CUBE):
		sprites[sprite_id].invisible = true
	set_subsprites(sprites[sprite_id], "sFrozenIceCubeSubsprites")
	tasks[task_id].data[15] = sprite_id
	tasks[task_id].run = anim_task_frozen_ice_cube_step1


func anim_task_frozen_ice_cube_step1(task_id: int) -> void: # `AnimTask_FrozenIceCube_Step1`
	tasks[task_id].data[1] += 1
	if tasks[task_id].data[1] == 10:
		tasks[task_id].run = anim_task_frozen_ice_cube_step2
		tasks[task_id].data[1] = 0
	else:
		var var_value: int = tasks[task_id].data[1] & 0xFF
		set_reg(BLDALPHA, (16 - var_value << 8 | var_value) & 0xFFFF)


func anim_task_frozen_ice_cube_step2(task_id: int) -> void: # `AnimTask_FrozenIceCube_Step2`
	var pal_index: int = palette_of_tag(ANIM_TAG_ICE_CUBE)
	tasks[task_id].data[1] += 1
	if tasks[task_id].data[1] - 1 > 13:
		tasks[task_id].data[2] += 1
		if tasks[task_id].data[2] == 3:
			var temp: int = palette.faded_color(0x100 + pal_index * 16 + 13)
			palette.set_faded(0x100 + pal_index * 16 + 13, palette.faded_color(0x100 + pal_index * 16 + 14))
			palette.set_faded(0x100 + pal_index * 16 + 14, palette.faded_color(0x100 + pal_index * 16 + 15))
			palette.set_faded(0x100 + pal_index * 16 + 15, temp)
			tasks[task_id].data[2] = 0
			tasks[task_id].data[3] += 1
			if tasks[task_id].data[3] == 3:
				tasks[task_id].data[3] = 0
				tasks[task_id].data[1] = 0
				tasks[task_id].data[4] += 1
				if tasks[task_id].data[4] == 2:
					tasks[task_id].data[1] = 9
					tasks[task_id].run = anim_task_frozen_ice_cube_step3


func anim_task_frozen_ice_cube_step3(task_id: int) -> void: # `AnimTask_FrozenIceCube_Step3`
	tasks[task_id].data[1] -= 1
	if tasks[task_id].data[1] == -1:
		tasks[task_id].run = anim_task_frozen_ice_cube_step4
		tasks[task_id].data[1] = 0
	else:
		var var_value: int = tasks[task_id].data[1] & 0xFF
		set_reg(BLDALPHA, (16 - var_value << 8 | var_value) & 0xFFFF)


func anim_task_frozen_ice_cube_step4(task_id: int) -> void: # `AnimTask_FrozenIceCube_Step4`
	tasks[task_id].data[1] += 1
	if tasks[task_id].data[1] == 37:
		var sprite_id: int = tasks[task_id].data[15] & 0xFF
		stage.destroy_sprite(sprites[sprite_id])
	elif tasks[task_id].data[1] == 39:
		set_reg(BLDCNT, 0)
		set_reg(BLDALPHA, 0)
		destroy_anim_visual_task(task_id)


func anim_task_stats_change(task_id: int) -> void: # `AnimTask_StatsChange`: `STAT_ANIM_*` as whether it drops, whose colours and whether by two.
	var row: Array = STAT_ANIMS.get(vm.argument, [])
	for index: int in STAT_FIRSTS.size():
		var stat: int = vm.argument - STAT_FIRSTS[index]
		if stat >= 0 and stat < STAT_BANKS.size():
			row = [index & 1, STAT_BANKS[stat], index >> 1]
	if row.is_empty():
		destroy_anim_visual_task(task_id)
		return
	vm.args[0] = row[0]
	vm.args[1] = row[1]
	vm.args[2] = 0
	vm.args[3] = 0
	vm.args[4] = row[2]
	tasks[task_id].run = vm.of(&"screen").init_stats_change_animation
	vm.of(&"screen").init_stats_change_animation(task_id)
