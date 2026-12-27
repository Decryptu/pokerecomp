class_name NdsRehearsal
extends SubViewport

## Draws once with each program that is given to it, one a frame and unseen. The engine compiles a program at its first
## drawing, a 3D one with several variants of its own whole scene shader however short ours is: a tenth of a second
## on a computer, 1.5 s on a virtual Android phone. A battle would stop for four of them, and a movie amid its music.

const EXTENT := Vector2i(8, 8)
const AWAY := Vector3(0.0, 0.0, -5.0) ## In sight of the camera.
const AROUND := AABB(-Vector3.ONE, Vector3.ONE * 2.0)

static var _known: Dictionary[Shader, bool] = {} ## Drawn with before: once in a session is enough.

var _camera := Camera3D.new()
var _left: Array[Node] = []
var _drawn: Node
var _over: bool = false


func _init() -> void:
	own_world_3d = true
	transparent_bg = true
	handle_input_locally = false
	size = EXTENT
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_camera)


static func _if_needed(out: NdsRehearsal) -> NdsRehearsal: ## Null when there is nothing to draw.
	if out._left.is_empty():
		out.free()
		return null
	return out


func _add_grounds() -> void: ## What the overworld draws with.
	_add_models(true)
	_add(NdsModelShader.beneath(), _corner())
	for kind: int in NdsModelShader.WAYS.size():
		_add(NdsModelShader.program(kind, false, true), _corner())
	_add(NdsEdgeLines.program(false), _corner())


func _add_particles() -> void:
	for which: NdsParticleView.Pass in [NdsParticleView.Pass.LENS, NdsParticleView.Pass.MASK]:
		_add(NdsParticleView.program(which), _square())


func _add_models(jointed: bool) -> void:
	for kind: int in NdsModelShader.WAYS.size():
		_add(NdsModelShader.program(kind), _corner())
		if jointed:
			_add(NdsModelShader.program(kind, true), _corner())


func _add(shader: Shader, thing: Node) -> void:
	if _known.has(shader):
		thing.free()
		return
	var paint := ShaderMaterial.new()
	paint.shader = shader
	if thing is GeometryInstance3D:
		(thing as GeometryInstance3D).material_override = paint
		(thing as GeometryInstance3D).custom_aabb = AROUND
		(thing as GeometryInstance3D).position = AWAY
	else:
		(thing as ColorRect).material = paint
		(thing as ColorRect).size = EXTENT
	_left.append(thing)


static func _corner() -> MeshInstance3D: ## A triangle that is a point.
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var out := MeshInstance3D.new()
	out.mesh = mesh
	return out


static func _square() -> MultiMeshInstance3D: ## Particles are drawn by another variant of their program.
	var out := MultiMeshInstance3D.new()
	out.multimesh = NdsParticleView.squares(QuadMesh.new(), 1)
	out.multimesh.visible_instance_count = 1
	return out


func _process(_delta: float) -> void:
	if _drawn != null:
		_drawn.queue_free()
	_over = _left.is_empty()
	_drawn = _left.pop_front() if not _over else null
	if _over:
		render_target_update_mode = SubViewport.UPDATE_DISABLED
		set_process(false)
	else:
		_known[_shader_of(_drawn)] = true
		add_child(_drawn)


static func _shader_of(thing: Node) -> Shader:
	var paint: Material = (thing as GeometryInstance3D).material_override if thing is GeometryInstance3D else (thing as ColorRect).material
	return (paint as ShaderMaterial).shader


func left() -> int: ## How many are still to be drawn.
	return _left.size()


func goes_on() -> bool: ## Unless nobody shows it.
	return is_inside_tree() and not _over


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for thing: Node in _left:
			thing.free()
