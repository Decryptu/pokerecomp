class_name Gen3Game
extends RefCounted # One Generation 3 game in progress: the field, the pages that cover it, and who answers what the field asks for.

const ROUTES: Dictionary = { # A request's kind to the method that answers it; [Gen3FieldMusic] hears each one first.
	"start_menu_action": &"_start_menu_action", "use_registered_item": &"_use_registered_item", "wild_battle": &"_battle", "trainer_battle": &"_battle",
	"white_out": &"_white_out", "mart": &"_mart", "field_special": &"_field_special", "map_loaded": &"_map_loaded", "map_transition": &"_map_transition", "map_crossed": &"_map_crossed", "input_taken": &"_input_taken",
	"poison_flash": &"_poison_flash", "poison_fainted": &"_poison_fainted", "party_walk_friendship": &"_walk", "phone_call": &"_phone_call", "save_progress": &"_save_progress", "playslotmachine": &"_slot_machine", "repel_renewal": &"_repel_renewal",
	"choosecontestmon": &"_contest", "startcontest": &"_contest", "showcontestresults": &"_contest", "showcontestwinner": &"_contest", "showcontestpainting": &"_contest", "contestlinktransfer": &"_skip",
	"unsupported_special": &"_report", "script_error": &"_report",
}
const MOST_HOURS: int = 999
const FRAMES_PER_SECOND: int = 60
const MOSAIC: Array[int] = [2, 4, 6, 8, 10, 8, 6, 4, 2] # `Task_FieldPoisonEffect`'s `tMosaic`, frame by frame.
const STAT_SAVED: int = 0

var data: GameData
var events: Gen3EventData
var field: Gen3FieldScreen
var actions: Gen3FieldActions
var music: Gen3FieldMusic
var popup: Gen3MapPopup
var phone: Gen3PhoneCall
var help: Gen3HelpSystem
var mods: Gen3Mods
var save := Callable() # `func(row: Dictionary) -> bool`, given [method Gen3SaveState.capture]'s row; without one nothing can be saved.
var seen := Callable() # `func() -> Image`, a mod's view of the field at the GBA's size, or null.
var has_save: bool = false
var saved: Dictionary = {} # The row last saved, or the one this game continued from.
var ended: bool = false # The credits have run: the title screen follows.
var left: bool = false # The player chose HOME: the launcher follows, and nothing is saved.
var problems: Array[Dictionary] = [] # What a script asked for and this port has no answer to.
var _pages: Array = [] # `[Gen3Screen, Callable]`, the one shown last.
var _mosaic: int = MOSAIC.size()


func _init(screen: Gen3FieldScreen, audio: Object = null) -> void:
	field = screen
	data = screen.data
	events = screen.host.objects.events
	music = Gen3FieldMusic.new(data, audio)
	music.attach(screen)
	actions = Gen3FieldActions.new(screen)
	popup = Gen3MapPopup.new(data, events)
	phone = Gen3PhoneCall.new(data)
	help = Gen3HelpSystem.new(data)
	mods = Gen3Mods.new(self)
	if audio is Gen3AudioPlayer:
		(audio as Gen3AudioPlayer).game_options = events.options
	apply_options()


func apply_options() -> void: # What the field draws by the OPTION screen's choices.
	field.message.text_speed = int(events.options["text_speed"])
	field.message.use_frame(Gen3UiAssets.frame(data, int(events.options["frame"])))


func frame(held: Array[int] = [], pressed: Array[int] = []) -> void:
	_draw_random()
	_count_time()
	events.press_shoulder(held)
	events.press_shoulder(pressed)
	if page() is not Gen3HelpScreen and help.asked(events.options, pressed) and _open_help():
		return
	if not _pages.is_empty():
		_run_page(held, pressed)
		return
	_mosaic += 1
	for row: Dictionary in field.frame(held, pressed):
		take(row)
	popup.frame()
	mods.frame()
	for sound: Dictionary in phone.frame(held, pressed, field.hears(&"effect")):
		music.take(sound)


