class_name Gen4ContestVisualPage
extends Gen4ContestPage
## What the public thinks of each contestant's looks (`ov17_0223CB1C.c`, `ov17_02247A48.c`).

const STAGE := Vector2i(23, 22) ## Files: tiles and map.
const HALL := Vector2i(19, 20)
const COLOURS: int = 35
const TEXT_COLOURS := Vector2i(36, 13) ## The file, and the row here.
const STAGE_COLOURS := Vector2i(37, 12)
const HALL_COLOURS: int = 34
const FLOWER_ROWS: int = 3
const HEART: Vector3i = Vector3i(67, 68, 69)
const HEART_COLOURS := Vector2i(8, 2) ## The file, and how many rows.
const WORDS: int = 1 ## Backgrounds.
const CURTAIN: int = 2
const GROUND: int = 3
const FIGURES: int = 1 ## The priority of the 3D scene.
const TEXT := Rect2i(2, 19, 27, 4)
const SHAPES_IN := Vector2i(27, 27)
const SHAPES_OUT := Vector2i(16, 36)
const TEXTS: Dictionary[StringName, int] = {&"diamond": 196, &"platinum": 209}
const BEGINS: int = 0
const ENTRY: int = 1 ## The first of the four.
const DANCE_NEXT: int = 5
const PRACTICE: int = 17
const WHOLE: int = 16
const WHITE_PACE: int = 7 ## Steps for each two sixteenths.
const DARK_ROWS: int = 13
const SPOT := Vector2i(128, 64)
const SHOWN: int = 11 ## Steps before the curtain moves.
const TEASES: int = 30 ## Steps that it goes slowly, and then rests.
const HEARTS_WAIT: int = 15
const HEART_PACE: int = 4
const HEARTS_REST: int = 31
const HEART_LIFE: int = 60
const HEART_SWAY: int = 8
const HEART_TURN: int = 6 ## Degrees.
const HEART_GONE: int = -32
const HEARTS_ABOUT := Vector2i(128, 96)
const HEARTS_WITHIN := Vector2i(96, 64)

var curtain: Gen4ContestCurtain
var stage: Gen4Stage
var flowers: Gen4ContestFlowers
var _texts: PackedStringArray
var _figure: Gen4DressUpFigure
var _palettes: Array[Gen4Palette]
var _base: Array[PackedByteArray] = [] ## Their own colours.
var _hearts: Array[Dictionary] = []
var _last := Vector2i.ZERO ## Where the last heart rose.


func _init(of: Gen4SuperContest) -> void:
	super(of)
	contest.judge_looks()
	_texts = data.gen4_text(TEXTS[of.family])
	_open_stage()
	art.tiles(bottom.layer(GROUND), HALL.x)
	art.map(bottom.layer(GROUND), HALL.y)
	art.colours(bottom.colours, HALL_COLOURS)
	art.sprite_colours(bottom.sprite_colours, HEART_COLOURS.x, 0, HEART_COLOURS.y)
	box = top.window(WORDS, TEXT, TEXT_COLOURS.y)
	top.set_priority(WORDS, 0)
	box.fill(Gen4Font.PAPER)
	box.frame(data, Gen4Window.Frame.MESSAGE, int(state.options.get("frame", 0)))
	box.visible = false
	_palettes = [top.colours, bottom.colours, top.sprite_colours]
	for palette: Gen4Palette in _palettes:
		_base.append(palette.bytes.duplicate())
	_whiten(WHOLE)
	begin(true, SHAPES_IN)
	sound(&"SEQ_SE_DP_DOOR_OPEN")
	_run()


func _open_stage() -> void:
	art.tiles(top.layer(GROUND), STAGE.x)
	art.map(top.layer(GROUND), STAGE.y)
	art.colours(top.colours, COLOURS)
	art.colours(top.colours, TEXT_COLOURS.x, TEXT_COLOURS.y, 1)
	art.colours(top.colours, STAGE_COLOURS.x, STAGE_COLOURS.y, 1)
	curtain = Gen4ContestCurtain.new(art, top.layer(CURTAIN))
	stage = Gen4Stage.on(top, FIGURES)
	art.sprite_colours(top.sprite_colours, Gen4ContestFlowers.COLOURS, 0, FLOWER_ROWS)
	flowers = Gen4ContestFlowers.new(art, top)


func _animate() -> void:
	contest.random.next()
	for heart: Dictionary in _hearts.duplicate():
		_float(heart)
	flowers.step()
	stage.step()


