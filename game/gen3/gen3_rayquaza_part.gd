class_name Gen3RayquazaPart
extends Gen3Scene # What rayquaza_scene.c's five scenes share: the `rayquaza` section, sprites on a [Gen3BattleStage], the black bars and the lightning. Each frame runs in the cartridge's order: the scene's own task, those it made, then the sprites.

const VIEW := Rect2i(0, 24, 240, 112) # Between the two bars.
const MAP := Vector2i(32, 32)
const SCREEN := Vector2i(30, 20)
const SQUARE_64 := Vector2i(0, 3) # `SPRITE_SHAPE` and `SPRITE_SIZE`.
const SQUARE_32 := Vector2i(0, 2)
const SQUARE_16 := Vector2i(0, 1)
const WIDE_64 := Vector2i(1, 3)
const WIDE_32 := Vector2i(1, 2)
const FLAT_32 := Vector2i(1, 1)
const FLAT_16 := Vector2i(1, 0)
const TALL_32 := Vector2i(2, 2)
const OBJ_BANKS: int = 4

var options: Dictionary
var assets: Gen3Assets
var stage := Gen3BattleStage.new()
var state: int = 0
var timer: int = 0
var lightning: int = 0 # How white the backgrounds are and how black the sprites, in sixteenths.
var _flash: Dictionary = {}
var _sheets: Dictionary = {}


func _init(game_data: GameData, given: Dictionary = {}) -> void:
	super(game_data)
	options = given
	assets = data.gen3_assets(&"rayquaza")
	shade = 16


func _step() -> void:
	if clock == 0:
		_begin()
	else:
		_run()
	_beside()
	if not _flash.is_empty():
		_step_flash()
	_move()
	stage.animate_sprites()


func _begin() -> void: # The scene's first task.
	pass


func _run() -> void: # The task that handles it from then on.
	pass


func _beside() -> void: # The tasks made after it.
	pass


func _move() -> void: # The sprites' callbacks.
	pass


func _draw(_canvas: Gen3Canvas) -> void:
	pass


func waited(frames: int) -> bool: # The tasks' count to [param frames], which ends the state that waits.
	if timer < frames:
		timer += 1
		return false
	timer = 0
	state += 1
	return true


func left(delay: int = 0) -> bool: # The last state of most: the picture fades out, delaying [param delay] frames a step.
	if timer == 0:
		timer = 1
		fade(delay, 0, 16)
		return false
	return not fading()


func flash(delay: int, target: int) -> void: # `BlendPalettesGradually`'s two calls: the sky from white, the sprites from black, and a first step at once.
	_flash = {"level": 16, "target": target, "delay": delay, "timer": 0}
	_step_flash()


func _step_flash() -> void:
	_flash["timer"] += 1
	if _flash["timer"] <= _flash["delay"]:
		return
	_flash["timer"] = 0
	lightning = _flash["level"]
	stage.palette.blend(Gen3Palette.OBJ_OFFSET, OBJ_BANKS * 16, lightning, BLACK)
	if lightning == _flash["target"]:
		_flash = {}
	else:
		_flash["level"] -= 1


func paint(bank: int, palette: String) -> void: # `LoadCompressedSpritePalette`.
	stage.palette.load(assets.bytes(palette), Gen3Palette.OBJ_OFFSET + bank * 16)


func sprite(sheet: String, form: Vector2i, bank: int, at: Vector2i, anims: Array, depth := Vector2i(2, 0), more: Dictionary = {}) -> Gen3BattleSprite: # [param depth] is the priority and the subpriority.
	if not _sheets.has(sheet):
		_sheets[sheet] = Gen3TileSheet.of_tiles(assets.bytes(sheet))
	var template: Dictionary = {"shape": form.x, "size": form.y, "priority": depth.x, "anims": anims}.merged(more)
	return stage.sprites[stage.create_sprite(template, _sheets[sheet], bank, at.x, at.y, depth.y)]


static func still(tile: int) -> Array:
	return [tile | 1 << 16, Gen3SpriteAnim.END]


static func looped(tiles: Array, frames: Array) -> Array: # [param frames] is each picture's time, over again if there are more pictures.
	var out: Array = []
	for index: int in tiles.size():
		out.append(int(tiles[index]) | int(frames[index % frames.size()]) << 16)
	out.append(Gen3SpriteAnim.JUMP)
	return out


func layer(name: String, tiles: String, palette: String, size: Vector2i = MAP) -> Image:
	return map_image(name, tiles, colors_of(palette, assets), size, {"assets": assets, "stride": MAP.x})


func lit(name: String, tiles: String, palette: String, size: Vector2i = MAP) -> Image: # A layer under the lightning.
	return tinted(name, layer(name, tiles, palette, size), lightning, WHITE)


func draw_sprites(canvas: Gen3Canvas) -> void:
	for shown: Gen3BattleSprite in stage.back_to_front():
		canvas.draw(stage.sprite_image(shown), Gen3BattleStage._on_screen(shown.position() + shown.center))


func picture() -> Image:
	if shade >= 16:
		return Gen3Canvas.solid(Gen3Canvas.SIZE, Gen3FieldVram.rgba(BLACK))
	var canvas := Gen3Canvas.new()
	_draw(canvas)
	for top: int in [0, VIEW.end.y]:
		canvas.fill(Rect2i(0, top, VIEW.size.x, VIEW.position.y), Gen3FieldVram.rgba(BLACK))
	return shaded(canvas)
