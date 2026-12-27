class_name Gen2FocusCursor
extends CanvasLayer

## The one cursor a launcher screen has: a ring that glides to whatever a
## keyboard or a pad is on. Drawn over every pane and sheet rather than by each
## control, so it is never cut off and never drawn twice, and it is away while a
## pointer or a finger is in use.

const LAYER: int = 60
const GLIDE_SECONDS: float = 0.13
const WIDTH: int = 3
const GROUP: StringName = &"gen2_focus_cursor"
## Metadata on a control that shows being reached its own way.
const OWN_MARK: StringName = &"focus_own_mark"

var _palette: Gen2LauncherTheme = null
var _pen: Control = null
var _target: Control = null
var _from := Rect2()
var _from_radius: float = 0.0
var _shown := Rect2()
var _radius: float = 0.0
var _glide: float = 1.0


func _ready() -> void:
	layer = LAYER
	add_to_group(GROUP)
	_palette = Gen2LauncherTheme.active()
	_pen = Control.new()
	_pen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pen.draw.connect(_draw_ring)
	add_child(_pen)


## The control the ring is on, or null while there is nothing to mark.
func target() -> Control:
	return _target


func _process(delta: float) -> void:
	var wanted: Control = _wanted()
	if wanted != _target:
		_glide = 0.0 if _target != null and wanted != null else 1.0
		_from = _shown
		_from_radius = _radius
		_target = wanted
	_pen.visible = _target != null
	if _target == null:
		return
	_glide = minf(_glide + delta / GLIDE_SECONDS, 1.0)
	var eased: float = 1.0 - pow(1.0 - _glide, 3.0)
	var there: Rect2 = _visible_rect(_target)
	_shown = Rect2(
		_from.position.lerp(there.position, eased), _from.size.lerp(there.size, eased)
	) if _glide < 1.0 else there
	_radius = lerpf(_from_radius, _radius_of(_target), eased)
	_pen.queue_redraw()


func _wanted() -> Control:
	if get_tree().get_first_node_in_group(GROUP) != self:
		return null
	if PokeInputDevice.is_pointer(Gen2InputRuntime.instance().device()):
		return null
	var focused: Control = get_viewport().gui_get_focus_owner()
	if focused == null or not focused.is_visible_in_tree() or focused.has_meta(OWN_MARK):
		return null
	return focused


## The control, cut to the panes it scrolls in.
static func _visible_rect(control: Control) -> Rect2:
	var rect: Rect2 = control.get_global_rect()
	var walk: Control = control.get_parent_control()
	while walk != null:
		if walk is ScrollContainer:
			rect = rect.intersection(walk.get_global_rect())
		walk = walk.get_parent_control()
	return rect


static func _radius_of(control: Control) -> float:
	if control is Gen2LauncherToggle:
		return control.size.y * 0.5
	var kind: StringName = &"panel" if control is PanelContainer else &"normal"
	var style: StyleBoxFlat = null
	if control.has_theme_stylebox_override(kind):
		style = control.get_theme_stylebox(kind) as StyleBoxFlat
	var radius: float = float(style.corner_radius_top_left) if style != null \
		else Gen2LauncherTheme.RADIUS_SM
	return minf(radius, minf(control.size.x, control.size.y) * 0.5)


func _draw_ring() -> void:
	if _shown.size.x <= 0.0 or _shown.size.y <= 0.0:
		return
	var ring: StyleBoxFlat = _palette.focus_ring(_radius, WIDTH)
	ring.draw_center = false
	_pen.draw_style_box(ring, _shown)
