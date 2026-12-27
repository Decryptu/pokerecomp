class_name Gen4Added
extends RefCounted
## What mods add, written as the cartridge's own files beside its last ones, so that whoever reads a species, a class of trainers or
## a list of the Pokédex by number finds it there: what a row leaves out is a copy of the cartridge species or class it is `like`.

const ROWS: Array = [ ## Tables with a row for each species: archive, member, bytes of a row, the species of the first.
	[&"pokeanm", 0, 28, 0], [&"poke_data", 0, 89, 0], [&"a/1/8/0", 0, 89, 0], [&"poke_yofs", 0, 1, 0], [&"poke_shadow_ofx", 0, 1, 0], [&"poke_shadow", 0, 1, 0],
	[&"zukan_data", 0, 4, 0], [&"zukan_data", 1, 4, 0], [&"zukan_data", 2, 1, 0], [&"zukan_data_gira", 0, 4, 0], [&"zukan_data_gira", 1, 4, 0], [&"a/0/7/5", 1, 1, 0], [&"a/2/3/1", 0, 1, 1],
	[&"table/footprints", 0, 4, 0], [&"table/performance_members", 0, 2, 0], [&"table/icon_palettes", 0, 1, 0],
	[&"table/follower_models", 0, 2, 0], [&"table/follower_females", 0, 2, 1], [&"table/follower_forms", 0, 2, 1],
]
const MEASURED: Array[int] = [3, 4, 5, 6, 7, 8, 9, 10] ## Members of `zukan_data` that set a species beside the player, by its height.
const MEMBERS: Array = [[&"pokegra", 6, 0], [&"dp_pokegra", 6, 0], [&"height", 4, 0], [&"dp_height", 4, 0], [&"poke_icon", 1, Gen4Pics.ICON_FIRST], [&"pokefoot", 1, 3]] ## Archives with files for each species: how many, and the first one's.
const PICTURES: Array[StringName] = [&"pokegra", &"dp_pokegra"]
const HEIGHTS: Array[StringName] = [&"height", &"dp_height"]
const PIXELS_AT: int = 0x30 ## In a file of characters,
const COLOURS_AT: int = 0x28 ## and in one of colours.
const ICON: int = 32
const ICON_ART := Vector2(30, 27)
const FOLLOWERS: int = 0x1000 ## The first look of a mod's own, past the cartridge's.
const FOLLOWER_FILES: int = 297
const PAIR: int = 6
const TWO_SHADES: int = 2 ## A palette of Generation 2 tells two colours; the others are white and black.
const WHITE: int = 0x7FFF
const LISTED: Array[int] = [11, 12] ## Lists of `zukan_data` in the order of numbers,
const SORTED: Array[int] = [13, 14, 15, 16, 17] ## and by name, from the heaviest, the lightest, the tallest and the smallest.
const LETTERS: Dictionary[StringName, int] = {&"heartgold": 93} ## The first of the lists of three letters each,
const FIRST_LETTER: Dictionary[StringName, int] = {&"heartgold": 18} ## of one each,
const FIRST_TYPE: Dictionary[StringName, int] = {&"heartgold": 62} ## by type
const FIRST_BODY: Dictionary[StringName, int] = {&"heartgold": 79} ## and by build.
const BODIES: int = 14
const EGG_MOVES: int = 20000

var _data: GameData
var _files: Gen4Files
var _family: StringName
var _laid: Dictionary = {}
var _origins: Dictionary[int, int] = {} ## What evolves into each species.


static func lay(data: GameData, files: Gen4Files, overlay: Gen2ContentOverlay) -> void:
	var made := Gen4Added.new()
	made._data = data
	made._files = files
	made._family = Gen4Layout.family(data.id)
	var added: Array[int] = overlay.defined_numbers(Gen2ContentOverlay.KIND_SPECIES)
	for species: int in added + (range(1, Gen4Records.LAST_SPECIES + 1) if not added.is_empty() else []):
		for row: Dictionary in data.evolutions(species):
			made._origins.get_or_add(int(row["target"]), species)
	for species: int in added:
		made._add_species(species, data.species(species))
	for trainer: int in overlay.defined_numbers(Gen2ContentOverlay.KIND_TRAINER):
		made._add_trainer(trainer, data.trainer(trainer))
	for name: Array in made._laid:
		files.replace(name[0], name[1], made._laid[name])


func _member(archive: StringName, index: int = 0) -> PackedByteArray:
	return _laid[[archive, index]] if _laid.has([archive, index]) else _files.member(archive, index)


static func _borrowed(files: Gen4Files, archive: StringName, index: int) -> PackedByteArray:
	return files.unpacked(archive, index)


