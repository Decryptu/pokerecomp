class_name Gen4MapViewArea
extends RefCounted

## `area_data.c`: what the maps of one area share. Which props they may show and those props'
## textures, the ground's textures, the light, and the ground animations (`fldtanime`, and
## HeartGold's NSBTA for whole maps). Built once and handed to every block; safe on any thread.

const LAND: int = 1 ## In [method covers] and [member _sets].
const HEARTGOLD_LIGHTS: Array[int] = [1, 0, 3]
const NONE: int = 0xFFFF
const PLACEHOLDER: int = 0 ## `dmybox00`, shown for a prop the area does not list.

var number: int = 0
var light: int = 0
var outdoor: bool = true ## The ground and the props take the light's material colours, not only its lights.
var ground: Gen4MapViewGround
var land_set: int = -1
var _land: StringName ## Who owns the ground's rows.
var _files: Gen4Files
var _atlas: NdsModelAtlas
var _prop_set: int = -1
var _listed: Dictionary = {}
var _models: Dictionary = {} ## Model number to [Gen4MapViewModel].
var _lock := Mutex.new()
var _build: StringName = &"build_model"
var _list: StringName = &"bm_anime_list"
var _pairs := PackedByteArray()
var _family: StringName


static func open(files: Gen4Files, family: StringName, which: int, atlas: NdsModelAtlas) -> Gen4MapViewArea:
	var out := Gen4MapViewArea.new()
	var row: PackedByteArray = files.member(&"area_data", which)
	if row.size() < 8:
		return out
	out.number = which
	out._land = StringName("land:%d" % which)
	out._files = files
	out._atlas = atlas
	out._family = family
	var pairs: StringName = &"build_model_matshp.dat"
	if family == &"heartgold":
		out.outdoor = row[7] != 0
		out.light = HEARTGOLD_LIGHTS[row[7]] if row[7] < HEARTGOLD_LIGHTS.size() else 0
		pairs = &"bm_field_matshp.dat" if row[6] != 0 else &"bm_room_matshp.dat"
		if row[6] == 0:
			out._build = &"room_model"
			out._list = &"room_anime_list"
	else:
		out.light = row.decode_u16(6) if family == &"platinum" else int(row.decode_u16(6) == 0)
		out.outdoor = out.light == 0 or out.light == 3
	out._pairs = files.member(pairs)
	var props: int = row.decode_u16(0)
	var listed: PackedByteArray = files.member(&"area_build", props)
	for index: int in listed.decode_u16(0) if listed.size() >= 2 else 0:
		out._listed[listed.decode_u16(2 + index * 2)] = true
	out._prop_set = _open_set(files.member(&"areabm_texset", props), atlas)
	out.land_set = _open_set(files.member(&"map_tex_set", row.decode_u16(2)), atlas)
	out.ground = Gen4MapViewGround.open(files, atlas, out.land_set, row.decode_u16(4) if family == &"heartgold" else NONE)
	return out


static func _open_set(file: PackedByteArray, atlas: NdsModelAtlas) -> int:
	var textures: NdsTexture = NdsTexture.open(file)
	return -1 if textures == null else atlas.add_set(textures)


func covers(model: NdsModel) -> bool: ## Whether the ground textures hold everything a block draws.
	if land_set < 0:
		return false
	var textures: NdsTexture = _atlas.texture_set(land_set)
	for material: Dictionary in model.materials:
		if material["texture"] != "" and textures.textures.find(material["texture"]) < 0:
			return false
	return true


func bake_land(model: NdsModel, into: NdsModelMesh) -> void:
	ground.learn(model, _land)
	into.add(model, model.pose(), _atlas.add_model(model, land_set, _land, outdoor))


func model(which: int) -> Gen4MapViewModel: ## Null when neither it nor the placeholder can be read.
	var wanted: int = which if _listed.has(which) else PLACEHOLDER
	_lock.lock()
	var known: bool = _models.has(wanted)
	var out: Gen4MapViewModel = _models.get(wanted)
	_lock.unlock()
	if known:
		return out
	out = _open_model(wanted)
	_lock.lock()
	out = _models.get_or_add(wanted, out)
	_lock.unlock()
	return out


func _open_model(which: int) -> Gen4MapViewModel:
	var out: Gen4MapViewModel = Gen4MapViewModel.open(_atlas, which, _files.member(_build, which), _prop_set if _listed.has(which) else -1, outdoor)
	if out == null:
		return null
	out.set_pairs(_pairs)
	out.set_animations(_files.member(_list, which), func(id: int) -> PackedByteArray: return _files.member(&"bm_anime", id))
	out.finish()
	return out


func rest() -> void: ## No block is drawn with it any more: its material rows go to others, its textures stay.
	_lock.lock()
	for each: Gen4MapViewModel in _models.values():
		if each != null:
			_atlas.forget_model(each.owner)
	_models.clear()
	_lock.unlock()
	_atlas.forget_model(_land)


func step(part_of_day: int) -> void: ## 30 Hz.
	ground.step()
	_lock.lock()
	for each: Gen4MapViewModel in _models.values():
		if each != null:
			each.step(part_of_day)
	_lock.unlock()
