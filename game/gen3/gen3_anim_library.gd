class_name Gen3AnimLibrary
extends RefCounted # What the battle animations' C reaches for: battlers, display registers, palettes and sprites, by the cartridge's names over [Gen3BattleStage].

enum {
	DISPCNT = 0x00, BG0CNT = 0x08, BG1CNT = 0x0A, BG2CNT = 0x0C, BG3CNT = 0x0E, BG0HOFS = 0x10, BG0VOFS = 0x12, BG1HOFS = 0x14, BG1VOFS = 0x16, BG2HOFS = 0x18, BG2VOFS = 0x1A, BG3HOFS = 0x1C,
	BG3VOFS = 0x1E, WIN0H = 0x40, WIN1H = 0x42, WIN0V = 0x44, WIN1V = 0x46, WININ = 0x48, WINOUT = 0x4A, MOSAIC = 0x4C, BLDCNT = 0x50, BLDALPHA = 0x52, BLDY = 0x54,
}
enum { COORD_X, COORD_Y, COORD_X_2, COORD_Y_PIC_OFFSET, COORD_Y_PIC_OFFSET_DEFAULT }
enum { COORD_ATTR_HEIGHT, COORD_ATTR_WIDTH, COORD_ATTR_TOP, COORD_ATTR_BOTTOM, COORD_ATTR_LEFT, COORD_ATTR_RIGHT, COORD_ATTR_RAW_BOTTOM }
enum { ANIM_ATTACKER, ANIM_TARGET, ANIM_ATK_PARTNER, ANIM_DEF_PARTNER }
enum { BG_ANIM_SCREEN_SIZE, BG_ANIM_AREA_OVERFLOW_MODE, BG_ANIM_MOSAIC, BG_ANIM_CHAR_BASE_BLOCK, BG_ANIM_PRIORITY, BG_ANIM_PALETTES_MODE, BG_ANIM_SCREEN_BASE_BLOCK }

const UNVEIL: int = 255
const ST_OAM_OBJ_NORMAL: int = 0
const ST_OAM_OBJ_BLEND: int = 1
const ST_OAM_OBJ_WINDOW: int = 2
const ST_OAM_AFFINE_OFF: int = 0
const ST_OAM_AFFINE_NORMAL: int = 1
const ST_OAM_AFFINE_DOUBLE: int = 3
const ST_OAM_AFFINE_ON_MASK: int = 1
const ST_OAM_AFFINE_DOUBLE_MASK: int = 2
const SOUND_PAN_ATTACKER: int = -64
const SOUND_PAN_TARGET: int = 63
const SPRITE_NONE: int = 0xFF
const PIC: int = 64 # `MON_PIC_WIDTH` and `MON_PIC_HEIGHT`.
const CASTFORM: int = 385
const TAG_NONE: int = 0xFFFF
const BENT_SPOON: int = 10097 # The palette tag every clone of a battler borrows.
const BACKDROP_BANK: int = 2 # `GetBattleBgPaletteNum`, and in a contest.
const CONTEST_BANK: int = 1
const LAYER_SIZES: Array[Vector2i] = [Vector2i(32, 32), Vector2i(64, 32), Vector2i(32, 64), Vector2i(64, 64)]
static var SINE: PackedInt32Array = Gen3Trig.SINE

var vm: Gen3AnimVm
var scene: Gen3BattleScene
var mons: Gen3BattleMons
var stage: Gen3BattleStage
var palette: Gen3BattlePalette
var sprites: Array[Gen3BattleSprite]
var tasks: Array[Gen3BattleTask]
var layers: Array[Gen3BattleLayer]


func _init(player: Gen3AnimVm) -> void:
	vm = player
	scene = vm.scene
	mons = scene.mons
	stage = scene.stage
	palette = stage.palette
	sprites = stage.sprites
	tasks = stage.tasks
	layers = stage.layers


static func s8(value: int) -> int:
	return ((value + 0x80) & 0xFF) - 0x80


static func s16(value: int) -> int:
	return ((value + 0x8000) & 0xFFFF) - 0x8000


static func sine(index: int, amplitude: int) -> int:
	return amplitude * SINE[index & 0xFF] >> 8


static func cosine(index: int, amplitude: int) -> int:
	return amplitude * SINE[(index & 0xFF) + 64] >> 8


static func arc_tan2(x: int, y: int) -> int: # `ArcTan2`: a whole turn is 0x10000.
	return roundi(atan2(float(y), float(x)) / TAU * 65536.0) & 0xFFFF


