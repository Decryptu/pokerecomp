class_name Gen2LauncherButton
extends Button

## Every button the launcher draws, in the weights it uses. Godot lays out a
## button's own icon and label, so the glyph is handed over as a texture rather
## than parked by hand; what this adds is the palette, the press sound and a
## hover that lifts the tabs.

enum Variant {
	## The one action a screen is about: a filled accent pill.
	PRIMARY,
	## A plate a step up from the page.
	NEUTRAL,
	## Bare until it is reached.
	QUIET,
	## Quiet, but standing on the toast's chip rather than on the page. The
	## page's own muted ink is all but invisible against a surface that is the
	## opposite side of the page from it.
	ON_CHIP,
	## Destructive, tinted with the error colour.
	DANGER,
	## One choice inside a segmented track.
	SEGMENT,
	## One page in the top tab strip: a pill carrying a glyph, and its name too
	## where the row is wide enough.
	TAB,
	## One line of a menu: as wide as its panel, its words against the left edge.
	ROW,
	## The line of a menu that destroys something.
	ROW_DANGER,
}

const ICON_SIDE: float = 23.0
## The pill a tab is drawn in, and the square it shrinks to with no room for its
## name. [constant Gen2LauncherUI.TOUCH_TARGET]: it is pressed while walking.
const TAB_HEIGHT: float = 48.0

var variant: Variant = Variant.NEUTRAL
## Played on press. A cartridge action overrides it with its own clip.
var sound: StringName = &"click"

var _theme: Gen2LauncherTheme = null
var _glyph: StringName = &""
## Whether this is the current choice in its group. Kept here rather than on
## [member BaseButton.button_pressed], which only means anything to a toggle.
var _active: bool = false
## Whether a pointer is over the button or a pad is on it. The icon is a raster
## rather than a themed colour, so reaching a button has to repaint rather than
## swap a stylebox.
var _lit: bool = false
var _side: float = TAB_HEIGHT


static func create(
	palette: Gen2LauncherTheme,
	label: String,
	kind: Variant = Variant.NEUTRAL,
	glyph: StringName = &"",
) -> Gen2LauncherButton:
	var button := Gen2LauncherButton.new()
	button._theme = palette
	button.variant = kind
	button.text = label
	button._glyph = glyph
	button.custom_minimum_size = Vector2(0, 52.0 if button._is_row() else 44.0)
	button.repaint()
	return button


static func icon_only(
	palette: Gen2LauncherTheme,
	glyph: StringName,
	kind: Variant = Variant.QUIET,
	side: float = 44.0,
) -> Gen2LauncherButton:
	var button: Gen2LauncherButton = create(palette, "", kind, glyph)
	button.set_side(side)
	return button


## Resizes a round or square icon button, keeping it circular. A [BoxContainer]
## stretches its children across the row, so without the shrink a disc beside a
## taller button is drawn as an ellipse.
func set_side(side: float) -> void:
	_side = side
	custom_minimum_size = Vector2(side, side)
	size = Vector2(side, side)
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	repaint()


static func tab(
	palette: Gen2LauncherTheme, glyph: StringName, label: String
) -> Gen2LauncherButton:
	var button: Gen2LauncherButton = create(palette, label, Variant.TAB, glyph)
	button.custom_minimum_size = Vector2(0, TAB_HEIGHT)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return button


## Drops or restores a tab's words. The glyph stays either way.
func set_labelled(labelled: bool, label: String) -> void:
	text = label if labelled else ""
	custom_minimum_size = Vector2(0.0 if labelled else TAB_HEIGHT, TAB_HEIGHT)
	repaint()


func _init() -> void:
	focus_mode = Control.FOCUS_ALL
	add_theme_font_size_override("font_size", Gen2LauncherTheme.FONT_BODY)
	add_theme_constant_override("h_separation", 9)
	add_theme_constant_override("icon_max_width", int(ICON_SIDE))
	mouse_entered.connect(_on_hover.bind(true))
	mouse_exited.connect(_on_hover.bind(false))
	focus_entered.connect(_on_hover.bind(true))
	focus_exited.connect(_on_hover.bind(false))
	pressed.connect(func() -> void: Gen2LauncherAudio.play(sound))
	offset_transform_enabled = true
	offset_transform_visual_only = true
	offset_transform_pivot_ratio = Vector2(0.5, 0.5)
	button_down.connect(_squeeze.bind(true))
	button_up.connect(_squeeze.bind(false))


func set_glyph(glyph: StringName) -> void:
	_glyph = glyph
	repaint()


func is_active() -> bool:
	return _active


## Marks the button as the current choice in its group.
func set_active(active: bool) -> void:
	_active = active
	repaint()


func _is_row() -> bool:
	return variant == Variant.ROW or variant == Variant.ROW_DANGER


