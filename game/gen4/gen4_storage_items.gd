class_name Gen4StorageItems
extends RefCounted

## The items seen while they are being moved (`item_icon_graphics.c`): the one held by the Pokémon
## under the hand, and the one in the hand itself.

const IN_HAND := Vector2i(0, 8)
const ON_MON := Vector2i(10, 8)
const HELD_ORDER: int = 2
const MON_ORDER: int = 3
const FIRST_ROW: int = 7
const SPRITES: int = 3
const MOVE: int = 12

var hand: Gen4StorageHand
var _shown: Gen4Sprite
var _leaving: Gen4Sprite
var _row: int = 0


func _init(of: Gen4StorageHand) -> void:
	hand = of
	var held: int = _storage().hand_item
	if held != 0:
		hand.item = _picture(held, Vector2i(hand.sprite.position) + IN_HAND, HELD_ORDER, Gen4StorageIcons.Thing.HELD)
		hand.rest()
	_appear(Gen4StorageIcons.Thing.SHOWN)


func _storage() -> Gen4Storage:
	return hand.cursor.storage


func _picture(number: int, at: Vector2i, order: int, motion: Gen4StorageIcons.Thing) -> Gen4Sprite:
	var out: Gen4Sprite = hand.view.icons.item(hand.view.surface, number, FIRST_ROW + _row, at, order, motion)
	_row = (_row + 1) % SPRITES
	out.z_index = Gen4Surface.depth(_priority(), order)
	return out


func _priority() -> int:
	return 1 if hand.cursor.at == Gen4StorageCursor.At.PARTY else 2


func _on_mon() -> Vector2i:
	return hand.target() - Gen4StorageHand.ABOVE + ON_MON


func _appear(motion: Gen4StorageIcons.Thing) -> void:
	var number: int = int(hand.cursor.under().get("item", 0))
	if number != 0:
		_shown = _picture(number, _on_mon(), MON_ORDER, motion)


func hide() -> void: ## `BoxItemIconGraphics_HidePreviewIcon`
	if _leaving != null:
		_leaving.free()
	_leaving = _shown
	_shown = null
	if _leaving != null:
		_leaving.play(Gen4StorageIcons.Thing.HIDE)


func refresh() -> void: ## The hand is over another Pokémon.
	hide()
	_appear(Gen4StorageIcons.Thing.APPEAR)


func busy() -> bool:
	if _leaving != null and _leaving.finished():
		_leaving.free()
		_leaving = null
	return _leaving != null or _shown != null and not _shown.finished()


func exchange() -> void: ## What the Pokémon held goes to the hand, and the other way round; either may be nothing.
	var given: Gen4Sprite = hand.item
	hand.sprite.play(Gen4StorageHand.Pose.REACH)
	hand.item = null
	var taken: Gen4Sprite = _shown
	_shown = given
	if given != null:
		_go(given, _on_mon(), MON_ORDER, Gen4StorageIcons.Thing.PUT_DOWN)
	if taken != null:
		_go(taken, Vector2i(hand.sprite.position) + IN_HAND, HELD_ORDER, Gen4StorageIcons.Thing.PICK_UP)
	await hand.view.clock.settled()
	for sprite: Gen4Sprite in [given, taken]:
		if sprite != null and not sprite.finished():
			await hand.view.clock.until(sprite.finished)
	hand.item = taken
	hand.rest()


func _go(sprite: Gen4Sprite, to: Vector2i, order: int, motion: Gen4StorageIcons.Thing) -> void:
	var from: Vector2 = sprite.position
	sprite.play(motion)
	hand.view.clock.play(MOVE, func(tick: int) -> void:
		sprite.position = from.lerp(Vector2(to), float(tick) / MOVE).floor()
		if tick == MOVE:
			sprite.z_index = Gen4Surface.depth(_priority(), order))


func vanish() -> void: ## Into the bag, from the hand if it holds one.
	var sprite: Gen4Sprite = hand.item if hand.item != null else _shown
	if sprite == null:
		return
	if hand.item != null:
		hand.sprite.play(Gen4StorageHand.Pose.REACH)
	sprite.play(Gen4StorageIcons.Thing.SHRINK if hand.item != null else Gen4StorageIcons.Thing.HIDE)
	await hand.view.clock.until(sprite.finished)
	if hand.item == null:
		_shown = null
	hand.item = null
	sprite.free()
	hand.rest()
