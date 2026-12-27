class_name NdsModelCard
extends NdsModel
## A model made here: one square of paper for the pictures that come without one, as the billboards of the libraries
## draw them, upright or lying on the ground.

const UNIT: float = 64.0 ## Of a corner's numbers, in one of the field's.
const BOTH_SIDES: int = 0xC0


## [param area] in units about its place, upwards or, for one that lies, to the south, where the top of its picture is;
## [param material] as [method NdsModel._material] has them, its `size` that of a picture; [param normal] where it says that it looks.
func _init(area: Rect2, material: Dictionary, normal: Vector3, lies: bool = false) -> void:
	_scale = 1.0 / (UNIT * FX)
	materials = [{
		"name": "card", "texture": "", "palette": "", "attributes": 0x1F0000 | BOTH_SIDES, "wrap": 0, "diffuse": 0x7FFF, "coloured": false,
		"ambient": 0x7FFF, "specular": 0, "emission": 0, "matrix": Transform2D.IDENTITY,
	}.merged(material, true)]
	var size: Vector2i = material["size"]
	var stream := StreamPeerBuffer.new()
	stream.put_32(NdsModelList.NORMAL | NdsModelList.BEGIN << 8 | NdsModelList.TEXEL << 16 | NdsModelList.WIDE << 24)
	stream.put_32(_packed(normal))
	stream.put_32(NdsModelList.QUADS)
	for corner: int in 4:
		if corner > 0:
			stream.put_32(NdsModelList.TEXEL | NdsModelList.WIDE << 8)
		var turn: int = 3 - corner if lies else corner
		var at := Vector2(turn >> 1, int(turn in [1, 2]))
		stream.put_16(int(at.x * size.x) * 16)
		stream.put_16(int(at.y * size.y) * 16)
		var place: Vector2 = Vector2(area.position.x + area.size.x * at.x, area.end.y - area.size.y * at.y)
		for part: float in [place.x, 0.0, place.y] if lies else [place.x, place.y, 0.0]:
			stream.put_16(roundi(part * UNIT))
		stream.put_16(0)
	stream.put_32(NdsModelList.END)
	file = stream.data_array
	shapes = [{"name": "card", "at": 0, "size": file.size()}]
	faces_camera = not lies


static func _packed(normal: Vector3) -> int:
	var out: int = 0
	for axis: int in 3:
		out |= (clampi(int(normal[axis] * 512.0), -512, 511) & 1023) << axis * 10
	return out


func pose(_joints: Dictionary = {}, _facing: Basis = Basis.IDENTITY) -> Array[Dictionary]:
	return [single(0, 0)]
