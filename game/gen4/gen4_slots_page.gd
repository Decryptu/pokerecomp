class_name Gen4SlotsPage
extends Gen4Page

## A slot machine of the Game Corner (`overlay101`). Coins go from [member Gen4State.coins] and come back
## to it, and the best run of bonus rounds is kept for the attendant.

const Symbol = Gen4SlotsRules.Symbol
const Scene = Gen4SlotsStage.Scene
const Friend = Gen4SlotsActor.Friend
const PRICE: int = 3
const BONUS_PRICE: int = 1
const MOST_COINS: int = 50000
const GAMES: int = 15 ## Of a round.
const MOST_ROUNDS: int = 999
const FADE_STEPS: int = 8
const SPIN_STEPS: int = 7 ## Before a reel can be stopped.
const PAUSE: int = 7
const REPLAY_WAIT: int = 15
const PRIZE_WAIT: int = 30
const FRIEND_WAIT: int = 8
const SCENE: int = 66
const SCORE: int = 5
const ROUNDS_PLAYED: Dictionary[StringName, int] = {&"diamond": 13, &"platinum": 14} ## The record.
const BUTTONS: Array[int] = [PokeButton.Y, PokeButton.B, PokeButton.A]
const ORDERS: Array[Array] = [[0, 1, 2], [0, 2, 1], [1, 0, 2], [1, 2, 0], [2, 0, 1], [2, 1, 0]] ## The friend's, by `ov101_021D87A8.c`.
const POINTS: Array[int] = [Friend.POINT_Y, Friend.POINT_B, Friend.POINT_A]
const FIELD_MUSIC: StringName = &""
enum Say { TOO_FEW, FULL, NONE }
enum Next { LEAVE, PLAY, SPIN, HUNT, HUNT_SPIN, GAMES }
enum Pay { NOTHING, LINES, FLASHES, COINS }

signal stepped

var state: Gen4State
var rules: Gen4SlotsRules
var reels: Gen4SlotsReels
var lights: Gen4SlotsLights
var stage: Gen4SlotsStage
var view: Gen4SlotsView
var _pad: Gen4Pad
var _begun: bool = false
var _song: StringName = FIELD_MUSIC
var _next_song: StringName = FIELD_MUSIC
var _pay: Pay = Pay.NOTHING
var _due: int = 0 ## Coins that still fall.
var _paid_steps: int = 0
var _won: Dictionary = {} ## By the last spin.
var _in_bonus: bool = false
var _rounds: int = 0
var _best: int = 0


func _init(game_data: GameData, game_state: Gen4State, machine: int, random: Gen3Random = null) -> void:
	super(game_data)
	state = game_state
	if random == null:
		random = Gen3Random.new()
		random.value = randi()
	rules = Gen4SlotsRules.new(Gen4Tables.of(files, Gen4SlotsRules.TABLE), Gen4SlotsRules.kind_of(machine, int(state.extra.get("field", {}).get("daily", 0))), random)
	reels = Gen4SlotsReels.new(rules.strips(), random)
	view = Gen4SlotsView.new(self, reels)
	lights = Gen4SlotsLights.new(files, top.colours, bottom.colours)
	stage = Gen4SlotsStage.new(bottom, files)
	stage.called.connect(func(row: Dictionary) -> void: sounds.append(row))
	view.step(state.coins, _due)
	Gen4FieldRecords.score(state, Gen4Layout.family(data.id), SCORE)
	sounds.append({"kind": "scene", "scene": SCENE})
	fade(DARK, 0, FADE_STEPS, 1, func() -> void: _begun = true)
	_run()


func step(pad: Gen4Pad) -> void: ## The cartridge's sprites are seen a frame after the backgrounds' colours.
	_pad = pad
	stage.stopped = reels.stopped()
	stage.step()
	view.step(state.coins, _due)
	stepped.emit()
	reels.step()
	_step_pay()
	lights.step()
	_step_song()


