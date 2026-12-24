class_name Gen3BattleIntro
extends RefCounted # `battle_intro.c` and the trainers' share of the controllers: the background slide, trainers coming and going, and the party ball summary.

const CLOSED: int = 80 << 8 | 81
const OPENED: int = 0x3000
const SLIDE_LINES: int = 80
const HOLD: int = 32
const ALL: int = 0x3F
const LONG_GRASS: int = 1
const SAND: int = 2
const UNDERWATER: int = 3
const WATER: int = 4
const FADING: Array[int] = [SAND, UNDERWATER, WATER] # `BattleIntroSlide2`.
const STEADY: Array[int] = [8, 9] # `BattleIntroSlide3`: BUILDING and PLAIN.
const TARGETS: int = 2 # `BLDCNT_TGT1_BG1`.
const OFFSCREEN: int = 240
const THROW_FRAMES: int = 50
const LEAVE_FRAMES: int = 35
const PLAYER_GONE: int = -40
const OPPONENT_GONE: int = 280
const BACK_TAG: int = 0xD6F8
const BAR := {"shape": 1, "size": 3, "priority": 1}
const BALL := {"shape": 0, "size": 0, "priority": 1}
const BAR_CELLS: Array[int] = [0, 4, 8, 12]
const LONG_CELLS: Array[int] = [0, 4, 8, 8, 8, 12]
const BALL_ELEMENT: int = 66 # `HEALTHBOX_GFX_STATUS_BALL`.
const BALL_STATES: Dictionary = {"ok": 0, "empty": 1, "status": 2, "fainted": 3}
const TRAY_ENTER: int = 114 # Sounds in Emerald's numbering, as [method Gen3BattleScene.sound] takes them.
const TRAY_BALL: int = 115
const TRAY_EXIT: int = 116

var scene: Gen3BattleScene
var stage: Gen3BattleStage
var _trays: Dictionary = {} # By side: `bar`, `balls`, `start` and, on its way out, `clock`.


func _init(battle_scene: Gen3BattleScene) -> void:
	scene = battle_scene
	stage = scene.stage


func prepare() -> void: # The picture before `HandleIntroSlide`: a closed window over two halves a screen apart.
	scene.load_entry()
	scene.sliding = true
	stage.window_on = 1
	stage.win_h[0] = OFFSCREEN
	stage.win_v[0] = CLOSED
	stage.window_in[0] = 0
	stage.window_out = 0
	_split(OFFSCREEN)


func _split(offset: int) -> void:
	var lines := PackedInt32Array()
	lines.resize(SLIDE_LINES * 2)
	for line: int in lines.size():
		lines[line] = offset if line < SLIDE_LINES else -offset
	stage.layers[3].lines = lines


func slide() -> void: # `HandleIntroSlide`.
	stage.create_task(_slide, 0)


func sliding() -> bool:
	return stage.has_task(_slide)


func _slide(id: int) -> void:
	var data: PackedInt32Array = stage.tasks[id].data
	var environment: int = int(scene.backdrop["slide"])
	stage.layers[1].x += 8 if environment in [SAND, WATER] or environment in STEADY else 6
	if environment == WATER:
		stage.layers[1].y = (Gen3Trig.SINE[(data[6] * 256 / 360 + 64) & 0xFF] >> 5) - 8
		data[6] = (data[6] + (4 if data[6] < 180 else 6)) % 360
	match data[0]:
		0: _slide_start(data, environment)
		1:
			stage.window_in[0] = ALL
			data[0] = 2
		2:
			stage.win_v[0] -= 0xFF
			if stage.win_v[0] & 0xFF00 == OPENED:
				data[0] = 3
				data[2] = OFFSCREEN
				data[3] = HOLD
				data[5] = 1
				scene.sliding = false
		3: _slide_open(data, environment)
		4:
			stage.destroy_task(id)
			scene.clear_entry()
			stage.reset_blend()
			stage.reset_windows()
			return
	if environment in FADING or environment in STEADY:
		stage.set_alpha(data[4] & 0x1F, data[4] >> 8 & 0x1F)


func _slide_start(data: PackedInt32Array, environment: int) -> void:
	data[0] = 1
	data[4] = 16
	if environment in STEADY:
		data[4] = 0x808
		stage.set_blend(TARGETS, Gen3BattleStage.ALPHA)


func _slide_open(data: PackedInt32Array, environment: int) -> void:
	if data[3] > 0:
		data[3] -= 1
		if data[3] == 0 and environment in FADING:
			stage.set_blend(TARGETS, Gen3BattleStage.ALPHA)
	elif environment in FADING or environment in STEADY:
		data[5] -= 1
		if data[4] & 0x1F != 0 and data[5] <= 0:
			data[4] += 0xFF
			data[5] = 4 if environment in FADING else 6
	else:
		stage.layers[1].y = maxi(stage.layers[1].y - 2, -80) if environment == LONG_GRASS else maxi(stage.layers[1].y - 1, -56)
	if stage.win_v[0] & 0xFF00 != 0:
		stage.win_v[0] -= 0x3FC
	data[2] -= 2
	_split(data[2])
	if data[2] == 0:
		stage.layers[3].lines = PackedInt32Array()
		data[0] = 4


