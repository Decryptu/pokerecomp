class_name Gen5WorldReachability
extends Gen4WorldReachability
## The same graph over Unova's zones, whose rails are a region of their own.


func _new_ground(files: Gen4Files) -> Gen4WorldGround:
	return Gen5WorldGround.new(files, _data.id, _maps)


func _link_all(built: Dictionary) -> void:
	super(built)
	var ground := _ground as Gen5WorldGround
	for key: int in built["labels"]:
		var label: Dictionary = built["labels"][key]
		if ground.carries(_data.gen4_files(), label["map"]):
			_tie_all(built, label)
		var rails: PackedInt32Array = _nodes_at(label, Gen5WorldGround.on_rail(0, 0), true)
		for cell: Vector2i in ground.joints(label["map"]):
			for step: Vector2i in [Vector2i.ZERO] + STEPS:
				for node: int in _standing(label, cell + step):
					_tie(built, node, rails[0])


static func _tie_all(built: Dictionary, label: Dictionary) -> void:
	var one: int = -1
	for node: int in range(int(label["base"]), int(label["base"]) + int(label["count"])):
		if built["needs"][node] == Gen4WorldGround.PLAIN:
			if one >= 0:
				_tie(built, one, node)
			one = node
