extends Control

## The launcher: a shelf of cartridges, plus the mods, settings and about pages
## reachable from the tabs above it.
##
## It owns presentation and workflow, while the ROM and cache layers remain
## responsible for verification and decoding. Everything it draws is built in
## code from [Gen2LauncherShell] and the cards under it, so changing the
## appearance is a rebuild rather than a repaint.

## How often the cartridge import hands the loop a frame back. Long enough that
## the frames cost the import very little, short enough to read as motion.
const IMPORT_YIELD_MS: int = 80

## Shelf label and sheet sentence per cache state, in the player's words: a cache
## is never migrated ([constant RomCache.FORMAT_VERSION]) and is asked for again.
const CACHE_STATE_COPY: Dictionary = {
	RomCache.STATE_USABLE: ["", "This cartridge is imported and verified."],
	RomCache.STATE_STALE: [
		"Update needed",
		"This version reads cartridges differently. Import your file again to play.",
	],
	RomCache.STATE_INCOMPLETE: [
		"Import unfinished",
		"The last import stopped early. Import your file again to play.",
	],
	RomCache.STATE_MISSING: ["", "No cartridge file has been imported yet."],
}

## Said beside both lines that ask for a file again, which read as "start again".
const SAVES_ARE_SAFE: String = "Your saved games are not affected."

var _palette: Gen2LauncherTheme = null
var _shell: Gen2LauncherShell = null
var _shelf: Gen2ShelfPage = null
var _mods: Gen2ModsPage = null
var _settings: Gen2SettingsPage = null
var _about: Gen2AboutPage = null
var _title_backdrop: Gen2LauncherTitleBackdrop = null
var _backdrop_wait: Timer = null

var _file_dialog: Gen2LauncherFilePicker = null
var _mod_dialog: Gen2LauncherFilePicker = null
var _art_dialog: Gen2LauncherFilePicker = null
var _preview_browse_dir: String = ""
var _update_http: HTTPRequest = null
## The newer release, kept for the session so that coming back from a game asks no more.
static var _update: Dictionary = {}
static var _update_asked: bool = false
static var _auto_launched: bool = false
var _quiet_check: bool = false

var _importing: bool = false
var _selected_game_id: StringName = &""
## The cartridge whose picture the open art dialog will replace.
var _art_game_id: StringName = &""
## What the shelf says of each cartridge, read once: a save is parsed whole.
var _played: Dictionary = {}
var _status: Dictionary = {"kind": &"info", "title": "", "detail": ""}


func _ready() -> void:
	_palette = Gen2LauncherTheme.active()
	_build()
	_print_allowlist()
	_refresh_games()
	_report_previous_crash()
	_finish_update()
	_look_for_update()
	var input: Gen2InputRuntime = Gen2InputRuntime.instance()
	if input != null and not input.back_requested.is_connected(_on_back_requested):
		input.back_requested.connect(_on_back_requested)
	_try_direct_launch.call_deferred()


## Rebuilt whole when the appearance changes, which is the only way a launcher
## drawn entirely in code can switch palette without every widget growing a
## repaint path of its own.
func _build() -> void:
	Gen2Screen.drop_children(self)
	theme = _palette.control_theme()

	_shell = Gen2LauncherShell.create(_palette)
	add_child(_shell)
	_title_backdrop = Gen2LauncherTitleBackdrop.new()
	_title_backdrop.arrived.connect(_refresh_backdrop)
	add_child(_title_backdrop)
	_backdrop_wait = Timer.new()
	_backdrop_wait.one_shot = true
	_backdrop_wait.wait_time = Gen2CartridgeStage.SLIDE_SECONDS
	_backdrop_wait.timeout.connect(_refresh_backdrop)
	add_child(_backdrop_wait)

	_shelf = Gen2ShelfPage.create(
		_palette, _shell.compact, _offered(), Gen2OptionsStore.current().last_played
	)
	_shelf.insert_requested.connect(_open_import_dialog)
	_shelf.play_requested.connect(_launch_game)
	_shelf.manage_requested.connect(_open_manage_sheet)
	_shelf.selection_changed.connect(_on_cartridge_selected)
	# The backdrop follows the shelf being on screen rather than the tab being
	# pressed, so whatever reveals the shelf brings the picture and music back.
	_shelf.visibility_changed.connect(_refresh_backdrop)
	_shell.add_page(&"shelf", "Play", &"shelf", _shelf)

	_mods = Gen2ModsPage.create(_palette, self)
	_mods.install_requested.connect(_open_mod_dialog)
	_shell.add_page(&"mods", "Mods", &"mods", _mods)

	_settings = Gen2SettingsPage.create(_palette, self)
	_settings.appearance_changed.connect(_reload_appearance)
	_settings.cartridges_changed.connect(_reload_appearance)
	_shell.add_page(&"settings", "Settings", &"settings", _settings)

	_about = Gen2AboutPage.create(_palette, self)
	_about.update_check_requested.connect(check_for_updates)
	_shell.add_page(&"about", "About", &"about", _about)
	_add_update_page()

	_shell.page_selected.connect(_on_page_selected)
	_build_dialogs()
	_on_page_selected(_shell.current_page())
	# A message survives a palette rebuild, in the kind it was raised as: an
	# error replayed as information takes the warning glyph off it and gives it
	# a dismissal timer the toast deliberately withholds from a failure.
	if not String(_status["title"]).is_empty():
		_set_status(
			StringName(_status["kind"]), String(_status["title"]), String(_status["detail"])
		)


