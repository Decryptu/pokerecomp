class_name Gen2Cartridge
extends Control

## One cartridge on the stage: an empty bay until its dump is imported. It owns
## only presentation: importing, verification and launching belong to the
## launcher, and reading a press to the stage, which alone knows whether one
## became a drag.

const ART: Dictionary = {
	&"red": preload("res://assets/cartridges/red.webp"),
	&"blue": preload("res://assets/cartridges/blue.webp"),
	&"yellow": preload("res://assets/cartridges/yellow.webp"),
	&"gold": preload("res://assets/cartridges/gold.webp"),
	&"silver": preload("res://assets/cartridges/silver.webp"),
	&"crystal": preload("res://assets/cartridges/crystal.webp"),
	&"ruby": preload("res://assets/cartridges/ruby.webp"),
	&"sapphire": preload("res://assets/cartridges/sapphire.webp"),
	&"firered": preload("res://assets/cartridges/firered.webp"),
	&"leafgreen": preload("res://assets/cartridges/leafgreen.webp"),
	&"emerald": preload("res://assets/cartridges/emerald.webp"),
	&"diamond": preload("res://assets/cartridges/diamond.webp"),
	&"pearl": preload("res://assets/cartridges/pearl.webp"),
	&"platinum": preload("res://assets/cartridges/platinum.webp"),
	&"heartgold": preload("res://assets/cartridges/heartgold.webp"),
	&"soulsilver": preload("res://assets/cartridges/soulsilver.webp"),
	&"black": preload("res://assets/cartridges/black.webp"),
	&"white": preload("res://assets/cartridges/white.webp"),
	&"black2": preload("res://assets/cartridges/black2.webp"),
	&"white2": preload("res://assets/cartridges/white2.webp"),
}

## Every card is a Game Boy shell's box; a wider shell is centred across it.
const ASPECT: float = 1058.0 / 1201.0
## Width over height, then the top moulding and label window as shell fractions.
const GB_SHELL: Dictionary = {
	"aspect": ASPECT,
	"grip": Rect2(0.17, 0.05, 0.60, 0.17),
	"label": Rect2(0.13, 0.28, 0.74, 0.60),
}
const GBA_SHELL: Dictionary = {
	"aspect": 1058.0 / 607.0,
	"grip": Rect2(0.30, 0.07, 0.40, 0.13),
	"label": Rect2(0.13, 0.22, 0.74, 0.66),
}
const DS_SHELL: Dictionary = {
	"aspect": 1058.0 / 1127.0,
	"grip": Rect2(0.10, 0.062, 0.80, 0.13),
	"label": Rect2(0.10, 0.215, 0.80, 0.65),
}
const SHELLS: Dictionary = {RomRegistry.GEN3: GBA_SHELL, RomRegistry.GEN4: DS_SHELL, RomRegistry.GEN5: DS_SHELL}

const BAY_ICON_SIDE: float = 44.0
const FAR_BAY_ICON_SIDE: float = 26.0

const SIDE_FADE_SHADER: String = """
shader_type canvas_item;

uniform float side = 0.0;

// COLOR arrives already equal to texture(TEXTURE, UV) * MODULATE, so the sample
// is never read again: multiplying by it would square the artwork and darken it.
void fragment() {
	COLOR.a *= mix(1.0, 0.5, clamp(abs(side), 0.0, 1.0));
}
"""

var game_id: StringName = &""
## Which bay of the shelf this draws.
var cache_state: StringName = RomCache.STATE_MISSING
var imported: bool = false
## How far the cartridge is from the selected one, which decides its size and
## how far back it stands. Set by [Gen2CartridgeStage].
var depth: int = 0

var _theme: Gen2LauncherTheme = null
var _art: TextureRect = null
var _bay: Control = null
var _bay_icon: PokeLauncherIcon = null
var _bay_label: Label = null
## The icon and the name inside an empty bay, hidden together by
## [method set_bay_prompt].
var _bay_prompt: VBoxContainer = null
var _bay_note: Label = null
var _hover: bool = false
var _side_fade: ShaderMaterial = null
var _bay_side_fade: ShaderMaterial = null
static var _shade: GradientTexture2D = null
## The resting height the stage assigns. Animations move the cartridge relative
## to it, so a hop and a layout pass never fight over [member Control.position].
var _rest: float = 0.0
## Vertical offset the animations drive, kept apart from the position the stage
## assigns so the two never fight.
var _hop: float = 0.0:
	set(value):
		_hop = value
		_place()
