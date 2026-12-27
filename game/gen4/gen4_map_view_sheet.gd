class_name Gen4MapViewSheet
extends RefCounted

## What an `object_event_gfx` id looks like, for [Gen4ObjectSprite]s to share: a little card that faces the camera with an `mmodel` NSBTX on it and
## the animations that pick its pictures, or a small `fldeff` model, a signpost for one. The tables are the cartridge's own; HeartGold packs them
## differently.

const END: int = 0xFFFF
const HEARTGOLD_END: int = 0xFF
const NO_KIND: int = 63
const SHADOWS: Dictionary = {&"heartgold": [31, 31]} ## `kage` in `fldeff`, by a graphics id's kind of shadow less one: the larger one there, 32, is never drawn.
const SINNOH_SHADOWS: Array = [17, 17]
const DIAMOND_BOARDS: int = 0x5B ## Its six signposts in a row, then `book` and `door2`.
const DIAMOND_OTHERS: Dictionary = {0xB7: 79, 0xD1: 110}
const DIAMOND_BACK: float = -2.0 ## `ov06_0224A1DC` draws them this much behind; the others have a table of places.
const UNITS: float = 4096.0
const GILDED: Vector2i = Vector2i(415, 420) ## HeartGold: statues of followers.
const GOLD: Vector3i = Vector3i(256, 180, 0)
const ICONS: int = 0x10000 ## From here on, the party icons by [method Gen4Pics.icon_number]: what mods put on a map.
const ICON_CARD: int = 1 ## Whose card they are drawn on.

var atlas := NdsModelAtlas.new(256, true)
var model: NdsModel
var texture_set: int = -1
var shadow: int = 0 ## 0 none, else which kind.
var offset := Vector3.ZERO
var flat: bool = false ## A card with pictures, not a model.
var style: int = Gen4MapViewPerson.Style.PERSON ## How whoever wears it moves.
var motions: Array[Vector3i] = [] ## First frame, last frame, 0 to loop or 1 to stop there.
var tracks: int = 0 ## What it leaves on sand and snow: 1 for feet, 2 for wheels.
var mirrored: bool = false ## Water shows it upside down.
var clips: Array[PackedByteArray] = [] ## An effect's animation files, which each of them plays by itself.
var loops: int = 1 ## How often.
var mirror: NdsModel
var _frames := PackedInt32Array() ## Of the frame sequence: when each picture starts.
var _pictures := PackedInt32Array()
var _palettes := PackedInt32Array()


static func open(files: Gen4Files, id: StringName, graphics: int) -> Gen4MapViewSheet: ## Null when the id shows nothing.
	var out := Gen4MapViewSheet.new()
	var family: StringName = Gen4Layout.family(id)
	if graphics >= ICONS:
		return out if out._lay_icon(files, family, graphics - ICONS) else null
	if graphics < -1:
		return out if out._find_kind(files, family, Gen4MapViewEffect.look(graphics)) else null
	var found: bool = out._find_heartgold(files, id, graphics) if family == &"heartgold" else out._find_sinnoh(files, id, graphics)
	if found:
		return out if out.model != null else null
	return out if out._find_effect(files, family, graphics) else null


static func open_effect(files: Gen4Files, member: int) -> Gen4MapViewSheet: ## A `fldeff` model on its own, null for none.
	var out := Gen4MapViewSheet.new()
	return out if out._load_model(files, &"fldeff", member) else null


static func open_shadow(files: Gen4Files, family: StringName, kind: int) -> Gen4MapViewSheet:
	return open_effect(files, (SHADOWS.get(family, SINNOH_SHADOWS) as Array)[clampi(kind, 1, 2) - 1])


func _find_sinnoh(files: Gen4Files, id: StringName, graphics: int) -> bool:
	var details: int = _pair(files.member(&"table/object_details"), graphics)
	shadow = maxi(details, 0) >> 4 & 3
	tracks = maxi(details, 0) >> 6 & 15
	mirrored = maxi(details, 0) >> 10 & 3 != 0
	style = _style_of(files.member(&"table/object_renderers"), graphics)
	var texture: int = _pair(files.member(&"table/object_sprites"), graphics)
	var kinds: PackedByteArray = files.member(&"table/object_kinds")
	for at: int in range(0, kinds.size(), 16):
		if kinds.decode_s32(at) == graphics and texture >= 0 and graphics != END:
			var card: int = _pair(files.member(&"table/object_models"), kinds.decode_s32(at + 4))
			var sequence: int = _pair(files.member(&"table/object_sequences"), kinds.decode_s32(at + 8))
			_load_card(files, id, [card, texture, sequence, kinds.decode_u32(at + 12)])
			return true
	return false


