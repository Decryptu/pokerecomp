class_name Gen4MapViewFalling
extends Node2D

## The sprites of a weather, flat on the screen: some dozens of them at most, each with a few numbers of its own. One
## picture holds all their frames, so that they are drawn in one go.

const FIELDS: int = 10
const EDGE: float = 64.0

var ending: bool = false ## The weather is over: those that wait for it go now.
var follows: bool = true ## Stays over the ground when the camera moves.
var _span := Vector2(319.0, 256.0) ## They come back on the other side: the screen and 64 more.
var _again: bool = false ## The first flakes have reached the ground: a second row starts higher up.
var _places := PackedVector2Array()
var _frames := PackedInt32Array()
var _living := PackedByteArray()
var _data := PackedInt32Array()
var _texture: ImageTexture
var _parts: Array[Rect2] = []
var _corners: Array[Vector2] = []


func _init(most: int) -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_places.resize(most)
	_frames.resize(most)
	_living.resize(most)
	_data.resize(most * FIELDS)


func _load(cells: Gen4Cells, colours: PackedByteArray) -> void: ## The frames of all its animations, one after another.
	var pictures: Array[Image] = []
	var size := Vector2i.ZERO
	for sequence: Dictionary in cells.sequences:
		for frame: Dictionary in sequence["frames"]:
			var picture: Image = _coloured(cells.image(frame["cell"]), colours)
			pictures.append(picture)
			_parts.append(Rect2(Vector2(size.x, 0), picture.get_size()))
			_corners.append(Vector2(cells.offset(frame["cell"])))
			size = Vector2i(size.x + picture.get_width(), maxi(size.y, picture.get_height()))
	var sheet: Image = Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	for index: int in pictures.size():
		sheet.blit_rect(pictures[index], Rect2i(Vector2i.ZERO, pictures[index].get_size()), Vector2i(_parts[index].position))
	_texture = ImageTexture.create_from_image(sheet)


static func _coloured(source: Image, colours: PackedByteArray) -> Image:
	var from: PackedByteArray = source.get_data()
	var out := PackedByteArray()
	out.resize(from.size() * 4)
	for index: int in from.size():
		if from[index] != 0:
			out.encode_u32(index * 4, colours.decode_u32(from[index] * 4))
	return Image.create_from_data(source.get_width(), source.get_height(), false, Image.FORMAT_RGBA8, out)


func _draw() -> void:
	for slot: int in _living.size():
		if _living[slot] != 0:
			var frame: int = _frames[slot]
			draw_texture_rect_region(_texture, Rect2((_places[slot] + _corners[frame]).floor(), _parts[frame].size), _parts[frame])


func is_empty() -> bool:
	return _living.count(1) == 0


func spawn(count: int) -> void:
	var all: int = _prepare(count)
	for number: int in all:
		var slot: int = _living.find(0)
		if slot < 0:
			return
		_living[slot] = 1
		for field: int in FIELDS:
			_data[slot * FIELDS + field] = 0
		_start(slot, slot * FIELDS, number * 2 >= all and _again)


func _prepare(count: int) -> int: ## How many [param count] makes, and the clocks that run once a call.
	return count


func step() -> void:
	for slot: int in _living.size():
		if _living[slot] != 0:
			_move(slot, slot * FIELDS)
	queue_redraw()


func scatter(count: int, every: int, more: int) -> void: ## `ov5_021D7568`: as if it had been falling for a while.
	spawn(count)
	var steps: int = 0
	for slot: int in mini(count, _living.size()):
		for number: int in steps:
			if _living[slot] != 0:
				_move(slot, slot * FIELDS)
		if slot >= every and slot % every == 0:
			steps += more


func scroll(by: Vector2) -> void: ## The camera moved this many pixels.
	for slot: int in _living.size():
		if _living[slot] != 0:
			_put(slot, _places[slot] - by)


func _put(slot: int, at: Vector2) -> void: ## `ov5_021D630C`.
	_places[slot] = Vector2(_wrapped(at.x, _span.x), _wrapped(at.y, _span.y))


static func _wrapped(value: float, span: float) -> float:
	if value > span:
		return fmod(value, span)
	return value + span if value < -EDGE else value


static func _any(count: int) -> int:
	return randi() % count


func _start(_slot: int, _at: int, _second: bool) -> void: ## A new one, whose numbers are 0 from [param _at] on.
	pass


func _move(_slot: int, _at: int) -> void:
	pass


func hold() -> void: ## A step at full strength.
	pass


func blown(count: int) -> int: ## How many fall at once then, where [param count] should.
	return count


func leave() -> void: ## No more will come.
	pass
