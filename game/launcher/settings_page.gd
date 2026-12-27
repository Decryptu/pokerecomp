class_name Gen2SettingsPage
extends BoxContainer

## Edits [Gen2Options] in six sections, every change written immediately. One
## section shows at a time, from a rail beside the rows on a wide window and a
## strip above them on a narrow one, and moving along either turns it.

signal appearance_changed
signal cartridges_changed
signal hints_changed

## Label, then the values in the order the source cycles them.
const TEXT_SPEEDS: Array[String] = ["Fast", "Mid", "Slow"]
const PRINTER_LABELS: Array[String] = ["Lightest", "Lighter", "Normal", "Darker", "Darkest"]
## [constant Gen2Rules.MODES], in its order. Written out rather than capitalized
## from the names, which would say "Qol".
const RULE_MODES: Array[String] = ["Current", "Vanilla", "QoL"]
## What each mode answers, said once. [constant Gen2Rules.MODE_CURRENT]'s row
## counts the table rather than describing it, so a flag added later cannot leave
## this sentence wrong.
const RULE_MODE_TEXT: Dictionary = {
	Gen2Rules.MODE_CURRENT: "what this port ships",
	Gen2Rules.MODE_VANILLA: "every one of them reproduced, cartridge for cartridge",
	Gen2Rules.MODE_QOL: "every one of them corrected",
	Gen2Rules.MODE_CUSTOM: "your own picks",
}

const SECTIONS: Array[Dictionary] = [
	{"id": &"look", "label": "Appearance", "glyph": &"palette"},
	{"id": &"app", "label": "Application", "glyph": &"display"},
	{"id": &"controls", "label": "Controls", "glyph": &"pad"},
	{"id": &"rules", "label": "Gameplay", "glyph": &"sparkle"},
	{"id": &"game", "label": "In game", "glyph": &"text"},
	{"id": &"advanced", "label": "Advanced", "glyph": &"settings"},
]
const RAIL_WIDTH: float = 210.0
## What a strip across the top needs before its sections can be named.
const NAMED_STRIP_WIDTH: float = 720.0

var _theme: Gen2LauncherTheme = null
var _options: Gen2Options = null
var _saved: Label = null
## Where a modal opens. The launcher root rather than this page, so a sheet
## covers the bars as well and is not clipped by the settings scroll.
var _host: Control = null
## The Bugs row, whose note names the mode the flags actually describe. Rewritten
## rather than rebuilt, because the press came from it.
var _rules_row: Gen2LauncherUI.SettingRow = null
var _heading: Label = null
var _rail: BoxContainer = null
var _panes: Dictionary = {}
var _tabs: Dictionary = {}
var _current: StringName = &"look"
var _compact: bool = false
var _in_rows: bool = false
var _left_tab: int = -1


static func create(palette: Gen2LauncherTheme, host: Control = null) -> Gen2SettingsPage:
	var page := Gen2SettingsPage.new()
	page._theme = palette
	page._options = Gen2OptionsStore.current()
	page._host = host
	page._build()
	return page


func _build() -> void:
	add_theme_constant_override("separation", Gen2LauncherUI.GAP_LG)
	_rail = BoxContainer.new()
	_rail.add_theme_constant_override("separation", Gen2LauncherUI.GAP_XS)
	_rail.custom_minimum_size.x = RAIL_WIDTH
	add_child(_rail)

	var body: VBoxContainer = Gen2LauncherUI.column(Gen2LauncherUI.GAP_SM)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(body)
	_heading = Gen2LauncherUI.title(_theme, "")
	var indent := MarginContainer.new()
	indent.add_theme_constant_override(
		"margin_left", int(Gen2LauncherUI.SettingRow.PAD_X) + Gen2LauncherScroll.RING_INSET
	)
	indent.add_child(_heading)
	body.add_child(indent)
	_saved = Gen2LauncherUI.muted(_theme, "The options file could not be written.")
	_saved.add_theme_color_override("font_color", _theme.error)
	_saved.visible = false
	body.add_child(_saved)
	var scroll: Gen2LauncherScroll = Gen2LauncherScroll.create()
	body.add_child(scroll)
	var stack: VBoxContainer = Gen2LauncherUI.page_column(scroll)

	for section: Dictionary in SECTIONS:
		var id := StringName(section["id"])
		var pane: VBoxContainer = Gen2LauncherUI.column(0)
		pane.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pane.visible = false
		stack.add_child(pane)
		_panes[id] = pane
		var tab: Gen2LauncherButton = Gen2LauncherButton.create(
			_theme, String(section["label"]), Gen2LauncherButton.Variant.SEGMENT,
			StringName(section["glyph"])
		)
		tab.custom_minimum_size.y = Gen2LauncherUI.TOUCH_TARGET
		tab.pressed.connect(select_section.bind(id))
		tab.focus_exited.connect(func() -> void: _left_tab = Engine.get_process_frames())
		tab.focus_entered.connect(_on_tab_reached.bind(id))
		_rail.add_child(tab)
		_tabs[id] = tab

	_build_look(_panes[&"look"])
	_build_app(_panes[&"app"])
	_build_controls(_panes[&"controls"])
	_build_rules(_panes[&"rules"])
	_build_game(_panes[&"game"])
	_build_advanced(_panes[&"advanced"])
	for pane: StringName in _panes:
		(_panes[pane] as VBoxContainer).add_child(Gen2LauncherUI.bottom_safe_space())
	_apply_rail()
	select_section(_current)
	resized.connect(_apply_rail)


