class_name Gen4CreditsMeteor
extends RefCounted

## The shooting star of Platinum's credits by night (`ECNightScene_UpdateMeteorAnim`): falls through the top screen as it
## brightens, then through the bottom one as it goes out. Seen through, the two shares need not make a whole.

const FROM: Dictionary = {7200: Vector2i(200, 0), 7380: Vector2i(144, 0), 7440: Vector2i(180, 0)} ## By the step it starts on.
const FALL := Vector2i(-24576, 53248) ## 4096ths of a dot a step.
const FALLEN: int = 224
const ABOVE: int = -32
const MOST: int = 31
const FADE: int = 3
const WHOLE: float = 16.0
const PLAIN: String = "render_mode unshaded;"
const SUMMED: String = "render_mode unshaded, blend_premul_alpha;\nuniform vec2 parts;"
const PLAIN_END: String = "COLOR.a = index == 0 ? 0.0 : COLOR.a;"
const SUMMED_END: String = "COLOR = index == 0 ? vec4(0.0) : vec4(COLOR.rgb * parts.x, 1.0 - parts.y);"

static var _shader: Shader

var sprites: Array[Gen4Sprite] ## On the top screen and on the bottom one.
var _paints: Array[ShaderMaterial] = []
var _screen: int = 0
var _at: Vector2i
var _parts := Vector2i.ZERO ## Of its own colours, and of what is under it.
var _falls: bool = false


func _init(shown: Array[Gen4Sprite]) -> void:
	sprites = shown
	for sprite: Gen4Sprite in sprites:
		_paints.append(see_through(sprite))
		sprite.speed = Gen4Sprite.SPEED
		sprite.visible = false


static func see_through(sprite: Gen4Sprite) -> ShaderMaterial: ## `GX_OAM_MODE_XLU`; what [method show_parts] says is then seen of it.
	if _shader == null:
		_shader = Shader.new()
		_shader.code = Gen4Palette.INDEXED.replace(PLAIN, SUMMED).replace(PLAIN_END, SUMMED_END)
	var out := ShaderMaterial.new()
	out.shader = _shader
	out.set_shader_parameter(&"colours", sprite.palette.texture)
	out.set_shader_parameter(&"first", sprite.row * Gen4Palette.ROW)
	sprite.material = out
	return out


static func show_parts(paint: ShaderMaterial, parts: Vector2i) -> void: ## Sixteenths of the sprite and of what is under it, anything over the whole being the whole.
	paint.set_shader_parameter(&"parts", Vector2(minf(parts.x / WHOLE, 1.0), minf(parts.y / WHOLE, 1.0)))


func step(frames: int) -> void:
	if FROM.has(frames):
		_begin(0, (FROM[frames] as Vector2i) * NdsFixed.ONE)
		_parts = Vector2i(0, MOST)
	if not _falls:
		return
	var way: int = FADE if _screen == 0 else -FADE
	_parts = Vector2i(clampi(_parts.x + way, 0, MOST), clampi(_parts.y - way, 0, MOST))
	show_parts(_paints[_screen], _parts)
	_at += FALL
	sprites[_screen].position = Vector2(_at.x >> NdsFixed.SHIFT, _at.y >> NdsFixed.SHIFT)
	sprites[_screen].step()
	if _at.y >> NdsFixed.SHIFT > FALLEN:
		sprites[_screen].visible = false
		if _screen == 0:
			_begin(1, Vector2i(_at.x, ABOVE * NdsFixed.ONE))
		else:
			_falls = false


func _begin(screen: int, at: Vector2i) -> void:
	_falls = true
	_screen = screen
	_at = at
	sprites[1 - screen].visible = false
	sprites[screen].visible = true
	sprites[screen].position = Vector2(_at.x >> NdsFixed.SHIFT, _at.y >> NdsFixed.SHIFT)
