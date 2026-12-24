class_name Gen3BattleMons
extends RefCounted # The battlers on the field: `battle_anim_mons.c`'s coordinates and `battle_gfx_sfx_util.c`'s sprite loading.

enum {COORD_X, COORD_Y, COORD_X_2, COORD_Y_PIC_OFFSET, COORD_Y_PIC_OFFSET_DEFAULT}
enum {COORD_ATTR_HEIGHT, COORD_ATTR_WIDTH, COORD_ATTR_TOP, COORD_ATTR_BOTTOM, COORD_ATTR_LEFT, COORD_ATTR_RIGHT, COORD_ATTR_RAW_BOTTOM}

const NONE: int = 0xFF # `SPRITE_NONE`.
const BATTLERS: int = 4
const MON := {"shape": 0, "size": 3, "priority": 2, "affine_mode": 1}
const SHADOW := {"shape": 1, "size": 1, "priority": 3}
const SUBPRIORITIES: Array[int] = [30, 40, 20, 50]
const STAR: int = 3 # A contest's attacker, alone on show from behind, and where its moves aim.
const RIVAL: int = 2
const FLIPPED: Array = [[-0x100, 0x100, 0, 0], [Gen3AffineAnim.END, 0]] # `sAffineAnim_Battler_Flipped`.
const SHADOW_SUBPRIORITY: int = 0xC8
const FRAME_TILES: int = 64
const CASTFORM: int = 385
const UNOWN: int = 201
const LAST_SPECIES: int = 412
const TRANSFORM_BLEND: int = 6

var views: Array[Gen3BattlerView] = []
var double: bool = false
var contest: bool = false
var data: GameData
var stage: Gen3BattleStage
var assets: Gen3Assets
var shadow_bank: int = 0
var hides_shadows: Callable = func() -> bool: return false # `gAnimScriptActive`.
var _shadow_sheet: Gen3TileSheet
var _affine: Array = []


func _init(game_data: GameData, battle_stage: Gen3BattleStage, doubles: bool) -> void:
	data = game_data
	stage = battle_stage
	double = doubles
	assets = data.gen3_assets(&"battle_ui")
	_shadow_sheet = Gen3TileSheet.of_tiles(assets.bytes("shadow"))
	_affine = [bytes_to_var(assets.bytes("player_affine")), bytes_to_var(assets.bytes("opponent_affine"))]
	for battler: int in BATTLERS:
		views.append(Gen3BattlerView.new())
		views[battler].battler = battler


func count() -> int:
	return 4 if double or contest else 2


func from_behind(battler: int) -> bool:
	return contest or side(battler) == 0


func subject(battler: int) -> int: # Whose shape a place has: in a contest the target's, once a move copies it, or the attacker's.
	if not contest:
		return battler
	return STAR if views[RIVAL].mon.is_empty() else RIVAL


func mirrored() -> bool: # A contest shows every back but Unown's the other way round.
	return contest and species(STAR) != UNOWN


static func side(battler: int) -> int:
	return battler & 1


func sprite(battler: int) -> Gen3BattleSprite:
	return stage.sprites[views[battler].sprite]


func species(battler: int) -> int: # The one on show.
	var view: Gen3BattlerView = views[battler]
	return view.transform_species if view.transform_species != 0 else data.gen3_species_id(int(view.mon.get("species", 0)))


func personality(battler: int) -> int:
	var view: Gen3BattlerView = views[battler]
	return view.transform_personality if view.transform_species != 0 else int(view.mon.get("personality", 0))


func is_present(battler: int) -> bool: # `IsBattlerSpritePresent`.
	if contest:
		return battler == STAR or battler == RIVAL
	return battler >= 0 and battler < count() and views[battler].present and int(views[battler].mon.get("hp", 0)) != 0


func is_visible(battler: int) -> bool: # `IsBattlerSpriteVisible`.
	if contest:
		return battler == STAR
	return is_present(battler) and (not views[battler].invisible or not sprite(battler).invisible)


func subpriority(battler: int) -> int:
	if contest:
		return 30 if battler == STAR else 40
	return SUBPRIORITIES[battler]


func bg_rank(battler: int) -> int: # `GetBattlerSpriteBGPriorityRank`: the background a battler is copied to.
	return 2 if not contest and (battler == 0 or battler == 3) else 1