func picture() -> Image:
	if not _pages.is_empty():
		return (_pages.back()[0] as Gen3Screen).picture()
	var image: Image = field.picture()
	if _mosaic < MOSAIC.size():
		image = Gen3Canvas.mosaic(image, MOSAIC[_mosaic] + 1)
	return _draw_notes(image)


func overlay_picture() -> Image: # [method picture] while no page is up, less the field itself.
	return _draw_notes(field.overlay_picture())


func _draw_notes(image: Image) -> Image:
	popup.draw(image)
	mods.notice.draw(image)
	phone.draw(image)
	return image


func glance() -> Image: # The field as a mod shows it now, null where the hardware's picture is all there is.
	return seen.call() if seen.is_valid() else null


func _open_help() -> bool: # All else stands still until it closes.
	var shown: Gen3HelpScreen = help.open(events, help_context(), picture(), has_save)
	if shown == null:
		music.take({"kind": "sound", "name": "help_error"})
		return false
	for row: Dictionary in shown.take_sounds():
		music.take(row)
	_pages.append([shown, Callable()])
	return true


func help_context() -> int: # The uppermost page's that has one, then a script's, then the map's.
	for index: int in range(_pages.size() - 1, -1, -1):
		var context: int = (_pages[index][0] as Gen3Screen).help_context()
		if context != 0:
			return context
	if events.help_context != 0:
		return events.help_context
	return Gen3HelpTopics.of_map(data, map()[0], map()[1], events, field.host.avatar.flags & Gen3PlayerAvatar.Flag.SURFING != 0)


func page() -> Gen3Screen: # The page that covers the field, or null.
	return null if _pages.is_empty() else _pages.back()[0]


func _draw_random() -> void: # `VBlankIntr`'s and `VBlankCB_Battle`'s `Random`; Emerald keeps the Frontier's battles to what they draw themselves.
	var battle: Gen3BattleScreen = page() as Gen3BattleScreen
	if battle != null and battle.scene.engine != &"ruby":
		if battle.scene.engine == &"emerald" and battle.scene.flags & Gen3BattleState.FRONTIER != 0:
			return
		events.random.next()
	events.random.next()


func _count_time() -> void: # `PlayTimeCounter_Update`, and the Trainer Tower's clock.
	Gen3TimeAttack.tick(events)
	var time: Dictionary = events.play_time
	if int(time["hours"]) >= MOST_HOURS and int(time["minutes"]) == 59 and int(time["seconds"]) == 59:
		return
	time["frames"] = int(time["frames"]) + 1
	for step: Array in [["frames", FRAMES_PER_SECOND, "seconds"], ["seconds", 60, "minutes"], ["minutes", 60, "hours"]]:
		if int(time[step[0]]) < int(step[1]):
			return
		time[step[0]] = 0
		time[step[2]] = int(time[step[2]]) + 1


func _run_page(held: Array[int], pressed: Array[int]) -> void:
	var row: Array = _pages.back()
	var shown: Gen3Screen = row[0]
	shown.frame(held, pressed)
	for sound: Dictionary in shown.take_sounds():
		music.take(sound)
	if "wants_save" in shown and shown.get("wants_save"):
		shown.call("saved", store())
	if shown.finished:
		_pages.erase(row)
		if (row[1] as Callable).is_valid():
			(row[1] as Callable).call(shown.result)
		Parts.release(shown)


func close() -> void:
	for row: Array in _pages:
		Parts.release(row[0])
	_pages.clear()
	Parts.release(field)


func push(shown: Gen3Screen, then: Callable = Callable()) -> void: # [param then] is given the page's result, or `{}` at once for a page this port lacks.
	popup.hide()
	if shown != null:
		_pages.append([shown, kept(then)])
	elif then.is_valid():
		then.call({})


static func kept(then: Callable) -> Callable: # A method's Callable does not keep its RefCounted alive, and the session's helpers live only as long as the page they wait on.
	if not then.is_valid():
		return then
	var row: Array = [then, then.get_object()]
	return func(...values: Array) -> void: (row[0] as Callable).callv(values)