func _wait(steps: int) -> void:
	for _index: int in steps:
		await stepped


func _run() -> void:
	while not _begun:
		await stepped
	await stepped
	var next: Next = Next.PLAY
	while next != Next.LEAVE:
		match next:
			Next.PLAY: next = Next.SPIN if await _insert(PRICE) else Next.LEAVE
			Next.SPIN: next = await _spin()
			Next.HUNT:
				stage.play(Scene.STAND)
				next = Next.HUNT_SPIN if await _insert(PRICE) else Next.LEAVE
			Next.HUNT_SPIN: next = await _hunt()
			Next.GAMES: next = await _bonus()
	lights.stop()
	_song_next(FIELD_MUSIC)
	state.coins = mini(state.coins, MOST_COINS)
	state.set_variable(Gen4FieldFlags.VAR_BONUS_WINS, _best)
	Gen4FieldRecords.add(state, ROUNDS_PLAYED[Gen4Layout.family(data.id)], _rounds)
	fade(0, DARK, FADE_STEPS, 1, fade.bind(0, DARK, FADE_STEPS, 1, finish, [top] as Array[Gen4Surface]), [bottom] as Array[Gen4Surface])


# --- A game ----------------------------------------------------------------------------------------------------

func _insert(coins: int) -> bool: ## False once the player has had enough, or has not enough.
	_due = 0
	for reel: int in Gen4SlotsReels.REELS:
		view.press(reel, false)
	lights.light_all(0)
	lights.play_show()
	if state.coins < coins or state.coins >= MOST_COINS:
		await _refuse(Say.NONE if state.coins == 0 else Say.TOO_FEW if state.coins < coins else Say.FULL)
		if state.coins < coins:
			return false
	while not _pad.hit(PokeButton.X):
		if _pad.hit(PokeButton.START):
			return false
		await stepped
	state.coins -= coins
	if _in_bonus:
		stage.coins = maxi(stage.coins - coins, 0)
	sound(&"SEQ_SE_DP_ZUKAN02")
	lights.stop_show()
	_light_lines()
	await stepped
	while not (_pad.hit(PokeButton.DOWN) or _pad.hit(PokeButton.X)):
		if _pad.hit(PokeButton.START):
			state.coins += coins
			return false
		await stepped
	return true


func _refuse(why: Say) -> void:
	view.say(why, int(state.options.get("frame", 0)))
	await stepped
	while not (_pad.hit(PokeButton.A) or _pad.hit(PokeButton.B)):
		await stepped
	view.hush()
	await stepped


func _light_lines() -> void: ## Those that a coin pays for.
	if _in_bonus:
		lights.light(Gen4SlotsReels.MIDDLE, Gen4SlotsLights.IN_BONUS)
	else:
		lights.light_all(Gen4SlotsLights.IN_PLAY)


func _turn(order: Array, stop_sound: StringName) -> void: ## The reels, until all three stand. Whoever stops them in another [param order] gets less help.
	for reel: int in Gen4SlotsReels.REELS:
		view.press(reel, false)
	_light_lines()
	reels.middle_only = _in_bonus
	reels.spin()
	sound(&"SEQ_SE_DP_OPEN2")
	await _wait(SPIN_STEPS)
	if _in_bonus:
		stage.play(Scene.POINT)
	while reels.stopped() < Gen4SlotsReels.REELS:
		for reel: int in Gen4SlotsReels.REELS:
			if reels.turning(reel) and _pad.hit(BUTTONS[reel]):
				_stop(reel, order, stop_sound)
				break
		await stepped
	while not reels.still():
		await stepped
	lights.light_all(0)
	_won = reels.won()


func _stop(reel: int, order: Array, stop_sound: StringName) -> void:
	if reel != order[reels.stopped()]:
		reels.easier = false
		if _in_bonus:
			reels.wish = Symbol.NONE
	view.press(reel, true)
	reels.stop(reel)
	sound(stop_sound)


