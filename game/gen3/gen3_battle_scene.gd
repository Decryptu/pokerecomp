class_name Gen3BattleScene
extends RefCounted # One battle's picture: [Gen3BattleStage] with its background, battlers, trainers, healthboxes and text box, and the sprites both the screen and the animations move.

const HEALTHBOX_TAG: int = 0xD6FF
const HEALTHBAR_TAG: int = 0xD704
const SHADOW_TAG: int = HEALTHBOX_TAG
const TERRAIN_BANK: int = 2
const TRAINER_BACK := {"shape": 0, "size": 3, "priority": 2, "affine_mode": 1}
const TRAINER_FRONT := {"shape": 0, "size": 3, "priority": 2}
const TRAINER_TAG: int = 0x7100
const WALLY_TUTORIAL: int = 0x200
const TWO_OPPONENTS: int = 0x8000
const INGAME_PARTNER: int = 0x400000
const DOUBLE: int = 1
const SAFARI: int = 0x80
const TUTOR_BACKS: Dictionary = {&"emerald": 6, &"firered": 5, &"ruby": 2}
const STEVEN_BACK: int = 7
const PLAYER_FRONT: int = 71 # `TRAINER_PIC_BRENDAN`, then May's.
const PARTNER_DROP: int = 48
const POKEDUDE: int = 0x100000000
const POKEDUDE_BACK: int = 4
const SLIDE_X: int = 115 # `StartHealthboxSlideIn`.
const SLIDE_SPEED: int = 5
const SLIDE_DELAY: int = 20
const PLAIN_GROUND: int = 256
const CAUGHT_AT := Vector2i(88, 48)
const CAUGHT_AT_KANTO := Vector2i(88, 32)

var data: GameData
var engine: StringName
var setup: Dictionary
var flags: int
var stage := Gen3BattleStage.new()
var assets: Gen3Assets
var mons: Gen3BattleMons
var box: Gen3BattleBox
var backdrop: Dictionary = {}
var trainers: Dictionary = {} # Sprite numbers by `Vector2i(side, index)`.
var banks := Vector2i.ZERO
var sliding: bool = false # `gIntroSlideFlags & 1`.
var sounds: Array[Dictionary] = []
var vm: Gen3AnimVm
var _slides: Array = [] # `[healthbox, speed, delay]` rows on their way in.
var _bounces: Dictionary = {}
var _caught: Array = [] # The row [method show_caught] stands in front.


func _init(game_data: GameData, battle_setup: Dictionary) -> void:
	data = game_data
	setup = battle_setup
	engine = Gen3FieldInput.ENGINES.get(data.id, &"emerald")
	flags = int(setup.get("flags", 0))
	assets = data.gen3_assets(&"battle_ui")
	mons = Gen3BattleMons.new(data, stage, flags & DOUBLE != 0)
	_furnish()
	load_backdrop()
	vm = Gen3AnimVm.new(self)
	vm.random = setup.get("random", vm.random)
	mons.hides_shadows = func() -> bool: return vm.active


func _furnish() -> void: # The text box, the healthboxes' palettes and the place.
	box = Gen3BattleBox.new(data, engine, int((setup.get("options", {}) as Dictionary).get("frame", 0)))
	banks = Vector2i(sprite_palette(HEALTHBOX_TAG, assets.bytes("healthbox_palette")), sprite_palette(HEALTHBAR_TAG, assets.bytes("healthbar_palette")))
	mons.shadow_bank = banks.x
	backdrop = Gen3BattleBackdrop.pick(engine, setup, int(data.trainer(int(setup.get("trainer_a", 0))).get("class", -1)), data.id == RomRegistry.SAPPHIRE)


func close() -> void: # Breaks the callbacks' reference cycles.
	for sprite: Gen3BattleSprite in stage.sprites:
		sprite.callback = Callable()
		sprite.links = {}
	for task: Gen3BattleTask in stage.tasks:
		task.active = false
		task.run = Callable()
		task.follow_up = Callable()
		task.links = {}
	mons.hides_shadows = func() -> bool: return false
	vm.close()