func _ready() -> void:
	get_viewport().gui_focus_changed.connect(_on_focus_changed)


func _exit_tree() -> void:
	if get_viewport().gui_focus_changed.is_connected(_on_focus_changed):
		get_viewport().gui_focus_changed.disconnect(_on_focus_changed)


## Out of the rows is a step back to the sections, and out of those to the shelf.
func hints() -> Array:
	if not _in_rows:
		return []
	return [{
		"action": &"ui_cancel", "label": "Sections",
		"run": func() -> void: (_tabs[_current] as Control).grab_focus(),
	}]


func _on_focus_changed(control: Control) -> void:
	if not is_visible_in_tree():
		return
	var inside: bool = (_panes[_current] as Control).is_ancestor_of(control) \
		and not PokeInputDevice.is_pointer(Gen2InputRuntime.instance().device())
	if inside != _in_rows:
		_in_rows = inside
		hints_changed.emit()


func focus_target() -> Control:
	return _tabs[_current]


## Moving along the rail turns the section. Coming back to it from the rows lands
## on the section they belong to, whichever tab was nearest.
func _on_tab_reached(id: StringName) -> void:
	# A press takes focus on its way to selecting; moving it would drop the press.
	if PokeInputDevice.is_pointer(Gen2InputRuntime.instance().device()):
		return
	if _left_tab == Engine.get_process_frames():
		select_section(id)
	elif id != _current:
		(_tabs[_current] as Control).grab_focus.call_deferred()


func select_section(id: StringName) -> void:
	if not _panes.has(id):
		return
	if id != _current:
		_scroll_to_top()
	_current = id
	_heading.text = _label_of(id)
	for key: StringName in _panes:
		(_panes[key] as Control).visible = key == id
		(_tabs[key] as Gen2LauncherButton).set_active(key == id)


func _scroll_to_top() -> void:
	var pane: ScrollContainer = Gen2FocusGuard.pane_of(_panes[_current])
	if pane != null:
		pane.scroll_vertical = 0


func current_section() -> StringName:
	return _current


func set_compact(compact: bool) -> void:
	if compact == _compact:
		return
	_compact = compact
	_apply_rail()


func _apply_rail() -> void:
	var named: bool = size.x >= NAMED_STRIP_WIDTH
	(_heading.get_parent() as Control).visible = not (_compact and named)
	vertical = _compact
	_rail.vertical = not _compact
	_rail.custom_minimum_size.x = 0.0 if _compact else RAIL_WIDTH
	# Stacked, the strip is worth its own height; beside the rows, the column.
	_rail.size_flags_vertical = Control.SIZE_SHRINK_BEGIN if _compact \
		else Control.SIZE_EXPAND_FILL
	for id: StringName in _tabs:
		var tab := _tabs[id] as Gen2LauncherButton
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL if _compact \
			else Control.SIZE_FILL
		tab.text = "" if _compact and not named else _label_of(id)
		tab.repaint()


func _label_of(id: StringName) -> String:
	for section: Dictionary in SECTIONS:
		if StringName(section["id"]) == id:
			return String(section["label"])
	return ""


