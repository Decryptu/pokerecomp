class_name Gen3Added
extends RefCounted # The species mods add, as rows past the last of the cartridge's own tables: what a mod's row leaves out is that of the species it is `like`.

const FIRST: int = Gen2ContentOverlay.FIRST_GEN3_MOD_NUMBER
const NOBODY: int = 252 # `SPECIES_OLD_UNOWN_B`, a question mark in every table, stands in once the mod is gone.
const TABLES: Dictionary = { # By section, the bytes a species has in a run.
	&"mon": {"icon_palette_indices": 1}, &"battle_ui": {"front_coords": 4, "back_coords": 4, "elevations": 1},
	&"egg_hatch": {"front_places": 4}, &"trade": {"one_sided": 1}, &"dex": {"footprints": Gen3DexAssets.FOOTPRINT_SIZE},
}
const PLACES: Dictionary = {"front_coords": true, "front_places": true, "back_coords": false} # Whether the picture it measures is the front one.
const ORDERS: Array[String] = ["order_name", "order_weight", "order_height", "order_type"]
const ICON_BYTES: int = Gen3MonAssets.ICON_BYTES
const SCALES: Array[String] = ["pokemon_scale", "pokemon_offset", "trainer_scale", "trainer_offset"]
const ACROSS: int = 38 # Letters in a line of the Pokédex.
const EGG_MOVES: int = 20000

var _data: GameData
var _overlay: Gen2ContentOverlay
var _numbers: Array[int] = []
var _last: int = FIRST - 1
var _rows: Dictionary[int, Dictionary] = {}
var _pictures: Dictionary[Array, PackedByteArray] = {}


func _init(data: GameData, overlay: Gen2ContentOverlay) -> void:
	_data = data
	_overlay = overlay
	if overlay != null:
		_numbers = overlay.defined_numbers(Gen2ContentOverlay.KIND_SPECIES)
		_last = maxi(_last, _numbers.max() if not _numbers.is_empty() else _last)
	Gen3Pictures.forget()


func reach(number: int, sections: Dictionary) -> void: # Tables already read are widened up to a species no mod has now.
	if number > _last:
		_last = number
		for section: StringName in sections:
			_widen(section, sections[section])


func species(number: int) -> Dictionary:
	if not _rows.has(number):
		_rows[number] = _row(number)
	return _rows[number]


func _row(number: int) -> Dictionary:
	var index: int = Gen3Layout.PIC_TABLE_COUNT + number - FIRST
	if number not in _numbers:
		var mark: PackedByteArray = _data.gen3_assets(&"dex").bytes("unknown_palette_pic")
		var colors: Array = range(mark.size() / 2).map(func(at: int) -> int: return mark.decode_u16(at * 2))
		return Gen2ContentOverlay.UNKNOWN_LATE_SPECIES.merged({"number": number, "index": index, "hoenn_number": 0, "palette": {"normal": colors, "shiny": colors},
			"dex": _measured({"category": "????????", "height": 0, "weight": 0, "pages": [""]})}, true)
	var out: Dictionary = _overlay.resolve(Gen2ContentOverlay.KIND_SPECIES, number, {}).duplicate()
	if not _data.has_species(int(out["like"])) or int(out["like"]) >= FIRST:
		out["like"] = Gen2ContentOverlay.DITTO
	var like: Dictionary = _data.species(int(out["like"]))
	out.merge({"index": index, "hoenn_number": 0, "drawn": _is_drawn(out), "dex": _measured(out["dex"])}, true)
	if out["drawn"]:
		out["four_shades"] = PokeContentArt.has_shades(out)
		out["palette"] = {"normal": Array(PokeContentArt.colours(out["palette"]["normal"])), "shiny": Array(PokeContentArt.colours(out["palette"]["shiny"]))}
	else:
		out["palette"] = like.get("palette", out["palette"])
	out["pic_frames"] = like.get("pic_frames", {})
	return out


static func _is_drawn(row: Dictionary) -> bool:
	return not (row["pics"]["front"] as Dictionary).is_empty() or not (row["pics"]["back"] as Dictionary).is_empty()


func _measured(told: Dictionary) -> Dictionary: # Beside the player as the cartridge's species nearest in height is, in lines as long as its Pokédex has.
	var out: Dictionary = told.duplicate()
	var near: Dictionary = {}
	for other: int in range(1, _data.species_count() + 1):
		var dex: Dictionary = _data.species(other)["dex"]
		if near.is_empty() or absi(int(dex["height"]) - int(out["height"])) < absi(int(near["height"]) - int(out["height"])):
			near = dex
	for scale: String in SCALES:
		out[scale] = near.get(scale, 0)
	var lines: PackedStringArray = Gen2TextLayout.wrap_lines(" ".join(PackedStringArray(out["pages"])).replace("\n", " "), ACROSS)
	var first: int = (lines.size() + 1) / 2 if (near.get("pages", []) as Array).size() > 1 else lines.size()
	out["pages"] = ["\n".join(lines.slice(0, first))] + (["\n".join(lines.slice(first))] if (near.get("pages", []) as Array).size() > 1 else [])
	return out


