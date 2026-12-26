class_name Gen4MapViewGround
extends RefCounted

## The ground's own animations: `fldtanime`, a list of textures whose pictures change on a timer,
## which Diamond and Pearl keep as loose files (`data/fld_anime0.bin` and on, `ov05_021DBF20`), and
## HeartGold's NSBTA, one file moving the textures of every block by material name.

const ENTRY: int = 52
const FRAMES: int = 18
const END: int = 0xFF
const LOOSE: int = 11
const LOOSE_NAMES: int = 104 ## Where the pointers to the names start in `ground_pictures`.
const LOOSE_ORDER: int = 32


class Picture extends RefCounted:
	var texture: int = 0
	var frames: int = 0 ## The set the pictures are in.
	var order := PackedByteArray() ## Pairs: picture, then how long.
	var at: int = 0
	var timer: int = 0


var _atlas: NdsModelAtlas
var _set: int = -1
var _pictures: Array[Picture] = []
var _slide: NdsModelAnimation
var _sizes: Dictionary = {} ## Material name to its texture's size.
var _owner: StringName
var _frame: int = 0
var _lock := Mutex.new()


static func open(files: Gen4Files, atlas: NdsModelAtlas, land_set: int, slide: int) -> Gen4MapViewGround:
	var out := Gen4MapViewGround.new()
	out._atlas = atlas
	out._set = land_set
	if land_set < 0:
		return out
	if slide != Gen4MapViewArea.NONE:
		out._slide = NdsModelAnimation.parse(files.member(&"land_anime", slide))
	var names: PackedStringArray = atlas.texture_set(land_set).textures.names
	if not files.has(&"fldtanime"):
		out._open_loose(files, names)
		return out
	var list: PackedByteArray = files.member(&"fldtanime")
	for index: int in list.decode_u32(0) if list.size() > 4 else 0:
		var at: int = 4 + index * ENTRY
		var texture: int = names.find(list.slice(at, at + NdsModelDict.NAME).get_string_from_ascii())
		if texture >= 0:
			out._add(files.member(&"fldtanime", index + 1), texture, list.slice(at + NdsModelDict.NAME, at + ENTRY))
	return out


func _open_loose(files: Gen4Files, names: PackedStringArray) -> void:
	var table: PackedByteArray = files.member(&"table/ground_pictures")
	for index: int in LOOSE if not table.is_empty() else 0:
		var start: int = table.decode_u32(LOOSE_NAMES + index * 4) - table.decode_u32(LOOSE_NAMES)
		var texture: int = names.find(table.slice(start, start + NdsModelDict.NAME).get_string_from_ascii())
		if texture < 0:
			continue
		var file: PackedByteArray = files.member(StringName("fld_anime%d.bin" % index))
		var order := PackedByteArray()
		for at: int in range(LOOSE_ORDER, file.size() - 3, 4):
			order.append_array([file[at], file[at + 2]])
		order.resize(FRAMES * 2)
		_add(files.member(StringName(file.slice(0, LOOSE_ORDER).get_string_from_ascii().get_file())), texture, order)


func _add(file: PackedByteArray, texture: int, order: PackedByteArray) -> void:
	var frames: NdsTexture = NdsTexture.open(file)
	if frames == null or order.is_empty() or order[0] == END:
		return
	var out := Picture.new()
	out.texture = texture
	out.frames = _atlas.add_set(frames)
	for index: int in FRAMES:
		if order[index * 2] == END or order[index * 2] >= frames.count():
			break
		out.order.append_array(order.slice(index * 2, index * 2 + 2))
	if not out.order.is_empty():
		_pictures.append(out)


func learn(model: NdsModel, owner: StringName) -> void: ## A block's materials, before it is drawn.
	_lock.lock()
	_owner = owner
	for material: Dictionary in model.materials if _slide != null else []:
		_sizes[material["name"]] = material["size"]
	_lock.unlock()


func step() -> void: ## `FieldTextureAnimation`: a picture stays one step longer than its number says.
	for picture: Picture in _pictures:
		if picture.order[picture.at * 2 + 1] <= picture.timer:
			picture.timer = 0
			picture.at = (picture.at + 1) % (picture.order.size() / 2)
			_atlas.set_frame(_set, picture.texture, picture.frames, picture.order[picture.at * 2])
		else:
			picture.timer += 1
	if _slide == null:
		return
	_frame = (_frame + 1) % maxi(_slide.frames, 1)
	_lock.lock()
	for track: int in _slide.materials.size():
		var rows: Array = _atlas.rows_of(_owner, _slide.materials[track])
		if not rows.is_empty():
			var matrix: Transform2D = _slide.shift(track, _frame, _sizes.get(_slide.materials[track], Vector2.ONE))
			for row: int in rows:
				_atlas.set_matrix(row, matrix)
	_lock.unlock()