func _build_dialogs() -> void:
	var filters: PackedStringArray = _dump_filters()
	# Android can hide unknown ROM MIME types when a known type like ZIP is present.
	if OS.has_feature("android"):
		filters.clear()
	_file_dialog = _picker("Choose cartridge dumps", filters, FileDialog.FILE_MODE_OPEN_FILES)
	_file_dialog.files_selected.connect(import_rom_paths)

	_mod_dialog = _picker("Choose a mod .zip", PackedStringArray(["*.zip; Mod archive"]))
	_mod_dialog.file_selected.connect(func(path: String) -> void: import_mod_path(path))

	_art_dialog = _picker(
		"Choose cartridge art",
		PackedStringArray(["*.png, *.webp, *.jpg, *.jpeg; Image"]),
	)
	_art_dialog.file_selected.connect(func(path: String) -> void: adopt_cartridge_art(path))

	_update_http = HTTPRequest.new()
	_update_http.timeout = 15.0
	_update_http.request_completed.connect(_on_update_response)
	add_child(_update_http)

	var window: Window = get_window()
	if not window.files_dropped.is_connected(_on_files_dropped):
		window.files_dropped.connect(_on_files_dropped)


func _dump_filters() -> PackedStringArray:
	var patterns: PackedStringArray = ["*.zip"]
	for extension: String in RomRegistry.EXTENSIONS:
		patterns.append("*.%s" % extension)
	return PackedStringArray([", ".join(patterns) + "; Cartridge dumps and ZIP archives"])


func _picker(
	title: String, filters: PackedStringArray,
	mode: FileDialog.FileMode = FileDialog.FILE_MODE_OPEN_FILE,
) -> Gen2LauncherFilePicker:
	var dialog: Gen2LauncherFilePicker = Gen2LauncherUI.file_picker(_palette, title, mode, filters)
	add_child(dialog)
	return dialog


## A rebuild keeps the page and settings section the press was made on.
func _reload_appearance() -> void:
	var page: StringName = _shell.current_page()
	var section: StringName = _settings.current_section()
	_palette = Gen2LauncherTheme.active()
	_build()
	_refresh_games()
	_settings.select_section(section)
	select_page(page)


func _offered() -> Array[StringName]:
	return Gen2OptionsStore.current().offered_cartridges()


## Opening one takes a few frames, so a cartridge only slid past is never opened.
func _on_cartridge_selected(_game_id: StringName) -> void:
	_backdrop_wait.start()


## Only the shelf is dressed in a cartridge's artwork. Behind a page of cards the
## same picture reads as a stain rather than as a backdrop.
func _on_page_selected(_id: StringName) -> void:
	_refresh_backdrop()


## The selected cartridge's artwork, and only once that cartridge is imported: an
## empty bay would otherwise advertise a game the player cannot start.
func _refresh_backdrop() -> void:
	if not is_instance_valid(_shelf) or not is_instance_valid(_shell):
		return
	var game_id: StringName = _shelf.selected_id()
	var seated: Gen2Cartridge = _shelf.cartridge(game_id)
	var showing: bool = (
		_shell.current_page() == &"shelf" and seated != null and seated.imported
	)
	if not showing:
		_title_backdrop.hide_backdrop()
		_shell.set_backdrop_art(null)
		return
	var data: GameData = GameData.open(game_id)
	_shelf.set_played(game_id, _played_line(data))
	var title_texture: Texture2D = _title_backdrop.show_game(data)
	if title_texture != null:
		_shell.set_backdrop_art(title_texture, true)
	else:
		# A legacy cache without imported title art gets the neutral page rather
		# than carrying a second set of authored background images in the build.
		_shell.set_backdrop_art(null)


