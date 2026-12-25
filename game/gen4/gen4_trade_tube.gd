class_name Gen4TradeTube
extends RefCounted

## The tube a ball leaves through and comes out of (`tube_phase.c`, `pokemon_reveal_phase.c`), behind both screens: how
## it draws near, the lights that run along it and the streaks of a ball's haste. Each is a task of its own, played on
## the page's [signal Gen4ScenePage.stepped]; what the cartridge does in every VBlank happens twice in a step.

const ARCHIVE: StringName = &"demo_trade"
enum Member { TILES = 2, COLOURS = 3, LIGHTS_MAP = 4, LIGHTS = 5, STREAK_CELLS = 11, STREAK_ANIMATION = 12, STREAK = 13, STREAK_COLOURS = 14 }
const WALLS: int = 2 ## The two backgrounds.
const LIGHTS: int = 3
const ACROSS: int = 128 ## Tiles either way, stored row by row.
const TICKS: int = 2
const FASTER: int = 296
const SHINE_EVERY: int = 30
const SHINE_NOISE: StringName = &"SEQ_SE_DP_KOUKAN08"
const LIT: int = 15 ## Colours the lights have.
const FLOW_FASTER: int = 288
const FLOW_END: int = 512 << NdsFixed.SHIFT
const STREAKS_FROM: int = 128 << NdsFixed.SHIFT
const STREAKS: Array[Vector2i] = [ ## Where the cartridge's own dice, always thrown from the same seed (`SPRITE_RNG_SEED`), put them.
	Vector2i(147, 242), Vector2i(197, 167), Vector2i(38, 121), Vector2i(87, 324), Vector2i(115, 350), Vector2i(51, -25), Vector2i(125, 43), Vector2i(169, 186), Vector2i(140, -23), Vector2i(17, 233),
	Vector2i(146, 65), Vector2i(75, 231), Vector2i(123, -15), Vector2i(202, 83), Vector2i(154, 170), Vector2i(57, 387), Vector2i(225, 234), Vector2i(39, 8), Vector2i(232, 409), Vector2i(38, 133),
]
const STREAK_PACE: int = 33
const STREAK_END: int = 424
const STREAK_TOP: int = -28
const STREAK_LENGTH: int = 56
const STREAK_EVERY: int = 13
const HINGE: int = 232 ## Pixels the bottom screen is under the top one.

var coming: bool = false
var shining: bool = false
var _page: Gen4ScenePage
var _tops: Dictionary = {} ## What each screen shows first of the tube, in 4096ths of a pixel.
var _colours := Gen4Palette.new()
var _dimming: bool = false
var _over: bool = false


func _init(page: Gen4ScenePage, map: int, hour: int, lights_on: Gen4Surface) -> void:
	_page = page
	var entries: PackedInt32Array = Nds2d.screen(page.files.unpacked(ARCHIVE, map))["entries"]
	for surface: Gen4Surface in [page.top, page.bottom]:
		surface.colours.load(page.files, ARCHIVE, Member.COLOURS, 0, 1)
		surface.colours.load(page.files, ARCHIVE, Member.COLOURS, 1, 2, 1 + hour * 2)
		surface.colours.set_colour(0, Color.BLACK) # Hidden by the walls, which on the hardware are not added to it.
		var walls: Gen4Layer = surface.layer(WALLS)
		walls.resize(ACROSS, ACROSS)
		walls.load_tiles(page.files, ARCHIVE, Member.TILES)
		walls.copy_map(entries, ACROSS, Rect2i(0, 0, ACROSS, ACROSS), Vector2i.ZERO)
		walls.add_up(16, 8)
	var lights: Gen4Layer = lights_on.layer(LIGHTS)
	lights.load_tiles(page.files, ARCHIVE, Member.LIGHTS)
	lights.load_map(page.files, ARCHIVE, Member.LIGHTS_MAP)
	lights.palette = _colours


func stand(top: int, bottom: int) -> void: ## The line of the tube at the top of each screen.
	_tops = {_page.top: top << NdsFixed.SHIFT, _page.bottom: bottom << NdsFixed.SHIFT}
	_scroll(0)


func _scroll(by: int) -> void:
	for surface: Gen4Surface in _tops:
		surface.layer(WALLS).scroll.y = int(_tops[surface]) + by >> NdsFixed.SHIFT