static func arc_tan2_neg(x: int, y: int) -> int:
	return -arc_tan2(x, y) & 0xFFFF


static func inv16(value: int) -> int: # `MathUtil_Inv16`.
	return 0x10000 / value if value != 0 else 0


static func mul16(first: int, second: int) -> int:
	return s16(first * second / 0x100)


func random() -> int:
	return vm.random.next()


func play(number: int, pan: int = 0) -> void:
	scene.sound(number, s8(pan))
	vm.heard()


func play_cry(species: int, pan: int, mode: int = 0) -> void:
	scene.cry(species, mode, pan)
	vm.cry_left = Gen3AnimVm.CRY_FRAMES


func stop_cry() -> void:
	vm.cry_left = 0


func play_cry_ducked(species: int, pan: int, mode: int = 0) -> void: # `PlayCry_DuckNoRestore`.
	play_cry(species, pan, mode)


func cry_playing() -> bool:
	return vm.cry_left > 0


func set_reg(register: int, value: int) -> void: # `SetGpuReg`.
	if register >= WIN0H:
		_set_effect(register, value)
	elif register >= BG0HOFS:
		var layer: Gen3BattleLayer = layers[(register - BG0HOFS) >> 2]
		if register & 2 == 0:
			layer.x = value
		else:
			layer.y = value
	elif register >= BG0CNT:
		var bg: int = (register - BG0CNT) >> 1
		layers[bg].priority = value & 3
		layers[bg].size = LAYER_SIZES[value >> 14 & 3]
	else:
		stage.window_on = value >> 13 & 7
		for bg: int in 4:
			layers[bg].visible = value >> (8 + bg) & 1 != 0


func _set_effect(register: int, value: int) -> void:
	match register:
		WIN0H: stage.win_h[0] = value & 0xFFFF
		WIN1H: stage.win_h[1] = value & 0xFFFF
		WIN0V: stage.win_v[0] = value & 0xFFFF
		WIN1V: stage.win_v[1] = value & 0xFFFF
		WININ: stage.window_in = [value & 0x3F, value >> 8 & 0x3F]
		WINOUT:
			stage.window_out = value & 0x3F
			stage.window_obj = value >> 8 & 0x3F
		MOSAIC:
			stage.mosaic = value >> 8 & 15
			stage.layer_mosaic = value & 15
		BLDCNT: stage.set_blend(value & 0x3F, value >> 6 & 3)
		BLDALPHA: stage.set_alpha(value & 0x1F, value >> 8 & 0x1F)
		BLDY: stage.brightness = mini(value & 0x1F, 16)


func get_reg(register: int) -> int:
	match register:
		DISPCNT:
			var out: int = stage.window_on << 13 | 0x1040
			for bg: int in 4:
				out |= int(layers[bg].visible) << (8 + bg)
			return out
		BLDCNT: return stage.targets | stage.effect << 6 | 0x3F00
		BLDALPHA: return stage.eva | stage.evb << 8
		BG0CNT, BG1CNT, BG2CNT, BG3CNT:
			var layer: Gen3BattleLayer = layers[(register - BG0CNT) >> 1]
			return layer.priority | LAYER_SIZES.find(layer.size) << 14
	return 0


func set_reg_bits(register: int, bits: int) -> void:
	set_reg(register, get_reg(register) | bits)


func clear_reg_bits(register: int, bits: int) -> void:
	set_reg(register, get_reg(register) & ~bits)


func set_anim_bg_attribute(bg: int, attribute: int, value: int) -> void:
	match attribute:
		BG_ANIM_PRIORITY: layers[bg].priority = value & 3
		BG_ANIM_SCREEN_SIZE: layers[bg].size = LAYER_SIZES[value & 3]
		BG_ANIM_MOSAIC: layers[bg].mosaic = value != 0


func get_anim_bg_attribute(bg: int, attribute: int) -> int:
	return layers[bg].priority if attribute == BG_ANIM_PRIORITY else 0


func set_scanline(register: int, wide: bool = false) -> void: # `ScanlineEffect_SetParams`; [param wide] writes a register pair a line.
	vm.scanlines.begin(register, wide)


func fading() -> bool: # `gPaletteFade.active`, whichever kind.
	return palette.fade_active or vm.hardware_fade.active


