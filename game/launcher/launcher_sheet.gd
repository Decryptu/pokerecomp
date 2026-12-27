class_name Gen2LauncherSheet
extends Control

## A modal over the launcher in place of an OS dialog, which opens a second
## window mobile has no place for. A menu slides in from the right edge, or up
## from the bottom on a phone held upright; a [method question] stands in the
## middle. Only the body scrolls, so the title and the ways out never leave.

signal closed

enum Place { SIDE, BOTTOM, MIDDLE }

const SIDE_WIDTH: float = 420.0
const QUESTION_WIDTH: float = 440.0
const MARGIN: float = 20.0
const PAD: int = 22
## The most of an upright phone a sheet takes.
const BOTTOM_SHARE: float = 0.88

## Where the pad starts, when the first control is not the answer.
var first: Control = null

var _theme: Gen2LauncherTheme = null
var _asks: bool = false
var _body: VBoxContainer = null
var _actions: VBoxContainer = null
var _dismiss: Gen2LauncherHint = null
var _card: Gen2LauncherCard = null
var _scroll: Gen2LauncherScroll = null
var _column: VBoxContainer = null
## What had focus before the sheet opened, so closing puts it back rather than
## stranding a pad with nothing selected.
var _restore_focus: Control = null


static func create(palette: Gen2LauncherTheme, title: String) -> Gen2LauncherSheet:
	var sheet := Gen2LauncherSheet.new()
	sheet._theme = palette
	sheet._build(title)
	return sheet


## One thing to say yes or no to.
static func question(palette: Gen2LauncherTheme, title: String) -> Gen2LauncherSheet:
	var sheet := Gen2LauncherSheet.new()
	sheet._theme = palette
	sheet._asks = true
	sheet._build(title)
	return sheet


func _build(title: String) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.05, 0.62 if _theme.is_dark() else 0.42)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	dim.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
			close()
	)

	_card = Gen2LauncherCard.floating(_theme, Gen2LauncherTheme.RADIUS_LG, PAD, 34)
	_card.offset_transform_enabled = true
	_card.offset_transform_visual_only = true
	add_child(_card)
	_column = Gen2LauncherUI.column(Gen2LauncherUI.GAP_SM)
	_card.add_child(_column)

	var heading: Label = Gen2LauncherUI.title(_theme, title, 23)
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_column.add_child(_inset(heading))

	_scroll = Gen2LauncherScroll.create()
	_column.add_child(_scroll)
	_body = Gen2LauncherUI.column(Gen2LauncherUI.GAP_SM)
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.content().add_child(_body)

	# The body scrolls and so sits inside the pane's ring inset; the actions do
	# not, and would otherwise be that much wider than every row above them.
	_actions = Gen2LauncherUI.column(Gen2LauncherUI.GAP_SM)
	_column.add_child(_inset(_actions))

	_dismiss = Gen2LauncherHint.create(_theme, &"ui_cancel", "Cancel" if _asks else "Close")
	_dismiss.set_focusable(true)
	_dismiss.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dismiss.pressed.connect(close)
	_column.add_child(_inset(_dismiss))

	## A sheet is filled after it is built, so the fit is redone when the body
	## grows rather than only when it opens.
	add_to_group(Gen2FocusGuard.MODAL_GROUP)
	resized.connect(_fit)
	_card.minimum_size_changed.connect(_fit)
	_scroll.content().minimum_size_changed.connect(_fit)
	_fit()


func place() -> Place:
	if _asks:
		return Place.MIDDLE
	return Place.BOTTOM if size.x < Gen2LauncherShell.NAMED_TABS_WIDTH and size.y > size.x \
		else Place.SIDE


