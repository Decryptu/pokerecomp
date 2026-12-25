class_name Gen4FieldPage
extends Gen4Page

## The overworld on both screens: [Gen4Field] runs it, and this shows what it says and answers what
## it asks. Its rows go to the method named after their kind, or to the speaker.

const UNITS: float = 65536.0 ## A tile in the field's 20.12 numbers.
const MINUTE: int = 60
const SPEAKER: Array[String] = [
	"sound", "stop_sound", "stop_sounds", "pan_sounds", "adjust_sound", "move_volume", "music", "scene", "field_music", "swap_music", "stop_music", "fade_out_music",
	"fade_in_music", "fade_to_music", "pause_music", "resume_music", "player_volume", "silence", "leave_field", "fanfare", "cry", "stop_cry",
]

var state: Gen4State
var field: Gen4Field
var view := Gen4MapView.new()
var camera: Gen4FieldCamera
var people: Gen4MapViewPeople
var effects: Gen4MapViewEffects
var weather: Gen4MapViewWeather
var words: Gen4FieldWords
var talk: Gen4Talk ## [member words]' box.
var screens: Gen4FieldScreens
var banner: Gen4PlaceName
var shows: Gen4FieldShows
var menus: Gen4FieldMenus
var lower: Gen4HeartGoldLowerMenu ## Null in Sinnoh.
var mods: Gen4Mods
var unanswered: Dictionary = {} ## Kinds of rows met that nothing here shows, and how often.
var saved: bool = false ## The save the scripts were asked for was written.
var _session: WeakRef
var _map: int = -1
var _hands: Array[Object] = [] ## Who may have a method for a row.
var _props: Dictionary[int, Array] = {} ## What scripts added, by its tag.
var _tasks: Array[Callable] = [] ## Asked every step until they answer true.
var _until := Callable() ## What an asking row waits for; its value answers the field once it is not null.


func _init(session: Gen4Game) -> void:
	super(session.data)
	_session = weakref(session)
	state = session.state
	scenes[0] = view
	top.backdrop = false
	camera = Gen4FieldCamera.new(view)
	words = Gen4FieldWords.new(self)
	talk = words.talk
	screens = Gen4FieldScreens.new(self)
	banner = Gen4PlaceName.new(self)
	field = Gen4Field.new(data, state)
	field.sounding = playing
	people = Gen4MapViewPeople.new(view, field.crowd, field.berries)
	effects = Gen4MapViewEffects.new(view, people, top)
	weather = Gen4MapViewWeather.new(view, top)
	menus = Gen4FieldMenus.for_game(self)
	if field.is_heartgold():
		lower = Gen4HeartGoldLowerMenu.new(self)
	mods = Gen4Mods.new(self)
	shows = Gen4FieldShows.new(self)
	_hands = [self, words, screens, shows]
	if lower != null:
		_hands.insert(1, lower)
	top.brightness = DARK
	field.begin()


func session() -> Gen4Game:
	return _session.get_ref()


func step(pad: Gen4Pad) -> void:
	if lower != null:
		lower.step(pad)
	if menus.open():
		menus.step(pad)
		pad.hush()
	elif screens.busy():
		screens.step(pad)
		pad.hush()
	else:
		screens.step(pad)
	field.step(pad)
	menus.after_field()
	mods.step()
	for row: Dictionary in field.take():
		mods.take(row)
		_take(row)
	words.step(pad)
	if field.asking and _until.is_valid():
		var told: Variant = _until.call()
		if told != null:
			answer(told)
	shows.step()
	_tasks = _tasks.filter(func(task: Callable) -> bool: return not task.call())
	banner.step()
	_show()
	top.step_sprites()
	bottom.step_sprites()


func _show() -> void: ## The map, once the field has moved.
	if _map < 0:
		return
	people.step()
	effects.step()
	view.set_time(field.clock.minute_number() % (24 * MINUTE))
	view.follow(camera.target(tiles(_watched().position)))
	weather.step()
	sounds.append_array(weather.take_sounds())


func stands_free() -> bool: ## Nothing is open and the player may walk.
	return not menus.open() and field.idle() and not fading()


func _watched() -> Gen4Object: ## Whom the camera follows: a script's own marker while there is one.
	var marker: Gen4Object = field.crowd.find(Gen4Object.CAMERA)
	return marker if marker != null else field.player.body


static func tiles(units: Vector3i) -> Vector3:
	return Vector3(units) / UNITS


func _take(row: Dictionary) -> void:
	var kind: String = row["kind"]
	if kind in SPEAKER:
		sounds.append(row)
		return
	if effects.take(row):
		if _waits():
			until(func() -> Variant: return null if effects.busy(row) else true)
		return
	for hand: Object in _hands:
		if hand.has_method("on_" + kind):
			hand.call("on_" + kind, row)
			return
	lacks(kind)


