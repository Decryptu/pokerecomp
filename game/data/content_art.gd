class_name PokeContentArt
extends RefCounted # A mod's pictures and icons, of four shades or of sixteen colours, as the games with sixteen draw them.

const TWO_SHADES: int = 2 # A palette of Generation 2 tells two colours; the others are white and black.
const WHITE: int = 0x7FFF
const ICON: int = 32
const ICON_ART := Vector2(30, 27)
const ICON_PALETTES: int = 3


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


static func art(row: Dictionary, front: bool) -> Dictionary: # The one picture there is stands for both.
	var one: Dictionary = row["pics"]["front" if front else "back"]
	return one if not one.is_empty() else row["pics"]["back" if front else "front"]


static func face(row: Dictionary, front: bool, side: int) -> Image:
	return square(art(row, front), has_shades(row), side)


static func packed(pixels: PackedByteArray) -> PackedByteArray: # Two to a byte.
	var out := PackedByteArray()
	out.resize(pixels.size() / 2)
	for index: int in out.size():
		out[index] = pixels[index * 2] | pixels[index * 2 + 1] << 4
	return out


static func icon_inks(row: Dictionary, shared: PackedByteArray) -> Array: # `[which of the shared palettes comes nearest, each colour's place in it]`
	var own: PackedInt32Array = colours(row["palette"]["normal"])
	if row["icon"] is Dictionary and (row["icon"]["indices"].size() as int) < ICON * ICON * 2:
		own = own.slice(1) + PackedInt32Array([0])
	var maps: Array = range(ICON_PALETTES).map(func(tried: int) -> Array: return _nearest(shared.slice(tried * 32, tried * 32 + 32), own))
	var best: int = range(ICON_PALETTES).reduce(func(one: int, other: int) -> int: return other if int(maps[other][1]) < int(maps[one][1]) else one)
	return [best, maps[best][0]]


static func icon(row: Dictionary, inks: PackedByteArray) -> PackedByteArray: # Its two frames' pixels, tile by tile.
	var frames: Array[Image] = []
	if row["icon"] is Dictionary:
		frames = _own_icon(PackedByteArray(row["icon"]["indices"]))
	else:
		frames.append(small(face(row, true, ICON * 3)))
		frames.append(raised(frames[0]))
	var out := PackedByteArray()
	for frame: Image in frames:
		for ink: int in Nds2d.image_to_tiles(frame):
			out.append(inks[ink])
	return out


static func small(image: Image) -> Image: # Shrunk into an icon, each pixel what most of those under it are.
	var area: Rect2i = used(image)
	var by: float = maxf(maxf(area.size.x / ICON_ART.x, area.size.y / ICON_ART.y), 1.0)
	var size := Vector2i((Vector2(area.size) / by).ceil())
	var from: PackedByteArray = image.get_data()
	var out := PackedByteArray()
	out.resize(ICON * ICON)
	for y: int in size.y:
		for x: int in size.x:
			var votes := PackedInt32Array()
			votes.resize(16)
			for down: int in range(int(y * by), mini(ceili((y + 1) * by), area.size.y)):
				for right: int in range(int(x * by), mini(ceili((x + 1) * by), area.size.x)):
					votes[from[(area.position.y + down) * image.get_width() + area.position.x + right]] += 1
			out[(ICON - 2 - size.y + y) * ICON + (ICON - size.x) / 2 + x] = votes.find(Array(votes).max())
	return Image.create_from_data(ICON, ICON, false, Image.FORMAT_R8, out)


static func raised(image: Image) -> Image: # Its second step.
	var out: Image = Image.create_empty(ICON, ICON, false, Image.FORMAT_R8)
	out.blit_rect(image, Rect2i(0, 1, ICON, ICON - 1), Vector2i.ZERO)
	return out


static func _own_icon(indices: PackedByteArray) -> Array[Image]: # Two of 32 by 32, or Generation 2's strip of two by four tiles, twice as large.
	var out: Array[Image] = []
	var strip: bool = indices.size() < ICON * ICON * 2
	var whole: Image = Image.create_from_data(ICON * 2 if strip else ICON, 8 if strip else ICON * 2, false, Image.FORMAT_R8, indices)
	for frame: int in 2:
		var image: Image = whole.get_region(Rect2i(0, frame * ICON, ICON, ICON)) if not strip else Image.create(16, 16, false, Image.FORMAT_R8)
		for tile: int in 4 if strip else 0:
			image.blit_rect(whole, Rect2i((frame * 4 + tile) * 8, 0, 8, 8), Vector2i(tile % 2, tile / 2) * 8)
		image.resize(ICON, ICON, Image.INTERPOLATE_NEAREST)
		out.append(image)
	return out


static func _nearest(shared: PackedByteArray, own: PackedInt32Array) -> Array: # `[index of each colour among those, how far off they are]`
	var map := PackedByteArray([0])
	var off: int = 0
	for ink: int in range(1, own.size()):
		var apart: Array = range(1, 16).map(func(other: int) -> int: return _apart(own[ink], shared.decode_u16(other * 2)))
		map.append(apart.find(apart.min()) + 1)
		off += int(apart.min())
	return [map, off]


static func _apart(one: int, other: int) -> int:
	var out: int = 0
	for channel: int in [0, 5, 10]:
		out += ((one >> channel & 31) - (other >> channel & 31)) ** 2
	return out