func _row(battler: int) -> Vector3i: # The picture's width, height and `y_offset`.
	var shown: int = subject(battler)
	var number: int = species(shown)
	var run: String = "back_coords" if from_behind(battler) else "front_coords"
	if number == Gen3Layout.UNOWN_SPECIES:
		var letter: int = Gen3Mon.unown_letter(personality(shown))
		number = number if letter == 0 else Gen3Layout.UNOWN_B + letter - 1
	elif number == CASTFORM and (contest or side(battler) == 1):
		run = "castform_coords"
		number = views[battler].form
	var bytes: PackedByteArray = assets.bytes(run)
	var at: int = number * 4 if number * 4 + 1 < bytes.size() else 0
	return Vector3i((bytes[at] >> 4) * 8, (bytes[at] & 15) * 8, bytes[at + 1])


func y_delta(battler: int) -> int: # `GetBattlerYDelta`; Castform's back sprites sit where its first four rows of `sCastformBackSpriteYCoords` say.
	if species(subject(battler)) == CASTFORM and from_behind(battler):
		return assets.bytes("castform_elevations")[4 + views[battler].form]
	return _row(battler).z


func elevation(battler: int) -> int:
	if from_behind(battler):
		return 0
	var number: int = species(battler)
	if number == CASTFORM:
		return assets.bytes("castform_elevations")[views[battler].form]
	var bytes: PackedByteArray = assets.bytes("elevations")
	return bytes[number if number < bytes.size() else 0]


func base(battler: int) -> Vector2i: # `sBattlerCoords`.
	var bytes: PackedByteArray = assets.bytes("battler_coords")
	var at: int = (4 * int(double) + battler) * 4
	return Vector2i(bytes[at], bytes[at + 1])


func coord(battler: int, kind: int) -> int: # `GetBattlerSpriteCoord`.
	if contest and battler == RIVAL and kind == COORD_Y_PIC_OFFSET:
		kind = COORD_Y
	match kind:
		COORD_X, COORD_X_2: return base(battler).x
		COORD_Y: return base(battler).y
	return final_y(battler, kind == COORD_Y_PIC_OFFSET)


func final_y(battler: int, shifted: bool) -> int: # `GetBattlerSpriteFinal_Y`.
	var y: int = (y_delta(battler) - elevation(battler) + base(battler).y) & 0xFF
	if not shifted:
		return y
	return mini((y + 8) & 0xFF if side(battler) == 0 else y, 104)


func coord_attr(battler: int, attribute: int) -> int: # `GetBattlerSpriteCoordAttr`.
	var row: Vector3i = _row(battler)
	match attribute:
		COORD_ATTR_HEIGHT: return row.y
		COORD_ATTR_WIDTH: return row.x
		COORD_ATTR_LEFT: return coord(battler, COORD_X_2) - row.x / 2
		COORD_ATTR_RIGHT: return coord(battler, COORD_X_2) + row.x / 2
		COORD_ATTR_TOP: return coord(battler, COORD_Y_PIC_OFFSET) - row.y / 2
		COORD_ATTR_BOTTOM: return coord(battler, COORD_Y_PIC_OFFSET) + row.y / 2
		COORD_ATTR_RAW_BOTTOM: return coord(battler, COORD_Y) + 31 - row.z
	return 0


func default_y(battler: int) -> int: # `GetBattlerSpriteDefault_Y`, or the doll's.
	if is_veiled(battler): # `GetGhostSpriteDefault_Y`.
		return coord(battler, COORD_Y)
	if views[battler].substitute_sprite:
		return coord(battler, COORD_Y) + (17 if side(battler) == 0 else 16)
	return coord(battler, COORD_Y_PIC_OFFSET_DEFAULT)


func aim(rival: Dictionary) -> void: # `SetBattleTargetSpritePosition`, over an unseen sprite; [param rival] is whom Transform or Role Play copies.
	var view: Gen3BattlerView = views[RIVAL]
	view.mon = rival
	if view.sprite >= Gen3BattleStage.MAX_SPRITES:
		view.sprite = stage.create_sprite(MON, sprite(STAR).sheet, RIVAL, 0, 0, subpriority(RIVAL))
	var out: Gen3BattleSprite = sprite(RIVAL)
	out.data[0] = RIVAL
	out.x2 = 0
	out.y2 = 0
	out.x = coord(RIVAL, COORD_X)
	out.y = coord(RIVAL, COORD_Y)
	out.invisible = true