## Whose game was last written, and how long it has been played.
func _played_line(data: GameData) -> String:
	if data == null:
		return ""
	if _played.has(data.id):
		return _played[data.id]
	var slots: Array[int] = Gen2SaveStore.occupied_slots(data.id, data.sha1)
	var line: String = "New game"
	var latest: int = -1
	var newest: int = -1
	for slot: int in slots:
		var written: int = FileAccess.get_modified_time(
			Gen2SaveStore.path_for(data.id, data.sha1, slot)
		)
		if written > newest:
			newest = written
			latest = slot
	if latest >= 0:
		line = "%d save%s" % [slots.size(), "" if slots.size() == 1 else "s"]
		var loaded: Dictionary = Gen2SaveStore.load_result(data.id, data.sha1, latest, data)
		if bool(loaded["ok"]):
			var save: Gen2SaveData = loaded["save"]
			line = "%s  ·  %d:%02d played" % [
				save.player_name, save.game_time.hours, save.game_time.minutes
			]
	_played[data.id] = line
	return line


func _refresh_games() -> void:
	for game_id: StringName in RomRegistry.ORDER:
		var state: StringName = cache_state_for(game_id)
		_shelf.set_slot_state(game_id, state, cache_state_note(state))
	_shelf.set_busy(_importing)
	for generation: int in Gen4Code.PARTS[&"title"]:
		if _offered().any(func(id: StringName) -> bool: return RomRegistry.is_generation(id, generation) and _shelf.cartridge(id).imported):
			load(Gen2GameRuntime.SAVE_SCENE) # Before that, as a script asked for meanwhile waits for all of it.
			Gen4Code.is_ready(Gen4Code.PARTS[&"title"][generation])
	_refresh_backdrop()


func cache_state_for(game_id: StringName) -> StringName:
	return RomCache.state(RomCache.directory_for(game_id, RomRegistry.sha1_for(game_id)))


func import_rom_path(path: String) -> void:
	await import_rom_paths(PackedStringArray([path]))


## Installs a mod archive and loads it without a restart.
func import_mod_path(path: String, replace: bool = false) -> Dictionary:
	var result: Dictionary = Gen2ModInstaller.install_zip(path, replace)
	if bool(result.get("ok", false)):
		GameRuntime.reload_mods()
		_mods.refresh()
		_set_status(
			&"success",
			"Installed %s." % result.get("name", result.get("id", "the mod")),
			"%d files in %s." % [int(result.get("files", 0)), result.get("directory", "")],
		)
		return result
	if StringName(result.get("reason", &"")) == &"already_installed":
		_confirm_mod_replace(path, String(result.get("detail", "That mod")))
		return result
	_set_status(&"error", "That mod was not installed.", PokeModRefusal.text(result))
	return result


func _confirm_mod_replace(path: String, mod_name: String) -> void:
	var sheet: Gen2LauncherSheet = Gen2LauncherSheet.question(_palette, "Replace this mod?")
	sheet.body().add_child(Gen2LauncherUI.muted(
		_palette, "%s is already installed. This archive takes its place." % mod_name
	))
	var replace: Gen2LauncherButton = Gen2LauncherButton.create(
		_palette, "Replace", Gen2LauncherButton.Variant.PRIMARY
	)
	replace.pressed.connect(func() -> void:
		sheet.close()
		import_mod_path(path, true)
	)
	sheet.add_action(replace)
	sheet.open(self)


func _on_back_requested() -> void:
	if _importing:
		return
	if _close_top_layer():
		return
	if _shell != null and _shell.current_page() != &"shelf":
		_shell.select(&"shelf")
		return
	_confirm_quit()


func _close_top_layer() -> bool:
	var pickers: Array[Gen2LauncherFilePicker] = [_file_dialog, _mod_dialog, _art_dialog]
	for picker: Gen2LauncherFilePicker in pickers:
		if picker != null and picker.visible:
			picker.hide()
			return true
	var sheets: Array[Node] = find_children("", "Gen2LauncherSheet", true, false)
	if sheets.is_empty():
		return false
	var top: Gen2LauncherSheet = sheets[sheets.size() - 1] as Gen2LauncherSheet
	top.close()
	return true


func _confirm_quit() -> void:
	var sheet: Gen2LauncherSheet = Gen2LauncherSheet.question(_palette, "Quit pokerecomp?")
	sheet.body().add_child(Gen2LauncherUI.muted(
		_palette, "No game is running, so nothing is lost."
	))
	var quit: Gen2LauncherButton = Gen2LauncherButton.create(
		_palette, "Quit", Gen2LauncherButton.Variant.DANGER, &"power"
	)
	quit.pressed.connect(func() -> void: get_tree().quit())
	sheet.add_action(quit)
	sheet.open(self)


func _open_mod_dialog() -> void:
	if _importing:
		return
	_mod_dialog.show_picker(Vector2i(920, 620))


## Asks the release API what the latest version is. Public so a test can drive
## the request path without a button press.
func check_for_updates() -> void:
	if _importing or _update_http == null:
		return
	_about.set_update_result("Checking...", _palette.muted)
	_set_status(&"busy", "Checking for updates...", PokeUpdateCheck.RELEASES_API)
	# One still out from the start is this one, now with somebody waiting for it.
	_update_http.cancel_request()
	if not _request_release():
		_set_status(&"error", "The update check could not start.", "No request was made.")


