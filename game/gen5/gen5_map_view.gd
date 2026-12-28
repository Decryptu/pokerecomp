class_name Gen5MapView
extends Gen4MapView
## The overworld of Generation 5, as [Gen5Field] has it.

const EDGES: int = 16 ## Bytes of eight colours.
const GREY := Vector3i(16, 16, 16) ## In place of the last of them.
const NO_EDGES := Vector2i(289, 316) ## The gates of the Entralink's worlds.
const FADED := Vector3i(155, 135, 85) ## The colours of a memory, but for its people.
const LEADS: Array[float] = [0x136 / 4096.0, 0x1EE / 4096.0] ## How much nearer than they are people are drawn, by the zone's `projection`.
const ROWS: Array[String] = [ ## What the field tells the scene; of `zone`, only when the player walked there.
	"weather", "zone", "flash", "land_changed", "phenomenon", "step", "field_effect", "emote", "emotion", "fishing_line", "sparkles",
]

var people: Gen5MapViewPeople
var effects: Gen5MapViewEffects
var things: Gen5MapViewProps
var _flash: Gen5MapViewFlash ## Only where it is dark.
var weather: Gen5MapViewWeather
var surface: Gen4Surface ## The top screen's, for what lies over the picture; whoever owns the view gives it before [method open_field].
var sounds: Array[Dictionary] = [] ## Rows that the scene itself asks for; whoever plays them empties it.
var _field: Gen5Field
var _looks: Gen5ActorLooks
var _motions: Gen5ActorMotions
var _wide := Vector2i.ONE ## Rings of blocks each way.
var _wraps: bool = false
var _whole: bool = false ## Holds all its blocks, wherever the player is.
var _season: int = 0
var _fogs: Dictionary = {} ## The weather's fog, before the light colours it.
var _hazy: bool = false
var _machinery: Gen5MapViewMachinery


func _make_camera() -> Gen4MapViewCamera:
	return Gen5MapViewCamera.new()


func _make_light(which: int) -> Gen4MapViewLight:
	return Gen5MapViewLight.of(files, which, _season)


func _make_area(which: int) -> Gen4MapViewArea:
	return Gen5MapViewArea.of(files, Gen5Area.of(files, which, _season, family), atlas)


func _make_block() -> Gen4MapViewBlock:
	return Gen5MapViewBlock.new()


func _make_sheet(graphics: int) -> Gen4MapViewSheet:
	if graphics < 0:
		return Gen5MapViewSheet.effect(files, family == Gen5Layout.FIRST, Gen4MapViewEffect.look(graphics), camera.basis.z)
	var colours: PackedByteArray = files.member(&"field_bbd_color", area().data.actor_colour)
	if graphics >= Gen4MapViewSheet.ICONS:
		return Gen5MapViewSheet.of_icon(_field.data, graphics, colours)
	return Gen5MapViewSheet.of(files, _looks.of(graphics), _motions, colours)


func _make_shadow(_kind: int) -> Gen4MapViewSheet:
	return Gen5MapViewSheet.shade(files)


func _shade_shadows() -> void:
	pass


func _lead_of(drawn_with: NdsModelAtlas) -> float: ## Half as much for what lies between the ground and the people.
	for each: Gen4MapViewSheet in _living_sheets():
		if each.atlas == drawn_with:
			var more: Vector2 = (each as Gen5MapViewSheet).lead
			return _lead * more.x + more.y
	return _lead / 2.0


func _area_of_zone(zone: int) -> int:
	return _field.lands.area_of(zone, _field.header_of(zone).get("area", -1))


func open_field(field: Gen5Field) -> void:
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
	atlas.deepen_fog()
	atlas.tone = FADED if family == Gen5Layout.SECOND and field.zone in Gen5FieldMusic.MEMORIES else Vector3i.ZERO
	_area = header.area
	_take_time()
	shine(area().light)
	_looks = Gen5ActorLooks.new(files)
	_motions = Gen5ActorMotions.new(files, _id)
	(camera as Gen5MapViewCamera).look(field.camera)
	camera.mark_edges(atlas, _edges(area().data.edges if field.zone < NO_EDGES.x or field.zone > NO_EDGES.y else Gen5Area.NONE))
	set_lead(LEADS[int(header.projection == 1)])
	_machinery = Gen5MapViewMachinery.new(self)
	_machinery.step(field)
	weather = Gen5MapViewWeather.new(self, surface)
	weather.set_weather(field.weather, true)
	_colour()
	watched = _player()
	_middle = _cell(watched / TILE)
	_stream()
	people = Gen5MapViewPeople.new(self, field.crowd)
	people.step()
	effects = Gen5MapViewEffects.new(self, people)
	things = Gen5MapViewProps.new(self)
	if field.dark:
		_flash = Gen5MapViewFlash.new(self, field.lit)


func close() -> void:
	if things != null:
		things.close()
		things = null
	if _flash != null:
		_flash.queue_free()
		_flash = null
	if weather != null:
		weather.close()
		sounds.append_array(weather.take_sounds())
		weather = null
	if effects != null:
		effects.close()
		effects = null
	if people != null:
		people.close()
		people = null
	if _machinery != null:
		_machinery.close()
		_machinery = null
	super()


