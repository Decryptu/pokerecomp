class_name Gen2AboutPage
extends VBoxContainer

## What this build is, which cartridges it accepts, the release check, and the
## project's links. The check reaches a third party and says this build exists,
## so it runs from its button alone; nothing leaves the machine until a button
## is pressed.

signal update_check_requested

const HASH_WIDTH: float = 700.0

var _theme: Gen2LauncherTheme = null
var _result: Label = null
var _hashes: Array[Label] = []
## The report sheet's own answer line, rebuilt with the sheet.
var _report_result: Label = null
## What a sheet opens over. The page itself is swapped out with the tab, so a
## sheet parented to it would vanish with the page behind it.
var _host: Control = null


static func create(palette: Gen2LauncherTheme, host: Control = null) -> Gen2AboutPage:
	var page := Gen2AboutPage.new()
	page._theme = palette
	page._host = host
	page._build()
	return page


func _build() -> void:
	var scroll: Gen2LauncherScroll = Gen2LauncherScroll.create()
	add_child(scroll)
	var column: VBoxContainer = Gen2LauncherUI.page_column(scroll)

	column.add_child(Gen2LauncherUI.title(_theme, "pokerecomp", Gen2LauncherTheme.FONT_HERO))
	var version: Label = Gen2LauncherUI.body(_theme, "Version %s" % PokeAppVersion.display())
	version.add_theme_color_override("font_color", _theme.accent_ink)
	column.add_child(version)
	column.add_child(Gen2LauncherUI.muted(
		_theme, "Plays Pokémon games from cartridges you dumped yourself."
	))
	_result = Gen2LauncherUI.muted(_theme, "")
	_result.visible = false
	column.add_child(_result)
	var gap := Control.new()
	gap.custom_minimum_size.y = Gen2LauncherUI.GAP_MD
	column.add_child(gap)

	var check: Gen2LauncherButton = _row("Check for updates", &"restart")
	check.pressed.connect(func() -> void: update_check_requested.emit())
	column.add_child(check)
	var bug: Gen2LauncherButton = _row("Report a bug", &"bug")
	bug.pressed.connect(open_report_sheet)
	column.add_child(bug)
	column.add_child(_link_button(
		"Project page on GitHub", &"github", PokeAppVersion.REPOSITORY,
		Gen2LauncherButton.Variant.ROW
	))

	column.add_child(Gen2LauncherUI.group(_theme, "Cartridges this build accepts"))
	for game_id: StringName in Gen2OptionsStore.current().offered_cartridges():
		column.add_child(_cartridge_line(game_id))
	column.add_child(Gen2LauncherUI.bottom_safe_space())
	resized.connect(func() -> void:
		for line: Label in _hashes:
			line.visible = size.x >= HASH_WIDTH
	)


func _row(label: String, glyph: StringName) -> Gen2LauncherButton:
	return Gen2LauncherButton.create(_theme, label, Gen2LauncherButton.Variant.ROW, glyph)


## A dump is matched by its SHA-1, so that is what is printed where it fits.
func _cartridge_line(game_id: StringName) -> Control:
	var sha1: String = RomRegistry.sha1_for(game_id)
	var holder := MarginContainer.new()
	holder.add_theme_constant_override("margin_left", int(Gen2LauncherUI.SettingRow.PAD_X))
	holder.add_theme_constant_override("margin_bottom", Gen2LauncherUI.GAP_SM)
	var line: HBoxContainer = Gen2LauncherUI.row(Gen2LauncherUI.GAP_MD)
	holder.add_child(line)
	var title: Label = Gen2LauncherUI.body(_theme, RomRegistry.title_for(game_id))
	title.custom_minimum_size.x = 110.0
	line.add_child(title)
	var revision: Label = Gen2LauncherUI.muted(
		_theme, String(RomRegistry.lookup(sha1).get("revision", "Supported"))
	)
	revision.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(revision)
	var printed: Label = Gen2LauncherUI.tag(_theme, sha1)
	printed.add_theme_color_override("font_color", _theme.faint)
	line.add_child(printed)
	_hashes.append(printed)
	return holder


