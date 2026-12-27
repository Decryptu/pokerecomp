class_name Gen5EffectActors
extends RefCounted

## The flat sprites of a battle's animations, over its scene: pictures from [constant ARCHIVE] and the ball
## that is thrown (`btlv_clact.c`).

const ARCHIVE: StringName = &"batt_bg"
const MOST: int = 3
const PRIORITY: int = 1
const NONE_BALL: int = 4 ## What a Pokémon of no ball is taken for,
const DREAM_PICTURE: int = 17 ## and which picture comes after the last of the older ones.
const BALLS: Dictionary[StringName, int] = {&"black": 129, &"black2": 231}
enum Part { CHARACTERS, COLOURS, CELLS, MOTION }

class Actor:
	extends RefCounted
	var sprite: Gen4Sprite
	var colours: PackedByteArray
	var fade: Gen5Fade
	var place: Gen5Drift
	var scale: Gen5Drift
	var at: Vector3i
	var size := Vector3i.ONE * NdsFixed.ONE


	func _init(shown: Gen4Sprite, bytes: PackedByteArray, there: Vector2i) -> void:
		sprite = shown
		colours = bytes
		sprite.palette = Gen4Palette.new()
		sprite.palette.put(colours)
		fade = Gen5Fade.new(func(now: Gen5Fade) -> void: sprite.palette.put(now.blend(colours)), Gen5Fade.PALETTES)
		at = Vector3i(there.x, there.y, 0) * NdsFixed.ONE


	func tick() -> void:
		if place != null:
			at = place.tick(at)
			place = null if place.done else place
			sprite.position = Vector2(at.x >> NdsFixed.SHIFT, at.y >> NdsFixed.SHIFT)
		if scale != null:
			size = scale.tick(size)
			scale = null if scale.done else scale
			sprite.enlarged = Vector2(size.x, size.y) / NdsFixed.ONE
		fade.tick()
		sprite.advance(1.0)
		sprite.palette.flush()


var _machine: Gen5EffectMachine
var _actors: Dictionary[int, Actor] = {} ## By the number a script gives them.


func _init(machine: Gen5EffectMachine) -> void:
	_machine = machine


func add(with: PackedInt32Array) -> void:
	_put(with[0], PackedInt32Array([with[1], with[1] + 1, with[1] + 2, with[1] + 3]), _spot(with[2]) + Vector2i(with[3], with[4]), with.slice(5))


func add_ball(with: PackedInt32Array) -> void:
	var first: int = BALLS[Gen5Layout.family(_machine.view.data.id)]
	var ball: int = _machine.ball()
	if ball > Gen5EffectEmitters.CHERISH_BALL:
		ball = DREAM_PICTURE
	_put(with[0], PackedInt32Array([first + ball * 2, first + ball * 2 + 1, first, first + 1]), _spot(with[1], Vector3i(with[2], with[3], 0)), with.slice(4))


func _spot(whose: int, by: Vector3i = Vector3i.ZERO) -> Vector2i:
	var place: int = _machine.targets.one(whose)
	return _machine.view.seen_at(place, by) if place != Gen5EffectTargets.NONE else Vector2i.ZERO


func _put(index: int, members: PackedInt32Array, seen: Vector2i, large: PackedInt32Array) -> void:
	if _actors.size() >= MOST:
		return
	remove(PackedInt32Array([index]))
	var files: Gen4Files = _machine.view.files
	var cells := Gen4Cells.from_bytes(files.unpacked(ARCHIVE, members[Part.CHARACTERS]), files.unpacked(ARCHIVE, members[Part.CELLS]), files.unpacked(ARCHIVE, members[Part.MOTION]))
	var sprite: Gen4Sprite = _machine.view.page.top.sprite(cells.one_row(), 0, seen, PRIORITY)
	var actor := Actor.new(sprite, Nds2d.palette(files.unpacked(ARCHIVE, members[Part.COLOURS])).slice(0, Gen4Palette.ROW * 4), seen)
	if large[0] != 0 or large[1] != 0:
		actor.size = Vector3i(large[0], large[1], NdsFixed.ONE)
		sprite.enlarged = Vector2(large[0], large[1]) / NdsFixed.ONE
	_actors[index] = actor


func move(with: PackedInt32Array) -> void:
	var actor: Actor = _actors.get(with[0])
	if actor != null:
		var to: Vector3i = Vector3i(with[2], with[3], 0) * NdsFixed.ONE + (actor.at if with[1] == Gen5Drift.Way.STEP else Vector3i.ZERO)
		actor.place = Gen5Drift.new(with[1], actor.at, to, with[4], with[5], with[6])


func resize(with: PackedInt32Array) -> void:
	var actor: Actor = _actors.get(with[0])
	if actor != null:
		actor.size = Vector3i.ONE * NdsFixed.ONE
		actor.scale = Gen5Drift.new(with[1], actor.size, Vector3i(with[2], with[3], NdsFixed.ONE), with[4], with[5], with[6])


func play(with: PackedInt32Array) -> void:
	if _actors.has(with[0]):
		_actors[with[0]].sprite.play(with[1], true)


func fade(with: PackedInt32Array) -> void:
	if _actors.has(with[0]):
		_actors[with[0]].fade.start(with[1], with[2], with[3], Gen5Fade.colour_of(with[4]))


func remove(with: PackedInt32Array) -> void:
	if _actors.has(with[0]):
		_actors[with[0]].sprite.queue_free()
		_actors.erase(with[0])


func tick() -> void:
	for actor: Actor in _actors.values():
		actor.tick()


func clear() -> void:
	for index: int in _actors.keys():
		remove(PackedInt32Array([index]))