func begin_hardware_fade(targets: int, delay: int, from: int, to: int, reset: bool) -> void:
	vm.hardware_fade.begin(targets, delay, from, to, reset)


func blend_palettes(selected: int, coefficient: int, color: int) -> void:
	for bank: int in 32:
		if selected >> bank & 1 != 0:
			palette.blend(bank * 16, 16, coefficient, color)


func copy_palette(from: int, to: int, colors: int) -> void: # `LoadPalette(&gPlttBufferUnfaded[from], to, …)`.
	palette.load(palette.unfaded.slice(from * 2, (from + colors) * 2), to)


func show_palette(from: int, to: int, colors: int) -> void: # `CpuCopy` from the unfaded buffer to the faded one.
	for index: int in colors:
		palette.set_faded(to + index, palette.unfaded_color(from + index))


func show_faded_bank(from: int, to: int) -> void: # The faded colours themselves, which the next fade does not know of.
	for color: int in 16:
		palette.set_faded(to + color, palette.faded_color(from + color))


func load_palette(bytes: PackedByteArray, offset: int, size: int) -> void:
	palette.load(bytes.slice(0, size), offset)


func fill_palette(color: int, offset: int, size: int) -> void:
	var bytes := PackedByteArray()
	bytes.resize(size)
	for at: int in range(0, size, 2):
		bytes.encode_u16(at, color)
	palette.load(bytes, offset)


func palette_of_tag(tag: int) -> int: # `IndexOfSpritePaletteTag`.
	return palette.sprite_index(tag)


func free_palette(tag: int) -> void:
	var bank: int = palette.sprite_index(tag)
	if bank != 0xFF:
		palette.sprite_tags[bank] = TAG_NONE


func set_grayscale_or_original_palette(bank: int, restore: bool) -> void:
	for index: int in range(bank * 16, bank * 16 + 16):
		var color: int = palette.unfaded_color(index)
		var average: int = ((color & 31) + (color >> 5 & 31) + (color >> 10 & 31)) / 3
		palette.set_faded(index, color if restore else average * 0x421)


func has_gfx(tag: int) -> bool: # `GetSpriteTileStartByTag(tag) != 0xFFFF`.
	return vm.sheets.has(tag)


func free_gfx(tag: int) -> void:
	vm.sheets.erase(tag)


func create_sprite(template: Dictionary, x: int, y: int, subpriority: int) -> int:
	var tag: int = int(template.get("palette_tag", TAG_NONE))
	var bank: int = palette.sprite_index(tag) & 15 if tag != TAG_NONE else 0
	return stage.create_sprite(template, vm.sheets.get(int(template.get("tile_tag", TAG_NONE))), bank, s16(x), s16(y), subpriority & 0xFF)


func create_sprite_and_animate(template: Dictionary, x: int, y: int, subpriority: int) -> int:
	var id: int = create_sprite(template, x, y, subpriority)
	var sprite: Gen3BattleSprite = sprites[id]
	if sprite.callback.is_valid():
		sprite.callback.call(sprite)
	if sprite.in_use:
		sprite.animate()
	return id


func create_invisible_sprite(callback: Callable) -> int:
	var id: int = stage.create_sprite({}, null, 0, 248, 168, 14)
	sprites[id].invisible = true
	sprites[id].callback = callback
	return id


func clone_sprite(from: int) -> int: # `gSprites[i] = gSprites[from]` in the first free slot, or -1.
	for id: int in Gen3BattleStage.MAX_SPRITES:
		if not sprites[id].in_use:
			sprites[id] = sprites[from].copy(id)
			return id
	return -1


func set_subsprites(sprite: Gen3BattleSprite, table: String) -> void:
	var bytes: PackedByteArray = vm.table(table)
	var ruby: bool = scene.engine == &"ruby"
	var stride: int = 8 if ruby else 4
	sprite.subsprites = []
	for at: int in range(0, bytes.size(), stride):
		var place := Vector2i(bytes.decode_s16(at), bytes.decode_s16(at + 2)) if ruby else Vector2i(bytes.decode_s8(at), bytes.decode_s8(at + 1))
		var look: int = bytes.decode_u16(at + (4 if ruby else 2))
		sprite.subsprites.append([place, Gen3SpriteTemplate.SIZES[look & 3][look >> 2 & 3], look >> 4 & 0x3FF])


func set_healthbox_priority(priority: int) -> void:
	for view: Gen3BattlerView in mons.views:
		if view.healthbox != null:
			view.healthbox.set_priority(priority)


