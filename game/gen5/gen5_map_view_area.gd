class_name Gen5MapViewArea
extends Gen4MapViewArea
## What the blocks of one area share when they are drawn: see [Gen5Area] and [Gen5PropSet].

var data: Gen5Area
var things: Gen5PropSet


static func of(files: Gen4Files, area: Gen5Area, atlas: NdsModelAtlas) -> Gen5MapViewArea:
	var out := Gen5MapViewArea.new()
	out.data = area
	out.things = Gen5PropSet.of(files, area)
	out.number = area.number
	out.light = area.lights
	out.outdoor = false
	out._land = StringName("land:%d" % area.number)
	out._files = files
	out._atlas = atlas
	for index: int in out.things.count:
		out._listed[index] = true
	out._prop_set = _open_set(files.member(out.things.textures(), out.things.number), atlas)
	out.land_set = _open_set(files.member(&"map_tex_set", area.textures), atlas)
	out.ground = Gen5MapViewGround.of(files, atlas, out.land_set, area.moving_textures, area.changing_textures)
	return out


func _open_model(which: int) -> Gen4MapViewModel:
	if not _listed.has(which):
		return null
	var out: Gen4MapViewModel = Gen4MapViewModel.open(_atlas, which, things.model(which), _prop_set, false)
	if out == null:
		return null
	var mover: Gen5PropSet.Mover = things.mover(which)
	out.looping = mover in [Gen5PropSet.Mover.ALWAYS, Gen5PropSet.Mover.BY_HOUR]
	out.by_hour = mover == Gen5PropSet.Mover.BY_HOUR
	for index: int in mini(things.movements(which), things.together(which)) if mover == Gen5PropSet.Mover.ALWAYS else things.movements(which):
		out.animations.append(things.movement(which, index))
	for file: PackedByteArray in out.animations:
		out.model.expect(file)
	out.model.pose()
	out.moving = out.model.faces_camera and out.model.nodes.size() > 1
	out.finish()
	return out


func land_rows(model: NdsModel) -> Array[Dictionary]:
	ground.learn(model, _land)
	return _atlas.add_model(model, land_set, _land, outdoor)


func movements(which: int) -> Array[PackedByteArray]:
	var out: Array[PackedByteArray] = []
	for index: int in things.movements(which):
		out.append(things.movement(which, index))
	return out
