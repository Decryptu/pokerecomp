class_name Gen4FieldTravelFly
extends RefCounted

## The bird of Fly (`hm_cut_in.c`): it leaves its ball, comes back for the player and carries them off; on the other
## side it sets them down and returns to the ball. It flies along `base + (cos, sin) * path`, whole pixels at a time.

enum Stage { AWAY, GONE, FETCHING, TAKEN } ## `subState`: 0, 2, 1, 3.

const HAND := Vector2(136.0, 88.0)
const SHOULDERS := Vector2(128.0, 104.0)
const LANDING := Vector2(128.0, 111.0)
const LANDED_HAND := Vector2(136.0, 79.0)
const LIFTED: Array[int] = [-12, -16, -20, -24, -26, -28, -28, -28, -26, -24, -22, -20] ## `PushPlayer_MoveUpSignificantlyYDeltas`
const SET_DOWN: Array[int] = [-4, -6, -7, -8] ## `PushPlayer_MoveUpSlightlyYDeltas`
const NEARER: float = -120.0
const ROLL: int = 12
const LANDING_ORDER: int = 4 ## The bird's, behind the player.

var stage: Stage = Stage.AWAY
var bird: Gen4Sprite
var player: Gen4Sprite
var _shows: Gen4FieldShows
var _page: Gen4FieldPage
var _move := Callable()
var _base := Vector2.ZERO
var _path: float = 0.0
var _pace: float = 0.0
var _angle: float = 0.0
var _count: int = 0
var _hang: float = 0.0 ## How far under the bird the player's middle is.
var _pushes: Array[int] = []
var _pushed_from: float = 0.0


func _init(shows: Gen4FieldShows) -> void:
	_shows = shows
	_page = shows.page


func step() -> void:
	if _move.is_valid():
		_move.call()
	if not _pushes.is_empty():
		player.position.y = _pushed_from + _pushes.pop_front()


func close() -> void:
	_move = Callable()
	bird.queue_free()


func release_bird() -> void: ## `Fly_InitBirdSpritePos`
	_make_bird()
	_begin(HAND, 0.0, 2.0, 180.0)
	_pose(0.25, 60.0)
	bird.position = HAND
	stage = Stage.AWAY
	_move = _rise


func fetch(rider: Gen4Sprite) -> void: ## `Fly_PrepareBirdForDescent`
	player = rider
	if bird == null:
		_make_bird()
	_begin(SHOULDERS, 192.0, 32.0, 225.0)
	_pose(1.25, 315.0)
	_fly(315.0)
	bird.show()
	_shows.hold_camera()
	_shows.roll(NEARER, ROLL)
	stage = Stage.FETCHING
	_move = _descend


func land() -> void: ## `SysTask_FlyLanding`
	_shows.body().hidden = true
	await _shows.wait(2)
	player = Gen4FieldCutIn.player_sprite(_page, _page.state.gender)
	player.play(Gen4FieldCutIn.Pose.FROM_AFAR)
	player.scale = Vector2.ONE * 2.0
	_make_bird(LANDING_ORDER)
	_begin(LANDING, 192.0, 32.0, 45.0)
	_pose(2.0, 350.0)
	_fly(45.0)
	player.position = bird.position - Vector2(0.0, 18.0)
	_shows.hold_camera()
	_shows.roll(NEARER, ROLL)
	_page.fade(Gen4Page.WHITE, 0, Gen4FieldShows.FADE_STEPS)
	_move = _bring
	while _move.is_valid():
		await _shows.ticked
		step()
	bird.hide()
	player.play(Gen4FieldCutIn.Pose.HIDDEN_BALL)
	await _shows.wait(20)
	_begin(LANDED_HAND, 128.0, 2.0, 315.0)
	_pose(1.0, 0.0)
	bird.position = LANDED_HAND
	bird.show()
	player.play(Gen4FieldCutIn.Pose.THROW)
	player.speed = Gen4Sprite.SPEED
	_move = _return
	while _move.is_valid():
		step()
		await _shows.ticked
	bird.hide()
	await _shows.wait(7)
	player.play(Gen4FieldCutIn.Pose.HIDDEN_BALL)
	_shows.body().hidden = false
	await _shows.wait(2)
	player.hide()
	await _shows.wait(6)
	while _shows.rolling():
		await _shows.ticked
	close()
	player.queue_free()


func _make_bird(order: int = Gen4FieldCutIn.BIRD_ORDER) -> void:
	var own: Dictionary = Gen4FieldCutIn.members(_page.data)
	bird = Gen4FieldCutIn.sprite(_page, own["bird"], own["colours"][0], order)


func _begin(base: Vector2, path: float, pace: float, angle: float) -> void:
	_base = base
	_path = path
	_pace = pace
	_angle = angle
	_count = 0


