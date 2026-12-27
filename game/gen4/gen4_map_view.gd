class_name Gen4MapView
extends Node3D

## The overworld as the DS games draw it (`overlay005`): land blocks around whoever the camera follows, their props, the light of the hour and the
## ground's animations. The scene is in DS units, sixteen a tile, Y up; what callers give in tiles is multiplied here. [method follow] is the 30 Hz
## step, and nothing moves without it. Blocks are made on a worker thread, one after the other: an operator on untyped values that two threads run for
## the first time together crashes Godot, which keeps what it looked up in the script itself, without a lock.

const JOINED: int = -1 ## In the place of the number of a task that was waited for.
const QUEUED: int = -2 ## Of one not begun.
const TILE: float = 16.0
const BLOCK: float = 512.0
const STOREY: float = 8.0 ## One altitude of a matrix cell.
const KEPT: int = 1 ## Rings of blocks kept beyond [member reach] before they are dropped.
const FLOORS: int = 1024 ## The row of cells that [method add_floor]'s blocks have, and how many each floor may.
const BEHIND: float = 1.0
const LEAD: float = 4.0 ## How much nearer than they are people are drawn, so that they do not sink in the ground.
const HEARTGOLD_LEAD: float = 8.0
const EFFECTS_WIDE: int = 256
const REHEARSAL: float = 0.2 ## Seconds.
const SHADOW: StringName = &"shadow" ## Who owns the material rows of [method shadow_mesh].
const DOOR := Rect2i(-1, -1, 3, 1) ## Where a door's prop may stand, from the tile walked into.

static var _rehearsed: bool = false

var camera: Gen4MapViewCamera
var atlas: NdsModelAtlas
var light: Gen4MapViewLight
var header: Dictionary = {}
var matrix: Gen4Matrix
var family: StringName
var files: Gen4Files
var watched := Vector3.ZERO ## Whom the camera follows, in DS units.
var span: float = BLOCK ## The side of a block.
var reach: int = 1 ## Rings of blocks loaded around the one in the middle: three by three shows 32 tiles each way.
var _number: int = 0
var _headers := PackedByteArray()
var _id: StringName
var _areas: Dictionary = {} ## Area number to [Gen4MapViewArea].
var _area: int = 0
var _lock := Mutex.new()
var _blocks: Dictionary = {} ## Cell to [Gen4MapViewBlock].
var _loading: Dictionary = {} ## Cell to `[task, block, what makes it]`, in the order they are made.
var _effect_models: Dictionary[int, Gen4MapViewModel] = {} ## By member of `fldeff`.
var _effects: NdsModelAtlas ## Theirs: they are drawn nearer, with the people (`FieldEffectManager_Render`). Null until one is there.
var _loose: Array[Gen4MapViewProp] = [] ## Props put there by [method add_prop].
var _sheets: Dictionary = {} ## Graphics id to a [WeakRef] of its [Gen4MapViewSheet].
var _shadows: Dictionary = {} ## Kind of shadow to `[sheet, mesh]`.
var _lead: float = LEAD
var _backing: ShaderMaterial ## For [method Gen4MapViewBlock.attach].
var _middle := Vector2i.ZERO
var _seconds: int = 43200
var _fog: Dictionary = {}


func _init() -> void:
	camera = _make_camera()
	add_child(camera)
	camera.stretched.connect(func() -> void:
		for each: NdsModelAtlas in atlases():
			each.set_parameter(&"stretch", camera.stretch))