## Scale the animations drive, on top of the stage's own.
var _squash: Vector2 = Vector2.ONE:
	set(value):
		_squash = value
		_place()


static func create(palette: Gen2LauncherTheme, id: StringName) -> Gen2Cartridge:
	var cartridge := Gen2Cartridge.new()
	cartridge._theme = palette
	cartridge.game_id = id
	cartridge._build()
	return cartridge


func _build() -> void:
	# The stage owns the pointer for the whole row, so a card is invisible to it
	# and calls [method set_hovered] when the stage says so. A press here is the
	# start of a drag as often as it is a choice, and only the stage knows which
	# it became; a card that took the press would also lose the release, because
	# a drag long enough carries the card being held off the stage and Godot
	# stops delivering to a control that is no longer drawn.
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(_place)
	offset_transform_enabled = true
	offset_transform_visual_only = true
	offset_transform_pivot_ratio = Vector2(0.5, 0.5)
	var fade_shader := Shader.new()
	fade_shader.code = SIDE_FADE_SHADER
	_side_fade = ShaderMaterial.new()
	_side_fade.shader = fade_shader
	_bay_side_fade = ShaderMaterial.new()
	_bay_side_fade.shader = fade_shader

	_bay = Control.new()
	_bay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bay.material = _bay_side_fade
	_bay.draw.connect(_draw_bay)
	add_child(_bay)

	_bay_prompt = Gen2LauncherUI.column(Gen2LauncherUI.GAP_SM)
	var invitation: VBoxContainer = _bay_prompt
	invitation.alignment = BoxContainer.ALIGNMENT_CENTER
	invitation.mouse_filter = Control.MOUSE_FILTER_IGNORE
	invitation.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Centred on the label window rather than on the bay, so the prompt sits where
	# a cartridge would carry its sticker.
	var window: Rect2 = _in_box(_shell()["label"], Vector2(1.0, 1.0 / ASPECT))
	invitation.anchor_top = window.position.y * ASPECT
	invitation.anchor_bottom = window.end.y * ASPECT
	invitation.offset_top = 0.0
	invitation.offset_bottom = 0.0
	_bay.add_child(invitation)
	_bay_icon = PokeLauncherIcon.create(&"download", BAY_ICON_SIDE, _theme.faint)
	_bay_icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	invitation.add_child(_bay_icon)
	_bay_label = Gen2LauncherUI.muted(_theme, "Empty")
	_bay_label.add_theme_font_size_override("font_size", Gen2LauncherTheme.FONT_BODY)
	_bay_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bay_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	invitation.add_child(_bay_label)
	_bay_note = Gen2LauncherUI.tag(_theme, "")
	_bay_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bay_note.add_theme_color_override("font_color", _theme.accent_ink)
	invitation.add_child(_bay_note)

	_art = TextureRect.new()
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_art.material = _side_fade
	add_child(_art)

	refresh_art()
	set_cache_state(RomCache.STATE_MISSING)


func refresh_art() -> void:
	if _art == null:
		return
	var custom: Texture2D = PokeCartridgeArt.texture_for(game_id)
	_art.texture = custom if custom != null else ART.get(game_id, null)


## Leaves an empty bay its silhouette alone, for a caller that wants the shape
## rather than the invitation: the lower display draws one to say no game is
## running, and nothing can be dropped on it.
func set_bay_prompt(on: bool) -> void:
	if _bay_prompt != null:
		_bay_prompt.visible = on


func set_cache_state(state: StringName, note: String = "") -> void:
	cache_state = state
	imported = state == RomCache.STATE_USABLE
	_art.visible = imported
	_bay.visible = not imported
	_bay_note.text = note if not imported and state != RomCache.STATE_MISSING else ""
	_paint_bay()
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	queue_redraw()


func set_depth(distance: int) -> void:
	depth = distance
	_paint_bay()
	queue_redraw()


## One place dresses the bay: its size belongs to the depth pass and its glyph to
## the cache state, and each repainting alone undid the other.
func _paint_bay() -> void:
	var wants_file: bool = not imported and cache_state != RomCache.STATE_MISSING
	_bay_icon.set_glyph(
		&"refresh" if wants_file else &"download",
		BAY_ICON_SIDE if depth == 0 else FAR_BAY_ICON_SIDE,
		_theme.accent_ink if wants_file else _theme.faint,
	)
	_bay_note.visible = wants_file and depth == 0 and not _bay_note.text.is_empty()
	_bay_label.visible = depth == 0 and not wants_file


