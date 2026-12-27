class_name Gen5PokedexScreen
extends Gen4SequencePage

## What the screens of Unova's Pokédex share: the archive, a background that drifts, and the bars that
## slide in from above and below while the rest is there at once.

const ARCHIVE: StringName = &"zukan_gra"
enum { WINDOWS, BAR, MIDDLE, BACK } ## The backgrounds of either screen, from the nearest.
const TOUCH_ROW: int = 7
const BAR_ROW: int = 14
const TEXT_ROW: int = 15
const EXTRAS: Array[int] = [24, 50] ## Members that the first pair does not have.
const SLIDE: int = 48
const SLIDE_STEP: int = 16
const DRIFT: int = 2 ## Steps.

var state: Gen4State
var dex: Gen5Dex
var family: StringName
var later: bool ## The sequels.
var bar: Gen5TouchBar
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


func step(buttons: Gen4Pad) -> void:
	super(buttons)
	_drift += 1
	if _drift % DRIFT == 0:
		for screen: Gen4Surface in [top, bottom]:
			screen.layer(BACK).scroll.x += 1
	top.step_sprites()
	bottom.step_sprites()


# --- The bars -----------------------------------------------------------------------------------------------

func slide_in() -> void:
	top.brightness = 0
	bottom.brightness = 0
	_put_bars(SLIDE)
	while _away > 0:
		_put_bars(_away - SLIDE_STEP)
		await clock.steps(1)


func slide_out() -> void: ## Then all is dark.
	for screen: Gen4Surface in [top, bottom]:
		screen.colours.set_colour(0, Color.BLACK)
		for child: Node in screen.get_children():
			if child != screen.layer(BAR) and child not in _riders and not (child is Gen4Sprite and (child as Gen4Sprite).row == TOUCH_ROW) and child.has_method(&"paint"):
				(child as CanvasItem).visible = false
	while _away < SLIDE:
		_put_bars(_away + SLIDE_STEP)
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
