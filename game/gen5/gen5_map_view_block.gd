class_name Gen5MapViewBlock
extends Gen4MapViewBlock
## A block of a map of Generation 5, with the things that [Gen5PropSet] lays on it.

const FAR := AABB(Vector3.ONE * -2048.0, Vector3.ONE * 4096.0)

var _model: NdsModel ## The land's, once some of it turns with the camera, as Castelia's mist does.
var _cards: NdsModelMesh
var _paints: Array[ShaderMaterial] = []
var _facing: Basis


func _read(bytes: PackedByteArray) -> Gen4Land:
	return Gen5Land.parse(bytes)


func _bake(model: NdsModel) -> void:
	var rows: Array[Dictionary] = (area as Gen5MapViewArea).land_rows(model)
	_ground.add(model, _draws(model, false), rows)
	if model.faces_camera:
		_model = model
		_cards = NdsModelMesh.new()
		_cards.add(model, _draws(model, true), rows, true)


static func _draws(model: NdsModel, turns: bool, facing := Basis.IDENTITY) -> Array[Dictionary]:
	return model.pose({}, facing).filter(func(draw: Dictionary) -> bool: return (draw["now"] as NdsModelPose.Matrix).turns == turns)


func attach(backing: ShaderMaterial) -> void:
	super(backing)
	if _cards != null:
		_paints = _atlas.more_materials()
		_stand(_cards.mesh(_paints)).custom_aabb = FAR


func step(facing: Basis) -> void:
	super(facing)
	if _cards == null or facing == _facing:
		return
	_facing = facing
	var bones: PackedVector4Array = _cards.matrices(_draws(_model, true, facing))
	for paint: ShaderMaterial in _paints:
		paint.set_shader_parameter(&"bones", bones)


func _lay_props() -> void:
	var rows: Array[Dictionary] = (entered as Gen5MapViewArea).things.lay(land as Gen5Land, position)
	for index: int in rows.size():
		var model: Gen4MapViewModel = entered.model(rows[index].index)
		if model == null:
			continue
		var out := Gen4MapViewProp.new()
		out.setup(_atlas, rows[index].index, model)
		out.index = index
		out.position = rows[index].at
		out.turn = turned(rows[index].turn)
		props.append(out)


static func turned(by: int) -> Basis:
	return Basis(Vector3.UP, by * TAU / 65536.0)
