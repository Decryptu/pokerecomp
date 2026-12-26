class_name Gen4StorageCursor
extends RefCounted

## Where the hand is on Sinnoh's box screen and where a button takes it (`TryMoveCursor`,
## `TryMoveSelection` in `application_manager.c`), with the block of Pokémon it marks out. Nothing here draws.

enum At { BOX, PARTY, HEADER, PARTY_BUTTON, CLOSE }
enum Went { NOWHERE, ON, STOPPED, LEFT_BOX, RIGHT_BOX }
const NONE := Vector2i(-3, 0) ## The place of a hand over a button.
const LEAVE: int = 6 ## The slot of the party's own close button.

var storage: Gen4Storage
var mode: Gen4Storage.Mode
var at: At = At.BOX
var spot := Vector2i.ZERO ## Column and row in the box.
var slot: int = 0 ## In the party.
var opened_from: At = At.PARTY ## Where the hand was when it went to the party.
var fast: bool = false ## The first entry of each menu is taken without asking.
var block_from := Vector2i.ZERO ## Two corners of what is marked out; the hand holds the second.
var block_to := Vector2i.ZERO


func _init(boxes: Gen4Storage, how: Gen4Storage.Mode) -> void:
	storage = boxes
	mode = how
	at = {Gen4Storage.Mode.DEPOSIT: At.PARTY, Gen4Storage.Mode.COMPARE: At.HEADER}.get(how, At.BOX)


func place() -> Vector2i: ## As [Gen4Storage] numbers them.
	match at:
		At.BOX:
			return Vector2i(storage.current, Gen4Storage.slot_at(spot))
		At.PARTY:
			return Vector2i(Gen4Storage.PARTY, slot)
	return NONE


func under() -> Dictionary: ## The Pokémon the hand is over.
	return storage.mon(place()) if at == At.BOX or at == At.PARTY else {}


func subject() -> Vector2i: ## The place of the Pokémon a menu is about: the one held, or the one under the hand.
	return Gen4Storage.HAND if not storage.hand.is_empty() else place()


func shown() -> Dictionary: ## The Pokémon the screen tells about.
	if not storage.hand.is_empty():
		return storage.hand
	for row: Dictionary in storage.group:
		if row["at"] == block_to - block().position:
			return row["mon"]
	return under()


func move(way: Vector2i) -> bool: ## Whether it went anywhere.
	match at:
		At.BOX:
			return _move_in_box(way)
		At.PARTY:
			return _move_in_party(way)
		At.HEADER:
			if way.y == 0:
				return false
			at = At.BOX if way.y > 0 else _button_below()
			spot.y = 0 if way.y > 0 else spot.y
		_:
			if way.y == 0:
				at = At.CLOSE if at == At.PARTY_BUTTON else At.PARTY_BUTTON
			else:
				at = At.BOX if way.y < 0 else At.HEADER
				spot.y = Gen4Storage.ROWS - 1 if way.y < 0 else spot.y
	return true


func _button_below() -> At:
	return At.CLOSE if spot.x == Gen4Storage.COLUMNS - 1 else At.PARTY_BUTTON


func _move_in_box(way: Vector2i) -> bool:
	spot.x = posmod(spot.x + way.x, Gen4Storage.COLUMNS)
	var row: int = spot.y + way.y
	if row < 0:
		at = At.HEADER
	elif row >= Gen4Storage.ROWS:
		at = _button_below()
	else:
		spot.y = row
	return true


func _move_in_party(way: Vector2i) -> bool:
	var before: int = slot
	if way.y < 0:
		slot = LEAVE - 1 if slot == LEAVE else slot - 2 if slot >= 2 else LEAVE
	elif way.y > 0:
		slot = 0 if slot == LEAVE else mini(slot + 2, LEAVE)
	elif slot < LEAVE:
		slot = slot & ~1 | int(way.x > 0)
	return slot != before


func to_party() -> void: ## To the first place that is free for the one held, or to the first of all.
	slot = mini(storage.state.party.size(), Gen4State.MOST_PARTY - 1) if not storage.hand.is_empty() else 0
	opened_from = at
	at = At.PARTY


func to_box() -> void:
	at = At.BOX
	if opened_from != At.BOX:
		spot = Vector2i.ZERO


func block() -> Rect2i: ## What is marked out, in columns and rows.
	var corner: Vector2i = block_from.min(block_to)
	return Rect2i(corner, block_from.max(block_to) - corner + Vector2i.ONE)


func start_block() -> void:
	block_from = spot
	block_to = spot


func block_corner() -> Vector2i: ## Where the block's first column and row are as the hand carries it.
	return spot - (block_to - block().position)


func stretch_block(way: Vector2i) -> Went:
	var next: Vector2i = spot + way
	if next != next.clamp(Vector2i.ZERO, Vector2i(Gen4Storage.COLUMNS, Gen4Storage.ROWS) - Vector2i.ONE):
		return Went.STOPPED
	spot = next
	block_to = next
	return Went.ON


func carry_block(way: Vector2i) -> Went: ## The box's sides are the way to the next box.
	var corner: Vector2i = block_corner() + way
	var end: Vector2i = corner + block().size
	if corner.x < 0:
		return Went.LEFT_BOX
	if end.x > Gen4Storage.COLUMNS:
		return Went.RIGHT_BOX
	if corner.y < 0 or end.y > Gen4Storage.ROWS:
		return Went.STOPPED
	spot += way
	return Went.ON
