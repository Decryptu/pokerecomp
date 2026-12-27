class_name Gen2ShelfPage
extends VBoxContainer

## The launcher's home: the cartridge carousel and what it is showing. The page
## reports what was clicked and displays what it is told; every import, refusal
## and launch belongs to the launcher, and what can be done to a cartridge is
## said on the hint bar.

signal insert_requested(game_id: StringName)
signal play_requested(game_id: StringName)
signal manage_requested(game_id: StringName)
## The shell paints its backdrop for the selected cartridge.
signal selection_changed(game_id: StringName)
## What [method hints] would answer has changed; the shell owns the bar.
signal hints_changed

## Below this the name and what is under it share one line.
const SHORT_PAGE: float = 330.0
const PLATFORMS: Dictionary = {
	RomRegistry.GEN1: "Game Boy", RomRegistry.GEN2: "Game Boy Color",
	RomRegistry.GEN3: "Game Boy Advance", RomRegistry.GEN4: "Nintendo DS",
	RomRegistry.GEN5: "Nintendo DS",
}

var _theme: Gen2LauncherTheme = null
var _stage: Gen2CartridgeStage = null
var _words: BoxContainer = null
var _name: Label = null
var _about: Label = null
var _pips: Control = null
var _compact: bool = false
## What the last game of each cartridge says about itself.
var _played: Dictionary = {}
var _busy: bool = false
var _opening: StringName = &""
var _order: Array[StringName] = []


static func create(
	palette: Gen2LauncherTheme, compact: bool, order: Array[StringName],
	opening: StringName = &""
) -> Gen2ShelfPage:
	var page := Gen2ShelfPage.new()
	page._theme = palette
	page._compact = compact
	page._order = order
	page._opening = opening
	page._build()
	return page


func _build() -> void:
	add_theme_constant_override("separation", Gen2LauncherUI.GAP_SM)
	_stage = Gen2CartridgeStage.create(_theme, _order, _opening)
	_stage.selection_changed.connect(_on_selection_changed)
	_stage.insert_requested.connect(func(id: StringName) -> void: insert_requested.emit(id))
	_stage.play_requested.connect(func(id: StringName) -> void: play_requested.emit(id))
	add_child(_stage)

	_words = BoxContainer.new()
	_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_words.alignment = BoxContainer.ALIGNMENT_CENTER
	_words.add_theme_constant_override("separation", 2)
	add_child(_words)
	_name = Gen2LauncherUI.title(_theme, "")
	_about = Gen2LauncherUI.tag(_theme, "")
	_about.add_theme_font_size_override("font_size", Gen2LauncherTheme.FONT_BODY)
	for line: Label in [_name, _about]:
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_words.add_child(line)
	_pips = Control.new()
	_pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pips.custom_minimum_size.y = 20.0
	_pips.draw.connect(_draw_pips)
	add_child(_pips)
	resized.connect(_shape)
	_shape()
	_describe()


func _shape() -> void:
	var short: bool = size.y > 0.0 and size.y < SHORT_PAGE
	_words.vertical = not short
	_words.add_theme_constant_override("separation", Gen2LauncherUI.GAP_MD if short else 2)
	_name.add_theme_font_size_override("font_size", 22 if short else (
		30 if _compact else Gen2LauncherTheme.FONT_HERO
	))
	_pips.visible = not short


func _describe() -> void:
	var id: StringName = _stage.selected_id()
	var card: Gen2Cartridge = _stage.selected_cartridge()
	if card == null:
		return
	_name.text = RomRegistry.title_for(id)
	var state: String = "Not on this device yet"
	if card.imported:
		state = String(_played.get(id, "")) if RomRegistry.is_playable(id) else "In development"
	elif card.cache_state != RomCache.STATE_MISSING:
		state = "Needs its file again"
	var platform: String = PLATFORMS.get(RomRegistry.generation_for(id), "")
	_about.text = platform if state.is_empty() else "%s  ·  %s" % [platform, state]
	_pips.queue_redraw()


## [param line] is what the shelf says about the last game of [param game_id].
func set_played(game_id: StringName, line: String) -> void:
	_played[game_id] = line
	_describe()


func _draw_pips() -> void:
	var step: float = minf(16.0, _pips.size.x / maxf(float(_order.size()), 1.0))
	var at := Vector2(
		(_pips.size.x - step * float(_order.size() - 1)) * 0.5, _pips.size.y * 0.5
	)
	for index: int in _order.size():
		var here: bool = index == _stage.selected
		_pips.draw_circle(
			at, 4.0 if here else 2.5,
			_theme.text if here else _theme.with_alpha(_theme.text, 0.32), true, -1.0, true
		)
		at.x += step


func stage() -> Gen2CartridgeStage:
	return _stage


## Where a keyboard or a pad starts here: the carousel ui_left and ui_right turn.
func focus_target() -> Control:
	return _stage


func hints() -> Array:
	if _busy:
		return []
	var id: StringName = _stage.selected_id()
	var card: Gen2Cartridge = _stage.selected_cartridge()
	var seated: bool = card != null and card.imported
	# A cartridge can be seated and read before its game is built; only the
	# registry says whether pressing it can start one.
	var playable: bool = seated and RomRegistry.is_playable(id)
	var entries: Array = []
	if not seated or playable:
		entries.append({
			"action": &"ui_accept",
			"label": "Play" if playable else "Add cartridge",
			"run": func() -> void:
				if playable:
					play_requested.emit(id)
				else:
					insert_requested.emit(id),
		})
	if card != null and card.cache_state != RomCache.STATE_MISSING:
		entries.append({
			"action": &"ui_menu",
			"label": "Options",
			"run": func() -> void: manage_requested.emit(id),
		})
	return entries


func cartridge(game_id: StringName) -> Gen2Cartridge:
	return _stage.cartridge(game_id)


func selected_id() -> StringName:
	return _stage.selected_id()


func set_slot_state(game_id: StringName, state: StringName, note: String) -> void:
	_stage.set_cache_state(game_id, state, note)
	_describe()
	hints_changed.emit()


## An import leaves nothing worth pressing, so the bar empties.
func set_busy(busy: bool) -> void:
	if busy == _busy:
		return
	_busy = busy
	hints_changed.emit()


## Moves the selection onto [param game_id], used after an import so the freshly
## seated cartridge is the one on show.
func focus_game(game_id: StringName, animated: bool = true) -> void:
	var index: int = _order.find(game_id)
	if index >= 0:
		_stage.select(index, animated)


func set_compact(compact: bool) -> void:
	if compact == _compact:
		return
	_compact = compact
	_shape()


func _on_selection_changed(game_id: StringName) -> void:
	_describe()
	selection_changed.emit(game_id)
	hints_changed.emit()
