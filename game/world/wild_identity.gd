class_name PokeWildIdentity
extends RefCounted # What a wild Pokémon is born with, in its cartridge's own terms: `dvs`, or `personality` and `ivs` on Generation 3. [param context] is a visible-encounter provider's.

const DV_BITS: int = 16
const HALF: int = 0x10000
const MOST_IV: int = 31
const MOST_DV: int = 15
const STATS: int = 6


static func roll(context: Dictionary, slot: Dictionary, level: int, method: StringName, below: Callable) -> Dictionary: # For a table's [param slot], as often as `register_shiny_rolls` allows; [param below] answers a number under its argument.
	var map: Vector2i = context.get("map", PokeWorldAPI.NO_MAP)
	var rolls: int = Gen2ModHost.shiny_roll_count({"species": int(slot["species"]), "level": level, "method": method, "map_group": map.x, "map_number": map.y})
	var out: Dictionary = _born(context, below, int(slot.get("letter", -1)))
	for extra: int in rolls - 1:
		if is_shiny(context, out):
			break
		out = _born(context, below, int(slot.get("letter", -1)))
	return out


static func _born(context: Dictionary, below: Callable, letter: int) -> Dictionary:
	if not context.has("trainer_id"):
		var dvs: int = 0
		for nibble: int in DV_BITS / 4:
			dvs = dvs << 4 | int(below.call(MOST_DV + 1))
		return {"dvs": dvs}
	var ivs: Array = []
	for stat: int in STATS:
		ivs.append(int(below.call(MOST_IV + 1)))
	var personality: int = int(below.call(HALF)) | int(below.call(HALF)) << 16
	while letter >= 0 and Gen3Mon.unown_letter(personality) != letter:
		personality = int(below.call(HALF)) | int(below.call(HALF)) << 16
	return {"personality": personality, "ivs": ivs}


static func read(context: Dictionary, row: Dictionary) -> Dictionary: # What [param row] says of it, empty for something no cartridge could make.
	if not context.has("trainer_id"):
		var dvs: int = int(row.get("dvs", 0))
		return {"dvs": dvs} if dvs >= 0 and dvs < HALF else {}
	var personality: int = int(row.get("personality", -1))
	var ivs: Variant = row.get("ivs", [])
	if personality < 0 or personality > 0xFFFFFFFF or not ivs is Array or (ivs as Array).size() != STATS:
		return {}
	var read_ivs: Array = (ivs as Array).map(func(iv: Variant) -> int: return int(iv))
	return {"personality": personality, "ivs": read_ivs} if read_ivs.min() >= 0 and read_ivs.max() <= MOST_IV else {}


static func is_shiny(context: Dictionary, row: Dictionary) -> bool:
	if context.has("trainer_id"):
		return Gen3Mon.is_shiny({"ot_id": context["trainer_id"], "personality": row.get("personality", 0)})
	return Gen2Stats.is_shiny(int(row.get("dvs", 0)))


static func potential(row: Dictionary) -> float: # Its DVs or IVs together, over the most they could be.
	var ivs: Array = row.get("ivs", [])
	if not ivs.is_empty():
		return float(ivs.reduce(func(sum: int, iv: int) -> int: return sum + iv, 0)) / (MOST_IV * ivs.size())
	var dvs: int = int(row.get("dvs", 0))
	return float((dvs >> 12 & 15) + (dvs >> 8 & 15) + (dvs >> 4 & 15) + (dvs & 15)) / (MOST_DV * 4)
