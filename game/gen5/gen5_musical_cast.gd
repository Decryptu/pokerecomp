class_name Gen5MusicalCast
extends RefCounted

## A Musical's performers as they are seen, with their shadows, props and sparkles: the nearest over the others, all in front of the scenery.

const ARCHIVE: StringName = &"musical"
const SHADOW: int = 29
const SHADOW_SIZE := Vector2(0.5, 0.375)
const SHADOW_ALPHA: float = 30.0 / 31.0
const SPARKLES := Vector2i(53, 54) ## Of a prop, and of an appeal, which has
const APPEAL_KINDS: int = 3
const APPEAL_ABOVE: float = 32.0
const APPEAL_DEPTH: float = 180.0
const DOTS: float = 16.0 ## To a unit.
const TALL: float = 6.0 ## Units, half of the screen.
const EYE: float = 301.0
const PRIORITY: int = 3 ## The scenery's.
const APART: float = 1e-4 ## Of two as near as each other, the second is nearer.
const FIRST: int = 31 ## `z_index` just before it.

var performers: Array[Gen5MusicalPerformer] = []
var _surface: Gen4Surface
var _files: Gen4Files
var _wardrobe: Gen5Wardrobe
var _bodies: Array[Array] = [] ## Of each performer, its front and its back,
var _shadows: Array[Sprite2D] = []
var _props: Array[Dictionary] = [] ## and its props' pictures.
var _sparkles: Dictionary = {} ## By performer, or null for the appeals: `[a Gen5View, an NdsParticles, an NdsParticleView]`.


func _init(surface: Gen4Surface, data: GameData, rows: Array) -> void: ## [param rows] as [Gen5MusicalShow] has them.
	_surface = surface
	_files = data.gen4_files()
	_wardrobe = Gen5Wardrobe.new(_files)
	var shadow: ImageTexture = ImageTexture.create_from_image(NdsTexture.open(_files.unpacked(ARCHIVE, SHADOW)).image(0, 0))
	for place: int in rows.size():
		_add(data, rows[place], place, shadow)
	_sparkles[null] = _sparkle(SPARKLES.y)


func _add(data: GameData, row: Dictionary, place: int, shadow: Texture2D) -> void:
	var who := Gen5MusicalPerformer.new()
	var species: Dictionary = data.species(int(row["species"]))
	who.at.z -= place * Gen5MusicalPerformer.START_APART
	who.one_way = species.get("no_flip", false)
	who.stiff = species.get("no_bounce", false)
	who.size = Gen5MusicalPerformer.size_of(int(row["species"]))
	who.points = int(row["points"])
	who.habit = int(row["use"])
	who.wear(row["worn"], _wardrobe)
	var mon: Dictionary = row.merged({"gender": int(row["sex"])})
	var bodies: Array[Gen5Sprite] = []
	for back: bool in [false, true] as Array[bool]:
		var body: Gen5Sprite = Gen5Sprite.on(_surface, Gen5Pics.costumed(data, mon, back), Vector2i.ZERO)
		body.speed = 0
		who.sides.append(body.puppet)
		bodies.append(body)
	_bodies.append(bodies)
	_shadows.append(_picture(shadow))
	_shadows[-1].modulate.a = SHADOW_ALPHA
	_shadows[-1].scale = SHADOW_SIZE
	var props: Dictionary = {}
	for prop: Gen5MusicalPerformer.Prop in who.props:
		props[prop] = _picture(_wardrobe.picture(prop.number))
	_props.append(props)
	performers.append(who)


func _picture(shown: Texture2D) -> Sprite2D:
	var out := Sprite2D.new()
	out.texture = shown
	out.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_surface.add_child(out)
	return out


static func view_of(surface: Gen4Surface) -> Gen5View: ## The stage's own camera.
	var out: Gen5View = Gen5View.over(surface, PRIORITY)
	out.camera.near = 1.0
	out.camera.far = 1000.0
	out.camera.distance = TALL
	out.camera.half_view = PI / 4.0
	out.camera.set_flat(true)
	return out


