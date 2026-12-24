class_name Gen3WorldDrawList
extends RefCounted # Whoever and whatever stands on the map this frame, each a picture with its place on the ground, for a mod that builds the map itself. [Gen3ObjectSprites] draws the same people on the hardware's screen.

const BODY: StringName = &"body"
const EFFECT: StringName = &"effect"
const EMOTE: StringName = &"emote"
const GRASS: StringName = &"grass" # Over someone's feet.
const SHADOW: StringName = &"shadow"
const TRACK: StringName = &"track" # Flat on the ground.
const NOBODY: int = -1
const OWNERS: int = 0x100 # Apart, the owners of the map's own people, of mods' and of the people waiting off the screen.
const SIDE: int = PokeWorldAPI.CELL_PIXELS
const MAX_PICTURES: int = 2048

static var _unlit := Gen3Palette.new() # For pictures that bring their own colours.

var reach_pixels: int = 0 # How far past the screen the people who are not on it are told of.
var _field_ref: WeakRef
var _pictures: Dictionary = {}
var _poses: Dictionary = {}


func _init(field: Gen3FieldScreen) -> void:
	_field_ref = weakref(field)


func rows() -> Array[Dictionary]: # Each with `owner`, `role`, `ground` (map pixels, the middle of a cell), `offset` (from where the feet are to the picture's corner), `lift` over the ground, `elevation`, `span` ([method PokeWorldAPI.player_step_span]'s, of whoever it is) and the `key` its picture is known by.
	var out: Array[Dictionary] = []
	var objects: Gen3ObjectEvents = (_field_ref.get_ref() as Gen3FieldScreen).host.objects
	for slot: int in Gen3ObjectEvents.COUNT:
		if objects.objects[slot].active and not objects.objects[slot].invisible:
			_add_person(objects, slot, out)
	for shadow: Dictionary in objects.shadow_sprites():
		_add_effect(objects, shadow, SHADOW, objects.camera.data.world_shadow_graphics(int(shadow["shadow_size"])), out)
	for effect: Dictionary in objects.sprites.effects:
		_add_effect(objects, effect, _role(effect, objects), effect.get("info", {"width": SIDE, "height": SIDE}), out)
	for pic: Dictionary in objects.sprites.pics:
		if pic.has("map_position") and not pic.get("invisible", false):
			_add_pic(objects, pic, out)
	for actor: Dictionary in objects.sprites.actors:
		_add_pic(objects, actor, out)
	if reach_pixels > 0:
		_add_waiting(objects, out)
	return out


func picture(row: Dictionary) -> Image: # The same [Image] for the same `key`.
	if not _pictures.has(row["key"]):
		if _pictures.size() >= MAX_PICTURES:
			_pictures.clear()
		var part: Dictionary = row["part"]
		var size: Vector2i = part["size"] * (2 if part.get("double_size", false) else 1)
		_pictures[row["key"]] = Gen3FieldVram.sprites_picture([part], size, _unlit)
	return _pictures[row["key"]]


static func _role(effect: Dictionary, objects: Gen3ObjectEvents) -> StringName:
	var id: int = int(effect["request"]["effect_id"])
	if effect.get("anim") == null: # A shadow, which [method Gen3ObjectEvents.shadow_sprites] hands over, or what only moves someone else, as the bobbing underwater does.
		return &""
	if id in objects.icon_effects():
		return EMOTE
	if effect.get("grass", false):
		return GRASS
	return TRACK if id in Gen3ObjectEvents.TRACK_EFFECTS else EFFECT


static func _row(owner: int, role: StringName, feet: Vector2i, corner: Vector2i, part: Dictionary, more: Dictionary = {}) -> Dictionary: # [param feet] and [param corner] in map pixels.
	part.merge({"x": 0, "y": 0, "priority": 0, "palette": 0, "flip": Vector2i.ZERO})
	return {"owner": owner, "role": role, "ground": Vector2(feet - Vector2i(0, SIDE / 2)), "offset": corner - feet, "lift": 0, "elevation": 0, "span": {}, "part": part,
		"key": [part["tiles"], part["size"], part["flip"], part["colors"], part.get("matrix")]}.merged(more, true)


