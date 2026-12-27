class_name Gen5MapViewBlock
extends Gen4MapViewBlock
## A block of a map of Generation 5, with the things that [Gen5PropSet] lays on it.


func _read(bytes: PackedByteArray) -> Gen4Land:
	return Gen5Land.parse(bytes)


func _lay_props() -> void:
	var rows: Array[Dictionary] = (area as Gen5MapViewArea).things.lay(land as Gen5Land, position)
	for index: int in rows.size():
		var model: Gen4MapViewModel = area.model(rows[index].index)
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
