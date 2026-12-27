class_name Gen5Land
extends Gen4Land
## A `land_data` member: a block's model, the props on it, and its ground, of which some blocks have two layers and
## some none. [Gen5Terrain] knows what lies where on a layer.

const GROUND: int = 0x4257 ## "WB"
const TWO_GROUNDS: int = 0x4347 ## "GC"
const NO_GROUND: int = 0x474E ## "NG"
const OWN_PLANES: int = 0x4452 ## "RD"
const PROP_ROW: int = 16

var grounds: Array[PackedByteArray] = []
var own_planes: bool = false ## The ground's squares hold their planes themselves.


static func parse(bytes: PackedByteArray) -> Gen5Land:
	var out := Gen5Land.new()
	if bytes.size() < HEADER:
		return out
	var magic: int = bytes.decode_u16(0)
	var layers: int = int({GROUND: 1, TWO_GROUNDS: 2, OWN_PLANES: 1}.get(magic, 0))
	var starts: Array[int] = []
	for index: int in layers + 3:
		starts.append(bytes.decode_u32(4 + index * 4))
	out.model = bytes.slice(starts[0], starts[1])
	for index: int in layers:
		out.grounds.append(bytes.slice(starts[index + 1], starts[index + 2]))
	out.own_planes = magic == OWN_PLANES
	out._read_props(bytes.slice(starts[layers + 1], starts[layers + 2]))
	return out


func _read_props(bytes: PackedByteArray) -> void:
	if bytes.size() < 4:
		return
	for index: int in bytes.decode_u32(0):
		var at: int = 4 + index * PROP_ROW
		props.append({
			"model": bytes[at + 14] << 8 | bytes[at + 15], "position": Vector3(bytes.decode_s32(at), bytes.decode_s32(at + 4), -bytes.decode_s32(at + 8)) / FX,
			"rotation": Vector3i(0, bytes.decode_u16(at + 12), 0), "scale": Vector3.ONE,
		})
