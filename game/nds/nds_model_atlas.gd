class_name NdsModelAtlas
extends RefCounted

## Everything a pixel of a scene's models needs, in three textures: the texels of every NSBTX used (one byte each), a row of 256 colours for each
## palette, and a row of eight cells for each material. Animations and the time of day only rewrite material rows. Safe to call from worker threads;
## [method commit] sends what changed and belongs to the main thread.

const WIDTH: int = 1024 ## Of a whole scene's atlas; one for a single thing can be narrower.
const FADING: Array[int] = [NdsModelMesh.CUTOUT, NdsModelMesh.BLENDED]
const CELLS: int = 8 ## Of four floats, a material row: texture area; palette, wrap, alpha, lights, fog and polygon number; texture matrix; its shift; the four colours.
const FLOATS: int = CELLS * 4
const FOG: int = 0x8000 ## In the polygon attribute word,
const FOGGED: int = 16 ## and beside a row's lights.
const BACK: int = 0x40
const FRONT: int = 0x80
const FULL: int = 31
const GILT: int = 17 ## In place of how white a picture is: its shades in gold (`TintPalette_CustomTone`).
const GOLD: Array[int] = [256, 180, 0] ## Of 256, red first.
const LIMIT: int = 1024 ## Rows, what a vertex's half float can still name.

var materials: Array[ShaderMaterial] = [] ## One a [NdsModelMesh] kind.
var lights: int = -1 ## A mask of those that a model which takes the scene's colours is in from here on (`NNS_G3dMdlUseGlbLightEnableFlag`); below 0, its file's.
var tone := Vector3i.ZERO ## What the greys of every set from here on are multiplied by, in 256ths; zero leaves their colours.
var _nearer: bool = false
var _width: int = WIDTH
var _others: Array[WeakRef] = [] ## Materials given out by [method more_materials].
var _sets: Array[NdsTexture] = []
var _texels: Image
var _colours := PackedByteArray()
var _rows := PackedFloat32Array() ## A power of two of them, so that a send is only a copy.
var _taken: int = 0
var _free: PackedInt32Array = [] ## Rows given back by [method forget_model].
var _deep_fog: bool = false
var _shelves: Array[Vector3i] = [] ## `(top, height, next free column)`.
var _bottom: int = 0
var _areas: Dictionary = {} ## `Vector2i(set, texture)` to its place in the atlas.
var _holed: Dictionary = {} ## `Vector2i(set, texture)` of those with an empty texel.
var _palettes: Dictionary = {}
var _known: Dictionary = {} ## What a row was made from to the row, so blocks share them.
var _named: Dictionary = {} ## `owner` to `material name` to its rows.
var _shared: Dictionary = {} ## Rows that take the scene's material colours.
var _drawn: Dictionary = {} ## `Vector2i(set, texture)` to the rows drawn with it, for [method set_frame].
var _scene_colours := PackedInt32Array([0, 0, 0, 0])
var _parameters: Dictionary = {}
var _lock := Mutex.new()
var _dirty_texels: bool = true
var _dirty_colours: bool = true
var _dirty_rows: bool = true
var _texel_texture := ImageTexture.new()
var _colour_texture := ImageTexture.new()
var _row_texture := ImageTexture.new()


## [param nearer] draws everything closer than it is without making it any bigger, by the shader's `nearer`, the way the DS games keep people in front
## of the wall they stand against. Its `faces` then also turns everything to the camera.
func _init(width: int = WIDTH, nearer: bool = false) -> void:
	NdsModelList.prepare()
	_width = width
	_nearer = nearer
	_texels = Image.create_empty(width, 64, false, Image.FORMAT_R8)
	var white := PackedByteArray()
	white.resize(1024)
	white.fill(255)
	_colours = white
	_shelves.append(Vector3i(0, 8, 8))
	_bottom = 8
	materials = _materials(false, nearer)


