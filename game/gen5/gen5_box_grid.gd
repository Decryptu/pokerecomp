class_name Gen5BoxGrid
extends Gen4HeartGoldStorageGrid

## Where the pen presses and where the hand goes on Unova's box screen. Every place has the same
## number whatever is beside it, and the page tells which parts of the screen there are.

enum Place {
	MEMBER = 30, TITLE = 36, LEFT, RIGHT, BUTTON, SUMMARY, SEARCH, CLOSE, BACK, MENU,
	ROW = 50, ROWS_UP = 54, ROWS_DOWN, MARK, CONFIRM = 62, DISMISS, TAB, INSIDE = 67, COUNT,
}
enum Region { TRAY, PARTY_LEFT, PARTY_RIGHT, LIST, BUTTON, TITLE, CLOSE, BACK, SUMMARY, SEARCH, TABS, MARKS, INSIDE }
const TRAY: int = 30
const ACROSS: int = 6
const MEMBERS: int = 6
const ROWS: int = 4
const STEP: int = 24
const BAR_TOP: int = 168
const BESIDE_ROWS: Array[int] = [0, 1, 2, 3, 3] ## The row of the list beside each of the tray's,
const MEMBER_ROWS: Array[int] = [0, 0, 1, 2, 2] ## and that of the party.
const TRAY_ROWS: Array[int] = [0, 0, 2, 2, 3, 4] ## The row of the tray beside each of the party.
const PARTY_BESIDE: int = 152

var regions: Array[Region] = []
var tabs: Array[Rect2i] = []


func _init() -> void:
	super(PackedByteArray())


func arrange(which: Array[Region], rows: int = 0, first: int = NOTHING) -> void: ## With a menu of [param rows]; the hand stays where it is, or goes to [param first].
	regions = which
	areas.resize(Place.COUNT)
	areas.fill(Rect2i())
	spots.resize(Place.COUNT)
	ways.clear()
	for place: int in Place.COUNT:
		ways.append(PackedByteArray([place, place, place, place]))
	_tray()
	_party(0 if Region.PARTY_LEFT in regions else PARTY_BESIDE)
	_list()
	_corners()
	_marks()
	for row: int in rows:
		var place: int = Place.MENU + MEMBERS - rows + row
		_place(place, Vector2i(212, 12 + STEP * (place - Place.MENU)), Rect2i(168, 16 + STEP * (place - Place.MENU), 88, STEP))
		ways[place] = PackedByteArray([Place.MENU + MEMBERS - rows + posmod(row - 1, rows), Place.MENU + MEMBERS - rows + (row + 1) % rows, place, place])
	if first != NOTHING:
		put(first)


func has(region: Region) -> bool:
	return region in regions


func _place(place: int, spot: Vector2i, area: Rect2i) -> void:
	spots[place] = spot
	areas[place] = area


func _tray() -> void:
	var there: bool = has(Region.TRAY)
	for slot: int in TRAY:
		var cell := Vector2i(slot % ACROSS, slot / ACROSS)
		_place(slot, Vector2i(24, 36) + cell * STEP, Rect2i(Vector2i(12, 40) + cell * STEP, Vector2i(STEP, STEP) if there else Vector2i.ZERO))
		ways[slot] = PackedByteArray([slot - ACROSS if cell.y > 0 else Place.TITLE, slot + ACROSS if cell.y < 4 else _below(), _beside(cell, -1), _beside(cell, 1)])


func _below() -> int:
	return Place.BUTTON if has(Region.BUTTON) else Place.TITLE


func _beside(cell: Vector2i, way: int) -> int:
	if cell.x + way >= 0 and cell.x + way < ACROSS:
		return cell.y * ACROSS + cell.x + way
	if has(Region.LIST):
		return Place.ROW + BESIDE_ROWS[cell.y] | (RETURNS if way > 0 else 0)
	if has(Region.PARTY_RIGHT):
		return (Place.MEMBER + MEMBER_ROWS[cell.y] * 2 + int(way < 0)) | (RETURNS if way > 0 else 0)
	return cell.y * ACROSS + posmod(cell.x + way, ACROSS)


func _party(right: int) -> void:
	var there: bool = has(Region.PARTY_LEFT) or has(Region.PARTY_RIGHT)
	for member: int in MEMBERS:
		var at_right: int = member % 2
		var corner := Vector2i(right + 30 + at_right * 36, 56 + at_right * 8 + member / 2 * 32)
		var place: int = Place.MEMBER + member
		_place(place, Vector2i(right + 40 + at_right * 40, corner.y - 4), Rect2i(corner, Vector2i(STEP, STEP) if there else Vector2i.ZERO))
		var up: int = Place.MEMBER + posmod(member - 2, MEMBERS)
		var down: int = Place.MEMBER + (member + 2) % MEMBERS
		var before: int = Place.MEMBER + posmod(member - 1, MEMBERS)
		var after: int = Place.MEMBER + (member + 1) % MEMBERS
		if has(Region.PARTY_RIGHT):
			if at_right == 0:
				before = TRAY_ROWS[member] * ACROSS + ACROSS - 1
			else:
				after = TRAY_ROWS[member] * ACROSS | RETURNS
		elif has(Region.BUTTON):
			up = Place.BUTTON if member < 2 else up
			down = Place.BUTTON if member > 3 else down
			before = maxi(before, Place.MEMBER) if member > 0 else place
			after = after if member < 5 else Place.BUTTON
		ways[place] = PackedByteArray([up, down, before, after])