func _request_release() -> bool:
	return _update_http.request(PokeUpdateCheck.RELEASES_API, PackedStringArray([
		"Accept: application/vnd.github+json",
	])) == OK


## Once a session, without a word unless there is a release to offer.
func _look_for_update() -> void:
	if _update_asked or PokeUpdater.is_launcher_managed() or not Gen2OptionsStore.current().check_updates \
		or not OS.has_feature("template") or not Gen2GameRuntime.is_player_launch():
		return
	_update_asked = true
	_quiet_check = true
	_request_release()


func _add_update_page() -> void:
	if not _update.is_empty():
		_shell.add_page(
			&"update", "Update", &"download", Gen2UpdatePage.create(_palette, _update, self)
		)


## The first start of a build that replaced another.
func _finish_update() -> void:
	var build: String = PokeUpdater.target()
	if build.is_empty() or not PokeUpdater.was_replaced(build):
		return
	_set_status(&"success", "Updated to %s." % PokeAppVersion.VERSION, "")
	for attempt: int in 10:
		if PokeUpdater.clear(build):
			return
		if not is_inside_tree():
			return
		await get_tree().create_timer(1.0).timeout


func _on_update_response(
	result: int, code: int, _headers: PackedStringArray, body: PackedByteArray
) -> void:
	var quiet: bool = _quiet_check
	_quiet_check = false
	var status: Dictionary = PokeUpdateCheck.status_for(code, body.get_string_from_utf8())
	if int(status["status"]) == PokeUpdateCheck.Status.UPDATE_AVAILABLE:
		var known: bool = not _update.is_empty()
		_update = status
		if not known:
			_add_update_page()
	if quiet:
		if not _update.is_empty() and not _importing and _status["kind"] != &"error":
			_set_status(&"info", "Version %s is out." % String(_update["version"]).lstrip("vV"),
				"Update, at the top, installs it.")
		return
	if result != HTTPRequest.RESULT_SUCCESS:
		var offline: String = "This build is %s." % PokeUpdateCheck.current_version()
		_about.set_update_result("The check did not reach the network.", _palette.error)
		_set_status(&"error", "The update check did not reach the network.", offline)
		return
	var kind: StringName = &"info"
	var colour: Color = _palette.muted
	match int(status["status"]):
		PokeUpdateCheck.Status.UPDATE_AVAILABLE:
			kind = &"info"
			colour = _palette.accent
		PokeUpdateCheck.Status.UP_TO_DATE:
			kind = &"success"
			colour = _palette.success
		PokeUpdateCheck.Status.UNREADABLE:
			kind = &"error"
			colour = _palette.error
	var message: String = PokeUpdateCheck.describe(status)
	_about.set_update_result(message, colour)
	_set_status(kind, message, String(status.get("url", PokeUpdateCheck.RELEASES_PAGE)))
	if int(status["status"]) == PokeUpdateCheck.Status.UPDATE_AVAILABLE:
		select_page(&"update")


func _open_manage_sheet(game_id: StringName) -> void:
	if _importing:
		return
	var path: String = RomCache.directory_for(game_id, RomRegistry.sha1_for(game_id))
	var state: StringName = RomCache.state(path)
	var sheet: Gen2LauncherSheet = Gen2LauncherSheet.create(
		_palette, RomRegistry.title_for(game_id)
	)
	var body: VBoxContainer = sheet.body()
	body.add_child(Gen2LauncherUI.muted(_palette, cache_state_text(state)))
	if needs_reimport(state):
		body.add_child(Gen2LauncherUI.muted(_palette, SAVES_ARE_SAFE))
	body.add_child(_menu_row(
		"Use your own art", &"gallery", func() -> void:
			_art_game_id = game_id
			sheet.close()
			_art_dialog.show_picker(Vector2i(920, 620))
	))
	if PokeCartridgeArt.has_custom_art(game_id):
		body.add_child(_menu_row("Use the default art", &"refresh", func() -> void:
			sheet.close()
			revert_cartridge_art(game_id)
		))
	# Off the state rather than off the data: a stale or half-written cache is
	# exactly the one worth opening or deleting, and neither can be read.
	if state != RomCache.STATE_MISSING:
		body.add_child(_menu_row(
			"Open cache folder", &"folder", _open_cache_folder.bind(game_id)
		))
		var delete: Gen2LauncherButton = _menu_row("Delete cache", &"trash", func() -> void:
			sheet.close()
			_confirm_delete_cache(game_id)
		)
		delete.variant = Gen2LauncherButton.Variant.ROW_DANGER
		delete.repaint()
		body.add_child(delete)

	sheet.add_action(_reimport_action(
		sheet, game_id, "Re-import" if state != RomCache.STATE_MISSING else "Import"
	))
	sheet.open(self)