func _paint() -> Dictionary:
	# Hovered, focused and current look the same on purpose: a pad moving onto a
	# control has to read exactly as a pointer resting on it.
	var reached: bool = _lit or _active
	var tint: Color = _theme.text
	var ink: Color = _theme.text
	var idle: float = 0.0
	var lit: float = 0.10
	match variant:
		Variant.PRIMARY:
			tint = _theme.accent.lightened(0.10) if _lit else _theme.accent
			ink = _theme.on_accent
			idle = 1.0
			lit = 1.0
		Variant.NEUTRAL:
			idle = 0.09
			lit = 0.17
		Variant.QUIET, Variant.SEGMENT:
			lit = 0.12 if _active else 0.08
			ink = _theme.text if reached else _theme.muted
		Variant.ON_CHIP:
			tint = _theme.on_surface
			lit = 0.16
			ink = _theme.with_alpha(tint, 1.0 if reached else 0.7)
		Variant.DANGER:
			tint = _theme.error
			ink = tint
			idle = 0.14
			lit = 0.26
		Variant.TAB:
			return _tab_paint()
		Variant.ROW_DANGER:
			ink = _theme.error
	return {
		"fill": _theme.with_alpha(tint, lit if reached else idle), "ink": ink,
		"pad_x": _pad_x(), "pad_y": 8,
	}


## The strip draws the plate behind the current tab, so a tab fills only for a
## pointer resting on another one.
func _tab_paint() -> Dictionary:
	var resting: Color = _theme.text if _lit else _theme.muted
	return {
		"fill": _theme.with_alpha(_theme.text, 0.10 if _lit and not _active else 0.0),
		"ink": _theme.on_surface if _active else resting, "pad_x": _pad_x(), "pad_y": 8,
	}


func _pad_x() -> int:
	if text.is_empty():
		return 10 if variant == Variant.TAB else 0
	return 16 if _is_row() or variant == Variant.SEGMENT else 20


func repaint() -> void:
	if _theme == null:
		return
	var radius: float = _radius()
	var paint: Dictionary = _paint()
	var fill: Color = paint["fill"]
	var ink: Color = paint["ink"]
	var pad_x: int = paint["pad_x"]
	var pad_y: int = paint["pad_y"]
	var icon_side: float = ICON_SIDE

	_style("normal", fill, radius, pad_x, pad_y)
	_style("hover", fill, radius, pad_x, pad_y)
	_style("pressed", _pressed_fill(fill), radius, pad_x, pad_y)
	_style("disabled", _theme.with_alpha(fill, fill.a * 0.4), radius, pad_x, pad_y)
	# [Gen2FocusCursor] marks the control a pad is on.
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())

	for state: String in ["font_color", "font_hover_color", "font_pressed_color",
			"font_focus_color"]:
		add_theme_color_override(state, ink)
	add_theme_color_override("font_disabled_color", _theme.faint)
	add_theme_constant_override("icon_max_width", int(icon_side))
	icon = null if _glyph.is_empty() else PokeLauncherIcon.raster(
		_glyph, icon_side, _theme.faint if disabled else ink
	)
	# Godot gives the icon the left slot and the label the rest of the width, so
	# a button with no label leaves its icon hard against the left edge. Centring
	# the icon and dropping the separation is what puts it in the middle.
	icon_alignment = (
		HORIZONTAL_ALIGNMENT_LEFT if not text.is_empty() else HORIZONTAL_ALIGNMENT_CENTER
	)
	add_theme_constant_override("h_separation", (14 if _is_row() else 9) if not text.is_empty() else 0)
	if _is_row() or variant == Variant.SEGMENT:
		alignment = HORIZONTAL_ALIGNMENT_LEFT if not text.is_empty() else HORIZONTAL_ALIGNMENT_CENTER


func set_disabled_state(off: bool) -> void:
	disabled = off
	repaint()


func _radius() -> float:
	return Gen2LauncherTheme.RADIUS_PILL if variant == Variant.TAB else Gen2LauncherTheme.RADIUS_SM


func _style(
	state: String, fill: Color, radius: float, pad_x: int, pad_y: int
) -> void:
	add_theme_stylebox_override(
		state, _theme.padded(_theme.box(fill, radius), pad_x, pad_y)
	)


func _pressed_fill(colour: Color) -> Color:
	if colour.a <= 0.0:
		return _theme.with_alpha(_theme.text, 0.14)
	return colour.darkened(0.12) if colour.a >= 1.0 else Color(colour, minf(colour.a * 1.5, 1.0))


## A press is felt under a thumb that covers the button it is on.
func _squeeze(down: bool) -> void:
	if not is_inside_tree() or (down and disabled):
		return
	var tween: Tween = create_tween()
	tween.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(
		self, "offset_transform_scale", Vector2.ONE * (0.96 if down else 1.0), 0.07 if down else 0.16
	)


func _on_hover(entered: bool) -> void:
	if disabled:
		return
	# Focus and the pointer both count as reached, so a button the mouse has left
	# stays lit while a pad is still on it.
	var reached: bool = entered or has_focus() or is_hovered()
	if reached == _lit:
		return
	_lit = reached
	repaint()
	if entered:
		Gen2LauncherAudio.play(&"hover")