func enter_trainer(side: int, index: int, opening: bool) -> void: # `DrawTrainerPic` at the start of a battle, `TrainerSlide` within one.
	var sprite: Gen3BattleSprite = scene.player_trainer(index) if side == 0 else scene.opponent_trainer(index)
	var way: int = -1 if side == 1 else 1
	if opening:
		sprite.x2 = OFFSCREEN * way
	else:
		sprite.x2 = 96 * -way
		if side == 1:
			sprite.x += 32
			sprite.subpriority = 30
	sprite.data[0] = 2 if sprite.x2 < 0 else -2
	sprite.callback = _trainer_in


func _trainer_in(sprite: Gen3BattleSprite) -> void: # `SpriteCB_TrainerSlideIn`.
	if scene.sliding:
		return
	sprite.x2 += sprite.data[0]
	if sprite.x2 == 0:
		sprite.callback = Callable() if sprite.y2 == 0 else _trainer_up


func _trainer_up(sprite: Gen3BattleSprite) -> void: # `SpriteCB_TrainerSlideVertical`.
	sprite.y2 -= 2
	if sprite.y2 == 0:
		sprite.callback = Callable()


func leave_trainer(side: int, index: int, throwing: bool = false) -> void:
	var key := Vector2i(side, index)
	if not scene.trainers.has(key):
		return
	var sprite: Gen3BattleSprite = stage.sprites[scene.trainers[key]]
	sprite.x += sprite.x2
	sprite.x2 = 0
	sprite.data[0] = THROW_FRAMES if side == 0 else LEAVE_FRAMES
	sprite.data[1] = sprite.x
	sprite.data[2] = PLAYER_GONE if side == 0 else OPPONENT_GONE
	sprite.data[3] = 0
	sprite.callback = _trainer_out.bind(key)
	if side == 0 and not scene.faces_player():
		sprite.start_anim(1)
		if throwing:
			var bank: int = scene.sprite_palette(BACK_TAG + index, scene.assets.bytes("trainer_back_palette_%d" % scene.back_picture(index)))
			sprite.palette = bank


func _trainer_out(sprite: Gen3BattleSprite, key: Vector2i) -> void: # `StartAnimLinearTranslation`, in 8.8 steps.
	sprite.data[3] += 1
	var distance: int = sprite.data[2] - sprite.data[1]
	var step: int = (absi(distance) << 8) / sprite.data[0]
	sprite.x2 = (step * sprite.data[3] >> 8) * signi(distance)
	if sprite.data[3] >= sprite.data[0]:
		scene.remove_trainer(key)


func trainer_moving(side: int, index: int) -> bool:
	var key := Vector2i(side, index)
	return scene.trainers.has(key) and stage.sprites[scene.trainers[key]].callback.is_valid()


func show_summary(side: int, states: Array, opening: bool) -> void: # `CreatePartyStatusSummarySprites`.
	drop_summary(side)
	var ours: bool = side == 0
	var at := Vector2i(136, 96) if ours else Vector2i(104, 40)
	if not ours and not opening and scene.is_double():
		at.y = 16
	var bar_sheet: Gen3TileSheet = Gen3TileSheet.of_tiles(scene.assets.bytes("summary_bar"))
	var bar: Gen3BattleSprite = stage.sprites[stage.create_sprite(BAR, bar_sheet, scene.banks.x, at.x, at.y, 10)]
	bar.subsprites = _bar_cells(BAR_CELLS)
	bar.x2 = 100 if ours else -100
	bar.data[0] = -5 if ours else 5
	bar.mirror = 0 if ours else Gen3BattleSprite.FLIP_H
	bar.callback = _tray_in
	bar.x += 96 if ours else -96
	var balls: Array[Gen3BattleSprite] = []
	var sheet: Gen3TileSheet = Gen3TileSheet.of_tiles(_ball_tiles())
	var filled: Array = states.filter(func(state: Variant) -> bool: return String(state) != "empty")
	for index: int in 6:
		var ball: Gen3BattleSprite = stage.sprites[stage.create_sprite(BALL, sheet, scene.banks.y, at.x, at.y - 4, 9)]
		var place: int = index if ours else 5 - index
		var state: String = String(filled[place]) if place < filled.size() else "empty"
		ball.tile = int(BALL_STATES.get(state, 1))
		if opening:
			ball.x += 10 * index + 24 if ours else -(10 * (5 - index) + 24)
			ball.x2 = 120 if ours else -120
			ball.data[1] = index * 7 + 10 if ours else (6 - index) * 7 + 10
			ball.callback = _ball_in
		else:
			ball.x += 10 * index + 24 if ours else -(10 * (5 - index) + 24)
			ball.callback = _follow.bind(bar)
		ball.data[2] = int(ours)
		balls.append(ball)
	_trays[side] = {"bar": bar, "balls": balls, "start": opening}
	scene.sound(TRAY_ENTER)