func open(screen: StringName, options: Dictionary = {}) -> Gen3Screen:
	var known: Dictionary = look()
	if screen == &"decoration": # Whose room it is, and what the field looks like as it changes.
		known.merge({"decor": Gen3Decor.new(field.host.avatar), "look": _live_field, "backdrop": field.picture()})
	return Gen3GamePages.make(screen, data, events, known.merged(options, true))


func _live_field() -> Image: # The field goes on under a page that looks around it.
	events.controls_locked = true
	for row: Dictionary in field.frame():
		take(row)
	return field.picture()


func cover(screen: StringName, options: Dictionary, then: Callable) -> void: # The page once the field has faded out; a page this port lacks leaves it lit.
	var shown: Gen3Screen = open(screen, options)
	if shown == null:
		problems.append({"kind": "missing_page", "page": screen})
		then.call({})
		return
	var waiting: Callable = kept(then)
	field.fade_out(func() -> void: push(shown, waiting))


func look() -> Dictionary: # What every page may want to know.
	return events.options.merged({"open_screen": open, "gender": events.gender, "day": Gen3Clock.is_day(events), "map_section": section(), "map": map(),
		"random": events.random, "national_dex": national_dex()})


func section() -> int:
	return int(field.host.objects.camera.header.get("region_map_section", 0))


func map() -> Array:
	return [field.host.objects.camera.group, field.host.objects.camera.number]


func national_dex() -> bool:
	return events.flag_get(Gen3ScriptServices.NATIONAL_DEX[field.host.input.engine][0])


func map_place() -> Dictionary: # Where the region map puts the player.
	var out: Dictionary = {"map": map(), "at": field.host.avatar.object().current - Vector2i.ONE * Gen3MapGrid.MAP_OFFSET}
	var way_out: Dictionary = field.host.warps.escape
	if not way_out.is_empty() and int(way_out.get("group", -1)) >= 0:
		out["exit"] = {"map": [int(way_out["group"]), int(way_out["number"])], "at": Vector2i(int(way_out["x"]), int(way_out["y"]))}
	return out


func map_name(warp: Dictionary) -> String: # A warp's map, as the party menu's TELEPORT and DIG ask about it.
	if warp.is_empty() or int(warp.get("group", -1)) < 0:
		return ""
	var header: Dictionary = data.world_map_header(int(warp["group"]), int(warp["number"]))
	if int(header.get("map_type", 0)) == Gen3Decor.MAP_TYPE:
		return Gen3SecretBase.title(data, events)
	var name: PackedByteArray = Gen3RegionMap.new(data).title(int(header.get("region_map_section", 0)))
	return Gen3Text.decode_fixed(events.game, name, 0, name.size())


func store() -> bool:
	if not save.is_valid():
		return false
	events.increment_stat(STAT_SAVED)
	return _write()


func _write() -> bool:
	var row: Dictionary = Gen3SaveState.capture(field)
	if save.call(row):
		has_save = true
		saved = row
	return has_save


func _save_progress(row: Dictionary) -> void: # `SAVE_EREADER` writes `gSaveBlock2` alone, so the next CONTINUE still starts where the player last saved.
	if not save.is_valid():
		return
	if row.has("from"):
		_save_challenge(row["from"])
	elif row.has("here"):
		_write()
	elif not saved.is_empty():
		saved = Gen3SaveState.with_progress(saved, events)
		save.call(saved)


func _save_challenge(from: Dictionary) -> void: # `SaveGameFrontier`: the whole party is saved, and CONTINUE starts at [param from].
	var party: Array[Dictionary] = events.party.duplicate()
	events.party.assign(events.saved_party.duplicate(true))
	events.continue_warp = from
	_write()
	events.party.assign(party)
	events.continue_warp = {}


func back_to_script() -> void: # `CB2_ReturnToFieldContinueScriptPlayMapMusic`.
	field.host.resume()
	field.come_back()
	music.play_map()