func picture(number: int, back: bool, frame: int) -> Dictionary: # As [method GameData.species_pic] gives a mod's.
	var row: Dictionary = species(number)
	if not bool(row.get("drawn", row.has("unknown"))):
		return _data.species_pic(int(row["like"]), back, frame)
	var key: Array = [number, back]
	if not _pictures.has(key):
		_pictures[key] = Gen3Pictures.unpacked(_data.gen3_assets(&"dex").bytes("unknown_tiles_pic")) if row.has("unknown") else _face(row, not back).get_data()
	return {"atlas": "", "slot": -1, "indices": _pictures[key], "width": Gen3Pictures.SIDE, "height": Gen3Pictures.SIDE}


static func _face(row: Dictionary, front: bool) -> Image:
	return PokeContentArt.square(PokeContentArt.art(row, front), bool(row["four_shades"]), Gen3Pictures.SIDE)


func lay(section: StringName, assets: Gen3Assets) -> void:
	_widen(section, assets)
	if section == &"mon":
		_breed(assets)
	elif section == &"dex":
		for name: String in ORDERS:
			if assets.has(name):
				_list(assets, name)


func _widen(section: StringName, assets: Gen3Assets) -> void: # A row for each species up to the last.
	var tables: Dictionary = TABLES.get(section, {})
	for name: String in tables:
		_fill(assets, name, int(tables[name]), _cells.bind(assets.own(name), name, int(tables[name])))
	if section == &"mon":
		_fill(assets, "icons", ICON_BYTES, _icon.bind(assets))
		_fill(assets, "tmhm_learnsets", 8, _taught.bind(_data.tmhm_moves()))
		_fill(assets, "tutor_learnsets", Gen3Mon.tutor_row(_data), _taught.bind(range(Gen3Mon.tutor_count(_data)).map(func(tutor: int) -> int: return Gen3Mon.tutor_move(_data, tutor))))
	elif section == &"battle_ui" and assets.has("front_anims"):
		var all: Array = bytes_to_var(assets.own("front_anims"))
		all.resize(Gen3Layout.PIC_TABLE_COUNT)
		for number: int in range(FIRST, _last + 1):
			all.append(all[_from(number)])
		assets.replace("front_anims", var_to_bytes(all))


func _fill(assets: Gen3Assets, name: String, size: int, row: Callable) -> void:
	if not assets.has(name) or size == 0:
		return
	var out: PackedByteArray = assets.own(name).duplicate()
	out.resize(Gen3Layout.PIC_TABLE_COUNT * size)
	for number: int in range(FIRST, _last + 1):
		var cells: PackedByteArray = row.call(number, _from(number))
		cells.resize(size)
		out.append_array(cells)
	assets.replace(name, out)


func _from(number: int) -> int: # Whose row it takes after.
	return _data.gen3_species_id(int(species(number)["like"])) if number in _numbers else NOBODY


func _cells(number: int, from: int, table: PackedByteArray, name: String, size: int) -> PackedByteArray:
	var row: Dictionary = species(number)
	if row.has("unknown") and PLACES.has(name):
		from = 0 # Whose question mark is the one shown.
	if PLACES.has(name) and bool(row.get("drawn", false)):
		var area: Rect2i = PokeContentArt.used(_face(row, PLACES[name]))
		return PackedByteArray([ceili(area.size.x / 8.0) << 4 | ceili(area.size.y / 8.0), 0])
	return table.slice(from * size, (from + 1) * size)


func _icon(number: int, from: int, assets: Gen3Assets) -> PackedByteArray:
	var row: Dictionary = species(number)
	if not bool(row.get("drawn", false)) and not row.get("icon") is Dictionary:
		return assets.own("icons").slice(from * ICON_BYTES, (from + 1) * ICON_BYTES)
	var chosen: Array = PokeContentArt.icon_inks(row, assets.own("icon_palettes"))
	assets.own("icon_palette_indices")[int(row["index"])] = chosen[0]
	return PokeContentArt.packed(PokeContentArt.icon(row, chosen[1]))


func _taught(number: int, _from: int, moves: Array) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize((moves.size() + 7) / 8)
	for at: int in moves.size():
		if moves[at] in species(number)["teachable"]:
			out[at / 8] |= 1 << at % 8
	return out


func _breed(assets: Gen3Assets) -> void:
	var out: PackedByteArray = assets.own("egg_moves").duplicate()
	for number: int in _numbers:
		for word: int in [EGG_MOVES + _data.gen3_species_id(number)] + (species(number)["egg_moves"] as Array):
			out.append_array([word & 0xFF, word >> 8])
	assets.replace("egg_moves", out)


func _list(assets: Gen3Assets, name: String) -> void: # Each before the first that comes after it.
	var list: PackedByteArray = assets.own(name)
	for number: int in _numbers:
		var word: int = number if name != "order_type" else _data.gen3_species_id(number)
		var at: int = 0
		while at < list.size() and _rank(name, list.decode_u16(at)) <= _rank(name, word):
			at += 2
		list = list.slice(0, at) + PackedByteArray([word & 0xFF, word >> 8]) + list.slice(at)
	assets.replace(name, list)


func _rank(name: String, word: int) -> Variant:
	var row: Dictionary = _data.species(word if name != "order_type" else _data.gen3_species_number(word))
	match name:
		"order_name": return String(row.get("name", "")).to_upper()
		"order_type": return int((row.get("types", [-1]) as Array)[0])
	return int((row.get("dex", {}) as Dictionary).get(name.trim_prefix("order_"), -1))
