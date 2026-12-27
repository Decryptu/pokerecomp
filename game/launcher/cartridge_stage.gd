class_name Gen2CartridgeStage
extends Control

## The shelf: a wrapping carousel with the selected cartridge in the middle at
## full size. Placement runs off one continuous [member _scroll], so a step
## slides and the cartridge crossing the row goes off the edge. Children are
## placed by hand because a container would fight the animations for
## [member Control.position].

signal selection_changed(game_id: StringName)
signal insert_requested(game_id: StringName)
signal play_requested(game_id: StringName)

const SIDE: float = 0.6  ## How big a cartridge beside the selection is, as a fraction of it.
## The space between two cartridges, as a fraction of the selected one's width.
const GAP: float = 0.18
## The narrowest the selected cartridge gets, as a fraction of the stage, once
## the whole row no longer fits.
const NARROW_SHARE: float = 0.62
## The width a selected cartridge has to keep for the row to be worth fitting.
const COMFORT: float = 200.0
const MAX_HEIGHT: float = 470.0
const MIN_HEIGHT: float = 130.0
## What a slot past the first is worth of the first, everything out there being
## [constant SIDE] big.
const FURTHER: float = 0.76
const VANISH: float = 2.6  ## Where a cartridge has faded out completely, in slots.
const SLIDE_SECONDS: float = 0.30
const TAP: float = 8.0  ## How far a pointer may move while pressed and still count as a click.

## How far ahead a flick is read, and how long a finger has to have been moving
## for its speed to mean anything.
const FLICK_SECONDS: float = 0.16
const FLICK_LEAST_MSEC: int = 24
const FLICK_REST_MSEC: int = 80
const FLICK_SLOTS: float = 3.0
## A trackpad sends a wheel notch per frame.
const WHEEL_MSEC: int = 110
const LIFT: float = 7.0
const BOB: float = 3.5

var selected: int = 0

var _theme: Gen2LauncherTheme = null
var _cartridges: Array[Gen2Cartridge] = []
var _order: Array[StringName] = []
var _tween: Tween = null
## Whether a pointer has hold of the row, and what it took hold of: the position
## the row was at and where on the stage it was grabbed.
var _grabbed: bool = false
var _grab_scroll: float = 0.0
var _grab_x: float = 0.0
## How far the pointer has moved since it took hold, which is what separates a
## click from a drag.
var _travel: float = 0.0
## One slot in pixels, worked out with the layout and read back by the drag.
var _stride: float = 1.0
var _hero := Vector2.ZERO
var _speed: float = 0.0
var _grab_msec: int = 0
var _moved_msec: int = 0
var _wheel_msec: int = 0
var _clock: float = 0.0
var _raise: float = 0.0
var _press: float = 0.0
## Which way the row was last sent, so the arrow that sent it answers.
var _nudge: float = 0.0
## The carousel position in slots. Equal to [member selected] at rest and driven
## between the two while a step animates.
var _scroll: float = 0.0:
	set(value):
		_scroll = value
		_place_all()


## [param opening] is where the row starts, an id it does not hold being the
## first. It opens there rather than sliding: a step is the player's own.
static func create(
	palette: Gen2LauncherTheme, order: Array[StringName], opening: StringName = &""
) -> Gen2CartridgeStage:
	var stage := Gen2CartridgeStage.new()
	stage._theme = palette
	stage._order = order
	stage._build()
	stage.selected = maxi(order.find(opening), 0)
	stage._scroll = float(stage.selected)
	return stage


func _build() -> void:
	clip_contents = false
	focus_mode = Control.FOCUS_ALL
	set_meta(Gen2FocusCursor.OWN_MARK, true)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	custom_minimum_size = Vector2(0, MIN_HEIGHT)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	resized.connect(_place_all)
	mouse_exited.connect(func() -> void: _hover(-1))
	for index: int in _order.size():
		var cartridge_node: Gen2Cartridge = Gen2Cartridge.create(_theme, _order[index])
		add_child(cartridge_node)
		_cartridges.append(cartridge_node)


