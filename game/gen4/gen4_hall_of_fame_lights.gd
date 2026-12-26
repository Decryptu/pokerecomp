class_name Gen4HallOfFameLights
extends Node2D

## The beams that sweep behind a Hall of Fame's team and the confetti that falls through them, background 0
## of the ceremony (`ov86_0223CB74` and `HallOfFame_DoConfettiAnimation`). The camera is made but never
## used, so the screen shows what lies within one unit of the middle, flat. The beams stand at depth 0,
## where a piece of paper is cut into what is seen before them and what is behind.

const UNIT: float = 4096.0
const STARTS: Array[int] = [20, 60, 40, 140, 120, 160] ## Degrees.
const ACROSS: Array[int] = [-2925, -1757, -586, 586, 1757, 2925]
const SPEEDS: Array[int] = [0xC00, 0xB00, 0xA00] ## 4096ths of a degree, sixty times a second.
const TURNS := Vector2i(10, 170)
const REACH: float = 2.5
const BEAM_COLOURS: Array[Vector3i] = [Vector3i(31, 31, 12), Vector3i(31, 31, 16), Vector3i(31, 28, 8)]
const PAPERS: int = 48
const SEED: int = 13716
const PAPER := Vector2(156, 205) ## Half its size.
const FALL: int = 85
const LOW: int = -4096
const COLOURS: Array[Vector3i] = [
	Vector3i(16, 28, 21), Vector3i(31, 16, 29), Vector3i(8, 8, 31), Vector3i(6, 31, 31), Vector3i(31, 31, 0), Vector3i(9, 31, 0), Vector3i(31, 18, 0), Vector3i(22, 0, 31),
]
const DIFFUSE: float = 20.0 / 31.0
const WHITE_LIGHT: float = 11.0 / 31.0
const UP := Vector3(0, 0.70710678, -0.70710678) ## The first light's way; the second's is the opposite.
const SIGHT := Vector3(0, 0, -1)
const BEAMS: String = """
shader_type canvas_item;
render_mode unshaded;

const float PART = 17.0 / 32.0; // Polygon alpha 16.
uniform vec4 beams[6]; // Foot, then tip.
uniform vec3 tints[6];
uniform vec2 halves; // Half as wide at the foot, and at the tip.
varying vec2 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	COLOR = vec4(0.0);
	for (int index = 0; index < 6; index++) {
		vec4 beam = beams[index];
		float up = (at.y - beam.y) / (beam.w - beam.y);
		if (up >= 0.0 && up < 1.0 && abs(at.x - mix(beam.x, beam.z, up)) < mix(halves.x, halves.y, up)) {
			COLOR = vec4(COLOR.a > 0.0 ? mix(COLOR.rgb, tints[index], PART) : tints[index], PART);
		}
	}
}
"""
const HALVES := Vector2(80, 576)

static var _program: Shader

var falling: bool = false ## Whether there is confetti.
var _angles: Array[int] = []
var _speeds: Array[int] = []
var _places: Array[Vector3i] = []
var _turns: Array[Vector3i] = []
var _spins: Array[Vector3i] = []
var _behind := Node2D.new()
var _beams := Node2D.new()
var _before := Node2D.new()
var _ends := PackedVector4Array()


func _init(pace: int = 1) -> void: ## [param pace] is how many times as quick as Sinnoh's its beams are.
	for index: int in STARTS.size():
		_angles.append(STARTS[index] * int(UNIT))
		_speeds.append(SPEEDS[index % SPEEDS.size()] * pace)
	_scatter()
	if _program == null:
		_program = Shader.new()
		_program.code = BEAMS
	var paint := ShaderMaterial.new()
	paint.shader = _program
	var tints := PackedVector3Array()
	for index: int in STARTS.size():
		tints.append(Vector3(BEAM_COLOURS[index % BEAM_COLOURS.size()]) / 31.0)
	paint.set_shader_parameter(&"tints", tints)
	paint.set_shader_parameter(&"halves", HALVES / UNIT * Gen4Surface.SIZE.x / 2.0)
	_ends.resize(STARTS.size())
	_beams.material = paint
	_beams.draw.connect(func() -> void: _beams.draw_rect(Rect2(Vector2.ZERO, Gen4Surface.SIZE), Color.WHITE))
	for node: Node2D in [_behind, _beams, _before]:
		add_child(node)


func over(surface: Gen4Surface, priority: int) -> Gen4HallOfFameLights:
	z_index = Gen4Surface.plane(priority, Gen4Surface.LAYERS - 1)
	surface.add_child(self)
	return self


