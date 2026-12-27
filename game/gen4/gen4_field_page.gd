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
var watch: Gen4Poketch ## Null in Johto.
var below: Gen4UndergroundShows ## Null in Johto.
var mods: Gen4Mods
var unanswered: Dictionary = {} ## Kinds of rows met that nothing here shows, and how often.
var saved: bool = false ## The save the scripts were asked for was written.
var _session: WeakRef
var _map: int = -1
var _abyss: Gen4MapViewAbyss ## In the Distortion World alone.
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
	field.around = session.peers
	people = Gen4MapViewPeople.new(view, field.crowd, field.berries)
	effects = Gen4MapViewEffects.new(view, people, top)
	weather = Gen4MapViewWeather.new(view, top)
	menus = Gen4FieldMenus.for_game(self)
	if field.is_heartgold():
		lower = Gen4HeartGoldLowerMenu.new(self)
	else:
		watch = Gen4Poketch.new(self)
	mods = Gen4Mods.new(self)
	shows = Gen4FieldShows.new(self)
	_hands = [self, words, screens, shows]
	_hands.insert(1, lower if lower != null else watch)
	if field.is_heartgold():
		_hands.append(Gen4FieldGoldShows.new(shows))
		_hands.append(Gen4FieldGoldCamera.new(shows))
		_hands.append(Gen4PlacePicture.new(self))
	else:
		_hands.append(Gen4FieldPillarShows.new(shows))
		below = Gen4UndergroundShows.new(shows)
		_hands.append(below)
	top.brightness = DARK
	field.begin()


func session() -> Gen4Game:
	return _session.get_ref()


func step(pad: Gen4Pad) -> void:
	if lower != null:
		lower.step(pad)
	elif swapped:
		field.watched = false
		below.step(pad)
	else:
		field.watched = watch.touched ## Of the step before: the console's tasks run after the field.
		watch.step(pad)
	if menus.open():
		var questioned: bool = menus.questions()
		menus.step(pad)
		if not questioned:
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
	view.follow(camera.target(tiles(field.crowd.watched_place())))
	weather.step()
	if _abyss != null:
		_abyss.step()
	sounds.append_array(weather.take_sounds())


func stands_free() -> bool: ## Nothing is open and the player may walk.
	return not menus.open() and field.idle() and not fading()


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
	field.crowd.aside = Vector3i.ZERO
	if row.get("again", false) and int(row["map"]) == _map:
		weather.set_weather(int(row.get("weather", 0)), true)
		return
	_map = row["map"]
	if watch != null:
		watch.leave()
		below.enter(_map)
	elif lower != null:
		lower.leave()
	for part: Object in [weather, effects, people]:
		part.call(&"close")
	shows.trees.forget()
	_props.clear()
	view.open(data, _map, tiles(field.crowd.watched_place()), field.ground.drawn())
	if field.is_heartgold() and view.light.number == Gen4MapViewLight.LIGHTHOUSE_DARK and field.state.flag(Gen4FieldFlags.LIGHTHOUSE):
		view.shine(Gen4MapViewLight.LIGHTHOUSE_LIT)
	view.wait()
	camera.open()
	weather.set_weather(int(row.get("weather", 0)), true)


func on_zone(row: Dictionary) -> void:
	_map = row["map"]
	weather.set_weather(int(row["weather"]))


func on_weather(row: Dictionary) -> void:
	weather.set_weather(int(row["weather"]), row.get("at_once", false))


func place_name(map: int) -> String:
	return String(data.gen4_names(&"locations")[int(field.header_of(map)["label"])])


func on_fog(row: Dictionary) -> void: ## `clip`: the near and the far end of what is seen, which measure it.
	if row.has("clip"):
		view.camera.set_clip(row["clip"])
	view.set_fog(row)
	if row.has("lead"):
		view.set_lead(row["lead"])


func on_light(row: Dictionary) -> void:
	view.shine(row["number"])


func on_place_name(row: Dictionary) -> void:
	banner.show(place_name(row["map"]), int(field.header_of(row["map"])["label_window"]))


func on_hide_place_name(_row: Dictionary) -> void:
	banner.hide()


func on_fade(row: Dictionary) -> void:
	wipe(row["out"], row["type"], row["steps"], row["frames"], row["white"])


func add_task(task: Callable) -> void: ## Asked every step until it answers true.
	_tasks.append(task)


func on_flash(row: Dictionary) -> void:
	sound(row["sound"])
	var left: Array[int] = [row["frames"]]
	top.brightness = row["bright"]
	_tasks.append(func() -> bool:
		left[0] -= 1
		top.brightness = row["bright"] * left[0] / row["frames"]
		return left[0] == 0)


func on_poison(_row: Dictionary) -> void:
	camera.shiver(top)
	sound(&"SEQ_SE_DP_DOKU2")


func on_camera_zoom(row: Dictionary) -> void:
	camera.zoom(row["nearer"])


func on_camera_late(row: Dictionary) -> void:
	view.camera.keep_late(row["on"])


func on_camera_shift(row: Dictionary) -> void:
	camera.shift(row["by"])