func _build_look(pane: VBoxContainer) -> void:
	pane.add_child(Gen2LauncherUI.choice(
		_theme, &"palette", "Theme", ["Light", "Dark"],
		Gen2Options.UI_THEMES.find(_options.ui_theme),
		func(index: int) -> void:
			_options.ui_theme = Gen2Options.UI_THEMES[index]
			_persist()
			appearance_changed.emit(),
		_host
	))
	pane.add_child(Gen2LauncherUI.choice(
		_theme, &"pad", "Controller letters", _titles(PokeInputActions.PAD_LAYOUTS),
		maxi(PokeInputActions.PAD_LAYOUTS.find(_options.pad_layout), 0),
		func(index: int) -> void:
			_options.pad_layout = PokeInputActions.PAD_LAYOUTS[index]
			_persist()
			Gen2InputRuntime.instance().apply_options(_options),
		_host
	).with_note("Auto uses the letters printed on the pad you plug in."))


func _build_app(pane: VBoxContainer) -> void:
	pane.add_child(Gen2LauncherUI.group(_theme, "Sound"))
	pane.add_child(Gen2LauncherUI.level(
		_theme, &"volume", "Music volume", _options.music_volume, 0, Gen2Options.MAX_VOLUME,
		func(value: int) -> void:
			_options.music_volume = value
			_persist()
	))
	pane.add_child(Gen2LauncherUI.level(
		_theme, &"volume", "Sound volume", _options.sfx_volume, 0, Gen2Options.MAX_VOLUME,
		func(value: int) -> void:
			_options.sfx_volume = value
			_persist()
	))
	pane.add_child(Gen2LauncherUI.group(_theme, "Display"))
	pane.add_child(Gen2LauncherUI.choice(
		_theme, &"display", "Window", _titles(Gen2Options.VIDEO_MODES),
		maxi(Gen2Options.VIDEO_MODES.find(_options.video_mode), 0),
		func(index: int) -> void:
			_options.video_mode = Gen2Options.VIDEO_MODES[index]
			_persist(),
		_host
	))
	pane.add_child(Gen2LauncherUI.choice(
		_theme, &"display", "Screen", ["Framed", "Fill"], 1 if _options.screen_fill else 0,
		func(index: int) -> void:
			_options.screen_fill = index == 1
			_persist(),
		_host
	).with_note("Fill uses the whole window instead of black bars. Zoom with + and - while walking."))
	pane.add_child(Gen2LauncherUI.choice(
		_theme, &"display", "Scrolling", ["Hardware", "Smooth"],
		1 if _options.smooth_scroll else 0,
		func(index: int) -> void:
			_options.smooth_scroll = index == 1
			_persist(),
		_host
	).with_note("Smooth draws the frame between two steps. The game's timing stays the same."))
	pane.add_child(Gen2LauncherUI.choice(
		_theme, &"display", "Second screen", _titles(Gen2Options.SECOND_SCREENS),
		maxi(Gen2Options.SECOND_SCREENS.find(_options.second_screen), 0),
		func(index: int) -> void:
			_options.second_screen = Gen2Options.SECOND_SCREENS[index]
			_persist(),
		_host
	).with_note("Shows the map, team, pack and Pokédex on a lower panel or in a second window."))
	if _options.dev_cartridges:
		_add_dual_rows(pane)
	pane.add_child(Gen2LauncherUI.group(_theme, "Speed"))
	pane.add_child(Gen2LauncherUI.choice(
		_theme, &"speed", "Game speed", _titles(Gen2Options.GAME_SPEEDS),
		maxi(Gen2Options.GAME_SPEEDS.find(_options.game_speed), 0),
		func(index: int) -> void:
			_options.game_speed = Gen2Options.GAME_SPEEDS[index]
			_persist(),
		_host
	))
	var fps_labels: Array[String] = []
	for fps: int in Gen2Options.FPS_CHOICES:
		fps_labels.append("Display" if fps == 0 else str(fps))
	pane.add_child(Gen2LauncherUI.choice(
		_theme, &"speed", "Frame rate", fps_labels,
		maxi(Gen2Options.FPS_CHOICES.find(_options.max_fps), 0),
		func(index: int) -> void:
			_options.max_fps = Gen2Options.FPS_CHOICES[index]
			_persist(),
		_host
	).with_note("Display follows your screen and is the smoothest. A lower number saves battery."))


