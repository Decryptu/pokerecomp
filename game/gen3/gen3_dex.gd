class_name Gen3Dex
extends RefCounted # The Pokédex's lists: what was seen and caught, in each listing order, and how a species is written there.

enum Order { NUMERICAL, ALPHABETICAL, HEAVIEST, LIGHTEST, TALLEST, SMALLEST, TYPE }

const NATIONAL_COUNT: int = 386
const NATIONAL_LAST: int = 384 # Jirachi and Deoxys are not asked for, nor are these.
const NATIONAL_SPARED: Array[int] = [151, 249, 250, 251]
const REGIONAL_COUNTS: Dictionary = {&"ruby": 202, &"firered": 151, &"emerald": 202}
const NATIONAL_FLAGS: Dictionary = {&"ruby": 0x836, &"firered": 0x840, &"emerald": 0x896} # `FLAG_SYS_NATIONAL_DEX`.
const TABLES: Dictionary = {Order.ALPHABETICAL: "order_name", Order.HEAVIEST: "order_weight", Order.LIGHTEST: "order_weight", Order.TALLEST: "order_height", Order.SMALLEST: "order_height", Order.TYPE: "order_type"}
const DESCENDING: Array[Order] = [Order.HEAVIEST, Order.TALLEST]
const NAME_GROUPS: Array[String] = ["ABC", "DEF", "GHI", "JKL", "MNO", "PQR", "STU", "VWX", "YZ"]
const FEET_AT := Vector2i(18, 12) # `CLEAR_TO` before one digit of feet, or two.
const DIGIT: int = 6

var engine: StringName
var assets: Gen3Assets
var regional_numbers: Dictionary
var _data: GameData
var _events: Gen3EventData
var _by_number: Array[int] = []


func _init(data: GameData, events: Gen3EventData) -> void:
	_data = data
	_events = events
	engine = Gen3FieldInput.ENGINES[data.id]
	assets = data.gen3_assets(&"dex")
	regional_numbers = regional(data)
	_by_number.assign(regional_numbers.keys())
	_by_number.sort_custom(func(a: int, b: int) -> bool: return regional_numbers[a] < regional_numbers[b])


static func regional(data: GameData) -> Dictionary: # National number to the region's own, for the species its Pokédex lists.
	var out: Dictionary = {}
	var name: StringName = Gen3FieldInput.ENGINES[data.id]
	for national: int in range(1, NATIONAL_COUNT + 1):
		var number: int = national if name == &"firered" else int(data.species(national).get("hoenn_number", 0))
		if number >= 1 and number <= int(REGIONAL_COUNTS[name]):
			out[national] = number
	return out


static func completed(events: Gen3EventData, numbers: Dictionary, last: int) -> bool: # `HasAllHoennMons` and `HasAllKantoMons`: caught everything up to [param last] of [method regional]'s [param numbers].
	return numbers.keys().all(func(national: int) -> bool: return int(numbers[national]) > last or events.dex_caught.has(national))


static func completed_national(events: Gen3EventData) -> bool: # `HasAllMons`.
	return range(1, NATIONAL_LAST + 1).all(func(national: int) -> bool: return national in NATIONAL_SPARED or events.dex_caught.has(national))


func national_enabled() -> bool: # `IsNationalPokedexEnabled`.
	return _events.flag_get(NATIONAL_FLAGS[engine])


func seen(national: int) -> bool:
	return _events.dex_seen.has(national)


func caught(national: int) -> bool:
	return _events.dex_caught.has(national)


func number(national: int, in_national: bool) -> int:
	return national if in_national else int(regional_numbers.get(national, 0 if national <= NATIONAL_COUNT else national))


func entries(in_national: bool, order: Order = Order.NUMERICAL) -> Array[int]: # `CreatePokedexList`: numbers run to the last seen, gaps included; the measured orders hold caught species only.
	if order == Order.NUMERICAL:
		return _numerical(in_national)
	var table: PackedByteArray = assets.bytes(TABLES[order])
	var out: Array[int] = []
	for index: int in table.size() / 2:
		var national: int = table.decode_u16(index * 2)
		if order == Order.TYPE:
			national = _data.gen3_species_number(national)
		if (in_national or regional_numbers.has(national) or national >= Gen2ContentOverlay.FIRST_GEN3_MOD_NUMBER) and (seen(national) if order == Order.ALPHABETICAL else caught(national)):
			out.append(national)
	if order in DESCENDING:
		out.reverse()
	return out


