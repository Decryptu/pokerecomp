class_name Gen4SlotsStage
extends RefCounted

## The slot machine's lower screen: the ball that says how the spin will go, the friend who comes out of
## it for the bonus games, and what is counted there. [method play] starts one of its scenes.

enum Scene { NONE, BALL, BALL_GOES, FRIEND_COMES, MOONLIGHT, POINT, STAND, FAREWELL, DANCE, CHEER, BALL_RESTS, CHANGE }
enum Row { SYMBOLS, BALL, BURST, FRIEND, HAND, LABELS, ROUND } ## Of the sprites' colours.
const ARCHIVE: StringName = &"slot"
const Ball = Gen4SlotsActor.Ball
const Friend = Gen4SlotsActor.Friend
const PRIORITY: int = 2
const FIRST_BALL: int = 24 ## Four members a ball: characters, cells, animations and colours.
const FRIENDS: Array[Array] = [[48, 49, 50, 51], [52, 53, 54, 51], [48, 49, 50, 55]]
const FILE_HEAD: int = 0x18
const PARTS_AT: int = 0x24
const TILE_BYTES: int = 32
const BALL_LOADS: int = 3 ## Steps.
const FRIEND_LOADS: int = 1
const BURST_AT := Vector2i(128, 144)
const BURST_STEPS: int = 15
const HAND_X: int = -32
const HAND_Y: int = 228
const HAND_MOVES: Array[Vector4i] = [ ## Steps, which of the two (3 for both), and the way they go.
	Vector4i(7, 3, 0, 0),
	Vector4i(4, 1, -2, -4), Vector4i(4, 1, 2, 4), Vector4i(4, 2, -2, -4), Vector4i(4, 2, 2, 4),
	Vector4i(4, 1, -2, -4), Vector4i(4, 1, 2, 4), Vector4i(4, 2, -2, -4), Vector4i(4, 2, 2, 4),
	Vector4i(7, 3, 0, 0),
	Vector4i(4, 3, -2, -4), Vector4i(4, 3, 2, 4), Vector4i(4, 3, -2, -4), Vector4i(4, 3, 2, 4),
	Vector4i(1, 3, -8, -8),
]
const HANDS_UP: int = 8 ## Steps they take to come up, eight pixels each.
const MOON_WAIT: int = 48
const TOTAL_STEPS: int = 45
const CHANGE_STEPS: int = 30
const ROUND_STEPS: int = 60
const CLEFAIRY: int = 35

signal called(row: Dictionary) ## A sound or a cry.

var done: bool = false ## The scene is as far as the machine waits for.
var games: int = 0 ## Left of the round.
var coins: int = 0 ## Won since the friend came.
var rounds: int = 0
var order: Array[int] = [] ## What the friend points at, one [enum Gen4SlotsActor.Friend] after another.
var stopped: int = 0 ## Reels, for the friend to point at the next.
var counting: bool = false:
	set(value):
		counting = value
		for each: Gen4Sprite in _labels + _games + _coins:
			each.visible = value
var _counts: bool = false ## They come back with the next friend.
var _surface: Gen4Surface
var _files: Gen4Files
var _scenes: Dictionary[int, Array] = {}
var _scene: Array = []
var _at: int = 0
var _waited: int = 0
var _pointed: int = 0
var _ball_kind: int = 0
var _friend_kind: int = 0
var _ball: Gen4SlotsActor
var _friend: Gen4SlotsActor
var _burst: Gen4Sprite
var _burst_step: int = 0
var _hands: Array[Gen4Sprite] = []
var _hand_step: int = 0
var _hand_at := Vector2i.ZERO
var _labels: Array[Gen4Sprite] = []
var _games: Array[Gen4Sprite] = []
var _coins: Array[Gen4Sprite] = []
var _passing: Array[Array] = [] ## `[sprites, steps left]`
var _label_cells: Array[Gen4Cells] = []
var _digits: Gen4Cells
var _round_digits: Gen4Cells


