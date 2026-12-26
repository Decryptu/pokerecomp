class_name Gen4StarterBriefcase
extends Gen4StarterPage

## Rowan's briefcase on Route 201 (`choose_starter_app.c`, the same in Diamond and Pearl): it opens, the hand goes from
## a Poké Ball to another, and the Pokémon in it is shown in a white disc before the question. The lower screen stays black.

enum Stage { CLICK, OPEN, LOOK, EXPLAIN, NOW, READY, CHOOSE, CRY, ASK, ANSWER, HIDE, DONE, GONE }

const SPECIES: Array[int] = [387, 390, 393]
enum Text { EXPLAIN = 0, SURE = 1, NOW = 7 }
const BEHIND: int = 0x08C3 ## The colour nothing covers.
const OPENING_MODEL: int = 1
const OPEN_MODEL: int = 8
const GROUND_MODEL: int = 9
const FIRST_BALL: int = 2 ## Of the bodies.
const BALL_MODELS: int = 3 ## The first of three, each after its own movement.
const HAND: int = 10
const DISC: int = 14
const MESSAGE_COLOURS: int = 16
const PLACES: Array[Vector3] = [Vector3(-44, -4, 32), Vector3(0, -4, 62), Vector3(38, -4, 26)]
const SPOTS: Array[Vector2i] = [Vector2i(78, 55), Vector2i(130, 82), Vector2i(172, 50)] ## The hand's, over each.
const HALF_VIEW: int = 22 * 0xFFFF / 360
const NEAREST: float = 150.0
const FARTHEST: float = 900.0
const FAR: Array[int] = [-30 * 0xFFFF / 360, 300 * NdsFixed.ONE, 0] ## The camera's angle, its distance and how near what it looks at lies.
const CLOSE: Array[int] = [-50 * 0xFFFF / 360, 200 * NdsFixed.ONE, 36 * NdsFixed.ONE]
const MIDDLE := Vector2i(128, 96) ## Where the disc comes to rest.
const UNDER: int = 48 ## The hand, a Poké Ball is.
const SMALL: int = 1638 ## 0.4, the disc's size as it comes out of the Poké Ball.
const MOVE: int = 6
const HURRY: int = 2 ## How much faster the disc goes back.
const BOB: int = 32 ## Steps of the hand's way up and down,
const HEIGHT: int = 8 * NdsFixed.ONE ## and how far it goes.
const BEFORE: int = 45 ## Steps the briefcase stays shut, the fade's among them.
const REST: int = 8 ## Before the first text.
const BOX := Rect2i(4, 19, 23, 4)
const YES_NO := Vector2i(23, 12)
const WIDE: int = 5
const LAYER: int = 1

var _bodies: Array[Gen4TitleView.Body] = [] ## The briefcase as it opens, then open, and the three Poké Balls.
var _window: Gen4Window
var _menu: Gen4Menu
var _hand: Gen4Sprite
var _bob: int = 0 ## Of the hand's way, and how far it is on it.
var _lift: int = 0
var _camera := Gen4StarterMovement.new()
var _preview := Gen4StarterMovement.new()
var _picture: Gen4Actor
var _shown: bool = false


func _init(game_data: GameData, game_state: Gen4State) -> void:
	super(game_data, game_state)
	top.colours.set_colour(0, Gen4Palette.colour_of(BEHIND))
	_build_view()
	top.set_priority(LAYER, 0)
	top.layer(LAYER).visible = false
	_window = _box(top, LAYER, BOX, MESSAGE_COLOURS)
	top.sprite_colours.load(files, Gen4StarterView.ARCHIVE, HAND + 1)
	_hand = top.sprite(Gen4Cells.open(files, Gen4StarterView.ARCHIVE, HAND, HAND + 2, HAND + 3), 0, SPOTS[0], 1)
	_hand.visible = false
	var stand: Gen4Stage = Gen4Stage.on(top, 1)
	_picture = stand.add(Gen4Actor.new(null, Gen4Palette.new(Gen4Palette.ROW)))
	_picture.shown = false
	fade(DARK, 0)
	_go(Stage.CLICK, BEFORE)


func _build_view() -> void:
	view = Gen4StarterView.new(NEAREST, FARTHEST).over(top, 1)
	view.light([Vector3.DOWN, Vector3.DOWN])
	_bodies = [view.put(files, OPENING_MODEL, [OPENING_MODEL - 1]), view.put(files, OPEN_MODEL)]
	for index: int in CHOICES:
		var model: int = BALL_MODELS + index * 2
		_bodies.append(view.put(files, model, [model - 1], PLACES[index]))
	for body: Gen4TitleView.Body in _bodies.slice(1):
		body.place.visible = false
	var ground: Gen4TitleView.Body = view.put(files, GROUND_MODEL)
	ground.place.transform = Transform3D(Basis(Vector3.UP, PI) * Basis.from_scale(Vector3(3.5, 1.0, 3.5)), Vector3(0, -28, 40))
	_camera.now = PackedInt32Array(FAR)
	var disc: Dictionary = Nds2d.characters(files.unpacked(Gen4StarterView.ARCHIVE, DISC))
	var colours := Gen4Palette.new(Gen4Palette.ROW)
	colours.load(files, Gen4StarterView.ARCHIVE, DISC + 1)
	view.set_disc(disc["pixels"], int(disc["width"]) * Nds2d.TILE, colours.colour(1))


