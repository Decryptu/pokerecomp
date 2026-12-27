class_name Gen4ContestResultsPage
extends Gen4ContestPage
## The end of a full contest (`ov17_0224F4D4.c`, `ov17_02251D6C.c`): the cameras flash at the four, the points of the three
## rounds grow on a board, and the winner is shown.

const STAGE := Vector3i(23, 22, 35) ## Files: tiles, map and colours.
const HALL := Vector3i(19, 20, 34)
const TEXT_COLOURS := Vector2i(36, 13) ## The file, and the row here.
const FLOWER_ROWS: int = 3
const WORDS: int = 1 ## Backgrounds.
const GROUND: int = 3
const TEXT := Rect2i(2, 19, 27, 4)
const SHAPES_IN := Vector2i(33, 33)
const FIGURES: int = 1 ## The priority of the 3D scene.
const FIGURES_AT := Vector2i(44, 70)
const FIGURES_APART: int = 56
const TEXTS: Dictionary[StringName, int] = {&"diamond": 204, &"platinum": 218}
const JUDGED: int = 0
const PARTS: int = 1 ## The first of the three.
const WINNER: int = 4
const ONE_BY_ONE: int = 5
const BOARD_SONG: String = "SEQ_CO_KEKKA"
const WINNER_SONG: String = "SEQ_CO_FANFA"
const GROWS: Dictionary[StringName, StringName] = {&"diamond": &"SEQ_SE_DP_CON_034", &"platinum": &"SEQ_SE_PL_CON_034"}
const ROLL: StringName = &"SEQ_SE_DP_CON_033" ## Before a bar grows.
const ROLLS: int = 47
const RESTS: Array[int] = [61, 91, 16] ## Steps after each part.
const REST: int = 61
const ORDER: int = 5 ## Steps between two parts of the show: each is an order that goes through the link's queue, alone or not.
const PLACE_REST: int = 33
const SONG_FADE: int = 30
const FLASHES: Array[int] = [20, 35, 8, 30, 21, 25, 30, 15] ## Steps before each.
const FLASH: int = 4 ## Sixteenths of white.
const FLASH_STEPS: int = 6
const WINNER_FROM := Vector2i(296, 96)
const WINNER_X: int = 128
const WINNER_PACE: int = 8
const WHITE_STEPS: int = 90

var board: Gen4ContestBoard
var stage: Gen4Stage
var confetti: Gen4ContestConfetti
var _texts: PackedStringArray
var _figures: Array[Gen4Actor] = []
var _flowers: Gen4ContestFlowers
var _flashing: bool = false
var _flash: int = 0 ## Which of [constant FLASHES] is next,
var _since: int = 0 ## and the steps since the last one was over.
var _light: int = FLASH_STEPS ## Steps of the one that is seen.


func _init(of: Gen4SuperContest) -> void:
	super(of)
	_texts = data.gen4_text(TEXTS[of.family])
	_open_stage()
	art.tiles(bottom.layer(GROUND), HALL.x)
	art.map(bottom.layer(GROUND), HALL.y)
	art.colours(bottom.colours, HALL.z)
	begin(true, SHAPES_IN)
	sound(&"SEQ_SE_DP_CON_007")
	_run()


func _open_stage() -> void:
	art.tiles(top.layer(GROUND), STAGE.x)
	art.map(top.layer(GROUND), STAGE.y)
	art.colours(top.colours, STAGE.z)
	stage = Gen4Stage.on(top, FIGURES)
	for contestant: int in Gen4SuperContest.ENTRANTS:
		_figures.append(_add_figure(contestant))
	art.sprite_colours(top.sprite_colours, Gen4ContestFlowers.COLOURS, 0, FLOWER_ROWS)
	_flowers = Gen4ContestFlowers.new(art, top)
	_open_box()


func _add_figure(contestant: int) -> Gen4Actor: ## `ov17_02250744`
	var mon: Dictionary = contest.entrants[contestant]["mon"]
	var picture: Array = Gen4Pics.picture(data, mon)
	var out: Gen4Actor = stage.add(Gen4Actor.new(picture[0], Gen4Palette.new(Gen4Palette.ROW)))
	out.palette.put(picture[1])
	out.position = FIGURES_AT + Vector2i(Gen4ContestBoard.row_of(contestant) * FIGURES_APART, Gen4Pics.height(data, mon))
	return out


func _open_box() -> void:
	art.colours(top.colours, TEXT_COLOURS.x, TEXT_COLOURS.y, 1)
	box = top.window(WORDS, TEXT, TEXT_COLOURS.y)
	top.set_priority(WORDS, 0)
	box.fill(Gen4Font.PAPER)
	box.frame(data, Gen4Window.Frame.MESSAGE, int(state.options.get("frame", 0)))
	box.visible = false


