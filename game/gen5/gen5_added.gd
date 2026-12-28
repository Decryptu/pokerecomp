class_name Gen5Added
extends NdsAdded
## What mods add to Generation 5's files. A picture of their own is one still, which [Gen5Pics] shows for want of the moving one.

const FIRST: int = 1024 ## The least number of a mod's species or class of trainers.
const GENDERS_AT: int = 18 ## In `personal`.
const BOTH: Array[int] = [0, Gen5Pics.BACK]
const INITIALS: int = 1 ## Members of the Pokédex's files with a byte for each species,
const SHAPES: int = 2 ## and one for each entry.


static func lay(data: GameData, files: Gen4Files, overlay: Gen2ContentOverlay) -> void:
	var made := Gen5Added.new()
	made._family = Gen5Layout.family(data.id)
	made.write(data, files, overlay, Gen5Records.LAST_SPECIES)


static func like(data: GameData, trainer_class: int) -> int: ## The cartridge class that one of mods takes after.
	return trainer_class if trainer_class < FIRST else int(data.trainer(trainer_class).get("like", 0))


func _add_species(species: int, row: Dictionary) -> void:
	var from: int = int(row["like"])
	_borrow(&"pokegra", 0, Gen5Pics.FILES, species, from)
	_borrow(&"poke_icon", Gen5Pics.ICONS[_family], 2, species, from)
	_borrow(&"pokefoot", Gen5Pics.FOOTPRINT_FIRST, 1, species, from)
	_copy_row(&"table/icon_palettes", 0, 1, species, from)
	var numbers: PackedByteArray = _files.member(&"personal", from)
	numbers[GENDERS_AT] = int(row["gender_ratio"])
	_laid[[&"personal", species]] = numbers
	_laid[[&"baby", species]] = _bytes([_first(species)])
	_laid[[&"egg_moves", species]] = _bytes([(row["egg_moves"] as Array).size()] + (row["egg_moves"] as Array))
	for member: int in [INITIALS, SHAPES]:
		_laid.get_or_add([&"zukan_data", member], _files.unpacked(&"zukan_data", member))
		_copy_row(&"zukan_data", member, 1, species, from)
	var letter: int = String(row["name"]).to_upper().unicode_at(0) - 65 if not String(row["name"]).is_empty() else 0
	(_laid[[&"zukan_data", INITIALS]] as PackedByteArray)[species] = clampi(letter, 0, 25)
	var nowhere := PackedByteArray([1, 1])
	nowhere.resize(_files.unpacked(&"zukan_area", from - 1).size())
	_laid[[&"zukan_area", species - 1]] = nowhere
	if _has_pictures(row):
		_draw(species, row)
	else:
		_walk(species, from)


func _walk(species: int, from: int) -> void:
	var rows: PackedByteArray = _member(&"walking_mons")
	var own := PackedByteArray()
	for at: int in range(0, rows.size() - 7, 8):
		if rows.decode_u16(at) == from and rows.decode_u16(at + 4) == 0:
			own.append_array(_bytes([species]) + rows.slice(at + 2, at + 8))
	_laid[[&"walking_mons", 0]] = own + rows


func _draw(species: int, row: Dictionary) -> void:
	for first: int in BOTH:
		_draw_still(&"pokegra", species * Gen5Pics.FILES + first, Gen5Pics.SHEET, PokeContentArt.art(row, first == 0), PokeContentArt.has_shades(row),
				Gen5Pics.POKEMON_PIECES)
	for shiny: int in 2:
		var colours: PackedInt32Array = PokeContentArt.colours(row["palette"]["shiny" if shiny == 1 else "normal"])
		_laid[[&"pokegra", species * Gen5Pics.FILES + Gen5Pics.PALETTE + shiny]] = _palette.bind(colours)
	var first_icon: int = Gen5Pics.ICONS[_family]
	var chosen: Array = PokeContentArt.icon_inks(row, _files.unpacked(&"poke_icon", 0).slice(COLOURS_AT))
	(_laid[[&"table/icon_palettes", 0]] as PackedByteArray)[species] = int(chosen[0]) * 0x11
	_laid[[&"poke_icon", first_icon + species * 2]] = _icon.bind(row, chosen[1], first_icon + 2)
	_laid[[&"poke_icon", first_icon + species * 2 + 1]] = PackedByteArray()


## Without a sheet of parts, [param parts] files after it, nor a female's own of either.
func _draw_still(archive: StringName, still: int, parts: int, art: Dictionary, shades: bool, pieces: Array[Rect2i]) -> void:
	for member: int in range(still + 1, still + parts + 2):
		_laid[[archive, member]] = PackedByteArray()
	_laid[[archive, still]] = _still.bind(archive, art, shades, pieces)


static func _still(files: Gen4Files, archive: StringName, art: Dictionary, shades: bool, pieces: Array[Rect2i]) -> PackedByteArray:
	var side: int = pieces[1].end.x - pieces[0].position.x
	var whole: Image = PokeContentArt.square(art, shades, side)
	var pixels := PackedByteArray()
	for piece: Rect2i in pieces:
		pixels.append_array(Nds2d.image_to_tiles(whole.get_region(Rect2i(piece.position - pieces[0].position, piece.size))))
	return _filled(files.unpacked(archive, Gen5Pics.FILES if archive == &"pokegra" else 0), pixels)


static func _palette(files: Gen4Files, colours: PackedInt32Array) -> PackedByteArray:
	return _coloured(files.unpacked(&"pokegra", Gen5Pics.FILES + Gen5Pics.PALETTE), colours)


func _add_trainer(number: int, row: Dictionary) -> void:
	var first: int = number * Gen5Pics.TRAINER_FILES
	if not (row["pic"] as Dictionary).is_empty():
		_draw_still(&"trfgra", first, Gen5Pics.TRAINER_SHEET, row["pic"], PokeContentArt.has_shades(row), Gen5Pics.TRAINER_PIECES)
		_laid[[&"trfgra", first + Gen5Pics.TRAINER_PALETTE]] = _palette.bind(PokeContentArt.colours(row["palette"]))
