class_name Gen3RayquazaChase
extends Gen3RayquazaPart # Rayquaza comes down between the two, cries out and sends each its way: `RAY_ANIM_CHASES_AWAY`.

enum { WAIT, CRY, CHASE, LEAVE, QUIET }
enum Pose { DIVING, ARRIVING, FLOATING, SHOUTING }

const RAYQUAZA: int = 384
const SE_SLIDING_DOOR: int = 18
const SE_MUGSHOT: int = 104
const SE_WHIRLPOOL: int = 165
const STARE_TIME: int = 64
const CHASE_TIME: int = 448
const FLASH_EVERY: int = 144
const QUIET_TIME: int = 32
const DIVE_TIME: int = 64
const ARRIVE_TIME: int = 112
const SHOUT_AT: int = 328
const PUSH_AT: int = 352
const HUSH_AT: int = 376
const TAIL_ARRIVING := Vector2i(0, -48)
const TAIL_FLOATING := Vector2i(48, 16)
const LIGHT: Array = [[9, 14], [10, 13], [11, 12], [12, 11]] # The ray's `BLDALPHA`, back and forth, sixteen frames each.
const SPLASHES: Array[int] = [152, 224]
const SPLASH_Y: int = 132
const SINK_AT: int = 128
const SINK: int = 32
const RING_TEXEL := Vector2i(0x4000, 0x4000)
const RING_AT := Vector2i(120, 64)
const RINGS: int = 2

var _groudon: Array[Gen3BattleSprite] = [] # Each one's body comes first.
var _kyogre: Array[Gen3BattleSprite] = []
var _rayquaza: Array[Gen3BattleSprite] = []
var _age: int = 0 # Rayquaza's.
var _floating: bool = false
var _float := {"by": 5, "way": -1, "clock": 0, "mask": 3, "peak": 5}
var _push := {"clock": 0, "steps": 0, "speed": 0}
var _swim: int = -1 # Frames Kyogre has been leaving, below 0 before it does.
var _ring := {"shown": false, "zoom": 0, "speed": 16, "clock": 0, "count": 0}


func _begin() -> void:
	paint(0, "chase_groudon_palette")
	paint(1, "chase_kyogre_palette")
	paint(2, "chase_rayquaza_palette")
	paint(3, "chase_splash_palette")


func _run() -> void:
	match state:
		WAIT:
			if waited(8):
				_appear()
				fade(0, 16, 0)
		CRY:
			if _floating and waited(STARE_TIME):
				_swim = 0
				_groudon[0].start_anim(1)
		CHASE:
			if not waited(CHASE_TIME) and timer % FLASH_EVERY == 0:
				flash(0, 0)
		LEAVE:
			if left(4):
				music(0)
				_rayquaza.clear()
				state = QUIET
		QUIET:
			if waited(QUIET_TIME):
				finish()


func _appear() -> void: # `ChasesAway_CreateTrioSprites`.
	var near := Vector2i(1, 0)
	_groudon = [
		sprite("chase_groudon", SQUARE_64, 0, Vector2i(64, 120), [still(0), looped([0, 64, 0, 128], [48, 32])], near),
		sprite("chase_groudon_tail", SQUARE_16, 0, Vector2i(16, 130), [still(0)], near),
	]
	for piece: int in 3:
		_kyogre.append(sprite("chase_kyogre", SQUARE_32, 1, Vector2i(160 + piece * 32, 128), [still(piece * 16)], Vector2i(1, 1)))
	_rayquaza = [
		sprite("chase_rayquaza", SQUARE_64, 2, Vector2i(120, -65), [still(0), still(64), still(128), still(192)], near),
		sprite("chase_rayquaza_tail", SQUARE_32, 2, Vector2i(120, -113), [still(0), still(16), still(32), still(48)], near),
	]


func _beside() -> void:
	if _ring["shown"]:
		_step_ring()


func _move() -> void:
	if _rayquaza.is_empty():
		return
	if _push["speed"] > 0:
		_step_push()
	if _swim >= 0:
		_step_groudon()
		_step_kyogre()
	if _floating:
		_hover()
	else:
		_step_rayquaza()


func _step_push() -> void: # `SpriteCB_ChasesAway_DuoRingPush`.
	if _push["clock"] & 7 == 0:
		for piece: Gen3BattleSprite in _groudon:
			piece.x -= _push["speed"]
		for piece: Gen3BattleSprite in _kyogre:
			piece.x += _push["speed"]
		_push["steps"] += 1
		_push["speed"] -= _push["steps"]
	_push["clock"] += 1


func _step_groudon() -> void: # `SpriteCB_ChasesAway_GroudonLeave`: back on two of its pictures, down on the others.
	var anim: Gen3SpriteAnim = _groudon[0].anim
	var treads: bool = anim.cmd_index & 1 != 0
	_groudon[1].y2 = -2 if treads else 0
	for piece: Gen3BattleSprite in _groudon:
		if not treads and anim.delay % 12 == 0:
			piece.x -= 2
		elif treads and anim.delay & 15 == 0:
			piece.y += 1