func _materials(jointed: bool, nearer: bool) -> Array[ShaderMaterial]:
	var out: Array[ShaderMaterial] = []
	for kind: int in NdsModelMesh.KINDS:
		var made := ShaderMaterial.new()
		made.shader = NdsModelShader.program(kind, jointed, nearer, _deep_fog and kind == NdsModelMesh.BLENDED)
		_dress(made)
		out.append(made)
	return out


func _dress(made: ShaderMaterial) -> void:
	made.set_shader_parameter(&"atlas", _texel_texture)
	made.set_shader_parameter(&"palettes", _colour_texture)
	made.set_shader_parameter(&"rows", _row_texture)
	for name: StringName in _parameters:
		made.set_shader_parameter(name, _parameters[name])


func deepen_fog() -> void: ## What is blended takes the fog of whatever lies behind it, as on the DS.
	_deep_fog = true
	materials[NdsModelMesh.BLENDED].shader = NdsModelShader.program(NdsModelMesh.BLENDED, false, _nearer, true)


func stand_over_nothing() -> void: ## For a scene with no picture behind it: see [method NdsModelShader.beneath].
	var whole := ShaderMaterial.new()
	whole.shader = NdsModelShader.beneath()
	whole.render_priority = Material.RENDER_PRIORITY_MIN + 1
	_dress(whole)
	_others.append(weakref(whole))
	materials[NdsModelMesh.BLENDED].next_pass = whole


## A set of its own for something with moving joints, which holds its `bones`, or for something with its own `nearer`.
func more_materials(jointed: bool = true) -> Array[ShaderMaterial]:
	var out: Array[ShaderMaterial] = _materials(jointed, _nearer or not jointed)
	for made: ShaderMaterial in out:
		_others.append(weakref(made))
	return out


func follow(material: ShaderMaterial) -> void: ## Has it told the scene's parameters too, from now on.
	for name: StringName in _parameters:
		material.set_shader_parameter(name, _parameters[name])
	_others.append(weakref(material))


func set_parameter(name: StringName, value: Variant) -> void: ## For every material: lights and fog.
	_parameters[name] = value
	for made: ShaderMaterial in materials:
		made.set_shader_parameter(name, value)
	var living: Array[WeakRef] = []
	for link: WeakRef in _others:
		var made := link.get_ref() as ShaderMaterial
		if made != null:
			made.set_shader_parameter(name, value)
			living.append(link)
	_others = living


func add_set(textures: NdsTexture) -> int:
	if tone != Vector3i.ZERO and textures != null:
		textures.tint_all(tone)
	_lock.lock()
	_sets.append(textures)
	var out: int = _sets.size() - 1
	_lock.unlock()
	return out


func texture_set(number: int) -> NdsTexture:
	_lock.lock()
	var out: NdsTexture = _sets[number] if number >= 0 else null
	_lock.unlock()
	return out


## A row for each material: `{row, kinds, double, hidden, colour}` as [method NdsModelMesh.add] wants. Models of one [param owner] share the rows of
## materials that are alike, which is what [method rows_of] then finds by name. [param shared] takes the scene's colours, not the file's.
func add_model(model: NdsModel, set_number: int, owner: StringName, shared: bool) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var textures: NdsTexture = texture_set(set_number)
	var ready: Dictionary = _decoded(model, set_number, textures)
	var holed: Array = ready.keys().filter(func(texture: int) -> bool: return textures.has_holes(texture, ready[texture]))
	_lock.lock()
	for texture: int in ready:
		_area(set_number, texture, ready[texture])
		if holed.has(texture):
			_holed[Vector2i(set_number, texture)] = true
	for material: Dictionary in model.materials:
		out.append(_row(material, set_number, textures, owner, shared))
	_lock.unlock()
	return out


## The texels the atlas does not have yet, worked out before anything is locked: that is the slow part, and the main thread writes rows meanwhile.
func _decoded(model: NdsModel, set_number: int, textures: NdsTexture) -> Dictionary:
	var out: Dictionary = {}
	for material: Dictionary in model.materials:
		var texture: int = textures.textures.find(material["texture"]) if textures != null else -1
		_lock.lock()
		var known: bool = _areas.has(Vector2i(set_number, texture))
		_lock.unlock()
		if texture >= 0 and not known and not out.has(texture):
			out[texture] = textures.indices(texture)
	return out