func _build_controls(pane: VBoxContainer) -> void:
	var section: Gen2ControlsSection = Gen2ControlsSection.create(
		_theme, _options, _host if _host != null else self
	)
	section.changed.connect(func() -> void:
		_persist()
		Gen2InputRuntime.instance().apply_options(_options)
	)
	section.arrange_requested.connect(_open_touch_layout)
	pane.add_child(section)


func _build_rules(pane: VBoxContainer) -> void:
	_rules_row = Gen2LauncherUI.choice(
		_theme, &"bug", "Bugs", RULE_MODES, maxi(Gen2Rules.MODES.find(_options.rules.mode), 0),
		func(index: int) -> void:
			_options.rules.set_mode(Gen2Rules.MODES[index])
			_refresh_rules()
			_persist(),
		_host
	)
	pane.add_child(_rules_row)
	pane.add_child(Gen2LauncherUI.link(
		_theme, "Choose bug by bug", "", _open_rules_sheet
	))
	_refresh_rules()
	## Vanilla, Hard and Nuzlocke are NOT here. A challenge decides what a run
	## did rather than how this machine plays it, and one that could be switched
	## off after a death would not be a challenge: it is chosen once, on the
	## save screen, when the game is created.
	pane.add_child(_footnote(
		"A game keeps the rules it was started with, so this is for your next new game. "
		+ "Hard and Nuzlocke are chosen when you start one."
	))


## A sentence about the whole section, under its rows.
func _footnote(text: String) -> Control:
	var holder := MarginContainer.new()
	holder.add_theme_constant_override("margin_left", int(Gen2LauncherUI.SettingRow.PAD_X))
	holder.add_theme_constant_override("margin_right", int(Gen2LauncherUI.SettingRow.PAD_X))
	holder.add_theme_constant_override("margin_top", Gen2LauncherUI.GAP_MD)
	holder.add_child(Gen2LauncherUI.muted(_theme, text))
	return holder


func _build_game(pane: VBoxContainer) -> void:
	pane.add_child(Gen2LauncherUI.choice(
		_theme, &"text", "Text speed", TEXT_SPEEDS, _options.text_speed,
		func(index: int) -> void:
			_options.text_speed = index
			_persist(),
		_host
	))
	pane.add_child(Gen2LauncherUI.switch(
		_theme, &"sparkle", "Battle scene", _options.battle_scene,
		func(on: bool) -> void:
			_options.battle_scene = on
			_persist()
	))
	pane.add_child(Gen2LauncherUI.choice(
		_theme, &"pad", "Battle style", ["Shift", "Set"], 1 if _options.battle_style_set else 0,
		func(index: int) -> void:
			_options.battle_style_set = index == 1
			_persist(),
		_host
	))
	pane.add_child(Gen2LauncherUI.choice(
		_theme, &"volume", "Sound", ["Mono", "Stereo"], 1 if _options.stereo else 0,
		func(index: int) -> void:
			_options.stereo = index == 1
			_persist(),
		_host
	))
	pane.add_child(Gen2LauncherUI.level(
		_theme, &"text", "Text frame", _options.textbox_frame, 0, Gen2Options.FRAME_COUNT - 1,
		func(value: int) -> void:
			_options.textbox_frame = value
			_persist(),
		func(value: int) -> String: return "Type %d" % (value + 1)
	))
	pane.add_child(Gen2LauncherUI.switch(
		_theme, &"text", "Menu account", _options.menu_account,
		func(on: bool) -> void:
			_options.menu_account = on
			_persist()
	))
	# The cartridge's own PRINT byte, kept because the block is kept whole.
	pane.add_child(Gen2LauncherUI.choice(
		_theme, &"display", "Print", PRINTER_LABELS, _options.printer_brightness,
		func(index: int) -> void:
			_options.printer_brightness = index
			_persist(),
		_host
	).with_note("The Game Boy Printer's darkness. Nothing here prints; the value is kept in your save."))


func _build_advanced(pane: VBoxContainer) -> void:
	pane.add_child(Gen2LauncherUI.switch(
		_theme, &"download", "Look for updates", _options.check_updates,
		func(on: bool) -> void:
			_options.check_updates = on
			_persist()
	).with_note("Asks GitHub for a newer version each time the launcher starts."))
	pane.add_child(Gen2LauncherUI.switch(
		_theme, &"bug", "Dev cartridges", _options.dev_cartridges,
		func(on: bool) -> void:
			_options.dev_cartridges = on
			_persist()
			cartridges_changed.emit()
	).with_note(
		"Adds the unfinished ones to the shelf: %s." % RomRegistry.titles_of(RomRegistry.dev_ids())
	))


