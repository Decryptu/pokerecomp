class_name Gen4MovieRehearsal
extends SubViewport

## Draws once with each program an opening movie needs, one a frame and unseen, before the movie begins: a program is
## compiled at its first drawing, which takes up to a tenth of a second and would come in the middle of the music.

const EXTENT := Vector2i(8, 8)
const AWAY := Vector3(0.0, 0.0, -5.0) ## In sight of the camera.
const NUMBERS: Array[int] = [1, 3, 8] ## Of the translucent parts of Johto's models, beside 0.
const AROUND := AABB(-Vector3.ONE, Vector3.ONE * 2.0)

static var _known: Dictionary[Shader, bool] = {} ## Drawn with before: once in a session is enough.

var _camera := Camera3D.new()
var _left: Array[Node] = []
var _drawn: Node
var _over: bool = false


func _init(jointed: bool) -> void: ## [param jointed]: its models have joints, and its pictures blend into one another.
	own_world_3d = true
	transparent_bg = true
	handle_input_locally = false
	size = EXTENT
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_camera)
	for kind: int in NdsModelShader.WAYS.size():
		_add(NdsModelShader.program(kind), _corner())
		if jointed:
			_add(NdsModelShader.program(kind, true), _corner())
	_add(NdsEdgeLines.program(true), _corner())
	for which: NdsParticleView.Pass in [NdsParticleView.Pass.LENS, NdsParticleView.Pass.FIRST, NdsParticleView.Pass.MASK]:
		_add(NdsParticleView.program(which), _square())
	_add(Gen4Stage.program(), _corner())
	_add(Gen4Stage.mixer(), ColorRect.new())
	if jointed:
		for number: int in NUMBERS:
			_add(Gen4ModelBody.program(NdsModelShader.program(NdsModelMesh.BLENDED, true), number), _corner())
		_add(Gen4Afterimage.mixer(), ColorRect.new())


static func before(page: Gen4MoviePage, jointed: bool) -> Gen4MovieRehearsal: ## Null when there is nothing to draw.
	if DisplayServer.get_name() == "headless":
		return null
	var out := Gen4MovieRehearsal.new(jointed)
	if out._left.is_empty():
		out.free()
		return null
	page.top.add_child(out)
	return out


func _add(shader: Shader, thing: Node) -> void:
	if _known.has(shader):
		thing.free()
		return
	_known[shader] = true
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
		add_child(_drawn)


func goes_on() -> bool: ## Unless nobody shows the page.
	return is_inside_tree() and not _over


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for thing: Node in _left:
			thing.free()