func is_veiled(battler: int) -> bool: # The Pokémon Tower's, until the Silph Scope names it.
	return bool(views[battler].mon.get("veiled", false))


func unveil(battler: int) -> void: # `HandleSpeciesGfxDataChange`: 255.
	var view: Gen3BattlerView = views[battler]
	view.mon["veiled"] = false
	view.mon["nickname"] = String(data.species(int(view.mon["species"]))["name"])
	load_sprite(battler)
	if view.healthbox != null:
		view.healthbox.draw(view.mon)


func y_with_elevation(battler: int) -> int:
	return coord(battler, COORD_Y) - elevation(battler)


func enter(battler: int, mon: Dictionary) -> Gen3BattleSprite: # A fresh sprite for a battler, invisible until its entrance shows it.
	leave(battler)
	var view: Gen3BattlerView = views[battler]
	view.mon = mon
	view.present = true
	view.leave()
	var transformed: int = int(mon.get("transformed", 0))
	if transformed != 0:
		view.transform_species = data.gen3_species_id(transformed)
		view.transform_personality = int(mon.get("personality", 0))
	view.sprite = stage.create_sprite(MON, null, battler, coord(battler, COORD_X_2), 0, subpriority(battler))
	var out: Gen3BattleSprite = sprite(battler)
	out.data[0] = battler
	out.data[2] = species(battler)
	out.affine.anims = affine_table(side(battler), species(battler))
	load_sprite(battler)
	out.invisible = true
	if not from_behind(battler):
		view.shadow_sprite = stage.create_sprite(SHADOW, _shadow_sheet, shadow_bank, out.x, coord(battler, COORD_Y) + 29, SHADOW_SUBPRIORITY)
		stage.sprites[view.shadow_sprite].invisible = true
	return out


func leave(battler: int) -> void:
	var view: Gen3BattlerView = views[battler]
	for id: int in [view.sprite, view.shadow_sprite]:
		if id < Gen3BattleStage.MAX_SPRITES:
			stage.destroy_sprite(stage.sprites[id])
	view.sprite = Gen3BattleStage.MAX_SPRITES
	view.shadow_sprite = Gen3BattleStage.MAX_SPRITES
	view.present = false


func load_sprite(battler: int) -> void: # `LoadBattleMonGfxAndAnimate`: the Pokémon, or its doll.
	var view: Gen3BattlerView = views[battler]
	var shown: Gen3BattleSprite = sprite(battler)
	if view.substitute_sprite:
		shown.sheet = Gen3TileSheet.of_tiles(assets.bytes("substitute_back" if from_behind(battler) else "substitute_front"))
		stage.palette.load(assets.bytes("substitute_palette"), Gen3Palette.OBJ_OFFSET + battler * 16)
		shown.anim.anims = [[0 | 1 << 16, Gen3SpriteAnim.END]]
	else:
		shown.sheet = sheet(battler)
		_load_palette(battler)
		shown.anim.anims = _anims(battler)
	shown.start_anim(view.form if not view.substitute_sprite and species(battler) == CASTFORM else 0)
	shown.y = default_y(battler)


func row_of(battler: int) -> Dictionary: # A `Gen3Mon` row of what is on show.
	return {"species": data.gen3_species_number(species(battler)), "personality": personality(battler), "ot_id": int(views[battler].mon.get("ot_id", 0)), "egg": false}


func frames(battler: int) -> int:
	if is_veiled(battler):
		return 1
	var pictures: Variant = data.species(data.gen3_species_number(species(battler))).get("pic_frames", {})
	return maxi(int((pictures as Dictionary).get("back" if from_behind(battler) else "front", 1)), 1) if pictures is Dictionary else 1


func affine_table(of_side: int, number: int = 0) -> Array: # `gAffineAnims_BattleSpriteContest` is the opponents', its first row turned round.
	if not contest or number == UNOWN:
		return _affine[1 if contest else of_side]
	return [FLIPPED] + (_affine[1] as Array).slice(1)


