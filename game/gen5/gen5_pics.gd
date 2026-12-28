class_name Gen5Pics
extends RefCounted

## Generation 5's pictures of Pokémon and trainers: which members a form uses (`GetPokemonDataIDBase`,
## `PokemonParty_GetIconIndex`), as one still picture or as a [Gen5Rig] that moves.

enum { STILL = 0, SHEET = 2, CELLS = 4, MOTIONS = 5, BODIES = 6, ACTS = 7, INFO = 8, BACK = 9, PALETTE = 18, FILES = 20 } ## A Pokémon's members.
enum { TRAINER_STILL, TRAINER_SHEET, TRAINER_CELLS, TRAINER_MOTIONS, TRAINER_BODIES, TRAINER_ACTS, TRAINER_INFO, TRAINER_PALETTE, TRAINER_FILES }
const FEMALE: int = 1
const LAST_SPECIES: int = 649
const MANAPHY: int = 490
const SPINDA: int = 327
const EGG_GROUP: Dictionary = {Gen5Layout.FIRST: 650, Gen5Layout.SECOND: 683} ## Manaphy's follows, then the forms'.
const DOLL: Dictionary = {Gen5Layout.FIRST: 14240, Gen5Layout.SECOND: 15020} ## The substitute's members, then the palettes of the forms that are only one.
const DOLL_FILES: int = 6 ## For each side.
const ICONS: Dictionary = {Gen5Layout.FIRST: 7, Gen5Layout.SECOND: 8} ## The first icon's member, after what they share.
const ICON_ROW_EGG: Dictionary = {Gen5Layout.FIRST: 650, Gen5Layout.SECOND: 685}
const ICON_ROW_FORMS: Dictionary = {Gen5Layout.FIRST: 651, Gen5Layout.SECOND: 686}
const POKEMON_PIECES: Array[Rect2i] = [Rect2i(-48, -48, 64, 64), Rect2i(16, -48, 32, 64), Rect2i(-48, 16, 64, 32), Rect2i(16, 16, 32, 32)] ## The hardware sprites a still picture is stored as.
const TRAINER_PIECES: Array[Rect2i] = [Rect2i(-40, -40, 64, 64), Rect2i(24, -40, 16, 64), Rect2i(-40, 24, 32, 16), Rect2i(-8, 24, 32, 16), Rect2i(24, 24, 16, 16)]
const SPOT_ORDER: Array[int] = [2, 1, 0, 3]
const STILL_SPOT := Vector2i(22, 16) ## Where Spinda's face is on the still picture;
const SPOT_FRAMES: int = 40 ## on the sheet it is at the corner, and again so far below with its eyes shut.
const FOOTPRINT_FIRST: int = 5 ## Added to a species for its member.
const FOOTPRINT_FORMS: Array[Vector2i] = [
	Vector2i(487, 1), Vector2i(492, 1), Vector2i(646, 1), Vector2i(646, 2), Vector2i(647, 1), Vector2i(641, 1), Vector2i(642, 1), Vector2i(645, 1),
]
const KEPT: int = 24 ## Rigs.

const COLOURS_AT: int = 0x28 ## In a palette file.

static var _rigs: Dictionary = {}


static func rig(data: GameData, mon: Dictionary, back: bool = false) -> Gen5Rig: ## Of a Pokémon record.
	return rig_of(data, int(mon["species"]), _gender(data, mon), back, _shiny(mon), int(mon.get("form", 0)), int(mon.get("personality", 0)), bool(mon.get("egg", false)))


static func costumed(data: GameData, mon: Dictionary, back: bool = false) -> Gen5Rig: ## With the marks a Musical's costume hangs on; both pairs have the first's pictures.
	var species: int = data.species_like(int(mon["species"]))
	var form: int = int(mon.get("form", 0)) if species == int(mon["species"]) else 0
	var first: int = _group(data, species, form, false, Gen5Layout.FIRST) * FILES + (BACK if back else 0)
	var sheet: int = _sexed(data.gen4_files(), &"musical_poke", first + SHEET, _gender(data, mon))
	return _kept(data, [&"musical_poke", sheet, _palette(data, species, form, _shiny(mon), false, Gen5Layout.FIRST), 0], func(files: Gen4Files, palette: PackedByteArray) -> Gen5Rig:
		return _open(files, &"musical_poke", sheet, first + MOTIONS, palette, true))


