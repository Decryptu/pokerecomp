extends RefCounted

## Small NSBMD, NSBTX and animation files for the tests, laid out as `g3dcvtr` writes them.


static func words(values: Array) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(values.size() * 4)
	for index: int in values.size():
		out.encode_u32(index * 4, int(values[index]) & 0xFFFFFFFF)
	return out


static func halves(values: Array) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(values.size() * 2)
	for index: int in values.size():
		out.encode_u16(index * 2, int(values[index]) & 0xFFFF)
	return out


static func fixed(value: float) -> int:
	return roundi(value * 4096.0)


static func file(blocks: Dictionary) -> PackedByteArray: ## Magic to what follows the block's magic and size.
	var head := PackedByteArray()
	head.resize(0x10)
	head.encode_u16(0x0E, blocks.size())
	var body := PackedByteArray()
	for magic: String in blocks:
		head.append_array(words([0x10 + blocks.size() * 4 + body.size()]))
		body.append_array(magic.to_ascii_buffer() + words([8 + blocks[magic].size()]) + blocks[magic])
	return head + body


static func dictionary_size(count: int, record: int) -> int:
	return 12 + count * 4 + count * (record + 16)


static func dictionary(names: Array, records: Array) -> PackedByteArray: ## The search tree is left at zero: nothing reads it.
	var count: int = names.size()
	var size: int = (records[0] as PackedByteArray).size() if count > 0 else 4
	var out := PackedByteArray([0, count]) + halves([dictionary_size(count, size), 8, 8 + count * 4])
	out.resize(8 + count * 4)
	out.append_array(halves([size, 4 + count * size]))
	for record: PackedByteArray in records:
		out.append_array(record)
	for name: String in names:
		var letters: PackedByteArray = name.to_ascii_buffer()
		letters.resize(16)
		out.append_array(letters)
	return out


## [param rows] is `{name: [parameters, texels]}`, [param palettes] `{name: colours}`. The compressed
## format's blocks come after the ordinary texels in [param blocks] and [param links].
static func textures(rows: Dictionary, palettes: Dictionary, blocks := PackedByteArray(), links := PackedByteArray()) -> PackedByteArray:
	var texels := PackedByteArray()
	var records: Array = []
	for name: String in rows:
		records.append(words([int(rows[name][0]) | texels.size() >> 3, 0]))
		texels.append_array(rows[name][1])
	var colours := PackedByteArray()
	var places: Array = []
	for name: String in palettes:
		places.append(halves([colours.size() >> 3, 0]))
		colours.append_array(halves(palettes[name]))
		colours.resize((colours.size() + 7) & ~7)
	var first: PackedByteArray = dictionary(rows.keys(), records)
	var second: PackedByteArray = dictionary(palettes.keys(), places)
	var from: int = 0x3C + first.size() + second.size()
	var head := PackedByteArray()
	head.resize(0x34)
	head.encode_u32(0x0C, from)
	head.encode_u32(0x1C, from + texels.size())
	head.encode_u32(0x20, from + texels.size() + blocks.size())
	head.encode_u16(0x2C, 0x3C + first.size())
	head.encode_u32(0x30, from + texels.size() + blocks.size() + links.size())
	return head + first + second + texels + blocks + links + colours


static func material(texture_size: Vector2i, diffuse: int = 0x7FFF, attributes: int = 0x001F00C1) -> PackedByteArray:
	var out: PackedByteArray = words([44 << 16, diffuse, 0, attributes, 0, 3 << 16, 0, 0])
	out.encode_u16(30, 14)
	return out + halves([texture_size.x, texture_size.y]) + words([4096, 4096])


## One model of one material; each of [param lists] is a shape's display list, [param commands]
## the render commands, [param nodes] whole node records.
static func model(commands: PackedByteArray, lists: Array, nodes: Array, scale: float = 1.0, texture: String = "") -> PackedByteArray:
	var node_part: PackedByteArray = _table(nodes, "node")
	var names: Array = [] if texture == "" else [texture]
	var link_size: int = dictionary_size(names.size(), 4)
	var from: int = 4 + dictionary_size(1, 4) + link_size * 2
	var links: Array = [] if texture == "" else [words([from | 1 << 16])]
	var materials: PackedByteArray = halves([4 + dictionary_size(1, 4), 4 + dictionary_size(1, 4) + link_size])
	materials.append_array(dictionary(["paint"], [words([from + 4])]))
	materials.append_array(dictionary(names, links) + dictionary(names, links))
	materials.append_array(PackedByteArray([0, 0, 0, 0]) + material(Vector2i(8, 8)))
	var shapes: Array = []
	for list: PackedByteArray in lists:
		shapes.append(words([16 << 16, 0, 16, list.size()]) + list)
	var shape_part: PackedByteArray = _table(shapes, "shape")
	var padded: PackedByteArray = commands.duplicate()
	padded.resize((padded.size() + 3) & ~3)
	var head := PackedByteArray()
	head.resize(0x40)
	var start: int = 0x40 + node_part.size()
	head.encode_u32(4, start)
	head.encode_u32(8, start + padded.size())
	head.encode_u32(12, start + padded.size() + materials.size())
	head.encode_u32(0x14 + 8, fixed(scale))
	var record: PackedByteArray = head + node_part + padded + materials + shape_part
	return dictionary(["thing"], [words([8 + dictionary_size(1, 4)])]) + record


static func _table(parts: Array, stem: String) -> PackedByteArray:
	var records: Array = []
	var names: Array = []
	var body := PackedByteArray()
	for part: PackedByteArray in parts:
		names.append("%s%d" % [stem, names.size()])
		records.append(words([dictionary_size(parts.size(), 4) + body.size()]))
		body.append_array(part)
	return dictionary(names, records) + body


static func node(shift: Vector3) -> PackedByteArray: ## No rotation, no scale.
	return halves([6, 0]) + words([fixed(shift.x), fixed(shift.y), fixed(shift.z)])


static func animation(magic: String, body: PackedByteArray) -> PackedByteArray:
	return file({magic: dictionary(["moves"], [words([8 + dictionary_size(1, 4)])]) + body})
