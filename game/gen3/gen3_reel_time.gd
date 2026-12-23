class_name Gen3ReelTime
extends RefCounted # Mauville's Reel Time: `Task_ReelTime`, Pikachu's machine that says how many spins the player may stop at will.

const WINDOW := Vector2i(20, 11)
const TOP: int = 32
const ENTER: int = 8
const ENTERED: int = 200
const GONE: int = 408
const CELL: int = 20 # A number's height on the little reel.
const FAST: int = 0x500
const SLOW: int = 0x100
const BRAKE: int = 4
const BOLT_DELAYS: Array[int] = [64, 48, 24, 8]
const AURA_DELAYS: Array[int] = [10, 8, 6, 4]
const CHARGES: Array[int] = [1, 1, 2, 2]
const LAST_CHARGE: int = 3
const CHEER: int = 4
const FALL: int = 5
const PIKACHU: Array = [
	[[0, 16]], [[1, 16], [0, 16], [Gen3SpriteAnim.JUMP, 0]], [[1, 8], [0, 8], [Gen3SpriteAnim.JUMP, 0]],
	[[1, 4], [0, 4], [Gen3SpriteAnim.JUMP, 0]], [[2, 32], [3, 32], [Gen3SpriteAnim.JUMP, 0]], [[4, 1]],
]
const EXPLODE_CHECKS: int = 3
const SAD_WAIT: int = 0xA0
const GLAD_WAIT: int = 0xC0
const SMOKE_FRAMES: int = 259 # `sAffineAnim_ReelTimeSmoke`: from a sixteenth of its size, 1/256 more each frame, until it is seen to have ended.
const SMOKE_BLINKS: int = 24
const SMOKE_REST: int = 16
const DUCKS: int = 4
const GAP_ROWS: int = 3
const SPRITES: Dictionary = { # Sheet, tiles across, first tile, tiles in all, palette bank.
	"pikachu": ["reel_time_tiles", 8, 0, 64, 1], "antennae": ["reel_time_tiles", 8, 0x140, 24, 2],
	"machine": ["reel_time_tiles", 8, 0x158, 40, 3], "wreck": ["reel_time_tiles", 8, 0x180, 48, 3],
	"number": ["reel_time_numbers", 2, 0, 4, 4], "shadow": ["shadow", 8, 0, 16, 4], "gap": ["gap", 2, 0, 2, 4],
	"bolt": ["bolts", 2, 0, 8, 4], "explosion": ["explosions", 4, 0, 16, 5], "duck": ["duck", 1, 0, 1, 4], "smoke": ["smoke", 2, 0, 4, 4],
}
const AURA: Array = ["aura", 4, 0, 32, 4]
const AURA_COLOR: int = 3
const MACHINE_X: int = 368
const PIKACHU_X: int = 280

var done: bool = false
var scroll: int = 0
var _screen_ref: WeakRef
var _screen: Gen3CornerGame:
	get: return _screen_ref.get_ref()
var _assets: Gen3Assets
var _reels: Gen3HoennReels
var _display: Gen3SlotDisplay
var _meter: Gen3PowerMeter
var _step_now: StringName = &"_enter"
var _count: int = 0
var _speed: int = FAST
var _offset: int = 0
var _prize: int = 0
var _checks: int = 0
var _shake: int = 0
var _lift: int = 0 # `gSpriteCoordOffsetY`.
var _target_speed: int = 0
var _pikachu: Gen3SpriteAnim = Gen3Scene.anim(PIKACHU)
var _pose := Vector2i.ZERO
var _broken: bool = false
var _exploding: int = -1 # Frames each of these has lasted, below 0 while it is not there.
var _charging: int = -1
var _wrecked: int = -1
var _smoke: int = -1
var _bolts: Array = []
var _aura_timer: int = 0
var _aura_delay: int = 0
var _aura_lit: bool = false


