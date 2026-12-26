class_name Gen4BallThrow
extends RefCounted

## A Poké Ball on the battlefield (`ov12_02235E94.c`): in a trainer's hand, in the air, letting a
## Pokémon out, calling it back or catching it. [method let_go] sends it off by itself; whoever
## made it waits for [member opened], [member landed] or [member busy] and closes it.

enum Flight { OPEN = 0, QUICK = 1, CATCH = 3 } ## What it does where it lands.

const SHOWING: Array[int] = [6, 1, 8, 3, 7, 5] ## The kind of throw, by battler type.
const CATCHING: Array[int] = [15, 15, 16, 16, 17, 17]
const MANNERS: Array = [[15, 5], [12, Gen4BallSparks.MUD], [13, Gen4BallSparks.BAIT], [15, Gen4BallSparks.PARK]] ## The kind and the ball of what is thrown from the Safari Zone's menu, and Pal Park's.
const STARTS: Array[Vector2] = [ ## By kind of throw.
	Vector2(64, 152), Vector2(192, 86), Vector2(40, 152), Vector2(216, 88), Vector2(80, 160), Vector2(176, 80), Vector2(10, 100), Vector2(10, 100), Vector2(10, 100),
	Vector2(64, 112), Vector2(64, 112), Vector2(64, 112), Vector2(64, 112), Vector2(64, 112), Vector2(230, 32), Vector2(-30, 160), Vector2(-30, 160), Vector2(-30, 160),
]
const GOALS: Dictionary = { ## Where to, how high above the line, in how many steps; the rest stay.
	6: [Vector2(64, 144), 48, 20], 7: [Vector2(80, 152), 48, 20], 8: [Vector2(40, 144), 48, 20], 9: [Vector2(192, 80), 48, 20],
	10: [Vector2(216, 82), 48, 20], 11: [Vector2(176, 74), 48, 20], 12: [Vector2(192, 64), 16, 12], 13: [Vector2(172, 86), 32, 16],
	14: [Vector2(128, 96), 32, 20], 15: [Vector2(192, 56), 64, 16], 16: [Vector2(216, 58), 64, 16], 17: [Vector2(176, 50), 64, 16],
}
const STAY: int = 12
const STILL: Array[int] = [1, 3, 5] ## These do not turn until they open.
const FALLEN: Array[int] = [12, 13] ## Bait and mud break without a flash.
const HANGS: Array[int] = [6, 7, 8] ## Out of a hand: they stop a moment at the top.
const HANG: int = 5
const LATE: int = 10 ## Steps past the middle when it turns faster and whitens.
const EIGHTH: float = PI / 4
const WHITE: int = 14
const ROLL: int = 0 ## Sequences.
const OPENS: int = 1
const OPENS_AT: int = 5
const OPEN_FRAME: int = 2
const OPENING: int = 16
const RECALL: Array = [[0, 2], [2, 2]] ## Frames, each after so many steps.
const FLASH_LATE: int = 2
const RECALLED: Array = [[2, 6], [1, 6], [0, 6]]
const SHRINKS: int = 23 ## Steps after it opened to a wild Pokémon.
const SHRINK: int = 0x20
const GOLD := Color(1.0, 27.0 / 31.0, 0.0)
const GLOW: int = 12
const GLOW_PACE: int = 3
const DARK: int = 10
const DARK_PACE: int = 7
const DROP: int = 32
const DROP_STEPS: int = 10
const BOUNCES: Array = [ ## How far down each step, and the ball's frame.
	[-7, 1], [-5, 0], [-3, 0], [-2, 0], [2, 0], [3, 0], [5, 0], [7, 1], [-5, 1], [-3, 0],
	[-2, 0], [2, 0], [3, 0], [5, 1], [-2, 0], [-1, 0], [1, 0], [2, 0], [-2, 1], [2, 1],
]
const BOUNCE_SOUNDS: Dictionary = {1: &"SEQ_SE_DP_KON", 8: &"SEQ_SE_DP_KON", 14: &"SEQ_SE_DP_KON2", 18: &"SEQ_SE_DP_KON3", 20: &"SEQ_SE_DP_KON4"}
const SHAKES: Array = [[-2, 0, 2, 2, 0, -2], [-1, 0, 1, 1, 0, -1], [-1, 0, 1, 1, 0, -1, 0, 0, 0, 0, 0]]
const SHAKE_WAIT: int = 14
const SHAKE_SOUND: int = 5
const REST: int = 12
const KNOCKED: Vector2 = Vector2(60, 180)
const KNOCK_RADIUS: int = 12
const FADE: int = 16

var view: Gen4BattleView
var kind: int
var ball: int
var row: int
var flight: int
var sprite: Gen4Sprite
var held: bool = true
var landed: bool = false
var opened: bool:
	get:
		return opened_at >= 0
