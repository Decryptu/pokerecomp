class_name Gen5Scenes
extends RefCounted
## The lists of models that the machinery of gyms and the like is made of (`G3DSceneSetup`). They lie in the code of
## each of those places, where the import knows them by their shape: `{the first file's archive: [{files, things}]}`,
## with files as `[archive, member]` and things as `[file, model, texture file, [[file, animation], ...]]`.

const NAME: StringName = &"table/scenes"
const OVERLAYS: Dictionary[StringName, Vector2i] = {Gen5Layout.FIRST: Vector2i(38, 66), Gen5Layout.SECOND: Vector2i(91, 138)}
const FILE_ROW: int = 12 ## Archive, member and where from: 0 is a file.
const THING_ROW: int = 16 ## File, model, texture file and one more half, then the animations' address and how many.
const MOST_FILES: int = 80
const MOST_THINGS: int = 160
const MOST_NUMBER: int = 400

static var _read: Dictionary = {}


static func of(files: Gen4Files, archive: StringName, index: int = 0) -> Dictionary:
	var bytes: PackedByteArray = files.member(NAME)
	var key: int = hash(bytes)
	if not _read.has(key):
		_read = {key: JSON.parse_string(bytes.get_string_from_utf8())}
	var list: Array = (_read[key] as Dictionary).get(String(archive), [])
	return list[index] if index < list.size() else {"files": [], "things": []}


static func pack(rom: NdsRom, writer: Gen4Files.Writer) -> void:
	var out: Dictionary = {}
	var range_of: Vector2i = OVERLAYS[Gen5Layout.family(rom.rom.id)]
	for overlay: int in range(range_of.x, range_of.y):
		var module: Dictionary = rom.module(overlay)
		for scene: Dictionary in _search(rom.rom.id, module.bytes, module.base):
			(out.get_or_add(scene.files[0][0], []) as Array).append(scene)
	writer.add(NAME, [JSON.stringify(out).to_utf8_buffer()])


static func _search(id: StringName, bytes: PackedByteArray, base: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var words: PackedInt32Array = bytes.slice(0, bytes.size() & ~3).to_int32_array()
	for at: int in words.size() - 3:
		var files: int = words[at] - base
		var things: int = words[at + 2] - base
		if files < 0 or things < 0 or words[at + 1] < 1 or words[at + 1] > MOST_FILES or words[at + 3] < 1 or words[at + 3] > MOST_THINGS \
				or files + words[at + 1] * FILE_ROW > bytes.size() or things + words[at + 3] * THING_ROW > bytes.size():
			continue
		var scene: Dictionary = {"files": _files(id, bytes, files, words[at + 1]), "things": []}
		if not scene.files.is_empty():
			for index: int in words[at + 3]:
				scene.things.append(_thing(bytes, things + index * THING_ROW, base))
			out.append(scene)
	return out


static func _files(id: StringName, bytes: PackedByteArray, from: int, count: int) -> Array:
	var out: Array = []
	for at: int in range(from, from + count * FILE_ROW, FILE_ROW):
		var archive: int = bytes.decode_u32(at)
		if not out.is_empty() and bytes.slice(at, at + FILE_ROW).count(0) == FILE_ROW: # The black lift leaves its last one out.
			out.append(["", 0])
			continue
		if archive == 0 or archive >= MOST_NUMBER or bytes.decode_u32(at + 4) >= MOST_NUMBER or bytes.decode_u32(at + 8) > 1:
			return []
		out.append([String(Gen5Layout.archive_name(id, "a/%d/%d/%d" % [archive / 100, archive / 10 % 10, archive % 10])), bytes.decode_u32(at + 4)])
	return out


static func _thing(bytes: PackedByteArray, at: int, base: int) -> Array:
	var motions: Array = []
	var from: int = bytes.decode_u32(at + 8) - base
	if from >= 0 and from + bytes.decode_u32(at + 12) * 4 <= bytes.size():
		for index: int in bytes.decode_u32(at + 12):
			motions.append([bytes.decode_u16(from + index * 4), bytes.decode_u16(from + index * 4 + 2)])
	return [bytes.decode_u16(at), bytes.decode_u16(at + 2), bytes.decode_u16(at + 4), motions]