func _init(screen: Gen3CornerGame, assets: Gen3Assets, reels: Gen3HoennReels, display: Gen3SlotDisplay, meter: Gen3PowerMeter) -> void: # `ReelTime_Init`.
	_screen_ref = weakref(screen)
	_assets = assets
	_reels = reels
	_display = display
	_meter = meter
	_reels.spins_left = 0
	_prize = _reels.draw_spins()
	_screen.music(int(Gen3CornerGame.SONGS[_screen.engine]["roulette"]))


func step() -> void:
	call(_step_now)


func animate() -> void: # The sprites' own callbacks.
	_pose = Vector2i.ZERO
	if _pikachu.anim_num == CHEER:
		_pose = Vector2i(8, -8 if (_pikachu.cmd_index == 0) == (_pikachu.delay == 0) else 8)
	_pikachu.animate()
	if _charging >= 0:
		_charging += 1
		for bolt: Dictionary in _bolts:
			_step_bolt(bolt)
		_aura_timer -= 1
		if _aura_timer <= 0:
			_aura_lit = not _aura_lit
			_aura_timer = _aura_delay
	if _exploding >= 0:
		_exploding += 1
	if _wrecked >= 0:
		_wrecked += 1
	if _smoke >= 0:
		_smoke += 1


func _advance(by: int) -> void: # `AdvanceReeltimeReel`.
	_offset = (_offset + by) % (CELL * _assets.bytes("reel_time_strip").size())


func _number(place: int) -> int: # `GetReelTimeSymbol`.
	var strip: PackedByteArray = _assets.bytes("reel_time_strip")
	return strip[posmod(place - _offset / CELL, strip.size())]


func _next(step: StringName) -> void:
	_step_now = step
	_count = 0


func _enter() -> void:
	scroll += ENTER
	if scroll >= ENTERED:
		_next(&"_hold")
	_advance(_speed >> 8)


func _hold() -> void:
	_advance(_speed >> 8)
	_count += 1
	if _count >= 60:
		_charging = 0
		_bolts = [{"wait": 8, "delay": 32, "count": 0, "by": -1, "off": 0}, {"wait": 0, "delay": 32, "count": 0, "by": 1, "off": 0}]
		_aura_timer = 16
		_aura_delay = 8
		_next(&"_charge")


func _charge() -> void: # `ReelTime_PikachuSpeedUp1`: the reel brakes while Pikachu charges.
	_advance(_speed >> 8)
	_speed -= BRAKE
	var stage: int = mini(4 - (_speed >> 8), BOLT_DELAYS.size() - 1)
	for bolt: Dictionary in _bolts:
		bolt["delay"] = BOLT_DELAYS[stage]
	_aura_delay = AURA_DELAYS[stage]
	_pikachu.start_if_different(CHARGES[stage])
	if _speed <= SLOW:
		_speed = SLOW
		_next(&"_peak")


func _peak() -> void:
	_advance(_speed >> 8)
	_count += 1
	if _count >= 80:
		_aura_delay = 2
		_pikachu.start_if_different(LAST_CHARGE)
		_next(&"_slow")


func _slow() -> void:
	_advance(_speed >> 8)
	_speed = (_speed & 0xFF) + 0x80
	_count += 1
	if _count >= 80:
		_next(&"_strain")


func _strain() -> void: # `ReelTime_CheckExplode`.
	_advance(_speed >> 8)
	_speed = (_speed & 0xFF) + 0x40
	_count += 1
	if _count < 40:
		return
	_count = 0
	if _prize > 0 or _checks > EXPLODE_CHECKS:
		_next(&"_land")
	elif _reels.explodes(_checks):
		_next(&"_explode")
	_checks += 1


func _land() -> void:
	var past: int = _offset % CELL
	if past != 0 or _number(1) != _prize:
		_advance(mini(past, _speed >> 8) if past != 0 else _speed >> 8)
		_speed = (_speed & 0xFF) + 0x40
	if _offset % CELL == 0 and _number(1) == _prize:
		_next(&"_react")


func _react() -> void:
	_count += 1
	if _count < 60:
		return
	_stop_charging()
	_screen.stop_music()
	_next(&"_celebrate")
	if _prize == 0:
		_count = SAD_WAIT
		_pikachu.start_if_different(FALL)
		_screen.jingle("too_bad")
		return
	_count = GLAD_WAIT
	_pikachu.start_if_different(CHEER)
	_pikachu.cmd_index = 0
	if _reels.power > 0:
		_reels.power = 0
		_meter.drain()
	_screen.jingle("win")


