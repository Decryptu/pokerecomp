class_name Gen4PoketchIcons
extends RefCounted
## Pokémon's icons in the four colours of the watch's screen (`PoketchTask_LoadPokemonIconLuminancePalette`).

const CELLS: int = 5
const ANIMATION: int = 6
const SHADES: Array[int] = [1, 8, 15, 4] ## The screen's own colours for the icons' dark ones up to the light.
const ROWS: int = 4


static func look(data: GameData, species: int, form: int = 0, egg: bool = false) -> Gen4Cells: ## Sequences 0 and 4 stand still, 2 and 6 move.
	var files: Gen4Files = data.gen4_files()
	var member: int = Gen4Pics.ICON_FIRST + Gen4Pics.icon_number(species, form, egg)
	return Gen4Cells.from_bytes(
			files.unpacked(&"poke_icon", member if member < files.count(&"poke_icon") else Gen4Pics.ICON_FIRST),
			files.unpacked(Gen4Poketch.ARCHIVE, CELLS), files.unpacked(Gen4Poketch.ARCHIVE, ANIMATION))


static func colours(data: GameData, screen: PackedByteArray) -> PackedByteArray: ## Their [constant ROWS] palettes, out of the sixteen colours in [param screen].
	var from: PackedByteArray = Gen4Pics.icon_colours(data)
	var out: PackedByteArray = from.slice(0, ROWS * Gen4Palette.ROW * 4)
	for at: int in range(0, out.size(), 4):
		var light: int = ((out[at] >> 3) * 299 + (out[at + 1] >> 3) * 587 + (out[at + 2] >> 3) * 114) / 1000
		out.encode_u32(at, screen.decode_u32(SHADES[mini(light >> 3, SHADES.size() - 1)] * 4))
	return out
