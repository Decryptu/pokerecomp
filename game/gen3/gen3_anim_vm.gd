class_name Gen3AnimVm
extends RefCounted # `battle_anim.c`'s state: the script on, whose move it is, and what the callbacks in the `gen3_anim_*` libraries ask of the battle.

const LIBRARY: String = "res://game/gen3/gen3_anim_%s.gd" # One script a topic of [Gen3AnimNames].
const SHAPES: Dictionary = { # How [method table] reads a run: the type and the columns of a row.
	"gParticlesColorBlendTable": ["u16", 6], "gMagicalLeafBlendColors": ["u16", 1], "gFacadeBlendColors": ["u16", 1], "sMusicNotePaletteTagsTable": ["u16", 1], "gBallOpenFadeColors": ["u16", 1],
	"gInclineMonCoordTable": ["s8", 2], "gSpeedDustPosTable": ["s8", 2], "sElectricChargingParticleCoordOffsets": ["s8", 2], "gTrickBagCoordinates": ["s8", 3], "sEruptionLaunchRockSpeeds": ["s16", 2],
	"sShakeDirsPattern0": ["s8", 1], "sShakeDirsPattern1": ["s8", 1], "gDoomDesireLightBeamCoordTable": ["s8", 1], "gMorningSunLightBeamCoordsTable": ["s8", 1], "sHailCoordData": ["hail", 1],
	"sCaptureStars": ["s8", 4],
}
const FIRST_TAG: int = 10000 # `ANIM_SPRITES_START`.
const CLOSED_BALLS: Array[int] = [6, 10, 11] # Dive, Luxury and Premier Balls bring their own open picture.
const OPEN_TILE: int = 8
const ARGUMENTS: int = 8
const CRY_FRAMES: int = 60 # No length is known for a cry or an effect here: what waits for one waits this long.
const EFFECT_FRAMES: int = 20
const ORPHAN_FRAMES: int = 16 # How long a sprite without its callback stays.
const PATIENCE: int = 1500 # Frames before a script is given up.
const EVENT_KEYS: Array[String] = ["turn", "power", "damage", "friendship", "weather", "argument", "rollout", "fury_cutter", "item", "chooser"]

var scene: Gen3BattleScene
var assets: Gen3Assets
var commands: Gen3AnimCommands
var scanlines: Gen3AnimScanlines
var hardware_fade: Gen3AnimFade
var random := Gen3Random.new()
var missing: Dictionary = {} # What no library holds, by its ROM offset: how often it was asked for.
var active: bool = false # `gAnimScriptActive`.
var attacker: int = 0: # A byte, as the target is: a script can be handed both in one number.
	set(value):
		attacker = value & 0xFF
var target: int = 1:
	set(value):
		target = value & 0xFF
var battler_attacker: int = 0
var battler_target: int = 1
var effect_battler: int = 1
var args := PackedInt32Array([0, 0, 0, 0, 0, 0, 0, 0])
var visual_tasks: int = 0
var sound_tasks: int = 0
var turn: int = 0
var power: int = 0
var damage: int = 0
var friendship: int = 0
var weather: int = 0
var argument: int = 0 # `animArg`.
var rollout: int = 1 # Turns Rollout or Ice Ball has gone on.
var fury_cutter: int = 0
var item: int = 0
var chooser: int = 0 # `gBattleCommunication[MULTISTRING_CHOOSER]`.
var flags: int = 0
var environment: int = 0
var custom_panning: int = 0
var intro_active: bool = false
var doing: bool = false # `gDoingBattleAnim`: a thrown ball has not settled.
var throw_case: int = 0
var wild_invisible: bool = false
var ball_subpixels: int = 0
var ball_particles: int = 0
var box_banks := Vector2i.ZERO
var backup: Dictionary = {}
var sheets: Dictionary = {} # `Gen3TileSheet` by tile tag.
var battlers: Array[Gen3BattlerView] = []
var battler_sprites: Array[int] = [0, 0, 0, 0]
var battler_species: Array[int] = [0, 0, 0, 0]
var cry_left: int = 0
var effect_left: int = 0
var _names: Dictionary = {}
var _game: int = 0
var _made: Dictionary = {}
var _templates: Dictionary = {}
var _template_names: Dictionary = {}
var _pictures: Dictionary = {}
var _tables: Dictionary = {}
var _age: int = 0
var _before: Dictionary = {} # The sprites and tasks a script found.