func _stop_charging() -> void:
	_charging = -1
	_aura_lit = false


func _celebrate() -> void:
	_count = maxi(_count - 1, 0)
	if _count == 0 and not _meter.busy():
		_next(&"_exit")


func _exit() -> void:
	scroll += ENTER
	if scroll >= GONE:
		_next(&"_fail" if _broken else &"_succeed")


func _succeed() -> void: # `ReelTime_DestroySprites`.
	_reels.spins_used = 0
	_reels.spins_left = _prize
	_reels.speed = Gen3HoennReels.SPEED
	_screen.map_music()
	if _prize == 0:
		done = true
		return
	_display.open(Gen3SlotDisplay.Scene.REEL_TIME)
	_target_speed = _reels.reel_time_speed()
	_next(&"_set_speed")


func _set_speed() -> void:
	if _reels.speed == _target_speed:
		_next(&"_finish")
	elif _reels.offsets[0] % Gen3HoennReels.SYMBOL_HEIGHT == 0:
		_count += 1
		if _count & 7 == 0:
			_reels.speed = _reels.speed >> 1


func _finish() -> void:
	done = not _display.busy()


func _explode() -> void: # `ReelTime_ExplodeMachine`.
	_stop_charging()
	_broken = true
	_exploding = 0
	_pikachu.start_if_different(FALL)
	_screen.stop_music()
	_screen.jingle("too_bad")
	_screen.effect("explosion")
	_next(&"_quake")
	_shake = 4


func _quake() -> void:
	_lift = _shake
	if _count & 1 != 0:
		_shake = -_shake
	_count += 1
	if _count & 0x1F == 0:
		_shake = _shake >> 1
	if _shake == 0:
		_exploding = -1
		_wrecked = 0
		_smoke = 0
		_next(&"_smoulder")


func _smoulder() -> void:
	_lift = 0
	if _smoke >= SMOKE_FRAMES + SMOKE_BLINKS + SMOKE_REST:
		_smoke = -1
		_next(&"_exit")


func _fail() -> void:
	_screen.map_music()
	done = true


func _step_bolt(bolt: Dictionary) -> void: # `SpriteCB_ReelTimeBolt`.
	if int(bolt["wait"]) != 0:
		bolt["wait"] -= 1
		bolt["off"] = 0
		return
	bolt["off"] += 1
	bolt["count"] += 1
	if int(bolt["count"]) >= 8:
		bolt["wait"] = bolt["delay"]
		bolt["count"] = 0


func _sprite(name: String, frame: int = 0, flip: bool = false) -> Image:
	return _screen.cached(["reel_time", name, frame, flip], func() -> Image:
		var row: Array = SPRITES[name]
		var colors: PackedInt32Array = _screen.colors_of("sprite_palettes", _assets).slice(int(row[4]) * 16, int(row[4]) * 16 + 16)
		var out: Image = Gen3Canvas.tiles(_assets.bytes(row[0]), colors, row[1], int(row[2]) + frame * int(row[3]), row[3])
		return Gen3Canvas.flipped(out) if flip else out)


func _aura(flip: bool) -> Image:
	return _screen.cached(["aura", _aura_lit, flip], func() -> Image:
		var palette: PackedByteArray = _assets.bytes("sprite_palettes").slice(int(AURA[4]) * 32, int(AURA[4]) * 32 + 32)
		if _aura_lit:
			palette = Gen3Scene.brightened(palette, AURA_COLOR, Vector3i(16, 16, 16))
		var out: Image = Gen3Canvas.tiles(_assets.bytes(AURA[0]), Gen3Canvas.colors(palette), AURA[1], AURA[2], AURA[3])
		return Gen3Canvas.flipped(out) if flip else out)