func lacks(what: String) -> void: ## Nothing here shows it: the field goes on without.
	unanswered[what] = int(unanswered.get(what, 0)) + 1
	if _waits():
		answer()


func _waits() -> bool: ## The field asks, and nobody is at it yet: its people go on meanwhile and put rows of their own.
	return field.asking and not _until.is_valid()


func answer(value: Variant = null) -> void: ## Of the row the field asked last.
	_until = Callable()
	field.answer(value)


func until(told: Callable) -> void: ## [param told] is asked every step for the answer, null while there is none.
	_until = told


func on_map(row: Dictionary) -> void:
	if row.get("again", false) and int(row["map"]) == _map:
		return
	_map = row["map"]
	for part: Object in [weather, effects, people]:
		part.call(&"close")
	shows.trees.forget()
	_props.clear()
	view.open(data, _map, tiles(_watched().position), field.ground.matrix)
	view.wait()
	camera.open()
	weather.set_weather(int(row.get("weather", 0)), true)


func on_zone(row: Dictionary) -> void:
	_map = row["map"]
	weather.set_weather(int(row["weather"]))


func on_weather(row: Dictionary) -> void:
	weather.set_weather(int(row["weather"]))


func place_name(map: int) -> String:
	return String(data.gen4_names(&"locations")[int(field.header_of(map)["label"])])


func on_place_name(row: Dictionary) -> void:
	banner.show(place_name(row["map"]), int(field.header_of(row["map"])["label_window"]))


func on_hide_place_name(_row: Dictionary) -> void:
	banner.hide()


func on_fade(row: Dictionary) -> void:
	wipe(row["out"], row["type"], row["steps"], row["frames"], row["white"])


func on_poison(_row: Dictionary) -> void:
	camera.shiver(top)
	sound(&"SEQ_SE_DP_DOKU2")


func on_camera_zoom(row: Dictionary) -> void:
	camera.zoom(row["nearer"])


func on_camera_shift(row: Dictionary) -> void:
	camera.shift(row["by"])


func on_camera_shake(row: Dictionary) -> void:
	camera.shake(row["across"], row["down"], row["frames"], row["times"])


func pan(aside: float) -> void: ## For a shop's list, in DS units to the right.
	camera.aside = aside


func on_step(_row: Dictionary) -> void: ## Counted by the bottom screen's own applications.
	pass


func on_prop_add(row: Dictionary) -> void:
	var added: Gen4MapViewProp = view.add_prop(row["model"], (row["at"] as Vector3) / Gen4MapView.TILE)
	if added != null:
		(_props.get_or_add(int(row["tag"]), []) as Array).append(added)


func on_prop_remove(row: Dictionary) -> void:
	for added: Gen4MapViewProp in _props.get(int(row["tag"]), []):
		view.remove_prop(added)
	_props.erase(int(row["tag"]))


func on_prop_animation(row: Dictionary) -> void:
	var tag: int = row["tag"]
	var moved: Array = _props.get(tag, []) if int(row["index"]) < 0 else [_prop(row["block"], row["index"])]
	moved = moved.filter(func(prop: Gen4MapViewProp) -> bool: return prop != null and view.play_prop_animation(prop, row["animation"]))
	_tasks.append(func() -> bool:
		var over: bool = not moved.any(func(prop: Gen4MapViewProp) -> bool: return prop.is_playing())
		if over:
			field.props.done(tag)
		return over)


func on_prop_rest(_row: Dictionary) -> void: ## Its last picture stays: the door is closed by then.
	pass


func _prop(block: Vector2i, index: int) -> Gen4MapViewProp: ## The one a block's own list calls [param index].
	var land: Gen4Land = view.land_at(block)
	if land == null or index >= land.props.size():
		return null
	var record: Dictionary = land.props[index]
	var at: Vector3 = record["position"] + Vector3(block.x + 0.5, 0.0, block.y + 0.5) * Gen4MapView.BLOCK
	for prop: Gen4MapViewProp in view.props():
		if prop.number == int(record["model"]) and prop.position.is_equal_approx(at):
			return prop
	return null


func on_start_menu(_row: Dictionary) -> void:
	menus.show()


func options_changed() -> void: ## The message box is drawn by them.
	talk.speed = Gen4Printer.SPEEDS[clampi(int(state.options["text_speed"]), 0, 2)]
	talk.box_style = int(state.options["frame"])


func close() -> void:
	Gen4Mods.close()
	menus.close()
	if lower != null:
		lower.close()
	screens.close()
	words.close()
	shows.close()
	for part: Object in [weather, effects, people, view]:
		part.call(&"close")
	field.close()
	super()