var opened_at: int = -1 ## The step of [member Gen4BattleView.steps].
var busy: bool = true
var _colours: PackedByteArray
var _fading: bool = false


func _init(on: Gen4BattleView, throw_kind: int, number: int, does: int = Flight.OPEN) -> void:
	view = on
	kind = throw_kind
	ball = number
	flight = does
	var files: Gen4Files = view.page.files
	row = Gen4BallSparks.row_of(files, ball)
	var members: Array[int] = Gen4BallSparks.pictures(files, row)
	sprite = view.top.sprite(Gen4Cells.open(files, &"batt_obj", members[0], members[2], members[3]), ROLL, STARTS[kind], Gen4BattleView.SCENE_PRIORITY)
	_colours = Nds2d.palette(files.unpacked(&"batt_obj", members[1]))
	sprite.row = 0
	sprite.palette = Gen4Palette.new()
	sprite.palette.put(_colours)
	sprite.speed = 0.0 if kind in STILL else 1.0
	sprite.visible = false


static func at_foe(on: Gen4BattleView, manner: int) -> Gen4BallThrow: ## From the hand of a trainer in the Safari Zone or Pal Park.
	var thrown: Array = MANNERS[manner - 1]
	return Gen4BallThrow.new(on, thrown[0], thrown[1], Flight.OPEN if int(thrown[0]) in FALLEN else Flight.CATCH)


static func showing(on: Gen4BattleView, battler: int, look: Dictionary, does: int = Flight.OPEN) -> Gen4BallThrow: ## With a Pokémon of its trainer's in it.
	var type: int = on.type_of(battler)
	return Gen4BallThrow.new(on, type if does == Flight.QUICK else SHOWING[type], int(look.get("ball", 0)), does)


func is_ball() -> bool:
	return not kind in FALLEN


func at_hand(place: Vector2) -> void:
	sprite.visible = true
	sprite.position = place


func let_go(wait: int = 0) -> void:
	if not held:
		return
	held = false
	for count: int in wait:
		await view.stepped
	sprite.visible = true
	await _fly()
	landed = true
	if flight != Flight.CATCH:
		await _open()
		busy = false
		sprite.visible = false


func _fly() -> void:
	var goal: Array = GOALS.get(kind, [sprite.position, 0, STAY])
	var steps: int = goal[2]
	var from: Vector2 = sprite.position
	var turns: bool = GOALS.has(kind) and kind != 14
	if turns:
		sprite.rotation = EIGHTH * randi_range(10, 29)
	await view.stepped
	var count: int = 0
	var moved: int = 0
	while true:
		if turns:
			sprite.rotation += EIGHTH * (2 if count > steps / 2 + LATE else 1)
			if kind < 12 and count == steps / 2 + LATE:
				_whiten()
		count += 1
		if not (kind in HANGS and count > steps / 2 and count < steps / 2 + HANG):
			if moved == steps:
				break
			moved += 1
			_arc(from, goal[0], goal[1], float(moved) / steps)
		await view.stepped
	sprite.rotation = 0.0


func _arc(from: Vector2, to: Vector2, radius: int, share: float) -> void:
	sprite.position = (from.lerp(to, share) - Vector2(0, radius * sin(PI * share))).round()


func _open() -> void:
	if kind > 5 and not kind in FALLEN and kind != 14:
		while _fading:
			await view.stepped
		opened_at = view.steps
		return
	if ball == Gen4BallSparks.MUD:
		_sound(&"SEQ_SE_DP_W202B")
	await view.stepped
	sprite.play(OPENS)
	sprite.speed = 0.0 if flight == Flight.QUICK else 1.0
	for count: int in OPENING:
		await view.stepped
		if count == OPENS_AT:
			if flight == Flight.QUICK:
				sprite.set_frame(OPEN_FRAME)
			if not kind in FALLEN:
				_whiten()
			opened_at = view.steps
	while _fading:
		await view.stepped


func _blend(colour: Color, from: int, to: int, pace: int) -> void: ## Its colours, in sixteenths.
	_fading = true
	var now: int = from
	while true:
		sprite.palette.blend(0, Gen4Palette.ROW, colour, now, _colours)
		await view.stepped
		if now == to:
			break
		now = int(move_toward(now, to, pace))
	_fading = false


func _whiten() -> void: ## `PaletteFadeContext_New`: a task, which first runs in the next step.
	_fading = true
	await view.stepped
	await _blend(Color.WHITE, 0, WHITE, 2)


func _wait_steps(steps: int) -> void:
	for count: int in steps:
		await view.stepped


func _sound(id: StringName) -> void:
	view.sound(id, Gen4BattleView.PAN)