func _mean(wish: Dictionary) -> void:
	reels.wish = wish.get("symbol", Symbol.NONE)
	reels.easier = reels.wish in Gen4SlotsRules.EASIER


func _spin() -> Next:
	var wish: Dictionary = rules.wish()
	_mean(wish)
	if not wish.is_empty():
		stage.bring_ball(Gen4SlotsRules.WISH_BALLS[wish["symbol"]] if rules.tells() else Gen4SlotsRules.PLAIN_BALL)
	await _turn(ORDERS[0], &"SEQ_SE_DP_UG_022")
	var symbol: int = _won["symbol"]
	if wish.get("bonus", false):
		await _meet(symbol)
		return Next.HUNT_SPIN if symbol == Symbol.REPLAY else Next.HUNT
	if symbol != Symbol.NONE:
		await _settle(REPLAY_WAIT if symbol == Symbol.REPLAY else PRIZE_WAIT, stage.play.bind(Scene.BALL_GOES))
	elif not wish.is_empty():
		stage.play(Scene.BALL_GOES)
		await _until_done()
	else:
		await _wait(PAUSE + 1)
	stage.play(Scene.NONE)
	return Next.SPIN if symbol == Symbol.REPLAY else Next.PLAY


func _meet(symbol: int) -> void: ## The ball opens.
	rules.draw_bonus()
	await _settle(PRIZE_WAIT if symbol not in [Symbol.NONE, Symbol.REPLAY] else FRIEND_WAIT, func() -> void:
		stage.bring_friend(rules.friend)
		_song_next(&"SEQ_SLOT_ATARI"))


func _settle(steps: int, then: Callable) -> void: ## What was won is paid while [param then] goes on.
	if _won["symbol"] != Symbol.NONE:
		_start_paying()
	stage.play(Scene.BALL_RESTS)
	await _wait(steps)
	then.call()
	await _until_done()


func _until_done() -> void: ## With the scene and the coins.
	await stepped
	while _pay != Pay.NOTHING or not stage.done:
		await stepped


# --- The bonus -------------------------------------------------------------------------------------------------

func _hunt() -> Next: ## The friend dances for a jackpot.
	var wish: Dictionary = rules.bonus_wish()
	_mean(wish)
	stage.play(Scene.DANCE)
	await _turn(ORDERS[0], &"SEQ_SE_DP_UG_022")
	if _won["symbol"] == Symbol.NONE:
		stage.play(Scene.STAND)
		await _wait(PAUSE)
		return Next.HUNT
	_start_paying()
	stage.play(Scene.CHEER)
	if wish.has("jackpot"):
		lights.night_falls()
		_song_next(&"SEQ_SLOT_OOATARI")
		view.drop_prize(_won["symbol"], _won["lines"][0])
	elif _won["symbol"] == Symbol.REPLAY:
		await _wait(REPLAY_WAIT)
	await _until_done()
	stage.play(Scene.STAND)
	if wish.has("jackpot"):
		view.drop_nothing()
		return Next.GAMES
	return Next.HUNT_SPIN if _won["symbol"] == Symbol.REPLAY else Next.HUNT


func _bonus() -> Next: ## Rounds of fifteen games on the middle line, until the friend is tired.
	stage.rounds = 0
	stage.coins = 0
	stage.begin_counts()
	_in_bonus = true
	while true:
		var flashes: Dictionary = {}
		var last: bool = await _round(flashes)
		if flashes.has("left"):
			return Next.LEAVE
		if last and not flashes.has("white"):
			break
		rules.tire(flashes.get("red", false))
		var mood: int = rules.mood()
		match 2 if flashes.has("white") else mood:
			0:
				stage.cry()
				await stepped
			1:
				stage.play(Scene.CHANGE)
				await _until_done()
			2:
				stage.play(Scene.MOONLIGHT)
				await _until_done()
	stage.play(Scene.FAREWELL)
	await _until_done()
	_in_bonus = false
	_best = maxi(_best, stage.rounds)
	_song_next(FIELD_MUSIC)
	lights.day_breaks()
	return Next.PLAY


