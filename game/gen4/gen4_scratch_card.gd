class_name Gen4ScratchCard
extends RefCounted

## One Scratch-Off Card (`applications/scratch_off_cards`): what its nine cells hide, what its four icons win, and how
## much of the film has come off. Three cells may be begun; three of one icon win, a Ditto standing for any.

const CELLS: int = 9
const ACROSS: int = 3
const ICONS: int = 4
const DITTO: int = ICONS
const DITTOS: int = 2
const TRIES: int = 3
const NOTHING: int = -1
const PATIENCE: int = 30 ## Full cells met in a row before the first empty one is taken.
const NUGGET: int = 92
const BERRIES: Array[int] = [169, 170, 171, 172, 173, 174, 184, 185, 186, 187, 188, 189, 190, 191, 192, 193, 194, 195, 196, 197, 198, 199, 200]
const MANY: int = 3 ## Of a Berry; there is one Nugget.
const COLUMNS: Array[Vector2i] = [Vector2i(32, 89), Vector2i(102, 157), Vector2i(170, 227)] ## The dots a cell's film goes from and to.
const ROWS: Array[Vector2i] = [Vector2i(21, 54), Vector2i(68, 100), Vector2i(114, 148)]
const WATCHED_X: Array[int] = [42, 117, 189] ## The part of it that opens the cell,
const WATCHED_Y: Array[int] = [27, 74, 120]
const WATCHED := Vector2i(25, 20)
const ENOUGH: int = 380 ## once so many of its dots are bare.
const NIB: int = 3 ## The pen takes away a square from so far before it to just short of so far behind.
const FILM := Vector2i(240, 160)

var cells := PackedInt32Array()
var prizes := PackedInt32Array() ## By icon.
var begun: Array[int] = []
var opened: Array[int] = [] ## In the order they were.
var _bare := PackedByteArray()


func _init(random: Gen3Random) -> void:
	cells.resize(CELLS)
	cells.fill(NOTHING)
	_bare.resize(FILM.x * FILM.y)
	for ditto: int in DITTOS:
		cells[_empty_cell(random)] = DITTO
	_hide_icons(random)
	_choose_prizes(random)


func _hide_icons(random: Gen3Random) -> void: ## Three of one, then two each of the next two. The two turns after the cells are full draw their numbers all the same.
	var icon: int = random.next() % ICONS
	for turn: int in CELLS:
		var cell: int = _empty_cell(random)
		if cell == NOTHING:
			continue
		cells[cell] = icon
		if turn > 0 and turn % 2 == 0:
			icon = (icon + 1) % ICONS


func _empty_cell(random: Gen3Random) -> int:
	for attempt: int in PATIENCE:
		var cell: int = random.next() % CELLS
		if cells[cell] == NOTHING:
			return cell
	return cells.find(NOTHING)


func _choose_prizes(random: Gen3Random) -> void:
	var nugget: int = random.next() % ICONS
	for icon: int in ICONS:
		var prize: int = NUGGET
		while icon != nugget and (prize == NUGGET or prize in prizes):
			prize = BERRIES[random.next() % BERRIES.size()]
		prizes.append(prize)


static func cell_at(spot: Vector2i) -> int: ## Whose film the pen is on, or [constant NOTHING].
	for cell: int in CELLS:
		if film_of(cell).has_point(spot):
			return cell
	return NOTHING


static func film_of(cell: int) -> Rect2i:
	var x: Vector2i = COLUMNS[cell % ACROSS]
	var y: Vector2i = ROWS[cell / ACROSS]
	return Rect2i(x.x, y.x, x.y - x.x, y.y - y.x)


func begin(cell: int) -> bool: ## Whether the film of [param cell] may come off.
	if begun.size() < TRIES and cell not in begun:
		begun.append(cell)
	return cell in begun


func rub(cell: int, spots: Array[Vector2i]) -> bool: ## With the pen on each of [param spots]; whether that has opened [param cell].
	for spot: Vector2i in spots:
		for y: int in range(maxi(spot.y - NIB, 1), mini(spot.y + NIB, FILM.y)):
			for x: int in range(maxi(spot.x - NIB, 1), mini(spot.x + NIB, FILM.x)):
				_bare[y * FILM.x + x] = 1
	if cell in opened or _count_bare(cell) < ENOUGH:
		return false
	opened.append(cell)
	return true


func _count_bare(cell: int) -> int:
	var out: int = 0
	for y: int in WATCHED.y:
		var row: int = (WATCHED_Y[cell / ACROSS] + y) * FILM.x + WATCHED_X[cell % ACROSS]
		out += _bare.slice(row, row + WATCHED.x).count(1)
	return out


func shown() -> Array[int]: ## What is in the cells that are open.
	var out: Array[int] = []
	for cell: int in opened:
		out.append(cells[cell])
	return out


func has_pair() -> bool: ## The first two are alike.
	var found: Array[int] = shown().slice(0, 2)
	return found.size() == 2 and (found[0] == found[1] or DITTO in found)


func winner() -> int: ## The icon there are three of, or [constant NOTHING].
	var icons: Array[int] = shown().filter(func(icon: int) -> bool: return icon != DITTO)
	return icons[0] if opened.size() == TRIES and not icons.is_empty() and icons.count(icons[0]) == icons.size() else NOTHING


func prize() -> Array: ## `[item, how many]`.
	var item: int = prizes[winner()]
	return [item, 1 if item == NUGGET else MANY]
