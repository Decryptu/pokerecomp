class_name Gen5CallFace
extends RefCounted

## Someone on the line of an Xtransceiver (`local_tvt_chara.c`): a picture in front of the place they are in, eyes that blink,
## a mouth that moves with their words, their name, and what falls from the sky there. Counts are in sixtieths of a second.

enum { EYES, MOUTH }
const ARCHIVE: StringName = &"local_tvt"
const NAMES: int = 3 ## The background their names are on.
const NAME := Rect2i(2, 1, 12, 2)
const PEOPLE: int = 1 ## Priorities.
const PLACES: int = 2
const ORDER: int = 10
const TILES_WIDE: int = 16
const SHORT_FROM: int = 112 ## The tiles that a picture half as tall leaves out at the top.
const HOLD: int = 40
const BLINK: int = 150
const FIRST_BLINK: int = 75
const LINGER: int = 70 ## The mouth goes on after the letters.
const EDGES: Array[Vector2i] = [Vector2i(1, 1), Vector2i(-1, 1), Vector2i(0, 2), Vector2i(0, 0)] ## Where the name is written first, in another colour.
const AROUND: int = 15
const SKY_OFFSET: float = 4.0

var talking: bool = false:
	set(value):
		if talking and not value:
			_linger = LINGER
		talking = value
var busy: bool = false ## Its next picture is being read, which keeps it from changing its mind.
var name_width: int
var _pictures: Array[Gen4Picture] = [] ## Of the person and the place,
var _frames: Array[Array] = [] ## each with those it changes between.
var _next: int = 0
var _taken: int = 0
var _held: int = randi_range(0, HOLD - 1)
var _blink: int = randi_range(0, FIRST_BLINK - 1)
var _linger: int = 0
var _sprites: Array[Gen4Sprite] = []
var _sky: Gen4Sprite
var _name: Gen5Window


## [param how]: `person` and `place` as `[colours, pictures…]`, `parts` the first of the four members with the eyes and mouth, `sky` those of what falls,
## and `name`. [param area] is where it goes on the screen.
func _init(page: Gen4Page, area: Rect2i, how: Dictionary) -> void:
	var tall: int = area.size.y / Nds2d.TILE
	for layer: int in 2:
		var members: Array = how[["person", "place"][layer]]
		var picture := Gen4Picture.new()
		picture.position = area.position
		picture.z_index = Gen4Surface.plane([PEOPLE, PLACES][layer], 0)
		picture.palette = Gen4Palette.new()
		picture.palette.load(page.files, ARCHIVE, members[0])
		page.top.add_child(picture)
		_pictures.append(picture)
		_frames.append(members.slice(1).map(func(member: int) -> Image:
			var pixels: PackedByteArray = Nds2d.characters(page.files.unpacked(ARCHIVE, member))["pixels"]
			return Nds2d.tiles_to_image(pixels, TILES_WIDE, SHORT_FROM if area.size.y < Gen4Surface.SIZE.y else 0, TILES_WIDE * tall)))
	var parts: int = how["parts"]
	var cells: Gen4Cells = Gen4Cells.open(page.files, ARCHIVE, parts + 1, parts + 2, parts + 3)
	var middle := Vector2i(area.position.x + area.size.x / 2, area.position.y + (48 if area.size.y < Gen4Surface.SIZE.y else 104))
	for which: int in [EYES, MOUTH]:
		var sprite: Gen4Sprite = _sprite(page, cells, which, middle, PEOPLE, parts)
		sprite.playing = false
		_sprites.append(sprite)
	if how.has("sky"):
		var members: Array = how["sky"]
		_sky = _sprite(page, Gen4Cells.open(page.files, ARCHIVE, members[1], members[2], members[3]), 0, area.position + Vector2i(128, 96), PLACES, members[0])
		_sky.advance(randf() * SKY_OFFSET)
	_write(page, area.position / Nds2d.TILE + NAME.position, how["name"])
	turn()


static func _sprite(page: Gen4Page, cells: Gen4Cells, sequence: int, at: Vector2i, priority: int, colours: int) -> Gen4Sprite:
	var out: Gen4Sprite = page.top.sprite(cells, sequence, at, priority, ORDER)
	out.palette = Gen4Palette.new()
	out.palette.load(page.files, ARCHIVE, colours)
	return out


func _write(page: Gen4Page, at: Vector2i, name: String) -> void:
	var font: Gen4Font = Gen5Font.of(page.data)
	_name = Gen5Window.open(page.top, page.data, NAMES, Rect2i(at, NAME.size), Gen5Font.Colours.WINDOW)
	name_width = font.text_width(name)
	var left: int = (NAME.size.x * Nds2d.TILE - name_width) / 2
	_name.colours(AROUND, 0, 0)
	for edge: Vector2i in EDGES:
		_name.write(font, name, left + edge.x, edge.y)
	_name.colours(Gen4Font.INK, 0, 0)
	_name.write(font, name, left, 1)
	_name.glow()


func show_name(on: bool) -> void:
	_name.visible = on


func close() -> void:
	for node: Node in _pictures + _sprites + [_name]:
		node.queue_free()
	if _sky != null:
		_sky.queue_free()


func take() -> void: ## The picture it wants by now is what [method turn] will show.
	_taken = _next


func turn() -> void:
	for layer: int in _pictures.size():
		_pictures[layer].show_pixels(_frames[layer][_taken % _frames[layer].size()])


func hush() -> void:
	talking = false
	_linger = 0


func tick() -> void:
	if _held < HOLD:
		_held += 1
	elif not busy:
		_held = 0
		_next = 1 - _next
	_blink += randi_range(1, 2)
	if _blink >= BLINK:
		_blink = 0
		_sprites[EYES].play(EYES, true)
		_sprites[EYES].playing = true
	var mouth: Gen4Sprite = _sprites[MOUTH]
	if talking or _linger > 0:
		mouth.playing = true
	elif mouth.frame == 0:
		mouth.playing = false
	_linger = maxi(_linger - 1, 0)
	for sprite: Gen4Sprite in _sprites:
		sprite.advance(1.0)
	if _sky != null:
		_sky.advance(1.0)
