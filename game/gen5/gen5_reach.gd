class_name Gen5Reach
extends NdsReach
## The squares of a zone in Unova that somebody can come to. Nobody of a mod walks on rails.

var _field: WeakRef


func _init(field: Gen5Field, in_water: bool) -> void:
	_field = weakref(field)
	super(field.ground, field.zone, field.player.body, in_water, field.events.warps)


func _is_inside(cell: Vector2i) -> bool:
	return Gen5WorldAPI.zone_at(_field.get_ref(), cell) == map


func _leads(cell: Vector2i, way: int, to: Vector2i) -> bool:
	var ground: Gen5FieldGround = _ground
	var from := Vector3i(Gen4FieldGround.centre(cell.x), heights[cell], Gen4FieldGround.centre(cell.y))
	var next := Vector3i(Gen4FieldGround.centre(to.x), heights[cell], Gen4FieldGround.centre(to.y))
	return ground.stops(from, way) == 0 and (swims or not Gen5FieldTiles.has(ground.feel(next).y, Gen5FieldTiles.Flag.WATER))


func _wild_at(cell: Vector2i) -> StringName:
	var at := Vector3i(Gen4FieldGround.centre(cell.x), heights[cell], Gen4FieldGround.centre(cell.y))
	return Gen5WorldAPI.method_on((_ground as Gen5FieldGround).feel(at).y)