func _add_species(species: int, row: Dictionary) -> void:
	var like: int = int(row["like"])
	for each: Array in MEMBERS:
		for index: int in int(each[1]) if _files.has(each[0]) else 0:
			_laid[[each[0], int(each[2]) + species * int(each[1]) + index]] = _borrowed.bind(each[0], int(each[2]) + like * int(each[1]) + index)
	for each: Array in ROWS:
		_copy_row(each[0], each[1], each[2], species - int(each[3]), like - int(each[3]))
	_measure(species, row["dex"], like)
	if not (row["pics"]["front"] as Dictionary).is_empty() or not (row["pics"]["back"] as Dictionary).is_empty():
		_draw(species, row)
	_list(species, row, like)
	_breed(species, row)
	_teach(species, row)


func _copy_row(archive: StringName, member: int, size: int, to: int, from: int) -> void:
	var table: PackedByteArray = _member(archive, member)
	if from < 0 or table.size() < (from + 1) * size:
		return
	var row: PackedByteArray = table.slice(from * size, (from + 1) * size)
	table.resize(maxi(table.size(), to * size))
	_laid[[archive, member]] = table.slice(0, to * size) + row + table.slice((to + 1) * size)


func _measure(species: int, dex: Dictionary, like: int) -> void:
	var near: int = like
	if dex.has("decimetres"):
		var heights: PackedByteArray = _files.member(&"zukan_data", 0)
		for other: int in range(1, Gen4Records.LAST_SPECIES + 1):
			if absi(heights.decode_s32(other * 4) - int(dex["decimetres"])) < absi(heights.decode_s32(near * 4) - int(dex["decimetres"])):
				near = other
		_put(&"zukan_data", 0, species * 4, int(dex["decimetres"]))
	for member: int in MEASURED:
		_copy_row(&"zukan_data", member, 2, species, near)
	if dex.has("hectograms"):
		for archive: StringName in [&"zukan_data", &"zukan_data_gira"]:
			_put(archive, 1, species * 4, int(dex["hectograms"]))


func _put(archive: StringName, member: int, at: int, value: int) -> void:
	if _laid.has([archive, member]):
		(_laid[[archive, member]] as PackedByteArray).encode_s32(at, value)


# The pictures, each drawn when it is first asked for.


func _draw(species: int, row: Dictionary) -> void:
	var both: Array[PackedInt32Array] = [_colours(row["palette"]["normal"]), _colours(row["palette"]["shiny"])]
	for archive: StringName in PICTURES:
		for index: int in 4 if _files.has(archive) else 0:
			_laid[[archive, species * 6 + index]] = _sheet.bind(_art(row, index >= Gen4Pics.Face.FRONT), _has_shades(row))
		for shiny: int in 2 if _files.has(archive) else 0:
			_laid[[archive, species * 6 + 4 + shiny]] = _palette.bind(both[shiny])
	for archive: StringName in HEIGHTS:
		for index: int in 4 if _files.has(archive) else 0:
			_laid[[archive, species * 4 + index]] = PackedByteArray([0])
	var icon: int = Gen4Pics.ICON_FIRST + species
	var colours: PackedInt32Array = both[0]
	if row["icon"] is Dictionary and (row["icon"]["indices"].size() as int) < ICON * ICON * 2:
		colours = colours.slice(1) + PackedInt32Array([0])
	var shared: PackedByteArray = _files.unpacked(&"poke_icon", 0).slice(COLOURS_AT)
	var maps: Array = range(3).map(func(tried: int) -> Array: return _nearest(shared.slice(tried * 32, tried * 32 + 32), colours))
	var best: int = range(3).reduce(func(one: int, other: int) -> int: return other if int(maps[other][1]) < int(maps[one][1]) else one)
	(_laid[[&"table/icon_palettes", 0]] as PackedByteArray)[species] = best
	_laid[[&"poke_icon", icon]] = _icon.bind(row, maps[best][0])
	if _family == &"heartgold":
		_walk(species, row, both)


static func _has_shades(row: Dictionary) -> bool:
	var palette: Variant = row["palette"]
	return ((palette["normal"] if palette is Dictionary else palette) as Array).size() <= TWO_SHADES


static func _art(row: Dictionary, front: bool) -> Dictionary: ## The one picture there is stands for both.
	var one: Dictionary = row["pics"]["front" if front else "back"]
	return one if not one.is_empty() else row["pics"]["back" if front else "front"]


static func _colours(told: Array) -> PackedInt32Array: ## Sixteen, the first of which is never seen.
	var out := PackedInt32Array(told)
	if told.size() <= TWO_SHADES:
		out = PackedInt32Array([WHITE, WHITE]) + out
	out.resize(16)
	return out