func _scatter() -> void:
	var random := Gen3Random.new()
	random.value = SEED
	for index: int in PAPERS:
		var at := Vector3i(LOW + random.next() % 8192, -LOW + random.next() % 8192, -328 + random.next() % 656)
		_places.append(at - Vector3i(int(PAPER.x), int(PAPER.y), 0))
		var spin := Vector3i.ZERO
		for corner: int in 4: # Each corner draws a new one, and the last stays.
			spin = Vector3i(512 + random.next() % 512, 512 + random.next() % 512, 512 + random.next() % 512)
		_spins.append(spin)
		_turns.append(spin * (random.next() & 7))


func sweep() -> void: ## Once for each vertical blank.
	for index: int in _angles.size():
		_angles[index] += _speeds[index]
		if _angles[index] >= TURNS.y * int(UNIT) if _speeds[index] > 0 else _angles[index] <= TURNS.x * int(UNIT):
			_speeds[index] = -_speeds[index]


func fall() -> void: ## Once a step.
	if not falling:
		return
	for index: int in PAPERS:
		_places[index].y -= FALL
		if _places[index].y + int(PAPER.y) * 2 <= LOW:
			_places[index].y -= LOW * 2
		_turns[index] += _spins[index]


static func seen(at: Vector3) -> Vector2: ## On the screen.
	return Vector2(1.0 + at.x, 1.0 - at.y) * Vector2(Gen4Surface.SIZE) / 2.0


func beam(index: int) -> Vector4: ## Its foot and its tip, on the screen.
	var angle: float = deg_to_rad(_angles[index] >> 12)
	var foot := Vector3(ACROSS[index] / UNIT, -1.0, 0.0)
	var from: Vector2 = seen(foot)
	var to: Vector2 = seen(foot + Vector3(cos(angle), sin(angle), 0.0) * REACH)
	return Vector4(from.x, from.y, to.x, to.y)


func flush() -> void:
	for index: int in _angles.size():
		_ends[index] = beam(index)
	(_beams.material as ShaderMaterial).set_shader_parameter(&"beams", _ends)
	if falling:
		_draw_papers()


func _draw_papers() -> void:
	var sides: Array[Node2D] = [_behind, _before]
	for side: int in sides.size():
		var points := PackedVector2Array()
		var colours := PackedColorArray()
		var order := PackedInt32Array()
		for index: int in PAPERS:
			var turned := Basis(Vector3.RIGHT, _angle(_turns[index].x)) * Basis(Vector3.UP, _angle(_turns[index].y)) * Basis(Vector3.BACK, _angle(_turns[index].z))
			var part: PackedVector3Array = _part(turned, Vector3(_places[index]) / UNIT, side == 1)
			var colour: Color = _lit(COLOURS[index % COLOURS.size()], turned * SIGHT)
			for corner: int in part.size():
				if corner >= 2:
					order.append_array([points.size() - corner, points.size() - 1, points.size()])
				points.append(seen(part[corner]))
				colours.append(colour)
		RenderingServer.canvas_item_clear(sides[side].get_canvas_item())
		if not order.is_empty():
			RenderingServer.canvas_item_add_triangle_array(sides[side].get_canvas_item(), order, points, colours)


static func _angle(units: int) -> float:
	return (units & 0xFFFF) * TAU / 65536.0


static func _part(turned: Basis, at: Vector3, nearer: bool) -> PackedVector3Array: ## What of a piece of paper is before the beams, or behind them.
	var out := PackedVector3Array()
	var way: float = -1.0 if nearer else 1.0
	var half: Vector2 = PAPER / UNIT
	var corners: Array[Vector3] = [Vector3(-half.x, -half.y, 0), Vector3(half.x, -half.y, 0), Vector3(half.x, half.y, 0), Vector3(-half.x, half.y, 0)]
	for index: int in corners.size():
		var from: Vector3 = turned * corners[index] + at
		var to: Vector3 = turned * corners[(index + 1) % corners.size()] + at
		if from.z * way >= 0.0:
			out.append(from)
		if from.z * way * (to.z * way) < 0.0:
			out.append(from.lerp(to, from.z / (from.z - to.z)))
	return out


static func _lit(own: Vector3i, normal: Vector3) -> Color: ## It glows in its own colour, with a white light from below and one of its own from above.
	var colour: Vector3 = Vector3(own) / 31.0
	var sum: Vector3 = colour + Vector3.ONE * WHITE_LIGHT * _level(UP, normal) + colour * _level(-UP, normal)
	return Color(minf(sum.x, 1.0), minf(sum.y, 1.0), minf(sum.z, 1.0))


static func _level(way: Vector3, normal: Vector3) -> float:
	var shine: float = maxf(-(way + SIGHT).normalized().dot(normal), 0.0)
	return DIFFUSE * maxf(-way.dot(normal), 0.0) + clampf(2.0 * shine * shine - 1.0, 0.0, 1.0)
