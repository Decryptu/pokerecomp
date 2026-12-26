class_name Gen4StarterMachine
extends Gen4StarterPage

## Professor Elm's machine (`choose_starter_app.c`), on the lower screen: a turntable with three Poké Balls, which
## the pad and the pen both turn. The one in front rocks and its Pokémon is on the upper screen; chosen, it comes nearer
## for the question, and opens when the answer is yes.

enum Stage { EXPLAIN, SURE, LISTEN, INPUT, TURN, NEARER, WOBBLE, AWAY, OPEN, WHITE, GONE }
enum Told { NONE, INSPECT, CLOCKWISE, COUNTER, CONFIRM, CHOOSE, BACK }
enum Choice { NONE, INSPECT, CONFIRM }
enum Rock { STILL, ROCK, OPENING }
enum Text { EXPLAIN = 0, SURE = 1, INSIDE = 4, DECIDE = 7, PRESS = 8 }

const SPECIES: Array[int] = [152, 155, 158]
const TABLE: int = 0 ## Members of the archive, as the numbers below.
const TURNTABLE: int = 1
const BALL: int = 2
const LIGHT: int = 3 ## What comes out of the Poké Ball,
const LIGHT_MOVES: int = 4 ## and how.
const BALL_OPENS: int = 5
const BALL_ROCKS: int = 6
const LAMPS: int = 7
const MESSAGE_COLOURS: int = 8
const FLOOR: Array[int] = [10, 11, 9, 3] ## A background's tiles, map and colours, and the row they go to.
const GLASS: Array[int] = [16, 17, 15, 4]
const HELP: Array[int] = [13, 14, 12, 3]
const GLASS_PARTS := Vector2i(5, 11) ## Sixteenths of it, and of what is under it.
const NEAREST: float = 4.0
const FARTHEST: float = 256.0
const FAR: Array[int] = [-9024, 4516, 100 * NdsFixed.ONE, 14 * NdsFixed.ONE] ## The camera's angle, half its view, its distance and how far aside it is.
const CLOSE: Array[int] = [-5600, 4132, 60 * NdsFixed.ONE, 12 * NdsFixed.ONE]
const EYE_LEVEL: float = 15.0
const MOVE: int = 8 ## Steps the camera and the Poké Ball take.
const FRONT := Vector3(0, 14, 32) ## The place of the Poké Ball that is looked at.
const HEART: float = 13.453 ## Its middle over that, which it leans about.
const LEAN: int = -5600
const TOUCHED: float = 13.0 ## How high over its place, and how wide, the pen feels a Poké Ball,
const TOUCHED_NEAR: float = 6.0 ## and how wide when it is near.
const THIRD: int = 0x10000 / 3
const TURN_PACE: int = 2048
const PITCH: int = -0x200
const SMALL_ROCKS: int = 80 ## The frame they start at, and
const BIG_ROCKS_END: int = 40 ## the one from which they can be gone over to.
const BEFORE: int = 8 ## Steps before the first text, the fade's among them.
const BOX := Rect2i(2, 19, 27, 4)
const HELP_BOX := Rect2i(1, 19, 29, 4)
const HELP_COLOURS := Vector3i(1, 2, 0)
const MIDDLE := Vector2i(128, 96)
const SCREEN := Vector2(255, 191)
const WHITE_TOP: int = 10 ## Steps of the upper screen's fade, and of the lower's.
const WHITE_BOTTOM: int = 16

var choice: Choice = Choice.NONE
var _rock: Rock = Rock.STILL
var _near: bool = false ## Whether the Poké Ball in front only rocks a little.
var _speed: int = 0
var _angle: int = 0 ## Of the turntable.
var _message: Gen4Window
var _help: Gen4Window
var _picture: Gen4Sprite
var _turntable: Gen4TitleView.Body
var _light: Gen4TitleView.Body
var _balls: Array[Gen4TitleView.Body] = []
var _camera := Gen4StarterMovement.new()
var _lean := Gen4StarterMovement.new() ## Of the Poké Ball in front, which it leans back by as it comes nearer.


func _init(game_data: GameData, game_state: Gen4State) -> void:
	super(game_data, game_state)
	_build_view()
	_message = _box(top, 0, BOX, MESSAGE_COLOURS)
	_lay(top, 1, 2, FLOOR)
	_lay(top, 2, 1, GLASS)
	top.layer(2).add_up(GLASS_PARTS.x, GLASS_PARTS.y)
	_picture = top.sprite(Gen4Cells.picture(PackedByteArray([0]), 1, 1), 0, MIDDLE)
	_picture.palette = Gen4Palette.new(Gen4Palette.ROW)
	_lay(bottom, 2, 1, HELP)
	bottom.set_priority(1, 0)
	_help = bottom.window(1, HELP_BOX)
	_help.palette.load(files, Gen4StarterView.ARCHIVE, MESSAGE_COLOURS)
	_write(_help, Text.DECIDE, HELP_COLOURS)
	_show_help(false)
	fade(DARK, 0)
	_go(Stage.EXPLAIN, BEFORE)


