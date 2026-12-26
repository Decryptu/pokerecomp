class_name Gen4FieldShowsBoat
extends RefCounted

## A crossing by ship: it leaves its harbour (`boat_cutscene.c`), then the open sea (`canalave_ship.c`,
## `snowpoint_ship.c`). The field moors it.

enum Way { TO_NORTH, TO_WEST, TO_EAST, TO_SOUTH } ## `BOAT_TRAVEL_DIR_*`; to the south is up the map.

const SHIPS: Dictionary[int, Array] = {Way.TO_SOUTH: [34], Way.TO_EAST: [449, 538]} ## Diamond's ship at Snowpoint, and Platinum's; the other two ways are only seen at sea.
const BERTHS: Dictionary[int, Rect2i] = {Way.TO_SOUTH: Rect2i(1, -3, 3, 6), Way.TO_EAST: Rect2i(-2, 2, 6, 3)} ## From the player.
const HEADINGS: Dictionary[int, Vector3] = {Way.TO_SOUTH: Vector3.FORWARD, Way.TO_EAST: Vector3.RIGHT}
const GOALS: Dictionary[int, float] = {Way.TO_SOUTH: 25.0 * Gen4MapView.TILE, Way.TO_EAST: 12.0 * Gen4MapView.TILE}
const PANS: Dictionary[int, Vector3] = {Way.TO_SOUTH: Vector3.RIGHT, Way.TO_EAST: Vector3.BACK / 2.0} ## A frame's, to have the ship in the middle.
const PANNED: Dictionary[int, float] = {Way.TO_SOUTH: 2.0 * Gen4MapView.TILE, Way.TO_EAST: 3.0 * Gen4MapView.TILE}
const SLOW: float = 0.25
const SLOW_FRAMES: int = 24
const BRIDGES: Array[int] = [31, 32] ## Canalave's, left and right.
const BRIDGE_AT: float = 14.0 * Gen4MapView.TILE

const SEA := Vector3(0.0, -20000.0, 0.0) ## Out of sight of the map, which stays where it is.
const SEA_ANGLES := Vector2(-10750.0, 0.0)
const SEA_VIEW: float = 1473.0
const SEA_DISTANCE: float = float(0x29AEC1) / 4096.0
const SEA_CLIP := Vector2(150.0, 900.0)
const SCENES: StringName = &"ship_demo"
const SCENE_FILES: int = 5 ## A way: the model is the third, the others move it.
const SNOWY_SCENES: StringName = &"ship_demo_pl" ## Platinum's own for Snowpoint's ship.
const OPAQUE: int = 31 << 16 ## A material's alpha.
const ALMOST: int = 30 << 16
const SNOWY_FILES: int = 4 ## The model is the second.

var _shows: Gen4FieldShows
var _page: Gen4FieldPage


func _init(shows: Gen4FieldShows) -> void:
	_shows = shows
	_page = shows.page


func sail(way: Way) -> void:
	if SHIPS.has(way):
		var at: Vector3i = _shows.body().tile
		var ship: Gen4MapViewProp = _page.view.prop_at(Vector2i(at.x, at.z), PackedInt32Array(SHIPS[way]), BERTHS[way])
		if ship != null:
			await _leave(ship, way)
	_page.sounds.append({"kind": "fade_out_music", "frames": Gen4FieldShows.FADE_STEPS})
	await _page.field.warps.fade(true)
	_page.weather.set_weather(0, true)
	await _cross(way)


func _leave(ship: Gen4MapViewProp, way: Way) -> void: ## `FieldSystem_PlayBoatCutsceneStep`
	var from: Vector3 = ship.position
	var aside := Vector3.ZERO
	var gone: float = 0.0
	var speed: float = SLOW
	var frame: int = 0
	var bridges: Array[Gen4MapViewProp] = []
	_page.view.free_prop(ship)
	while gone < GOALS[way] or bridges.any(func(bridge: Gen4MapViewProp) -> bool: return bridge.is_playing()):
		if aside.length() < PANNED[way]:
			aside += PANS[way]
		ship.position += HEADINGS[way] * speed
		ship.update()
		_page.camera.shift(Vector3i((ship.position - from + aside) / Gen4MapView.TILE * Gen4FieldPage.UNITS))
		frame += 1
		if frame == SLOW_FRAMES:
			speed += 1.0
		gone += speed
		if way == Way.TO_SOUTH and bridges.is_empty() and gone >= BRIDGE_AT:
			bridges = _raise_bridges()
		await _shows.ticked


func _raise_bridges() -> Array[Gen4MapViewProp]:
	var out: Array[Gen4MapViewProp] = []
	for model: int in BRIDGES:
		var bridge: Gen4MapViewProp = _page.view.find_prop([model])
		if bridge != null:
			_page.view.play_prop_animation(bridge, 0)
			out.append(bridge)
	_page.sound(&"SEQ_SE_DP_SHIP03")
	return out


func _cross(way: Way) -> void: ## `BoatCutscene_CanalaveShip_Main`: until the first animation is over.
	var scene: Gen4MapViewModel = _scene(way)
	var prop := Gen4MapViewProp.new()
	prop.setup(_page.view.atlas, 0, scene)
	prop.position = SEA
	prop.stand(_page.view)
	_shows.aim(SEA, SEA_ANGLES, SEA_VIEW, SEA_DISTANCE, SEA_CLIP)
	_page.view.camera.edges.paint(NdsEdgeLines.BLACK_FIRST)
	_page.sound(&"SEQ_SE_DP_SHIP01")
	_page.field.start_fade(false, Gen4FieldShows.FADE_STEPS, 1, 1)
	while not scene.player.is_done(0):
		scene.player.step()
		await _shows.ticked
	await _page.field.warps.fade(true)
	prop.leave()


## What an animation makes see-through has to be drawn so from the start: the smoke begins solid.
static func let_fade(model: NdsModel, animation: NdsModelAnimation) -> void:
	if animation == null or animation.kind != NdsModelAnimation.COLOURS:
		return
	for material: Dictionary in model.materials:
		if animation.materials.has(material["name"]):
			material["attributes"] = int(material["attributes"]) & ~OPAQUE | ALMOST


func _scene(way: Way) -> Gen4MapViewModel:
	var archive: StringName = SCENES
	var members: Array = range(way * SCENE_FILES, (way + 1) * SCENE_FILES)
	var model: int = members[2]
	if way in [Way.TO_WEST, Way.TO_EAST] and _page.files.has(SNOWY_SCENES):
		archive = SNOWY_SCENES
		members = range(SNOWY_FILES - 1, -1, -1) if way == Way.TO_EAST else range(SNOWY_FILES * 2 - 1, SNOWY_FILES - 1, -1)
		model = members[2]
	members.erase(model)
	var out: Gen4MapViewModel = Gen4MapViewModel.open(_page.view.atlas, 0, _page.files.member(archive, model), -1, true)
	for member: int in members:
		out.animations.append(_page.files.member(archive, member))
		let_fade(out.model, NdsModelAnimation.parse(out.animations.back()))
	out.looping = true
	out.finish()
	for track: int in out.player.tracks.size():
		out.player.restart(track, 1)
	return out