static func still(data: GameData, mon: Dictionary, back: bool = false) -> Array: ## `[a cell of 96 by 96, colours]` of a Pokémon record.
	return still_of(data, int(mon["species"]), _gender(data, mon), back, _shiny(mon), int(mon.get("form", 0)), int(mon.get("personality", 0)), bool(mon.get("egg", false)))


static func words(data: GameData, mon: Dictionary) -> PackedByteArray: ## The sixteen colours of both, as a texture takes them.
	var member: int = _palette(data, int(mon["species"]), int(mon.get("form", 0)), _shiny(mon), bool(mon.get("egg", false)))
	return data.gen4_files().unpacked(&"pokegra", member).slice(COLOURS_AT, COLOURS_AT + 32)


static func _shiny(mon: Dictionary) -> bool:
	return bool(mon["shiny"]) if mon.has("shiny") else Gen4Mon.is_shiny(mon)


static func _gender(data: GameData, mon: Dictionary) -> int:
	return int(mon.get("gender", 0)) if mon.has("gender") or not mon.has("personality") else Gen4Mon.gender(data, mon)


static func rig_of(data: GameData, species: int, gender: int = 0, back: bool = false, shiny: bool = false, form: int = 0, personality: int = 0, egg: bool = false) -> Gen5Rig:
	var first: int = _group(data, species, form, egg) * FILES + (BACK if back else 0)
	var sheet: int = _sexed(data.gen4_files(), &"pokegra", first + SHEET, gender)
	var spotted: bool = species == SPINDA and not egg and not back
	return _kept(data, [&"pokegra", sheet, _palette(data, species, form, shiny, egg), personality if spotted else 0], func(files: Gen4Files, palette: PackedByteArray) -> Gen5Rig:
		var out: Gen5Rig = _open(files, &"pokegra", sheet, first + MOTIONS, palette)
		if spotted:
			_spot(files, out.sheet, personality, Vector2i.ZERO, 2)
		return out)


static func still_of(data: GameData, species: int, gender: int = 0, back: bool = false, shiny: bool = false, form: int = 0, personality: int = 0, egg: bool = false) -> Array:
	var files: Gen4Files = data.gen4_files()
	var member: int = _sexed(files, &"pokegra", _group(data, species, form, egg) * FILES + (BACK if back else 0) + STILL, gender)
	var cells: Gen4Cells = _pieces(files.unpacked(&"pokegra", member), POKEMON_PIECES)
	if species == SPINDA and not egg and not back:
		_spot(files, cells.image(0), personality, STILL_SPOT, 1)
	return [cells, Nds2d.palette(files.unpacked(&"pokegra", _palette(data, species, form, shiny, egg)))]


static func doll(data: GameData, back: bool = false) -> Gen5Rig: ## `BattleViewMultiCellSprite_SetSubstitute`.
	var first: int = DOLL[Gen5Layout.family(data.id)]
	var sheet: int = first + (DOLL_FILES if back else 0)
	return _kept(data, [&"pokegra", sheet, first + DOLL_FILES * 2, 0], func(files: Gen4Files, palette: PackedByteArray) -> Gen5Rig:
		return _open(files, &"pokegra", sheet, sheet + 2, palette))


static func trainer(data: GameData, trainer_class: int, back: bool = false) -> Gen5Rig:
	var first: int = (trainer_back(data, trainer_class) if back else trainer_picture(data, trainer_class)) * TRAINER_FILES
	var archive: StringName = &"trbgra" if back else &"trfgra"
	return _kept(data, [archive, first, first + TRAINER_PALETTE, 0], func(files: Gen4Files, palette: PackedByteArray) -> Gen5Rig:
		return _open(files, archive, first + TRAINER_SHEET, first + TRAINER_MOTIONS, palette))


static func trainer_still(data: GameData, trainer_class: int) -> Array: ## As [method still_of], 80 by 80; empty for the many that no menu shows.
	var files: Gen4Files = data.gen4_files()
	var first: int = trainer_picture(data, trainer_class) * TRAINER_FILES
	return [_pieces(files.unpacked(&"trfgra", first), TRAINER_PIECES), Nds2d.palette(files.unpacked(&"trfgra", first + TRAINER_PALETTE))]


