class_name Gen4Pics
extends RefCounted

## Pokémon and trainer pictures: which members a form uses (`BuildPokemonSpriteTemplate`,
## `PokeIconSpriteIndex`), and their pixels undone from the stream they are stored under.

enum Face { BACK = 0, FRONT = 2 } ## Added to a species' first member, as the source has it.
const FEMALE: int = 1
const WIDTH: int = 80 ## One frame; a front picture has two side by side.
const HEIGHT: int = 80
const PIXELS: int = 160 * 80
const SPOTS: Array[int] = [0xD2, 0x68, 0, 0x1BC] ## Where each of Spinda's runs of coordinates starts in the table.
const SPOT_SHIFT: int = 14 ## How much further left they lie on the second frame.
const EGG: int = 494
const BAD_EGG: int = 495
const MANAPHY: int = 490
const SPINDA: int = 327
const FORMS: Dictionary = { ## Species: first picture, what a face counts, what a form counts, first Platinum palette, palettes a form.
	386: [0, 0.5, 2, 154, 0], 201: [8, 0.5, 2, 156, 0], 351: [64, 2, 1, 158, 1], 412: [72, 0.5, 2, 166, 2], 413: [78, 0.5, 2, 172, 2],
	422: [84, 1, 1, 178, 2], 423: [88, 1, 1, 182, 2], 421: [92, 1, 1, 186, 1], 493: [96, 0.5, 2, 190, 2], 494: [132, 0, 1, 226, 1], 495: [132, 0, 0, 226, 0],
	492: [134, 0.5, 2, 228, 2], 479: [138, 0.5, 2, 232, 2], 487: [150, 0.5, 2, 244, 2],
}
const SHINY_STEPS: Dictionary = {351: 4, 421: 2}
const TRAINERS: StringName = &"trfgra"
const TRAINER_FILES: int = 5 ## Of a class, in the later games.
const PICHU: int = 172 ## Its third ear shape is HeartGold's only.
const PICHU_FORM: Array = [154, 0.5, 2, 248, 2]
const PALETTE_SHIFT: Dictionary = {&"diamond": -20, &"heartgold": 4}
const HEIGHTS: Dictionary = { ## Species: first `height_o` member, what a face counts, what a form counts (`LoadPokemonSpriteYOffset`).
	412: [72, 0.5, 2], 413: [78, 0.5, 2], 422: [84, 1, 1], 423: [88, 1, 1], 421: [92, 1, 1], 493: [96, 0.5, 2], 351: [64, 2, 1], 386: [0, 0.5, 2],
	201: [8, 0.5, 2], EGG: [132, 0, 1], BAD_EGG: [132, 0, 0], 492: [136, 0.5, 2], 479: [140, 0.5, 2], 487: [152, 0.5, 2],
}
const STANCES: Dictionary = {&"platinum": &"poke_data", &"heartgold": &"a/1/8/0"} ## Rows of [constant STANCE_ROW] bytes, the last three being these.
const STANCE_ROW: int = 89
const STANCES_ELSEWHERE: Array[StringName] = [&"poke_yofs", &"poke_shadow_ofx", &"poke_shadow"]
const ICON_FIRST: int = 7
const ICONS: Dictionary = {386: 496, 201: 500, 412: 527, 413: 529, 422: 531, 423: 532, 487: 533, 492: 534, 479: 535}
const ICON_CELLS: Array[int] = [2, 1] ## The 128 KB mapping's cells and their animations.
const OLDER: String = "dp_" ## Before the names of the files the later games have from Diamond.
const PLATINUM_ONLY: Array[int] = [479, 487, 492] ## Diamond and Pearl know one form of these.

static var _icon_palettes: Dictionary = {}


static func members(data: GameData, species: int, gender: int, face: int, shiny: bool, form: int = 0) -> Array: ## `[archive, picture, palette]`.
	var family: StringName = Gen4Layout.family(data.id)
	var row: Array = FORMS.get(species, [])
	if family == &"diamond" and species in PLATINUM_ONLY or species == 492 and form == 0 and family == &"diamond":
		row = []
	elif species == PICHU and form > 0 and family == &"heartgold":
		row = PICHU_FORM
	if row.is_empty():
		return [&"pokegra", species * 6 + face + (0 if gender == FEMALE else 1), species * 6 + 4 + int(shiny)]
	var palette: int = int(row[3]) + int(PALETTE_SHIFT.get(family, 0)) + int(shiny) * int(SHINY_STEPS.get(species, 1 if species < EGG else 0)) + form * int(row[4])
	return [&"otherpoke", int(row[0]) + int(face * float(row[1])) + form * int(row[2]), palette]