func _menu_row(label: String, glyph: StringName, chosen: Callable) -> Gen2LauncherButton:
	var button: Gen2LauncherButton = Gen2LauncherButton.create(
		_palette, label, Gen2LauncherButton.Variant.ROW, glyph
	)
	button.pressed.connect(chosen)
	return button


func _confirm_delete_cache(game_id: StringName) -> void:
	var sheet: Gen2LauncherSheet = Gen2LauncherSheet.question(
		_palette, "Delete %s's cache?" % RomRegistry.title_for(game_id)
	)
	sheet.body().add_child(Gen2LauncherUI.muted(
		_palette, "You will need its file again to play. %s" % SAVES_ARE_SAFE
	))
	var delete: Gen2LauncherButton = Gen2LauncherButton.create(
		_palette, "Delete", Gen2LauncherButton.Variant.DANGER, &"trash"
	)
	delete.pressed.connect(func() -> void:
		sheet.close()
		_delete_cache(game_id)
	)
	sheet.add_action(delete)
	sheet.open(self)


func _open_update_sheet(game_id: StringName, state: StringName) -> void:
	var sheet: Gen2LauncherSheet = Gen2LauncherSheet.create(
		_palette, RomRegistry.title_for(game_id)
	)
	var body: VBoxContainer = sheet.body()
	var sentence: Label = Gen2LauncherUI.body(_palette, cache_state_text(state))
	sentence.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(sentence)
	body.add_child(Gen2LauncherUI.muted(_palette, SAVES_ARE_SAFE))
	sheet.add_action(_reimport_action(sheet, game_id, "Import again"))
	sheet.open(self)


func _reimport_action(
	sheet: Gen2LauncherSheet, game_id: StringName, label: String
) -> Gen2LauncherButton:
	var button: Gen2LauncherButton = Gen2LauncherButton.create(
		_palette, label, Gen2LauncherButton.Variant.PRIMARY, &"download"
	)
	button.pressed.connect(func() -> void:
		sheet.close()
		_show_import_picker(game_id)
	)
	return button


static func cache_state_note(state: StringName) -> String:
	return _cache_state_copy(state, 0)


## Takes a state rather than a cartridge, so the four sentences can be asserted
## without a cache on disk to put a build's own cartridges at risk.
static func cache_state_text(state: StringName) -> String:
	return _cache_state_copy(state, 1)


static func needs_reimport(state: StringName) -> bool:
	return state == RomCache.STATE_STALE or state == RomCache.STATE_INCOMPLETE


static func _cache_state_copy(state: StringName, column: int) -> String:
	var row: Array = CACHE_STATE_COPY.get(state, ["", ""])
	return String(row[column])


## Public and separate from the dialog for the reason
## [method Gen2ModsPage.install_entry_bytes] is: a test needs no OS file dialog.
func adopt_cartridge_art(path: String) -> Dictionary:
	var game_id: StringName = _art_game_id
	_art_game_id = &""
	var taken: Dictionary = PokeCartridgeArt.adopt(game_id, path)
	if not bool(taken.get("ok", false)):
		_set_status(
			&"error",
			"That art was not used.",
			PokeCartridgeArt.refusal_text(StringName(taken.get("reason", &""))),
		)
		return taken
	_refresh_cartridge_art(game_id)
	_set_status(
		&"success",
		"%s is wearing your own art." % RomRegistry.title_for(game_id),
		"Cartridge options has a way back to the default.",
	)
	return taken


func revert_cartridge_art(game_id: StringName) -> void:
	if not PokeCartridgeArt.revert(game_id):
		return
	_refresh_cartridge_art(game_id)
	_set_status(
		&"info",
		"%s is wearing its own art again." % RomRegistry.title_for(game_id),
		"The picture you chose was removed.",
	)


func _refresh_cartridge_art(game_id: StringName) -> void:
	var seated: Gen2Cartridge = _shelf.cartridge(game_id)
	if seated != null:
		seated.refresh_art()


func _open_cache_folder(game_id: StringName) -> void:
	var directory: String = RomCache.directory_for(game_id, RomRegistry.sha1_for(game_id))
	OS.shell_open(ProjectSettings.globalize_path(directory))


## Removes the decoded cartridge data and nothing else. Saves live under their
## own root, so deleting a cache costs an import and no player progress.
func _delete_cache(game_id: StringName) -> void:
	RomCache.clear(RomCache.directory_for(game_id, RomRegistry.sha1_for(game_id)))
	if _selected_game_id == game_id:
		_selected_game_id = &""
	var seated: Gen2Cartridge = _shelf.cartridge(game_id)
	if seated != null and seated.imported:
		await seated.play_eject()
	_set_status(
		&"info",
		"Removed the %s cache." % RomRegistry.title_for(game_id),
		"Your saves were not touched. Import the cartridge again to play.",
	)
	_refresh_games()


