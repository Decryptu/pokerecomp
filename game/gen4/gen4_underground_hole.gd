class_name Gen4UndergroundHole
extends RefCounted
## The player's ways through the hole that the Explorer Kit opens (`underground_map_transition.c`): a sprite of its own,
## that falls and rises across both screens.

const ARCHIVE: StringName = &"ugeffect_obj_graphic"
const CELLS: int = 5
const HOLE: Vector3i = Vector3i(8, 7, 6) ## Its tiles, cells and sequences, in the player's colours.
const PLAYER_AT := Vector2i(112, 69)
const HOLE_AT := Vector2i(112, 96)
const HEIGHT: int = 192
const ABOVE: int = -32 ## Where the player is out of the lower screen.
const PACE: int = 8 ## Pixels a frame.
const LEAP: int = 16 ## Pixels, and as many frames.
const LEAP_OUT: int = 32
const OPENS: int = 7 ## Frames.
const CLOSES: int = 8
const LANDED: int = 16
const CROUCHES: int = 8 ## Before the player spins away.
const WHITE_FROM: int = 108 ## The height on the upper screen at which everything turns white.
const FASTER: float = 819.0 / 4096.0
const FAST: float = 2.0
const SLOWER: float = 1638.0 / 4096.0
const FASTEST: float = 9.0
const LINGERS: int = 6

enum Turn { FALLS, SPINS }

var _shows: Gen4FieldShows
var _page: Gen4FieldPage
var _player: Gen4Sprite
var _hole: Gen4Sprite


func _init(shows: Gen4FieldShows) -> void:
	_shows = shows
	_page = shows.page


func _put_player(screen: Gen4Surface, at: Vector2i, turn: Turn) -> void:
	var first: int = 2 if _page.state.gender == 1 else 0
	screen.sprite_colours.load(_page.files, ARCHIVE, first + 1)
	_player = screen.sprite(Gen4Cells.open(_page.files, ARCHIVE, first, CELLS, CELLS - 1), turn, at, 0, 1)


func _put_hole(closing: bool) -> void:
	_hole = _page.top.sprite(Gen4Cells.open(_page.files, ARCHIVE, HOLE.x, HOLE.y, HOLE.z), int(closing), HOLE_AT, 0, 2)


func sink() -> void: ## `UndergroundMapTransition_EnterStartTask`
	_shows.body().hidden = true
	await _shows.ticked
	_put_player(_page.top, PLAYER_AT, Turn.FALLS)
	_put_hole(false)
	for frame: int in LEAP + 1:
		await _shows.ticked
		_player.position.y = PLAYER_AT.y - sin(PI * frame / LEAP) * LEAP
		_player.advance(1.0)
		if frame < OPENS:
			_hole.advance(1.0)
		if frame == LEAP - 1:
			_page.fade(0, Gen4Page.DARK)
	await _shows.wait_fade()
	_player.free()
	_hole.free()


func land() -> void: ## `UndergroundMapTransition_EnterArriveTask`
	_shows.body().hidden = true
	await _shows.ticked
	_put_player(_page.bottom, Vector2i(PLAYER_AT.x, 0), Turn.FALLS)
	_page.fade(Gen4Page.DARK, 0)
	_page.sound(&"SEQ_SE_DP_PYUU")
	await _fall(HEIGHT)
	_player.free()
	_put_player(_page.top, Vector2i(PLAYER_AT.x, ABOVE), Turn.FALLS)
	await _fall(PLAYER_AT.y)
	await _shows.wait_fade()
	_page.sound(&"SEQ_SE_PL_SUTYA2")
	await _shows.wait(LANDED)
	_shows.body().hidden = false
	await _shows.ticked
	_player.free()


func _fall(to: int) -> void:
	while _player.position.y < to:
		await _shows.ticked
		_player.position.y = minf(_player.position.y + PACE, to)
		_player.advance(1.0)


func rise() -> void: ## `UndergroundMapTransition_ExitStartTask`
	_shows.body().hidden = true
	await _shows.ticked
	_put_player(_page.top, PLAYER_AT, Turn.SPINS)
	_page.sound(&"SEQ_SE_DP_PYUU2")
	await _shows.wait(CROUCHES)
	var speed: float = 0.0
	while speed < FAST:
		await _shows.ticked
		speed += FASTER
		_player.advance(speed)
	await _fly(speed, ABOVE)
	_player.free()
	await _shows.ticked
	_put_player(_page.bottom, Vector2i(PLAYER_AT.x, HEIGHT), Turn.SPINS)
	await _fly(speed, WHITE_FROM - 1)
	_page.fade(0, Gen4Page.WHITE)
	await _fly(speed, 0)
	await _shows.wait_fade()
	_player.free()


func _fly(speed: float, to: int) -> void:
	while _player.position.y > to:
		await _shows.ticked
		_player.position.y -= PACE
		_player.advance(speed)


func emerge() -> void: ## `UndergroundMapTransition_ExitArriveTask`
	_shows.body().hidden = true
	_put_player(_page.top, PLAYER_AT, Turn.SPINS)
	_player.visible = false
	_put_hole(true)
	await _shows.ticked
	_page.fade(Gen4Page.WHITE, 0)
	await _shows.wait_fade()
	_page.sound(&"SEQ_SE_DP_GYURU")
	_player.visible = true
	for eighth: int in range(2, 9): ## Of half a turn: it is already on its way up.
		await _shows.ticked
		_player.position.y = PLAYER_AT.y - sin(PI * eighth / 8.0) * LEAP_OUT
		_player.advance(1.0)
	await _shows.ticked
	var speed: float = FASTEST
	while speed > 0.0:
		await _shows.ticked
		speed -= SLOWER
		_player.advance(maxf(speed, 0.0))
	await _shows.ticked
	_shows.body().hidden = false
	for frame: int in CLOSES:
		await _shows.ticked
		_hole.advance(1.0)
		if frame == LINGERS:
			_player.free()
	_hole.free()
