class_name Gen5TransitionModel
extends Gen5Transition

## The transitions that wrap the screen's picture around a model and move that (`encounter_effect_model.c`).

const MODELS_OF: StringName = &"encounter_effect"
const SEEN_FROM: float = 528.0
const HALF_VIEW: float = 20.0
const LAST_FRAMES: int = 20 ## The fade begins so long before the end.
const SLOWNESS: int = 3
const GREY := Color(16.0 / 31.0, 16.0 / 31.0, 16.0 / 31.0)
const ZOROARK: int = 11
const CALL: StringName = &"SEQ_SE_ZORO_01"
const TEXEL: String = "highp vec4 colour = texelFetch(palettes, ivec2(value, style.x), 0);" ## In the models' shader.
const SEEN: String = "highp vec4 colour = vec4(texture(kept, texel / vec2(256.0, 192.0)).rgb, 1.0);"
const UNIFORM: String = "uniform highp sampler2D atlas"

static var _programs: Dictionary[Shader, Shader] = {}


func _show() -> void:
	keep()
	await wait(1)
	var view: Gen5View = over(HALF_VIEW, SEEN_FROM, GREY)
	var body: Gen4ModelBody = view.add(page.files, MODELS_OF, number, [number - 1])
	body.place.rotation.x = PI / 2.0
	view.light([Vector3.FORWARD])
	for part: Gen4ModelBody.Part in body.parts:
		for made: ShaderMaterial in part.materials:
			made.shader = _with_picture(made.shader)
			made.set_shader_parameter(&"kept", still.get_texture())
	if number == ZOROARK:
		page.sound(CALL)
	var frames: int = body.joints.frames
	for frame: int in range(1, frames + 1):
		if frame > frames - LAST_FRAMES and not fades.running() and fades.main == 0:
			end(SLOWNESS)
		Gen5View.hold(body, frame)
		body.pose(view.camera.basis)
		await ticked
	await shaded()


static func _with_picture(plain: Shader) -> Shader:
	if not _programs.has(plain):
		var out := Shader.new()
		out.code = plain.code.replace(TEXEL, SEEN).replace(UNIFORM, "uniform highp sampler2D kept : filter_nearest, repeat_disable;\n" + UNIFORM)
		_programs[plain] = out
	return _programs[plain]