## Shows map [param number] with the camera on [param at], in tiles. [param from] is its matrix when the caller changed it, null for the header's own.
func open(data: GameData, number: int, at: Vector3, from: Gen4Matrix = null) -> void:
	close()
	files = data.gen4_files()
	_id = data.id
	family = Gen4Layout.family(_id)
	_headers = files.member(&"table/map_headers")
	_number = number
	header = Gen4MapHeader.parse(_id, _headers, number)
	matrix = from if from != null else Gen4Matrix.parse(files.member(&"map_matrix", header["matrix"]))
	_begin_atlas()
	_area = header["area"]
	var area: Gen4MapViewArea = _area_of(_area)
	shine(area.light)
	camera.open(files.member(&"table/field_cameras"), header["camera"], family == &"heartgold")
	camera.mark_edges(atlas, NdsEdgeLines.ALL_DARK if area.outdoor else NdsEdgeLines.BLACK_FIRST)
	set_lead(HEARTGOLD_LEAD if family == &"heartgold" else LEAD)
	set_fog(_fog)
	jump(at)
	if is_inside_tree():
		_rehearse()


func _begin_atlas() -> void:
	atlas = NdsModelAtlas.new()
	atlas.stand_over_nothing()
	_backing = atlas.more_materials(false)[NdsModelMesh.CUTOUT]
	_backing.set_shader_parameter(&"nearer", -BEHIND)
	_backing.render_priority = 1


func _make_camera() -> Gen4MapViewCamera:
	return Gen4MapViewCamera.new()


func _make_light(number: int) -> Gen4MapViewLight:
	return Gen4MapViewLight.open(files, number)


func _make_area(which: int) -> Gen4MapViewArea:
	return Gen4MapViewArea.open(files, family, which, atlas)


func _make_block() -> Gen4MapViewBlock:
	return Gen4MapViewBlock.new()


func _make_sheet(graphics: int) -> Gen4MapViewSheet:
	return Gen4MapViewSheet.open(files, _id, graphics)


func _make_shadow(kind: int) -> Gen4MapViewSheet:
	return Gen4MapViewSheet.open_shadow(files, family, kind)


func _area_of_zone(zone: int) -> int: ## Its area, or -1.
	return Gen4MapHeader.parse(_id, _headers, zone)["area"] if zone * Gen4MapHeader.SIZE < _headers.size() else -1


func shine(number: int) -> void: ## By that file of light, another than the area's own for a scene.
	light = _make_light(number)
	light.apply(atlases(), _seconds, true)
	light.step_shadow(_seconds, true)


func close() -> void: ## For another map, or for good: whoever owns the view calls it.
	_join()
	for cell: Vector2i in _loading:
		(_loading[cell][1] as Gen4MapViewBlock).free()
	_loading.clear()
	for prop: Gen4MapViewProp in _loose:
		prop.leave()
	_loose.clear()
	for block: Gen4MapViewBlock in _blocks.values():
		block.leave()
	_blocks.clear()
	_areas.clear()
	_effect_models.clear()
	_effects = null
	_sheets.clear()
	_shadows.clear()


func _exit_tree() -> void: ## Another page is shown, and the map will be back; or the game ends, and no thread may outlive it.
	_join()


func _join() -> void:
	for cell: Vector2i in _loading:
		if int(_loading[cell][0]) >= 0:
			WorkerThreadPool.wait_for_task_completion(_loading[cell][0])
			_loading[cell][0] = JOINED


func _area_of(which: int) -> Gen4MapViewArea: ## From any thread.
	_lock.lock()
	var known: Gen4MapViewArea = _areas.get(which)
	_lock.unlock()
	if known != null:
		return known
	known = _make_area(which)
	_lock.lock()
	known = _areas.get_or_add(which, known)
	_lock.unlock()
	return known