func _process(delta: float) -> void:
	if not is_visible_in_tree() or _cartridges.is_empty():
		return
	_clock += delta
	var driven: bool = has_focus() and not PokeInputDevice.is_pointer(
		Gen2InputRuntime.instance().device()
	)
	var share: float = 1.0 - exp(-9.0 * delta)
	_raise = lerpf(_raise, 1.0 if driven else 0.0, share)
	_press = lerpf(_press, 1.0 if _grabbed and _travel <= TAP else 0.0, 1.0 - exp(-22.0 * delta))
	_nudge = lerpf(_nudge, 0.0, share)
	for index: int in _cartridges.size():
		var near: float = clampf(1.0 - absf(_slot(index)), 0.0, 1.0)
		var seated: float = near if _cartridges[index].imported else near * 0.4
		_cartridges[index].offset_transform_position.y = -seated * (
			LIFT * _raise + BOB * (0.5 + 0.5 * sin(_clock * TAU / 4.2))
		)
		_cartridges[index].offset_transform_scale = Vector2.ONE * (
			1.0 - near * (0.035 * _press - 0.02 * _raise)
		)
	queue_redraw()


func _draw() -> void:
	if _hero.x <= 0.0:
		return
	var middle: Vector2 = size * 0.5
	var arrow: Texture2D = PokeLauncherIcon.raster(&"chevron", 26.0, _theme.text)
	if arrow == null:
		return
	for way: float in [-1.0, 1.0]:
		var push: float = maxf(_nudge * way, 0.0) * 9.0
		var at := Vector2(middle.x + way * (_hero.x * (0.5 + GAP * 0.5) + push), middle.y)
		draw_set_transform(at, 0.0, Vector2(way, 1.0))
		draw_texture_rect(arrow, Rect2(-13.0, -13.0, 26.0, 26.0), false, Color(1, 1, 1, lerpf(0.30, 1.0, _raise)))
	draw_set_transform(Vector2.ZERO)


func cartridge(game_id: StringName) -> Gen2Cartridge:
	var index: int = _order.find(game_id)
	return _cartridges[index] if index >= 0 else null


func selected_id() -> StringName:
	return _order[selected] if selected < _order.size() else &""


func selected_cartridge() -> Gen2Cartridge:
	return _cartridges[selected] if selected < _cartridges.size() else null


## Moves the carousel onto [param index], wrapping rather than clamping: the row
## has no first or last cartridge.
func select(index: int, animated: bool = true) -> void:
	if _cartridges.is_empty():
		return
	var wanted: int = posmod(index, _cartridges.size())
	if wanted == selected:
		return
	# Measured from where the carousel actually is, so a step taken mid-slide
	# carries on in the same direction rather than snapping back.
	var travel: float = _shortest(float(wanted) - _scroll)
	selected = wanted
	_nudge = signf(travel)
	Gen2LauncherAudio.play(&"hover")
	_slide(_scroll + travel, animated)
	selection_changed.emit(selected_id())


func step(direction: int) -> void:
	select(selected + direction)


func set_cache_state(game_id: StringName, state: StringName, note: String) -> void:
	var target: Gen2Cartridge = cartridge(game_id)
	if target != null and target.cache_state != state:
		target.set_cache_state(state, note)


func _on_pressed(index: int) -> void:
	# Reaching a cartridge with a pointer leaves the carousel where the arrow keys
	# expect to find it, so a mouse and a keyboard can be used in either order.
	if focus_mode == Control.FOCUS_ALL:
		grab_focus()
	# One click selects, a second plays. On the cartridge already chosen the two
	# collapse into one, which is what a pointer expects.
	if index != selected:
		select(index)
		return
	if _cartridges[index].imported:
		play_requested.emit(_order[index])
	else:
		insert_requested.emit(_order[index])