static func eye(scroll: int) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(scroll / DOTS + TALL * 4.0 / 3.0, TALL, EYE))


static func _spot(at: Vector3) -> Vector3:
	return Vector3(at.x / DOTS, (Gen4Surface.SIZE.y - at.y) / DOTS, at.z)


func _sparkle(member: int) -> Array:
	var view: Gen5View = view_of(_surface)
	var particles := NdsParticles.new(NdsParticleFile.open(_files.unpacked(ARCHIVE, member)))
	var drawn := NdsParticleView.new(particles)
	view.place(drawn)
	return [view, particles, drawn]


func appeal(place: int) -> void:
	var at: Vector3 = performers[place].at
	for kind: int in APPEAL_KINDS:
		(_sparkles[null][1] as NdsParticles).emit(kind, _spot(Vector3(at.x, at.y - APPEAL_ABOVE, APPEAL_DEPTH)))


func tick() -> void:
	for who: Gen5MusicalPerformer in performers:
		who.tick()
		_tend(who)
	for sparkle: Array in _sparkles.values():
		(sparkle[1] as NdsParticles).step()


func _tend(who: Gen5MusicalPerformer) -> void: ## The sparkles of its prop.
	var wanted: bool = who.used != null and who.used.effect == Gen5MusicalPerformer.Effect.SPARKLE
	if wanted and not _sparkles.has(who):
		_sparkles[who] = _sparkle(SPARKLES.x)
		(_sparkles[who][1] as NdsParticles).emit(0, _spot(_glitter(who)))
	elif wanted:
		for emitter: NdsParticles.Emitter in (_sparkles[who][1] as NdsParticles).emitters:
			emitter.at = _spot(_glitter(who))
	elif _sparkles.has(who):
		(_sparkles[who][0] as Gen5View).queue_free()
		_sparkles.erase(who)


static func _glitter(who: Gen5MusicalPerformer) -> Vector3: ## Where its prop is, or would be.
	return who.used.at + Vector3(0.0, 0.0, 1.0) if who.used.seen else who.at + Vector3(0.0, 0.0, Gen5MusicalPerformer.HIDDEN_DEPTH)


func show(scroll: int) -> void:
	var order: Array[Array] = [] ## `[how near, what]`
	var away := Vector2(-scroll, 0.0)
	for place: int in performers.size():
		performers[place].hang()
		_place(place, away, order)
	for owner: Variant in _sparkles:
		var sparkle: Array = _sparkles[owner]
		(sparkle[2] as NdsParticleView).draw(eye(scroll))
		(sparkle[0] as Gen5View).see_from(eye(scroll))
		(sparkle[0] as Gen5View).step()
		(sparkle[0] as Gen5View).camera.transform = eye(scroll)
		order.append([APPEAL_DEPTH if owner == null else _glitter(owner).z, sparkle[0]])
	for index: int in order.size():
		order[index][0] += index * APART
	order.sort_custom(func(one: Array, other: Array) -> bool: return one[0] < other[0])
	for index: int in order.size():
		(order[index][1] as Node2D).z_index = FIRST + index


func _place(place: int, away: Vector2, order: Array[Array]) -> void:
	var who: Gen5MusicalPerformer = performers[place]
	_shadows[place].visible = who.shown
	_shadows[place].position = Vector2(who.at.x, who.at.y) + away
	order.append([0.0, _shadows[place]])
	for side: int in 2:
		var body: Gen5Sprite = _bodies[place][side]
		body.visible = who.shown and side == int(not who.front)
		body.transform = Transform2D(0.0, away) * who.lie
		body.queue_redraw()
		order.append([who.at.z, body])
	for prop: Gen5MusicalPerformer.Prop in who.props:
		var picture: Sprite2D = _props[place][prop]
		picture.visible = prop.seen
		picture.position = prop.middle() + away
		picture.rotation = prop.turn * Gen5Puppet.TURN
		picture.scale = prop.size
		order.append([prop.at.z, picture])
