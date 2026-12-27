class_name Gen4Rehearsal
extends SubViewport

## Draws once with each program that is given to it, one a frame and unseen. The engine compiles a program at its first
## drawing, a 3D one with several variants of its own whole scene shader however short ours is: a tenth of a second
## on a computer, 1.5 s on a virtual Android phone. A battle would stop for four of them, and a movie amid its music.

const EXTENT := Vector2i(8, 8)
const AWAY := Vector3(0.0, 0.0, -5.0) ## In sight of the camera.
const NUMBERS: Array[int] = [1, 3, 8] ## Of the translucent parts of Johto's models, beside 0.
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


static func for_game(game: StringName, begins: bool) -> Gen4Rehearsal: ## All 3D ones of a game, for a screen that says it is loading; with those of its opening when it [param begins].
	var out := Gen4Rehearsal.new()
	var johto: bool = Gen4Layout.family(game) == &"heartgold"
	out._add_scenes()
	out._add_models(true)
	out._add(NdsModelShader.beneath(), _corner())
	for kind: int in NdsModelShader.WAYS.size():
		out._add(NdsModelShader.program(kind, false, true), _corner())
	out._add(NdsEdgeLines.program(false), _corner())
	out._add(Gen4MapViewSky.program(), _corner())
	if johto:
		out._add(Gen4MapViewLamp.program(), _corner())
	if begins:
		out._add(Gen4StarterView.program(), _corner())
		if johto:
			out._add_blends()
	return _if_needed(out)


static func for_movie(jointed: bool) -> Gen4Rehearsal: ## [param jointed]: its models have joints, and its pictures blend into one another.
	var out := Gen4Rehearsal.new()
	out._add_scenes()
	out._add_models(jointed)
	if jointed:
		out._add_blends()
	return _if_needed(out)


static func before(page: Gen4MoviePage, jointed: bool) -> Gen4Rehearsal:
	var out: Gen4Rehearsal = for_movie(jointed) if DisplayServer.get_name() != "headless" else null
	if out != null:
		page.top.add_child(out)
	return out


static func _if_needed(out: Gen4Rehearsal) -> Gen4Rehearsal: ## Null when there is nothing to draw.
	if out._left.is_empty():
		out.free()
		return null
	return out


func _add_scenes() -> void: ## What a [Gen4Stage] draws with, and the lines around models.
	_add(NdsEdgeLines.program(true), _corner())
	for which: NdsParticleView.Pass in [NdsParticleView.Pass.LENS, NdsParticleView.Pass.MASK]:
		_add(NdsParticleView.program(which), _square())
	_add(Gen4Stage.program(), _corner())
	_add(Gen4Stage.mixer(), ColorRect.new())


func _add_models(jointed: bool) -> void:
	for kind: int in NdsModelShader.WAYS.size():
		_add(NdsModelShader.program(kind), _corner())
		if jointed:
			_add(NdsModelShader.program(kind, true), _corner())


func _add_blends() -> void:
	for number: int in NUMBERS:
		_add(Gen4ModelBody.program(NdsModelShader.program(NdsModelMesh.BLENDED, true), number), _corner())
	_add(Gen4Afterimage.mixer(), ColorRect.new())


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