func take(row: Dictionary) -> void:
	music.take(row)
	mods.take(row)
	var method: StringName = ROUTES.get(String(row["kind"]), &"")
	if method != &"":
		call(method, row)


func _input_taken(_row: Dictionary) -> void: # DoCB1_Overworld's `HideMapNamePopUpWindow`.
	popup.hide()


func _map_loaded(row: Dictionary) -> void:
	var base: bool = Gen3Decor.is_base(field.host.objects.camera)
	popup.arrived([int(row["group"]), int(row["number"])], Gen3SecretBase.title(data, events) if base else "")
	if field.warp.preview != null or base and events.var_get(Gen3SecretBase.VAR_SETTLED) == 0: # `SecretBaseMapPopupEnabled`.
		popup.hide()


func _map_transition(row: Dictionary) -> void:
	push(open(&"map_transition", row["look"]), func(_answer: Dictionary) -> void: field.warp.land())


func _map_crossed(row: Dictionary) -> void:
	var left: Dictionary = field.host.warps.last
	popup.crossed([int(left.get("group", 0)), int(left.get("number", 0))], [int(row["group"]), int(row["number"])])


func _poison_flash(_row: Dictionary) -> void:
	_mosaic = 0
	music.take({"kind": "sound", "name": "field_poison"})


func _poison_fainted(row: Dictionary) -> void:
	actions.tell_faints(row["names"], field.host.resume)


func _walk(_row: Dictionary) -> void:
	for mon: Dictionary in events.party:
		Gen3Mon.adjust_friendship(data, mon, Gen3Mon.Friendship.WALKING, section(), events.random)


func _repel_renewal(row: Dictionary) -> void:
	actions.renew_repel(row)


func _phone_call(row: Dictionary) -> void: # A trainer rings, or a script has someone's text read out.
	popup.hide()
	var host: Gen3ScriptHost = field.host
	var scripted: bool = row.has("text")
	var words := func() -> String: return row["text"] if scripted else Gen3MatchCall.new(data, events).chat(int(row["caller"]), section())["text"]
	music.take(phone.ring(words, host.finish_message if scripted else host.unfreeze_field, int(events.options["text_speed"]), scripted))


func _start_menu_action(row: Dictionary) -> void:
	Gen3GameMenus.new(self).start_menu(String(row["action"]))


func _use_registered_item(row: Dictionary) -> void:
	Gen3GameMenus.new(self).registered(int(row["item"]))


func _battle(row: Dictionary) -> void:
	Gen3GameBattles.new(self).begin(row)


func _white_out(_row: Dictionary) -> void:
	push(Gen3WhiteOut.new(self))


func _mart(row: Dictionary) -> void:
	if String(Gen3MartScreen.MODES[row["mode"]]) == "normal":
		row["items"] = (row["items"] as Array) + Gen2ModHost.instance().mart_entries({"items": row["items"], "map_group": map()[0], "map_number": map()[1], "mart_id": -1})
	push(open(&"mart", {"mode": row["mode"], "items": row["items"], "field": field, "sale": Gen3Television.new(data, events).news_active(Gen3Television.News.SLATEPORT, field.host.services.map)}), func(_answer: Dictionary) -> void: field.host.resume())


func _field_special(row: Dictionary) -> void:
	Gen3GameSpecials.new(self).run(row)


func _slot_machine(row: Dictionary) -> void: # `ScrCmd_playslotmachine`.
	cover(&"slot_machine", {"machine": events.var_get(int(row["operands"][0])) & 0xFF}, func(_answer: Dictionary) -> void: back_to_script())


func _skip(row: Dictionary) -> void:
	_report(row)
	field.host.resume()


func _contest(row: Dictionary) -> void:
	Gen3GameContests.new(self).run(row)


func _report(row: Dictionary) -> void:
	problems.append(row)
	if field.is_dark(): # The script left the screen to something this port lacks, whose end would have lit it.
		field.come_back()