func store_pointer(owner: RefCounted, index: int, value: Variant) -> void: # `StorePointerInVars` over data [param index] and the next.
	owner.links[index] = value


func store_sprite_callback_in_data6(sprite: Gen3BattleSprite, callback: Callable) -> void:
	sprite.links[6] = callback


func set_callback_to_stored_in_data6(sprite: Gen3BattleSprite) -> void:
	sprite.callback = sprite.links.get(6, Callable())


func destroy_anim_sprite(sprite: Gen3BattleSprite) -> void:
	stage.destroy_sprite(sprite)
	vm.visual_tasks -= 1


func destroy_anim_visual_task(id: int) -> void:
	stage.destroy_task(id)
	vm.visual_tasks -= 1


func find_task_id_by_func(run: Callable) -> int: # `FindTaskIdByFunc`: 0xFF without one.
	for id: int in Gen3BattleStage.MAX_TASKS:
		if tasks[id].active and tasks[id].run == run:
			return id
	return 0xFF


func destroy_anim_sound_task(id: int) -> void:
	stage.destroy_task(id)
	vm.sound_tasks -= 1


func is_contest() -> bool:
	return mons.contest


func get_battler_side(battler: int) -> int:
	return battler & 1


func get_battler_position(battler: int) -> int:
	return battler


func get_battler_at_position(position: int) -> int:
	return position


func is_double_battle() -> bool:
	return mons.double


func is_battler_sprite_present(battler: int) -> bool:
	return mons.is_present(battler)


func is_battler_sprite_visible(battler: int) -> bool:
	return mons.is_visible(battler)


func get_anim_battler_sprite_id(which: int) -> int:
	var battler: int = vm.attacker if which & 1 == 0 else vm.target
	if which == ANIM_ATTACKER or which == ANIM_TARGET:
		return vm.battler_sprites[battler] if mons.is_present(battler) else SPRITE_NONE
	return vm.battler_sprites[battler ^ 2] if mons.is_visible(battler ^ 2) else SPRITE_NONE


func get_battler_sprite_coord(battler: int, kind: int) -> int:
	return mons.coord(battler & 3, kind)


func get_battler_sprite_coord2(battler: int, kind: int) -> int:
	return mons.coord(battler & 3, kind)


func get_battler_sprite_coord_attr(battler: int, attribute: int) -> int:
	return mons.coord_attr(battler & 3, attribute)


func get_battler_y_coord_with_elevation(battler: int) -> int:
	return mons.y_with_elevation(battler & 3)


func set_average_battler_positions(battler: int, shifted: bool) -> Vector2i:
	var kinds := Vector2i(COORD_X_2, COORD_Y_PIC_OFFSET) if shifted else Vector2i(COORD_X, COORD_Y)
	var own := Vector2i(mons.coord(battler, kinds.x), mons.coord(battler, kinds.y))
	if not mons.double:
		return own
	return (own + Vector2i(mons.coord(battler ^ 2, kinds.x), mons.coord(battler ^ 2, kinds.y))) / 2


func get_battler_sprite_subpriority(battler: int) -> int:
	return mons.subpriority(battler & 3)


func get_battler_sprite_bg_priority_rank(battler: int) -> int:
	return mons.bg_rank(battler)


func get_battler_sprite_bg_priority(battler: int) -> int:
	return 2 if is_contest() else layers[mons.bg_rank(battler)].priority


func get_sprite_pal_idx_by_battler(battler: int) -> int:
	return battler


func clone_battler_sprite_with_blend(which: int) -> int:
	var from: int = get_anim_battler_sprite_id(which)
	var id: int = clone_sprite(from) if from != SPRITE_NONE else -1
	if id >= 0:
		sprites[id].blend = ST_OAM_OBJ_BLEND
		sprites[id].invisible = false
	return id


func destroy_sprite_with_active_sheet(sprite: Gen3BattleSprite) -> void:
	stage.destroy_sprite(sprite)


func destroy_sprite_and_free_resources(sprite: Gen3BattleSprite) -> void:
	free_palette(int(sprite.template.get("palette_tag", TAG_NONE)))
	stage.destroy_sprite(sprite)


func create_invisible_sprite_copy(_battler: int, from: int, _species: int) -> int: # The OBJ window in a battler's shape.
	var id: int = clone_sprite(from)
	if id < 0:
		return Gen3BattleStage.MAX_SPRITES
	sprites[id].priority = 0
	sprites[id].blend = ST_OAM_OBJ_WINDOW
	sprites[id].callback = Callable()
	return id


