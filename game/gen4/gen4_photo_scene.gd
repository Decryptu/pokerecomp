class_name Gen4PhotoScene
extends RefCounted
## What a photo of [Gen4Photos] shows (`field_take_photo.c`): its spot on the map from close by, and on it the player,
## whoever stands with them and the Pokémon they had along. Nobody and nothing there moves but the weather.

const ANGLE: float = 0xEE00 * Gen4MapViewCamera.TURN ## `sCameraParam`, as the next three.
const DISTANCE: float = 2731713.0 / Gen4MapViewCamera.UNITS
const HALF_VIEW: float = 0x230 * Gen4MapViewCamera.TURN
const SHIFT := Vector3(16.3125, 0.0, -47.0)
const INSET := Rect2i(4, 3, 249, 186) ## The part of the screen a photo of the album is seen in.
const INSET_CORNER := Vector2(-1.0, 0.5) ## [constant Gen4MapViewCamera.CORNER], and half a dot because that part's middle is not the screen's.
const LOWER := Vector3i(0, -2 * Gen4Object.UNIT, 0) ## Everybody's picture.
const PLACES: Array[Vector2i] = [Vector2i(2, 0), Vector2i(1, -1), Vector2i(-1, -1), Vector2i(3, -1), Vector2i(0, -2), Vector2i(2, -2)] ## The party's, from the player's.
const SOMEONE := Vector2i(2, 0)
const BETWEEN := Vector2i(1, -1) ## The single Pokémon's, when somebody is there.
const ASPECT: float = 4.0 / 3.0

var view := Gen4MapView.new()
var inset: bool = false ## Seen in [constant INSET] alone.
var now: Callable = Time.get_datetime_dict_from_system
var _data: GameData
var _crowd: Gen4Objects
var _people: Gen4MapViewPeople
var _weather: Gen4MapViewWeather
var _at := Vector3.ZERO


func _init(data: GameData, screen: Gen4Surface) -> void:
	_data = data
	_weather = Gen4MapViewWeather.new(view, screen)


func open(state: Gen4State, photo: Dictionary) -> void:
	close()
	var files: Gen4Files = _data.gen4_files()
	var header: Dictionary = _data.world_map_header(0, int(photo["map"]))
	var layout: Gen4Matrix = Gen4Matrix.parse(files.member(&"map_matrix", header["matrix"]))
	var sky: int = _lay(state, int(photo["map"]), header, layout)
	var ground := Gen4FieldGround.new(files, layout, Gen4FieldTiles.new(&"heartgold", files.member(&"table/tile_flags")))
	var spot := Vector2i(int(photo["x"]), int(photo["z"]))
	ground.indoors = Gen4FieldWarps.is_building(header)
	ground.track(spot.x, spot.y)
	_crowd = Gen4Objects.new(state, ground, [], &"heartgold")
	var player := Gen4FieldPlayer.new(Gen4Object.new(), _crowd, &"heartgold", state.gender)
	player.ride = int(photo["ride"])
	player.dress()
	_put(player.body, spot)
	_pose(files, photo, spot)
	_people = Gen4MapViewPeople.new(view, _crowd)
	_at = Vector3(player.body.position) / Gen4FieldPage.UNITS
	view.set_time(int(photo["hour"]) * 60 + int(photo["minute"]))
	view.open(_data, int(photo["map"]), _at, ground.drawn())
	_weather.set_weather(Gen4FieldLoader.cleared(state, &"heartgold", sky), true)
	_frame()
	view.wait()
	var unseen: Array = (photo["unseen"] as Array).map(func(number: Variant) -> int: return int(number))
	for prop: Gen4MapViewProp in view.props():
		if prop.number != 0 and prop.number in unseen or not _in_sight(prop):
			view.show_prop(prop, false)
	view.step() # The water comes to a stop there.
	for prop: Gen4MapViewProp in view.props():
		prop.model.rewind()
	view.atlas.commit()
	_people.step()


func _lay(state: Gen4State, map: int, header: Dictionary, layout: Gen4Matrix) -> int: ## As a warp there would find it today, and the weather it would have.
	var today: Dictionary = now.call()
	var lake: int = state.variable(Gen4FieldFlags.VAR_HIDDEN_PLACES + Gen4FieldFlags.LOW_LAKE)
	Gen4FieldLands.fill_lake(state, map, int(today["weekday"]))
	if int(header["matrix"]) == 0:
		Gen4FieldLands.lay(state, true, layout)
	var out: int = Gen4FieldLands.weather(state, map, int(header["weather"]), int(today["month"]), int(today["day"]))
	state.set_variable(Gen4FieldFlags.VAR_HIDDEN_PLACES + Gen4FieldFlags.LOW_LAKE, lake)
	return out


func step() -> void:
	_weather.step()


func close() -> void:
	_weather.close()
	if _people != null:
		_people.close()
	_people = null


func _frame() -> void:
	view.camera.shift += SHIFT
	view.camera.set_flat(false)
	view.camera.set_half_view(HALF_VIEW)
	view.camera.angles = Vector3(ANGLE, 0.0, 0.0)
	view.camera.set_distance(DISTANCE)
	view.set_lead(Gen4MapView.HEARTGOLD_LEAD)
	if inset:
		view.camera.set_lines(Gen4MapViewCamera.LINES * Gen4MapViewCamera.LINES / INSET.size.y)
		view.camera.frustum_offset = INSET_CORNER * view.camera.size / Gen4MapViewCamera.LINES
		if view.camera.edges != null:
			view.camera.edges.count_lines(Gen4MapViewCamera.LINES)


## `sub_0201F990`: what is out of sight by the box in its model is not drawn. In the field all are far enough for that
## to be true, but the gates of Vermilion Gym have a mere point below them for a box.
func _in_sight(prop: Gen4MapViewProp) -> bool:
	var at: Transform3D = view.camera.transform.affine_inverse() * prop.place()
	var slope: float = tan(HALF_VIEW)
	for way: Vector3 in [Vector3(1.0, 0.0, -slope * ASPECT), Vector3(-1.0, 0.0, -slope * ASPECT), Vector3(0.0, 1.0, -slope), Vector3(0.0, -1.0, -slope)]:
		if range(8).all(func(corner: int) -> bool: return way.dot(at * prop.model.model.box.get_endpoint(corner)) < 0.0):
			return false
	return true


func _pose(files: Gen4Files, photo: Dictionary, spot: Vector2i) -> void:
	var party: Array = photo["party"]
	var someone: int = int(photo["someone"])
	if someone != 0:
		var other := Gen4Object.new()
		other.gfx = someone
		_put(other, spot + SOMEONE)
	for slot: int in party.size():
		var species: int = int(party[slot]["species"])
		if species != 0:
			var mon := Gen4Object.new()
			mon.id = Gen4Object.MATE
			Gen4FieldFollower.wear(mon, files, party[slot])
			_put(mon, spot + (BETWEEN if someone != 0 else PLACES[slot]))


func _put(who: Gen4Object, square: Vector2i) -> void:
	who.put(Vector3i(square.x, 0, square.y), Gen4Object.Way.SOUTH)
	who.find_ground(_crowd.ground)
	who.no_ground = false
	who.nudge = LOWER
	who.frozen = true
	_crowd.list.append(who)
