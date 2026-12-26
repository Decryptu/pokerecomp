class_name Gen4FieldShows
extends RefCounted

## The big pictures over the map: the banner of a hidden move, the ways of leaving a map altogether and what else the
## field stops for. Each is a task that waits on [signal ticked]; those the field asks for answer it when they are over.

signal ticked ## Once a step while anything is shown.

const FADE_STEPS: int = 6

var page: Gen4FieldPage
var trees: Gen4FieldShowsTrees
var ball: Gen4FieldShowsBall
var _running: int = 0
var _home: float = 0.0 ## The camera's distance before it was moved.
var _from: float = 0.0
var _to: float = 0.0
var _frames: int = 0
var _frame: int = 0


func _init(over: Gen4FieldPage) -> void:
	page = over
	trees = Gen4FieldShowsTrees.new(over)
	ball = Gen4FieldShowsBall.new(self)


func step() -> void:
	trees.step()
	if _frame < _frames:
		_frame += 1
		page.view.camera.set_distance(lerpf(_from, _to, float(_frame) / _frames))
	if _running > 0:
		ticked.emit()


func close() -> void: ## Whoever still waits is let go of with all it holds.
	for wire: Dictionary in ticked.get_connections():
		ticked.disconnect(wire["callable"])
	trees = null
	ball = null
	page = null


func start(act: Callable) -> void:
	var _whose: Object = act.get_object() ## A callable alone would let go of it.
	_running += 1
	await ticked ## Later in the same step, so that every wait is whole frames.
	await act.call()
	_running -= 1


func play(act: Callable) -> void: ## The field waits for it.
	start(act)
	page.until(func() -> Variant: return true if _running == 0 else null)


func wait(frames: int) -> void:
	for left: int in frames:
		await ticked


func wait_fade() -> void:
	while page.fading():
		await ticked


func body() -> Gen4Object:
	return page.field.player.body


## `Camera_InitWithTarget`, away from whoever it follows until another map is opened. [param angles] and [param half_view]
## are in 65536ths of a turn.
func aim(at: Vector3, angles: Vector2, half_view: float, distance: float, clip: Vector2) -> void:
	var camera: Gen4MapViewCamera = page.view.camera
	camera.clip = clip
	camera.near = clip.x
	camera.far = clip.y
	camera.target = at
	camera.set_half_view(half_view * Gen4MapViewCamera.TURN)
	camera.set_angles(Vector3(angles.x, angles.y, 0.0) * Gen4MapViewCamera.TURN)
	camera.set_distance(distance)


func hold_camera() -> void: ## `ov5_021F0EB0`
	_home = page.view.camera.distance
	_frames = 0
	_frame = 0


func roll(by: float, frames: int) -> void: ## `ov5_021F0F48`: the camera moves off by so many units.
	_roll_to(page.view.camera.distance + by, frames)


func roll_back(frames: int) -> void: ## `ov5_021F0F80`
	_roll_to(_home, frames)


func rolling() -> bool:
	return _frame < _frames


func _roll_to(distance: float, frames: int) -> void:
	_from = page.view.camera.distance
	_to = distance
	_frame = 0
	_frames = frames


func on_cut_in(row: Dictionary) -> void:
	var banner := Gen4FieldCutIn.new(self)
	var mon: Dictionary = page.state.party[int(row["slot"])]
	if row.has("mate"):
		play(banner.fly_with.bind(row["mate"]))
	else:
		play((banner.fly if row.get("fly", false) else banner.show).bind(mon))


func on_travel(row: Dictionary) -> void:
	var how: int = row["how"]
	if how != Gen4FieldWarps.Travel.FLY:
		var spin := Gen4FieldTravel.new(self)
		play(spin.leave.bind(how, row.get("mate")) if row["out"] else spin.arrive.bind(how))
	elif row["out"]: ## The banner has taken the player away already.
		page.answer()
	else:
		play(Gen4FieldTravelFly.new(self).land)


func on_warp_effect(row: Dictionary) -> void:
	var panel := Gen4FieldTravel.new(self)
	play(panel.rise if row["out"] else panel.sink)


func on_field_effect(row: Dictionary) -> void: ## What a following Pokémon does; the rest are [Gen4MapViewEffects]'.
	var who: Gen4Object = row["object"]
	match String(row["effect"]):
		"let_out":
			start(ball.let_out.bind(who))
		"call_back":
			start(ball.call_back.bind(who, int(row["white"])))
		"burst":
			start(ball.burst.bind(who))
		"change":
			start(ball.change.bind(who))
		"whiten", "swell":
			var person: Gen4MapViewPerson = page.people.person_of(who)
			if person != null and row["effect"] == "swell":
				person.sprite.stretch(Vector2.ONE * float(row["by"]))
			elif person != null:
				person.sprite.white = row["white"]
		_:
			page.lacks("field_effect")


func on_honey_tree(_row: Dictionary) -> void:
	trees.calm()


func on_lookout(row: Dictionary) -> void:
	play(Gen4FieldShowsSights.new(self).lookout.bind(row["stops"]))


func on_binoculars(_row: Dictionary) -> void:
	play(Gen4FieldShowsSights.new(self).binoculars)


func on_boat(row: Dictionary) -> void:
	play(Gen4FieldShowsBoat.new(self).sail.bind(row["way"]))