func recall() -> void: ## The Pokémon in front of it goes back in.
	held = false
	sprite.visible = true
	sprite.play(OPENS)
	sprite.speed = 0.0
	for frame: Array in RECALL:
		await _wait_steps(frame[1])
		sprite.set_frame(frame[0])
	var taken: Array[bool] = [false]
	_take_in(Gen4BallSparks.last_row(view.page.files), false, taken, FLASH_LATE)
	await _wait_steps(FLASH_LATE)
	for frame: Array in RECALLED:
		await _wait_steps(frame[1])
		sprite.set_frame(frame[0])
	while not taken[0]:
		await view.stepped
	busy = false
	sprite.visible = false


func _take_in(from_row: int, caught: bool, done: Array[bool], wait: int = 0) -> void:
	await _wait_steps(wait)
	await Gen4BallSparks.take_in(view, from_row, sprite.position, caught)
	done[0] = true


static func capture(on: Gen4BattleView, thrown: Dictionary) -> void: ## `BattleScript_CatchMonTask`; the ball of one that is caught stays.
	var from: int = thrown["battler"]
	var target: int = thrown["target"]
	if on.balls[from] == null:
		on.balls[from] = Gen4BallThrow.new(on, CATCHING[on.type_of(target)], Gen4BallSparks.ball_of(thrown["item"]), Flight.CATCH)
		on.balls[from].let_go()
		on.sound(&"SEQ_SE_DP_NAGERU")
	var it: Gen4BallThrow = on.balls[from]
	while not it.landed:
		await on.stepped
	if bool(thrown["blocked"]):
		await it._get_knocked_back()
		on.drop_ball(from)
		return
	await it._swallow(on.mons[target], target)
	await it._land()
	for shake: int in int(thrown["shakes"]):
		await it._shake(mini(shake, SHAKES.size() - 1))
	if bool(thrown["caught"]):
		await it._click()
	else:
		on.drop_ball(from)


func _get_knocked_back() -> void:
	_sound(&"SEQ_SE_DP_KON")
	var from: Vector2 = sprite.position
	for count: int in DROP_STEPS:
		sprite.rotation += EIGHTH
		_arc(from, KNOCKED, KNOCK_RADIUS, float(count + 1) / DROP_STEPS)
		await view.stepped


func _swallow(mon: Gen4BattleMon, battler: int) -> void:
	_sound(&"SEQ_SE_DP_BOWA4")
	sprite.play(OPENS)
	sprite.speed = 1.0
	var gone: Array[bool] = [mon == null]
	if mon != null:
		_shrink(mon, battler, gone)
	while sprite.playing and sprite.frame < OPEN_FRAME:
		await view.stepped
	sprite.speed = 0.0
	var taken: Array[bool] = [false]
	_take_in(row, false, taken)
	while not taken[0]:
		await view.stepped
	sprite.set_frame(0)
	while not gone[0]:
		await view.stepped


func _shrink(mon: Gen4BattleMon, battler: int, gone: Array[bool]) -> void: ## `Task_OpenCaptureBall`.
	await _wait_steps(SHRINKS)
	var rise: int = mon.picture_y
	while mon.stretch.x > 0:
		mon.stretch -= Vector2i(SHRINK, SHRINK)
		if rise > 0:
			rise -= 1
			mon.centre.y -= 1
		await view.stepped
	view.drop_mon(battler)
	gone[0] = true


func _land() -> void:
	await _blend(GOLD, 0, GLOW, GLOW_PACE)
	await _blend(GOLD, GLOW, 0, GLOW_PACE)
	var top: float = sprite.position.y
	for count: int in DROP_STEPS:
		sprite.position.y = roundf(top + DROP * float(count + 1) / DROP_STEPS)
		await view.stepped
	for count: int in BOUNCES.size():
		sprite.set_frame(BOUNCES[count][1])
		if BOUNCE_SOUNDS.has(count + 1):
			_sound(BOUNCE_SOUNDS[count + 1])
		sprite.position.y += int(BOUNCES[count][0])
		await view.stepped
	sprite.set_frame(0)


func _shake(which: int) -> void:
	await _wait_steps(SHAKE_WAIT + 1)
	var moves: Array = SHAKES[which]
	for count: int in moves.size():
		if count + 1 == SHAKE_SOUND:
			_sound(&"SEQ_SE_DP_BOWA")
		sprite.position.x += int(moves[count])
		sprite.rotation += deg_to_rad(int(moves[count]) * 2)
		await view.stepped
	sprite.rotation = 0.0
	await _wait_steps(REST)


func _click() -> void: ## It will not open again.
	await _wait_steps(REST)
	_sound(&"SEQ_SE_DP_GETTING")
	await _blend(Color.BLACK, 0, DARK, DARK_PACE)
	await Gen4BallSparks.take_in(view, row, sprite.position, true)


func vanish() -> void:
	await _blend(Color.BLACK, DARK, 0, DARK_PACE)
	for solid: int in range(FADE, -1, -1):
		sprite.modulate.a = float(solid) / FADE
		await view.stepped
	sprite.visible = false


func close() -> void:
	sprite.queue_free()
