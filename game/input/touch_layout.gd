class_name PokeTouchLayout
extends RefCounted

## Where the on-screen controller's five clusters sit, how big they are and how
## solid. Geometry only, so the settings page previews it without a viewport.
## Positions are a fraction of the controller's area, so a phone's layout means
## the same on a tablet; portrait and landscape keep separate positions.

const GROUP_PAD: StringName = &"pad"
const GROUP_A: StringName = &"a"
const GROUP_B: StringName = &"b"
const GROUP_START: StringName = &"start"
const GROUP_SELECT: StringName = &"select"
const GROUPS: Array[StringName] = [
	GROUP_PAD, GROUP_A, GROUP_B, GROUP_START, GROUP_SELECT,
]
const GROUP_L: StringName = &"l"
const GROUP_R: StringName = &"r"
const SHOULDERS: Dictionary = {GROUP_L: PokeButton.L, GROUP_R: PokeButton.R} # A Game Boy Advance game shows them.
const GROUP_X: StringName = &"x"
const GROUP_Y: StringName = &"y"
const DUAL: Dictionary = {GROUP_L: PokeButton.L, GROUP_R: PokeButton.R, GROUP_X: PokeButton.X, GROUP_Y: PokeButton.Y} # And a Nintendo DS game these.

## The name A and B shared while they were one cluster on a fixed diagonal. Read
## on the way in and never written, so a layout arranged before they came apart
## still opens where the player left it.
const GROUP_FACE: StringName = &"face"

## The one button each single-button group carries. Every group but the d-pad is
## one of these: the d-pad is one control with four answers.
const GROUP_BUTTONS: Dictionary = {
	GROUP_A: PokeButton.A,
	GROUP_B: PokeButton.B,
	GROUP_START: PokeButton.START,
	GROUP_SELECT: PokeButton.SELECT,
}

const ORIENTATION_PORTRAIT: StringName = &"portrait"
const ORIENTATION_LANDSCAPE: StringName = &"landscape"
const ORIENTATIONS: Array[StringName] = [ORIENTATION_PORTRAIT, ORIENTATION_LANDSCAPE]

## Sizes in display-independent points, shared by the game and its layout editor.
const PAD_SIZE: float = 112.0
const FACE_DIAMETER: float = 56.0
## Centre-to-centre along the diagonal A and B sat on while they were one
## cluster. Only [method _split_face] reads it now: the two are dragged
## separately and nothing holds them apart.
const FACE_SPACING: float = 68.0

## The area a `face` centre is assumed to have been arranged against, in points.
## A phone held upright, which is the only device that has ever drawn one.
const MIGRATION_AREA: Vector2 = Vector2(390.0, 844.0)
const MENU_SIZE: Vector2 = Vector2(80.0, 40.0)

## Inside this fraction of the d-pad's half-width nothing is pressed, so a thumb
## resting dead centre does not pick an arbitrary direction.
const PAD_CENTRE_DEAD: float = 0.22

const MIN_SCALE: float = 0.6
const MAX_SCALE: float = 1.8
const MIN_OPACITY: float = 0.2
const MAX_OPACITY: float = 1.0

## Thumb-reachable corners in each orientation. Portrait has the whole strip
## under the screen, so START and SELECT sit together along the bottom of it.
## Landscape keeps everything hard against the two edges, because the middle is
## where the hardware screen is.
const DEFAULT_ANCHORS: Dictionary = {
	ORIENTATION_PORTRAIT: {
		GROUP_PAD: Vector2(0.24, 0.50),
		GROUP_B: Vector2(0.86, 0.43),
		GROUP_A: Vector2(0.68, 0.57),
		GROUP_SELECT: Vector2(0.38, 0.88),
		GROUP_START: Vector2(0.62, 0.88),
		GROUP_X: Vector2(0.70, 0.31),
		GROUP_Y: Vector2(0.52, 0.45),
		GROUP_L: Vector2(0.24, 0.12),
		GROUP_R: Vector2(0.76, 0.12),
	},
	ORIENTATION_LANDSCAPE: {
		GROUP_PAD: Vector2(0.12, 0.55),
		GROUP_B: Vector2(0.93, 0.48),
		GROUP_A: Vector2(0.79, 0.62),
		GROUP_SELECT: Vector2(0.12, 0.90),
		GROUP_START: Vector2(0.88, 0.90),
		GROUP_X: Vector2(0.86, 0.29),
		GROUP_Y: Vector2(0.72, 0.43),
		GROUP_L: Vector2(0.12, 0.12),
		GROUP_R: Vector2(0.88, 0.12),
	},
}

