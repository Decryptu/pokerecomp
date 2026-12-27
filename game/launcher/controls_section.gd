class_name Gen2ControlsSection
extends VBoxContainer

## The controls card in the launcher's settings: the eight bindings and the
## on-screen controller. Every change is written straight to the options file
## and installed in the live [InputMap]; there is no state worth an apply button.

## Emitted after a change that the page has to write.
signal changed()
## Emitted when the layout editor should be opened, since a full-screen modal is
## the launcher's to place rather than a card's.
signal arrange_requested()

var _theme: Gen2LauncherTheme = null
var _options: Gen2Options = null
var _host: Control = null
## A button, or a mod action's name, to the row that names its bindings.
var _rows: Dictionary = {}


static func create(
	palette: Gen2LauncherTheme, options: Gen2Options, host: Control
) -> Gen2ControlsSection:
	var section := Gen2ControlsSection.new()
	section._theme = palette
	section._options = options
	section._host = host
	section._build()
	return section


func _build() -> void:
	add_theme_constant_override("separation", 0)
	add_child(Gen2LauncherUI.group(_theme, "Buttons"))
	for button: int in _options.offered_buttons():
		_rows[button] = Gen2LauncherUI.link(
			_theme, PokeButton.label(button), "", _open_editor.bind(button)
		)
		add_child(_rows[button])
		_refresh_row(button)
	_build_mod_actions()

	add_child(Gen2LauncherUI.group(_theme, "Touchscreen"))
	add_child(Gen2LauncherUI.choice(
		_theme, &"touch", "On-screen buttons", ["Automatic", "Always", "Never"],
		maxi(Gen2Options.TOUCH_MODES.find(_options.touch_mode), 0),
		func(index: int) -> void:
			_options.touch_mode = Gen2Options.TOUCH_MODES[index]
			changed.emit(),
		_host
	).with_note("Tap the game three times quickly to bring them back."))
	add_child(Gen2LauncherUI.link(
		_theme, "Arrange on-screen buttons", "", func() -> void: arrange_requested.emit()
	))
	add_child(Gen2LauncherUI.link(_theme, "Reset all controls", "", _confirm_reset))


func _build_mod_actions() -> void:
	var actions: Array = Gen2ModHost.instance().actions()
	if actions.is_empty():
		return
	add_child(Gen2LauncherUI.group(_theme, "Added by mods"))
	for action: Dictionary in actions:
		var action_name: StringName = action["name"]
		_rows[action_name] = Gen2LauncherUI.link(
			_theme, String(action["label"]), "", _open_mod_editor.bind(action)
		)
		add_child(_rows[action_name])
		_refresh_mod_row(action_name)
	add_child(Gen2LauncherUI.switch(
		_theme, &"touch", "Mod buttons on screen", _options.touch_layout.mod_buttons_shown,
		func(on: bool) -> void:
			_options.touch_layout.mod_buttons_shown = on
			changed.emit()
	))


## What is actually bound, which is the mod's own default until the player
## overrides it. Reading only the override would say "Unbound" for every mod
## control nobody has touched.
func _refresh_mod_row(action_name: StringName) -> void:
	if _rows.has(action_name):
		(_rows[action_name] as Gen2LauncherUI.SettingRow).set_value_text(
			describe(_mod_bindings(action_name))
		)


func _mod_bindings(action_name: StringName) -> Array:
	if _options.mod_controls.has(String(action_name)):
		return _options.mod_controls[String(action_name)]
	for action: Dictionary in Gen2ModHost.instance().actions():
		if StringName(action["name"]) == action_name:
			return action["default"]
	return []


func _open_mod_editor(action: Dictionary) -> void:
	var action_name: StringName = action["name"]
	var sheet: Gen2BindingSheet = Gen2BindingSheet.for_mod_action(
		_theme, _options, action_name, String(action["label"])
	)
	sheet.bindings_changed.connect(func() -> void:
		_refresh_mod_row(action_name)
		changed.emit()
	)
	sheet.open(_host)


func _refresh_row(button: int) -> void:
	if _rows.has(button):
		(_rows[button] as Gen2LauncherUI.SettingRow).set_value_text(
			describe(_options.controls.get(button, []))
		)


## What one button's bindings read as, keyboard first. Static so a test can
## check the wording without building a page.
static func describe(bindings: Array) -> String:
	var keys: Array[String] = []
	var pads: Array[String] = []
	for binding: Dictionary in bindings:
		var text: String = PokeInputActions.describe(binding)
		if PokeInputActions.device_of(binding) == PokeInputActions.DEVICE_KEYBOARD:
			keys.append(text)
		else:
			pads.append(text)
	var parts: Array[String] = []
	if not keys.is_empty():
		parts.append(", ".join(keys))
	if not pads.is_empty():
		parts.append("Pad: %s" % ", ".join(pads))
	return "   ".join(parts) if not parts.is_empty() else "Unbound"


func _open_editor(button: int) -> void:
	var sheet: Gen2BindingSheet = Gen2BindingSheet.for_button(_theme, _options, button)
	sheet.bindings_changed.connect(func() -> void:
		_refresh_row(button)
		changed.emit()
	)
	sheet.open(_host)


func _confirm_reset() -> void:
	var sheet: Gen2LauncherSheet = Gen2LauncherSheet.question(_theme, "Reset all controls?")
	sheet.body().add_child(Gen2LauncherUI.muted(
		_theme, "Every key, pad button and on-screen button goes back to where it started."
	))
	var reset: Gen2LauncherButton = Gen2LauncherButton.create(
		_theme, "Reset", Gen2LauncherButton.Variant.DANGER
	)
	reset.pressed.connect(func() -> void:
		_reset()
		sheet.close()
	)
	sheet.add_action(reset)
	sheet.open(_host)


func _reset() -> void:
	_options.controls = PokeInputActions.defaults()
	# A mod's own bindings go back to what it declared, which is what an empty
	# override means: the install falls through to the registered default.
	_options.mod_controls = {}
	_options.touch_layout = PokeTouchLayout.new()
	for button: int in _options.offered_buttons():
		_refresh_row(button)
	for action: Dictionary in Gen2ModHost.instance().actions():
		_refresh_mod_row(action["name"])
	changed.emit()