func _pose(size: float, degrees: float) -> void:
	bird.scale = Vector2.ONE * size
	bird.rotation = deg_to_rad(degrees)


func _fly(across: float, down: float = _angle) -> void:
	bird.position = (_base + Vector2(cos(deg_to_rad(across)), sin(deg_to_rad(down))) * floorf(_path)).floor()


func _grow(sprite: Gen4Sprite, by: float, end: float) -> void:
	sprite.scale = Vector2.ONE * (minf(sprite.scale.x + by, end) if by > 0.0 else maxf(sprite.scale.x + by, end))


func _turn(by: float, end: float) -> void:
	bird.rotation = deg_to_rad(minf(rad_to_deg(bird.rotation) + by, end) if by > 0.0 else maxf(rad_to_deg(bird.rotation) + by, end))


func _rise() -> void: ## `FlyAwayAscendFromPokeball_AscendAnim`
	_path += _pace
	_pace = _pace + 4.0 if _pace < 16.0 else _pace
	_fly(315.0)
	_angle = _angle + 4.0 if _angle < 270.0 else _angle
	_grow(bird, 0.125, 1.0)
	_turn(-6.0, 0.0)
	if bird.position.y < -64.0:
		bird.hide()
		_leave()


func _leave() -> void:
	_move = Callable()
	stage = Stage.GONE


func _descend() -> void: ## `FlyPickUpPlayer_DescendToCenter`
	_path = maxf(_path - _pace, 0.0)
	_pace = maxf(_pace - 1.5 if _pace > 0.5 else _pace, 1.0)
	_fly(315.0)
	_angle = _angle + 4.0 if _angle < 270.0 else _angle
	_grow(bird, 0.0625, 1.5)
	_turn(8.0, 360.0)
	_count += 1
	if _count == 12:
		player.play(Gen4FieldCutIn.Pose.PICKED_UP)
		_push(LIFTED)
	_grow(player, 0.03125, 1.25)
	if _path == 0.0:
		_move = _take


func _push(by: Array[int]) -> void:
	_pushes = by.duplicate()
	_pushed_from = player.position.y


func _take() -> void: ## `FlyPickUpPlayer_PrepareForTakeoff`
	player.play(Gen4FieldCutIn.Pose.CARRIED)
	player.show()
	_shows.body().hidden = true
	_pushes.clear()
	_hang = player.position.y - bird.position.y
	_shows.roll_back(ROLL)
	_begin(_base, 0.0, 0.5, 128.0)
	stage = Stage.TAKEN
	_move = _carry
	_carry()


func _carry() -> void: ## `FlyPickUpPlayer_AscendToBottomLeft`
	_path += _pace
	_pace = minf(_pace + 1.0, 16.0)
	_fly(_angle, 128.0)
	_angle = minf(_angle + 1.0, 135.0)
	_grow(bird, 0.0625, 2.0)
	_hang -= 1.0
	player.position = bird.position + Vector2(0.0, _hang)
	_grow(player, 0.0625, 2.0)
	if bird.position.y >= (230.0 if _page.field.is_heartgold() else 240.0): # `ov02_0224B158`
		_leave()


func _bring() -> void: ## `FlyLanding_SetUpSprites`
	_path = maxf(_path - _pace, 0.0)
	_pace = maxf(_pace - 1.75 if _pace > 0.5 else _pace, 1.0)
	_fly(45.0)
	_angle = _angle + 4.0 if _angle < 90.0 else _angle
	_grow(bird, -0.25, 1.0)
	player.scale = bird.scale
	player.position = bird.position - Vector2(0.0, 18.0)
	if _path == 0.0:
		_move = _set_down


func _set_down() -> void: ## `FlyLanding_SetUpEnv`
	player.play(Gen4FieldCutIn.Pose.SET_DOWN)
	_push(SET_DOWN)
	_shows.roll_back(ROLL)
	_begin(_base, 0.0, 1.5, 128.0)
	_move = _fly_off
	_fly_off()


func _fly_off() -> void: ## `FlyLanding_FlyUpLeft`
	_path += _pace
	_pace = minf(_pace + 1.0, 16.0)
	_fly(_angle, -128.0)
	_angle = minf(_angle + 1.0, 160.0)
	bird.rotation += deg_to_rad(2.0)
	if bird.position.y <= -16.0:
		_move = Callable()


func _return() -> void: ## `FlyLandingAnim_FlyIntoPokeball`
	_path = maxf(_path - _pace, 0.0)
	_pace = _pace + 2.0 if _pace < 16.0 else _pace
	_fly(315.0)
	_grow(bird, -0.125, 0.25)
	_turn(6.0, 60.0)
	if _path == 0.0:
		_move = Callable()