static func _colors(objects: Gen3ObjectEvents, slot: int) -> PackedByteArray:
	var bank: int = (Gen3Palette.OBJ_OFFSET + slot * 16) * 2
	return objects.sprites.palette.loaded().slice(bank, bank + Gen3Layout.PALETTE_BYTES)


static func _feet(object: Gen3ObjectEvents.ObjectEvent) -> Vector2i:
	return object.pixel_position - Gen3WorldAPI.OFFSET * SIDE + Vector2i(SIDE / 2, SIDE)


static func _span(objects: Gen3ObjectEvents, object: Gen3ObjectEvents.ObjectEvent) -> Dictionary:
	var span: Dictionary = objects.step_span(object)
	return span if span.is_empty() else span.merged({"from": span["from"] - Gen3WorldAPI.OFFSET, "to": span["to"] - Gen3WorldAPI.OFFSET}, true)


func _add_person(objects: Gen3ObjectEvents, slot: int, out: Array[Dictionary]) -> void:
	var object: Gen3ObjectEvents.ObjectEvent = objects.objects[slot]
	var info: Dictionary = objects.graphics_info(object.graphics_id)
	if object.anim.tiles.is_empty() or object.screen_fixed:
		return
	var size := Vector2i(int(info["width"]), int(info["height"]))
	var part: Dictionary = {"size": size, "flip": Vector2i(int(object.anim.h_flip), int(object.anim.v_flip)), "colors": _colors(objects, object.palette_num),
		"tiles": objects.camera.data.world_sprite_image(int(object.anim.tiles[0]), int(object.anim.tiles[1]))}
	var feet: Vector2i = _feet(object)
	var corner: Vector2i = feet + Vector2i(object.x2 - size.x / 2, -size.y)
	if object.anim.affine:
		part.merge({"matrix": object.affine.matrix(), "double_size": true})
		corner -= size / 2
	out.append(_row(slot, BODY, feet, corner, part, {"lift": -object.jump_y, "elevation": object.previous_elevation, "span": _span(objects, object)}))


func _add_effect(objects: Gen3ObjectEvents, effect: Dictionary, role: StringName, info: Dictionary, out: Array[Dictionary]) -> void:
	if role == &"" or info.is_empty() or effect.get("invisible", false) and role != EMOTE:
		return
	var size := Vector2i(int(info.get("width", SIDE)), int(info.get("height", SIDE)))
	var anim: Gen3SpriteAnim = effect.get("anim")
	var frame: Array = anim.tiles if anim != null else info["images"][0]
	if frame.is_empty():
		return
	var request: Dictionary = effect["request"]
	var slot: int = _slot_of(objects, request)
	var object: Gen3ObjectEvents.ObjectEvent = objects.objects[slot] if slot >= 0 else null
	var part: Dictionary = {"size": size, "flip": Vector2i(int(anim.h_flip), int(anim.v_flip)) if anim != null else Vector2i.ZERO,
		"colors": _colors(objects, int(effect.get("palette", 0))), "tiles": objects.camera.data.world_sprite_image(int(frame[0]), int(frame[1]))}
	if object == null or not (role in [EMOTE, SHADOW] or effect.get("follow", false)):
		var middle: Vector2i = effect["position"] + objects.camera.sprite_coord_offset() + objects.camera.screen_origin() - Gen3WorldAPI.OFFSET * SIDE
		var foot: Vector2i = middle + Vector2i(0, size.y / 2)
		out.append(_row(NOBODY, role, foot, foot - Vector2i(size.x / 2, size.y - int(effect.get("y2", 0))), part, {"elevation": int(effect.get("elevation", 0))}))
		return
	var tall: int = int(objects.graphics_info(object.graphics_id).get("height", 0))
	var above: int = tall / 2 + SIDE - int(effect["y_offset"]) if role == EMOTE else tall / 2 - int(effect.get("y_offset", 0))
	var feet: Vector2i = _feet(object)
	out.append(_row(slot, role, feet, feet + Vector2i(object.x2, -above) - size / 2, part,
		{"lift": 0 if role == SHADOW else -object.jump_y, "elevation": object.previous_elevation, "span": _span(objects, object)}))