func _init(surface: Gen4Surface, files: Gen4Files) -> void:
	_surface = surface
	_files = files
	for row: Array in [[Row.BURST, 47], [Row.HAND, 59], [Row.LABELS, 67], [Row.ROUND, 63]]:
		surface.sprite_colours.load(files, ARCHIVE, row[1], row[0], 1)
	_label_cells = [_cells(68, 69, 70), _cells(71, 72, 73)]
	_digits = _cells(64, 65, 66)
	_round_digits = _cells(60, 61, 62)
	_scenes = {
		Scene.NONE: [],
		Scene.BALL: [_make_ball, _drop_ball, _rock_ball],
		Scene.BALL_GOES: [_send_ball, _lose_ball],
		Scene.FRIEND_COMES: [_open_ball, _make_friend, _show_friend, _greet],
		Scene.MOONLIGHT: [_raise_hands, _wait_for_moon, _lower_hands],
		Scene.POINT: [_begin_pointing, _point],
		Scene.STAND: [_pose.bind(Friend.STAND)],
		Scene.FAREWELL: [_send_friend.bind(true), _lose_friend, _show_totals, _wait_and_send, _lose_ball],
		Scene.DANCE: [_pose.bind(Friend.DANCE)],
		Scene.CHEER: [_pose.bind(Friend.CHEER)],
		Scene.BALL_RESTS: [_rest_ball],
		Scene.CHANGE: [_send_friend.bind(false), _lose_friend, _wait_and_open, _make_friend, _show_friend, _greet],
	}


func _cells(characters: int, cell: int, animation: int) -> Gen4Cells:
	return Gen4Cells.open(_files, ARCHIVE, characters, cell, animation)


func _moving(characters: int, cell: int, animation: int) -> Gen4Cells: ## Of those whose cells are sent one at a time, each with its own part of the characters (`NNSG2dVramTransferData`).
	var out: Gen4Cells = _cells(characters, cell, animation)
	var file: PackedByteArray = _files.unpacked(ARCHIVE, cell)
	var table: int = FILE_HEAD + file.decode_u32(PARTS_AT)
	var rows: int = table + file.decode_u32(table + 4)
	for index: int in out.cells.size():
		for object: Dictionary in out.cells[index]:
			object["tile"] += file.decode_u32(rows + index * 8) / TILE_BYTES >> out.shift
	return out


func bring_ball(kind: int) -> void:
	_ball_kind = kind
	play(Scene.BALL)


func bring_friend(kind: int) -> void:
	_friend_kind = kind
	play(Scene.FRIEND_COMES)


func play(scene: Scene) -> void:
	_scene = _scenes[scene]
	_at = 0
	_waited = 0
	done = false


func step() -> void:
	if _at < _scene.size() and (_scene[_at] as Callable).call():
		_at += 1
	for actor: Gen4SlotsActor in [_ball, _friend]:
		if actor != null:
			actor.step()
			if actor.sound != &"":
				called.emit({"kind": "sound", "id": actor.sound})
	_step_burst()
	_step_hands()
	_step_counts()
	_surface.step_sprites()


func cry() -> void:
	called.emit({"kind": "cry", "species": CLEFAIRY})


func _over() -> bool: ## The scene's last word.
	done = true
	return true


func _long_enough(steps: int) -> bool:
	_waited += 1
	if _waited < steps:
		return false
	_waited = 0
	return true


# --- The ball --------------------------------------------------------------------------------------------------

func _make_ball() -> bool:
	var first: int = FIRST_BALL + _ball_kind * 4
	_surface.sprite_colours.load(_files, ARCHIVE, first + 3, Row.BALL, 1)
	_ball = _actor(_moving(first, first + 1, first + 2), Row.BALL, 7, BALL_LOADS)
	return true