func step(pad: Gen4Pad) -> void: ## What the movements do is seen on the next step, as they come after the drawing in the main loop.
	_shown = _shown or _preview.running
	if not (_camera.running or _preview.running or _printing()):
		if _rest > 0:
			_rest -= 1
		else:
			_act(pad)
	_show()
	_camera.step()
	_preview.step()
	_lift = NdsFixed.times(NdsFixed.sine(0xFFFF * _bob / BOB), HEIGHT) >> NdsFixed.SHIFT
	_bob = (_bob + 1) % BOB
	_print(pad)


func _act(pad: Gen4Pad) -> void: ## `UpdateGraphics`, once what the stage waits for has come.
	match stage:
		Stage.CLICK:
			sound("SEQ_SE_DP_BAG_030")
			_go(Stage.OPEN)
		Stage.OPEN:
			_open()
		Stage.LOOK:
			_camera.start(PackedInt32Array(FAR), PackedInt32Array(CLOSE), MOVE)
			top.layer(LAYER).visible = true
			_go(Stage.EXPLAIN, REST)
		Stage.EXPLAIN:
			_read(Text.EXPLAIN, Stage.NOW)
		Stage.NOW:
			_read(Text.NOW, Stage.READY)
		Stage.READY:
			_hand.visible = true
			_go(Stage.CHOOSE)
		Stage.CHOOSE:
			_choose(pad)
		Stage.CRY:
			_cry(_inside(SPECIES[at]))
			_go(Stage.ASK)
		Stage.ASK:
			_write(_window, Text.SURE + at)
			_menu = Gen4Menu.yes_no(top, data, LAYER, YES_NO, WIDE)
			_go(Stage.ANSWER)
		Stage.ANSWER:
			_answer(pad)
		Stage.HIDE:
			_shown = false
			_write(_window, Text.NOW)
			_go(Stage.READY)
		Stage.DONE:
			fade(0, DARK)
			_go(Stage.GONE, FADED)
		Stage.GONE:
			finish({"species": SPECIES[at]})


func _open() -> void: ## `Advance3DGraphicsAnimationIfNotLastFrame`
	if _bodies[0].frame + 1 < _bodies[0].joints.frames:
		_bodies[0].frame += 1
		return
	for index: int in _bodies.size():
		_bodies[index].place.visible = index > 0
	_go(Stage.LOOK)


func _read(entry: int, then: Stage) -> void:
	_say(_window, entry)
	_printer.speed = Gen4Printer.SPEEDS[clampi(int(state.options.get("text_speed", 1)), 0, 2)]
	_printer.by_touch = false
	_go(then, 1)


func _choose(pad: Gen4Pad) -> void: ## The Poké Ball the hand is over rocks; the others stand still.
	var to: int = clampi(at + int(pad.hit(PokeButton.RIGHT)) - int(pad.hit(PokeButton.LEFT)), 0, CHOICES - 1)
	if to != at:
		at = to
		sound(SELECT)
	if pad.hit(PokeButton.A):
		sound(SELECT)
		_hand.visible = false
		_begin_preview()
		_go(Stage.CRY)
		return
	for index: int in CHOICES:
		var ball: Gen4TitleView.Body = _bodies[FIRST_BALL + index]
		ball.frame = (ball.frame + 1) % ball.joints.frames if index == at else 0


func _begin_preview() -> void: ## `StartPreviewWindowAndGraphicsMovements`
	var pictures: Array = Gen4Pics.of(data, _inside(SPECIES[at]), Gen4Mon.gender_of(data, _inside(SPECIES[at]), 0))
	_picture.palette.put(pictures[1])
	_picture.show_cells(pictures[0])
	_preview.start(PackedInt32Array([SPOTS[at].x, SPOTS[at].y + UNDER, SMALL]), PackedInt32Array([MIDDLE.x, MIDDLE.y, NdsFixed.ONE]), MOVE)


func _answer(pad: Gen4Pad) -> void:
	var told: int = _menu.step(pad)
	if _menu.heard:
		sound(SELECT)
	if told == Gen4Menu.NOTHING:
		return
	_menu.close()
	if told == 1:
		_go(Stage.DONE, 1)
	else:
		_preview.back(HURRY)
		_go(Stage.HIDE)


func _show() -> void: ## `DrawScene`
	view.look_down(_camera.now[0], HALF_VIEW, float(_camera.now[1]) / NdsFixed.ONE, Vector3(0, 0, float(_camera.now[2]) / NdsFixed.ONE))
	_hand.position = SPOTS[at] + Vector2i(0, _lift)
	_picture.shown = _shown
	view.show_disc(_picture.position, 0.0)
	if _shown:
		_picture.position = Vector2(_preview.now[0], _preview.now[1])
		_picture.scale = Vector2.ONE * (_preview.now[2] >> 4) / 256.0
		view.show_disc(_picture.position, float(_preview.now[2]) / NdsFixed.ONE)