static func _slot_of(objects: Gen3ObjectEvents, request: Dictionary) -> int:
	return objects.objects.find(objects.by_identity(int(request["local_id"]), int(request["map_number"]), int(request["map_group"])))


func _add_pic(objects: Gen3ObjectEvents, pic: Dictionary, out: Array[Dictionary]) -> void:
	var size: Vector2i = pic["size"]
	var middle: Vector2i = pic["map_position"] - Gen3WorldAPI.OFFSET * SIDE
	var feet: Vector2i = pic["feet"] - Gen3WorldAPI.OFFSET * SIDE if pic.has("feet") else middle + Vector2i(0, size.y / 2)
	var part: Dictionary = {"size": size, "flip": pic.get("flip", Vector2i.ZERO), "tiles": pic["tiles"], "colors": pic.get("plain", pic.get("colors", _colors(objects, int(pic.get("palette", 0)))))}
	if pic.has("matrix"):
		part.merge({"matrix": pic["matrix"], "double_size": pic.get("double_size", false)})
	var lift: int = int(pic.get("lift", 0))
	out.append(_row(OWNERS + int(pic["owner"]) if pic.has("owner") else NOBODY, pic.get("role", EFFECT), feet, middle - size / (1 if pic.get("double_size", false) else 2) + Vector2i(0, lift), part,
		{"lift": lift, "elevation": int(pic.get("elevation", 0))}))


func _add_waiting(objects: Gen3ObjectEvents, out: Array[Dictionary]) -> void:
	var camera: Gen3FieldCamera = objects.camera
	var middle: Vector2 = Vector2(camera.pos * SIDE + camera.scroll)
	var index: int = OWNERS * 2
	for place: Dictionary in Gen3WorldAPI.neighbours_of(camera) + [{"map": Vector2i(camera.group, camera.number), "shift": Vector2i.ZERO}]:
		for template: Dictionary in objects.waiting(place["map"].x, place["map"].y):
			index += 1
			var feet: Vector2i = (Vector2i(int(template["x"]), int(template["y"])) + place["shift"]) * SIDE + Vector2i(SIDE / 2, SIDE)
			if maxf(absf(middle.x - feet.x), absf(middle.y - feet.y)) <= float(reach_pixels):
				_add_waiter(objects, template, feet, index, out)


func _add_waiter(objects: Gen3ObjectEvents, template: Dictionary, feet: Vector2i, owner: int, out: Array[Dictionary]) -> void:
	var info: Dictionary = objects.graphics_info(int(template["graphics_id"]))
	var known: Array = [int(template["graphics_id"]), int(template["movement_type"]), info]
	if not _poses.has(known):
		_poses[known] = objects.pose(template)
	var anim: Gen3SpriteAnim = _poses[known]
	if anim.tiles.is_empty() or int(template["movement_type"]) == Gen3ObjectEvents.MOVEMENT_TYPE_INVISIBLE:
		return
	var size := Vector2i(int(info["width"]), int(info["height"]))
	out.append(_row(owner, BODY, feet, feet - Vector2i(size.x / 2, size.y), {"size": size, "flip": Vector2i(int(anim.h_flip), int(anim.v_flip)),
		"colors": objects.camera.data.world_object_palette(int(info["palette_tag"])), "tiles": objects.camera.data.world_sprite_image(int(anim.tiles[0]), int(anim.tiles[1]))},
		{"elevation": int(template["elevation"]) & 0xF}))