func _actor(cells: Gen4Cells, row: Row, near: int, load_steps: int) -> Gen4SlotsActor:
	var sprite: Gen4Sprite = _surface.sprite(cells, 0, Vector2i(0, Gen4SlotsActor.HIDDEN_Y), PRIORITY, near)
	sprite.row = row
	return Gen4SlotsActor.new(sprite, load_steps)


func _drop_ball() -> bool:
	return _then(_ball, Ball.DROP)


func _then(actor: Gen4SlotsActor, what: int) -> bool: ## Once it is through with what it does.
	if not actor.done:
		return false
	actor.begin(what)
	return true


func _rock_ball() -> bool:
	return _then(_ball, Ball.ROCK) and _over()


func _rest_ball() -> bool:
	_ball.begin(Ball.REST)
	return _over()


func _send_ball() -> bool:
	_ball.begin(Ball.LEAVE)
	return true


func _open_ball() -> bool:
	_ball.begin(Ball.OPEN)
	return true


func _lose_ball() -> bool:
	if not _ball.done:
		return false
	_ball.close()
	_ball = null
	return _over()


# --- The friend ------------------------------------------------------------------------------------------------

func _make_friend() -> bool:
	if not _ball.done:
		return false
	var members: Array = FRIENDS[_friend_kind]
	_surface.sprite_colours.load(_files, ARCHIVE, members[3], Row.FRIEND, 1)
	_friend = _actor(_moving(members[0], members[1], members[2]), Row.FRIEND, 6, FRIEND_LOADS)
	_friend.cried.connect(cry)
	_begin_burst()
	counting = _counts
	return true


func _show_friend() -> bool:
	if not _then(_friend, Friend.APPEAR):
		return false
	_ball.sprite.visible = false
	return true


func _greet() -> bool:
	if not _friend.done:
		return false
	_end_burst()
	return _over()


func _send_friend(for_good: bool) -> bool:
	counting = false
	_counts = _counts and not for_good
	_begin_burst()
	_friend.begin(Friend.VANISH)
	return true


func _lose_friend() -> bool:
	if not _friend.done:
		return false
	_friend.close()
	_friend = null
	_end_burst()
	_ball.begin(Ball.BOUNCE)
	return true


func _pose(what: Friend) -> bool:
	_friend.begin(what)
	return _over()


func _begin_pointing() -> bool:
	_pointed = 0
	_friend.begin(order[0])
	return true


func _point() -> bool:
	if _pointed < order.size() - 1 and _pointed != stopped:
		_pointed = stopped
		if _pointed < order.size():
			_friend.begin(order[_pointed])
	return false


# --- The end of a round ----------------------------------------------------------------------------------------

func _show_totals() -> bool:
	if not _ball.done:
		return false
	for row: Array in [[0, 84, 112, rounds], [1, 68, 80, coins]]:
		var shown: Array[Gen4Sprite] = [_number(_label_cells[row[0]], 0, Vector2i(row[1], row[2]))]
		var digits: String = str(row[3])
		for place: int in digits.length():
			shown.append(_number(_digits, int(digits[-1 - place]), Vector2i(200 - 16 * place, row[2])))
		for each: Gen4Sprite in shown:
			each.scale = Vector2.ONE * 2.0
		_passing.append([shown, TOTAL_STEPS])
	return true


func _number(cells: Gen4Cells, sequence: int, at: Vector2i, row: Row = Row.LABELS) -> Gen4Sprite:
	var out: Gen4Sprite = _surface.sprite(cells, sequence, at, PRIORITY, 3)
	out.row = row
	return out


func _wait_and_send() -> bool:
	return _long_enough(TOTAL_STEPS) and _send_ball()


func _wait_and_open() -> bool:
	return _long_enough(CHANGE_STEPS) and _open_ball()


# --- What is behind and before them ----------------------------------------------------------------------------

func _begin_burst() -> void:
	_end_burst()
	_burst = _surface.sprite(_moving(44, 45, 46), 0, BURST_AT, PRIORITY, 5)
	_burst.row = Row.BURST
	_burst.visible = false
	_burst_step = 0


