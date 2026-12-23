class_name Gen3PokeblockFeedScreen
extends Gen3MenuScreen # `pokeblock_feed.c`: the Pokémon of option `mon` waits its nature's way, jumps for its `block` and says how it was; answers `{}`.

const MON := Vector2i(48, 80) # The sprites' middles.
const CASE := Vector2i(188, 100)
const BLOCK := Vector2i(174, 84)
const THROW: int = 255 # The scene's clock, which waits here for the end of the jig.
const SPAWN: int = 269
const JUMP: int = 281
const SAY: int = 298
const BLOCK_SPEED: Vector2i = Vector2i(-12, 10) # Down a frame at first, and when it is caught.
const JUMP_SPEED: Vector2i = Vector2i(-8, 9)
const STEP: int = 4 # Across a frame, for both.
const PLAIN := Vector4i(256, 0, 0, 256)
const TURNED: int = 10 # `NUM_MON_AFFINES`: from here the turns are for a picture that is flipped.
const BLOCK_SCALE: Array = [[256, 256, 0, 0], [-8, -8, 0, 1], [Gen3AffineAnim.JUMP, 1]]
const MESSAGE := Rect2i(1, 15, 28, 4)

var jig: Gen3PokeblockJig
var state: int = 0
var _assets: Gen3Assets
var _mon: Dictionary
var _block: Array
var _nature: int
var _scene: Image
var _pixels: Dictionary = {}
var _pictures: Dictionary = {}
var _mon_turn: Gen3AffineAnim
var _case_turn: Gen3AffineAnim
var _block_turn: Gen3AffineAnim
var _mon_at := MON
var _block_at := BLOCK
var _jump: int = JUMP_SPEED.y
var _fall: int = BLOCK_SPEED.y


func _init(game_data: GameData, event_data: Gen3EventData, screen_options: Dictionary = {}) -> void:
	super(game_data, event_data, screen_options)
	vocabulary = &"pokeblock"
	_assets = data.gen3_assets(&"pokeblock")
	_mon = options["mon"]
	_block = options["block"]
	_nature = Gen3Mon.nature(_mon)
	jig = Gen3PokeblockJig.new(_assets.bytes("feed_moves"), _assets.bytes("feed_natures")[_nature * 2])
	_scene = Gen3Canvas.tilemap(_assets.bytes("feed_tiles"), _assets.bytes("feed_map"), Gen3Canvas.colors(_assets.bytes("feed_palette")), Vector2i(30, 20), {"stride": 32, "bank": 2})
	_pixels = {
		&"mon": _raw(Gen3Pictures.mon(data, _mon)),
		&"case": _raw(Gen3Canvas.tiles(_assets.bytes("device_tiles"), Gen3Canvas.colors(_assets.bytes("device_palette")), 8, 0, 64)),
		&"block": _raw(Gen3Canvas.tiles(_assets.bytes("block_tiles"), Gen3Canvas.colors(_assets.bytes("block_palette_%d" % int(_block[Gen3Pokeblocks.COLOR]))), 1, 0, 1)),
	}
	if not _faces_right():
		_mon_turn = _anim("feed_turn_0")
	_case_turn = _anim("feed_turn_0")
	open(&"message", MESSAGE)
	fade_in(_feed)


static func _raw(picture_of: Image) -> PackedInt32Array:
	return picture_of.get_data().to_int32_array()


func _faces_right() -> bool: # `IsMonSpriteNotFlipped`.
	return bool(data.species(int(_mon["species"])).get("no_flip", false))


func _anim(run: String) -> Gen3AffineAnim:
	return _turning(Gen3AffineAnim.sequence(_assets.bytes(run)))


static func _turning(rows: Array) -> Gen3AffineAnim:
	var out := Gen3AffineAnim.new()
	out.anims = [rows]
	out.start(0)
	return out


func animate() -> void: # Emerald moves its sprites after the scene's own work.
	if engine == &"ruby" or state < THROW and fade > 0:
		_move_sprites()


func _feed() -> void: # `Task_HandlePokeblockFeed`.
	match state:
		THROW: _case_turn = _anim("case_throw")
		SPAWN:
			_block_turn = _turning(BLOCK_SCALE)
			_fall = BLOCK_SPEED.x
		JUMP:
			_mon_at = MON
			_jump = JUMP_SPEED.x
		SAY:
			_say_how()
	if jig.time == 1:
		_start_turn()
	if not jig.frame() and state < THROW:
		state = THROW - 1
	state += 1
	if engine != &"ruby":
		_move_sprites()


func _start_turn() -> void:
	var turn: int = _assets.bytes("feed_natures")[_nature * 2 + 1]
	if turn != 0:
		_mon_turn = _anim("feed_turn_%d" % (turn if _faces_right() else turn + TURNED))


func _move_sprites() -> void:
	for turn: Gen3AffineAnim in [_mon_turn, _case_turn, _block_turn]:
		if turn != null:
			turn.animate()
	if _jump != JUMP_SPEED.y:
		_mon_at += Vector2i(STEP, _jump)
		_jump += 1
		if _jump == 0:
			sounds.append({"kind": "cry", "species": int(_mon["species"])})
	if _fall != BLOCK_SPEED.y:
		_block_at += Vector2i(-STEP, _fall)
		_fall += 1
		if _fall == BLOCK_SPEED.y:
			_block_turn = null


func _say_how() -> void: # `Task_PrintAtePokeblockMessage`.
	var blocks := Gen3Pokeblocks.new(data, events)
	var liked: int = signi(blocks.gain(_nature, _block))
	say(words(["ate", "ate_happily", "ate_disdainfully"][liked], {1: _mon["nickname"], 2: blocks.title(int(_block[Gen3Pokeblocks.COLOR]))}), leave.bind({}), MESSAGE, &"user")


func draw(canvas: Gen3Canvas) -> void:
	canvas.draw(_scene, Vector2i.ZERO)
	_draw_sprite(canvas, &"case", 64, _case_turn, CASE)
	_draw_sprite(canvas, &"mon", 64, _mon_turn, _mon_at + jig.place)
	if _block_turn != null:
		_draw_sprite(canvas, &"block", 8, _block_turn, _block_at)


func _draw_sprite(canvas: Gen3Canvas, name: StringName, size: int, turn: Gen3AffineAnim, middle: Vector2i) -> void:
	var matrix: Vector4i = turn.matrix() if turn != null else PLAIN
	if not _pictures.has(name) or _pictures[name][0] != matrix:
		_pictures[name] = [matrix, Gen3Trig.sampled(_pixels[name], Vector2i(size, size), matrix, Rect2i(0, 0, size * 2, size * 2))]
	canvas.draw(_pictures[name][1], middle - Vector2i(size, size))
