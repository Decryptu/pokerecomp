class_name Gen3Light
extends RefCounted # `BLDALPHA_BLEND` with halves that need not sum to 16, to the last bit: [method Image.blend_rect] over floats that hold the hardware's 5-bit levels, half a level low so that rounding back to bytes cuts as the hardware does.

const FORMAT: Image.Format = Image.FORMAT_RGBAF
const CACHE_LIMIT: int = 16
const TO_LEVELS: float = 31.0 / 255.0
const CUT: float = -0.48 / 255.0 # Half a level but for a hair, which keeps a whole sum from falling to the one below.
const FAINTEST: float = 1.0 / 4096.0 # The alpha of a source that takes nothing from what it covers.

static var _lit: Dictionary = {}


static func levels(source: Image) -> Image: # [param source] as [method Image.blend_rect] may put a [method lit] image over it.
	var out: Image = source.duplicate()
	out.adjust_bcs(TO_LEVELS, 1.0, 1.0)
	out.convert(FORMAT)
	return out


static func seen(blended: Image) -> Image: # What [method levels] took apart, whatever passed white held there.
	blended.convert(Image.FORMAT_RGBA8)
	blended.adjust_bcs(1.0 / TO_LEVELS, 1.0, 1.0)
	return blended


static func lit(source: Image, first: int, second: int) -> Image: # [param source] at [param first] sixteenths, over which [param second] sixteenths are left of what it covers.
	var key: Array = [source.get_instance_id(), first, second]
	if not _lit.has(key):
		if _lit.size() >= CACHE_LIMIT:
			_lit.clear()
		var alpha: float = maxf((16 - second) / 16.0, FAINTEST)
		var out: Image = levels(source)
		var lowered: float = 1.0 - 2.0 * CUT / alpha
		out.adjust_bcs(first / 16.0 / alpha / lowered, lowered, 1.0)
		var parts: PackedFloat32Array = out.get_data().to_float32_array()
		for at: int in range(3, parts.size(), 4):
			parts[at] *= alpha
		_lit[key] = [Image.create_from_data(out.get_width(), out.get_height(), false, FORMAT, parts.to_byte_array()), source]
	return _lit[key][0]


static func toward(source: Image, coefficient: int, color: int) -> Image: # `BlendPalette` on what is drawn already: the BGR555 [param color] at [param coefficient] sixteenths over the rest.
	var alpha: float = coefficient / 16.0
	var paint := Color(0, 0, 0, alpha)
	for channel: int in 3:
		paint[channel] = ((color >> (channel * 5)) & 31) / 255.0 + CUT / alpha
	var over: Image = Image.create_empty(source.get_width(), source.get_height(), false, FORMAT)
	over.fill(paint)
	var out: Image = levels(source)
	out.blend_rect_mask(over, source, Rect2i(Vector2i.ZERO, source.get_size()), Vector2i.ZERO)
	return seen(out)


static func mix(target: Image, source: Image, at: Vector2i, first: int, second: int) -> void:
	var area: Rect2i = Rect2i(at, source.get_size()).intersection(Rect2i(Vector2i.ZERO, target.get_size()))
	if not area.has_area():
		return
	var under: Image = levels(target.get_region(area))
	under.blend_rect(lit(source, first, second), Rect2i(area.position - at, area.size), Vector2i.ZERO)
	target.blit_rect(seen(under), Rect2i(Vector2i.ZERO, area.size), area.position)