func _gui_input(event: InputEvent) -> void:
	if _step_by(event):
		accept_event()
		return
	if event.is_action_pressed("ui_accept"):
		accept_event()
		_on_pressed(selected)
		return
	if event is InputEventMouseButton:
		_on_click(event)
	elif event is InputEventMouseMotion:
		if _grabbed:
			accept_event()
			_on_drag(event)
		else:
			_hover(_at((event as InputEventMouseMotion).position))


func keeps_direction(button: int) -> bool:
	return button == PokeButton.LEFT or button == PokeButton.RIGHT


## The repeat a held direction produces is an [InputEventAction], which the
## engine routes to no `_gui_input`, so the stage reads its repeats here.
func _unhandled_input(event: InputEvent) -> void:
	if has_focus() and _step_by(event):
		get_viewport().set_input_as_handled()


func _step_by(event: InputEvent) -> bool:
	match PokeButton.direction_in(event):
		PokeButton.LEFT:
			step(-1)
			return true
		PokeButton.RIGHT:
			step(1)
			return true
	return false


func _on_click(click: InputEventMouseButton) -> void:
	match click.button_index:
		MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_LEFT:
			_wheel(click, -1)
			return
		MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_RIGHT:
			_wheel(click, 1)
			return
		MOUSE_BUTTON_LEFT:
			pass
		_:
			return
	accept_event()
	if click.pressed:
		_grabbed = true
		_grab_scroll = _scroll
		_grab_x = click.position.x
		_travel = 0.0
		_speed = 0.0
		_grab_msec = Time.get_ticks_msec()
		_moved_msec = _grab_msec
		if _tween != null and _tween.is_valid():
			_tween.kill()
		return
	if not _grabbed:
		return
	_grabbed = false
	_hover(_at(click.position))
	# A press that went nowhere is a click on whatever it landed on. Anything
	# further than that was a drag, and a drag chooses by where it stopped.
	if _travel <= TAP:
		var hit: int = _at(click.position)
		if hit >= 0:
			_on_pressed(hit)
			return
	_settle(_flick())


func _wheel(click: InputEventMouseButton, way: int) -> void:
	if not click.pressed:
		return
	accept_event()
	var now: int = Time.get_ticks_msec()
	if now - _wheel_msec >= WHEEL_MSEC:
		_wheel_msec = now
		step(way)


## How many slots the row carries on by once it is let go of.
func _flick() -> float:
	var now: int = Time.get_ticks_msec()
	if now - _grab_msec < FLICK_LEAST_MSEC or now - _moved_msec > FLICK_REST_MSEC:
		return 0.0
	return clampf(-_speed * FLICK_SECONDS / maxf(_stride, 1.0), -FLICK_SLOTS, FLICK_SLOTS)


func _hover(index: int) -> void:
	for at: int in _cartridges.size():
		_cartridges[at].set_hovered(at == index)
	tooltip_text = RomRegistry.title_for(_order[index]) if index >= 0 else ""


func _on_drag(motion: InputEventMouseMotion) -> void:
	_travel += absf(motion.relative.x)
	var now: int = Time.get_ticks_msec()
	if now > _moved_msec:
		_speed = lerpf(_speed, motion.relative.x * 1000.0 / float(now - _moved_msec), 0.6)
		_moved_msec = now
	var stride: float = maxf(_stride, 1.0)
	# Dragging right shows what stands to the left, which is one slot per stride.
	_scroll = _grab_scroll - (motion.position.x - _grab_x) / stride


## The nearest cartridge, and the whole ring shifted back into range with it, so
## a row dragged round and round does not walk [member _scroll] off its slots.
func _settle(carry: float = 0.0) -> void:
	var ring: int = _cartridges.size()
	var nearest: float = roundf(_scroll + carry)
	var index: int = posmod(int(nearest), ring)
	_scroll -= nearest - float(index)
	if index != selected:
		selected = index
		Gen2LauncherAudio.play(&"hover")
		selection_changed.emit(selected_id())
	_slide(float(index), true)


