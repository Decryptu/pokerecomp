class_name Gen5MapViewGround
extends Gen4MapViewGround
## The ground's own animations (`map_ground_anim.c`): one file that moves the textures of every block, and a pack of
## others that change their pictures.


class Pattern extends RefCounted:
	var texture: int = 0 ## Of the ground's.
	var frames: int = 0 ## The set the pictures are in.
	var length: int = 0
	var keys := PackedInt32Array()
	var pictures := PackedInt32Array()
	var at: int = 0
	var shown: int = -1

	func picture() -> int:
		var found: int = pictures[0]
		for index: int in keys.size():
			if keys[index] <= at:
				found = pictures[index]
		return found


var _patterns: Array[Pattern] = []


static func of(files: Gen4Files, atlas: NdsModelAtlas, land_set: int, slides: int, pack: int) -> Gen5MapViewGround:
	var out := Gen5MapViewGround.new()
	out._atlas = atlas
	out._set = land_set
	if land_set < 0:
		return out
	if slides != Gen5Area.NONE:
		out._slide = NdsModelAnimation.parse(files.member(&"area_srt", slides))
	if pack != Gen5Area.NONE:
		var bytes: PackedByteArray = files.member(&"area_pat", pack)
		for index: int in bytes.decode_u32(0) if bytes.size() > 4 else 0:
			var from: int = bytes.decode_u32(4 + index * 8)
			var pictures: int = bytes.decode_u32(8 + index * 8)
			out._add_pack(bytes.slice(from), NdsTexture.open(bytes.slice(pictures, pictures + bytes.decode_u32(pictures + 8))))
	return out


func _add_pack(bytes: PackedByteArray, pictures: NdsTexture) -> void: ## `GFBTPController_LoadFile`
	if pictures == null:
		return
	var count: int = bytes.decode_u32(0)
	var textures: int = 4 + _padded(count * 2)
	var targets: int = textures + _padded(count) * 2
	var last: int = bytes.decode_u32(targets)
	var set_number: int = _atlas.add_set(pictures)
	for index: int in last:
		var out := Pattern.new()
		out.frames = set_number
		out.length = bytes.decode_u32(targets + 4 + _padded(last))
		for key: int in range(bytes[targets + 4 + index], bytes[targets + 5 + index] if index + 1 < last else count):
			out.keys.append(bytes.decode_u16(4 + key * 2))
			out.pictures.append(bytes[textures + key])
		out.texture = _atlas.texture_set(_set).textures.find(pictures.textures.names[Array(out.pictures).min()])
		if out.texture >= 0:
			_patterns.append(out)


static func _padded(size: int) -> int:
	return (size + 3) / 4 * 4


func step() -> void:
	super()
	for pattern: Pattern in _patterns:
		pattern.at = (pattern.at + 1) % maxi(pattern.length, 1)
		var picture: int = pattern.picture()
		if picture != pattern.shown:
			pattern.shown = picture
			_atlas.set_frame(_set, pattern.texture, pattern.frames, picture)