static func _style_of(renderers: PackedByteArray, graphics: int) -> int: ## Ids that share a renderer share its address.
	var own: int = _pair(renderers, graphics)
	for example: int in Gen4MapViewPerson.EXAMPLES:
		if _pair(renderers, example) == own:
			return Gen4MapViewPerson.EXAMPLES[example]
	return Gen4MapViewPerson.Style.PERSON


static func _pair(table: PackedByteArray, key: int) -> int: ## The second of a row of two words, -1 without that row.
	for at: int in range(0, table.size(), 8):
		if table.decode_s32(at) == key and key != END:
			return table.decode_s32(at + 4)
	return -1


func _find_heartgold(files: Gen4Files, id: StringName, graphics: int) -> bool:
	var rows: PackedByteArray = files.member(&"table/object_sprites")
	for at: int in range(0, rows.size() - 6, 6):
		if rows.decode_u16(at) == graphics:
			var bits: int = rows.decode_u16(at + 4)
			var details: int = files.member(&"table/object_details").decode_u16((bits & 31) * 2)
			shadow = details >> 4 & 3
			tracks = details >> 7 & 15
			mirrored = details >> 11 != 0
			style = bits >> 5 & 31
			if bits >> 10 == NO_KIND:
				return false
			var kind: PackedByteArray = files.member(&"table/object_kinds").slice((bits >> 10) * 8)
			var card: int = _short_pair(files.member(&"table/object_models"), kind[2])
			var sequence: int = _short_pair(files.member(&"table/object_sequences"), kind[3])
			_load_card(files, id, [card, rows.decode_u16(at + 2), sequence, kind.decode_u32(4)], graphics >= GILDED.x and graphics <= GILDED.y)
			return true
	return false


static func _short_pair(table: PackedByteArray, key: int) -> int:
	for at: int in range(0, table.size(), 4):
		if table.decode_u16(at) == key and key != HEARTGOLD_END:
			return table.decode_u16(at + 2)
	return -1


## [param from]: the card's model, its NSBTX and its frame sequence in `mmodel`, and the address of its animations in the overlay.
func _load_card(files: Gen4Files, id: StringName, from: Array, gilded: bool = false) -> void:
	var textures: NdsTexture = NdsTexture.open(files.member(&"mmodel", from[1]))
	if gilded and textures != null:
		textures.tint(0, GOLD)
	if not _lay_card(files, &"mmodel", from[0], textures, files.member(&"mmodel", from[2])):
		return
	offset = Vector3(0.0, 0.0, 6.0)
	var table: PackedByteArray = files.member(&"table/object_motions")
	var at: int = int(from[3]) - int(Gen4Tables.ROWS[&"object_motions"][id][1])
	while at >= 0 and at + 12 <= table.size() and table.decode_s32(at + 8) < 2:
		motions.append(Vector3i(table.decode_s32(at), table.decode_s32(at + 4), table.decode_s32(at + 8)))
		at += 12


func _lay_card(files: Gen4Files, archive: StringName, member: int, textures: NdsTexture, sequence: PackedByteArray) -> bool:
	if textures == null or not _load_model(files, archive, member):
		model = null
		return false
	flat = true
	texture_set = atlas.add_set(textures)
	_read_sequence(sequence, textures)
	_paper(model)
	return true


func _lay_icon(files: Gen4Files, family: StringName, number: int) -> bool: ## [method Gen4ObjectSprite.seek] picks one of its pictures.
	var card: int = -1
	var kinds: PackedByteArray = files.member(&"table/object_kinds")
	for at: int in range(0, kinds.size() if family != &"heartgold" else 0, 16):
		if kinds.decode_s32(at) == ICON_CARD:
			card = _pair(files.member(&"table/object_models"), kinds.decode_s32(at + 4))
	var icon: Gen4IconTexture = Gen4IconTexture.of(files, number) if card >= 0 else null
	if not _lay_card(files, &"mmodel", card, icon, PackedByteArray()):
		return false
	_frames = PackedInt32Array(range(icon.count()))
	_pictures = _frames.duplicate()
	_palettes.resize(_frames.size())
	_palettes.fill(0)
	motions = [Vector3i(0, _frames.size() - 1, 1)]
	offset = Vector3(0.0, 0.0, 6.0)
	shadow = 1
	style = Gen4MapViewPerson.Style.STILL
	return true


func _paper(card: NdsModel) -> void: ## With the set's own names, which the card's do not match.
	var textures: NdsTexture = atlas.texture_set(texture_set)
	for material: Dictionary in card.materials:
		material["attributes"] = int(material["attributes"]) | NdsModelAtlas.FOG # `ov5_021EDDDC`: every card asks for it.
		material["texture"] = textures.textures.names[_pictures[0]]
		material["palette"] = textures.palettes.names[_palettes[0]]