func _animate() -> void:
	contest.random.next()
	_shine()
	if _flowers != null:
		_flowers.step()
	if board != null:
		board.step()
	if confetti != null:
		confetti.step()
	stage.step()


func _shine() -> void: ## `ov17_0223F774`
	if _light < FLASH_STEPS:
		_light += 1
		top.brightness = Gen4Wipe.brightness(FLASH, 0, _light, FLASH_STEPS)
	if _light == FLASH_STEPS and _flashing:
		_since += 1
		if _since > FLASHES[_flash]:
			_since = 0
			_flash = (_flash + 1) % FLASHES.size()
			_light = 0
			top.brightness = FLASH
			sound(&"SEQ_SE_DP_KATI")


func _run() -> void:
	await until(func() -> bool: return not fading())
	_flashing = true
	var results: Gen4ContestResults = contest.close_full()
	await wait(ORDER)
	box.visible = true
	await say(_texts[JUDGED])
	await wait()
	box.visible = false
	await wait(ORDER)
	await _show_board()
	await _announce(ONE_BY_ONE)
	await wait(REST)
	for part: int in results.bars.size():
		await _announce(PARTS + part)
		await wait(ORDER)
		await _grow(results, part)
		await wait(RESTS[part])
	await wait(ORDER)
	for place: int in range(Gen4SuperContest.ENTRANTS - 1, -1, -1):
		sound(&"SEQ_SE_DP_DECIDE")
		board.show_place(results.order[place], place)
		await wait(PLACE_REST)
	await _present(results.order[0])
	await _whiten()
	finish()


func _announce(line: int, words: Dictionary = {}) -> void:
	await wait(ORDER)
	await say(Gen4Text.filled(_texts[line], words))


func _show_board() -> void: ## `ov17_022523AC`
	_flashing = false
	await until(func() -> bool: return _light == FLASH_STEPS)
	fade(0, DARK)
	sounds.append({"kind": "fade_out_music", "frames": SONG_FADE, "volume": 0})
	await until(func() -> bool: return not fading())
	for figure: Gen4Actor in _figures:
		figure.shown = false
	_flowers.close()
	_flowers = null
	board = Gen4ContestBoard.new(contest, art, top)
	bottom.clear()
	box.visible = true
	box.fill(Gen4Font.PAPER)
	await until(func() -> bool: return not playing(&"music"))
	fade(DARK, 0)
	await until(func() -> bool: return not fading())
	music(BOARD_SONG)


func _grow(results: Gen4ContestResults, part: int) -> void: ## `ov17_02252858`: all four bars at once, a pixel a step.
	var lengths: PackedInt32Array = results.bars[part]
	var longest: int = Array(lengths).max()
	sound(ROLL)
	await wait(ROLLS)
	if longest > 0:
		sound(GROWS[contest.family])
	for length: int in range(1, longest + 1):
		for contestant: int in lengths.size():
			if length <= lengths[contestant]:
				board.draw_bar(contestant, part, results.before(contestant, part), length)
		await wait()
	await wait()
	if longest > 0:
		sound(&"SEQ_SE_DP_CON_032")
	sounds.append({"kind": "stop_sound", "id": ROLL})


func _present(winner: int) -> void: ## `ov17_0225266C`
	await _announce(WINNER, {0: str(Gen4SuperContest.ENTRANTS - winner), 1: contest.entrants[winner]["trainer"], 2: contest.nickname(winner)})
	await wait(ORDER)
	confetti = Gen4ContestConfetti.new(art, top, contest.random)
	music(WINNER_SONG)
	sound(&"SEQ_SE_DP_CON_007")
	var steps: int = 1
	while not board.widen_band(steps):
		steps += 1
		await wait()
	var figure: Gen4Actor = _figures[winner]
	figure.position = WINNER_FROM
	figure.shown = true
	while figure.position.x > WINNER_X:
		await wait()
		figure.position.x -= WINNER_PACE
	var mon: Dictionary = contest.entrants[winner]["mon"]
	sounds.append({"kind": "cry", "species": int(mon["species"]), "form": int(mon.get("form", 0)), "own": winner == Gen4SuperContest.PLAYER})
	await wait()
	await until(func() -> bool: return not playing(&"cry"))
	await wait(REST)


func _whiten() -> void: ## `ov17_022529C8`
	await wait(ORDER)
	fade(0, WHITE, WHITE_STEPS)
	sounds.append({"kind": "fade_out_music", "frames": WHITE_STEPS, "volume": 0})
	await until(func() -> bool: return not fading() and not playing(&"music"))
	await wait(REST)