func sound(number: int, pan: int = 0) -> void: # [param number] in Emerald's `songs.h`; FireRed dropped six effects before SE_EXP and SE_CARD.
	raw_sound(number if engine != &"firered" or number < 31 or number > 247 else number - (6 if number < 54 else 7), pan)


func raw_sound(number: int, pan: int = 0) -> void:
	sounds.append({"kind": "sound", "id": number, "pan": pan})


func cry(species: int, mode: int = 0, pan: int = 0) -> void: # [param species] as the cartridge numbers it.
	sounds.append({"kind": "cry", "species": data.gen3_species_number(species), "mode": mode, "pan": pan})


func sprite_palette(tag: int, bytes: PackedByteArray) -> int: # `LoadSpritePalette`: the bank it is in.
	var bank: int = stage.palette.sprite_index(tag)
	if bank == 0xFF:
		bank = stage.palette.alloc_sprite(tag)
		if bank != 0xFF:
			stage.palette.load(bytes, Gen3Palette.OBJ_OFFSET + bank * 16)
	return bank & 15


func load_backdrop() -> void: # `DrawMainBattleBackground`.
	var layer: Gen3BattleLayer = stage.layers[3]
	layer.fill(assets.bytes(backdrop["tiles"]), assets.bytes(backdrop["map"]), Vector2i(64, 32))
	layer.visible = true
	stage.palette.load(assets.bytes(backdrop["palette"]).slice(0, 96), TERRAIN_BANK * 16)


func load_entry() -> void: # `DrawBattleEntryBackground`.
	var layer: Gen3BattleLayer = stage.layers[1]
	layer.fill(assets.bytes(backdrop["entry"] + "_tiles"), assets.bytes(backdrop["entry"] + "_map"), Vector2i(32, 64))
	layer.priority = 0
	layer.visible = true


func clear_entry() -> void:
	stage.layers[1].clear()
	stage.layers[1].priority = 1
	for bg: int in [1, 2]:
		stage.layers[bg].x = 0
		stage.layers[bg].y = 0


func is_double() -> bool:
	return mons.double


func add_healthbox(battler: int) -> Gen3Healthbox:
	var view: Gen3BattlerView = mons.views[battler]
	if view.healthbox != null:
		view.healthbox.destroy()
	view.healthbox = Gen3Healthbox.new(stage, assets, box.font, engine, battler, is_double(), banks, flags & SAFARI != 0 and battler == 0)
	return view.healthbox


func toggle_numbers() -> void: # `SwapHpBarsWithHpText`, which singles have no use for.
	for view: Gen3BattlerView in mons.views:
		if is_double() and view.healthbox != null and view.battler & 1 == 0:
			view.healthbox.toggle_numbers()


func slide_healthbox(battler: int) -> void: # `StartHealthboxSlideIn`.
	var healthbox: Gen3Healthbox = mons.views[battler].healthbox
	var way: int = 1 if battler & 1 == 0 else -1
	healthbox.main.x2 = SLIDE_X * way
	healthbox.main.y2 = 0
	healthbox.set_shown(true)
	_slides.append([healthbox, -SLIDE_SPEED * way, SLIDE_DELAY if battler == 2 else 0])


func healthboxes_sliding() -> bool:
	return not _slides.is_empty()


func bounce(battler: int, what: StringName, delta: int, amplitude: int) -> void: # `DoBounceEffect` on the `box` or the `mon`.
	var key: Array = [battler, what]
	if not _bounces.has(key):
		_bounces[key] = [128 if what == &"box" else 192, delta, amplitude]


func end_bounce(battler: int, what: StringName) -> void:
	if _bounces.erase([battler, what]):
		var sprite: Gen3BattleSprite = _bouncer(battler, what)
		sprite.x2 = 0
		sprite.y2 = 0


func _bouncer(battler: int, what: StringName) -> Gen3BattleSprite:
	return mons.views[battler].healthbox.main if what == &"box" else mons.sprite(battler)