func _init(battle: Gen3BattleScene) -> void:
	scene = battle
	assets = scene.data.gen3_assets(&"battle_anim")
	battlers = scene.mons.views
	flags = scene.flags
	environment = int(scene.setup.get("environment", 0))
	_game = maxi(Gen3Assets.GAMES.find(scene.data.id), 0)
	_names = Gen3AnimNames.index(_game)
	var rows: Variant = _decoded("templates")
	_templates = rows if rows is Dictionary else {}
	var named: Variant = _decoded("template_names")
	_template_names = named if named is Dictionary else {}
	for at: int in _templates:
		_templates[at]["run"] = null
	scanlines = Gen3AnimScanlines.new(scene.stage)
	hardware_fade = Gen3AnimFade.new(scene.stage)
	commands = Gen3AnimCommands.new(self)
	refresh()


func close() -> void: # Breaks the cycles between the scene, the libraries and this.
	active = false
	scene = null
	_made.clear()
	_templates.clear()
	commands.close()


func _decoded(name: String) -> Variant:
	return bytes_to_var(assets.bytes(name)) if assets.has(name) else null


func refresh() -> void:
	for battler: int in Gen3BattleMons.BATTLERS:
		battler_sprites[battler] = battlers[battler].sprite
		battler_species[battler] = own_species(Gen3BattleMons.STAR if scene.mons.contest else battler)
	if not battlers[0].present and scene.trainers.has(Vector2i.ZERO):
		battler_sprites[0] = scene.trainers[Vector2i.ZERO]


func of(topic: StringName) -> Gen3AnimLibrary:
	if not _made.has(topic):
		_made[topic] = (load(LIBRARY % topic) as GDScript).new(self)
	return _made[topic]


func resolve(address: int) -> Callable: # The method that stands for the cartridge's function, or none, which [member missing] remembers.
	var row: Array = _names.get(address, [])
	if row.is_empty():
		missing[address] = int(missing.get(address, 0)) + 1
		return Callable()
	return Callable(of(row[0]), String(row[1]))


func has_script(kind: StringName, index: int) -> bool:
	return assets.has("scripts") and Gen3BattleAnimAssets.SCRIPTS.has(kind) and index >= 0 and commands.script_start(kind, index, _game) >= 0


func launch(kind: StringName, index: int, event: Dictionary) -> bool: # `LaunchBattleAnimation`; false when there is nothing to play.
	if active or not has_script(kind, index):
		return false
	refresh()
	attacker = clampi(int(event.get("attacker", 0)), 0, 3)
	target = clampi(int(event.get("target", attacker)), 0, 3)
	battler_attacker = attacker
	battler_target = target
	effect_battler = target
	for key: String in EVENT_KEYS:
		if event.has(key):
			set(key, int(event[key]))
	args.fill(0)
	visual_tasks = 0
	sound_tasks = 0
	scene.stage.win_h.fill(0)
	scene.stage.win_v.fill(0)
	of(&"motion").set_healthbox_priority(0)
	settle_priorities()
	_before = _in_use()
	_age = 0
	active = true
	commands.begin(commands.script_start(kind, index, _game))
	return true


func settle_priorities() -> void: # `InitPrioritiesForVisibleBattlers`.
	if scene.mons.contest:
		return
	for battler: int in scene.mons.count():
		if scene.mons.is_visible(battler):
			scene.stage.sprites[battler_sprites[battler]].subpriority = scene.mons.subpriority(battler)
			scene.stage.sprites[battler_sprites[battler]].priority = 2