const DEFAULT_SCALE: float = 1.0
const DEFAULT_OPACITY: float = 0.65

## Where a mod's own buttons start, and how far down the column steps. Above the
## d-pad and the face buttons in portrait, inside the left margin in landscape,
## so the stock ones keep the corners they were arranged into.
const MOD_ANCHOR: Dictionary = {
	ORIENTATION_PORTRAIT: Vector2(0.5, 0.14),
	ORIENTATION_LANDSCAPE: Vector2(0.12, 0.14),
}
const MOD_ANCHOR_STEP: float = 0.12

var scale: float = DEFAULT_SCALE
var opacity: float = DEFAULT_OPACITY
## Orientation name, then group name, to a normalised centre.
var anchors: Dictionary = {}
## A mod's own on-screen buttons, as `{action, label}` in registration order.
## Off unless the player switches them on: a phone player who wants a camera has
## to be able to reach one, and a player who does not should not find their
## screen covered by a mod's buttons.
var mod_buttons: Array = []
var mod_buttons_shown: bool = false


func _init() -> void:
	anchors = _default_anchors()


static func _default_anchors() -> Dictionary:
	var copy: Dictionary = {}
	for orientation: StringName in ORIENTATIONS:
		var groups: Dictionary = {}
		for group: StringName in GROUPS:
			groups[group] = DEFAULT_ANCHORS[orientation][group] as Vector2
		copy[orientation] = groups
	return copy


static func orientation_of(area: Vector2) -> StringName:
	return ORIENTATION_LANDSCAPE if area.x >= area.y else ORIENTATION_PORTRAIT


func anchor(orientation: StringName, group: StringName) -> Vector2:
	var groups: Dictionary = anchors.get(orientation, {})
	if groups.has(group):
		return groups[group]
	if DEFAULT_ANCHORS[orientation].has(group):
		return DEFAULT_ANCHORS[orientation][group]
	return _default_mod_anchor(orientation, group)


## Where a mod's button sits before the player drags it: a column stepping down
## from [constant MOD_ANCHOR], in the order the actions were registered.
func _default_mod_anchor(orientation: StringName, group: StringName) -> Vector2:
	var start: Vector2 = MOD_ANCHOR[orientation]
	for index: int in mod_buttons.size():
		if StringName((mod_buttons[index] as Dictionary).get("action", &"")) == group:
			return Vector2(start.x, clampf(start.y + float(index) * MOD_ANCHOR_STEP, 0.0, 1.0))
	return start


## The action names a mod's buttons are placed under, which are their group
## names too. Empty while the player has them switched off.
func mod_groups() -> Array[StringName]:
	var out: Array[StringName] = []
	if not mod_buttons_shown:
		return out
	for entry: Dictionary in mod_buttons:
		out.append(StringName(entry.get("action", &"")))
	return out


func mod_label(action: StringName) -> String:
	for entry: Dictionary in mod_buttons:
		if StringName(entry.get("action", &"")) == action:
			return String(entry.get("label", ""))
	return ""


## Every mod button's rectangle, keyed by action name. Drawn as the same pill
## START and SELECT use, since a mod's control is one press like theirs.
func mod_button_rects(area: Rect2, placing: StringName = &"") -> Dictionary:
	var rects: Dictionary = {}
	for action: StringName in mod_groups():
		rects[action] = group_rect(action, area, placing)
	return rects


## The mod action a point presses, or an empty name. Asked after the eight, so a
## mod's button placed under the d-pad never takes a step.
func mod_action_at(point: Vector2, area: Rect2, placing: StringName = &"") -> StringName:
	for action: StringName in mod_groups():
		if (group_rect(action, area, placing) as Rect2).has_point(point):
			return action
	return &""


