class_name PokeContentWords
extends RefCounted
## What a mod's row may say by name because the generations number it differently, put into the numbers of the game being played.

const TYPES: Array[StringName] = [ # By the number each has from Generation 3 on; Generation 5 has no mystery, nor a gap for it.
	&"normal", &"fighting", &"flying", &"poison", &"ground", &"rock", &"bug", &"ghost", &"steel", &"mystery",
	&"fire", &"water", &"grass", &"electric", &"psychic", &"ice", &"dragon", &"dark",
]
const OLDER_TYPES: Array[int] = [0, 1, 2, 3, 4, 5, 7, 8, 9, 19, 20, 21, 22, 23, 24, 25, 26, 27]
const MYSTERY: int = 9
const SINCE_GEN2: Array[StringName] = [&"steel", &"mystery", &"dark"]
const METHODS: Dictionary = {&"friendship": 1, &"friendship_day": 2, &"friendship_night": 3, &"level": 4, &"trade": 5, &"trade_item": 6, &"item": 7}
const OLDER_METHODS: Dictionary = { # The method, and the parameter that comes with the word.
	&"friendship": {"method": Gen2Layout.EVOLVE_HAPPINESS, "parameter": Gen2Layout.TRIGGER_ANYTIME},
	&"friendship_day": {"method": Gen2Layout.EVOLVE_HAPPINESS, "parameter": Gen2Layout.TRIGGER_MORNDAY},
	&"friendship_night": {"method": Gen2Layout.EVOLVE_HAPPINESS, "parameter": Gen2Layout.TRIGGER_NITE},
	&"level": {"method": Gen2Layout.EVOLVE_LEVEL}, &"item": {"method": Gen2Layout.EVOLVE_ITEM},
	&"trade": {"method": Gen2Layout.EVOLVE_TRADE, "parameter": 0xFF}, &"trade_item": {"method": Gen2Layout.EVOLVE_TRADE},
}


static func type(value: Variant, generation: int) -> int: # -1 for a word that names no type of the generation.
	if value is int or value is float:
		return int(value)
	var at: int = TYPES.find(StringName(value))
	if generation == RomRegistry.GEN5 and at >= MYSTERY:
		return at - 1 if at > MYSTERY else -1
	if generation >= RomRegistry.GEN3 or at < 0:
		return at
	return -1 if generation == RomRegistry.GEN1 and TYPES[at] in SINCE_GEN2 else OLDER_TYPES[at]


static func evolution(row: Dictionary, generation: int) -> Dictionary: # Empty for a method that is not known.
	var method: Variant = row.get("method", 0)
	if method is int or method is float:
		return row
	if generation >= RomRegistry.GEN3:
		var number: int = METHODS.get(StringName(method), 0)
		return row.merged({"method": number + int(generation == RomRegistry.GEN5 and method == &"item")}, true) if number != 0 else {}
	return row.merged(OLDER_METHODS.get(StringName(method), {}), true) if OLDER_METHODS.has(StringName(method)) else {}


static func numbered(fields: Dictionary, generation: int) -> Dictionary: # `{row}`, or `{unknown}` with the word nobody knows.
	var out: Dictionary = fields.duplicate(true)
	if fields.get("types") is Array:
		out["types"] = (fields["types"] as Array).map(type.bind(generation))
		if -1 in out["types"]:
			return {"unknown": "types %s" % [fields["types"]]}
	for one: String in ["type", "like"]:
		if fields.has(one):
			out[one] = type(fields[one], generation)
			if out[one] == -1:
				return {"unknown": "%s %s" % [one, fields[one]]}
	if fields.get("evolutions") is Array:
		out["evolutions"] = (fields["evolutions"] as Array).map(evolution.bind(generation))
		if {} in out["evolutions"]:
			return {"unknown": "evolutions %s" % [fields["evolutions"]]}
	return {"row": out}
