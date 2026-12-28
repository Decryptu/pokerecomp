class_name Gen5MusicalButtons
extends RefCounted

## The props in the hands of the player's Pokémon, on the lower screen of a Musical (`sta_act_button.c`): each may be touched once, to be used.

signal chosen(hand: int)

const FRAME := Vector4i(1, 7, 19, 22) ## Colours, characters, cells and motions.
const FLASH := Vector4i(0, 26, 18, 22)
const FLASH_ARCHIVE: StringName = &"musical_shot"
const PLACES: Array[Vector2i] = [Vector2i(32, 160), Vector2i(224, 160)]
const HALF: int = 16 ## Of what is touched.
const FLASH_ABOVE: int = 32
const PROP_ORDER: int = 9
const FRAME_ORDER: int = 10
const DIMMED: int = -8

var _performer: Gen5MusicalPerformer
var _shown: Array = [null, null] ## By hand, `[its frame, its prop's picture]`.
var _flash: Gen4Sprite
var _open: bool = false
var _used: int = -1


func _init(page: Gen5StoryPage, performer: Gen5MusicalPerformer, wardrobe: Gen5Wardrobe) -> void:
	_performer = performer
	var bottom: Gen4Surface = page.bottom
	var cells: Gen4Cells = Gen4Cells.open(page.files, Gen5MusicalCast.ARCHIVE, FRAME.y, FRAME.z, FRAME.w)
	bottom.sprite_colours.load(page.files, Gen5MusicalCast.ARCHIVE, FRAME.x, 0, 1)
	bottom.sprite_colours.load(page.files, FLASH_ARCHIVE, FLASH.x, 1, 1)
	for index: int in PLACES.size():
		var prop: Gen5MusicalPerformer.Prop = performer.at_place(Gen5MusicalStage.HANDS[index])
		if prop != null:
			var picture := Sprite2D.new()
			picture.texture = wardrobe.picture(prop.number)
			picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			picture.position = PLACES[index]
			picture.z_index = Gen4Surface.depth(0, PROP_ORDER)
			bottom.add_child(picture)
			_shown[index] = [bottom.sprite(cells, 0, PLACES[index], 0, FRAME_ORDER), picture]
	_flash = bottom.sprite(Gen4Cells.open(page.files, FLASH_ARCHIVE, FLASH.y, FLASH.z, FLASH.w), 0, Vector2i.ZERO)
	_flash.row = 1
	_flash.visible = false
	offer(false)


func offer(on: bool) -> void:
	for index: int in _shown.size():
		_show(index, on)
	_open = on


func _show(index: int, on: bool) -> void:
	for part: CanvasItem in _shown[index] if _shown[index] != null else []:
		part.visible = on


func _dim(level: int) -> void:
	var shade := Color.WHITE * (1.0 + level / 16.0)
	shade.a = 1.0
	for index: int in _shown.size():
		for part: CanvasItem in _shown[index] if _shown[index] != null else []:
			part.modulate = shade


func step(pad: Gen4Pad, busy: bool) -> void: ## [param busy]: a prop of the player's is being used.
	if _used >= 0 and not busy:
		_show(_used, false)
		_used = -1
		_open = true
		_dim(0)
	for index: int in PLACES.size():
		if _open and _shown[index] != null and pad.touched_in(Rect2i(PLACES[index] - Vector2i.ONE * HALF, Vector2i.ONE * HALF * 2)):
			_choose(index)
	_flash.visible = _flash.visible and not _flash.finished()


func _choose(index: int) -> void:
	if not _performer.has_ready(Gen5MusicalStage.HANDS[index]):
		return
	_open = false
	_used = index
	_dim(DIMMED)
	_flash.position = PLACES[index] - Vector2i(0, FLASH_ABOVE)
	_flash.visible = true
	_flash.speed = Gen4Sprite.SPEED
	_flash.play(0, true)
	chosen.emit(Gen5MusicalStage.HANDS[index])