func create_additional_mon_sprite_for_move_anim(battler: int, back: bool, x: int, y: int, subpriority: int) -> int: # Another picture of what [param battler] shows.
	var row: Dictionary = mons.row_of(battler)
	var template: Dictionary = vm.template("sSpriteTemplates_MoveEffectMons").duplicate()
	template["affine"] = mons.affine_table(0 if back else 1)
	template["anims"] = [[1 << 16, Gen3SpriteAnim.END]]
	var bank: int = palette.alloc_sprite(int(template["palette_tag"])) & 15
	palette.load(mons.palette_bytes(battler), Gen3Palette.OBJ_OFFSET + bank * 16)
	return stage.create_sprite(template, mons.picture_sheet(row, back), bank, x, y + mons.picture_y(battler, back), subpriority & 0xFF)


func _x_scale(scale: int) -> int: # `ShouldRotScaleSpeciesBeFlipped`.
	return s16(-scale if is_contest() and sprites[get_anim_battler_sprite_id(ANIM_ATTACKER)].data[2] != Gen3BattleMons.UNOWN else scale)


func set_sprite_rot_scale(id: int, x_scale: int, y_scale: int, rotation: int) -> void:
	sprites[id].set_scale(_x_scale(x_scale), s16(y_scale), rotation & 0xFFFF)


func try_set_sprite_rot_scale(sprite: Gen3BattleSprite, recenter: bool, x_scale: int, y_scale: int, rotation: int) -> void:
	if sprite.affine_mode & 1 == 0:
		return
	sprite.affine.paused = true
	if recenter:
		sprite.center_to_corner()
	sprite.set_scale(_x_scale(x_scale), s16(y_scale), rotation & 0xFFFF)


func reset_sprite_rot_scale_preserve_affine(sprite: Gen3BattleSprite) -> void:
	try_set_sprite_rot_scale(sprite, true, 256, 256, 0)
	sprite.affine.paused = false
	sprite.center_to_corner()


func prepare_battler_sprite_for_rot_scale(id: int, blend: int) -> void:
	var sprite: Gen3BattleSprite = sprites[id]
	if is_contest() or mons.is_visible(sprite.data[0]):
		sprite.invisible = false
	sprite.blend = blend
	sprite.affine.paused = true
	sprite.affine_mode = ST_OAM_AFFINE_DOUBLE
	sprite.center_to_corner()


func reset_sprite_rot_scale(id: int) -> void:
	set_sprite_rot_scale(id, 256, 256, 0)
	sprites[id].affine_mode = ST_OAM_AFFINE_NORMAL
	sprites[id].blend = ST_OAM_OBJ_NORMAL
	sprites[id].affine.paused = false
	sprites[id].center_to_corner()


func set_battler_sprite_y_offset_from_rotation(id: int) -> void:
	sprites[id].y2 = absi(sprites[id].matrix.z) >> 3


func set_battler_sprite_y_offset_from_y_scale(id: int) -> void:
	set_battler_sprite_y_offset_from_other_y_scale(id, id)


func set_battler_sprite_y_offset_from_other_y_scale(id: int, other: int) -> void:
	var height: int = PIC - _y_delta_of(other) * 2
	var divisor: int = sprites[id].matrix.w
	var scaled: int = mini((height << 8) / divisor if divisor != 0 else 0, PIC * 2)
	sprites[id].y2 = (height - scaled) / 2


func _y_delta_of(id: int) -> int: # `GetBattlerYDeltaFromSpriteId`: Castform's front pictures count their elevation.
	var battler: int = vm.battler_sprites.find(id)
	if battler < 0 or battler >= mons.count():
		return PIC
	if is_contest():
		return mons.picture_y(Gen3BattleMons.STAR, true)
	if mons.species(battler) == CASTFORM and battler & 1 == 1:
		return mons.elevation(battler)
	return mons.y_delta(battler)


func prepare_affine_anim_in_task_data(task: Gen3BattleTask, id: int, commands: Variant) -> void:
	for index: int in [7, 8, 9, 12]:
		task.data[index] = 0
	task.data[15] = id
	task.data[10] = 256
	task.data[11] = 256
	task.links[13] = commands
	prepare_battler_sprite_for_rot_scale(id, ST_OAM_OBJ_NORMAL)


