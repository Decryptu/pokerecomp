class_name Gen4Display
extends Control

## The Nintendo DS' two screens in a window of any shape, each at a whole multiple of its 256 by
## 192 pixels. A page's 3D scene is rendered behind its top screen's flat picture.

enum Layout { AUTO, STACKED, SIDE_BY_SIDE, LARGE_TOP }
const NATIVE := Vector2i(256, 192)
const FINEST: int = 4 ## Times the hardware's pixels 3D is ever rendered at.
const MARK_RADIUS: float = 5.0

var layout: Layout = Layout.AUTO:
	set(value):
		if layout != value:
			layout = value
			_size_screens()
var sharp: bool = false: ## 3D is rendered as finely as the window shows it, not at the hardware's size.
	set(value):
		if sharp != value:
			sharp = value
			_size_screens()
var alone: bool = false: ## The bottom screen is shown on a panel of its own.
	set(value):
		if alone != value:
			alone = value
			_size_screens()
var pen_mark := Vector2i(-1, -1) ## Where a pen without a hand is shown on the bottom screen.
var _screens: Array[SubViewport] = []
var _page: Gen4Page
var _swapped: bool = false


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for name_of: String in ["Top", "Bottom"]:
		var screen := SubViewport.new()
		screen.name = name_of
		screen.own_world_3d = true
		screen.handle_input_locally = false
		screen.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
		screen.render_target_update_mode = SubViewport.UPDATE_DISABLED
		screen.size = NATIVE
		add_child(screen)
		_screens.append(screen)


func _ready() -> void:
	resized.connect(_size_screens)
	_size_screens()


func _size_screens() -> void: ## A viewport has no canvas to scale before it is in the tree.
	if not is_node_ready():
		return
	var areas: Array[Rect2] = fit(size, layout, alone)
	for index: int in 2:
		var detail: int = clampi(int(areas[index].size.x) / NATIVE.x, 1, FINEST) if sharp else 1
		_screens[index].size = NATIVE * detail
		_screens[index].canvas_transform = Transform2D.IDENTITY.scaled(Vector2.ONE * detail)
	queue_redraw()


func show_page(page: Gen4Page) -> void: ## Null for blank screens.
	if page == _page:
		return
	_page = page
	_attach()


func _attach() -> void:
	for screen: SubViewport in _screens:
		for child: Node in screen.get_children():
			screen.remove_child(child)
	if _page != null:
		_swapped = _page.swapped
		for index: int in 2:
			var screen: SubViewport = _screens[index ^ int(_swapped)]
			if _page.scenes[index] != null:
				screen.add_child(_page.scenes[index])
			screen.add_child(_page.bottom if index == 1 else _page.top)


func refresh() -> void: ## After a step: both screens are drawn once more, and not again until the next.
	if _page != null:
		if _swapped != _page.swapped:
			_attach()
		_page.top.flush()
		_page.bottom.flush()
	for screen: SubViewport in _screens:
		screen.render_target_update_mode = SubViewport.UPDATE_ONCE
	queue_redraw()


func screen(index: int) -> SubViewport: ## 0 for the top one.
	return _screens[index]


static func fit(area: Vector2, wanted: Layout, only_top: bool = false) -> Array[Rect2]: ## Where the top and the bottom screen land in [param area].
	var native := Vector2(NATIVE)
	if only_top:
		return [_centred(native * _whole(minf(area.x / native.x, area.y / native.y)), area), Rect2()]
	var stacked: float = _whole(minf(area.x / native.x, area.y / native.y / 2.0))
	var beside: float = _whole(minf(area.x / native.x / 2.0, area.y / native.y))
	if wanted == Layout.STACKED or wanted == Layout.AUTO and stacked >= beside:
		var first: Rect2 = _centred(native * Vector2(1, 2) * stacked, area)
		first.size.y *= 0.5
		return [first, Rect2(first.position + Vector2(0, first.size.y), first.size)]
	if wanted == Layout.LARGE_TOP:
		var large: float = _whole(minf((area.x - native.x * maxf(beside * 0.5, 1.0)) / native.x, area.y / native.y))
		var small: float = _whole((area.x - native.x * large) / native.x)
		if small >= 1.0:
			var whole: Rect2 = _centred(Vector2(native.x * (large + small), native.y * large), area)
			return [Rect2(whole.position, native * large), Rect2(whole.position + Vector2(native.x * large, native.y * (large - small)), native * small)]
	var pair: Rect2 = _centred(native * Vector2(2, 1) * beside, area)
	pair.size.x *= 0.5
	return [pair, Rect2(pair.position + Vector2(pair.size.x, 0), pair.size)]


static func _whole(ratio: float) -> float:
	return floorf(ratio) if ratio >= 1.0 else maxf(ratio, 0.0)


static func _centred(drawn: Vector2, area: Vector2) -> Rect2:
	return Rect2(((area - drawn) * 0.5).floor(), drawn)


func pen_at(point: Vector2) -> Vector2i: ## A point of the window on the bottom screen, or [constant Gen4Pad.NO_TOUCH].
	var area: Rect2 = fit(size, layout, alone)[1]
	var local: Vector2 = get_global_transform_with_canvas().affine_inverse() * point
	return Vector2i((local - area.position) * Vector2(NATIVE) / area.size) if area.has_area() and area.has_point(local) else Gen4Pad.NO_TOUCH


func _draw() -> void:
	var areas: Array[Rect2] = fit(size, layout, alone)
	for index: int in 2:
		if areas[index].has_area():
			draw_texture_rect(_screens[index].get_texture(), areas[index], false)
	if pen_mark.x >= 0 and areas[1].has_area():
		var scale_of: float = areas[1].size.x / NATIVE.x
		var middle: Vector2 = areas[1].position + (Vector2(pen_mark) + Vector2(0.5, 0.5)) * scale_of
		draw_arc(middle, MARK_RADIUS * scale_of, 0.0, TAU, 24, Color.BLACK, 3.0 * scale_of)
		draw_arc(middle, MARK_RADIUS * scale_of, 0.0, TAU, 24, Color.WHITE, scale_of)