func _numerical(in_national: bool) -> Array[int]: # Hoenn's national list also starts at the first seen.
	var out: Array[int] = []
	out.assign((range(1, NATIONAL_COUNT + 1) if in_national else _by_number) + _data.mod_species_numbers())
	while not out.is_empty() and not seen(out.back()):
		out.pop_back()
	while in_national and engine != &"firered" and not out.is_empty() and not seen(out.front()):
		out.pop_front()
	return out


func search(in_national: bool, order: Order, letters: int, color: int, types: Array) -> Array[int]: # `DoPokedexSearch`: -1 asks for no letters or color, and [param types] holds the ones asked for.
	return entries(in_national, order).filter(func(national: int) -> bool:
		var row: Dictionary = _data.species(national)
		if not seen(national) or (color >= 0 and int(row["body_color"]) != color):
			return false
		if letters >= 0 and not NAME_GROUPS[letters].contains(String(row["name"]).left(1).to_upper()):
			return false
		return types.is_empty() or (caught(national) and _has_types(row["types"], types)))


static func _has_types(own: Array, asked: Array) -> bool:
	var pair: Array[int] = [int(own[0]), int(own[1])]
	if asked.size() == 1:
		return int(asked[0]) in pair
	return pair == [int(asked[0]), int(asked[1])] or pair == [int(asked[1]), int(asked[0])]


func species_name(national: int) -> String:
	return String(_data.species(national).get("name", "")) if seen(national) else "----------"


func page(national: int, index: int = 0) -> String:
	return String((_data.species(national)["dex"]["pages"] as Array)[index])


func page_count(national: int) -> int:
	return (_data.species(national)["dex"]["pages"] as Array).size()


func draw_height(canvas: Gen3Canvas, at: Vector2i, national: int, font: Gen3Font, ink: PackedInt32Array) -> void: # `PrintMonHeight`: feet and inches, rounded.
	var size: Vector2i = feet_and_inches(int(_data.species(national)["dex"]["height"]))
	var text: String = "%d'%02d”" % [size.x, size.y]
	font.draw(canvas.image, at + Vector2i(FEET_AT.y if size.x >= 10 else FEET_AT.x, 0), text, ink)


func draw_weight(canvas: Gen3Canvas, at: Vector2i, national: int, font: Gen3Font, ink: PackedInt32Array) -> void:
	var text: String = pounds(int(_data.species(national)["dex"]["weight"]))
	font.draw(canvas.image, at + Vector2i((6 - text.length()) * DIGIT, 0), text + " lbs.", ink)


static func feet_and_inches(decimeters: int) -> Vector2i:
	var inches: int = decimeters * 10000 / 254
	if inches % 10 >= 5:
		inches += 10
	return Vector2i(inches / 120, inches % 120 / 10)


static func pounds(hectograms: int) -> String:
	var tenths: int = hectograms * 100000 / 4536
	if tenths % 10 >= 5:
		tenths += 10
	return "%d.%d" % [tenths / 100, tenths % 100 / 10]


func footprint(national: int, color: int) -> Image: # `DrawFootprint`: one bit a pixel, four tiles.
	var from: int = _data.gen3_species_id(national) * Gen3DexAssets.FOOTPRINT_SIZE
	var bytes: PackedByteArray = assets.bytes("footprints").slice(from, from + Gen3DexAssets.FOOTPRINT_SIZE)
	var pixels := PackedInt32Array()
	pixels.resize(256)
	for index: int in bytes.size() * 8:
		if bytes[index / 8] >> (index % 8) & 1 == 1:
			pixels[(index / 128 * 8 + index / 8 % 8) * 16 + index / 64 % 2 * 8 + index % 8] = color
	return Image.create_from_data(16, 16, false, Image.FORMAT_RGBA8, pixels.to_byte_array())


func row(national: int) -> Dictionary: # `CreateMonSpriteFromNationalDexNumber`'s, by `SHINY_ODDS` for a trainer.
	return {"species": national, "personality": _events.dex_look(national), "ot_id": Gen3Mon.SHINY_ODDS}


func picture(national: int) -> Image: # The question mark until it is seen.
	if seen(national):
		return Gen3Pictures.mon(_data, row(national), false, 0)
	var palette: PackedInt32Array = Gen3Canvas.colors(assets.bytes("unknown_palette_pic"))
	return Gen3Canvas.tiles(assets.bytes("unknown_tiles_pic"), palette, 8, 0, 64)
