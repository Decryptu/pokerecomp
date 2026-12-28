class_name Gen5WorldReachability
extends Gen4WorldReachability
## The same graph over Unova's zones, whose rails are a region of their own.


func _new_ground(files: Gen4Files) -> Gen4WorldGround:
	return Gen5WorldGround.new(files, _data.id, _maps)


func _link_all(built: Dictionary) -> void:
	super(built)
	for key: int in built["labels"]:
		var label: Dictionary = built["labels"][key]
		var rails: PackedInt32Array = _nodes_at(label, Gen5WorldGround.on_rail(0, 0), true)
		for cell: Vector2i in (_ground as Gen5WorldGround).joints(label["map"]):
			for step: Vector2i in [Vector2i.ZERO] + STEPS:
				for node: int in _standing(label, cell + step):
					_tie(built, node, rails[0])