## `BuildPokemonSpriteTemplateDP`: the later games' contests and photos show Diamond's pictures, the forms Diamond has none of aside.
static func older_members(data: GameData, species: int, gender: int, face: int, shiny: bool, form: int = 0) -> Array:
	var now: Array = members(data, species, gender, face, shiny, form)
	if not _has_older(data, species, form) or species == PICHU and form > 0:
		return now
	if species in PLATINUM_ONLY:
		return [StringName(OLDER + "pokegra"), species * 6 + face + (0 if gender == FEMALE else 1), species * 6 + 4 + int(shiny)]
	return [StringName(OLDER + String(now[0])), now[1], int(now[2]) + (int(PALETTE_SHIFT[&"diamond"]) - int(PALETTE_SHIFT.get(Gen4Layout.family(data.id), 0)) if now[0] == &"otherpoke" else 0)]


static func _has_older(data: GameData, species: int, form: int) -> bool:
	return data.gen4_files().has(StringName(OLDER + "pokegra")) and not (species in PLATINUM_ONLY and form > 0)


static func pixels(data: GameData, archive: StringName, member: int) -> PackedByteArray: ## 160 by 80 indices, row by row.
	var file: PackedByteArray = data.gen4_files().unpacked(archive, member)
	if file.size() < 0x30:
		return PackedByteArray()
	var family: StringName = Gen4Layout.family(data.id)
	var backwards: bool = family == &"diamond" or family == &"heartgold" and archive == TRAINERS or String(archive).begins_with(OLDER)
	return Nds2d.nibbles(decrypted(file.slice(0x30, 0x30 + PIXELS / 2), backwards))


static func height(data: GameData, mon: Dictionary, face: int = Face.FRONT, older: bool = false) -> int: ## Pixels its picture is drawn lower by.
	var species: int = int(mon["species"])
	var row: Array = HEIGHTS.get(species, [])
	var from: String = OLDER if older and _has_older(data, species, int(mon.get("form", 0))) else ""
	if row.is_empty() or (from == OLDER or Gen4Layout.family(data.id) == &"diamond") and species in PLATINUM_ONLY:
		return _byte(data.gen4_files().member(StringName(from + "height"), species * 4 + face + int(_gender(data, mon) != FEMALE)), 0)
	return _byte(data.gen4_files().member(StringName(from + "height_o"), int(row[0]) + int(face * float(row[1])) + int(mon.get("form", 0)) * int(row[2])), 0)


static func stance(data: GameData, species: int) -> Vector3i: ## How high it hovers, how far aside its shadow lies and the shadow's size, 0 to 3.
	var family: StringName = Gen4Layout.family(data.id)
	if STANCES.has(family):
		var row: PackedByteArray = data.gen4_files().member(STANCES[family], 0)
		var at: int = species * STANCE_ROW + STANCE_ROW - 3
		return Vector3i(_byte(row, at), _byte(row, at + 1), _byte(row, at + 2)) if species < EGG else Vector3i.ZERO
	var each: Array = STANCES_ELSEWHERE.map(func(archive: StringName) -> int: return _byte(data.gen4_files().member(archive, 0), species))
	return Vector3i(each[0], each[1], each[2])


static func _byte(bytes: PackedByteArray, at: int) -> int:
	return bytes.decode_s8(at) if at < bytes.size() else 0


static func decrypted(bytes: PackedByteArray, backwards: bool) -> PackedByteArray: ## `PokemonSprite_DecryptPt`, or `DecryptDP` from the end.
	var out: PackedByteArray = bytes.duplicate()
	var words: int = bytes.size() / 2
	var key: int = bytes.decode_u16((words - 1) * 2 if backwards else 0)
	for index: int in words:
		var at: int = (words - 1 - index if backwards else index) * 2
		out.encode_u16(at, bytes.decode_u16(at) ^ (key & 0xFFFF))
		key = key * 0x41C64E6D + 0x6073 & 0xFFFFFFFF
	return out


static func picture(data: GameData, mon: Dictionary, face: int = Face.FRONT, older: bool = false) -> Array: ## `[cells with a picture for each frame, colours]` for a Pokémon record.
	var species: int = int(mon["species"])
	var form: int = int(mon.get("form", 0))
	if bool(mon.get("egg", false)):
		form = 1 if species == MANAPHY else 0
		species = EGG
	return of(data, species, _gender(data, mon), face, bool(mon.get("shiny", Gen4Mon.is_shiny(mon))), form, int(mon.get("personality", 0)), older)