static func _sheet(files: Gen4Files, art: Dictionary, shades: bool) -> PackedByteArray: ## Two frames alike, side by side.
	var frame: Image = _square(art, shades)
	var out: Image = Image.create_empty(Gen4Pics.WIDTH * 2, Gen4Pics.HEIGHT, false, Image.FORMAT_R8)
	for index: int in 2:
		out.blit_rect(frame, Rect2i(0, 0, Gen4Pics.WIDTH, Gen4Pics.HEIGHT), Vector2i(index * Gen4Pics.WIDTH, 0))
	return _filled(files.unpacked(&"pokegra", 1), out.get_data())


static func _palette(files: Gen4Files, colours: PackedInt32Array) -> PackedByteArray:
	return _coloured(files.unpacked(&"pokegra", 4), colours)


static func _square(art: Dictionary, shades: bool) -> Image: ## 80 by 80 indices, standing on the last line.
	var wide: int = int(art["tiles"]) * Nds2d.TILE
	var pixels := PackedByteArray(art["indices"])
	var own: Image = Image.create_from_data(wide, wide, false, Image.FORMAT_R8, _cut_out(pixels, wide) if shades else pixels)
	var used: Rect2i = _used(own)
	var out: Image = Image.create_empty(Gen4Pics.WIDTH, Gen4Pics.HEIGHT, false, Image.FORMAT_R8)
	out.blit_rect(own, used, Vector2i((Gen4Pics.WIDTH - wide) / 2 + used.position.x, Gen4Pics.HEIGHT - used.size.y))
	return out


static func _cut_out(pixels: PackedByteArray, wide: int) -> PackedByteArray: ## Four shades have none to see through: the white around the picture is it.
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


static func _used(image: Image) -> Rect2i:
	var pixels: PackedByteArray = image.get_data()
	var wide: int = image.get_width()
	var least := Vector2i(wide, image.get_height())
	var most := Vector2i(-1, -1)
	for at: int in pixels.size():
		if pixels[at] != 0:
			least = least.min(Vector2i(at % wide, at / wide))
			most = most.max(Vector2i(at % wide, at / wide))
	return Rect2i(least, most - least + Vector2i.ONE) if most.x >= 0 else Rect2i()


static func _filled(file: PackedByteArray, pixels: PackedByteArray, at: int = PIXELS_AT) -> PackedByteArray: ## [param file] with other characters of sixteen colours.
	var out: PackedByteArray = file.duplicate()
	for index: int in pixels.size() / 2:
		out[at + index] = pixels[index * 2] | pixels[index * 2 + 1] << 4
	return out


static func _coloured(file: PackedByteArray, colours: PackedInt32Array, at: int = COLOURS_AT) -> PackedByteArray:
	var out: PackedByteArray = file.duplicate()
	for index: int in colours.size():
		out.encode_u16(at + index * 2, colours[index])
	return out


static func _small(image: Image) -> Image: ## Shrunk into an icon, each pixel what most of those under it are.
	var used: Rect2i = _used(image)
	var by: float = maxf(maxf(used.size.x / ICON_ART.x, used.size.y / ICON_ART.y), 1.0)
	var size := Vector2i((Vector2(used.size) / by).ceil())
	var from: PackedByteArray = image.get_data()
	var out := PackedByteArray()
	out.resize(ICON * ICON)
	for y: int in size.y:
		for x: int in size.x:
			var votes := PackedInt32Array()
			votes.resize(16)
			for down: int in range(int(y * by), mini(ceili((y + 1) * by), used.size.y)):
				for right: int in range(int(x * by), mini(ceili((x + 1) * by), used.size.x)):
					votes[from[(used.position.y + down) * image.get_width() + used.position.x + right]] += 1
			out[(ICON - 2 - size.y + y) * ICON + (ICON - size.x) / 2 + x] = votes.find(Array(votes).max())
	return Image.create_from_data(ICON, ICON, false, Image.FORMAT_R8, out)


static func _raised(image: Image) -> Image: ## Its second step.
	var out: Image = Image.create_empty(ICON, ICON, false, Image.FORMAT_R8)
	out.blit_rect(image, Rect2i(0, 1, ICON, ICON - 1), Vector2i.ZERO)
	return out