func on_camera_lean(row: Dictionary) -> void:
	camera.lean(row)


func on_edges(row: Dictionary) -> void:
	view.camera.edges.paint(row["colours"])


func on_abyss(row: Dictionary) -> void:
	if _abyss != null and not row.has("dark"):
		_abyss.queue_free()
		_abyss = null
	elif row.has("dark"):
		if _abyss == null:
			_abyss = Gen4MapViewAbyss.new(view, row["turning"])
			view.add_child(_abyss)
		_abyss.change(row["dark"], row["turning"])


func on_floor_show(row: Dictionary) -> void:
	view.add_floor(row["map"], row["lands"], row["at"])
	if row.get("at_once", false):
		view.wait()


func on_floor_hide(row: Dictionary) -> void:
	view.drop_floor(row["map"])


func on_camera_shake(row: Dictionary) -> void:
	camera.shake(row["across"], row["down"], row["frames"], row["times"])


func pan(aside: float) -> void: ## For a shop's list, in DS units to the right.
	camera.aside = aside


func on_step(row: Dictionary) -> void:
	if watch != null:
		watch.on_step(row)


func on_prop_add(row: Dictionary) -> void:
	var at: Vector3 = (row["at"] as Vector3) / Gen4MapView.TILE
	var turn: Basis = _turned(row.get("turn", Vector3.ZERO))
	var added: Gen4MapViewProp = view.add_effect_prop(row["model"], row["moves"], at, turn, row.get("bright", false), row.get("number", -1)) if row.has("moves") else view.add_prop(row["model"], at, turn)
	if added != null:
		(_props.get_or_add(int(row["tag"]), []) as Array).append(added)


static func _turned(angles: Vector3) -> Basis: ## `MTX_Rot33Vec`: about x first.
	var by: Vector3 = angles * TAU / 65536.0
	return Basis(Vector3.BACK, by.z) * Basis(Vector3.UP, by.y) * Basis(Vector3.RIGHT, by.x)


func on_prop_place(row: Dictionary) -> void:
	for prop: Gen4MapViewProp in _props_of(row):
		view.free_prop(prop)
		prop.position = row.get("at", prop.position)
		prop.stretch = row.get("stretch", prop.stretch)
		prop.shown = row.get("shown", prop.shown)
		prop.pace = row.get("pace", prop.pace)
		if row.has("turn"):
			prop.turn = _turned(row["turn"])
		prop.update()
		if row.has("alpha"):
			prop.fade(row["alpha"])


func on_prop_remove(row: Dictionary) -> void:
	for added: Gen4MapViewProp in _props.get(int(row["tag"]), []):
		view.remove_prop(added)
	_props.erase(int(row["tag"]))


func on_prop_animation(row: Dictionary) -> void:
	var tag: int = row["tag"]
	var loops: int = row.get("loops", 1)
	var moved: Array = _props_of(row)
	var all: Array[PackedByteArray] = []
	if row.has("of"):
		all = view.animations_of(row["of"])
	elif not moved.is_empty():
		all = (moved[0] as Gen4MapViewProp).model.animations
	var files: Array[PackedByteArray] = []
	for number: int in row["animations"]:
		if number < all.size():
			files.append(all[number])
	if files.is_empty() and not (row["animations"] as PackedInt32Array).is_empty():
		moved = []
	for prop: Gen4MapViewProp in moved:
		view.free_prop(prop)
		prop.play_files(files, loops if loops > 0 else NdsModelPlayer.FOREVER, row.get("reversed", false))
		if row.get("ended", false):
			prop.end()
	if loops > 0 and not row.get("ended", false):
		_tasks.append(func() -> bool:
			var over: bool = not moved.any(func(prop: Gen4MapViewProp) -> bool: return prop.is_playing())
			if over:
				field.props.done(tag)
			return over)


func on_prop_rest(row: Dictionary) -> void: ## A door's last picture stays: it is closed by then.
	if row.get("bare", false):
		for prop: Gen4MapViewProp in _props_of(row):
			prop.rest()


func _props_of(row: Dictionary) -> Array: ## Those a script added under its tag, or one of the land's own.
	if int(row["index"]) < 0:
		return _props.get(int(row["tag"]), [])
	var prop: Gen4MapViewProp = view.prop_of(row["block"], row["index"])
	return [] if prop == null else [prop]


func on_start_menu(_row: Dictionary) -> void:
	menus.show()


func open(page: Gen4Page, then: Callable = Callable()) -> void:
	if watch != null:
		watch.leave()
	else:
		lower.leave()
	super(page, then)


func options_changed() -> void: ## The message box is drawn by them.
	talk.speed = Gen4Printer.SPEEDS[clampi(int(state.options["text_speed"]), 0, 2)]
	talk.box_style = int(state.options["frame"])


func close() -> void:
	Gen4Mods.close()
	menus.close()
	if lower != null:
		lower.close()
	else:
		watch.leave()
	screens.close()
	words.close()
	shows.close()
	for part: Object in [weather, effects, people, view]:
		part.call(&"close")
	_hands.clear()
	field.close()
	super()