func frame() -> void: # `BattleMainCB2`.
	vm.frame()
	for key: Array in _bounces:
		var row: Array = _bounces[key]
		_bouncer(key[0], key[1]).y2 = (int(row[2]) * Gen3Trig.SINE[row[0]] >> 8) + int(row[2])
		row[0] = (int(row[0]) + int(row[1])) & 0xFF
	_step_slides()
	stage.animate_sprites()
	mons.update_shadows()
	for view: Gen3BattlerView in mons.views:
		if view.healthbox != null:
			view.healthbox.place()
	stage.palette.update_fade()
	vm.hardware_fade.step()
	stage.run_tasks()
	stage.palette.transfer()
	vm.blank()


func _step_slides() -> void: # `SpriteCB_HealthboxSlideIn`, the player's right one after a delay.
	for row: Array in _slides.duplicate():
		if int(row[2]) > 0:
			row[2] = int(row[2]) - 1
			continue
		var main: Gen3BattleSprite = (row[0] as Gen3Healthbox).main
		main.x2 += int(row[1])
		if main.x2 == 0:
			_slides.erase(row)


func show_caught(mon: Dictionary) -> void: # What `Cmd_displaydexinfo` comes back to: its page cleared every sprite, and the ground is that past the platforms.
	stage.layers[3].x = PLAIN_GROUND
	for sprite: Gen3BattleSprite in stage.sprites:
		sprite.invisible = true
	_caught = [[Gen3Pictures.mon(data, mon, false, 0), CAUGHT_AT if engine != &"firered" else CAUGHT_AT_KANTO]]


func picture() -> Image:
	stage.foreground = _caught + box.rows()
	return stage.picture()


func overlay_picture() -> Image: # [method picture] without the place and the shadows on it, for a mod that shows it another way: whole again while an attack brings a background of its own.
	stage.foreground = _caught + box.rows()
	if not on_own_ground():
		return stage.picture()
	var out: Array[int] = [3]
	if stage.layers[1].tiles == assets.bytes(backdrop["entry"] + "_tiles"):
		out.append(1)
	for view: Gen3BattlerView in mons.views:
		stage.sprites[view.shadow_sprite].invisible = true
	stage.picture(out)
	mons.update_shadows()
	return stage.image


func open_rows() -> Vector2i: # The first row of the screen the place shows in and the one past the last: a battle opens like a curtain.
	var out := Vector2i(Gen3BattleStage.SCREEN.size.y, 0)
	for area: Rect2i in stage.seen_areas(3):
		out = Vector2i(mini(out.x, area.position.y), maxi(out.y, area.end.y))
	return out


func standing() -> Array[Dictionary]: # Who is on the battle's ground now, for a mod that casts their shadows: each one's `picture`, its `corner` on the screen, and the point the `feet` are at, or over.
	var out: Array[Dictionary] = []
	for battler: int in mons.count():
		var sprite: Gen3BattleSprite = mons.sprite(battler)
		if mons.is_present(battler) and (not sprite.invisible or stage.layers.any(func(layer: Gen3BattleLayer) -> bool: return layer.mon.get("sheet") == sprite.sheet)):
			out.append(_stander(sprite, mons.base(battler).y))
	for key: Vector2i in trainers:
		if not stage.sprites[trainers[key]].invisible:
			out.append(_stander(stage.sprites[trainers[key]], mons.base(key.x).y))
	return out


func _stander(sprite: Gen3BattleSprite, middle: int) -> Dictionary:
	return {"picture": stage.sprite_image(sprite), "corner": stage.corner_of(sprite), "feet": Vector2i(sprite.position().x, middle + 32)}


func on_own_ground() -> bool: # Whether the battle's place is what stands behind it.
	return stage.layers[3].tiles == assets.bytes(backdrop["tiles"])


func _front_y(picture: int) -> int: # `gTrainerFrontPicCoords`, over every trainer who shares the picture.
	for number: int in data.trainer_count():
		var row: Dictionary = data.trainer(number)
		if int(row.get("picture", -1)) == picture:
			return (8 - int((row.get("pic_coordinates", {}) as Dictionary).get("size", 8))) * 4 + 40
	return 40