func _on_files_dropped(files: PackedStringArray) -> void:
	await import_rom_paths(files, true)


## A small read-only view of the launcher state, useful for UI checks without
## reaching into the controls the launcher creates dynamically.
func launcher_snapshot() -> Dictionary:
	var games: Dictionary = {}
	for game_id: StringName in _offered():
		var data: GameData = GameData.open(game_id)
		games[String(game_id)] = {
			"title": RomRegistry.title_for(game_id),
			"imported": data != null,
			"cache_state": String(
				RomCache.STATE_USABLE if data != null else cache_state_for(game_id)
			),
			"selected": game_id == _selected_game_id,
			"save_slots": Gen2SaveStore.slots_for(game_id, data.sha1, data) if data != null else [],
		}
	return {
		"status": String(_status["title"]),
		"kind": String(_status["kind"]),
		"detail": String(_status["detail"]),
		"importing": _importing,
		"page": String(_shell.current_page()) if _shell != null else "",
		"theme": String(_palette.mode),
		"shelf": String(_shelf.selected_id()) if _shelf != null else "",
		"games": games,
	}


## Opens one of the launcher's pages by id. Public so a preview or a test can
## photograph a page without clicking its navigation entry.
func select_page(id: StringName) -> void:
	if _shell != null:
		_shell.select(id)


## Preview seam: holds the transition sheet at one of `FadeOutToWhite`'s four
## rows so a still can show that the fade is stepped. Photography only; the
## launcher itself only ever runs the whole walk.
func preview_fade_step(step: int) -> void:
	_shell.preview_fade_step(step)


## Preview seam: every bay photographed on one machine. Nothing on disk moves.
func preview_slot_states(states: Dictionary) -> void:
	for game_id: StringName in _offered():
		var state := StringName(states.get(String(game_id), RomCache.STATE_MISSING))
		_shelf.set_slot_state(game_id, state, cache_state_note(state))
	_refresh_backdrop()


## Preview seam: turns the carousel without a press, so a shelf longer than the
## three cartridges on screen can be photographed whole.
func preview_select_cartridge(game_id: StringName) -> void:
	_shelf.focus_game(game_id, false)


## Preview seam: opens one of the mods page's own views, so a mod's page and
## the sources page can be photographed without a press.
func preview_mods_view(view: StringName, id: StringName = &"") -> void:
	select_page(&"mods")
	match view:
		&"mod":
			_mods.open_mod(id)
		&"sources":
			_mods.open_sources()
		_:
			_mods.show_list()


func preview_settings_section(id: StringName) -> void:
	select_page(&"settings")
	_settings.select_section(id)


## Preview seam: opens a real launcher sheet without synthesising a pointer
## press, so visual checks can photograph every menu consistently.
func preview_sheet(view: StringName) -> void:
	match view:
		&"manage":
			select_page(&"shelf")
			_open_manage_sheet(_shelf.selected_id())
		&"update":
			select_page(&"shelf")
			_open_update_sheet(_shelf.selected_id(), RomCache.STATE_STALE)
		&"touch":
			select_page(&"settings")
			_settings._open_touch_layout()
		&"bugs":
			select_page(&"settings")
			_settings._open_rules_sheet()
		&"report":
			select_page(&"about")
			_about.open_report_sheet()
		&"quit":
			select_page(&"shelf")
			_confirm_quit()
		&"toast":
			# The one message that stays until it is dismissed, over the shelf's
			# own action row, which is what its dismiss button has to clear.
			_set_status(
				&"error",
				"The last session ended unexpectedly.",
				"About > Report a bug will save a file with the logs in it.",
			)
		&"browse":
			select_page(&"shelf")
			_file_dialog.show_browse_sheet(_preview_browse_dir)
		&"binding":
			select_page(&"settings")
			var sheet: Gen2BindingSheet = Gen2BindingSheet.for_button(
				_palette, Gen2OptionsStore.current(), PokeButton.A
			)
			sheet.open(self)
		&"delete_mod":
			select_page(&"mods")
			var row: Dictionary = _mods._row_for(&"voxel_preview")
			if not row.is_empty():
				_mods.remove_mod(row)


func preview_theme(wanted: StringName) -> void:
	_palette = Gen2LauncherTheme.for_mode(wanted)
	_build()
	_refresh_games()