func picture_y(battler: int, back: bool) -> int: # The `y_offset` of what is on show, whichever side it is drawn from.
	var bytes: PackedByteArray = assets.bytes("back_coords" if back else "front_coords")
	var at: int = species(battler) * 4 + 1
	return bytes[at] if at < bytes.size() else 0


func sheet(battler: int) -> Gen3TileSheet:
	if is_veiled(battler): # `DecompressGhostFrontPic`.
		return Gen3TileSheet.of_tiles(assets.bytes("ghost_front"))
	return picture_sheet(row_of(battler), from_behind(battler), frames(battler))


func picture_sheet(row: Dictionary, back: bool, frame_count: int = 1) -> Gen3TileSheet:
	var pixels := PackedByteArray()
	for frame: int in frame_count:
		pixels.append_array(Gen3Pictures.pixels(data, row, back, frame))
	return Gen3TileSheet.of_pixels(pixels, Gen3Pictures.SIDE)


func _anims(battler: int) -> Array:
	var out: Array = []
	for frame: int in frames(battler):
		out.append([frame * FRAME_TILES | 1 << 16, Gen3SpriteAnim.END])
	if enters_moving(battler):
		out = [out[0], _front_anim(species(battler))]
	return out


func enters_moving(battler: int) -> bool: # Emerald's front pictures have a second sequence to come in with.
	return not from_behind(battler) and species(battler) != CASTFORM and assets.has("front_anims")


func _front_anim(number: int) -> Array: # `sAnims_*`'s second sequence, its frames counted in tiles.
	var all: Array = bytes_to_var(assets.bytes("front_anims"))
	var row: Array = all[number] if number < all.size() else []
	if row.is_empty():
		return [1 << 16, Gen3SpriteAnim.END]
	var out: Array = []
	for word: int in row[0]:
		out.append(word if word & 0xFFFF >= Gen3SpriteAnim.LOOP else word & ~0xFFFF | (word & 0xFFFF) * FRAME_TILES)
	return out


func palette_bytes(battler: int) -> PackedByteArray:
	if is_veiled(battler):
		return assets.bytes("ghost_palette").slice(0, 32)
	var bytes: PackedByteArray = Gen3Pictures.palette(data, _palette_row(battler))
	return bytes.slice(views[battler].form * 32, views[battler].form * 32 + 32) if species(battler) == CASTFORM else bytes.slice(0, 32)


func _palette_row(battler: int) -> Dictionary: # A transformed Pokémon keeps its own shininess.
	var row: Dictionary = row_of(battler)
	row["personality"] = int(views[battler].mon.get("personality", 0))
	return row


func _load_palette(battler: int) -> void:
	var at: int = Gen3Palette.OBJ_OFFSET + battler * 16
	stage.palette.load(palette_bytes(battler), at)
	if views[battler].transform_species != 0:
		stage.palette.blend(at, 16, TRANSFORM_BLEND, 0x7FFF)
		stage.palette.load(stage.palette.bank_bytes(16 + battler), at)


func change_species(attacker: int, target: int, number: int = 0, picture_personality: int = 0) -> void: # `HandleSpeciesGfxDataChange`: Transform.
	var view: Gen3BattlerView = views[attacker]
	view.transform_species = number if number != 0 else species(target)
	view.transform_personality = picture_personality if number != 0 else personality(target)
	view.form = views[target].form if number == 0 else 0
	load_sprite(attacker)
	if contest:
		sprite(attacker).affine.anims = affine_table(1, view.transform_species)
		sprite(attacker).start_affine(0)


func change_form(battler: int, form: int) -> void:
	views[battler].form = form
	load_sprite(battler)


func set_substitute(battler: int, shown: bool) -> void:
	views[battler].substitute_sprite = shown
	load_sprite(battler)


func update_shadows() -> void: # `SpriteCB_EnemyShadow`.
	for battler: int in [1, 3]:
		var view: Gen3BattlerView = views[battler]
		if view.shadow_sprite >= Gen3BattleStage.MAX_SPRITES:
			continue
		var shadow: Gen3BattleSprite = stage.sprites[view.shadow_sprite]
		var owner: Gen3BattleSprite = sprite(battler)
		shadow.x = owner.x
		shadow.x2 = owner.x2
		shadow.invisible = elevation(battler) == 0 or is_veiled(battler) or owner.invisible or view.behind_substitute or bool(hides_shadows.call()) or not is_present(battler)