func _new_row() -> int:
	if not _free.is_empty():
		var again: int = _free[-1]
		_free.resize(_free.size() - 1)
		return again
	if _taken == LIMIT:
		push_error("A scene has more than %d materials." % LIMIT)
		return LIMIT - 1
	_taken += 1
	if _taken * FLOATS > _rows.size():
		_rows.resize(maxi(nearest_po2(_taken), 8) * FLOATS)
	return _taken - 1


func _row(material: Dictionary, set_number: int, textures: NdsTexture, owner: StringName, shared: bool) -> Dictionary:
	var key: Array = [owner, set_number, shared, material]
	if _known.has(key):
		return _known[key]
	var row: int = _new_row()
	var attributes: int = material["attributes"]
	var alpha: int = attributes >> 16 & FULL
	var texture: int = textures.textures.find(material["texture"]) if textures != null and material["texture"] != "" else -1
	_rows[row * FLOATS + 5] = material["wrap"]
	_rows[row * FLOATS + 6] = alpha / float(FULL)
	var half_clear: bool = texture >= 0 and textures.format(texture) in [NdsTexture.A3I5, NdsTexture.A5I3]
	var number: int = NdsEdgeLines.code(attributes >> 24 & 63, _holed.has(Vector2i(set_number, texture)), half_clear)
	_rows[row * FLOATS + 7] = (lights if shared and lights >= 0 else attributes & 15) | (FOGGED if attributes & FOG != 0 else 0) | number << 5
	_write_matrix(row, material["matrix"])
	if material.has("cast"):
		_rows[row * FLOATS + 5] = int(material["wrap"]) | NdsModelShader.CAST
		for index: int in 8:
			_rows[row * FLOATS + 8 + index] = (material["cast"] as Array)[index >> 2][index & 3]
	_write_texture(row, set_number, texture, textures.palettes.find(material["palette"]) if texture >= 0 else -1)
	if shared:
		_shared[row] = true
	_write_colours(row, _scene_colours if shared else PackedInt32Array([material["diffuse"], material["ambient"], material["specular"], material["emission"]]))
	var fades: bool = material.get("fades", false)
	var out: Dictionary = {
		"row": row, "kinds": FADING if fades else _kinds(alpha, textures, texture), "double": attributes & BACK != 0 and attributes & FRONT != 0,
		"hidden": alpha == 0 and not fades, "colour": material["diffuse"],
	}
	_known[key] = out
	var names: Dictionary = _named.get_or_add(owner, {})
	(names.get_or_add(material["name"], []) as Array).append(row)
	_dirty_rows = true
	return out


static func _kinds(alpha: int, textures: NdsTexture, texture: int) -> PackedInt32Array:
	if alpha != FULL:
		return [NdsModelMesh.BLENDED]
	if texture < 0:
		return [NdsModelMesh.SOLID]
	if textures.has_part_alpha(texture):
		return [NdsModelMesh.CUTOUT, NdsModelMesh.BLENDED]
	var kind: int = textures.format(texture)
	return [NdsModelMesh.CUTOUT if textures.clear_zero(texture) or kind == NdsTexture.A3I5 or kind == NdsTexture.A5I3 else NdsModelMesh.SOLID]


func rows_of(owner: StringName, name: String) -> Array:
	_lock.lock()
	var out: Array = ((_named.get(owner, {}) as Dictionary).get(name, []) as Array).duplicate()
	_lock.unlock()
	return out


func forget_model(owner: StringName) -> void: ## Its rows go to whoever asks next, so nothing may still be drawn with them.
	_lock.lock()
	for rows: Array in (_named.get(owner, {}) as Dictionary).values():
		for row: int in rows:
			_free.append(row)
			_shared.erase(row)
			for users: Dictionary in _drawn.values():
				users.erase(row)
	_named.erase(owner)
	for key: Array in _known.keys():
		if key[0] == owner:
			_known.erase(key)
	_lock.unlock()


