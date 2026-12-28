class_name Gen5FieldPage
extends NdsFieldPage
## The overworld of Unova on both screens: [Gen5Field] runs it, [Gen5MapView] draws it, and this shows what it says and
## answers what it asks.

const SPEAKER: Array[String] = [
	"sound", "stop_sound", "stop_sounds", "adjust_sound", "music", "push_music", "pop_music", "music_volume", "fade_music", "fade_out_music", "fade_in_music",
	"fade_to_music", "stop_music", "fanfare", "cry", "two_cries", "stop_cry", "ambience", "stop_ambience", "ambience_volume", "song_voice", "song_voices",
	"song_tracks", "song_place", "listener",
]
const PLACES: Dictionary[StringName, int] = {Gen5Layout.FIRST: 0x75, Gen5Layout.SECOND: 154} ## How many have a name to announce.
const PLAYER: int = 0xFF
const HEAD := Vector3(0.0, 24.0, 0.0) ## Of the player, from their feet, in units.

var state: Gen5State
var field: Gen5Field
var view := Gen5MapView.new()
var words: Gen5FieldTalk
var screens: Gen5FieldScreens
var banner: Gen5PlaceName
var lower: Gen5LowerScreen
var shows: Gen5FieldShows
var portrait: Gen5FieldPortrait
var mods: Gen5Mods
var notes: Gen5Notice
var meter: Gen5MissionMeter
var _left: Gen5Dissolve = null ## The picture of the last place.
var _session: WeakRef
var _shaded: bool = false ## Only the land is, as [member Gen5FieldFade.land_only] says.


func _init(session: Gen4Game) -> void:
	super(session.data)
	_session = weakref(session)
	state = session.state as Gen5State
	scenes[0] = view
	view.surface = top
	top.backdrop = false
	words = Gen5FieldTalk.new(self, state.options)
	words.spot_of = _tail_of
	words.is_beyond = _is_beyond
	banner = Gen5PlaceName.new(self)
	field = Gen5Field.new(data, state)
	field.sounding = playing
	screens = Gen5FieldScreens.new(self)
	lower = Gen5LowerScreen.new(self, field)
	lower.keep = store
	lower.head = func() -> Vector2: return view.on_screen(view.place_of(PLAYER) + HEAD)
	shows = Gen5FieldShows.new(self)
	portrait = Gen5FieldPortrait.new(self)
	mods = Gen5Mods.new(self)
	notes = Gen5Notice.new(self)
	meter = Gen5MissionMeter.new(self) if field.family == Gen5Layout.SECOND else null
	_hands = [self, screens, shows, portrait]
	top.brightness = DARK
	bottom.brightness = DARK
	field.begin()


func _asker() -> NdsField:
	return field


func _heard() -> Array[String]:
	return SPEAKER


func session() -> Gen4Game:
	return _session.get_ref()


func store() -> bool:
	field.store()
	return session().store()


func step(pad: Gen4Pad) -> void:
	words.step(pad)
	lower.step(pad)
	screens.step(pad)
	if screens.busy() or words.busy():
		pad.hush()
	field.step(pad)
	mods.step()
	for row: Dictionary in field.take():
		mods.take(row)
		heed(row)
	_step_answer()
	_step_tasks()
	banner.step()
	notes.step()
	if meter != null:
		meter.step()
	view.show_step()
	if not screens.has_screens():
		for screen: Gen4Surface in [top, bottom]:
			if not fading() or screen not in _fade_screens:
				screen.brightness = field.fades.sub if screen == bottom else field.fades.main if not field.fades.land_only else 0
		_shade_land()
	shows.step()
	sounds.append_array(view.sounds)
	view.sounds.clear()
	top.step_sprites()
	bottom.step_sprites()


func _shade_land() -> void:
	if _shaded or field.fades.land_only:
		top.scene_light = field.fades.main if field.fades.land_only else 0
	_shaded = field.fades.land_only


func _take(row: Dictionary) -> void:
	if words.put(row):
		if _waits():
			until(func() -> Variant:
				if not words.busy():
					answer(words.answer)
				return null)
	elif lower.take(row):
		if _waits():
			until(func() -> Variant:
				if not lower.busy():
					answer(lower.answer)
				return null)
	elif view.take(row):
		if _waits():
			until(func() -> Variant: return null if view.busy(row) else true)
	else:
		super(row)


func stands_free() -> bool: ## Nothing is open and the player may walk.
	return field.idle() and not screens.busy() and not field.fades.running()


func ask_reset(then: Callable) -> void:
	words.put({"kind": "say", "window": "system", "text": Gen3GameMenus.RESET_ASK, "at_once": true})
	words.put({"kind": "yes_no"})
	add_task(func() -> bool:
		if words.busy():
			return false
		words.put({"kind": "close_window"})
		then.call(words.answer == 0)
		return true)


func _tail_of(actor: int, place: int) -> Vector2: ## Where a balloon points to.
	var at: Vector3 = view.place_of(actor)
	var ways: Basis = Basis(Vector3.UP, view.camera.basis.get_euler().y)
	return view.on_screen(at + ways * Gen5Talk.tail_end(place as Gen5Talk.Place, view.on_screen(at)))


func _is_beyond(actor: int) -> bool:
	return view.place_of(actor).z < view.place_of(PLAYER).z


func on_zone(row: Dictionary) -> void:
	if not row.get("walked", false):
		top.drop(Gen5PlaceName.LAYER)
		view.open_field(field)
		view.wait()


func on_place_name(row: Dictionary) -> void:
	var place: int = int(field.header_of(row["map"])["label"])
	if place == 0 or place >= PLACES[field.family]:
		return
	var text: String = data.gen4_names(&"locations")[place]
	banner.show(text, int(field.header.icon), field.season())


func on_strip(row: Dictionary) -> void: ## Two bars over the land, until another is seen.
	top.colours.load(files, row.archive, row.colours, 0, 1)
	var bars: Gen4Layer = top.layer(Gen5PlaceName.LAYER)
	bars.load_tiles(files, row.archive, row.tiles)
	bars.load_map(files, row.archive, row.map)


func on_hide_place_name(_row: Dictionary) -> void:
	banner.hide()


func on_fade(row: Dictionary) -> void: ## The lower screen has a fade of its own.
	wipe(row.out, row.type, row.steps, row.frames, row.white, Callable(), [top] as Array[Gen4Surface])


func on_hold_picture(_row: Dictionary) -> void:
	_left = Gen5Dissolve.new(top)
	add_task(_left.step)


func on_dissolve(row: Dictionary) -> void:
	if _left != null:
		_left.let_go(row.frames)
	_left = null


func on_step(_row: Dictionary) -> void:
	pass


func on_title(_row: Dictionary) -> void:
	session().ended = true


func on_restart(_row: Dictionary) -> void:
	on_title({})


func close() -> void:
	portrait.close()
	NdsMods.close()
	mods.on_map = null
	words.close()
	banner.hide()
	notes.hide()
	if meter != null:
		meter.hide()
	lower.close()
	screens.close()
	view.close()
	_hands.clear()
	field.close()
	super()
