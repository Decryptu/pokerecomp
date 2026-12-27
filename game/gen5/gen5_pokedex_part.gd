class_name Gen5PokedexPart
extends RefCounted

## One page of a Pokémon's details in the Pokédex: what it puts on both screens, and how it answers.
## The bars above and below belong to [Gen5PokedexDetailsPage], which opens it.

enum { BACK, BAR, MIDDLE, FRONT } ## Backgrounds, those of the bars among them.
const DRIFT: int = 5 ## Vertical blanks for each dot that a background drifts.
const LOWEST: int = 21 ## Rows of a background that are under the bar and have colours of their own.
const BACKGROUNDS: Dictionary[bool, Vector3i] = {false: Vector3i(1, 11, 42), true: Vector3i(2, 12, 37)} ## Colours, tiles and map, below and above.
const FORMS_MAP: int = 33
const UPPER_ROWS: Array[int] = [0, 3, 2, 4] ## Of those colours, for each [enum Gen5PokedexTabs.Page].
const LAST_ROW: int = 1

var page: Gen5PokedexDetailsPage
var _sprites: Array[Gen4Sprite] = []
var _drifting: Array[Gen4Layer] = []
var _blanks: int = 0


func _init(of: Gen5PokedexDetailsPage) -> void:
	page = of
	_open()


func _open() -> void:
	pass


func step() -> void: ## At every step, whatever is done.
	_blanks += Gen4StorageClock.TICKS
	if _blanks >= DRIFT:
		_blanks -= DRIFT
		for layer: Gen4Layer in _drifting:
			layer.scroll.x += 1


func arrive() -> void: ## All of it is there.
	pass


func shade(_sixteenths: int) -> void: ## What has colours of its own, as the light comes and goes.
	pass


func busy() -> bool: ## The bar hears nothing meanwhile.
	return false


func suits(_species: int) -> bool: ## Whether the arrows stop at it.
	return true


func heed(_pad: Gen4Pad) -> void: ## What the bar has not heard.
	pass


func press(_button: Gen5TouchBar.Round) -> void: ## One of the bar's has just gone down,
	pass


func take(_button: Gen5TouchBar.Round) -> bool: ## and has come up again: whether it is the page's own.
	return false


func change() -> void: ## Another species is shown.
	pass


func settle() -> void: ## Before it goes; awaited.
	pass


func close() -> void:
	for sprite: Gen4Sprite in _sprites:
		Gen4Talk.drop(sprite)
	_sprites.clear()
	_drifting.clear()
	for screen: Gen4Surface in [page.top, page.bottom]:
		for number: int in [BACK, MIDDLE, FRONT]:
			screen.drop(number)


func sprite(screen: Gen4Surface, cells: Gen4Cells, sequence: int, at: Vector2i, order: int = 0, priority: int = 0) -> Gen4Sprite:
	var out: Gen4Sprite = screen.sprite(cells, sequence, at, priority, order)
	out.speed = Gen4Sprite.SPEED
	_sprites.append(out)
	return out


func arrange(screen: Gen4Surface, back: int, middle: int, front: int) -> void: ## Priorities.
	screen.set_priority(BACK, back)
	screen.set_priority(MIDDLE, middle)
	screen.set_priority(FRONT, front)


func background(screen: Gen4Surface, of: Gen5PokedexTabs.Page, low_row: int, row: int) -> void: ## The squares that drift behind everything.
	var above: bool = screen == page.top
	var members: Vector3i = BACKGROUNDS[above]
	var low: int = LAST_ROW if above else UPPER_ROWS[of]
	for from_to: Vector2i in [Vector2i(low, low_row), Vector2i(UPPER_ROWS[of], row)]:
		screen.colours.load(page.files, Gen5PokedexScreen.ARCHIVE, page.member(members.x), from_to.y, 1, from_to.x)
	page.put(screen, BACK, members.y, FORMS_MAP if of == Gen5PokedexTabs.Page.FORMS and not above else members.z)
	var layer: Gen4Layer = screen.layer(BACK)
	layer.repaint(Rect2i(0, 0, layer.size.x, LOWEST), row)
	layer.repaint(Rect2i(0, LOWEST, layer.size.x, 3), low_row)
	_drifting.append(layer)
