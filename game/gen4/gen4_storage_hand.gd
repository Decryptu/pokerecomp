class_name Gen4StorageHand
extends RefCounted

## The hand on Sinnoh's box screen with what it carries (`cursor_graphics.c`): where each place has
## it, how it goes there, dips, lifts and presses, and the arrows beside the box's name it lights up.

enum Pose { REST, REACH, CLOSED, PRESS, PRESSED, SHADOW, LEFT, RIGHT, LEFT_LIT, RIGHT_LIT }
const ABOVE := Vector2i(0, -16) ## From the picture it points at.
const CARRIED := Vector2i(0, 4) ## What it holds, from itself.
const HEADER := Vector2i(168, 8)
const PARTY_BUTTON := Vector2i(159, 160)
const CLOSE_BUTTON := Vector2i(235, 160)
const ARROWS: Array[Vector2i] = [Vector2i(108, 20), Vector2i(236, 20)]
const SHADOW: int = 24
const BOUNDS := Rect2i(70, -24, 202, 232) ## It leaves on one side and comes back on the other.
const MOVE: int = 6
const WRAP: int = 12
const DIP: int = 12
const DIPS: int = 6
const SWAP: int = 12
const SWAP_WIDE: float = 12.0
const HELD_ORDER: int = 2
const LIFTED: int = -2 ## A press: up, down, and back.
const PRESSES: Array[int] = [4, 2]
const PRESS_DOWN: int = 6
const PRESS_BACK: int = 4

var cursor: Gen4StorageCursor
var view: Gen4StorageView
var party: Gen4StorageParty
var sprite: Gen4Sprite
var held: Array[Array] = [] ## `[Gen4Sprite, its place from the hand's]`
var item: Gen4Sprite ## Held; [Gen4StorageItems] owns it.
var at := Vector2i.ZERO
var _shadow: Gen4Sprite
var _arrows: Array[Gen4Sprite] = []
var _from: Gen4StorageCursor.At
var _from_column: int
var _priority: int = 2


func _init(pointing: Gen4StorageCursor, box: Gen4StorageView, panel: Gen4StorageParty) -> void:
	cursor = pointing
	view = box
	party = panel
	var cells: Gen4Cells = Gen4Cells.open(view.icons.files, Gen4StorageView.ARCHIVE, 12, 13, 14).one_row()
	at = target()
	_priority = 1 if cursor.at == Gen4StorageCursor.At.PARTY else 2
	var ground := BackBufferCopy.new() ## What a faint icon is mixed with: the hand's shadow is not.
	ground.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	ground.z_index = Gen4Surface.depth(2, 43)
	view.surface.add_child(ground)
	_shadow = view.surface.sprite(cells, Pose.SHADOW, at + Vector2i(0, SHADOW), 2, 42)
	for side: int in ARROWS.size():
		_arrows.append(view.surface.sprite(cells, Pose.LEFT + side, ARROWS[side] + Vector2i(view.offset, 0), 2, 43))
	sprite = view.surface.sprite(cells, Pose.REST, at, _priority, 1)
	for each: Gen4Sprite in [_shadow, sprite] + _arrows:
		each.speed = Gen4Sprite.SPEED
	_arrive()
	if not cursor.storage.hand.is_empty():
		held = [[view.icons.icon(view.surface, cursor.storage.hand, at + CARRIED, _priority, HELD_ORDER), CARRIED]]
	rest()
	paint()


func paint() -> void: ## `BoxCursorGraphics_UpdateFastModePalette`
	sprite.row = int(cursor.fast)


func rest() -> void:
	sprite.play(Pose.CLOSED if full() else Pose.REST)


func full() -> bool:
	return not held.is_empty() or item != null


func target() -> Vector2i:
	match cursor.at:
		Gen4StorageCursor.At.BOX:
			return view.spot_of(Gen4Storage.slot_at(cursor.spot)) + ABOVE
		Gen4StorageCursor.At.PARTY:
			return party.spot_of(cursor.slot) + ABOVE
		Gen4StorageCursor.At.HEADER:
			return HEADER + Vector2i(view.offset, 0)
		Gen4StorageCursor.At.PARTY_BUTTON:
			return PARTY_BUTTON + Vector2i(view.offset, 0)
	return CLOSE_BUTTON + Vector2i(view.offset, 0)


func _arrive() -> void:
	_from = cursor.at
	_from_column = cursor.spot.x
	_shadow.visible = cursor.at == Gen4StorageCursor.At.BOX
	var lit: bool = cursor.at == Gen4StorageCursor.At.HEADER
	for side: int in _arrows.size():
		_arrows[side].play((Pose.LEFT_LIT if lit else Pose.LEFT) + side)


func _put(spot: Vector2, shadowed: bool = true) -> void: ## `BoxCursorGraphics_SetPosition`
	sprite.position = spot.floor()
	for row: Array in held:
		(row[0] as Gen4Sprite).position = sprite.position + Vector2(row[1])
	if item != null:
		item.position = sprite.position + Vector2(Gen4StorageItems.IN_HAND)
	if shadowed:
		_shadow.position = sprite.position + Vector2(0, SHADOW)


