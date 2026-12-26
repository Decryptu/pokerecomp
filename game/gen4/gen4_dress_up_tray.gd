class_name Gen4DressUpTray
extends RefCounted
## The fashion case while a Pokemon is dressed up (`ov22_02257F50.c`): pages of accessories lying about, pages of nine
## backdrops, and an empty one. A page that is turned slides down, the next one after it.

enum Page { ACCESSORIES, BACKDROPS, EMPTY }
enum Slide { START, OLD_LEAVES, NEW_COMES, WAITS, END }

const TRAY := Rect2i(10, 18, 108, 125) ## On the lower screen.
const LAST_ON_PAGE: Array[int] = [5, 11, 17, 21, 28, 33, 38, 42, 49, 55, 60, 71, 91, 99] ## Of the accessories; `ov22_02257FB0`.
const BACKDROPS: int = 18
const PER_PAGE: int = 9
const ACROSS: int = 3
const FIRST_AT := Vector2i(16, 24) ## Of a backdrop's sample.
const APART := Vector2i(32, 40)
const SLIDE: int = 132
const SLIDE_STEPS: int = 3
const LINING_STEPS: int = 5 ## What the pages lie on slides too.
const PAUSE: int = 3

var open: Page = Page.ACCESSORIES
var sliding: bool = false
var lining: int = 0 ## Steps the lining still slides.
var _pages: Array[Array] = [] ## By category, then page: the pieces from the nearest to the farthest.
var _shown: Array[int] = [0, 0, 0] ## The page of each category.
var _backdrops: Array[int] = [] ## In the order they were got.
var _slide: Slide = Slide.START
var _from := Vector2i.ZERO ## Category and page.
var _to := Vector2i.ZERO
var _left := Vector2i.ZERO ## Pieces of either that have not set off.
var _batch: int = 0
var _moving: Dictionary[Gen4DressUpPiece, int] = {}


func _init(backdrops: Array[int]) -> void:
	_backdrops = backdrops
	for count: int in [LAST_ON_PAGE.size(), BACKDROPS / PER_PAGE, 1]:
		var pages: Array[Array] = []
		for page: int in count:
			pages.append([] as Array[Gen4DressUpPiece])
		_pages.append(pages)


func pieces(category: int = open, page: int = _shown[open]) -> Array[Gen4DressUpPiece]:
	return _pages[category][page]


func page_of(piece: Gen4DressUpPiece) -> int:
	if piece.kind == Gen4DressUpPiece.Kind.ACCESSORY:
		return LAST_ON_PAGE.bsearch(piece.id)
	return _backdrops.find(piece.id) / PER_PAGE


func shown_page(piece: Gen4DressUpPiece) -> int: ## Of those of its kind, the one the pen can take it from.
	return _shown[piece.kind]


static func scattered(size: Vector2i) -> Vector2i: ## `ov22_0225804C`: somewhere on the page.
	return TRAY.position + Vector2i(randi() % (TRAY.size.x - size.x), randi() % (TRAY.size.y - size.y))


func add(piece: Gen4DressUpPiece) -> void: ## `ov22_022580A4`: behind the others.
	if piece.kind == Gen4DressUpPiece.Kind.ACCESSORY:
		piece.at = scattered(piece.size)
	else:
		var slot: int = _backdrops.find(piece.id) % PER_PAGE
		piece.at = FIRST_AT + Vector2i(slot % ACROSS, slot / ACROSS) * APART
	pieces(piece.kind, page_of(piece)).append(piece)
	piece.shown = _is_open(piece.kind, page_of(piece))


func put(piece: Gen4DressUpPiece, page: int) -> void: ## `ov22_0225818C`: in front.
	pieces(piece.kind, page).push_front(piece)
	piece.shown = _is_open(piece.kind, page)
	settle()


func _is_open(category: int, page: int) -> bool:
	return category == open and page == _shown[category]


func take(piece: Gen4DressUpPiece) -> void:
	pieces().erase(piece)
	settle()


func find(pen: Vector2i) -> Gen4DressUpPiece:
	for piece: Gen4DressUpPiece in pieces():
		if piece.under(pen):
			return piece
	return null


func settle() -> void: ## `ov22_022581EC`
	var depth: int = -1
	for piece: Gen4DressUpPiece in pieces():
		piece.depth = depth
		depth -= 1


# --- Its pages -------------------------------------------------------------------------------------------------

func show(category: Page, page: int = _shown[category]) -> void: ## `ov22_022582C0`: at once.
	_light(pieces(), false)
	open = category
	_shown[category] = page
	_light(pieces(), true)
	settle()


func slide_to(category: Page, page: int) -> bool: ## `ov22_02258218`
	if sliding:
		return false
	_from = Vector2i(open, _shown[open])
	_to = Vector2i(category, page)
	_slide = Slide.START
	_left = Vector2i(pieces().size(), pieces(category, page).size())
	sliding = true
	open = category
	_shown[category] = page
	settle()
	return true


func turn(forward: bool) -> bool: ## `ov22_02258258`: to the next page with something on it.
	var count: int = _pages[open].size()
	for step: int in range(1, count):
		var page: int = posmod(_shown[open] + (step if forward else -step), count)
		if not pieces(open, page).is_empty():
			return slide_to(open, page)
	return false


func step() -> void: ## `ov22_022586C4`
	if not sliding:
		return
	match _slide:
		Slide.START:
			_shift(pieces(_to.x, _to.y), -SLIDE)
			_light(pieces(_to.x, _to.y), true)
			lining = LINING_STEPS + 1
			_batch = _left.x + 1
			_slide = Slide.OLD_LEAVES
		Slide.OLD_LEAVES:
			_left.x = _set_off(_from, _left.x)
			if _left.x == 0:
				_batch = _left.y / 2 + 1
				_slide = Slide.NEW_COMES
		Slide.NEW_COMES:
			_left.y = _set_off(_to, _left.y)
			if _left.y == 0:
				_batch = 0
				_slide = Slide.WAITS
		Slide.WAITS:
			_batch += 1
			if _batch > PAUSE and lining == 0:
				_slide = Slide.END
		Slide.END:
			_light(pieces(_from.x, _from.y), false)
			_shift(pieces(_from.x, _from.y), -SLIDE)
			sliding = false
	lining = maxi(lining - 1, 0)
	_move()


func _set_off(page: Vector2i, left: int) -> int: ## The farthest first; how many are still to go.
	var row: Array[Gen4DressUpPiece] = pieces(page.x, page.y)
	for index: int in mini(_batch, left):
		left -= 1
		_moving[row[left]] = SLIDE_STEPS
	return left


func _move() -> void:
	for piece: Gen4DressUpPiece in _moving.keys():
		piece.at.y += SLIDE / SLIDE_STEPS
		_moving[piece] -= 1
		if _moving[piece] == 0:
			_moving.erase(piece)


static func _shift(row: Array[Gen4DressUpPiece], by: int) -> void:
	for piece: Gen4DressUpPiece in row:
		piece.at.y += by


static func _light(row: Array[Gen4DressUpPiece], on: bool) -> void:
	for piece: Gen4DressUpPiece in row:
		piece.shown = on
