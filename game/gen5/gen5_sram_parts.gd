class_name Gen5SramParts
extends RefCounted
## The blocks of a [Gen5SramImage] by name while a journey moves between it and its row.

var data: GameData
var family: StringName
var writing: bool
var later: bool ## In the sequels.
var _image: Gen5SramImage
var _open: Dictionary[String, Gen5SramBlock] = {}


func _init(image: Gen5SramImage, game: GameData, write: bool) -> void:
	_image = image
	data = game
	writing = write
	family = Gen5Layout.family(game.id)
	later = family == Gen5Layout.SECOND


func shift() -> int: ## How much further the sequels keep what is behind their four more keyboards.
	return 4 if later else 0


func has(part: String) -> bool:
	return _image.has(part)


func block(part: String) -> Gen5SramBlock:
	return numbered(part, 0)


func numbered(part: String, index: int) -> Gen5SramBlock: ## One of those that follow the first.
	var name: String = "%s%d" % [part, index]
	if not _open.has(name):
		_open[name] = Gen5SramBlock.new(data, _image.blocks[_image.place(part) + index], writing)
		_open[name].set_meta(&"number", _image.place(part) + index)
	return _open[name]


func beside(which: Gen5SramBeside.Which, size: int) -> Gen5SramBeside:
	return Gen5SramBeside.new(_image, block("trainer"), family, which, size)


func outside(at: int, size: int) -> PackedByteArray: ## Of the flash behind both copies of the journey.
	return _image.raw.slice(at, at + size)


func put_outside(at: int, bytes: PackedByteArray) -> void:
	_image.raw = _image.raw.slice(0, at) + bytes + _image.raw.slice(at + bytes.size())


func close() -> void: ## What was written goes into the image.
	for name: String in _open:
		_image.blocks[int(_open[name].get_meta(&"number"))] = _open[name].bytes