static func _icon(files: Gen4Files, row: Dictionary, map: PackedByteArray) -> PackedByteArray:
	var frames: Array[Image] = []
	if row["icon"] is Dictionary:
		frames = _own_icon(PackedByteArray(row["icon"]["indices"]))
	else:
		frames.append(_small(_square(_art(row, true), _has_shades(row))))
		frames.append(_raised(frames[0]))
	var pixels := PackedByteArray()
	for frame: Image in frames:
		for ink: int in Nds2d.image_to_tiles(frame):
			pixels.append(map[ink])
	return _filled(files.unpacked(&"poke_icon", Gen4Pics.ICON_FIRST + 1), pixels)


static func _own_icon(indices: PackedByteArray) -> Array[Image]: ## Two of 32 by 32, or Generation 2's strip of two by four tiles, twice as large.
	var out: Array[Image] = []
	var small: bool = indices.size() < ICON * ICON * 2
	var whole: Image = Image.create_from_data(ICON * 2 if small else ICON, 8 if small else ICON * 2, false, Image.FORMAT_R8, indices)
	for frame: int in 2:
		var image: Image = whole.get_region(Rect2i(0, frame * ICON, ICON, ICON)) if not small else Image.create(16, 16, false, Image.FORMAT_R8)
		for tile: int in 4 if small else 0:
			image.blit_rect(whole, Rect2i((frame * 4 + tile) * 8, 0, 8, 8), Vector2i(tile % 2, tile / 2) * 8)
		image.resize(ICON, ICON, Image.INTERPOLATE_NEAREST)
		out.append(image)
	return out


static func _nearest(shared: PackedByteArray, colours: PackedInt32Array) -> Array: ## `[index of each colour among those, how far off they are]`
	var map := PackedByteArray([0])
	var off: int = 0
	for ink: int in range(1, colours.size()):
		var apart: Array = range(1, 16).map(func(other: int) -> int: return _apart(colours[ink], shared.decode_u16(other * 2)))
		map.append(apart.find(apart.min()) + 1)
		off += int(apart.min())
	return [map, off]


static func _apart(one: int, other: int) -> int:
	var out: int = 0
	for channel: int in [0, 5, 10]:
		out += ((one >> channel & 31) - (other >> channel & 31)) ** 2
	return out


func _walk(species: int, row: Dictionary, both: Array[PackedInt32Array]) -> void: ## Its own look behind the player.
	var look: int = FOLLOWERS + species
	(_laid[[&"table/follower_models", 0]] as PackedByteArray).encode_u16(species * 2, look)
	for table: StringName in [&"table/follower_females", &"table/follower_forms"]:
		(_laid[[table, 0]] as PackedByteArray).encode_u16((species - 1) * 2, 0)
	_laid[[&"tp_param", look]] = _files.member(&"tp_param", 0)
	_laid[[&"mmodel", FOLLOWER_FILES + look]] = _steps.bind(row, both)
	var sprites: PackedByteArray = _member(&"table/object_sprites")
	for at: int in range(0, sprites.size() - PAIR, PAIR):
		if sprites.decode_u16(at) == Gen4FieldFollower.FIRST_PICTURE:
			var own: PackedByteArray = sprites.slice(at, at + PAIR)
			own.encode_u16(0, Gen4FieldFollower.FIRST_PICTURE + look)
			own.encode_u16(2, FOLLOWER_FILES + look)
			_laid[[&"table/object_sprites", 0]] = own + sprites
			return


static func _steps(files: Gen4Files, row: Dictionary, both: Array[PackedInt32Array]) -> PackedByteArray: ## Two up, down, to the left and to the right, in the file of a small one.
	var file: PackedByteArray = files.member(&"mmodel", FOLLOWER_FILES)
	var texture: NdsTexture = NdsTexture.open(file)
	var pixels := PackedByteArray()
	var front: Image = _small(_square(_art(row, true), _has_shades(row)))
	var right: Image = front.duplicate()
	right.flip_x()
	for frame: Image in [_small(_square(_art(row, false), _has_shades(row))), front, front, right]:
		pixels.append_array(frame.get_data() + _raised(frame).get_data())
	file = _filled(file, pixels, texture.texels_at())
	for shiny: int in 2:
		file = _coloured(file, both[shiny], texture.colours_at(shiny))
	return file


# The Pokédex's lists, eggs and tutors.


