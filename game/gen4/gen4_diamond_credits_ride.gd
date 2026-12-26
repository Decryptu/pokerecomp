class_name Gen4DiamondCreditsRide
extends Gen4DiamondCreditsScene

## The player's ride in Diamond and Pearl's credits, over a ground that goes by. This one is the evening's
## (`ov84_021D88DC`); the day and the night change what is behind.

enum Hour { DAY, EVENING, NIGHT } ## The model of the ground in `ending`, and the sequence of the player.
const GROUND_MOVES: int = 3
const GROUND_AT := Vector3(0.0, -114.0, 0.0)
const GROUND_TURNED := Vector2i(0xA50, 0x50) ## About the second axis and the third, of 65536.
const GROUND_PRIORITY: int = 1
const FROM := Vector3(0.0, 0.0, 300.0)
const HALF_OF_VIEW: int = 22 * 0xFFFF / 360
const CLOSEST: float = 1.0
const REACH: float = 1000.0
const PLAYERS: Array[int] = [45, 49] ## Lucas' and Dawn's cells, with the sequences, the characters and the colours after them.
const PLAYER_AT := Vector2i(200, 144)
const SKY := Vector2i(4, 6) ## The maps of the bottom screen and of the top one.
const SKY_FROM: int = 0x100
const DRIFT: int = -0x36 ## 4096ths of a dot a step.
const LASTS: int = 1800

var _player: Gen4Sprite
var _ground: Gen4TitleView
var _drift: int = 0


func _init(owner: Gen4DiamondCreditsPage, hour: Hour = Hour.EVENING) -> void:
	super(owner)
	var first: int = PLAYERS[page.state.gender]
	page.bottom.sprite_colours.load(page.files, ARCHIVE, first + 3)
	_player = page.bottom.sprite(Gen4Cells.open(page.files, ARCHIVE, first + 2, first, first + 1), hour, PLAYER_AT)
	_player.speed = Gen4Sprite.SPEED
	page.under_names(_player)
	_ground = Gen4TitleView.on(page.bottom, GROUND_PRIORITY)
	_ground.camera.near = CLOSEST
	_ground.camera.far = REACH
	_ground.camera.set_half_view(HALF_OF_VIEW * Gen4MapViewCamera.TURN)
	_ground.look(FROM, Vector3.ZERO)
	var body: Gen4TitleView.Body = _ground.add(page.files, ARCHIVE, hour, [GROUND_MOVES], GROUND_AT)
	body.place.basis = Basis(Vector3.UP, GROUND_TURNED.x * Gen4MapViewCamera.TURN) * Basis(Vector3.BACK, GROUND_TURNED.y * Gen4MapViewCamera.TURN)
	_set_out()


func _set_out() -> void: ## The pictures behind.
	_lay(NEAR, SKY.x, SKY.y)
	_drift_by(0)


func move() -> void:
	_player.step()
	_ground.step()


func _drift_by(way: int) -> void:
	_drift += way
	_scroll(SKY_FROM + (_drift >> NdsFixed.SHIFT))


func run() -> bool:
	_drift_by(DRIFT)
	match _state:
		0:
			if _passed(LASTS):
				_go_dark()
		1:
			return page.darkened()
	return false


func close() -> void:
	page.under_names(null)
	_player.queue_free()
	_ground.queue_free()
	super()
