class_name Gen3MonAssets
extends RefCounted # pokemon.c's and party_menu's tables, by [Gen3Assets]' `mon` section.

const ICON_BYTES: int = 0x400
const EFFECT_BYTES: int = 10 # The longest `gItemEffect_*`, padded; the first six are `ITEM0` to `ITEM5` and the rest its arguments.
const FIRST_EFFECT_ITEM: int = 13 # ITEM_POTION.
const EFFECT_ARGUMENT_START: int = 6

const TABLE: Dictionary = {
	"experience": [0xCA0, 0x1FDF90, 0x1FDF20, 0x253B54, 0x253B30, 0x31F72C],
	"tmhm_learnsets": [0xCE0, 0x1FD108, 0x1FD098, 0x252C38, 0x252C14, 0x31E898],
	"egg_moves": [0x8E6, 0x2091F4, 0x209184, 0x25EF7C, 0x25EF5C, 0x32ADD8],
	"tutor_moves": [[0, 0, 0x1E, 0x1E, 0x3C], 0, 0, 0x459BC0, 0x4595F0, 0x61500C],
	"tutor_learnsets": [[0, 0, 0x338, 0x338, 0x670], 0, 0, 0x459BDE, 0x45960E, 0x615048],
	"steven_mons": [[0, 0, 0, 0, 0x3C], 0, 0, 0, 0, 0x5DD6D0], # Whom Steven brings to Mossdeep's Space Center.
	"icon_palette_indices": [0x1B8, 0x3BC41C, 0x3BC478, 0x3D3EF0, 0x3D3D2C, 0x57C388],
	"icon_palettes": [0x60, 0xE966D8, 0xE966D8, 0x3D37B0, 0x3D35EC, 0xDDE1F8],
}
const ICONS: Array[int] = [0x3BBD3C, 0x3BBD98, 0x3D3810, 0x3D364C, 0x57BCA8]
const ITEM_EFFECTS: Array[int] = [0x1FCDFC, 0x1FCD8C, 0x25292C, 0x252908, 0x31E58C]
const ITEM_EFFECT_COUNT: int = 163


static func extra(rom: RomFile, game: int, put: Callable) -> String:
	var icons := PackedByteArray()
	for species: int in Gen3Layout.PIC_TABLE_COUNT:
		var icon: PackedByteArray = Gen3Assets.pointed(rom, ICONS[game], species, ICON_BYTES)
		if icon.is_empty():
			return "gMonIconTable row %d leaves the dump." % species
		icons.append_array(icon)
	put.call("icons", icons, ICONS[game])
	var effects := PackedByteArray()
	for row: int in ITEM_EFFECT_COUNT:
		var effect := PackedByteArray()
		if rom.u32le(ITEM_EFFECTS[game] + row * 4) != 0:
			effect = Gen3Assets.pointed(rom, ITEM_EFFECTS[game], row, EFFECT_BYTES)
			if effect.is_empty():
				return "gItemEffectTable row %d leaves the dump." % row
		effect.resize(EFFECT_BYTES)
		effects.append_array(effect)
	put.call("item_effects", effects, ITEM_EFFECTS[game])
	var layout: Dictionary = Gen3Layout.for_id(rom.id)
	put.call("egg_pic", Gen3Pics.read(rom, layout, "front_pics", Gen3Layout.SPECIES_EGG), 0)
	put.call("egg_palette", Gen3Pics.read(rom, layout, "normal_palettes", Gen3Layout.SPECIES_EGG), 0)
	return ""