func _try_direct_launch() -> void:
	if _auto_launched or not Gen2GameRuntime.is_player_launch():
		return
	var launch: Dictionary = PokeDataDir.launch_args()
	var game_id: StringName = launch["game"]
	var rom_path: String = String(launch["rom"])
	if game_id.is_empty() or not RomRegistry.is_playable(game_id):
		return
	_auto_launched = true
	if GameData.open(game_id) == null and not rom_path.is_empty():
		await import_rom_paths(PackedStringArray([rom_path]))
	if GameData.open(game_id) == null or not GameRuntime.select_game(game_id):
		return
	_selected_game_id = game_id
	_remember_last_played(game_id)
	get_tree().change_scene_to_file.call_deferred("res://game/save/save_screen.tscn")


## Seats the cartridge, then opens its save slots. The animation runs before the
## scene change so the sound and the movement both finish on this screen.
func _launch_game(game_id: StringName) -> void:
	if _importing:
		return
	# Both ways in, the shelf hint and a press on the stage, arrive here, so this
	# is the one place a cartridge with no world behind it is turned away.
	if not RomRegistry.is_playable(game_id):
		_set_status(
			&"info",
			"%s is not playable yet." % RomRegistry.title_for(game_id),
			"Its cartridge is read and cached; the world is not built.",
		)
		return
	var data: GameData = GameData.open(game_id)
	if data == null:
		_open_import_dialog(game_id)
		return
	if not GameRuntime.select_game(game_id):
		_set_status(
			&"error",
			"Could not select %s." % RomRegistry.title_for(game_id),
			"The registry did not recognise that cartridge.",
		)
		return
	_selected_game_id = game_id
	_remember_last_played(game_id)
	# The launch says itself with the transition; a toast announcing it would be
	# a second, slower answer to the same press.
	_shelf.set_busy(true)
	var seated: Gen2Cartridge = _shelf.cartridge(game_id)
	if seated != null:
		await seated.play_start()
	await _shell.flash()
	get_tree().change_scene_to_file.call_deferred("res://game/save/save_screen.tscn")


## Written where a launch is settled rather than where one is asked for: a bay
## with no world has been turned away above, and an import is not a game played.
func _remember_last_played(game_id: StringName) -> void:
	var options: Gen2Options = Gen2OptionsStore.current()
	if options.last_played == game_id:
		return
	options.last_played = game_id
	Gen2OptionsStore.save(options)


## Kept only where a folder has a path to return to, which a phone's picker does not give.
func _remember_dump_dir(game_id: StringName, dir: String) -> void:
	var options: Gen2Options = Gen2OptionsStore.current()
	if not DirAccess.dir_exists_absolute(dir) or (
		options.dump_dirs.get(String(game_id)) == dir and options.dump_dirs.get("") == dir
	):
		return
	options.dump_dirs[String(game_id)] = dir
	options.dump_dirs[""] = dir
	Gen2OptionsStore.save(options)


## A cartridge this build cannot read was imported once; an empty bay was not.
func _open_import_dialog(game_id: StringName = &"") -> void:
	if _importing:
		return
	var state: StringName = cache_state_for(game_id) if not game_id.is_empty() \
		else RomCache.STATE_MISSING
	if needs_reimport(state):
		_open_update_sheet(game_id, state)
		return
	_show_import_picker(game_id)


func _show_import_picker(game_id: StringName) -> void:
	if _importing:
		return
	_set_status(
		&"info",
		"Choose cartridge dumps.",
		"You can select multiple dumps and ZIP archives.",
	)
	_file_dialog.show_picker(
		Vector2i(920, 620), Gen2OptionsStore.current().dump_dir(game_id)
	)


func import_rom_paths(paths: PackedStringArray, dropped: bool = false) -> void:
	if _importing or paths.is_empty():
		return
	_importing = true
	_shelf.set_busy(true)
	var imported: Dictionary[StringName, String] = {}
	var errors: Array[String] = []
	var offered: Array[StringName] = _offered()
	for path: String in paths:
		var name: String = path.uri_decode().get_file()
		_show_import_progress("Verifying cartridge...", name)
		await get_tree().process_frame
		if not RomZip.matches(path):
			await _import_candidate(RomFile.read_verified(path), path, name, offered, imported, errors)
			continue
		var archive: RomZip = RomZip.open(path)
		if not archive.error.is_empty():
			errors.append("%s — %s" % [name, archive.error])
			continue
		var entries: PackedInt32Array = archive.cartridge_entries()
		if entries.is_empty() and dropped and paths.size() == 1 \
			and Gen2ModInstaller.locate_root(archive.entries).get("ok", false):
			_end_import()
			import_mod_path(path)
			return
		await _import_archive(archive, entries, path, name, offered, imported, errors)
	_finish_import(imported, errors)


func _import_archive(
	archive: RomZip, entries: PackedInt32Array, path: String, name: String,
	offered: Array[StringName], imported: Dictionary[StringName, String], errors: Array[String],
) -> void:
	if entries.is_empty():
		errors.append("%s — No cartridge dumps found in the ZIP archive." % name)
		return
	for index: int in entries:
		var source: String = "%s / %s" % [name, archive.entries[index]]
		_show_import_progress("Verifying cartridge...", source)
		await get_tree().process_frame
		await _import_candidate(archive.read(index, source), path, source, offered, imported, errors)