func _fit() -> void:
	if _card == null or _scroll == null or size == Vector2.ZERO:
		return
	var insets: Dictionary = Gen2LauncherUI.safe_area_insets(get_window())
	var where: Place = place()
	var width: float = size.x
	var tallest: float = size.y
	match where:
		Place.MIDDLE:
			width = minf(QUESTION_WIDTH, size.x - MARGIN * 2.0)
			tallest = size.y - MARGIN - float(insets["top"]) - float(insets["bottom"])
		Place.BOTTOM:
			tallest = size.y * BOTTOM_SHARE
		Place.SIDE:
			width = minf(SIDE_WIDTH + float(insets["right"]), size.x)
	_card.add_theme_stylebox_override("panel", _surface(where, insets))
	_card.custom_minimum_size.x = maxf(width, 0.0)
	var chrome: float = _card.get_combined_minimum_size().y - _scroll.custom_minimum_size.y
	_scroll.custom_minimum_size.y = maxf(
		minf(_scroll.content().get_combined_minimum_size().y, tallest - chrome), 0.0
	)
	var height: float = size.y if where == Place.SIDE \
		else minf(chrome + _scroll.custom_minimum_size.y, tallest)
	_card.size = Vector2(width, height)
	match where:
		Place.MIDDLE:
			_card.position = ((size - _card.size) * 0.5).round()
		Place.BOTTOM:
			_card.position = Vector2(0.0, size.y - height)
		Place.SIDE:
			_card.position = Vector2(size.x - width, 0.0)


func _surface(where: Place, insets: Dictionary) -> StyleBoxFlat:
	var pad: int = 14 if size.y < Gen2LauncherShell.PHONE_LANDSCAPE_HEIGHT else PAD
	var style: StyleBoxFlat = _theme.padded(
		_theme.floating(_theme.panel, Gen2LauncherTheme.RADIUS_LG, 34), pad
	)
	style.border_color = _theme.line
	match where:
		Place.MIDDLE:
			style.set_border_width_all(1)
		Place.BOTTOM:
			style.border_width_top = 1
			style.corner_radius_bottom_left = 0
			style.corner_radius_bottom_right = 0
			style.content_margin_bottom = float(pad) + float(insets["bottom"])
		Place.SIDE:
			style.set_corner_radius_all(0)
			style.border_width_left = 1
			style.content_margin_top = float(pad) + float(insets["top"])
			style.content_margin_bottom = maxf(float(pad) * 0.5, float(insets["bottom"]))
			style.content_margin_right = float(pad) + float(insets["right"])
	return style


func _inset(control: Control) -> MarginContainer:
	var holder := MarginContainer.new()
	for side: String in ["left", "right"]:
		holder.add_theme_constant_override("margin_" + side, Gen2LauncherScroll.RING_INSET)
	holder.add_child(control)
	return holder


func body() -> VBoxContainer:
	return _body


## A button that destroys something is never the one a pad starts on.
func add_action(button: Control) -> void:
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size.y = maxf(button.custom_minimum_size.y, Gen2LauncherUI.TOUCH_TARGET)
	_actions.add_child(button)
	var pressed := button as Gen2LauncherButton
	if pressed == null:
		return
	# Across a whole panel an icon sits at the edge and its word in the middle.
	pressed.set_glyph(&"")
	if pressed.variant == Gen2LauncherButton.Variant.DANGER:
		first = _dismiss


func open(host: Control) -> void:
	var viewport: Viewport = host.get_viewport()
	_restore_focus = viewport.gui_get_focus_owner() if viewport != null else null
	host.add_child(self)
	modulate.a = 0.0
	await get_tree().process_frame
	# The sheet is modal, so focus goes into it whatever the player is using: a
	# pad needs it to navigate and a keyboard needs it for the cancel below.
	var landing: Control = _first_focus()
	if landing != null:
		landing.grab_focus()
	var from := Vector2(0.0, 24.0)
	if place() == Place.SIDE:
		from = Vector2(90.0, 0.0)
	elif place() == Place.BOTTOM:
		from = Vector2(0.0, 140.0)
	var tween: Tween = create_tween()
	tween.set_parallel(true).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(self, "modulate:a", 1.0, 0.12)
	tween.tween_property(
		_card, "offset_transform_position", Vector2.ZERO, 0.22
	).from(from)


## Where an opened sheet puts the pad. A subclass with a better answer than the
## first control on the card overrides this.
func _first_focus() -> Control:
	return first if first != null else Gen2FocusGuard.first_focusable(_card)


func close() -> void:
	if _restore_focus != null and is_instance_valid(_restore_focus):
		_restore_focus.grab_focus()
	closed.emit()
	Gen2Screen.drop(self)


## Unhandled rather than [method Control._gui_input], which only ever reaches the
## focused control: the sheet itself never holds focus, so a cancel pressed on a
## button inside it would have gone nowhere.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		# Handled on the viewport: the hint bar listens for the same press.
		get_viewport().set_input_as_handled()
		close()
