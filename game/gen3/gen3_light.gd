class_name Gen3Light
extends RefCounted # `BLDALPHA_BLEND` with halves that need not sum to 16. [method Image.blend_rect] does it over half floats, whose colours may pass white: a source barely opaque and as much brighter adds its light and keeps what is under it.

const FORMAT: Image.Format = Image.FORMAT_RGBAH
const CACHE_LIMIT: int = 64

static var _thin: Dictionary = {}
static var _lit: Dictionary = {}


static func lit(source: Image, first: int, second: int) -> Image: # [param source] at [param first] sixteenths, for [method Image.blend_rect] onto a [constant FORMAT] image it leaves [param second] sixteenths of.
	var key: Array = [source.get_instance_id(), first, second]
	if not _lit.has(key):
		if _lit.size() >= CACHE_LIMIT:
			_lit.clear()
			_thin.clear()
		var alpha: int = maxi(255 * (16 - second) / 16, 1)
		var out: Image = _thinned(source, alpha).duplicate()
		out.adjust_bcs(first / 16.0 * 255.0 / alpha, 1.0, 1.0)
		_lit[key] = out
	return _lit[key]


static func _thinned(source: Image, alpha: int) -> Image:
	var key: Array = [source.get_instance_id(), alpha]
	if not _thin.has(key):
		var bytes: PackedByteArray = source.get_data()
		for at: int in range(3, bytes.size(), 4):
			if bytes[at] != 0:
				bytes[at] = alpha
		var out: Image = Image.create_from_data(source.get_width(), source.get_height(), false, Image.FORMAT_RGBA8, bytes)
		out.convert(FORMAT)
		_thin[key] = [out, source]
	return _thin[key][0]


static func mix(target: Image, source: Image, at: Vector2i, first: int, second: int) -> void:
	var area: Rect2i = Rect2i(at, source.get_size()).intersection(Rect2i(Vector2i.ZERO, target.get_size()))
	if not area.has_area():
		return
	var under: Image = target.get_region(area)
	under.convert(FORMAT)
	under.blend_rect(lit(source, first, second), Rect2i(area.position - at, area.size), Vector2i.ZERO)
	under.convert(target.get_format())
	target.blit_rect(under, Rect2i(Vector2i.ZERO, area.size), area.position)