func frame() -> void: # `gAnimScriptCallback`, before the sprites and tasks of the frame.
	cry_left = maxi(cry_left - 1, 0)
	effect_left = maxi(effect_left - 1, 0)
	if not active:
		return
	_age += 1
	if _age > PATIENCE:
		give_up()
	else:
		commands.frame()


func blank() -> void: # The vertical blank.
	scanlines.transfer()


func complete() -> void: # `Cmd_end` past its waits.
	of(&"motion").set_healthbox_priority(1)
	settle_priorities()
	active = false


func give_up() -> void: # A script that does not end, or a battle that does: everything it made goes and the field is drawn afresh.
	push_warning("A battle animation was given up after %d frames." % _age)
	var now: Dictionary = _in_use()
	for key: Vector2i in now:
		if not _before.has(key):
			if key.x == 0:
				scene.stage.destroy_sprite(scene.stage.sprites[key.y])
			else:
				scene.stage.destroy_task(key.y)
	doing = false
	visual_tasks = 0
	sound_tasks = 0
	scanlines.stop()
	hardware_fade.active = false
	commands.reset()
	for battler: int in scene.mons.count():
		if battlers[battler].present:
			_restore(battler)
	complete()


func _restore(battler: int) -> void:
	var sprite: Gen3BattleSprite = scene.mons.sprite(battler)
	sprite.x2 = 0
	sprite.y2 = 0
	sprite.invisible = battlers[battler].invisible
	of(&"motion").reset_sprite_rot_scale(sprite.id)


func _in_use() -> Dictionary: # `Vector2i(0, sprite)` and `Vector2i(1, task)`.
	var out: Dictionary = {}
	for id: int in Gen3BattleStage.MAX_SPRITES:
		if scene.stage.sprites[id].in_use:
			out[Vector2i(0, id)] = true
	for id: int in Gen3BattleStage.MAX_TASKS:
		if scene.stage.tasks[id].active:
			out[Vector2i(1, id)] = true
	return out


func heard() -> void: # An effect was started.
	effect_left = EFFECT_FRAMES


func template_at(at: int) -> Dictionary: # A sprite's template with its callback as `run`.
	var out: Dictionary = _templates.get(at, {})
	if not out.is_empty() and out["run"] == null:
		var address: int = int(out["callback"])
		out["run"] = Callable() if address == Gen3AnimNames.IDLE[_game] else resolve(address)
		if address != Gen3AnimNames.IDLE[_game] and not (out["run"] as Callable).is_valid():
			out["run"] = _outlive
	return out


func template(name: String) -> Dictionary:
	return template_at(int(_template_names.get(name, 0)))


func _outlive(sprite: Gen3BattleSprite) -> void: # Stands in for a callback no library holds.
	sprite.data[7] += 1
	if sprite.data[7] > ORPHAN_FRAMES:
		of(&"motion").destroy_anim_sprite(sprite)


func table(name: String) -> Variant: # One of [Gen3BattleAnimAssets]' runs in its own shape; bytes for a picture, a map or a palette.
	if not _tables.has(name):
		if Gen3BattleAnimAssets.AFFINES.has(name) or name == "sAffineAnims_QuestionMark":
			_tables[name] = _decoded(name)
		elif SHAPES.has(name):
			_tables[name] = _shaped(assets.bytes(name), SHAPES[name][0], int(SHAPES[name][1]))
		else:
			_tables[name] = assets.bytes(name)
	return _tables[name]


static func _shaped(bytes: PackedByteArray, type: String, columns: int) -> Array:
	var values: Array = []
	match type:
		"u16":
			for at: int in range(0, bytes.size() - 1, 2):
				values.append(bytes.decode_u16(at))
		"s16":
			for at: int in range(0, bytes.size() - 1, 2):
				values.append(bytes.decode_s16(at))
		"s8":
			for at: int in bytes.size():
				values.append(bytes.decode_s8(at))
		"hail": # Ten bits of x, ten of y, eight of the battler's place and four of a kind.
			for at: int in range(0, bytes.size() - 3, 4):
				var word: int = bytes.decode_u32(at)
				values.append({"x": word & 0x3FF, "y": word >> 10 & 0x3FF, "b_position": word >> 20 & 0xFF, "type": word >> 28})
	if columns == 1:
		return values
	var rows: Array = []
	for at: int in range(0, values.size(), columns):
		rows.append(values.slice(at, at + columns))
	return rows


