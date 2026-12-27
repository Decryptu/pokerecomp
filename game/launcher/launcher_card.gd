class_name Gen2LauncherCard
extends PanelContainer

## A padded surface: the launcher's cards, wells and bars.
##
## Padding is the stylebox's own content margin, so the panel measures and sorts
## its child the way any [PanelContainer] does and there is no custom layout to
## go wrong.

## A tap on the card itself, for a row whose whole surface opens something.
signal activated()

var palette: Gen2LauncherTheme = null

var _pointer_down: bool = false
var _pointer_from: Vector2 = Vector2.ZERO


## A card a pad can stand on and press. What is inside takes a pointer only, since
## a ring cannot step from a card onto something it holds.
func make_focusable() -> void:
	focus_mode = Control.FOCUS_ALL
	for changed: Signal in [focus_entered, focus_exited, mouse_entered, mouse_exited]:
		changed.connect(queue_redraw)


func _draw() -> void:
	if focus_mode != Control.FOCUS_ALL:
		return
	if has_focus() or Rect2(Vector2.ZERO, size).has_point(get_local_mouse_position()):
		var style := get_theme_stylebox("panel") as StyleBoxFlat
		draw_style_box(palette.box(
			palette.with_alpha(palette.text, 0.07), style.corner_radius_top_left
		), Rect2(Vector2.ZERO, size))


func cancel_press() -> void:
	_pointer_down = false


func _gui_input(event: InputEvent) -> void:
	if focus_mode == Control.FOCUS_ALL and event.is_action_pressed("ui_accept"):
		accept_event()
		Gen2LauncherAudio.play(&"click")
		activated.emit()
		return
	if not activated.has_connections() or event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventMouseMotion or event is InputEventScreenDrag:
		if event.position.distance_to(_pointer_from) >= Gen2LauncherScroll.TOUCH_DEADZONE:
			cancel_press()
		return
	if event is InputEventMouseButton and event.button_index != MOUSE_BUTTON_LEFT:
		return
	if not (event is InputEventMouseButton or event is InputEventScreenTouch):
		return
	if event.pressed:
		_pointer_down = true
		_pointer_from = event.position
	else:
		var tapped: bool = _pointer_down and Rect2(Vector2.ZERO, size).has_point(event.position)
		cancel_press()
		if tapped and not (event is InputEventScreenTouch and event.canceled):
			activated.emit()


## A card printed on the page: filled, with a hairline, and no shadow to be cut
## off by whatever scrolls it.
static func create(
	skin: Gen2LauncherTheme,
	radius: float = Gen2LauncherTheme.RADIUS_MD,
	padding: int = 20,
	padding_y: int = -1,
) -> Gen2LauncherCard:
	return _made(skin, skin.padded(skin.box(skin.panel, radius, skin.line), padding, padding_y))


## A step back from the page: the track a segmented control sits in, or a strip
## of read-only detail.
static func well(
	skin: Gen2LauncherTheme,
	radius: float = Gen2LauncherTheme.RADIUS_MD,
	padding: int = 16,
	padding_y: int = -1,
) -> Gen2LauncherCard:
	return _made(skin, skin.padded(skin.box(skin.surface_alt, radius), padding, padding_y))


## The current choice in a list of cards: an accent hairline and a wash of it,
## rather than a fill that would fight the text inside.
static func selected(
	skin: Gen2LauncherTheme,
	radius: float = Gen2LauncherTheme.RADIUS_MD,
	padding: int = 20,
) -> Gen2LauncherCard:
	var style: StyleBoxFlat = skin.box(skin.accent_wash(0.10), radius, skin.accent, 2)
	return _made(skin, skin.padded(style, padding))


## A solid object laid on the page: filled in [member Gen2LauncherTheme.surface],
## which is the opposite side of the page from everything under it. Whatever goes
## inside is written in [member Gen2LauncherTheme.on_surface].
static func chip(
	skin: Gen2LauncherTheme,
	radius: float = Gen2LauncherTheme.RADIUS_MD,
	padding: int = 16,
	spread: int = 20,
) -> Gen2LauncherCard:
	return _made(skin, skin.padded(skin.floating(skin.surface, radius, spread), padding))


## A surface that genuinely floats: sheets, toasts and the hint bar. Never put
## one inside a container that clips, because the shadow is drawn outside it.
static func floating(
	skin: Gen2LauncherTheme,
	radius: float = Gen2LauncherTheme.RADIUS_LG,
	padding: int = 20,
	spread: int = 26,
) -> Gen2LauncherCard:
	return _made(skin, skin.padded(skin.floating(skin.panel, radius, spread), padding))


static func _made(skin: Gen2LauncherTheme, style: StyleBoxFlat) -> Gen2LauncherCard:
	var card := Gen2LauncherCard.new()
	card.palette = skin
	card.add_theme_stylebox_override("panel", style)
	return card