## Left alone when the set has no such texture. [param white], of sixteen, is how far the colours are blended to white, below 0 to black.
func set_picture(rows: Array, set_number: int, texture: int, palette: int, white: int = 0) -> void:
	if texture < 0 or set_number < 0:
		return
	_lock.lock()
	for row: int in rows:
		_write_texture(row, set_number, texture, palette, white)
	_dirty_rows = true
	_lock.unlock()


## One frame of a texture that is animated for everybody: whatever is drawn with it now takes its
## texels from [param frame] of another set, and keeps its palette.
func set_frame(set_number: int, texture: int, frame_set: int, frame: int) -> void:
	_lock.lock()
	for row: int in _drawn.get(Vector2i(set_number, texture), {}):
		_write_area(row, _area(frame_set, frame))
	_dirty_rows = true
	_lock.unlock()


func set_matrix(row: int, matrix: Transform2D) -> void:
	_lock.lock()
	_write_matrix(row, matrix)
	_dirty_rows = true
	_lock.unlock()


func set_alpha(row: int, alpha: int) -> void:
	_lock.lock()
	_rows[row * FLOATS + 6] = alpha / float(FULL)
	_dirty_rows = true
	_lock.unlock()


func set_fogged(row: int, on: bool) -> void:
	_lock.lock()
	var style: int = int(_rows[row * FLOATS + 7])
	_rows[row * FLOATS + 7] = style | FOGGED if on else style & ~FOGGED
	_dirty_rows = true
	_lock.unlock()


func set_lights(row: int, which: int) -> void: ## A bit for each of the four.
	_lock.lock()
	_rows[row * FLOATS + 7] = int(_rows[row * FLOATS + 7]) & ~15 | which
	_dirty_rows = true
	_lock.unlock()


func set_colours(row: int, colours: PackedInt32Array) -> void: ## Diffuse, ambient, specular, emission.
	_lock.lock()
	_write_colours(row, colours)
	_dirty_rows = true
	_lock.unlock()


func set_scene_colours(colours: PackedInt32Array) -> void:
	_lock.lock()
	_scene_colours = colours
	for row: int in _shared:
		_write_colours(row, colours)
	_dirty_rows = true
	_lock.unlock()


func commit() -> void:
	_lock.lock()
	if _dirty_texels:
		if _texel_texture.get_size() == Vector2(_texels.get_size()):
			_texel_texture.update(_texels)
		else:
			_texel_texture.set_image(_texels)
	if _dirty_colours:
		_send(_colour_texture, _colours.duplicate(), 256, Image.FORMAT_RGBA8)
	if _dirty_rows and not _rows.is_empty():
		_send(_row_texture, _rows.to_byte_array(), CELLS, Image.FORMAT_RGBAF)
	_dirty_texels = false
	_dirty_colours = false
	_dirty_rows = false
	_lock.unlock()


## The height only doubles, so most sends reuse the texture they had.
static func _send(texture: ImageTexture, bytes: PackedByteArray, width: int, format: Image.Format) -> void:
	var line: int = width * (4 if format == Image.FORMAT_RGBA8 else 16)
	var height: int = nearest_po2(bytes.size() / line)
	bytes.resize(height * line)
	var image: Image = Image.create_from_data(width, height, false, format, bytes)
	if texture.get_height() == height:
		texture.update(image)
	else:
		texture.set_image(image)


func _write_matrix(row: int, matrix: Transform2D) -> void:
	var at: int = row * FLOATS + 8
	_rows[at] = matrix.x.x
	_rows[at + 1] = matrix.x.y
	_rows[at + 2] = matrix.y.x
	_rows[at + 3] = matrix.y.y
	_rows[at + 4] = matrix.origin.x
	_rows[at + 5] = matrix.origin.y


