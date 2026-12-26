class_name Gen4CreditsTrees
extends Gen4TitleView

## What the player rides past in Platinum's credits: rows of one model or another, all of them coming nearer and going
## back to the row's far end (`ECCommon_Scroll3DModels`). Numbers are the cartridge's, 4096 to the unit.

const FROM := Vector3(-31712.0, -142304.0, 496744.0) / NdsFixed.ONE
const TOWARDS := Vector3(-31712.0, -67780.0, -5704.0) / NdsFixed.ONE
const HALF_OF_VIEW: int = 22 * 0xFFFF / 360
const CLOSEST: float = 1.0
const REACH: float = 900.0
const APART := Vector3i(116736, 178176, 290816) ## Between two of a row.
const START := Vector2i(-217088, 28672) ## Down and away; how far across is the row's own.


class Row extends RefCounted:
	var count: int
	var start: Vector3i
	var each: Vector3i ## What a step adds.
	var places: Array[Vector3i] = []
	var nodes: Array[Node3D] = []


	func _init(many: int, speed: int, across: int) -> void:
		count = many
		start = Vector3i(across, START.x, START.y)
		each = APART * count / speed
		for index: int in count:
			places.append(start - APART * index)


	func step() -> int: ## Which of them went back to the far end, or -1.
		var out: int = -1
		for index: int in count:
			places[index] += each
			if places[index].x >= start.x:
				places[index] -= APART * count
				out = index
		return out


var rows: Array[Row] = []
var _kinds: Dictionary = {} ## A member of the archive to its [Gen4ModelBody], never drawn itself.


func _init() -> void:
	super()
	camera.near = CLOSEST
	camera.far = REACH
	camera.set_half_view(HALF_OF_VIEW * Gen4MapViewCamera.TURN)
	camera.look_at_from_position(FROM, TOWARDS)


func over(surface: Gen4Surface, priority: int) -> Gen4CreditsTrees:
	z_index = Gen4Surface.plane(priority, Gen4Surface.LAYERS - 1)
	surface.add_child(self)
	return self


func learn(files: Gen4Files, archive: StringName, member: int, colours: PackedInt32Array = []) -> void: ## [param colours] are used in place of the model's own: diffuse, ambient, specular, emission.
	var body: Gen4ModelBody = add(files, archive, member, [])
	_room.remove_child(body.place)
	body.pose(camera.basis)
	if not colours.is_empty():
		for material: Dictionary in body.model.materials:
			for row: int in _atlas.rows_of(StringName("%s %d" % [archive, member]), material["name"]):
				_atlas.set_colours(row, colours)
	_kinds[member] = body


func plant(many: int, speed: int, across: int, kind: Callable) -> Row: ## [param kind] tells the member that stands at each place of the row.
	var out := Row.new(many, speed, across)
	rows.append(out)
	for index: int in many:
		out.nodes.append(null)
		stand(out, index, kind.call(index))
	return out


func stand(row: Row, index: int, member: int) -> void:
	if row.nodes[index] != null:
		row.nodes[index].queue_free()
	row.nodes[index] = (_kinds[member] as Gen4ModelBody).place.duplicate()
	_room.add_child(row.nodes[index])
	row.nodes[index].position = _place(row, index)


static func _place(row: Row, index: int) -> Vector3:
	return Vector3(row.places[index]) / NdsFixed.ONE


func step() -> void: ## Shows where the rows' own steps left them.
	for row: Row in rows:
		for index: int in row.count:
			row.nodes[index].position = _place(row, index)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for body: Gen4ModelBody in bodies:
			if is_instance_valid(body.place):
				body.place.free()