func run_affine_anim_from_task_data(task: Gen3BattleTask) -> bool: # False once the commands are through.
	var commands: Array = task.links.get(13, [])
	var row: Array = commands[task.data[7]] if task.data[7] < commands.size() else [Gen3AffineAnim.END, 0]
	match int(row[0]):
		Gen3AffineAnim.JUMP:
			task.data[7] = int(row[1])
		Gen3AffineAnim.LOOP:
			_loop_affine(task, commands, int(row[1]))
		Gen3AffineAnim.END:
			sprites[task.data[15]].y2 = 0
			reset_sprite_rot_scale(task.data[15])
			return false
		_:
			if int(row[3]) == 0:
				for channel: int in 3:
					task.data[10 + channel] = int(row[channel])
				task.data[7] += 1
				row = commands[task.data[7]]
			for channel: int in 3:
				task.data[10 + channel] += int(row[channel])
			set_sprite_rot_scale(task.data[15], task.data[10], task.data[11], task.data[12])
			set_battler_sprite_y_offset_from_y_scale(task.data[15])
			task.data[8] += 1
			if task.data[8] >= int(row[3]) if row.size() > 3 else true:
				task.data[8] = 0
				task.data[7] += 1
	return true


static func _loop_affine(task: Gen3BattleTask, commands: Array, count: int) -> void:
	if count != 0:
		if task.data[9] != 0:
			task.data[9] -= 1
			if task.data[9] == 0:
				task.data[7] += 1
				return
		else:
			task.data[9] = count
		while task.data[7] > 0:
			task.data[7] -= 1
			if int(commands[task.data[7]][0]) == Gen3AffineAnim.LOOP:
				task.data[7] += 1
				return
		return
	task.data[7] += 1


func get_battle_anim_bg1_data() -> Vector3i: # Background, first tile and palette bank.
	return Vector3i(1, 0, 14) if is_contest() else Vector3i(1, 0x200, 8)


func get_battle_anim_bg_data(bg: int) -> Vector3i:
	return get_battle_anim_bg1_data() if bg == 1 or is_contest() else Vector3i(2, 0x300, 9)


func get_bg_data_for_transform(_battler: int) -> Vector3i:
	return get_battle_anim_bg_data(mons.bg_rank(vm.attacker))


func load_bg_tiles(bg: int, tiles: PackedByteArray, _size: int = 0, _first: int = 0) -> void: # `LoadBgTiles`.
	anim_load_compressed_bg_gfx(bg, tiles)


func change_species(attacker: int, target: int, kind: int) -> void: # `HandleSpeciesGfxDataChange`.
	if kind == UNVEIL:
		mons.unveil(attacker)
	elif kind != 0:
		mons.change_form(attacker, vm.argument)
	else:
		mons.change_species(attacker, target)


func load_battle_mon_gfx_and_animate(battler: int, mon: bool, _sprite: int = 0) -> void: # `LoadBattleMonGfxAndAnimate`: the Pokémon, or its doll.
	mons.set_substitute(battler, not mon)


func trainer_throw_object(sprite: Gen3BattleSprite) -> void: # `SpriteCB_TrainerThrowObject`.
	sprite.start_anim(1)
	sprite.callback = _wait_for_throw


func _wait_for_throw(sprite: Gen3BattleSprite) -> void:
	if sprite.anim.ended:
		sprite.callback = Callable()


func anim_load_compressed_bg_gfx(bg: int, tiles: PackedByteArray, _first: int = 0) -> void:
	layers[bg].mon = {}
	layers[bg].tiles = tiles
	layers[bg].changed()


func anim_load_compressed_bg_tilemap_handle_contest(target: Vector3i, map: PackedByteArray, _large: bool = false) -> void:
	var out: PackedByteArray = map.duplicate()
	for at: int in range(0, out.size() - 1, 2):
		out.encode_u16(at, out.decode_u16(at) & 0xFFF | target.z << 12)
	layers[target.x].mon = {}
	layers[target.x].map = out
	layers[target.x].base = 0
	layers[target.x].changed()


func clear_battle_anim_bg(bg: int) -> void: # A contest has one background for its animations.
	var layer: Gen3BattleLayer = layers[get_battle_anim_bg_data(bg).x]
	layer.mon = {}
	layer.clear()