func _step_burst() -> void:
	if _burst != null:
		_burst.visible = _burst_step > 0
		_burst.speed = Gen4Sprite.SPEED if _burst_step > 0 else 0.0
		_burst_step += 1
		if _burst_step > BURST_STEPS + 1:
			_end_burst()


func _end_burst() -> void:
	if _burst != null:
		_burst.queue_free()
		_burst = null


func _raise_hands() -> bool:
	_friend.begin(Friend.STAND)
	var cells: Gen4Cells = _moving(56, 57, 58)
	for side: int in 2:
		var hand: Gen4Sprite = _surface.sprite(cells, 0, Vector2i(HAND_X, Gen4SlotsActor.HIDDEN_Y), PRIORITY, 4)
		hand.row = Row.HAND
		hand.flip_x = side == 1
		_hands.append(hand)
	_hand_step = -1
	_hand_at = Vector2i.ZERO
	return true


func _wait_for_moon() -> bool:
	if not _long_enough(MOON_WAIT):
		return false
	cry()
	_friend.begin(Friend.DANCE)
	return true


func _lower_hands() -> bool:
	if _hand_step < _hand_steps():
		return false
	_friend.begin(Friend.STAND)
	for hand: Gen4Sprite in _hands:
		hand.queue_free()
	_hands.clear()
	return _over()


static func _hand_steps() -> int:
	return HANDS_UP + HAND_MOVES.reduce(func(sum: int, move: Vector4i) -> int: return sum + move.x, 0)


func _step_hands() -> void:
	if _hands.is_empty():
		return
	_hand_step += 1
	if _hand_step <= 0 or _hand_step > _hand_steps():
		return
	var which: int = 3
	if _hand_step <= HANDS_UP:
		_hand_at = Vector2i(8 * _hand_step, 64 if _hand_step >= 7 else 8 * _hand_step)
	else:
		var left: int = _hand_step - HANDS_UP
		for move: Vector4i in HAND_MOVES:
			if left <= move.x:
				_hand_at += Vector2i(move.z, move.w)
				which = move.y
				break
			left -= move.x
	for side: int in 2:
		if which & 1 << side != 0:
			_hands[side].position = Vector2(HAND_X + _hand_at.x if side == 0 else Gen4Surface.SIZE.x - HAND_X - _hand_at.x, HAND_Y - _hand_at.y)


# --- The counts ------------------------------------------------------------------------------------------------

func begin_counts() -> void: ## `ov101_021D47B4`
	for each: Gen4Sprite in _labels + _games + _coins:
		each.queue_free()
	_labels = [_number(_label_cells[0], 0, Vector2i(24, 8)), _number(_label_cells[1], 0, Vector2i(200, 184))]
	_games = [_number(_digits, 0, Vector2i(52, 8)), _number(_digits, 0, Vector2i(60, 8))]
	_coins.clear()
	for place: int in 5:
		_coins.append(_number(_digits, 0, Vector2i(220 + 8 * place, 184)))
	_counts = true
	counting = true


func show_round() -> void: ## Its number, for two seconds.
	var digits: String = str(rounds)
	var shown: Array[Gen4Sprite] = []
	for place: int in digits.length():
		shown.append(_number(_round_digits, int(digits[place]), Vector2i(128 - 8 * (digits.length() - 1) + 16 * place, 32), Row.ROUND))
	_passing.append([shown, ROUND_STEPS])


func _step_counts() -> void:
	for passing: Array in _passing.duplicate():
		passing[1] -= 1
		if passing[1] < 0:
			for each: Gen4Sprite in passing[0]:
				each.queue_free()
			_passing.erase(passing)
	if not counting or _coins.is_empty():
		return
	var left: String = str(mini(games, 99))
	for place: int in _games.size():
		_games[place].visible = place < left.length()
		if place < left.length():
			_games[place].play(int(left[place]))
	for place: int in _coins.size():
		_coins[place].play(int(("%05d" % coins)[place]))