func _round(flashes: Dictionary) -> bool: ## Whether it was the last. Notes in [param flashes] a `white` one, a `red` one and whether it was won, and that the player `left`.
	_rounds += 1
	stage.rounds = mini(stage.rounds + 1, MOST_ROUNDS)
	stage.show_round()
	stage.games = GAMES + 1
	var last: bool = not rules.goes_on()
	while stage.games > 1:
		stage.games -= 1
		stage.play(Scene.STAND)
		if not await _insert(BONUS_PRICE):
			flashes["left"] = true
			return last
		await _game(flashes)
	stage.games = 0
	return last


func _game(flashes: Dictionary) -> void:
	_mean({"symbol": Symbol.REPLAY})
	var order: Array = ORDERS[rules.random.next() % ORDERS.size()]
	stage.order.assign(order.map(func(reel: int) -> int: return POINTS[reel]))
	var red: bool = flashes.is_empty() and rules.red_flash()
	if red:
		_flash(flashes, "red")
	elif flashes.is_empty() and rules.white_flash():
		_flash(flashes, "white")
	await _turn(order, &"SEQ_SE_DP_SELECT")
	if _won["symbol"] == Symbol.NONE:
		stage.play(Scene.STAND)
		await stepped
		return
	if red:
		flashes["red"] = true
	_start_paying()
	stage.play(Scene.CHEER)
	await _until_done()
	stage.play(Scene.STAND)


func _flash(flashes: Dictionary, colour: String) -> void:
	flashes[colour] = colour == "white"
	lights.flash(colour == "red")
	sound(&"SEQ_SE_DP_025")


# --- Coins and music -------------------------------------------------------------------------------------------

func _start_paying() -> void: ## `ov101_021D4614`
	_due = rules.price(_won["symbol"], _in_bonus) * (_won["lines"] as Array).size()
	_paid_steps = 0
	_pay = Pay.LINES


func _step_pay() -> void:
	match _pay:
		Pay.LINES:
			var lines: Array[int] = []
			lines.assign((_won["lines"] as Array).slice(0, 2))
			lights.win(lines, _due > 0)
			_pay = Pay.FLASHES
		Pay.FLASHES:
			if lights.shown():
				_pay = Pay.COINS
				_drop_coins()
		Pay.COINS: _drop_coins()


func _drop_coins() -> void: ## One by one, faster while a button is held and all at once with X.
	if _due == 0 or _pad.hit(PokeButton.X):
		_take(_due)
		lights.end_win()
		_pay = Pay.NOTHING
		return
	_paid_steps += 1
	var hurried: bool = [PokeButton.A, PokeButton.B, PokeButton.X, PokeButton.Y].any(func(button: int) -> bool: return _pad.down(button))
	if _paid_steps % (2 if hurried else 4) == 0:
		_take(1)


func _take(coins: int) -> void:
	sound(&"SEQ_SE_DP_DENSI16")
	_due -= coins
	state.coins = mini(state.coins + coins, MOST_COINS)
	if _in_bonus:
		stage.coins += coins


func _song_next(song: StringName) -> void: ## The field's own goes on where it was.
	_next_song = song


func _step_song() -> void:
	if _next_song == _song:
		return
	if _song == FIELD_MUSIC:
		sounds.append({"kind": "pause_music", "player": Gen4AudioEngine.Player.FIELD})
	else:
		sounds.append({"kind": "stop_music"})
	if _next_song == FIELD_MUSIC:
		sounds.append({"kind": "resume_music", "player": Gen4AudioEngine.Player.FIELD})
	else:
		music(_next_song)
	_song = _next_song