static func trainer_picture(data: GameData, trainer_class: int) -> int: ## `TRAINER_CLASS_RESOURCES`.
	if trainer_class >= Gen5Added.FIRST and data.gen4_files().holds(&"trfgra", trainer_class * TRAINER_FILES):
		return trainer_class
	trainer_class = Gen5Added.like(data, trainer_class)
	var table: PackedByteArray = Gen5Tables.of(data.gen4_files(), &"trainer_pictures")
	var at: int = trainer_class * _class_bytes(data)
	return table[at] if at < table.size() else 0


static func trainer_is_female(data: GameData, trainer_class: int) -> bool:
	var first: bool = Gen5Layout.family(data.id) == Gen5Layout.FIRST
	var table: PackedByteArray = Gen5Tables.of(data.gen4_files(), &"trainer_sexes" if first else &"trainer_pictures")
	var at: int = trainer_class if first else trainer_class * 4 + 1
	return at < table.size() and table[at] == 1


static func trainer_back(data: GameData, trainer_class: int) -> int: ## Any class without one has the player's, and in the sequels the wrong one of the two.
	if Gen5Layout.family(data.id) == Gen5Layout.FIRST:
		return trainer_class if (trainer_class + 1) * TRAINER_FILES <= data.gen4_files().count(&"trbgra") else 0
	var table: PackedByteArray = Gen5Tables.of(data.gen4_files(), &"trainer_backs")
	for at: int in range(0, table.size(), 4):
		if table.decode_u16(at) == trainer_class:
			return table.decode_u16(at + 2)
	return 0 if trainer_is_female(data, trainer_class) else 1


static func _class_bytes(data: GameData) -> int:
	return 1 if Gen5Layout.family(data.id) == Gen5Layout.FIRST else 4


static func icon(data: GameData, species: int, gender: int = 0, form: int = 0, egg: bool = false) -> Gen4Cells: ## 32 by 32; its sequences are a Pokémon's bounce by its health.
	var files: Gen4Files = data.gen4_files()
	var first: int = ICONS[Gen5Layout.family(data.id)]
	var group: int = _group(data, species, form, egg)
	return Gen4Cells.open(files, &"poke_icon", _sexed(files, &"poke_icon", first + (group if egg or species <= LAST_SPECIES else species) * 2, gender), first - 1, first - 2)


static func icon_row(data: GameData, species: int, gender: int = 0, form: int = 0, egg: bool = false) -> int: ## Which of the icons' three palettes.
	var family: StringName = Gen5Layout.family(data.id)
	var number: int = species
	if egg:
		number = int(ICON_ROW_EGG[family]) + int(species == MANAPHY)
	elif _drawn_form(data, species, form) > 0:
		number = int(ICON_ROW_FORMS[family]) + int(data.species(species)["form_pictures"]) + form
	var table: PackedByteArray = Gen5Tables.of(data.gen4_files(), &"icon_palettes")
	return table[number] >> (4 if gender == FEMALE else 0) & 15 if number < table.size() else 0


static func icon_colours(data: GameData, box: bool = false) -> PackedByteArray: ## The sequels' boxes have their own.
	return Nds2d.palette(data.gen4_files().unpacked(&"poke_icon", 1 if box and Gen5Layout.family(data.id) == Gen5Layout.SECOND else 0))


static func footprint(data: GameData, species: int, form: int = 0) -> Gen4Cells: ## 16 by 16, in row 0 of [method footprint_colours].
	var files: Gen4Files = data.gen4_files()
	var own: int = FOOTPRINT_FORMS.find(Vector2i(species, form))
	var picture: PackedByteArray = files.unpacked(&"footprints", own) if own >= 0 and own < files.count(&"footprints") else files.unpacked(&"pokefoot", FOOTPRINT_FIRST + species)
	return Gen4Cells.from_bytes(picture, files.unpacked(&"pokefoot", 2 if species <= 493 and own >= 0 else 4), files.unpacked(&"pokefoot", 3))


static func footprint_colours(data: GameData) -> PackedByteArray:
	return Nds2d.palette(data.gen4_files().unpacked(&"pokefoot", 0))


static func _drawn_form(data: GameData, species: int, form: int) -> int: ## 0 for one that has only a palette, or does not exist.
	var row: Dictionary = data.species(species)
	return form if form > 0 and form < int(row.get("forms", 0)) and not bool(row.get("palette_forms", false)) else 0