func _list() -> void:
	for row: int in ROWS if has(Region.LIST) else 0:
		var place: int = Place.ROW + row
		_place(place, Vector2i(212, 22 + 34 * row), Rect2i(200, 22 + 34 * row, STEP, STEP))
		var beside: Array[int] = [place, place]
		if has(Region.TRAY):
			beside = [(row * ACROSS + ACROSS - 1) | RETURNS, row * ACROSS]
		ways[place] = PackedByteArray([maxi(place - 1, Place.ROW), mini(place + 1, Place.ROW + ROWS - 1), beside[0], beside[1]])
	if has(Region.LIST):
		areas[Place.ROWS_UP] = Rect2i(200, 0, STEP, 12)
		areas[Place.ROWS_DOWN] = Rect2i(200, 158, STEP, 10)


func _corners() -> void:
	spots[Place.TITLE] = Vector2i(84, 16)
	if has(Region.TITLE):
		areas[Place.TITLE] = Rect2i(27, 18, 114, 21)
		areas[Place.LEFT] = Rect2i(6, 18, 21, 21)
		areas[Place.RIGHT] = Rect2i(141, 18, 21, 21)
		ways[Place.TITLE] = PackedByteArray([Place.BUTTON if has(Region.BUTTON) else 24, RETURNS, Place.TITLE, Place.TITLE])
	if has(Region.INSIDE):
		areas[Place.INSIDE] = Rect2i(3, 51, 162, 122)
		ways[Place.TITLE] = PackedByteArray([Place.TITLE, Place.TITLE, Place.TITLE, Place.TITLE])
	if has(Region.BUTTON):
		_place(Place.BUTTON, Vector2i(44, BAR_TOP), Rect2i(0, BAR_TOP, 96, STEP))
		ways[Place.BUTTON] = PackedByteArray([24 | RETURNS, Place.TITLE, Place.BUTTON, Place.BUTTON])
		if has(Region.PARTY_LEFT):
			ways[Place.BUTTON] = PackedByteArray([Place.MEMBER + 5 | RETURNS, Place.MEMBER, Place.MEMBER + 5, Place.MEMBER])
	if has(Region.SUMMARY):
		areas[Place.SUMMARY] = Rect2i(112, BAR_TOP, STEP, STEP)
	if has(Region.SEARCH):
		areas[Place.SEARCH] = Rect2i(BAR_TOP, BAR_TOP, STEP, STEP)
	if has(Region.CLOSE):
		areas[Place.CLOSE] = Rect2i(200, BAR_TOP, STEP, STEP)
	if has(Region.BACK):
		areas[Place.BACK] = Rect2i(232, BAR_TOP, STEP, STEP)
	for tab: int in tabs.size() if has(Region.TABS) else 0:
		areas[Place.TAB + tab] = tabs[tab]


func _marks() -> void:
	if not has(Region.MARKS):
		return
	for mark: int in MEMBERS:
		var at_mark := Vector2i(mark % 2, mark / 2)
		var place: int = Place.MARK + mark
		_place(place, Vector2i(200, 36) + at_mark * Vector2i(32, STEP), Rect2i(Vector2i(188, 44) + at_mark * Vector2i(32, STEP), Vector2i(16, 16)))
		ways[place] = PackedByteArray([place - 2 if mark > 1 else place, mini(place + 2, Place.CONFIRM), place - at_mark.x, place - at_mark.x + 1])
	for choice: int in 2:
		_place(Place.CONFIRM + choice, Vector2i(212, 108 + choice * STEP), Rect2i(168, 112 + choice * STEP, 88, STEP))
	ways[Place.CONFIRM] = PackedByteArray([Place.MARK + 4 | RETURNS, Place.DISMISS, Place.CONFIRM, Place.CONFIRM])
	ways[Place.DISMISS] = PackedByteArray([Place.CONFIRM, Place.DISMISS, Place.DISMISS, Place.DISMISS])


func step(pad: Gen4Pad) -> int: ## What has no place for the hand leaves it where it was. B goes back without waking the hand first.
	var before: int = at
	awake = awake or pad.hit(PokeButton.B)
	var said: int = super(pad)
	if said >= 0 and spots[said] == Vector2i.ZERO:
		at = before
	return said


func slot() -> int: ## Of the tray or the party, under the hand; [constant NOTHING] elsewhere.
	return at if at < Place.TITLE else NOTHING
