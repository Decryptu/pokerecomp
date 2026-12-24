class_name Gen3ActorSprites
extends RefCounted # What mods put on the map, as rows of [member Gen3ObjectSprites.actors]: each brings its own sixteen colours, since the cartridge's palettes are all taken.

const CELL: int = PokeWorldAPI.CELL_PIXELS
const ICON_SIZE := Vector2i.ONE * Gen3Pictures.ICON_SIDE
const BUBBLE_SIZE := Vector2i(16, 16)
const BUBBLE_ABOVE: int = 16 # Of the middle of whoever has it.
const BEHIND_PEOPLE: int = 3 # Added to a subpriority, where the map's own people add 1.
const WALKED: Array[int] = [0, 0, 0, 2] # By walk frame, which image of a walking animation shows.
const ANIM_WALK: int = 4 # `ANIM_STD_GO_SOUTH`.


static func rows(world: Gen3WorldAPI, sprites: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for index: int in sprites.size():
		var sprite: Dictionary = sprites[index]
		var row: Dictionary = _body(world, sprite)
		if row.is_empty():
			continue
		row["owner"] = index
		out.append(row)
		_cover_feet(world, sprite, row, out)
		if int(sprite["emote"]) != Gen2WorldActors.EMOTE_NONE:
			_add_bubble(world, int(sprite["emote"]), row, out)
	return out


static func _body(world: Gen3WorldAPI, sprite: Dictionary) -> Dictionary:
	var art: Gen2WorldSprite = sprite["sprite"]
	var row: Dictionary = _icon(world.data, art, sprite) if art.sprite_type == Gen2WorldSprite.TYPE_MON_ICON else _person(world.data, art, sprite)
	if row.is_empty():
		return row
	var at: Vector2i = Vector2i(((sprite["position_cells"] as Vector2 + Vector2(Gen3WorldAPI.OFFSET)) * CELL).round())
	var objects: Gen3ObjectEvents = world.field.host.objects
	var elevation: int = world.ground_elevation(Vector2i((sprite["position_cells"] as Vector2).round()))
	var bottom: int = at.y + CELL
	return row.merged({"map_position": Vector2i(at.x + CELL / 2, bottom - (row["size"] as Vector2i).y / 2 - int(sprite["height_offset_pixels"])),
		"role": Gen3WorldDrawList.BODY, "feet": Vector2i(at.x + CELL / 2, bottom), "lift": int(sprite["height_offset_pixels"]), "elevation": elevation,
		"priority": Gen3ObjectSprites.ELEVATION_PRIORITY[elevation],
		"subpriority": Gen3ObjectSprites.subpriority_at(bottom - objects.camera.screen_origin().y, elevation, BEHIND_PEOPLE),
		"colors": objects.sprites.weather.tinted(row["colors"])}, true)


static func _icon(data: GameData, art: Gen2WorldSprite, sprite: Dictionary) -> Dictionary: # Icons look left.
	var colors: PackedColorArray = sprite["colors"]
	return {"size": ICON_SIZE, "tiles": Gen3Pictures.icon_slot_tiles(data, art.icon_number, int(sprite["frame"]) & 1), "flip": Vector2i(int(int(sprite["facing"]) == Gen2WorldSprite.FACING_RIGHT), 0),
		"colors": Gen3Pictures.packed(colors) if colors.size() == 16 else Gen3Pictures.icon_slot_palette(data, art.icon_number)}


static func _person(data: GameData, art: Gen2WorldSprite, sprite: Dictionary) -> Dictionary:
	var info: Dictionary = data.world_object_graphics(art.number)
	var walks: bool = Gen2WorldSprite.is_walking_frame(int(sprite["frame"]))
	var number: int = int(sprite["facing"]) + (ANIM_WALK if walks else 0)
	var anims: Array = info.get("anims", [])
	var shown: Array = anims[number] if number < anims.size() else []
	var word: int = int(shown[WALKED[int(sprite["frame"])]]) if WALKED[int(sprite["frame"])] < shown.size() else 0
	var images: Array = info.get("images", [])
	if word & 0xFFFF >= images.size():
		return {}
	var image: Array = images[word & 0xFFFF]
	return {"size": Vector2i(int(info["width"]), int(info["height"])), "tiles": data.world_sprite_image(int(image[0]), int(image[1])), "flip": Vector2i(word >> 22 & 1, word >> 23 & 1),
		"colors": data.world_object_palette(int(info["palette_tag"]))}


static func _cover_feet(world: Gen3WorldAPI, sprite: Dictionary, body: Dictionary, out: Array[Dictionary]) -> void: # The tall grass of the cells it stands on or between.
	if float(sprite["height_offset_pixels"]) > 0.0:
		return
	var at: Vector2 = sprite["position_cells"]
	var objects: Gen3ObjectEvents = world.field.host.objects
	for cell: Vector2i in [Vector2i(at.floor()), Vector2i(at.ceil())] if at != at.round() else [Vector2i(at)]:
		var grass: Dictionary = objects.settled_grass(cell + Gen3WorldAPI.OFFSET)
		if not grass.is_empty():
			out.append(grass.merged({"role": Gen3WorldDrawList.GRASS, "owner": body["owner"], "map_position": (cell + Gen3WorldAPI.OFFSET) * CELL + Vector2i.ONE * CELL / 2, "priority": body["priority"],
				"subpriority": maxi(int(body["subpriority"]) - 1, 0), "colors": objects.sprites.weather.tinted(grass["colors"])}))


static func _add_bubble(world: Gen3WorldAPI, emote: int, body: Dictionary, out: Array[Dictionary]) -> void:
	var info: Dictionary = world.data.world_icon_graphics(int(Gen3WorldAPI.ICON_EFFECTS.get(emote, -1)))
	if info.is_empty():
		return
	var images: Array = info["images"]
	var image: Array = images[int(info["anims"][int(info.get("anim", 0))][0]) & 0xFFFF]
	var palette: Gen3Palette = world.field.vram.palette
	var row: Dictionary = {"map_position": body["map_position"] - Vector2i(0, BUBBLE_ABOVE), "size": BUBBLE_SIZE, "flip": Vector2i.ZERO, "priority": 1, "subpriority": 0,
		"role": Gen3WorldDrawList.EMOTE, "owner": body["owner"], "feet": body["feet"], "lift": body["lift"], "elevation": body["elevation"],
		"tiles": world.data.world_sprite_image(int(image[0]), int(image[1])), "palette": 0}
	if not (info["palette_bytes"] as PackedByteArray).is_empty():
		row["colors"] = world.field.host.objects.sprites.weather.tinted(info["palette_bytes"])
	out.append(row)