func opponent_trainer(index: int) -> Gen3BattleSprite: # `OpponentHandleDrawTrainerPic`'s sprite, at rest.
	var known: Dictionary = setup.get("opponent", {})
	var row: Dictionary = data.trainer(int(setup.get("trainer_b" if index == 1 else "trainer_a", 0))) if known.is_empty() else (known["second"] if index == 1 else known)
	var picture: int = int(row.get("picture", 0))
	var x: int = 176
	if flags & TWO_OPPONENTS != 0:
		x = 152 if index == 1 else 200
	return _trainer_front(Vector2i(1, index), picture, TRAINER_FRONT, Vector2i(x, _front_y(picture)), 1 + index * 2)


func _trainer_front(key: Vector2i, picture: int, template: Dictionary, at: Vector2i, battler: int) -> Gen3BattleSprite:
	var bank: int = sprite_palette(TRAINER_TAG + picture, Gen3Pictures.halfwords(data.gen3_trainer_palette(picture)))
	var sheet: Gen3TileSheet = Gen3TileSheet.of_pixels(Gen3Pictures.trainer_pixels(data, picture), Gen3Pictures.SIDE)
	return _trainer(key, template, sheet, bank, at, battler)


func player_back() -> int: # The row of `gTrainerBackPicTable`.
	if flags & POKEDUDE != 0:
		return POKEDUDE_BACK
	return int(TUTOR_BACKS[engine]) if flags & WALLY_TUTORIAL != 0 else int(setup.get("player_gender", 0)) & 1


func back_picture(index: int) -> int:
	return STEVEN_BACK if index == 1 else player_back()


func faces_player() -> bool: # A partner with no back picture, beside whom the player's front is drawn too.
	return (setup.get("partner", {}) as Dictionary).has("picture")


func player_trainer(index: int) -> Gen3BattleSprite: # `PlayerHandleDrawTrainerPic`'s, or the partner's beside.
	if faces_player():
		var front: int = int(setup["partner"]["picture"]) if index == 1 else PLAYER_FRONT + player_back()
		var risen: Gen3BattleSprite = _trainer_front(Vector2i(0, index), front, TRAINER_FRONT.merged({"h_flip": 1}), Vector2i(32 if index == 1 else 90, _front_y(front) + 40), index * 2)
		risen.y2 = PARTNER_DROP
		return risen
	var multi: bool = flags & INGAME_PARTNER != 0
	var picture: int = back_picture(index)
	var x: int = 80 if not multi else (90 if index == 1 else 32)
	var coords: PackedByteArray = assets.bytes("trainer_back_coords")
	var size: int = coords[picture * 4] & 15 if picture * 4 < coords.size() else 8
	var bank: int = index * 2
	stage.palette.load(assets.bytes("trainer_back_palette_%d" % picture), Gen3Palette.OBJ_OFFSET + bank * 16)
	var sheet: Gen3TileSheet = Gen3TileSheet.of_tiles(assets.bytes("trainer_back_%d" % picture))
	var out: Gen3BattleSprite = _trainer(Vector2i(0, index), TRAINER_BACK, sheet, bank, Vector2i(x, (8 - size) * 4 + 80), index * 2)
	out.anim.anims = _back_anims(picture)
	return out


func _back_anims(picture: int) -> Array:
	var out: Array = []
	for sequence: Array in bytes_to_var(assets.bytes("trainer_back_anims_%d" % picture)):
		out.append(sequence.map(func(word: int) -> int: return word if word & 0xFFFF >= Gen3SpriteAnim.LOOP else word & ~0xFFFF | (word & 0xFFFF) * Gen3BattleMons.FRAME_TILES))
	return out


func _trainer(key: Vector2i, template: Dictionary, sheet: Gen3TileSheet, bank: int, at: Vector2i, battler: int) -> Gen3BattleSprite:
	remove_trainer(key)
	trainers[key] = stage.create_sprite(template, sheet, bank, at.x, at.y, mons.subpriority(battler))
	return stage.sprites[trainers[key]]


func remove_trainer(key: Vector2i) -> void:
	if trainers.has(key):
		stage.destroy_sprite(stage.sprites[trainers[key]])
		trainers.erase(key)
