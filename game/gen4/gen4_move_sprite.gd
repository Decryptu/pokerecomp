class_name Gen4MoveSprite
extends Gen4Sprite

## A flat sprite of a move animation: a picture of its own, or a copy of a battler that can be seen
## through. It is moved with the names a [Gen4BattleMon] has.

const CODE: String = """
shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;

uniform sampler2D colours : filter_nearest;
uniform int first = 0;
uniform vec2 parts = vec2(1.0, 0.0); // Of its own colours, and of what is under it.
uniform float grain = 1.0;
uniform vec4 hole = vec4(0.0); // From its middle: the corners of a window it is not seen in.
varying vec2 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	vec2 size = vec2(textureSize(TEXTURE, 0));
	int index = int(texelFetch(TEXTURE, ivec2(floor(floor(UV * size / grain) * grain)), 0).r * 255.0 + 0.5);
	if (index == 0 || all(greaterThan(at, hole.xy)) && all(lessThan(at, hole.zw))) {
		discard;
	}
	COLOR = vec4(texelFetch(colours, ivec2(index + first, 0), 0).rgb * parts.x, 1.0 - parts.y);
}
"""
const LAST: int = 255 ## The farthest priority among sprites.
const RANKS: int = 45
const FARTHEST: int = 3

static var _program: Shader

var centre := Vector2i.ZERO:
	set(value):
		centre = value
		_turn_round()
		if hole.has_area():
			_paint.set_shader_parameter(&"hole", Vector4(hole.position.x, hole.position.y, hole.end.x, hole.end.y) - Vector4(value.x, value.y, value.x, value.y))
var stretch := Vector2i(Gen4MoveMotion.WHOLE, Gen4MoveMotion.WHOLE):
	set(value):
		stretch = value
		_turn_round()
var turn: int = 0: ## In [constant Gen4MoveMotion.TURN]s, clockwise.
	set(value):
		turn = value
		_turn_round()
var pivot := Vector2i.ZERO ## From its middle: what it is turned and stretched about from the next change on.
var away: bool = false: ## Not shown.
	set(value):
		away = value
		visible = not value
var clear: bool = false: ## `GX_OAM_MODE_XLU`.
	set(value):
		clear = value
		_show_parts()
var weights := Vector2(1.0, 0.0): ## What the hardware's one blending gives those that are [member clear].
	set(value):
		weights = value
		_show_parts()
var grain: int = 1: ## The size of a mosaic's squares.
	set(value):
		grain = value
		_paint.set_shader_parameter(&"grain", float(value))
var hole := Rect2i() ## Of the screen, where it is not seen from its next move on.
var plain: PackedByteArray ## Its palette as it was loaded, for a fade to start from.
var plane: int = 1
var behind: int = 0 ## How much farther all planes are: a contest's Pokemon stand one behind a battle's.
var _paint := ShaderMaterial.new()


func _init(from: Gen4Cells, with: Gen4Palette, number: int = 0) -> void:
	if _program == null:
		_program = Shader.new()
		_program.code = CODE
	_paint.shader = _program
	palette = with
	plain = with.bytes.duplicate()
	_paint.set_shader_parameter(&"colours", with.texture)
	material = _paint
	show_cells(from, number)


func _turn_round() -> void:
	var how := Transform2D(turn * TAU / Gen4MoveMotion.TURN, Vector2(stretch) / Gen4MoveMotion.WHOLE, 0.0, Vector2.ZERO)
	how.origin = Vector2(centre) + Vector2(pivot) - how * Vector2(pivot)
	transform = how


func recolour(colours: PackedByteArray) -> void: ## For good: a fade starts from these.
	plain = colours
	palette.put(colours)


func _show_parts() -> void:
	_paint.set_shader_parameter(&"parts", weights if clear else Vector2(1.0, 0.0))


func rank(priority: int, over: int = plane) -> void: ## Among the sprites of background priority [param over]; a lower one is nearer.
	plane = over
	z_index = Gen4Surface.depth(mini(over + behind, FARTHEST), priority * RANKS / LAST)


func blend(sixteenths: int, colour: Color) -> void:
	palette.blend(0, plain.size() / 4, colour, sixteenths, plain)


func flush() -> void:
	palette.flush()