static func _group(data: GameData, species: int, form: int, egg: bool, family: StringName = Gen5Layout.family(data.id)) -> int:
	var eggs: int = EGG_GROUP[family]
	if egg:
		return eggs + int(species == MANAPHY)
	form = _drawn_form(data, species, form)
	if form > 0:
		return eggs + 2 + _first_form(data, species, family) + form - 1
	return species - 2 if species > LAST_SPECIES + 2 and species < Gen5Added.FIRST else species


static func _first_form(data: GameData, species: int, family: StringName) -> int: ## The picture of its second form, in the older numbering too.
	if family == Gen5Layout.family(data.id):
		return int(data.species(species)["form_pictures"])
	return data.gen4_files().member(&"personal_bw1", species).decode_u16(30)


static func _palette(data: GameData, species: int, form: int, shiny: bool, egg: bool, family: StringName = Gen5Layout.family(data.id)) -> int:
	var row: Dictionary = data.species(species)
	if not egg and form > 0 and form < int(row.get("forms", 0)) and bool(row.get("palette_forms", false)):
		return int(DOLL[family]) + DOLL_FILES * 2 + 1 + (_first_form(data, species, family) + form - 1) * 2 + int(shiny)
	return _group(data, species, form, egg, family) * FILES + PALETTE + int(shiny)


static func _sexed(files: Gen4Files, archive: StringName, member: int, gender: int) -> int: ## The female's picture follows the male's, if there is one.
	return member + 1 if gender == FEMALE and not files.member(archive, member + 1).is_empty() else member


static func _open(files: Gen4Files, archive: StringName, sheet: int, motions: int, palette: PackedByteArray, marked: bool = false) -> Gen5Rig:
	var parts: PackedByteArray = files.unpacked(archive, sheet)
	if parts.is_empty(): # Of a mod: only a still.
		var one: bool = archive == &"pokegra"
		return Gen5Rig.whole(_pieces(files.unpacked(archive, sheet - (SHEET if one else TRAINER_SHEET)), POKEMON_PIECES if one else TRAINER_PIECES).image(0), palette)
	return Gen5Rig.from_bytes(parts, files.unpacked(archive, motions), files.unpacked(archive, motions + 1), files.unpacked(archive, motions + 2), files.unpacked(archive, motions + 3), palette, marked)


static func _kept(data: GameData, key: Array, make: Callable) -> Gen5Rig: ## `[archive, sheet, palette, spots]`.
	var files: Gen4Files = data.gen4_files()
	var name: Array = key + [files.get_instance_id()]
	if not _rigs.has(name):
		if _rigs.size() >= KEPT:
			_rigs.erase(_rigs.keys()[0])
		_rigs[name] = make.call(files, files.unpacked(key[0], key[2]))
	return _rigs[name]


static func _pieces(file: PackedByteArray, pieces: Array[Rect2i]) -> Gen4Cells:
	var out := Gen4Cells.new()
	out.use_characters(file)
	out.across = 0
	var tile: int = 0
	var cell: Array = []
	for piece: Rect2i in pieces:
		cell.append({
			"x": piece.position.x, "y": piece.position.y, "size": piece.size, "tile": tile, "palette": 0, "deep": false, "double": false, "hidden": false,
			"flip_x": false, "flip_y": false,
		})
		tile += piece.get_area() / 64
	out.cells = [cell]
	return out


static func _spot(files: Gen4Files, on: Image, personality: int, corner: Vector2i, frames: int) -> void: ## Spinda's four spots, each moved by a byte of the personality.
	var table: PackedByteArray = Gen5Tables.of(files, &"spinda_spots")
	var at: int = 0
	for spot: int in SPOT_ORDER:
		var nudge: int = personality >> spot * 8 & 0xFF
		while at + 1 < table.size() and table[at] != 0xFF:
			for frame: int in frames:
				var pixel: Vector2i = corner + Vector2i(table[at] + (nudge & 15) - 8, table[at + 1] + (nudge >> 4) - 8 + frame * SPOT_FRAMES)
				var index: int = on.get_pixelv(pixel).r8 if Rect2i(Vector2i.ZERO, on.get_size()).has_point(pixel) else 0
				if index in [1, 2, 3]:
					on.set_pixelv(pixel, Color8(index + 5, 0, 0))
			at += 2
		at = (at + 2 + 3) & ~3