func _lay(screen: Gen4Surface, number: int, priority: int, from: Array[int]) -> void:
	var layer: Gen4Layer = screen.layer(number)
	layer.load_tiles(files, Gen4StarterView.ARCHIVE, from[0])
	layer.load_map(files, Gen4StarterView.ARCHIVE, from[1])
	layer.repaint(Rect2i(Vector2i.ZERO, Gen4Surface.SIZE / Nds2d.TILE), from[3])
	screen.colours.load(files, Gen4StarterView.ARCHIVE, from[2], from[3], 1)
	screen.set_priority(number, priority)


func _build_view() -> void:
	view = Gen4StarterView.new(NEAREST, FARTHEST).over(bottom, 2)
	_light = view.put(files, LIGHT, [LIGHT_MOVES], FRONT)
	_light.place.visible = false
	view.put(files, TABLE)
	_turntable = view.put(files, TURNTABLE, [LAMPS])
	for index: int in CHOICES:
		_balls.append(view.put(files, BALL, [BALL_ROCKS]))
	_camera.now = PackedInt32Array(FAR)
	_lean.now = PackedInt32Array([0])


func step(pad: Gen4Pad) -> void:
	if _rest > 0:
		_rest -= 1
	else:
		_act(pad)
	_animate()
	_show()
	_camera.step()
	_print(pad)


func _act(pad: Gen4Pad) -> void:
	match stage:
		Stage.EXPLAIN, Stage.SURE, Stage.LISTEN:
			_talk()
		Stage.INPUT:
			if not _camera.running:
				_answer(_read(pad))
		Stage.TURN:
			_turn()
		Stage.NEARER, Stage.AWAY:
			_lean.step()
			if not _lean.running:
				_go(Stage.WOBBLE if stage == Stage.NEARER else Stage.EXPLAIN)
		Stage.WOBBLE:
			if _balls[at].frame >= SMALL_ROCKS:
				choice = Choice.CONFIRM
				_go(Stage.SURE)
		_:
			_leave()


func _talk() -> void:
	if stage == Stage.LISTEN:
		if not _printing():
			_go(Stage.INPUT)
		return
	if _camera.running:
		return
	_say(_message, Text.EXPLAIN if stage == Stage.EXPLAIN else Text.SURE + at)
	_printer.hurry = false
	_printer.auto = true
	if stage == Stage.SURE:
		_write(_help, Text.PRESS, HELP_COLOURS)
	_show_help(stage == Stage.SURE)
	_go(Stage.LISTEN)


func _show_help(shown: bool) -> void:
	bottom.layer(1).visible = shown
	bottom.layer(2).visible = shown


func _read(pad: Gen4Pad) -> Told:
	var reach: float = TOUCHED_NEAR if choice == Choice.CONFIRM else TOUCHED
	return meant(pad, choice, at, touched_ball(pad.touch, view.camera.transform, _camera.now[1], at, reach) if pad.touched else -1)


static func meant(pad: Gen4Pad, seen: Choice, front: int, ball: int) -> Told: ## `getInput`: the buttons count only with the pen up, and the pen, over [param ball] or -1, only with no button down.
	if pad.touch == Gen4Pad.NO_TOUCH:
		return _pressed(pad, seen)
	if not pad.touched or not pad.held.is_empty():
		return Told.NONE
	if seen == Choice.CONFIRM:
		return Told.CHOOSE if ball == front else Told.BACK
	if ball < 0:
		return Told.NONE
	if ball == front:
		return Told.CONFIRM if seen == Choice.INSPECT else Told.INSPECT
	return Told.CLOCKWISE if (front + 1) % CHOICES == ball else Told.COUNTER


static func _pressed(pad: Gen4Pad, seen: Choice) -> Told:
	if pad.hit(PokeButton.A):
		return [Told.INSPECT, Told.CONFIRM, Told.CHOOSE][seen]
	if pad.hit(PokeButton.B):
		return Told.BACK if seen == Choice.CONFIRM else Told.NONE
	if seen == Choice.CONFIRM:
		return Told.NONE
	if pad.hit(PokeButton.LEFT):
		return Told.CLOCKWISE
	return Told.COUNTER if pad.hit(PokeButton.RIGHT) else Told.NONE


## `getTappedBallId`: the first Poké Ball whose middle the line under the pen passes within [param reach], or -1.
static func touched_ball(pen: Vector2i, eye: Transform3D, half_view: int, front: int, reach: float) -> int:
	var slope: float = NdsFixed.slope(half_view) / float(NdsFixed.ONE)
	var at_screen: Vector2 = Vector2(pen) * 2.0 / SCREEN - Vector2.ONE
	var way: Vector3 = (eye.basis * Vector3(at_screen.x * slope * Gen4MapViewCamera.ASPECT, -at_screen.y * slope, -1.0)).normalized()
	for ball: int in CHOICES:
		var middle: Vector3 = _place(posmod(ball - front, CHOICES)).origin + Vector3.UP * TOUCHED
		if (middle - eye.origin).cross(way).length() <= reach:
			return ball
	return -1