func _bar_cells(tiles: Array[int]) -> Array:
	var out: Array = []
	for cell: int in tiles.size():
		out.append([Vector2i(-96 + cell * 32, 0), Vector2i(32, 8), tiles[cell]])
	return out


func _ball_tiles() -> PackedByteArray:
	var own: PackedByteArray = scene.assets.bytes("summary_balls")
	return own if not own.is_empty() else scene.assets.bytes("elements").slice(BALL_ELEMENT * GbaTiles.TILE_BYTES, (BALL_ELEMENT + 4) * GbaTiles.TILE_BYTES)


func _tray_in(bar: Gen3BattleSprite) -> void:
	if bar.x2 != 0:
		bar.x2 += bar.data[0]


func _follow(ball: Gen3BattleSprite, bar: Gen3BattleSprite) -> void:
	ball.x2 = bar.x2


func _ball_in(ball: Gen3BattleSprite) -> void: # `SpriteCB_StatusSummaryBalls_Enter`.
	if ball.data[1] > 0:
		ball.data[1] -= 1
		return
	ball.data[3] += 56
	var step: int = ball.data[3] >> 4
	ball.data[3] &= 15
	ball.x2 = maxi(ball.x2 - step, 0) if ball.data[2] == 1 else mini(ball.x2 + step, 0)
	if ball.x2 == 0:
		scene.sound(TRAY_EXIT if ball.tile == int(BALL_STATES["empty"]) else TRAY_BALL)
		ball.callback = Callable()


func summary_arriving(side: int) -> bool:
	if not _trays.has(side) or _trays[side].has("clock"):
		return false
	var tray: Dictionary = _trays[side]
	return (tray["bar"] as Gen3BattleSprite).x2 != 0 or bool(tray["start"]) and (tray["balls"] as Array[Gen3BattleSprite]).any(func(ball: Gen3BattleSprite) -> bool: return ball.callback.is_valid())


func hide_summary(side: int) -> void: # `Task_HidePartyStatusSummary`.
	if not _trays.has(side) or _trays[side].has("clock"):
		return
	var tray: Dictionary = _trays[side]
	tray["clock"] = 0
	var bar: Gen3BattleSprite = tray["bar"]
	var balls: Array[Gen3BattleSprite] = tray["balls"]
	stage.set_alpha(16, 0)
	for sprite: Gen3BattleSprite in balls + ([bar] as Array[Gen3BattleSprite]):
		sprite.blend = Gen3BattleSprite.BLEND
	if bool(tray["start"]):
		bar.subsprites = _bar_cells(LONG_CELLS)
		bar.callback = _tray_out
		for index: int in balls.size():
			balls[index].data[1] = 7 * (5 - index if side == 0 else index)
			balls[index].data[3] = 0
			balls[index].callback = _ball_out
	stage.create_task(_fade_tray.bind(side), 5)


func _fade_tray(id: int, side: int) -> void:
	var tray: Dictionary = _trays.get(side, {})
	if tray.is_empty():
		stage.destroy_task(id)
		return
	tray["clock"] = int(tray["clock"]) + 1
	var left: int = 16 - int(tray["clock"]) / (2 if bool(tray["start"]) else 1)
	if left >= 0:
		stage.set_alpha(left, 16 - left)
	elif left < -2:
		stage.destroy_task(id)
		drop_summary(side)
		if _trays.is_empty():
			stage.reset_blend()


func _tray_out(bar: Gen3BattleSprite) -> void: # `SpriteCB_StatusSummaryBar_Exit`.
	bar.data[1] += 32
	bar.x2 += (bar.data[1] >> 4) * signi(bar.data[0])
	bar.data[1] &= 15


func _ball_out(ball: Gen3BattleSprite) -> void:
	if ball.data[1] > 0:
		ball.data[1] -= 1
		return
	ball.data[3] += 56
	ball.x2 += (ball.data[3] >> 4) * (-1 if ball.data[2] == 1 else 1)
	ball.data[3] &= 15


func summary_shown(side: int) -> bool:
	return _trays.has(side)


func drop_summary(side: int) -> void:
	if not _trays.has(side):
		return
	stage.destroy_sprite(_trays[side]["bar"])
	for ball: Gen3BattleSprite in _trays[side]["balls"]:
		stage.destroy_sprite(ball)
	_trays.erase(side)
