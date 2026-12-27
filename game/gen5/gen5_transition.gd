class_name Gen5Transition
extends Gen4TransitionEffect

## What Unova shows between the field and a battle (`enceff_data.c`): two white flashes, then something made of the screen's picture. A [method step] is a
## frame of the field, in which its fades go two steps.

enum Kind { MODEL, CUT_IN, CELLS, COLUMNS, SPREAD, RIPPLE, DARK_RIPPLE }

const OVER_ALL: int = Gen4Surface.PLANE * Gen4Surface.LAYERS + Gen4Surface.SPRITES ## Whatever else the top screen has.
const BOTH_WHITE: int = Gen5FieldFade.MAIN_WHITE | Gen5FieldFade.SUB_WHITE
const BOTH_BLACK: int = Gen5FieldFade.MAIN_BLACK | Gen5FieldFade.SUB_BLACK
const FLASHES: int = 2
const BLANKS: int = 2
const FIRST_SCENE: int = 10 ## The scenes before the battles with somebody of note.
const LAST_SCENE: Dictionary[StringName, int] = {&"black": 30, &"black2": 31}
const MODELS: Dictionary[int, int] = {0: 7, 1: 9, 5: 5, 6: 3}
const OTHERS: Dictionary[int, Kind] = {2: Kind.RIPPLE, 7: Kind.CELLS, 8: Kind.SPREAD, 9: Kind.COLUMNS}
const LATER: Array[Vector2i] = [Vector2i(Kind.MODEL, 1), Vector2i(Kind.CUT_IN, 0), Vector2i(Kind.CUT_IN, 1), Vector2i(Kind.CUT_IN, 2), Vector2i(Kind.MODEL, 11),
	Vector2i(Kind.DARK_RIPPLE, 0)] ## After the last of those, and the scenes counted from the next one.
const CAVE: int = 3
const SAND: int = 4
const SWAPPED: Dictionary[int, int] = {24: 15, 25: 14} ## Two of the sequels' scenes.
const DARK_ONES: Array[Kind] = [Kind.CELLS, Kind.DARK_RIPPLE]

const PICTURE: String = """
shader_type spatial;
render_mode unshaded, %s, shadows_disabled, ambient_light_disabled, fog_disabled;
uniform highp sampler2D seen : filter_nearest, repeat_disable;
%s

void fragment() {
	highp vec3 colour = texture(seen, UV).rgb;
	ALBEDO = OUTPUT_IS_SRGB ? exact(colour) : linear(colour);
}
"""

var kind: Kind
var number: int ## Of the model or of the scene.
var white: bool ## What it ends in.
var fades := Gen5FieldFade.new()
var still: Gen5Still


## [param look] is a row of `ENCOUNTER_EFFECT_CONTROLLERS`, which each pair of games has its own of; [param setup] the battle's.
static func of(page: Gen4Page, look: int, setup: Dictionary) -> Gen5Transition:
	var row: Vector2i = row_of(Gen5Layout.family(page.data.id), look)
	var out: Gen5Transition
	match row.x:
		Kind.MODEL:
			out = Gen5TransitionModel.new(page, setup)
		Kind.CUT_IN:
			out = Gen5TransitionCutIn.new(page, setup)
		Kind.RIPPLE, Kind.DARK_RIPPLE:
			out = Gen5TransitionRipple.new(page, setup)
		_:
			out = Gen5TransitionGrid.new(page, setup)
	out.kind = row.x as Kind
	out.number = row.y
	out.white = (look < FIRST_SCENE or look > LAST_SCENE[Gen5Layout.family(page.data.id)]) and look != CAVE and row.x not in DARK_ONES
	return out


static func row_of(family: StringName, look: int) -> Vector2i: ## A [enum Kind] and a number.
	var last: int = LAST_SCENE[family]
	if MODELS.has(look):
		return Vector2i(Kind.MODEL, MODELS[look])
	if OTHERS.has(look):
		return Vector2i(OTHERS[look], 0)
	if look == CAVE or look == SAND:
		return Vector2i(Kind.CUT_IN, last - 9 + look)
	if look <= last:
		return Vector2i(Kind.CUT_IN, SWAPPED.get(look, look - FIRST_SCENE) if family == Gen5Layout.SECOND else look - FIRST_SCENE)
	var later: Vector2i = LATER[mini(look - last, LATER.size()) - 1]
	return later + Vector2i(0, last - FIRST_SCENE + 1) if later.x == Kind.CUT_IN else later


func play(_look: int) -> void:
	leaves = WHITE if white else DARK
	leaves_below = leaves
	if battle.has("entry"):
		page.sounds.append({"kind": "push_music", "id": battle["entry"]["song"], "frames": 0})
	if kind != Kind.DARK_RIPPLE:
		await _flash_twice()
	await _show()


func _show() -> void: ## After the flashes.
	pass


func step() -> void:
	super()
	for blank: int in BLANKS:
		if fades.running():
			fades.step()
			top.brightness = fades.main
			page.bottom.brightness = fades.sub


func finish() -> void:
	super()
	if still != null:
		still.queue_free()


func shade(screens: int, from: int, to: int, slowness: int) -> void: ## `GFL_FadeSet`, and the wait for its end.
	fades.start(screens, from, to, slowness)
	await shaded()


func shaded() -> void:
	while fades.running():
		await ticked


func end(slowness: int) -> void: ## Both screens go to the colour that the battle comes out of.
	await shade(BOTH_WHITE if white else BOTH_BLACK, 0, Gen5FieldFade.FULL, slowness)


func keep(dim: bool = false) -> void:
	still = Gen5Still.of(top, dim)


func _flash_twice() -> void:
	for time: int in FLASHES:
		await shade(Gen5FieldFade.MAIN_WHITE, 0, Gen5FieldFade.FULL, 0)
		await shade(Gen5FieldFade.MAIN_WHITE, Gen5FieldFade.FULL, 0, 0)


func over(half_view: float, from: float, behind: Color) -> Gen5View: ## A scene in the picture's place, [param behind] it a colour, looked at from the front.
	var wall := Polygon2D.new()
	wall.polygon = PackedVector2Array([Vector2.ZERO, Vector2(Gen4Surface.SIZE.x, 0), Vector2(Gen4Surface.SIZE), Vector2(0, LINES)])
	wall.color = behind
	wall.z_index = OVER_ALL
	put(wall)
	var out := Gen5View.over(top, 0, half_view)
	out.z_index = OVER_ALL + 1
	out.camera.set_clip(Vector2(1.0, 1024.0))
	out.camera.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, from))
	_nodes.append(out)
	return out


func painted(cull: StringName, code: String) -> ShaderMaterial: ## What shows a part of the kept picture; [param code] is what its corners go through.
	var out := ShaderMaterial.new()
	out.shader = Shader.new()
	out.shader.code = PICTURE % [cull, NdsModelShader.EXACT + code]
	out.set_shader_parameter(&"seen", still.get_texture())
	return out