func _run() -> void:
	await until(func() -> bool: return not fading())
	sound(&"SEQ_SE_DP_CON_007")
	for left: int in range(WHOLE, -1, -2):
		_whiten(left)
		await wait(WHITE_PACE if left > 0 else 1)
	await _tell(PRACTICE if contest.practice() else BEGINS)
	for turn: int in Gen4SuperContest.ENTRANTS:
		var who: int = Gen4SuperContest.ENTRANTS - 1 - turn
		await _darken()
		await _tell(ENTRY + turn, {0: contest.entrants[who]["trainer"], 1: contest.nickname(who)})
		await _place(who)
		await _raise_curtain()
		await _cheer(who)
	sound(&"SEQ_SE_DP_CON_007")
	await until(func() -> bool: return _hearts.is_empty())
	if not contest.single():
		await _tell(DANCE_NEXT)
	end({}, SHAPES_OUT)


func _tell(line: int, words: Dictionary = {}) -> void: ## `ov17_02248DA4`
	box.visible = true
	await say(Gen4Text.filled(_texts[line], words))
	await wait()
	box.visible = false


func _whiten(sixteenths: int) -> void:
	for index: int in _palettes.size():
		_palettes[index].blend(1, Gen4Palette.WIDTH - 1, Color.WHITE, sixteenths, _base[index])


func _darken() -> void: ## `ov17_02248EC4`
	for dark: int in range(1, WHOLE + 1):
		_shade(dark)
		await wait()


func _shade(dark: int) -> void: ## All but what is said.
	top.colours.blend(0, DARK_ROWS * Gen4Palette.ROW, Color.BLACK, dark, _base[0])
	top.sprite_colours.blend(0, Gen4Palette.WIDTH, Color.BLACK, dark, _base[2])
	stage.modulate = Color.BLACK.lerp(Color.WHITE, 1.0 - dark / float(WHOLE))


func _place(who: int) -> void: ## `ov17_02247B00`: behind the curtain it is a shadow on it.
	if _figure != null:
		_figure.close()
	_figure = Gen4DressUpFigure.new(stage, data, contest.photos[who])
	_figure.at = SPOT + Vector2i(0, _figure.lower)
	_figure.settle()
	curtain.close()
	stage.shade = curtain.covers()
	await wait(3)
	_shade(0)
	sound(&"SEQ_SE_DP_CON_019")
	await wait(SHOWN)


func _raise_curtain() -> void: ## `ov17_02249014`: slowly at first, unless a button asks for it.
	var hold: int = 0
	for count: int in TEASES:
		await wait()
		if pad.hit(PokeButton.A) or pad.touched:
			break
		hold ^= 1
		if hold == 1:
			_roll()
		if count == TEASES - 1:
			await wait(TEASES)
	sound(&"SEQ_SE_DP_CON_020")
	while not curtain.up:
		_roll()
		await wait()


func _roll() -> void:
	curtain.roll()
	stage.shade = curtain.covers()


# --- Hearts ----------------------------------------------------------------------------------------------------

func _cheer(who: int) -> void: ## `ov17_02247F8C`: for how it feels, then for how it is dressed.
	var fit: int = Gen4SuperContest.condition_hearts(contest.condition[who], contest.rank)
	var all: int = fit + Gen4SuperContest.dress_hearts(contest.dress[who], contest.rank)
	sound(&"SEQ_SE_DP_CON_007")
	await wait(HEARTS_WAIT)
	for count: int in all:
		_last = _draw_place(count > 0)
		_add_heart(int(count >= fit))
		await wait(HEART_PACE)
	sound(&"SEQ_SE_DP_CON_007")
	await wait(HEARTS_REST)


func _draw_place(again: bool) -> Vector2i: ## Seldom twice in the same quarter.
	var random: Gen3Random = contest.random
	var off := Vector2i(random.next() % HEARTS_WITHIN.x, random.next() % HEARTS_WITHIN.y)
	var side := Vector2i(1 if random.next() & 1 else -1, 1 if random.next() & 1 else -1)
	var out: Vector2i = HEARTS_ABOUT + off * side
	var was: Vector2i = (_last - HEARTS_ABOUT).sign()
	var here: Vector2i = off.sign() * side
	if again and was.x * here.x > 0 and was.y * here.y > 0:
		if random.next() & 1:
			out.x = HEARTS_ABOUT.x - off.x * here.x
		else:
			out.y = HEARTS_ABOUT.y - off.y * here.y
	return out


func _add_heart(look: int) -> void: ## `ov17_022477B8`
	var sprite: Gen4Sprite = art.sprite(bottom, HEART, _last, 0, Vector2i(0, 10), look)
	_hearts.append({"sprite": sprite, "from": _last, "age": 0})
	sound(&"SEQ_SE_DP_CON_003")


func _float(heart: Dictionary) -> void: ## `ov17_02247840`
	var sprite: Gen4Sprite = heart["sprite"]
	var from: Vector2i = heart["from"]
	var age: int = heart["age"]
	if age >= HEART_LIFE or from.y - age <= HEART_GONE:
		sprite.queue_free()
		_hearts.erase(heart)
		return
	sprite.position = Vector2(from.x + int(sin(deg_to_rad(age * HEART_TURN)) * HEART_SWAY), from.y - age - 1)
	heart["age"] = age + 1