func reset_battle_anim_bg(second: bool) -> void:
	var bg: int = 2 if second and not is_contest() else 1
	clear_battle_anim_bg(bg)
	layers[bg].x = 0
	layers[bg].y = 0


func move_battler_sprite_to_bg(battler: int, second: bool, hide: bool) -> void:
	var bg: int = 2 if second else 1
	var sprite: Gen3BattleSprite = sprites[vm.battler_sprites[battler]]
	clear_battle_anim_bg(bg)
	layers[bg].priority = 2
	layers[bg].size = LAYER_SIZES[1]
	layers[bg].visible = true
	layers[bg].x = -(sprite.x + sprite.x2) + 32 - int(mons.mirrored())
	layers[bg].y = -(sprite.y + sprite.y2) + 32
	var bank: int = get_battle_anim_bg_data(bg).z
	copy_palette(Gen3Palette.OBJ_OFFSET + battler * 16, bank * 16, 16)
	layers[bg].mon = {"sheet": sprite.sheet, "tile": sprite.tile, "bank": bank, "flip": mons.mirrored()}
	if hide:
		sprite.invisible = true


func open_mask(eva: int, evb: int, priority: int) -> void: # Background 1, seen only through the OBJ window.
	stage.win_h[0] = 0
	stage.win_v[0] = 0
	set_reg(WININ, 0x3F3F)
	set_reg(WINOUT, 0x3F3D)
	set_reg_bits(DISPCNT, 0x8000)
	set_reg(BLDCNT, 0x3F42)
	stage.set_alpha(eva, evb)
	set_anim_bg_attribute(1, BG_ANIM_PRIORITY, priority)
	set_anim_bg_attribute(1, BG_ANIM_SCREEN_SIZE, 0)


func close_mask() -> void:
	reset_battle_anim_bg(false)
	stage.win_h[0] = 0
	stage.win_v[0] = 0
	set_reg(WININ, 0x3F3F)
	set_reg(WINOUT, 0x3F3F)
	clear_reg_bits(DISPCNT, 0x8000)
	set_reg(BLDCNT, 0)
	set_reg(BLDALPHA, 0)


func raise_partner(battler: int) -> bool: # The partner on the same background steps in front of the mask.
	if not is_double_battle() or battler != 3 and battler != 0 or not is_battler_sprite_visible(battler ^ 2):
		return false
	sprites[vm.battler_sprites[battler ^ 2]].priority -= 1
	set_anim_bg_attribute(1, BG_ANIM_PRIORITY, 1)
	return true


func invert_pltt_buffer(selected: int) -> void: # `InvertPlttBuffer`.
	for index: int in 512:
		if selected >> (index >> 4) & 1 != 0:
			palette.set_faded(index, ~palette.faded_color(index) & 0x7FFF)


func update_anim_bg3_screen_size(_large: bool) -> void: # Every imported background wraps at its own size.
	pass


func get_battle_bg_palette_num() -> int:
	return CONTEST_BANK if is_contest() else BACKDROP_BANK


func battle_anim_adjust_panning(pan: int) -> int:
	var foe: bool = vm.attacker & 1 != 0
	if is_contest():
		pan = pan if vm.attacker == vm.target and pan == SOUND_PAN_TARGET else -pan
	elif mons.views[vm.attacker].status_anim_active:
		pan = SOUND_PAN_TARGET if foe else SOUND_PAN_ATTACKER
	elif not foe:
		if vm.target & 1 == 0:
			pan = SOUND_PAN_ATTACKER if pan == SOUND_PAN_TARGET else (pan if pan == SOUND_PAN_ATTACKER else -pan)
	elif vm.target & 1 != 0:
		pan = SOUND_PAN_TARGET if pan == SOUND_PAN_ATTACKER else pan
	else:
		pan = -pan
	return clampi(s16(pan), SOUND_PAN_ATTACKER, SOUND_PAN_TARGET)


func battle_anim_adjust_panning2(pan: int) -> int:
	if mons.views[vm.attacker].status_anim_active:
		return SOUND_PAN_TARGET if vm.attacker & 1 != 0 else SOUND_PAN_ATTACKER
	return -pan if vm.attacker & 1 != 0 else pan


func keep_pan_in_range(pan: int, _old: int = 0) -> int:
	return clampi(s16(pan), SOUND_PAN_ATTACKER, SOUND_PAN_TARGET)


func calculate_pan_increment(from: int, to: int, step: int) -> int:
	return absi(step) * signi(to - from)