## Moves a cluster. The centre is clamped so no part of it can be dragged off
## the area, which is the only way an options screen can hand back a layout the
## player cannot press.
func set_anchor(orientation: StringName, group: StringName, centre: Vector2, area: Vector2) -> void:
	var placeable: bool = GROUPS.has(group) or DUAL.has(group) or mod_groups().has(group)
	if not ORIENTATIONS.has(orientation) or not placeable or area.x <= 0.0 or area.y <= 0.0:
		return
	var half: Vector2 = group_size(group) * 0.5
	var margin: Vector2 = Vector2(half.x / area.x, half.y / area.y)
	if not anchors.has(orientation):
		anchors[orientation] = {}
	(anchors[orientation] as Dictionary)[group] = Vector2(
		clampf(centre.x, margin.x, 1.0 - margin.x),
		clampf(centre.y, margin.y, 1.0 - margin.y),
	)


## The box a cluster occupies at the current scale, used for both dragging and
## hit testing.
func group_size(group: StringName) -> Vector2:
	match group:
		GROUP_PAD:
			return Vector2(PAD_SIZE, PAD_SIZE) * scale
		GROUP_A, GROUP_B, GROUP_X, GROUP_Y:
			return Vector2(FACE_DIAMETER, FACE_DIAMETER) * scale
		GROUP_START, GROUP_SELECT, GROUP_L, GROUP_R:
			return MENU_SIZE * scale
	# A mod's button is the same pill, since it is one press like those two.
	if mod_groups().has(group):
		return MENU_SIZE * scale
	return Vector2.ZERO


## [param placing] names the arrangement when the caller knows the device better
## than the rectangle does; empty asks the rectangle, which is what a test with no
## window has.
func group_rect(group: StringName, area: Rect2, placing: StringName = &"") -> Rect2:
	var orientation: StringName = placing if ORIENTATIONS.has(placing) \
		else orientation_of(area.size)
	var size: Vector2 = group_size(group)
	var centre: Vector2 = area.position + anchor(orientation, group) * area.size
	# Nothing is laid outside the rectangle it is drawn in, whatever the anchor
	# says. A stored anchor is clamped where it is set, but a default one meets an
	# area it was never measured against, and half a face button off the glass is
	# half a button.
	var half: Vector2 = size * 0.5
	if area.size.x >= size.x:
		centre.x = clampf(centre.x, area.position.x + half.x, area.end.x - half.x)
	if area.size.y >= size.y:
		centre.y = clampf(centre.y, area.position.y + half.y, area.end.y - half.y)
	return Rect2(centre - half, size)


## Every pressable rectangle, keyed by [PokeButton]. The d-pad is not in here:
## it is one control with four answers, which [method direction_at] resolves.
func button_rects(area: Rect2, placing: StringName = &"", extra: Dictionary = {}) -> Dictionary:
	var rects: Dictionary = {}
	var groups: Dictionary = GROUP_BUTTONS.merged(extra)
	for group: StringName in groups:
		rects[groups[group]] = group_rect(group, area, placing)
	return rects


## The button a point presses, or [constant PokeButton.NONE]. The d-pad is asked
## first, so a finger sliding off it onto an overlapping face button keeps
## walking rather than swapping to A halfway through a step.
func button_at(point: Vector2, area: Rect2, placing: StringName = &"", extra: Dictionary = {}) -> int:
	var direction: int = direction_at(point, area, placing)
	if direction != PokeButton.NONE:
		return direction
	var rects: Dictionary = button_rects(area, placing, extra)
	for button: int in rects:
		if (rects[button] as Rect2).has_point(point):
			return button
	return PokeButton.NONE


## Which way the d-pad reads at a point, by dominant axis from its centre. One
## direction at a time: the hardware reported diagonals, but nothing in either
## game moves diagonally, and a corner press that walked twice would be wrong in
## a menu as well as on the map.
func direction_at(point: Vector2, area: Rect2, placing: StringName = &"") -> int:
	var rect: Rect2 = group_rect(GROUP_PAD, area, placing)
	if not rect.has_point(point):
		return PokeButton.NONE
	var local: Vector2 = (point - rect.get_center()) / (rect.size * 0.5)
	if local.length() < PAD_CENTRE_DEAD:
		return PokeButton.NONE
	# Equal diagonals keep the horizontal tie-break despite coordinate rounding.
	if absf(local.x) >= absf(local.y) or is_equal_approx(absf(local.x), absf(local.y)):
		return PokeButton.RIGHT if local.x > 0.0 else PokeButton.LEFT
	return PokeButton.DOWN if local.y > 0.0 else PokeButton.UP


