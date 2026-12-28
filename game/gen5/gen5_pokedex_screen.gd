class_name Gen5PokedexScreen
extends Gen4SequencePage
## What the screens of Unova's Pokédex share: a background that drifts, and the bars that slide in.

const ARCHIVE: StringName = &"zukan_gra"
enum { WINDOWS, BAR, MIDDLE, BACK } ## The backgrounds of either screen, from the nearest.
const TOUCH_ROW: int = 7
const BAR_ROW: int = 14
const TEXT_ROW: int = 15
const LIT: int = 3 ## Colours of what is under the cursor, which come and go between the row before and their own.
const SHARES: Array[int] = [4, 4, 4, 6, 8, 9, 10, 11] ## Sixteenths of a list's row, from line to line of the upper screen, over what is behind it.
const WHOLE: int = 16
const DETAIL_BANK: Array[int] = [234, 441]
const EXTRAS: Array[int] = [18, 50] ## Members that the first pair does not have.
const SLIDE: int = 48
const SLIDE_STEP: int = 16
const DECIDED: StringName = &"SEQ_SE_DECIDE1"
const DRIFT: int = 2 ## Steps.
const GLOW_STEP: int = 0x800
const GLOW_FROM: int = 0x8000

static var by_pen: bool = false ## What the last choice was made with, from one screen to the next.
var state: Gen4State
var dex: Gen5Dex
var family: StringName
var later: bool ## The sequels.
var bar: Gen5TouchBar
var pace: int = SLIDE_STEP ## At which the bars slide.
var texts: PackedStringArray
var font: Gen4Font
var _drift: int = 0
var _away: int = 0 ## How far the bars are out.
var _riders: Array[Node2D] = [] ## Sprites that move with the lower bar.


func _init(game_data: GameData, game_state: Gen4State) -> void:
	super(game_data)
	state = game_state
	dex = Gen5Dex.new(files, state)
	family = Gen5Layout.family(data.id)
	later = family == Gen5Layout.SECOND
	font = Gen5Font.of(data)
	top.brightness = DARK
	bottom.brightness = DARK


func numbers_national() -> bool: ## Whether species go by the country's numbers and not Unova's.
	return dex.mode() == Gen5Dex.Mode.NATIONAL or dex.mode() == Gen5Dex.Mode.HABITAT and state.has_national_dex()


func member(number: int) -> int: ## Of the archive, from the sequels' numbers.
	return number if later else number - EXTRAS.filter(func(extra: int) -> bool: return number > extra).size()


func cells(characters: int, cell: int, motions: int) -> Gen4Cells:
	return Gen4Cells.open(files, ARCHIVE, member(characters), member(cell), member(motions))


func put(screen: Gen4Surface, number: int, characters: int, map: int) -> void: ## On background [param number].
	screen.layer(number).load_tiles(files, ARCHIVE, member(characters))
	if map >= 0:
		screen.layer(number).load_map(files, ARCHIVE, member(map))


func window(screen: Gen4Surface, number: int, area: Rect2i, inks: Vector2i, row: int = TEXT_ROW) -> Gen4Window:
	var out: Gen4Window = screen.window(number, area, row)
	out.colours(inks.x, inks.y, 0)
	return out


func blink(colours: Gen4Palette, number: int, between := Vector2i(LIT - 1, LIT), row: int = LIT) -> Gen5Blink: ## [param between] two rows of a member.
	var own := Gen4Palette.new()
	own.load(files, ARCHIVE, member(number))
	var wide: int = Gen4Palette.ROW * 4
	var plain: PackedByteArray = own.bytes.slice(wide * between.x, wide * (between.x + 1))
	return Gen5Blink.new(colours, row * Gen4Palette.ROW, plain, own.bytes.slice(wide * between.y, wide * (between.y + 1)))


static func share_at(y: int) -> Vector2i:
	var own: int = SHARES[clampi((y + 12) / 24, 0, SHARES.size() - 1)]
	return Vector2i(own, WHOLE - own)


static func glow_at(turn: int) -> Vector2i: ## The shares of a place that comes and goes on the map, and of the map.
	var own: int = int((cos(TAU * turn / 0x10000) + 1.0) / 2.0 * 14.0) + 1
	return Vector2i(own, WHOLE - own)


func step(buttons: Gen4Pad) -> void:
	super(buttons)
	_move()
	top.step_sprites()
	bottom.step_sprites()


func _move() -> void: ## What never stands still.
	_drift += 1
	if _drift % DRIFT == 0:
		for screen: Gen4Surface in [top, bottom]:
			screen.layer(BACK).scroll.x += 1


func slide_in() -> void:
	top.brightness = 0
	bottom.brightness = 0
	_put_bars(SLIDE)
	while _away > 0:
		_put_bars(_away - pace)
		await clock.steps(1)


func slide_out() -> void: ## Then all is dark.
	for screen: Gen4Surface in [top, bottom]:
		screen.colours.set_colour(0, Color.BLACK)
		for child: Node in screen.get_children():
			var of_bar: bool = child == screen.layer(BAR) or child in _riders or bar.owns(child)
			if not of_bar and child.has_method(&"paint"):
				(child as CanvasItem).visible = false
	while _away < SLIDE:
		_put_bars(_away + pace)
		await clock.steps(1)
	top.brightness = DARK
	bottom.brightness = DARK


func _put_bars(away: int) -> void:
	top.layer(BAR).position.y = -away
	bottom.layer(BAR).position.y = away
	bar.low = away
	for rider: Node2D in _riders:
		rider.position.y += away - _away
	_away = away