static func _place(behind: int) -> Transform3D: ## Of the Poké Ball so many thirds of the turntable behind the one in front.
	var turned := Basis(Vector3.UP, behind * THIRD * Gen4MapViewCamera.TURN)
	return Transform3D(turned, turned * FRONT)


func _answer(told: Told) -> void:
	match told:
		Told.INSPECT:
			_write(_help, Text.DECIDE, HELP_COLOURS)
			_inspect()
		Told.CLOCKWISE, Told.COUNTER:
			_speed = -TURN_PACE if told == Told.CLOCKWISE else TURN_PACE
			sounds.append({"kind": "sound", "id": "SEQ_SE_DP_DOOR10", "pitch": PITCH})
			_go(Stage.TURN)
		Told.CONFIRM:
			_show_help(false)
			_near = true
			_camera.start(PackedInt32Array(FAR), PackedInt32Array(CLOSE), MOVE, 1)
			_lean.start(PackedInt32Array([0]), PackedInt32Array([LEAN]), MOVE, 1)
			_go(Stage.NEARER)
		Told.BACK:
			_back_out()
		Told.CHOOSE:
			sound("SEQ_SE_DP_BOX01")
			_balls[at].joints = NdsModelJoints.parse(files.unpacked(Gen4StarterView.ARCHIVE, BALL_OPENS))
			_balls[at].frame = 0
			_light.place.visible = true
			_go(Stage.OPEN)


func _inspect() -> void: ## The Poké Ball in front, with what is in it.
	_rock = Rock.ROCK
	choice = Choice.INSPECT
	_write(_message, Text.INSIDE + at)
	_cry(_inside(SPECIES[at]))
	_show_help(true)
	var pictures: Array = Gen4Pics.of(data, _inside(SPECIES[at]), Gen4Mon.gender_of(data, _inside(SPECIES[at]), 0))
	_picture.palette.put(pictures[1])
	_picture.show_cells(pictures[0])
	_picture.visible = true


func _back_out() -> void:
	_rock = Rock.STILL
	_near = false
	choice = Choice.NONE
	_write(_help, Text.DECIDE, HELP_COLOURS)
	_show_help(false)
	_picture.visible = false
	_camera.start(PackedInt32Array(CLOSE), PackedInt32Array(FAR), MOVE, 1)
	_lean.start(PackedInt32Array([LEAN]), PackedInt32Array([0]), MOVE, 1)
	_go(Stage.AWAY)


func _turn() -> void: ## `updateBaseRotation`: a third of the way round, and the next Poké Ball is in front.
	_angle += _speed
	if absi(_angle) >= THIRD:
		_angle = 0
		at = posmod(at - signi(_speed), CHOICES)
		_inspect()
		_go(Stage.INPUT)


func _leave() -> void: ## The upper screen goes white, then the lower one.
	match stage:
		Stage.OPEN:
			fade(0, WHITE, WHITE_TOP, 1, Callable(), [top] as Array[Gen4Surface])
			_rock = Rock.OPENING
			_camera.start(PackedInt32Array(CLOSE), PackedInt32Array(FAR), MOVE, 1)
			sound("SEQ_SE_DP_W025")
			_go(Stage.WHITE, WHITE_TOP + 1)
		Stage.WHITE:
			fade(0, WHITE, WHITE_BOTTOM, 1, Callable(), [bottom] as Array[Gen4Surface])
			_go(Stage.GONE, WHITE_BOTTOM + 1)
		Stage.GONE:
			finish({"species": SPECIES[at]})


func _animate() -> void:
	_turntable.player.step()
	if _rock == Rock.OPENING:
		for body: Gen4TitleView.Body in [_balls[at], _light]:
			body.frame = mini(body.frame + 1, body.joints.frames - 1)
		return
	for index: int in CHOICES:
		var ball: Gen4TitleView.Body = _balls[index]
		ball.frame = rocked(ball.frame, ball.joints.frames, _near) if index == at and _rock == Rock.ROCK else 0


static func rocked(frame: int, frames: int, near: bool) -> int: ## `advance3dAnmFrameLooped`: two big rocks and two small ones, or small ones alone.
	frame += 1
	if near and frame == BIG_ROCKS_END or frame >= frames:
		return SMALL_ROCKS if near else 0
	return frame


func _show() -> void: ## `update3dObjectsMain`
	view.look_down(_camera.now[0], _camera.now[1], float(_camera.now[2]) / NdsFixed.ONE, Vector3(0, EYE_LEVEL, float(_camera.now[3]) / NdsFixed.ONE))
	var turned := Transform3D(Basis(Vector3.UP, _angle * Gen4MapViewCamera.TURN), Vector3.ZERO)
	_turntable.place.transform = turned
	for behind: int in range(1, CHOICES):
		_balls[(at + behind) % CHOICES].place.transform = turned * _place(behind)
	var lean := Basis(Vector3.RIGHT, _lean.now[0] * Gen4MapViewCamera.TURN)
	_balls[at].place.transform = turned * Transform3D(lean, FRONT + Vector3.UP * HEART - lean * (Vector3.UP * HEART))