## The cartridge drawn under [param point], topmost first, or -1 for the bare
## stage between them.
func _at(point: Vector2) -> int:
	for child: int in range(get_child_count() - 1, -1, -1):
		var card := get_child(child) as Gen2Cartridge
		if card == null or not card.visible:
			continue
		if Rect2(card.position, card.size).has_point(point):
			return _cartridges.find(card)
	return -1


func _slide(target: float, animated: bool) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	if not animated or not is_inside_tree():
		_scroll = target
		return
	_tween = create_tween()
	_tween.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_tween.tween_property(self, "_scroll", target, SLIDE_SECONDS)


## How wide the whole visible row is, in selected-cartridge widths: the hero, a
## gap and a neighbour either side of it.
func _span_ratio() -> float:
	return 1.0 + 2.0 * (GAP + SIDE)


## The signed distance to a slot, taking whichever way round the ring is shorter.
func _shortest(delta: float) -> float:
	var ring: float = float(_cartridges.size())
	if ring <= 0.0:
		return 0.0
	return fposmod(delta + ring * 0.5, ring) - ring * 0.5


func _place_all() -> void:
	if _cartridges.is_empty() or size.x <= 0.0:
		return
	# The page owns the room its own plate and the hint bar take, so the stage is
	# given a rectangle it may fill rather than one it has to measure out of.
	var hero_height: float = minf(
		clampf(size.y * 0.88, MIN_HEIGHT, MAX_HEIGHT), size.y
	)
	var hero_width: float = hero_height * Gen2Cartridge.ASPECT
	# The whole row fits whenever fitting it leaves a cartridge worth looking at.
	# Below that the hero holds [constant NARROW_SHARE] of the stage and the two
	# beside it run off the edge: on a phone, three cartridges that all fit are
	# three thumbnails.
	var fitted: float = size.x / _span_ratio()
	if fitted < COMFORT:
		fitted = maxf(fitted, size.x * NARROW_SHARE)
	hero_width = minf(hero_width, fitted)
	hero_height = hero_width / Gen2Cartridge.ASPECT
	_hero = Vector2(hero_width, hero_height)
	_stride = hero_width * (0.5 + GAP + SIDE * 0.5)
	var middle: Vector2 = Vector2(size.x * 0.5, size.y * 0.5)

	# Furthest from the middle first, so the selected cartridge is drawn last and
	# nothing beside it overlaps the one being looked at. Draw order is child
	# order rather than [member CanvasItem.z_index], which would also lift the
	# cartridges over the controls under the stage.
	var by_distance: Array[int] = []
	for index: int in _cartridges.size():
		by_distance.append(index)
	by_distance.sort_custom(
		func(a: int, b: int) -> bool: return absf(_slot(a)) > absf(_slot(b))
	)
	for order: int in by_distance.size():
		move_child(_cartridges[by_distance[order]], order)

	for index: int in _cartridges.size():
		var card: Gen2Cartridge = _cartridges[index]
		var slot: float = _slot(index)
		var reach: float = absf(slot)
		var factor: float = lerpf(1.0, SIDE, minf(reach, 1.0))
		var width: float = hero_width * factor
		var height: float = hero_height * factor
		var out: float = reach if reach <= 1.0 else 1.0 + (reach - 1.0) * FURTHER
		card.size = Vector2(width, height)
		card.set_depth(0 if reach < 0.5 else 1)
		card.position.x = middle.x + signf(slot) * out * _stride - width * 0.5
		card.set_rest_y(middle.y - height * 0.5)
		card.set_side_fade(slot)
		card.modulate.a = clampf((VANISH - reach) / 0.6, 0.0, 1.0) \
			* lerpf(1.0, 0.5, clampf(reach - 1.0, 0.0, 1.0))
		card.visible = card.modulate.a > 0.0


func _slot(index: int) -> float:
	return _shortest(float(index) - _scroll)