func stop() -> void:
	_over = true


func zoom(from: int, to: int, about: Vector2) -> void: ## `BgScaleAnimation_Task`: from so many 4096ths of a dot a pixel to others.
	coming = true
	var rate: int = 1
	var size: int = from
	while size != to:
		for tick: int in TICKS:
			var by: int = (size * rate >> NdsFixed.SHIFT) / 32
			size = mini(size + by, to) if from < to else maxi(size - by, to)
			rate += FASTER
		for surface: Gen4Surface in _tops:
			surface.stretch(WALLS, Vector2.ONE * NdsFixed.ONE / size, about)
		await _page.stepped
	coming = false


func slide(by: int, steps: int) -> void: ## `BgSlideState_Task`
	var pace: int = (by << NdsFixed.SHIFT) / (steps * TICKS)
	for index: int in range(1, steps + 1):
		_scroll(pace * index * TICKS)
		await _page.stepped
	_scroll(by << NdsFixed.SHIFT)
	await _page.stepped


# --- Lights ---------------------------------------------------------------------------------------------------------

func shine(way: int) -> void: ## `PaletteShimmerEffect`: a light after another up the tube with 1, down it with -1, until [method dim].
	shining = true
	_dimming = false
	var lights: Array[int] = [] ## Steps each has run.
	var left: int = 0
	while not _over and (not _dimming or not lights.is_empty()):
		left -= 1
		if not _dimming and left <= 0:
			left = SHINE_EVERY
			_page.sound(SHINE_NOISE)
			lights.append(0)
		for index: int in range(lights.size() - 1, -1, -1):
			lights[index] += 1
			if lights[index] % 2 == 0 and not _run(lights[index] / 2, way):
				lights.remove_at(index)
		_colours.flush()
		await _page.stepped
	shining = false


func dim() -> void:
	_dimming = true


func _run(move: int, way: int) -> bool: ## Whether it is still in the tube.
	var at: int = move - 1 if way > 0 else LIT + 1 - move
	if at - way >= 0:
		_colours.set_colour(at - way, Color.BLACK)
	var inside: bool = at < LIT if way > 0 else at >= 0
	if inside:
		_colours.set_colour(at, Color.WHITE)
	return inside


# --- Haste ----------------------------------------------------------------------------------------------------------

func rush() -> void: ## `TubeBgScrollState_Task`: past the ball, faster and faster.
	var pace: int = 0
	var gone: int = 0
	var streaking: bool = false
	while not _over and gone < FLOW_END:
		for tick: int in TICKS:
			if gone < FLOW_END:
				pace += FLOW_FASTER
				gone += pace
		_scroll(-gone)
		if gone >= STREAKS_FROM and not streaking:
			streaking = true
			_streak()
		await _page.stepped


func _streak() -> void: ## `TubeParticleScrollState_Task`: one more of them every few steps, from above.
	var cells: Gen4Cells = Gen4Cells.open(_page.files, ARCHIVE, Member.STREAK, Member.STREAK_CELLS, Member.STREAK_ANIMATION)
	var sprites: Array[Array] = []
	for at: Vector2i in STREAKS:
		sprites.append(_streak_sprites(cells, at))
	var steps: int = 0
	while not _over:
		steps += 1
		for index: int in sprites.size():
			var by: int = STREAK_PACE
			var begins: bool = int(sprites[index][0].position.y) + by >= STREAK_END
			if begins:
				by += STREAK_TOP - STREAK_END
			for part: Gen4Sprite in sprites[index]:
				part.position.y += by
				part.visible = part.visible or begins and index < steps / STREAK_EVERY
		await _page.stepped


func _streak_sprites(cells: Gen4Cells, at: Vector2i) -> Array: ## Its two halves on either screen, the top one's upper half first.
	var out: Array = []
	for surface: Gen4Surface in [_page.top, _page.bottom]:
		surface.sprite_colours.load(_page.files, ARCHIVE, Member.STREAK_COLOURS)
		for half: int in 2:
			out.append(surface.sprite(cells, half, at + Vector2i(0, half * STREAK_LENGTH - (HINGE if surface == _page.bottom else 0)), 1))
			out.back().visible = false
	return out