static func _gender(data: GameData, mon: Dictionary) -> int: ## A record as it is saved has only its personality to tell.
	return int(mon.get("gender", 0)) if mon.has("gender") or not mon.has("personality") else Gen4Mon.gender(data, mon)


static func of(data: GameData, species: int, gender: int = 0, face: int = Face.FRONT, shiny: bool = false, form: int = 0, personality: int = 0, older: bool = false) -> Array:
	var where: Array = older_members(data, species, gender, face, shiny, form) if older else members(data, species, gender, face, shiny, form)
	var whole: PackedByteArray = pixels(data, where[0], where[1])
	if species == SPINDA and face == Face.FRONT:
		whole = _spotted(data, whole, personality)
	return [frames(whole), Nds2d.palette(data.gen4_files().unpacked(where[0], where[2]))]


static func trainer(data: GameData, trainer_class: int) -> Array: ## As [method of], of a class of trainers.
	var files: Gen4Files = data.gen4_files()
	if Gen4Layout.family(data.id) == &"diamond":
		return [frames(pixels(data, TRAINERS, trainer_class * 2)), Nds2d.palette(files.unpacked(TRAINERS, trainer_class * 2 + 1))]
	var first: int = trainer_class * TRAINER_FILES
	return [Gen4Cells.open(files, TRAINERS, first, first + 2, first + 3), Nds2d.palette(files.unpacked(TRAINERS, first + 1))]


static func frames(whole: PackedByteArray) -> Gen4Cells: ## A 160 by 80 sheet as two pictures about their middles.
	var out: Gen4Cells = Gen4Cells.picture(PackedByteArray([0]), 1, 1)
	if whole.size() < PIXELS:
		return out
	var sheet: Image = Image.create_from_data(WIDTH * 2, HEIGHT, false, Image.FORMAT_R8, whole)
	var both: Array[PackedByteArray] = []
	for index: int in 2:
		both.append(sheet.get_region(Rect2i(index * WIDTH, 0, WIDTH, HEIGHT)).get_data())
	return Gen4Cells.pictures(both, WIDTH, HEIGHT)


static func _spotted(data: GameData, whole: PackedByteArray, personality: int) -> PackedByteArray: ## Spinda's four spots, each moved by a byte of the personality, on both frames.
	var table: PackedByteArray = data.gen4_files().member(&"table/spinda_spots")
	var out: PackedByteArray = whole.duplicate()
	for spot: int in SPOTS.size():
		var nudge: int = personality >> (spot * 8) & 0xFF
		var at: int = SPOTS[spot]
		while at + 1 < table.size() and table[at] != 0xFF:
			var x: int = table[at] + (nudge & 15) - 8
			var row: int = (table[at + 1] + (nudge >> 4) - 8) * WIDTH * 2
			for corner: int in [row + x, row + x + WIDTH - SPOT_SHIFT]:
				if corner >= 0 and corner < out.size() and out[corner] >= 1 and out[corner] <= 3:
					out[corner] += 5
			at += 2
	return out


static func icon(data: GameData, species: int, form: int = 0, egg: bool = false) -> Gen4Cells: ## 32 by 32, sequences 0 to 5 for a Pokémon's bounce by its health.
	var number: int = icon_number(species, form, egg)
	var files: Gen4Files = data.gen4_files()
	var member: int = ICON_FIRST + number
	return Gen4Cells.open(files, &"poke_icon", member if member < files.count(&"poke_icon") else ICON_FIRST, 6, 5)


static func icon_number(species: int, form: int = 0, egg: bool = false) -> int:
	if egg:
		return BAD_EGG if species == MANAPHY else EGG
	if form > 0 and ICONS.has(species):
		return int(ICONS[species]) + form - 1
	return species if species < EGG else 0


static func icon_row(data: GameData, species: int, form: int = 0, egg: bool = false) -> int: ## Which of the icons' three palettes.
	if not _icon_palettes.has(data.id):
		_icon_palettes[data.id] = data.gen4_files().member(&"table/icon_palettes")
	var table: PackedByteArray = _icon_palettes[data.id]
	var number: int = icon_number(species, form, egg)
	return table[number] if number < table.size() else 0


static func icon_colours(data: GameData) -> PackedByteArray:
	return Nds2d.palette(data.gen4_files().unpacked(&"poke_icon", 0))