func _import_candidate(
	verified: Dictionary, path: String, source: String, offered: Array[StringName],
	imported: Dictionary[StringName, String], errors: Array[String],
) -> void:
	var rom: RomFile = verified.get("rom")
	if rom == null:
		errors.append("%s — %s" % [source, verified["message"]])
		return
	if imported.has(rom.id):
		return
	if not offered.has(rom.id):
		errors.append("%s — Enable Dev cartridges in Settings > Advanced to import %s." % [
			source, verified["title"],
		])
		return

	_show_import_progress("Checking table layout...", source)
	await get_tree().process_frame
	var layout_check: Dictionary = RomImport.verify_layout(rom)
	if not layout_check["ok"]:
		errors.append("%s — %s" % [source, layout_check["message"]])
		return
	var result: Dictionary = await RomImport.import_rom(
		rom, _on_import_progress.bind(source), IMPORT_YIELD_MS
	)
	if not result["ok"]:
		errors.append("%s — %s" % [source, result["message"]])
		return
	imported[rom.id] = RomImport.ready_message(result)
	_remember_dump_dir(rom.id, path.get_base_dir())


func _show_import_progress(title: String, source: String) -> void:
	_shell.toast().set_progress(true, 0.0)
	_set_status(&"busy", title, source.get_file().left(40))


func _on_import_progress(stage: String, done: int, total: int, source: String) -> void:
	if total > 0:
		_shell.toast().set_progress(true, float(done) / float(total) * 100.0)
	_set_status(&"busy", "%s, %d/%d" % [stage.capitalize(), done, total], source.get_file().left(40))


func _end_import() -> void:
	_importing = false
	_shelf.set_busy(false)
	_shell.toast().set_progress(false)


func _finish_import(imported: Dictionary[StringName, String], errors: Array[String]) -> void:
	_end_import()
	var game_id: StringName = &""
	if not imported.is_empty():
		game_id = imported.keys().back()
		GameRuntime.select_game(game_id)
		_selected_game_id = game_id
	_refresh_games()
	if not game_id.is_empty():
		_shelf.focus_game(game_id)
		var seated: Gen2Cartridge = _shelf.cartridge(game_id)
		if seated != null:
			seated.play_insert()

	if errors.is_empty():
		var detail: String = imported.values().front() if imported.size() == 1 \
			else "%d cartridges imported." % imported.size()
		_set_status(&"success", "Import complete.", detail)
	else:
		Gen2LauncherAudio.play(&"error")
		var title: String = "Import stopped." if imported.is_empty() else "Import finished with errors."
		var summary: String = "%d imported, %d failed." % [imported.size(), errors.size()]
		_set_status(&"error", title, summary)
		_show_import_errors(title, summary, errors)
	_shell.log_layers("import")


func _show_import_errors(title: String, summary: String, errors: Array[String]) -> void:
	var sheet: Gen2LauncherSheet = Gen2LauncherSheet.create(_palette, title)
	sheet.body().add_child(Gen2LauncherUI.muted(_palette, summary))
	for error: String in errors.slice(0, 30):
		var message: Label = Gen2LauncherUI.muted(_palette, error)
		message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sheet.body().add_child(message)
	if errors.size() > 30:
		sheet.body().add_child(Gen2LauncherUI.muted(
			_palette, "%d more failures. See the diagnostic log." % (errors.size() - 30)
		))
	for error: String in errors:
		print("Cartridge import: ", error)
	sheet.open(self)


func _set_status(kind: StringName, title: String, detail: String) -> void:
	_status = {"kind": kind, "title": title, "detail": detail}
	if _shell != null:
		_shell.toast().show_message(kind, title, detail)


## Says so when the last session did not shut down, and says where the report
## file is. The launcher is the one screen a player is certain to see after a
## crash, so this is where the offer belongs; nothing is written or sent here.
func _report_previous_crash() -> void:
	var diagnostics: Gen2Diagnostics = Gen2Diagnostics.instance()
	if diagnostics == null or not diagnostics.previous_session_crashed():
		return
	diagnostics.forget_previous_crash()
	_set_status(
		&"error",
		"The last session ended unexpectedly.",
		"About > Report a bug will save a file with the logs in it.",
	)


func _print_allowlist() -> void:
	var lines: PackedStringArray = []
	for id: StringName in RomRegistry.ORDER:
		lines.append("  %-9s %s" % [RomRegistry.title_for(id), RomRegistry.sha1_for(id)])
	print("pokerecomp supported cartridges:")
	print("\n".join(lines))


## A reset lands here: nothing is behind the chord left to reset.
func claim_soft_reset() -> bool:
	return true