func take(row: Dictionary) -> bool: ## Shows what a row of the field asks for, from the next [method show_step] on; false when it is not for the scene.
	if row["kind"] == "zone" and not row.get("walked", false) or not row["kind"] in ROWS:
		return false
	if _field == null or weather == null:
		return true # [method open_field] reads it from the field.
	match String(row["kind"]):
		"weather":
			weather.set_weather(row["id"], row["now"])
		"zone":
			_number = _field.zone # Its land, its textures and its light stay those of the place first entered.
			header = _field.header
			weather.set_weather(_field.weather)
		"flash":
			if _flash != null:
				_flash.light(row["on"])
		"land_changed":
			_change_land(_field.ground.matrix)
		_:
			effects.take(row)
	return true


func busy(row: Dictionary = {}) -> bool: ## Whether what a row began is still seen; without one, whether blocks are still to come.
	if row.is_empty():
		return super()
	match String(row["kind"]):
		"flash":
			return _flash != null and _flash.busy()
		"weather":
			return weather != null and weather.busy()
	return effects != null and effects.busy(row)


func field() -> Gen5Field:
	return _field


func area() -> Gen5MapViewArea:
	return _area_of(_area) as Gen5MapViewArea


func turn() -> float:
	return (camera as Gen5MapViewCamera).turn()


func flatness() -> float:
	return (camera as Gen5MapViewCamera).flatness()


func place_of(actor: int) -> Vector3: ## Where somebody of the zone stands, in units; the player for one who is not there.
	var who: Gen4Object = _field.crowd.find(actor)
	return Vector3((who if who != null else _field.player.body as Gen4Object).position) / Gen4MapViewCamera.UNITS


func on_screen(at: Vector3) -> Vector2: ## A place in units, in the pixels of the top screen.
	var seen: Vector2 = camera.unproject_position(at) / Vector2(camera.get_viewport().get_visible_rect().size)
	return seen * Vector2(Gen4MapViewCamera.LINES * Gen4MapViewCamera.ASPECT, Gen4MapViewCamera.LINES)


func _take_type(type: int) -> void: ## How many blocks the cartridge loads each way, and one ring at least: a window shows more.
	var types: PackedByteArray = Gen5Tables.of(files, &"map_types")
	var at: int = type * Gen5FieldGround.TYPE_ROW
	span = float(types.decode_s32(at)) / Gen4MapViewCamera.UNITS
	_wraps = types.decode_u32(at + 12) == 2
	_whole = types.decode_u32(at + 12) == 0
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
	return _whole or away.x <= _wide.x + further and away.y <= _wide.y + further


func _land_of(cell: Vector2i) -> int:
	return matrix.land(posmod(cell.x, matrix.width), posmod(cell.y, matrix.height)) if _wraps else super(cell)


func _change_land(to: Gen4Matrix) -> void: ## At once: the blocks that have another land now.
	wait()
	var before: Dictionary[Vector2i, Vector2i] = {}
	for cell: Vector2i in _blocks:
		before[cell] = _on(cell)
	matrix = to
	for cell: Vector2i in before:
		if before[cell] != _on(cell):
			(_blocks[cell] as Gen4MapViewBlock).leave()
			_blocks.erase(cell)
	_stream()
	wait()


func _on(cell: Vector2i) -> Vector2i:
	return Vector2i(_land_of(cell), matrix.altitude(cell.x, cell.y))


func _stream() -> void:
	if _whole:
		for index: int in matrix.width * matrix.height:
			_want(Vector2i(index % matrix.width, index / matrix.width))
		return
	for z: int in range(-_wide.y, _wide.y + 1):
		for x: int in range(-_wide.x, _wide.x + 1):
			_want(_middle + Vector2i(x, z))


func _part_of_day() -> int:
	return _field.day_part()


func show_step() -> void:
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
	things.step()
	people.step()
	effects.step()
	weather.step()
	if _flash != null:
		_flash.step()
	sounds.append_array(weather.take_sounds())
	var haze: Dictionary = _machinery.haze
	_machinery.step(_field)
	step()
	if field_light().changed or _hazy or haze != _machinery.haze:
		_colour()


func _take_time() -> void:
	var now: Dictionary = _field.clock.now.call()
	set_time(int(now.hour) * 60 + int(now.minute))


func shine(number: int) -> void:
	super(number)
	_colour()


func _colour() -> void:
	_hazy = false
	var own: Gen5MapViewLight = field_light()
	camera.environment.background_color = own.behind()
	var fogs: Dictionary = _fogs if _machinery == null or _machinery.haze.is_empty() else _machinery.haze
	set_fog({"table": plain_fog(), "colour": own.fog_colour()}.merged(fogs, true) if not fogs.is_empty() else {})


func field_light() -> Gen5MapViewLight:
	return light as Gen5MapViewLight


func set_haze(to: Vector2) -> void: ## The weather's or the place's: slope and offset, none for a slope below 0.
	_fogs = {"slope": int(to.x), "offset": int(to.y)} if to.x >= 0.0 else {}
	_hazy = true


func haze_now() -> Vector2:
	return Vector2(_fogs["slope"], _fogs["offset"]) if not _fogs.is_empty() else Vector2(8.0, Gen5MapViewHaze.WHITE)


static func plain_fog() -> PackedByteArray: ## Even from nothing to nearly all.
	var out := PackedByteArray()
	for index: int in 32:
		out.append(index * 4 + index * 4 / 32)
	return out
