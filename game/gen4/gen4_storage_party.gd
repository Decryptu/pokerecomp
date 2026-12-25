class_name Gen4StorageParty
extends RefCounted

## The party's panel, which slides up over Sinnoh's box (`party_graphics.c`).

const PANEL: int = 6
const SIZE := Vector2i(15, 26)
const LEFT: int = 14
const COMPARE_LEFT: int = 9
const OVER: int = 2 ## Rows that are above the screen once it is open.
const SLIDE: int = 2 ## Rows a tick.
const SPOTS: Array[Vector2i] = [Vector2i(144, 28), Vector2i(192, 36), Vector2i(144, 68), Vector2i(192, 76), Vector2i(144, 108), Vector2i(192, 116), Vector2i(192, 184)] ## The last is its close button.
const FIRST_ORDER: int = 4
const GLIDE: int = 8

var view: Gen4StorageView
var slots: Array[Gen4Sprite] = []
var _left: int
var _entries: PackedInt32Array


func _init(box: Gen4StorageView, open_now: bool) -> void:
	view = box
	_left = LEFT if view.offset == 0 else COMPARE_LEFT
	_entries = Nds2d.screen(view.icons.files.unpacked(Gen4StorageView.ARCHIVE, PANEL))["entries"]
	slots.resize(Gen4State.MOST_PARTY)
	if open_now:
		_draw(0)
		_bring_in(0)


func spot_of(slot: int) -> Vector2i:
	return SPOTS[slot] + Vector2i((_left - LEFT) * Nds2d.TILE, 0)


func _bring_in(lower: int) -> void:
	for slot: int in view.storage.state.party.size():
		slots[slot] = view.icons.icon(view.surface, view.storage.state.party[slot], spot_of(slot) + Vector2i(0, lower), 1, FIRST_ORDER + slot)


func _draw(hidden: int) -> void:
	var layer: Gen4Layer = view.surface.layer(2)
	layer.fill(Rect2i(_left, 0, SIZE.x, SIZE.y - OVER), 0)
	var top: int = maxi(hidden - OVER, 0)
	var from: int = maxi(OVER - hidden, 0)
	layer.copy_map(_entries, SIZE.x, Rect2i(0, from, SIZE.x, SIZE.y - OVER - top), Vector2i(_left, top))


func open() -> void:
	_bring_in(SIZE.y * Nds2d.TILE)
	await _slide(-1)


func close() -> void:
	await _slide(1)
	for slot: int in slots.size():
		if slots[slot] != null:
			slots[slot].free()
			slots[slot] = null


func _slide(way: int) -> void:
	var ticks: int = SIZE.y / SLIDE
	view.clock.play(ticks, func(tick: int) -> void:
		_draw((ticks - tick if way < 0 else tick) * SLIDE)
		for sprite: Gen4Sprite in slots:
			if sprite != null:
				sprite.position.y += way * SLIDE * Nds2d.TILE)
	await view.clock.settled()


func take(slot: int) -> Gen4Sprite:
	var out: Gen4Sprite = slots[slot]
	slots[slot] = null
	return out


func drop(slot: int) -> void:
	slots[slot].free()
	slots[slot] = null


func put(slot: int, sprite: Gen4Sprite) -> void: ## Left where the hand let go of it.
	slots[slot] = sprite
	sprite.z_index = Gen4Surface.depth(1, FIRST_ORDER + slot)
	refresh()


func close_up(gap: int) -> void: ## `BoxPartyGraphics_ShiftIconsUp`: the ones after an empty place each go one forward.
	for slot: int in range(gap, slots.size() - 1):
		slots[slot] = slots[slot + 1]
		slots[slot + 1] = null
		if slots[slot] != null:
			slots[slot].z_index = Gen4Surface.depth(1, FIRST_ORDER + slot)
			glide(slot)
	await view.clock.settled()


func glide(slot: int) -> void: ## To its place, from wherever it is.
	var from: Vector2 = slots[slot].position
	view.clock.play(GLIDE, _glide.bind(slots[slot], from, Vector2(spot_of(slot))))


static func _glide(tick: int, sprite: Gen4Sprite, from: Vector2, to: Vector2) -> void:
	sprite.position = from.lerp(to, float(tick) / GLIDE).floor()


func refresh() -> void:
	for slot: int in slots.size():
		if slots[slot] != null:
			view.icons.refresh(slots[slot], view.storage.state.party[slot])