func _find_kind(files: Gen4Files, family: StringName, kind: int) -> bool: ## One of [enum Gen4MapViewEffect.Kind].
	var gold: bool = family == &"heartgold"
	var diamond: bool = family == &"diamond"
	var from: Array = Gen4MapViewEffect.card(kind)
	if not from.is_empty():
		var first: int = 3 if gold else 0
		var sequence: int = from[first + 2] + (Gen4MapViewEffect.DIAMOND_SEQUENCES if diamond else 0)
		motions = [Vector3i(0, from[6], 1)]
		return _lay_card(files, &"fldeff", from[first], NdsTexture.open(files.member(&"fldeff", from[first + 1])), files.member(&"fldeff", sequence))
	var track: int = 0
	if kind >= Gen4MapViewEffect.Kind.SAND_TRACKS:
		track = (kind - Gen4MapViewEffect.Kind.SAND_TRACKS) % Gen4MapViewEffect.TRACKS
	var pair: Array = Gen4MapViewEffect.MODELS[kind - track].slice(2 if gold else 0)
	if pair[1] >= 0:
		clips = [files.member(&"fldeff", pair[1] + (Gen4MapViewEffect.DIAMOND_ANIMATIONS if diamond else 0))]
	return pair[0] >= 0 and _load_model(files, &"fldeff", pair[0] + track)


func _load_model(files: Gen4Files, archive: StringName, member: int) -> bool:
	var file: PackedByteArray = files.member(archive, member)
	model = NdsModel.parse(file)
	if model == null:
		return false
	var own: NdsTexture = NdsTexture.open(file)
	texture_set = atlas.add_set(own) if own != null else -1
	model.pose()
	atlas.set_parameter(&"faces", model.faces_camera)
	return true


func _read_sequence(bytes: PackedByteArray, textures: NdsTexture) -> void: ## `BillboardGfxSequence`.
	var count: int = bytes.decode_u32(0) if bytes.size() >= 4 else 0
	for index: int in count:
		_frames.append(bytes.decode_u16(4 + index * 2))
		_pictures.append(mini(bytes[4 + count * 2 + index], textures.count() - 1))
		_palettes.append(mini(bytes[4 + count * 3 + index], textures.palettes.names.size() - 1))
	if count == 0:
		_frames.append(0)
		_pictures.append(0)
		_palettes.append(0)


func _find_effect(files: Gen4Files, family: StringName, graphics: int) -> bool: ## `ov5_021F10E8.c`: the objects that are models.
	var table: PackedByteArray = files.member(&"table/object_effects")
	var member: int = -1
	if family == &"diamond":
		var board: int = graphics - DIAMOND_BOARDS
		member = table.decode_u32(board * 4) if board >= 0 and board < table.size() / 4 else int(DIAMOND_OTHERS.get(graphics, -1))
		offset.z = DIAMOND_BACK if board >= 0 and board < table.size() / 4 else 0.0
	else:
		member = _pair(table, graphics)
	var places: PackedByteArray = files.member(&"table/object_places")
	for at: int in range(0, places.size(), 16):
		if places.decode_s32(at) == graphics:
			offset = Vector3(places.decode_s32(at + 4), places.decode_s32(at + 8), places.decode_s32(at + 12)) / UNITS
	return member >= 0 and _load_model(files, &"fldeff", member)


func pictures() -> NdsTexture: ## What a flat one is drawn with, null for a model.
	return atlas.texture_set(texture_set) if flat else null


func picture_at(frame: float, shiny: bool = false) -> Vector2i: ## The texture and the palette of a frame of the sequence.
	var found: int = 0
	for index: int in _frames.size():
		if _frames[index] > int(frame):
			break
		found = index
	return Vector2i(_pictures[found], 1 if shiny else _palettes[found])


func mirrored_mesh(files: Gen4Files, member: int, owner: StringName) -> ArrayMesh: ## Its pictures on another card, of `fldeff`.
	if mirror == null:
		mirror = NdsModel.parse(files.member(&"fldeff", member))
		if mirror == null:
			return null
		mirror.pose()
		_paper(mirror)
	var made := NdsModelMesh.new()
	made.add(mirror, mirror.pose(), atlas.add_model(mirror, texture_set, owner, flat))
	atlas.commit()
	return made.mesh(atlas.materials)


## The model with material rows of [param owner]'s own.
func mesh(owner: StringName) -> ArrayMesh:
	return bake(owner).mesh(atlas.materials)


func bake(owner: StringName, jointed: bool = false) -> NdsModelMesh:
	var made := NdsModelMesh.new()
	made.add(model, model.pose(), _rows(owner), jointed)
	atlas.commit()
	return made


func _rows(owner: StringName) -> Array[Dictionary]:
	return atlas.add_model(model, texture_set, owner, flat)