func _step_kyogre() -> void: # `SpriteCB_ChasesAway_KyogreLeave`, once for its three sprites.
	if _swim == SINK_AT:
		for side: int in 2:
			sprite("chase_splash", FLAT_32, 3, Vector2i(SPLASHES[side], SPLASH_Y), [looped([0, 4, 8, 12, 16, 20], [8])], Vector2i(1, 0), {"h_flip": side})
	for piece: Gen3BattleSprite in _kyogre:
		if _swim & 3 == 0:
			piece.x2 = -1 if piece.x2 == 1 else 1
		piece.y2 = clampi((_swim - SINK_AT + 1) >> 4, 0, SINK)
	if _swim % 64 == 0:
		play(SE_WHIRLPOOL)
	_swim += 1


func _step_rayquaza() -> void: # `SpriteCB_ChasesAway_Rayquaza`.
	if _age <= DIVE_TIME:
		for piece: Gen3BattleSprite in _rayquaza:
			piece.y2 += 2
		if _age == DIVE_TIME:
			_pose(Pose.ARRIVING, TAIL_ARRIVING)
	elif _age <= SHOUT_AT:
		_arrive()
	elif _age == PUSH_AT:
		_push["speed"] = 4
	elif _age == HUSH_AT:
		for piece: Gen3BattleSprite in _rayquaza:
			piece.x2 = 0
		_hover()
		_pose(Pose.FLOATING, TAIL_FLOATING)
		_floating = true
		return
	if _age > SHOUT_AT and _age & 1 == 0:
		for piece: Gen3BattleSprite in _rayquaza:
			piece.x2 = -piece.x2
	_age += 1


func _arrive() -> void:
	if _age == ARRIVE_TIME:
		_float["mask"] = 7
		_float["peak"] = 3
	_hover()
	if _age < ARRIVE_TIME:
		if _float["by"] == 0:
			play(SE_MUGSHOT)
		elif _float["by"] == -3:
			_pose(Pose.FLOATING, TAIL_FLOATING)
	elif _age == SHOUT_AT:
		_pose(Pose.SHOUTING, TAIL_FLOATING)
		for piece: Gen3BattleSprite in _rayquaza:
			piece.x2 = 1
		cry(RAYQUAZA)
		_ring["shown"] = true


func _hover() -> void: # `SpriteCB_ChasesAway_RayquazaFloat`.
	if _float["clock"] & _float["mask"] == 0:
		for piece: Gen3BattleSprite in _rayquaza:
			piece.y2 += _float["by"]
		_float["by"] += _float["way"]
		if absi(_float["by"]) >= _float["peak"]:
			_float["by"] = clampi(_float["by"], -_float["peak"], _float["peak"])
			_float["way"] = -_float["way"]
	_float["clock"] += 1


func _pose(number: Pose, tail: Vector2i) -> void: # `ChasesAway_SetRayquazaAnim`.
	var body: Gen3BattleSprite = _rayquaza[0]
	var end: Gen3BattleSprite = _rayquaza[1]
	end.x = body.x + tail.x
	end.y = body.y + tail.y
	end.x2 = body.x2
	end.y2 = body.y2
	for piece: Gen3BattleSprite in _rayquaza:
		piece.start_anim(number)


func _step_ring() -> void: # `Task_ChasesAway_AnimateRing`, whose first frame only shows it.
	var time: int = _ring["clock"]
	_ring["clock"] += 1
	if time == 0:
		return
	if time == 9:
		play(SE_SLIDING_DOOR)
	if _ring["count"] == RINGS:
		_ring["shown"] = false
		return
	if _ring["zoom"] > 255:
		_ring["zoom"] = 0
	_ring["zoom"] += _ring["speed"]
	if (time - 1) % 3 == 0 and _ring["speed"] != 4:
		_ring["speed"] -= 2
	if _ring["zoom"] > 255:
		_ring["speed"] = 16
		_ring["count"] += 1
		_ring["clock"] = 1


func _draw(canvas: Gen3Canvas) -> void:
	canvas.draw(_sky(), Vector2i.ZERO)
	draw_sprites(canvas)
	if _ring["shown"] and _ring["clock"] > 0:
		canvas.draw_zoomed(cached("ring", _ring_image), RING_TEXEL, RING_AT, Gen3RayquazaFlight.FULL - int(_ring["zoom"]), VIEW)


func _sky() -> Image: # The ray over the clouds, which are alone behind it and alone in the flash.
	var turn: int = (clock - 1) / 16 % 6
	var share: int = turn if turn < 4 else 6 - turn
	return cached(["sky", lightning, share], func() -> Image:
		var out := Gen3Canvas.new()
		out.draw(lit("chase_map", "chase_tiles", "chase_palette", SCREEN), Vector2i.ZERO)
		out.add(cached(["light", share], func() -> Image: return Gen3Canvas.glow(layer("chase_light_map", "chase_tiles", "chase_palette", SCREEN), LIGHT[share][0], LIGHT[share][1])), VIEW)
		return out.image)


func _ring_image() -> Image:
	return Gen3Canvas.tilemap8(assets.bytes("chase_ring"), assets.bytes("chase_ring_map"), colors_of("chase_palette", assets), Vector2i(16, 16))