## A neighbour stands back; the selected cartridge is untouched.
func set_side_fade(slot: float) -> void:
	if _side_fade == null:
		return
	var side: float = clampf(slot, -1.0, 1.0)
	# The material stays attached at every slot: at side 0 it is a pass through,
	# so detaching it could only reintroduce a seam mid-slide.
	_side_fade.set_shader_parameter("side", side)
	_bay_side_fade.set_shader_parameter("side", side)


func _place() -> void:
	pivot_offset = size * 0.5
	position.y = _rest + _hop
	scale = _squash
	queue_redraw()


func set_rest_y(y: float) -> void:
	_rest = y
	_place()


func rest_y() -> float:
	return _rest


## The pool of shade a seated cartridge stands in.
func _draw() -> void:
	if size.x <= 0.0 or not imported:
		return
	if _shade == null:
		_shade = soft_disc()
	var whole: Rect2 = _in_box(Rect2(0, 0, 1, 1), size)
	var pool := Rect2(
		whole.position.x - size.x * 0.06, whole.end.y - size.x * 0.09, size.x * 1.12, size.x * 0.20
	)
	draw_texture_rect(_shade, pool, false, Color(0, 0, 0, 0.62 if _theme.is_dark() else 0.34))


## White at the centre and nothing at the edge, for whatever tints it.
static func soft_disc() -> GradientTexture2D:
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	ramp.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.38), Color(1, 1, 1, 0)])
	var made := GradientTexture2D.new()
	made.gradient = ramp
	made.fill = GradientTexture2D.FILL_RADIAL
	made.fill_from = Vector2(0.5, 0.5)
	made.fill_to = Vector2(1.0, 0.5)
	made.width = 128
	made.height = 128
	return made


func _shell() -> Dictionary:
	return SHELLS.get(RomRegistry.generation_for(game_id), GB_SHELL)


## [param part], in shell fractions, placed in [param box].
func _in_box(part: Rect2, box: Vector2) -> Rect2:
	var height: float = box.x / float(_shell()["aspect"])
	var top: float = (box.y - height) * 0.5
	return Rect2(
		Vector2(part.position.x * box.x, top + part.position.y * height),
		part.size * Vector2(box.x, height),
	)


## The empty bay is drawn in the cartridge's own silhouette rather than as a
## rounded box, so the shape itself says what is missing.
func _draw_bay() -> void:
	if _bay.size.x <= 0.0:
		return
	var edge: Color = _theme.accent_ink if _hover else _theme.with_alpha(_theme.faint, 0.7)
	var fill: Color = (
		_theme.accent_wash(0.08) if _hover
		else _theme.with_alpha(_theme.panel, 0.30 if _theme.is_dark() else 0.55)
	)
	var whole: Rect2 = _in_box(Rect2(0, 0, 1, 1), _bay.size)
	var shell: PackedVector2Array = _silhouette(whole)
	_bay.draw_colored_polygon(shell, fill)
	var closed: PackedVector2Array = shell.duplicate()
	closed.append(shell[0])
	_bay.draw_polyline(closed, edge, 2.0, true)
	# The grip at the top and the label window under it: the two details that make
	# the outline read as a cartridge rather than as a card with a corner off.
	var hint: Color = _theme.with_alpha(edge, 0.45)
	var grip: Rect2 = _in_box(_shell()["grip"], _bay.size)
	_bay.draw_style_box(_theme.box(Color(0, 0, 0, 0), grip.size.y * 0.5, hint), grip)
	_bay.draw_style_box(
		_theme.box(Color(0, 0, 0, 0), Gen2LauncherTheme.RADIUS_SM, hint),
		_in_box(_shell()["label"], _bay.size),
	)


