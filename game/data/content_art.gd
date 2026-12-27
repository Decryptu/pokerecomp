class_name PokeContentArt
extends RefCounted # A mod's pictures, of four shades or of sixteen colours, as the games with sixteen draw them.

const TWO_SHADES: int = 2 # A palette of Generation 2 tells two colours; the others are white and black.
const WHITE: int = 0x7FFF


static func has_shades(row: Dictionary) -> bool:
	var palette: Variant = row["palette"]
	return ((palette["normal"] if palette is Dictionary else palette) as Array).size() <= TWO_SHADES


static func colours(told: Array) -> PackedInt32Array: # Sixteen, the first of which is never seen.
	var out := PackedInt32Array(told)
	if told.size() <= TWO_SHADES:
		out = PackedInt32Array([WHITE, WHITE]) + out
	out.resize(16)
	return out


static func square(art: Dictionary, shades: bool, side: int) -> Image: # Its indices, standing on the last line.
	var wide: int = int(art["tiles"]) * PokeTiles.TILE_WIDTH
	var pixels := PackedByteArray(art["indices"])
	var own: Image = Image.create_from_data(wide, wide, false, Image.FORMAT_R8, _cut_out(pixels, wide) if shades else pixels)
	var area: Rect2i = used(own)
	var out: Image = Image.create_empty(side, side, false, Image.FORMAT_R8)
	out.blit_rect(own, area, Vector2i((side - wide) / 2 + area.position.x, side - area.size.y))
	return out


static func _cut_out(pixels: PackedByteArray, wide: int) -> PackedByteArray: # Four shades have none to see through: the white around the picture is it.
	var out := PackedByteArray()
	for shade: int in pixels:
		out.append(shade + 1)
	var open: Array[int] = []
	for index: int in wide:
		open.append_array([index, index * wide, index * wide + wide - 1, (wide - 1) * wide + index])
	while not open.is_empty():
		var at: int = open.pop_back()
		if at < 0 or at >= out.size() or out[at] != 1:
			continue
		out[at] = 0
		open.append_array([at - wide, at + wide])
		if at % wide > 0:
			open.append(at - 1)
		if at % wide < wide - 1:
			open.append(at + 1)
	return out


static func used(image: Image) -> Rect2i:
	var pixels: PackedByteArray = image.get_data()
	var wide: int = image.get_width()
	var least := Vector2i(wide, image.get_height())
	var most := Vector2i(-1, -1)
	for at: int in pixels.size():
		if pixels[at] != 0:
			least = least.min(Vector2i(at % wide, at / wide))
			most = most.max(Vector2i(at % wide, at / wide))
	return Rect2i(least, most - least + Vector2i.ONE) if most.x >= 0 else Rect2i()