func move() -> void: ## To where the cursor is now.
	var to: Vector2i = target()
	var way: Vector2i = to - at
	var round_x: bool = _from == Gen4StorageCursor.At.BOX and cursor.at == _from and absi(cursor.spot.x - _from_column) == Gen4Storage.COLUMNS - 1
	var round_y: bool = _from == Gen4StorageCursor.At.HEADER and cursor.at >= Gen4StorageCursor.At.PARTY_BUTTON or cursor.at == Gen4StorageCursor.At.HEADER and _from >= Gen4StorageCursor.At.PARTY_BUTTON
	way.x -= signi(way.x) * BOUNDS.size.x if round_x else 0
	way.y -= signi(way.y) * BOUNDS.size.y if round_y else 0
	var ticks: int = WRAP if round_x or round_y else MOVE
	_shadow.visible = _shadow.visible and cursor.at == Gen4StorageCursor.At.BOX
	view.clock.play(ticks, _travel.bind(ticks, at, way, to))
	at = to


func _travel(tick: int, ticks: int, from: Vector2i, way: Vector2i, to: Vector2i) -> void:
	var spot: Vector2 = Vector2(from) + Vector2(way) * tick / ticks
	if spot.x > BOUNDS.end.x or spot.x < BOUNDS.position.x:
		spot.x -= signi(way.x) * BOUNDS.size.x
	if spot.y > BOUNDS.end.y or spot.y < BOUNDS.position.y:
		spot.y -= signi(way.y) * BOUNDS.size.y
	_put(spot if tick < ticks else Vector2(to))
	if tick == ticks:
		_arrive()


func _dip(way: int) -> void:
	var from := Vector2(sprite.position)
	view.clock.play(DIPS, func(tick: int) -> void: _put(from + Vector2(0, way * DIP * tick / DIPS), false))
	await view.clock.settled()


func lift(sprites: Array[Array]) -> void: ## [param sprites] as [member held].
	sprite.play(Pose.REACH)
	await _dip(1)
	sprite.play(Pose.CLOSED)
	held = sprites
	for row: Array in held:
		(row[0] as Gen4Sprite).z_index = Gen4Surface.depth(_priority, HELD_ORDER)
	await _dip(-1)


func put_down() -> Array[Array]: ## Answers what it held, for whoever has it now.
	await _dip(1)
	var out: Array[Array] = held
	held = []
	sprite.play(Pose.REACH)
	await _dip(-1)
	rest()
	return out


func swap(other: Gen4Sprite) -> Gen4Sprite: ## The one held goes round [param other] and takes its place; answers it.
	var mine: Gen4Sprite = held[0][0]
	sprite.play(Pose.REACH)
	_arc(mine, other.position.y, 1, other.z_index)
	_arc(other, mine.position.y, -1, mine.z_index)
	held = [[other, CARRIED]]
	await view.clock.settled()
	sprite.play(Pose.CLOSED)
	return mine


func _arc(moved: Gen4Sprite, to: float, way: int, depth: int) -> void:
	var from: Vector2 = moved.position
	view.clock.play(SWAP, func(tick: int) -> void:
		moved.position = Vector2(from.x + way * SWAP_WIDE * sin(PI * tick / SWAP), lerpf(from.y, to, float(tick) / SWAP)).floor()
		if tick == SWAP / 2:
			moved.z_index = depth)


func press() -> void:
	if not full():
		sprite.play(Pose.PRESS)
	_put(Vector2(at.x, at.y + LIFTED))
	view.clock.play(PRESSES[0], func(_tick: int) -> void: pass)
	await view.clock.settled()
	if not full():
		sprite.play(Pose.PRESSED)
	view.clock.play(PRESSES[1], func(tick: int) -> void: _put(Vector2(at.x, at.y + LIFTED + PRESS_DOWN * tick / PRESSES[1])))
	await view.clock.settled()


func unpress() -> void:
	view.clock.play(PRESS_BACK, func(tick: int) -> void: _put(Vector2(at.x, at.y + PRESS_BACK - tick)))
	await view.clock.settled()
	rest()


func drop() -> void: ## What it holds is gone.
	for row: Array in held:
		(row[0] as Gen4Sprite).free()
	held = []
	rest()


func raise(over_panel: bool) -> void: ## `BoxCursorGraphics_RaisePriority`: over the party's panel.
	_priority = 1 if over_panel else 2
	sprite.z_index = Gen4Surface.depth(_priority, 1)
	for row: Array in held:
		(row[0] as Gen4Sprite).z_index = Gen4Surface.depth(_priority, HELD_ORDER)
	if item != null:
		item.z_index = Gen4Surface.depth(_priority, HELD_ORDER)


func refresh() -> void:
	if held.size() == 1 and not cursor.storage.hand.is_empty():
		view.icons.refresh(held[0][0], cursor.storage.hand)