func _window() -> Image:
	return _screen.cached("reel_time_window", func() -> Image:
		return Gen3Canvas.tilemap(_assets.bytes("tiles"), _assets.bytes("reel_time_map"), _screen.colors_of("palettes", _assets), WINDOW))


func _put(canvas: Gen3Canvas, name: String, at: Vector2i, frame: int = 0, flip: bool = false) -> void: # One of the sprites that ride with the window.
	Gen3Scene.centered(canvas, _sprite(name, frame, flip), at + Vector2i(-scroll, _lift))


func draw(canvas: Gen3Canvas) -> void:
	if done or _step_now in [&"_set_speed", &"_finish"]:
		return
	canvas.draw(_window(), Vector2i(Gen3Canvas.SIZE.x - scroll, TOP - _lift))
	if not _broken:
		_draw_machine(canvas)
	if _exploding < 0:
		_put(canvas, "shadow", Vector2i(MACHINE_X, 100))
	if _smoke >= 0:
		_draw_smoke(canvas)
	if _wrecked >= 0:
		_put(canvas, "wreck", Vector2i(MACHINE_X, 80))
	if _exploding >= 0:
		Gen3Scene.centered(canvas, _sprite("explosion", (_exploding - 1) >> 4 & 1), Vector2i(MACHINE_X - ENTERED, 80 + _lift))
	if _charging >= 0:
		_draw_bolts(canvas)
	_put(canvas, "shadow", Vector2i(PIKACHU_X + 8, 104))
	if _charging >= 0:
		for side: int in 2:
			Gen3Scene.centered(canvas, _aura(side == 1), Vector2i(72 + side * 32, 80))
	_draw_ducks(canvas, true)
	_put(canvas, "pikachu", Vector2i(PIKACHU_X, 80) + _pose, _pikachu.image)
	_draw_ducks(canvas, false)


func _draw_machine(canvas: Gen3Canvas) -> void:
	for row: int in GAP_ROWS:
		_put(canvas, "gap", Vector2i(MACHINE_X, 68 + row * 8))
	for index: int in 2:
		var down: int = (_offset + index * CELL) % (CELL * 2)
		_put(canvas, "number", Vector2i(MACHINE_X, 59 + down), _number(down / CELL))
	_put(canvas, "antennae", Vector2i(MACHINE_X, 52))
	_put(canvas, "machine", Vector2i(MACHINE_X, 84))


func _draw_bolts(canvas: Gen3Canvas) -> void:
	for side: int in 2:
		var bolt: Dictionary = _bolts[side]
		if int(bolt["off"]) > 0:
			var off := Vector2i(int(bolt["off"]) * int(bolt["by"]), -int(bolt["off"]))
			Gen3Scene.centered(canvas, _sprite("bolt", (_charging - 1) >> 2 & 1, side == 0), Vector2i(152 + side * 32, 32) + off)


func _draw_smoke(canvas: Gen3Canvas) -> void: # `SpriteCB_ReelTimeSmoke`: it grows as it rises, blinks, and is gone.
	var blinks: int = _smoke - SMOKE_FRAMES
	if blinks > SMOKE_BLINKS or (blinks > 0 and blinks & 1 != 0):
		return
	var side: int = maxi(16 * mini(15 + _smoke, 272) / 256, 1)
	var puff: Image = _screen.cached(["smoke", side], func() -> Image: return Gen3Canvas.scaled(_sprite("smoke"), Vector2i(side, side)))
	Gen3Scene.centered(canvas, puff, Vector2i(MACHINE_X - ENTERED, 60 - (_smoke * 16 >> 8)))


func _draw_ducks(canvas: Gen3Canvas, behind: bool) -> void: # They circle Pikachu's head once the machine has blown up.
	if _wrecked < 0:
		return
	for index: int in DUCKS:
		var angle: int = (index * 0x40 - _wrecked * 2) & 0xFF
		if (angle >= 0x80) == behind:
			var off := Vector2i(Gen3Scene.cosine(angle, 20), Gen3Scene.sine(angle, 6))
			_put(canvas, "duck", Vector2i(PIKACHU_X, 68) + off, 0, _wrecked >> 4 & 1 != 0)