## The cartridge draws everything with the textures of the map the player warped to. A block of
## another area, which it never lets be seen, takes its own zone's, or a neighbour's.
func _area_for(model: NdsModel, cell: Vector2i) -> Gen4MapViewArea:
	var first: Gen4MapViewArea = _area_of(_area)
	if model == null or first.covers(model):
		return first
	for step: Vector2i in [Vector2i.ZERO, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		var near: int = _area_of_zone(matrix.header(cell.x + step.x, cell.y + step.y, _number))
		if near >= 0 and _area_of(near).covers(model):
			return _area_of(near)
	return first


func jump(to: Vector3) -> void: ## The camera is there at once; the blocks come one a step at best, or see [method wait].
	watched = to * TILE
	camera.jump(watched)
	_middle = _cell(to)
	_stream()


func follow(to: Vector3) -> void: ## One 30 Hz step with the camera's target at [param to], in tiles.
	watched = to * TILE
	camera.track(watched)
	var middle: Vector2i = _cell(to)
	if middle != _middle:
		_middle = middle
		_drop()
	_stream()
	_make_next()
	_finish(1)
	step()


func step() -> void: ## What [method follow] does besides moving: animations and light.
	if atlas == null:
		return
	light.apply(atlases(), _seconds)
	if light.step_shadow(_seconds):
		_shade_shadows()
	var part: int = _part_of_day()
	_lock.lock()
	var areas: Array = _areas.values()
	_lock.unlock()
	for area: Gen4MapViewArea in areas:
		area.step(part)
	for block: Gen4MapViewBlock in _blocks.values():
		block.step(camera.basis)
	for prop: Gen4MapViewProp in _loose:
		prop.step(camera.basis)
	atlas.commit()
	if _effects != null:
		_effects.commit()


func _rehearse() -> void: ## See [method NdsModelShader.rehearsal]; once in a session is enough.
	if not _rehearsed:
		_rehearsed = true
		var actor: MeshInstance3D = NdsModelShader.rehearsal()
		actor.position = Vector3(0.0, 0.0, -camera.distance)
		camera.add_child(actor)
		get_tree().create_timer(REHEARSAL).timeout.connect(actor.queue_free)


func _part_of_day() -> int:
	return Gen4MapViewLight.part_of_day(_seconds / 3600 % 24)


func _cell(at: Vector3) -> Vector2i:
	return Vector2i(floori(at.x * TILE / span), floori(at.z * TILE / span))


func _is_near(cell: Vector2i, further: int = 0) -> bool: ## Whether it is to be drawn, or [param further] rings away from that.
	return maxi(absi(cell.x - _middle.x), absi(cell.y - _middle.y)) <= reach + further


func _land_of(cell: Vector2i) -> int: ## The member of a block's land, -1 for none.
	return matrix.land(cell.x, cell.y)


func _stream() -> void:
	for z: int in range(-reach, reach + 1):
		for x: int in range(-reach, reach + 1):
			_want(_middle + Vector2i(x, z))


func _want(cell: Vector2i) -> void:
	var land: int = _land_of(cell)
	if land < 0 or not _is_near(cell) or _blocks.has(cell) or _loading.has(cell):
		return
	var block: Gen4MapViewBlock = _make_block()
	block.cell = cell
	block.seen_from = camera.stand()
	block.span = span
	_loading[cell] = [QUEUED, block, block.build.bind(files, atlas, land, matrix.altitude(cell.x, cell.y), _area_for)]


func _make_next() -> void:
	for row: Array in _loading.values():
		if int(row[0]) == QUEUED:
			row[0] = WorkerThreadPool.add_task(row[2])
		if int(row[0]) >= 0 and not WorkerThreadPool.is_task_completed(row[0]):
			return


## The Distortion World's floors, several at once and one over the other: all the lands of [param from], its corner
## [param at] in tiles, until [method drop_floor] is told the same number. Their cells lie where no map's do.
func add_floor(number: int, from: Gen4Matrix, at: Vector3) -> void:
	for index: int in from.lands.size():
		var land: int = from.land(index % from.width, index / from.width)
		var block := Gen4MapViewBlock.new()
		block.cell = Vector2i(FLOORS * number + index, FLOORS)
		if land < 0 or _blocks.has(block.cell) or _loading.has(block.cell):
			block.free()
			continue
		block.corner = at * TILE + Vector3(index % from.width, 0.0, index / from.width) * BLOCK
		block.seen_from = camera.stand()
		_loading[block.cell] = [QUEUED, block, block.build.bind(files, atlas, land, 0, _area_for)]


func drop_floor(number: int) -> void:
	for cell: Vector2i in _loading.keys():
		if cell.y == FLOORS and cell.x / FLOORS == number:
			_attach(cell)
	for cell: Vector2i in _blocks.keys():
		if cell.y == FLOORS and cell.x / FLOORS == number:
			(_blocks[cell] as Gen4MapViewBlock).leave()
			_blocks.erase(cell)


func _drop() -> void:
	for cell: Vector2i in _blocks.keys():
		if cell.y != FLOORS and not _is_near(cell, KEPT):
			(_blocks[cell] as Gen4MapViewBlock).leave()
			_blocks.erase(cell)
	if not _loading.is_empty():
		return
	var used: Array = _blocks.values().map(func(block: Gen4MapViewBlock) -> Gen4MapViewArea: return block.area)
	for number: int in _areas:
		if number != _area and not used.has(_areas[number]):
			(_areas[number] as Gen4MapViewArea).rest()


func _finish(most: int) -> void: ## Puts blocks that are done in the scene, few at a time: each is an upload.
	for cell: Vector2i in _loading.keys():
		var task: int = _loading[cell][0]
		if most > 0 and (task == JOINED or task >= 0 and WorkerThreadPool.is_task_completed(task)):
			_attach(cell)
			most -= 1


func _attach(cell: Vector2i) -> void:
	var task: int = _loading[cell][0]
	if task == QUEUED:
		(_loading[cell][2] as Callable).call()
	elif task != JOINED:
		WorkerThreadPool.wait_for_task_completion(task)
	var block: Gen4MapViewBlock = _loading[cell][1]
	_loading.erase(cell)
	_blocks[cell] = block
	atlas.commit()
	add_child(block)
	block.attach(_backing)


func busy() -> bool:
	return not _loading.is_empty()


func wait() -> void: ## Until every block around is there, for a screen about to fade in.
	for cell: Vector2i in _loading.keys():
		_attach(cell)
	atlas.commit()


func set_time(minutes: float) -> void: ## Since midnight.
	_seconds = int(minutes * 60.0) % Gen4MapViewLight.DAY


func seconds() -> int:
	return _seconds


## `fog_manager.c`: `{colour: Color, slope, offset, table: PackedByteArray}`, 32 densities of
## 0..127 from [param to]`.offset` on, each `0x400 >> slope` further; empty for none.
func set_fog(to: Dictionary) -> void:
	_fog = to
	for each: NdsModelAtlas in atlases():
		fog_to(each)
	for graphics: int in to.get("spares", []):
		if _sheets.has(graphics) and (_sheets[graphics] as WeakRef).get_ref() != null:
			_adopt((_sheets[graphics] as WeakRef).get_ref(), graphics)


func fog() -> Dictionary: ## The last [method set_fog].
	return _fog


func fog_to(to: NdsModelAtlas, spared: bool = false) -> void:
	to.set_parameter(&"stretch", camera.stretch)
	if _fog.is_empty() or spared or to != atlas and to != _effects and not _fog.get("people", true):
		to.set_parameter(&"fog_range", Vector2.ZERO)
	else:
		fog_in(to, _fog, camera.fog_depth())


static func fog_in(to: NdsModelAtlas, row: Dictionary, depth: Vector3) -> void: ## [param depth]: what makes the console's depth of a distance: added, divided by it, times it.
	var table: PackedByteArray = row["table"]
	var levels := PackedFloat32Array()
	for index: int in 33:
		levels.append(minf((table[maxi(index - 1, 0)] + 1) / 128.0, 1.0) if table[maxi(index - 1, 0)] > 0 else 0.0)
	to.set_parameter(&"fog_table", levels)
	to.set_parameter(&"fog_colour", row["colour"])
	to.set_parameter(&"fog_depth", depth)
	to.set_parameter(&"fog_range", Vector2(row["offset"], 0x400 >> int(row["slope"])))


func atlases() -> Array[NdsModelAtlas]:
	var out: Array[NdsModelAtlas] = []
	if atlas != null:
		out.append(atlas)
	if _effects != null:
		out.append(_effects)
	for each: Gen4MapViewSheet in _living_sheets():
		out.append(each.atlas)
	for made: Array in _shadows.values():
		out.append((made[0] as Gen4MapViewSheet).atlas)
	return out


func _living_sheets() -> Array[Gen4MapViewSheet]:
	var out: Array[Gen4MapViewSheet] = []
	for id: int in _sheets.keys():
		var living := (_sheets[id] as WeakRef).get_ref() as Gen4MapViewSheet
		if living != null:
			out.append(living)
		else:
			_sheets.erase(id)
	return out


func sheet(graphics: int) -> Gen4MapViewSheet: ## What an `object_event_gfx` id looks like, shared by everyone who wears it. Null for none.
	var out: Gen4MapViewSheet = (_sheets[graphics] as WeakRef).get_ref() if _sheets.has(graphics) else null
	if out == null:
		out = _make_sheet(graphics)
		if out == null:
			return null
		_sheets[graphics] = weakref(out)
		_adopt(out, graphics)
	return out


func _adopt(sheet_in: Gen4MapViewSheet, graphics: int = -1) -> void: ## Gives a new sheet the light and the fog of now.
	_adopt_atlas(sheet_in.atlas, graphics in _fog.get("spares", []))


func _adopt_atlas(to: NdsModelAtlas, spared: bool = false) -> void:
	light.light(to)
	fog_to(to, spared)
	to.set_parameter(&"nearer", _lead_of(to))
	to.set_parameter(&"marked", true)


## [param value] in DS units. HeartGold keeps it in `unk11C` and scales it by the camera's pitch;
## its Ecruteak Gym asks for 256, to show people through the dark floor.
func set_lead(value: float) -> void:
	_lead = value * cos(camera.angles.x) if family == &"heartgold" else value
	for each: NdsModelAtlas in atlases():
		if each != atlas:
			each.set_parameter(&"nearer", _lead_of(each))


func _lead_of(_drawn_with: NdsModelAtlas) -> float:
	return _lead


func shadow_mesh(kind: int) -> ArrayMesh: ## Shared by all: a shadow only differs by its size, which follows [member light].
	if not _shadows.has(kind):
		var made: Gen4MapViewSheet = _make_shadow(kind)
		if made == null:
			return null
		var mesh: ArrayMesh = made.mesh(SHADOW)
		_shadows[kind] = [made, mesh]
		_adopt(made)
		_shade_shadows()
	return _shadows[kind][1]


func _shade_shadows() -> void:
	for made: Array in _shadows.values():
		var shadow: Gen4MapViewSheet = made[0]
		for material: Dictionary in shadow.model.materials:
			for row: int in shadow.atlas.rows_of(SHADOW, material["name"]):
				shadow.atlas.set_alpha(row, int(light.shade))
		shadow.atlas.commit()


func props() -> Array[Gen4MapViewProp]:
	var out: Array[Gen4MapViewProp] = []
	for block: Gen4MapViewBlock in _blocks.values():
		out.append_array(block.props)
	out.append_array(_loose)
	return out


## `FieldSystem_FindCollidingLoadedMapPropByModelIDs`: the first prop of one of [param models], or
## of any, that stands in [param around] measured from [param tile].
func prop_at(tile: Vector2i, models: PackedInt32Array = [], around: Rect2i = DOOR) -> Gen4MapViewProp:
	var from: Vector2 = Vector2(tile + around.position) * TILE
	var to: Vector2 = from + Vector2(around.size) * TILE
	for prop: Gen4MapViewProp in props():
		var at := Vector2(prop.position.x, prop.position.z)
		if at.x >= from.x and at.y >= from.y and at.x <= to.x and at.y <= to.y and (models.is_empty() or models.has(prop.number)):
			return prop
	return null


func find_prop(models: PackedInt32Array) -> Gen4MapViewProp: ## `FieldSystem_FindLoadedMapPropByModelID`.
	for prop: Gen4MapViewProp in props():
		if models.has(prop.number):
			return prop
	return null


func prop_of(block: Vector2i, index: int) -> Gen4MapViewProp: ## The one a block's own list calls [param index], null while it is not there.
	if _blocks.has(block):
		for prop: Gen4MapViewProp in (_blocks[block] as Gen4MapViewBlock).props:
			if prop.index == index:
				return prop
	return null


func animations_of(model: int) -> Array[PackedByteArray]:
	var made: Gen4MapViewModel = _area_of(_area).model(model)
	return made.animations if made != null else ([] as Array[PackedByteArray])


func free_prop(prop: Gen4MapViewProp) -> void: ## Before changing its position, size or visibility; then [method Gen4MapViewProp.update].
	for block: Gen4MapViewBlock in _blocks.values():
		if block.props.has(prop):
			block.free_prop(prop)


## Doors: animation 0 opens, 1 closes. [method Gen4MapViewProp.is_playing] says when it is over.
func play_prop_animation(prop: Gen4MapViewProp, index: int, loops: int = 1, reversed: bool = false) -> bool:
	free_prop(prop)
	return prop.play(index, loops, reversed)


func show_prop(prop: Gen4MapViewProp, shown: bool) -> void:
	free_prop(prop)
	prop.shown = shown
	prop.update()


func add_prop(model: int, at: Vector3, turn: Basis = Basis.IDENTITY) -> Gen4MapViewProp: ## `MapPropManager_LoadOne`; [param at] in tiles. Null for no such model.
	return _add_loose(model, _area_of(_area).model(model), at, turn, atlas)


func effects_atlas() -> NdsModelAtlas:
	if _effects == null:
		_effects = NdsModelAtlas.new(EFFECTS_WIDE, true)
		_adopt_atlas(_effects)
	return _effects


func add_effect_prop(member: int, moves: PackedInt32Array, at: Vector3, turn: Basis = Basis.IDENTITY, bright: bool = false, polygon: int = -1) -> Gen4MapViewProp: ## A model of `fldeff`, which [param moves] of the same archive animate.
	effects_atlas()
	if not _effect_models.has(member):
		var made: Gen4MapViewModel = Gen4MapViewModel.open(_effects, -1 - member, files.member(&"fldeff", member), -1, false)
		if made != null:
			for move: int in moves:
				made.animations.append(files.member(&"fldeff", move))
			if bright:
				for material: Dictionary in made.model.materials: # `NNS_G3dMdlSetMdlFogEnableFlagAll`
					material["attributes"] = int(material["attributes"]) & ~NdsModelAtlas.FOG
			if polygon >= 0:
				for material: Dictionary in made.model.materials: # `NNS_G3dMdlSetMdlPolygonIDAll`
					material["attributes"] = int(material["attributes"]) & ~(63 << 24) | polygon << 24
			made.finish()
		_effect_models[member] = made
	return _add_loose(member, _effect_models[member], at, turn, _effects)


func _add_loose(number: int, made: Gen4MapViewModel, at: Vector3, turn: Basis, to: NdsModelAtlas) -> Gen4MapViewProp:
	if made == null:
		return null
	var prop := Gen4MapViewProp.new()
	prop.setup(to, number, made)
	prop.position = at * TILE
	prop.turn = turn
	to.commit()
	prop.stand(self)
	_loose.append(prop)
	return prop


func remove_prop(prop: Gen4MapViewProp) -> void: ## One of [method add_prop]'s.
	prop.leave()
	_loose.erase(prop)
