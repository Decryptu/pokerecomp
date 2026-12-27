class_name Gen5MapView
extends Gen4MapView
## The overworld of Generation 5, as [Gen5Field] has it: the blocks around the player with their things, the light of
## the hour and the season, fog, the outlines' colours, and what machinery and scripts move.

const EDGES: int = 16 ## Bytes of eight colours.
const GREY := Vector3i(16, 16, 16) ## In place of the last of them.

var _field: Gen5Field
var _wide := Vector2i.ONE ## Rings of blocks each way.
var _wraps: bool = false
var _season: int = 0
var _fogs: Dictionary = {} ## The zone's fog, before the light colours it.
var _machinery: Gen5MapViewMachinery


func _make_camera() -> Gen4MapViewCamera:
	return Gen5MapViewCamera.new()


func _make_light(which: int) -> Gen4MapViewLight:
	return Gen5MapViewLight.of(files, which, _season)


func _make_area(which: int) -> Gen4MapViewArea:
	return Gen5MapViewArea.of(files, Gen5Area.of(files, which, _season, family), atlas)


func _make_block() -> Gen4MapViewBlock:
	return Gen5MapViewBlock.new()


func _area_of_zone(zone: int) -> int:
	return _field.header_of(zone).get("area", -1)


func open_field(field: Gen5Field) -> void: ## The zone that it is in, all of it drawn anew.
	close()
	_field = field
	files = field.files
	family = field.family
	_id = field.data.id
	_season = field.season()
	_number = field.zone
	header = field.header
	matrix = field.ground.matrix
	_take_type(header.type)
	_begin_atlas()
	_area = header.area
	_take_time()
	shine(_area_of(_area).light)
	(camera as Gen5MapViewCamera).look(field.camera)
	camera.mark_edges(atlas, _edges((_area_of(_area) as Gen5MapViewArea).data.edges))
	set_lead(LEAD)
	_machinery = Gen5MapViewMachinery.new(files, atlas, self)
	_machinery.step(field.puzzle, camera.basis)
	set_zone_fog(field.zone)
	watched = _player()
	_middle = _cell(watched / TILE)
	_stream()
	if is_inside_tree():
		_rehearse()


func close() -> void:
	if _machinery != null:
		_machinery.close()
		_machinery = null
	super()


func _take_type(type: int) -> void: ## How many blocks the cartridge loads each way, and one ring at least: a window shows more.
	var types: PackedByteArray = Gen5Tables.of(files, &"map_types")
	var at: int = type * Gen5FieldGround.TYPE_ROW
	span = float(types.decode_s32(at)) / Gen4MapViewCamera.UNITS
	_wraps = types.decode_u32(at + 12) == 2
	_wide = Vector2i(maxi(types.decode_u16(at + 8) / 2, reach), maxi(types.decode_u16(at + 10) / 2, reach))


func _edges(number: int) -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	var table: PackedByteArray = files.member(&"edge_colors", 0)
	for index: int in EDGES / 2 if number * EDGES < table.size() else 0:
		var colour: int = table.decode_u16(number * EDGES + index * 2)
		out.append(Vector3i(colour & 31, colour >> 5 & 31, colour >> 10 & 31))
	if not out.is_empty():
		out[-1] = GREY
	return out


func _player() -> Vector3:
	return Vector3(_field.player.body.position) / Gen4MapViewCamera.UNITS


func _is_near(cell: Vector2i, further: int = 0) -> bool:
	var away: Vector2i = (cell - _middle).abs()
	return away.x <= _wide.x + further and away.y <= _wide.y + further


func _land_of(cell: Vector2i) -> int:
	return matrix.land(posmod(cell.x, matrix.width), posmod(cell.y, matrix.height)) if _wraps else super(cell)


func _stream() -> void:
	for z: int in range(-_wide.y, _wide.y + 1):
		for x: int in range(-_wide.x, _wide.x + 1):
			_want(_middle + Vector2i(x, z))


func _part_of_day() -> int:
	return _field.day_part()


func show_step() -> void: ## After each of the field's.
	watched = _player()
	if (camera as Gen5MapViewCamera).look(_field.camera):
		set_fog(_fog)
	_take_time()
	var middle: Vector2i = _cell(watched / TILE)
	if middle != _middle:
		_middle = middle
		_drop()
	_stream()
	_make_next()
	_finish(1)
	var haze: Dictionary = _machinery.haze
	_machinery.step(_field.puzzle, camera.basis)
	step()
	if (light as Gen5MapViewLight).changed or haze != _machinery.haze:
		_colour()


func _take_time() -> void:
	var now: Dictionary = _field.clock.now.call()
	set_time(int(now.hour) * 60 + int(now.minute))


func shine(number: int) -> void:
	super(number)
	_colour()


func _colour() -> void: ## By the light: the fog, and what is behind everything.
	var own := light as Gen5MapViewLight
	camera.environment.background_color = own.behind()
	var fogs: Dictionary = _fogs if _machinery == null or _machinery.haze.is_empty() else _machinery.haze
	set_fog({"table": plain_fog(), "colour": own.fog_colour()}.merged(fogs, true) if not fogs.is_empty() else {})


func set_zone_fog(zone: int) -> void:
	_fogs = Gen5ZoneWeather.fog(files, zone)
	_colour()


static func plain_fog() -> PackedByteArray: ## Even from nothing to nearly all.
	var out := PackedByteArray()
	for index: int in 32:
		out.append(index * 4 + index * 4 / 32)
	return out