func background(index: int, run: String) -> PackedByteArray:
	return assets.bytes("background_%d_%s" % [index, run])


func load_gfx(tag: int) -> void: # `LoadCompressedSpriteSheetUsingHeap` and its palette's.
	var picture: int = tag - FIRST_TAG
	if not assets.has("picture_%d" % picture):
		return
	if not _pictures.has(tag):
		_pictures[tag] = Gen3TileSheet.of_tiles(assets.bytes("picture_%d" % picture))
	sheets[tag] = _pictures[tag]
	scene.sprite_palette(tag, assets.bytes("palette_%d" % picture).slice(0, 32))


func free_gfx(tag: int) -> void:
	of(&"motion").free_gfx(tag)
	of(&"motion").free_palette(tag)


func ball_template(ball: int) -> Dictionary:
	return _ball_row("ball_templates", ball)


func particle_template(ball: int) -> Dictionary:
	return _ball_row("particle_templates", ball)


func _ball_row(run: String, ball: int) -> Dictionary:
	if not _tables.has(run):
		_tables[run] = bytes_to_var(scene.assets.bytes(run))
	return _tables[run][clampi(ball, 0, Gen3BattleUiAssets.BALL_COUNT - 1)]


func load_ball(ball: int) -> void: # `LoadBallGfx`.
	var row: Dictionary = ball_template(ball)
	var sheet: Gen3TileSheet = Gen3TileSheet.of_tiles(scene.assets.bytes("ball_%d" % ball).duplicate())
	if ball not in CLOSED_BALLS:
		sheet.write(OPEN_TILE, assets.bytes("open_ball"))
	sheets[int(row["tile_tag"])] = sheet
	scene.sprite_palette(int(row["palette_tag"]), scene.assets.bytes("ball_palette_%d" % ball).slice(0, 32))


func free_ball(ball: int) -> void:
	free_gfx(int(ball_template(ball)["tile_tag"]))


func load_particles(ball: int) -> void: # `LoadBallParticleGfx`.
	var row: Dictionary = particle_template(ball)
	if not sheets.has(int(row["tile_tag"])):
		sheets[int(row["tile_tag"])] = Gen3TileSheet.of_tiles(scene.assets.bytes("particle_%d" % ball))
	scene.sprite_palette(int(row["palette_tag"]), scene.assets.bytes("particle_palette_%d" % ball).slice(0, 32))


func free_particles(ball: int) -> void: # `FreeBallParticleGfx`.
	free_gfx(int(particle_template(ball)["tile_tag"]))


func ball_of(battler: int) -> int: # `GetBattlerPokeballItemId` as a ball number.
	var mon: Dictionary = battlers[battler].mon
	var party: Array = scene.setup.get("player" if battler & 1 == 0 else "enemy", [])
	var index: int = int(mon.get("party_index", -1))
	var own: Dictionary = party[index] if index >= 0 and index < party.size() else {}
	return (of(&"ball") as Gen3AnimBall).item_id_to_ball_id(int(mon.get("ball", own.get("ball", 0))))


func own_species(battler: int) -> int: # Whatever it has turned into.
	return scene.data.gen3_species_id(int(battlers[battler].mon.get("species", 0)))


func is_shiny(battler: int) -> bool:
	var ot: int = int(battlers[battler].mon.get("ot_id", 0))
	var personality: int = int(battlers[battler].mon.get("personality", 0))
	return (ot >> 16 ^ ot & 0xFFFF ^ personality >> 16 ^ personality & 0xFFFF) < 8


func is_healthy(battler: int) -> bool: # `ShouldPlayNormalMonCry`: no status and more than half its HP.
	var mon: Dictionary = battlers[battler].mon
	return int(mon.get("status", 0)) == 0 and int(mon.get("hp", 0)) * 2 > int(mon.get("max_hp", 1))