func hints() -> Array:
	return [{
		"action": &"ui_menu", "label": "Report a problem", "run": open_report_sheet,
	}]


func open_report_sheet() -> void:
	var sheet: Gen2LauncherSheet = Gen2LauncherSheet.create(_theme, "Report a bug")
	var body: VBoxContainer = sheet.body()
	body.add_child(Gen2LauncherUI.muted(
		_theme,
		"Say which cartridge, where you were and what you did. A screenshot "
		+ "settles most of it.",
	))
	body.add_child(_link_button(
		"Open an issue on GitHub",
		&"github",
		PokeAppVersion.ISSUES,
		Gen2LauncherButton.Variant.PRIMARY,
		sheet,
	))
	body.add_child(Gen2LauncherUI.caption(_theme, "Attach the details"))
	body.add_child(Gen2LauncherUI.muted(
		_theme,
		"A report file holds this build, your machine, your settings, the mods "
		+ "you have installed and the last few session logs. No save data and "
		+ "nothing else from your computer.",
	))
	var save: Gen2LauncherButton = _row("Save a report file", &"save")
	save.pressed.connect(_save_report_file)
	body.add_child(save)
	var copy: Gen2LauncherButton = _row("Copy the details", &"text")
	copy.pressed.connect(_copy_report_summary)
	body.add_child(copy)
	_report_result = Gen2LauncherUI.muted(_theme, "")
	body.add_child(_report_result)
	sheet.closed.connect(func() -> void: _report_result = null)
	sheet.open(_host if _host != null else self)


## Writes the bundle and opens the file manager on it rather than the zip, which
## the desktop would unpack.
func _save_report_file() -> void:
	var diagnostics: Gen2Diagnostics = Gen2Diagnostics.instance()
	if diagnostics == null:
		_set_report_result("Diagnostics are not running in this build.", _theme.error)
		return
	var written: Dictionary = diagnostics.write_bundle()
	if not bool(written["ok"]):
		_set_report_result(String(written["message"]), _theme.error)
		return
	var path: String = String(written["path"])
	# The whole path, not the filename: a phone opens no file manager, so the
	# line below is the only thing that says where the file went.
	_set_report_result("Saved %s" % path, _theme.success)
	OS.shell_show_in_file_manager(path, true)


## The header without the log tail, which is what fits in a chat message. The
## file above is the whole thing.
func _copy_report_summary() -> void:
	var diagnostics: Gen2Diagnostics = Gen2Diagnostics.instance()
	if diagnostics == null:
		_set_report_result("Diagnostics are not running in this build.", _theme.error)
		return
	DisplayServer.clipboard_set(diagnostics.summary())
	_set_report_result("Copied. Paste it with your report.", _theme.success)


func _set_report_result(message: String, colour: Color) -> void:
	if _report_result == null or not is_instance_valid(_report_result):
		return
	_report_result.text = message
	_report_result.add_theme_color_override("font_color", colour)


## A button that hands [param url] to the desktop's browser. [param sheet] is
## closed first when the button lives in one, so the launcher is not left behind
## a card the player has already finished with.
func _link_button(
	label: String,
	glyph: StringName,
	url: String,
	kind: Gen2LauncherButton.Variant,
	sheet: Gen2LauncherSheet = null,
) -> Gen2LauncherButton:
	var button: Gen2LauncherButton = Gen2LauncherButton.create(_theme, label, kind, glyph)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.tooltip_text = url
	button.pressed.connect(func() -> void:
		if sheet != null:
			sheet.close()
		OS.shell_open(url)
	)
	return button


func set_update_result(message: String, colour: Color) -> void:
	_result.text = message
	_result.visible = not message.is_empty()
	_result.add_theme_color_override("font_color", colour)