func _write_colours(row: int, colours: PackedInt32Array) -> void:
	for index: int in 4:
		var at: int = row * FLOATS + 16 + index * 4
		_rows[at] = colours[index] & 31
		_rows[at + 1] = colours[index] >> 5 & 31
		_rows[at + 2] = colours[index] >> 10 & 31


func _write_texture(row: int, set_number: int, texture: int, palette: int, white: int = 0) -> void:
	var area := Rect2i(0, 0, 1, 1)
	var line: int = 0
	if texture >= 0:
		area = _area(set_number, texture)
		line = _palette(set_number, texture, palette, white)
		(_drawn.get_or_add(Vector2i(set_number, texture), {}) as Dictionary)[row] = true
	_write_area(row, area)
	_rows[row * FLOATS + 4] = line


func _write_area(row: int, area: Rect2i) -> void:
	var at: int = row * FLOATS
	_rows[at] = area.position.x
	_rows[at + 1] = area.position.y
	_rows[at + 2] = area.size.x
	_rows[at + 3] = area.size.y


func _palette(set_number: int, texture: int, palette: int, white: int) -> int:
	var textures: NdsTexture = _sets[set_number]
	var kind: int = textures.format(texture)
	var key := Vector4i(set_number, palette, kind, white << 1 | int(textures.clear_zero(texture)))
	if not _palettes.has(key):
		_palettes[key] = _colours.size() / 1024
		_colours.append_array(_whitened(textures.colours(palette, kind, textures.clear_zero(texture)), white))
		_dirty_colours = true
	return _palettes[key]


static func _gilded(colours: PackedByteArray) -> PackedByteArray:
	for at: int in range(0, colours.size(), 4):
		var shade: int = 76 * (colours[at] >> 3) + 151 * (colours[at + 1] >> 3) + 29 * (colours[at + 2] >> 3) >> 8
		for part: int in GOLD.size():
			var level: int = GOLD[part] * shade >> 8
			colours[at + part] = level << 3 | level >> 2
	return colours


static func _whitened(colours: PackedByteArray, by: int) -> PackedByteArray: ## `BlendPalette`
	if by == GILT:
		return _gilded(colours)
	if by != 0:
		var to: int = 0xFF if by > 0 else 0
		for at: int in colours.size():
			if at & 3 != 3:
				colours[at] += (to - colours[at]) * absi(by) / 16
	return colours


func _area(set_number: int, texture: int, ready: PackedByteArray = []) -> Rect2i:
	var key := Vector2i(set_number, texture)
	if not _areas.has(key):
		var textures: NdsTexture = _sets[set_number]
		var size: Vector2i = textures.size(texture)
		var texels: PackedByteArray = ready if not ready.is_empty() else textures.indices(texture)
		if texels.size() != size.x * size.y:
			return Rect2i(0, 0, 1, 1)
		var at: Vector2i = _room(size)
		_texels.blit_rect(Image.create_from_data(size.x, size.y, false, Image.FORMAT_R8, texels), Rect2i(Vector2i.ZERO, size), at)
		_areas[key] = Rect2i(at, size)
		_dirty_texels = true
	return _areas[key]


## Sizes are powers of two, so shelves of one height leave no gap worth filling.
func _room(size: Vector2i) -> Vector2i:
	for index: int in _shelves.size():
		var shelf: Vector3i = _shelves[index]
		if shelf.y == size.y and shelf.z + size.x <= _width:
			_shelves[index].z += size.x
			return Vector2i(shelf.z, shelf.x)
	var top: int = _bottom
	_shelves.append(Vector3i(top, size.y, size.x))
	_bottom += size.y
	if _bottom > _texels.get_height():
		_texels.crop(_width, nearest_po2(_bottom))
	return Vector2i(0, top)


func stats() -> Dictionary:
	return {"rows": _taken - _free.size(), "palettes": _colours.size() / 1024, "texels": _texels.get_size(), "textures": _areas.size()}