func _list(species: int, row: Dictionary, like: int) -> void:
	for member: int in LISTED:
		_enter(member, species)
	for order: int in SORTED.size():
		_enter(SORTED[order], species, _place(order, species, row))
	var letter: int = String(row["name"]).to_upper().unicode_at(0) - 65 if not String(row["name"]).is_empty() else -1
	if letter >= 0 and letter < 26:
		_enter(int(LETTERS.get(_family, Gen4PokedexOrder.FIRST_NAMES)) + letter / 3, species)
		if FIRST_LETTER.has(_family):
			_enter(FIRST_LETTER[_family] + letter, species)
	for type: int in Gen3Layout.TYPE_COUNT:
		if type != Gen4Records.TYPE_MYSTERY and type in row["types"]:
			_enter(int(FIRST_TYPE.get(_family, Gen4PokedexOrder.FIRST_TYPE)) + type - int(type > Gen4Records.TYPE_MYSTERY), species)
	for body: int in BODIES:
		var member: int = int(FIRST_BODY.get(_family, Gen4PokedexOrder.FIRST_BODY)) + body
		if like in Gen4PokedexOrder.members(_files, member):
			_enter(member, species)


func _enter(member: int, species: int, place: int = -1) -> void:
	var list: PackedByteArray = _member(&"zukan_data", member)
	var at: int = list.size() if place < 0 else place * 2
	_laid[[&"zukan_data", member]] = list.slice(0, at) + PackedByteArray([species & 0xFF, species >> 8]) + list.slice(at)


func _place(order: int, species: int, row: Dictionary) -> int: ## Before the first that comes after it.
	var list: PackedByteArray = _member(&"zukan_data", SORTED[order])
	var sizes: PackedByteArray = _member(&"zukan_data", 1 if order <= 2 else 0)
	var low: int = 0
	var high: int = list.size() / 2
	while low < high:
		var middle: int = (low + high) / 2
		var other: int = list.decode_u16(middle * 2)
		var before: int = String(row["name"]).naturalnocasecmp_to(String(_data.species(other)["name"])) if order == 0 else sizes.decode_s32(species * 4) - sizes.decode_s32(other * 4)
		if (-before if order in [1, 3] else before) < 0:
			high = middle
		else:
			low = middle + 1
	return low


func _breed(species: int, row: Dictionary) -> void:
	var first: int = species
	for step: int in Gen4Records.EVOLUTIONS:
		first = _origins.get(first, first)
	var bases: PackedByteArray = _member(&"pms")
	bases.resize(maxi(bases.size(), species * 2 + 2))
	bases.encode_u16(species * 2, first)
	_laid[[&"pms", 0]] = bases
	var archive: StringName = &"egg_move_list" if _family == &"heartgold" else &"table/egg_moves"
	_append(archive, [EGG_MOVES + species] + (row["egg_moves"] as Array) + [0xFFFF])


func _append(archive: StringName, words: Array) -> void:
	var table: PackedByteArray = _member(archive).duplicate()
	for word: int in words:
		table.append_array([word & 0xFF, word >> 8])
	_laid[[archive, 0]] = table


func _teach(species: int, row: Dictionary) -> void:
	var gold: bool = _family == &"heartgold"
	var archive: StringName = &"waza_oshie.bin" if gold else &"table/tutor_learnsets"
	var size: int = int(Gen4ScriptMoves.MASKS.get(_family, 1))
	var table: PackedByteArray = _member(&"table/tutor_moves")
	var masks: PackedByteArray = _member(archive).duplicate()
	var step: int = 4 if gold else 12
	var from: int = Gen4ScriptMoves.mask_row(species) * size
	masks.resize(maxi(masks.size(), from + size))
	for index: int in mini(table.size() / step, size * 8):
		if table.decode_u16(index * step) in row["teachable"]:
			masks[from + index / 8] |= 1 << index % 8
	_laid[[archive, 0]] = masks


# The trainers.


func _add_trainer(number: int, row: Dictionary) -> void:
	var each: int = 2 if _family == &"diamond" else Gen4Pics.TRAINER_FILES
	if (row["pic"] as Dictionary).is_empty():
		for index: int in each:
			_laid[[Gen4Pics.TRAINERS, number * each + index]] = _borrowed.bind(Gen4Pics.TRAINERS, int(row["like"]) * each + index)
	else:
		_laid[[Gen4Pics.TRAINERS, number * each]] = _sheet.bind(row["pic"], _has_shades(row))
		_laid[[Gen4Pics.TRAINERS, number * each + 1]] = _palette.bind(_colours(row["palette"]))
	var reward: int = int(row["attributes"]["base_reward"])
	if _family == &"heartgold":
		_append(&"table/trainer_prizes", [number, reward])
	else:
		var prizes: PackedByteArray = _member(&"table/trainer_prizes").duplicate()
		prizes.resize(maxi(prizes.size(), number + 1))
		prizes[number] = clampi(reward, 0, 0xFF)
		_laid[[&"table/trainer_prizes", 0]] = prizes
	var song: int = int(row["encounter_music"])
	if song >= 0:
		_append(&"table/eye_music", [number, song, song] if _family == &"heartgold" else [number, song])