func to_dict() -> Dictionary:
	var stored: Dictionary = {
		"scale": scale, "opacity": opacity, "mod_buttons_shown": mod_buttons_shown,
	}
	for orientation: StringName in ORIENTATIONS:
		var groups: Dictionary = {}
		for group: StringName in GROUPS:
			var centre: Vector2 = anchor(orientation, group)
			groups[String(group)] = [centre.x, centre.y]
		# A mod's own placements are written beside the stock ones and read back
		# without knowing which mods are installed, so an uninstalled mod's
		# position waits rather than being thrown away.
		for group: StringName in (anchors.get(orientation, {}) as Dictionary):
			if not GROUPS.has(group):
				var centre: Vector2 = anchor(orientation, group)
				groups[String(group)] = [centre.x, centre.y]
		stored[String(orientation)] = groups
	return stored


## Clamped like the rest of the options file: an unreadable position costs that
## cluster its place, not the whole layout.
static func parse(raw: Variant) -> PokeTouchLayout:
	var layout := PokeTouchLayout.new()
	if raw is not Dictionary:
		return layout
	var stored: Dictionary = raw
	layout.scale = clampf(float(stored.get("scale", DEFAULT_SCALE)), MIN_SCALE, MAX_SCALE)
	layout.opacity = clampf(float(stored.get("opacity", DEFAULT_OPACITY)), MIN_OPACITY, MAX_OPACITY)
	layout.mod_buttons_shown = bool(stored.get("mod_buttons_shown", false))
	for orientation: StringName in ORIENTATIONS:
		var groups: Variant = stored.get(String(orientation))
		if groups is not Dictionary:
			continue
		for raw_group: Variant in groups as Dictionary:
			var centre: Variant = (groups as Dictionary)[raw_group]
			if centre is not Array or (centre as Array).size() != 2:
				continue
			(layout.anchors[orientation] as Dictionary)[StringName(String(raw_group))] = Vector2(
				clampf(float((centre as Array)[0]), 0.0, 1.0),
				clampf(float((centre as Array)[1]), 0.0, 1.0),
			)
		layout._split_face(orientation, groups as Dictionary)
	return layout


## A layout written while A and B were one cluster carries a `face` centre and no
## `a` or `b`. The pair sat on a fixed diagonal inside that cluster, B up and
## right, A down and left, half [constant FACE_SPACING] from the centre each way,
## so the two anchors it becomes are the ones the player already had. The offset
## is in points against the portrait phone the layout was arranged on, and
## [method group_rect] clamps whatever comes out. [param stored] is the file's
## own content, not the merged anchors.
func _split_face(orientation: StringName, stored: Dictionary) -> void:
	var groups: Dictionary = anchors.get(orientation, {})
	if not stored.has(String(GROUP_FACE)) \
		or stored.has(String(GROUP_A)) or stored.has(String(GROUP_B)):
		groups.erase(GROUP_FACE)
		return
	var centre: Vector2 = groups[GROUP_FACE]
	var offset: Vector2 = Vector2(FACE_SPACING, FACE_SPACING) * 0.5 / MIGRATION_AREA
	groups[GROUP_B] = Vector2(
		clampf(centre.x + offset.x, 0.0, 1.0), clampf(centre.y - offset.y, 0.0, 1.0)
	)
	groups[GROUP_A] = Vector2(
		clampf(centre.x - offset.x, 0.0, 1.0), clampf(centre.y + offset.y, 0.0, 1.0)
	)
	groups.erase(GROUP_FACE)


func duplicate_layout() -> PokeTouchLayout:
	var copy: PokeTouchLayout = PokeTouchLayout.parse(to_dict())
	# Which mods registered a button is not the player's setting and is not in
	# the file; it comes from the host and has to travel with the copy.
	copy.mod_buttons = mod_buttons.duplicate(true)
	return copy


func is_default() -> bool:
	return to_dict() == PokeTouchLayout.new().to_dict()
