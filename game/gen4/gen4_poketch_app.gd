class_name Gen4PoketchApp
extends RefCounted
## One application of the [Gen4Poketch]: made under the cover by [method open], then stepped until [method close].
## Its backgrounds are 2 and, behind it, 3; its sprites lie over both.

const FRONT: int = 2
const BEHIND: int = 3
const SPRITES: int = 2 ## The priority all of them have.
const SCREEN := Rect2i(16, 16, 191, 159) ## Where the pen counts as on the watch's screen.
const TILES := Rect2i(2, 2, 24, 20)
const PRESSED: StringName = &"SEQ_SE_DP_POKETCH_003"
const PUSHED: StringName = &"SEQ_SE_DP_POKETCH_010"
const REFUSED: StringName = &"SEQ_SE_DP_BEEP"
const PAPER: int = 4 ## The colours of a screen that is all text.
const INK: int = 1
const SHADOW: int = 8
const LATER: int = 51 ## Platinum's numbers for [enum Bank] are higher by this.

enum Bank { MOVE_TESTER = 405, HISTORY = 407, BERRIES = 408, LINKS = 410 }

var watch: Gen4Poketch
var surface: Gen4Surface
var files: Gen4Files
var state: Gen4State
var record: Gen4PoketchRecord
var buttons := Gen4PoketchButtons.new()
var _sprites: Array[Gen4Sprite] = []


func start(on: Gen4Poketch) -> void:
	watch = on
	surface = on.surface
	files = on.data.gen4_files()
	state = on.state
	record = on.record
	open()


func run() -> void: ## A thirtieth of a second. What the buttons told last stays with them while they are not heard.
	if watch.hears():
		buttons.step(watch.pad)
	step()


func leave() -> void:
	close()
	clear_sprites()
	surface.drop(FRONT)
	surface.drop(BEHIND)
	watch = null


func open() -> void:
	pass


func step() -> void:
	pass


func close() -> void: ## For what [member Gen4Poketch.memory] or the save keeps.
	pass


func paper(tiles: int, map: int, layer: int = FRONT) -> Gen4Layer: ## Two members of the watch's archive.
	var out: Gen4Layer = surface.layer(layer)
	out.load_tiles(files, Gen4Poketch.ARCHIVE, tiles)
	out.load_map(files, Gen4Poketch.ARCHIVE, map)
	return out


func plain(colour: int, layer: int = FRONT) -> Gen4Layer: ## A background of one colour.
	var out: Gen4Layer = surface.layer(layer)
	out.put_tiles(solid(colour))
	return out


static func solid(colour: int) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(Nds2d.TILE_PIXELS)
	out.fill(colour)
	return out


func _early() -> bool: ## Diamond or Pearl.
	return Gen4Layout.family(watch.data.id) == &"diamond"


func text(bank: Bank, entry: int) -> String:
	return watch.data.gen4_text(bank + (0 if _early() else LATER))[entry]


func font() -> Gen4Font:
	return Gen4Font.of(watch.data, Gen4Font.SYSTEM)


func text_box(area: Rect2i, layer: int = FRONT) -> Gen4Window: ## [param area] in tiles.
	var out: Gen4Window = surface.window(layer, area, 0)
	out.colours(INK, INK if _early() else SHADOW, PAPER)
	out.fill(PAPER)
	return out


func cells(tiles: int, cell: int, animation: int) -> Gen4Cells:
	return Gen4Cells.open(files, Gen4Poketch.ARCHIVE, tiles, cell, animation)


func digits() -> Gen4Cells:
	return cells(2, 3, 4)


func add(look: Gen4Cells, sequence: int, at: Vector2i, order: int = 0) -> Gen4Sprite: ## Of two with the same [param order], the first made is nearer.
	var out: Gen4Sprite = surface.sprite(look, sequence, at, SPRITES, order)
	surface.move_child(out, 0)
	out.speed = Gen4Sprite.SPEED
	_sprites.append(out)
	return out


func remove(one: Gen4Sprite) -> void:
	_sprites.erase(one)
	one.queue_free()


func clear_sprites() -> void:
	for one: Gen4Sprite in _sprites:
		one.queue_free()
	_sprites.clear()


func add_row(look: Gen4Cells, count: int, first: Vector2i, apart: int = 16) -> Array[Gen4Sprite]: ## Digits.
	var out: Array[Gen4Sprite] = []
	for index: int in count:
		out.append(add(look, 0, first + Vector2i(index * apart, 0)))
	return out


func icon(species: int, form: int, egg: bool, sequence: int, at: Vector2i, order: int = 0, first_row: int = 0) -> Gen4Sprite:
	var out: Gen4Sprite = add(Gen4PoketchIcons.look(watch.data, species, form, egg), sequence, at, order)
	out.row = first_row + Gen4Pics.icon_row(watch.data, species, form, egg)
	return out


func colour_icons(first_row: int = 0) -> void:
	surface.sprite_colours.put(Gen4PoketchIcons.colours(watch.data, watch.palette()), first_row * Gen4Palette.ROW)


func row_of(colour: int) -> PackedByteArray: ## `PoketchTask_FillPaletteFromActivePaletteSlot`: sixteen times that one of the screen's.
	var one: PackedByteArray = watch.palette().slice(colour * 4, colour * 4 + 4)
	var out := PackedByteArray()
	for index: int in Gen4Palette.ROW:
		out.append_array(one)
	return out


static func write(row: Array[Gen4Sprite], value: int) -> void: ## With its leading zeros.
	for index: int in range(row.size() - 1, -1, -1):
		row[index].play(value % 10, true)
		value /= 10


func sound(id: StringName) -> void: ## `PoketchSystem_PlaySoundEffect`
	if watch.hears():
		watch.sound(id)


func cry(species: int, form: int = 0) -> void:
	if watch.hears():
		watch.cry(species, form)


func held() -> Vector2i: ## `PoketchSystem_GetDisplayHeldCoords`: where the pen is on the screen, or [constant Gen4Pad.NO_TOUCH].
	return watch.pad.touch if watch.hears() and SCREEN.has_point(watch.pad.touch) else Gen4Pad.NO_TOUCH


func tapped() -> Vector2i: ## `PoketchSystem_GetDisplayTappedCoords`: the same, where it has just come down.
	return held() if watch.pad.touched else Gen4Pad.NO_TOUCH