## Keyed top right on a Game Boy, under both shoulders on a GBA, bottom left on a DS.
func _silhouette(rect: Rect2) -> PackedVector2Array:
	var box: Vector2 = rect.size
	var radius: float = box.x * 0.07
	var points := PackedVector2Array()
	points.append_array(_corner(Vector2(radius, radius), radius, PI, PI * 1.5))
	if _shell() == DS_SHELL:
		points.append_array(_corner(Vector2(box.x - radius, radius), radius, PI * 1.5, TAU))
		points.append_array(_corner(box - Vector2(radius, radius), radius, 0.0, PI * 0.5))
		var cut: float = box.x * 0.12
		points.append_array(_corner(Vector2(cut, box.y - cut), cut, PI * 0.5, PI))
	elif _shell() == GBA_SHELL:
		var step := Vector2(box.x * 0.025, box.y * 0.19)
		points.append_array(_corner(Vector2(box.x - radius, radius), radius, PI * 1.5, TAU))
		points.append(Vector2(box.x, step.y))
		points.append(Vector2(box.x - step.x, step.y))
		points.append_array(_corner(
			Vector2(box.x - step.x - radius, box.y - radius), radius, 0.0, PI * 0.5
		))
		points.append_array(_corner(Vector2(step.x + radius, box.y - radius), radius, PI * 0.5, PI))
		points.append(Vector2(step.x, step.y))
		points.append(Vector2(0.0, step.y))
	else:
		var notch := Vector2(box.x * 0.10, box.y * 0.06)
		points.append(Vector2(box.x - notch.x, 0.0))
		points.append(Vector2(box.x - notch.x, notch.y))
		points.append(Vector2(box.x, notch.y))
		points.append_array(_corner(Vector2(box.x - radius, box.y - radius), radius, 0.0, PI * 0.5))
		points.append_array(_corner(Vector2(radius, box.y - radius), radius, PI * 0.5, PI))
	for index: int in points.size():
		points[index] += rect.position
	return points


func _corner(centre: Vector2, radius: float, from: float, to: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	var steps: int = 7
	for step: int in steps + 1:
		var angle: float = lerpf(from, to, float(step) / float(steps))
		points.append(centre + Vector2(cos(angle), sin(angle)) * radius)
	return points


## Lit and lifted under the pointer. Called by the stage, which hit-tests the
## row itself.
func set_hovered(entered: bool) -> void:
	if _hover == entered:
		return
	_on_hover(entered)


func _on_hover(entered: bool) -> void:
	_hover = entered
	_bay.queue_redraw()
	if not is_inside_tree():
		return
	var tween: Tween = create_tween()
	tween.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(self, "_hop", -8.0 if entered else 0.0, 0.18)


func play_insert() -> void:
	if not is_inside_tree():
		return
	Gen2LauncherAudio.play(&"insert")
	set_cache_state(RomCache.STATE_USABLE)
	_art.modulate.a = 0.0
	_hop = -size.y * 0.7
	_squash = Vector2(1.04, 1.04)
	var tween: Tween = create_tween()
	tween.tween_property(_art, "modulate:a", 1.0, 0.09)
	tween.parallel().tween_property(self, "_hop", 0.0, 0.24).set_ease(Tween.EASE_IN).set_trans(
		Tween.TRANS_QUAD
	)
	# The squash lands after the drop, which is what sells the weight.
	tween.tween_property(self, "_squash", Vector2(1.07, 0.93), 0.06)
	tween.tween_property(self, "_squash", Vector2.ONE, 0.34).set_ease(Tween.EASE_OUT).set_trans(
		Tween.TRANS_ELASTIC
	)


## The cartridge being pressed home before the game opens. Awaited by the
## launcher, so the scene change happens after the sound and the movement.
func play_start() -> void:
	if not is_inside_tree():
		return
	Gen2LauncherAudio.play(&"power")
	var tween: Tween = create_tween()
	tween.tween_property(self, "_hop", 14.0, 0.13).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(self, "_squash", Vector2(1.03, 0.94), 0.13)
	tween.tween_property(self, "_hop", 0.0, 0.30).set_ease(Tween.EASE_OUT).set_trans(
		Tween.TRANS_BACK
	)
	tween.parallel().tween_property(self, "_squash", Vector2.ONE, 0.30)
	await tween.finished


func play_eject() -> void:
	if not is_inside_tree():
		set_cache_state(RomCache.STATE_MISSING)
		return
	Gen2LauncherAudio.play(&"eject")
	var tween: Tween = create_tween()
	tween.tween_property(self, "_hop", -size.y * 0.6, 0.24).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(_art, "modulate:a", 0.0, 0.24)
	await tween.finished
	set_cache_state(RomCache.STATE_MISSING)
	_hop = 0.0
	_art.modulate.a = 1.0