## Test and screen seam: what the Bugs row says and what the sheet lists, from
## one place so the two cannot disagree. `mode` is what the flags describe rather
## than what was last pressed, which is `custom` once one has been moved.
func rules_snapshot() -> Dictionary:
	var rules: Gen2Rules = _options.rules
	var mode: StringName = rules.mode_of()
	var flags: Array = []
	var reproduced: int = 0
	for flag: StringName in Gen2Rules.FLAGS:
		var on: bool = rules.reproduces(flag)
		reproduced += 1 if on else 0
		var text: Dictionary = Gen2Rules.FLAG_TEXT.get(flag, {})
		flags.append({
			"flag": flag, "on": on,
			"title": String(text.get("title", "")),
			"detail": String(text.get("detail", "")),
		})
	return {
		"mode": mode,
		"summary": "%s: %s. %d of %d bugs reproduced." % [
			String(mode).capitalize(), String(RULE_MODE_TEXT.get(mode, "")),
			reproduced, flags.size(),
		],
		"flags": flags,
	}


func _refresh_rules() -> void:
	if _rules_row != null:
		_rules_row.with_note(String(rules_snapshot()["summary"]))


func _set_rule_flag(flag: StringName, reproduce_hardware: bool) -> void:
	_options.rules.set_flag(flag, reproduce_hardware)
	_refresh_rules()
	_persist()


## The bugs themselves, each with what the cartridge does and a switch. The
## model has carried per-flag overrides and a `custom` mode since it was written
## and nothing reached them, so a player could pick an end of the table and not
## see what was in it.
func _open_rules_sheet() -> void:
	var rules: Gen2Rules = _options.rules
	var sheet: Gen2LauncherSheet = Gen2LauncherSheet.create(_theme, "Bugs and glitches")
	sheet.body().add_child(Gen2LauncherUI.muted(
		_theme, "On reproduces the cartridge. Off is this port's corrected answer."
	))
	for row: Dictionary in rules_snapshot()["flags"] as Array:
		var flag := StringName(row["flag"])
		var entry: VBoxContainer = Gen2LauncherUI.column(2)
		sheet.body().add_child(entry)
		entry.add_child(Gen2LauncherUI.switch(
			_theme, &"bug", String(row["title"]), bool(row["on"]),
			func(on: bool) -> void: _set_rule_flag(flag, on)
		).with_note(String(row["detail"])))
	var reset: Gen2LauncherButton = Gen2LauncherButton.create(
		_theme, "Back to %s" % String(rules.mode).capitalize(),
		Gen2LauncherButton.Variant.QUIET
	)
	reset.pressed.connect(func() -> void:
		rules.clear_flags()
		_refresh_rules()
		_persist()
		sheet.close()
	)
	sheet.add_action(reset)
	sheet.open(_host if _host != null else self)


func _open_touch_layout() -> void:
	var sheet: Gen2TouchLayoutSheet = Gen2TouchLayoutSheet.create(_theme, _options)
	sheet.closed.connect(_persist)
	sheet.open(_host if _host != null else self)


func _add_dual_rows(pane: Control) -> void:
	pane.add_child(Gen2LauncherUI.choice(
		_theme, &"display", "DS screens", _titles(Gen2Options.DUAL_LAYOUTS),
		maxi(Gen2Options.DUAL_LAYOUTS.find(_options.dual_layout), 0),
		func(index: int) -> void:
			_options.dual_layout = Gen2Options.DUAL_LAYOUTS[index]
			_persist(),
		_host
	))
	pane.add_child(Gen2LauncherUI.choice(
		_theme, &"display", "DS 3D", _titles(Gen2Options.DUAL_DETAILS),
		maxi(Gen2Options.DUAL_DETAILS.find(_options.dual_detail), 0),
		func(index: int) -> void:
			_options.dual_detail = Gen2Options.DUAL_DETAILS[index]
			_persist(),
		_host
	).with_note("The console's own 256 by 192, or as fine as the window."))


func _titles(values: Array) -> Array[String]:
	var out: Array[String] = []
	for value: Variant in values:
		out.append(String(value).capitalize())
	return out


func _persist() -> void:
	Gen2GameRuntime.apply_display_options(_options)
	_saved.visible = not Gen2OptionsStore.save(_options)
