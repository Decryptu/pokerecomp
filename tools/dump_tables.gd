extends SceneTree

## Prints the decoded text tables out of the cache, headlessly.
##   Godot --headless --path . -s res://tools/dump_tables.gd -- <game> [table]
## The written counterpart of the contact sheet: a bad offset in a name table
## produces plausible words rather than an error, so the check is reading the
## output. <game> is a registry id; [table] is species, moves, items, types,
## matchups, trainers, learnsets, egg_moves, evolutions or all.

const TABLES: PackedStringArray = [
	"species", "moves", "items", "types", "matchups", "trainers", "learnsets",
	"egg_moves", "evolutions", "growth",
]

## Which file a table is read out of, where it is not a file of its own.
## Evolutions, level-up moves and growth rate/base exp are all read off the
## species entry itself, so they are views of species.json rather than files
## of their own.
const SOURCES: Dictionary = {
	"learnsets": RomCache.SPECIES,
	"egg_moves": RomCache.SPECIES,
	"evolutions": RomCache.SPECIES,
	"growth": RomCache.SPECIES,
}

## Generation 2 growth bytes; Generation 3 replaces the two unused curves.
const GROWTH_NAMES: PackedStringArray = [
	"medium fast", "slightly fast", "slightly slow", "medium slow", "fast", "slow",
]

## How an evolution method is written out. The parameter that follows it means
## something different in each case, which is the point of naming them here.
const EVOLVE_NAMES: Dictionary = {
	Gen2Layout.EVOLVE_LEVEL: "level",
	Gen2Layout.EVOLVE_ITEM: "item",
	Gen2Layout.EVOLVE_TRADE: "trade",
	Gen2Layout.EVOLVE_HAPPINESS: "happiness",
	Gen2Layout.EVOLVE_STAT: "level",
}

const TRIGGER_NAMES: Dictionary = {
	Gen2Layout.TRIGGER_ANYTIME: "any time",
	Gen2Layout.TRIGGER_MORNDAY: "morning or day",
	Gen2Layout.TRIGGER_NITE: "night",
}

const CONDITION_NAMES: Dictionary = {
	Gen2Layout.ATTACK_OVER_DEFENSE: "attack over defense",
	Gen2Layout.ATTACK_UNDER_DEFENSE: "attack under defense",
	Gen2Layout.ATTACK_EQUALS_DEFENSE: "attack equals defense",
}

## Which of a move's scoring routines a class's AI move weight word turns on.
const AI_MOVE_FLAG_NAMES: Dictionary = {
	Gen2Layout.AI_BASIC: "basic",
	Gen2Layout.AI_SETUP: "setup",
	Gen2Layout.AI_TYPES: "types",
	Gen2Layout.AI_OFFENSIVE: "offensive",
	Gen2Layout.AI_SMART: "smart",
	Gen2Layout.AI_OPPORTUNIST: "opportunist",
	Gen2Layout.AI_AGGRESSIVE: "aggressive",
	Gen2Layout.AI_CAUTIOUS: "cautious",
	Gen2Layout.AI_STATUS: "status",
	Gen2Layout.AI_RISKY: "risky",
}

const AI_SWITCH_FLAG_NAMES: Dictionary = {
	Gen2Layout.SWITCH_OFTEN: "switch often",
	Gen2Layout.SWITCH_RARELY: "switch rarely",
	Gen2Layout.SWITCH_SOMETIMES: "switch sometimes",
	Gen2Layout.ALWAYS_USE: "always use item",
	Gen2Layout.UNKNOWN_USE: "unknown use",
	Gen2Layout.CONTEXT_USE: "context use",
}

## Single-character symbols keep all seventeen types on one line.
const MATCHUP_SYMBOLS: Dictionary = {
	Gen2Layout.MATCHUP_NO_EFFECT: "0",
	Gen2Layout.MATCHUP_NOT_VERY_EFFECTIVE: "-",
	Gen2Layout.MATCHUP_EFFECTIVE: ".",
	Gen2Layout.MATCHUP_SUPER_EFFECTIVE: "+",
}


const LATER_GROWTH_NAMES: PackedStringArray = [
	"medium fast", "erratic", "fluctuating", "medium slow", "fast", "slow",
]
const LATER_EVOLVE_NAMES: Dictionary = { ## From Generation 3 on; the fourth adds those from 16.
	1: "friendship", 2: "friendship by day", 3: "friendship by night", 4: "level",
	5: "trade", 6: "trade holding", 7: "item", 8: "level, attack over defense",
	9: "level, attack equals defense", 10: "level, attack under defense",
	11: "level, low personality", 12: "level, high personality", 13: "level, Ninjask",
	14: "level, Shedinja", 15: "beauty", 16: "item, male", 17: "item, female",
	18: "level by day holding", 19: "level by night holding", 20: "level knowing",
	21: "level beside", 22: "level, male", 23: "level, female", 24: "level in the magnetic field at",
	25: "level by the moss rock at", 26: "level by the ice rock at",
}
const EVOLVES_BY_ITEM: Array[int] = [6, 7, 16, 17, 18, 19]
const EVOLVES_BY_MOVE: int = 20
const EVOLVES_BY_FRIEND: int = 21

var _generation: int = RomRegistry.GEN2


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.is_empty():
		print("Usage: dump_tables.gd -- <%s> [%s|all]" % [
			"|".join(RomRegistry.ORDER), "|".join(TABLES),
		])
		quit(1)
		return

	var id: StringName = StringName(args[0])
	var wanted: String = args[1] if args.size() > 1 else "all"

	var data: GameData = GameData.open(id)
	if data == null:
		push_error("No cache for %s. Run tools/import_rom.gd first." % id)
		quit(1)
		return

	var directory: String = data.directory
	_generation = data.generation
	print("%s  %s" % [id, ProjectSettings.globalize_path(directory)])
	for table: String in TABLES:
		if wanted == "all" or wanted == table:
			_dump(directory, table)
	quit(0)


func _dump(directory: String, table: String) -> void:
	var path: String = "%s/%s" % [directory, SOURCES.get(table, "%s.json" % table)]
	var rows: Variant = RomCache.read_json(path)
	if not rows is Array:
		print("\n%s: missing" % table)
		return

	match table:
		"matchups":
			print("\n%s (%d)" % [table, (rows as Array).size()])
			_dump_matchups(directory, rows)
		"trainers":
			_dump_trainers(directory, rows)
		"learnsets":
			_dump_learnsets(directory, rows)
		"egg_moves":
			_dump_egg_moves(directory, rows)
		"evolutions":
			_dump_evolutions(directory, rows)
		"growth":
			_dump_growth(rows)
		_:
			print("\n%s (%d)" % [table, (rows as Array).size()])
			for row: Dictionary in rows:
				print("  %s" % _describe(table, row))


## Every species' level-up moves, in the cartridge's order rather than sorted.
## Reading them is the check the runtime one cannot be: levels and move numbers are
## in range whatever a wrong offset does, but a learnset that reads Tackle at 1 and
## Growl at 4 for Bulbasaur is right and one that does not is not.
func _dump_learnsets(directory: String, rows: Array) -> void:
	var moves: Array = _names_in(RomCache.moves_path(directory))
	var total: int = 0

	print("\nlearnsets (%d species)" % rows.size())
	for row: Dictionary in rows:
		var learnset: Array = row.get("learnset", [])
		total += learnset.size()
		var parts: PackedStringArray = []
		for entry: Dictionary in learnset:
			parts.append("%d %s" % [int(entry["level"]), _name_at(moves, int(entry["move"]))])
		print("  %3d  %-11s %s" % [int(row["number"]), String(row["name"]), ", ".join(parts)])
	print("  %d level-up moves" % total)


## Only the species that inherit something, which is a little over 40 percent of
## them. An egg-move list has no self-checking shape at all: every byte in it is a
## plausible move number, and one pointer read a byte out of step still decodes.
## What settles it is reading names against the published lists, which is why the
## two the importer pins are worth finding here: Bulbasaur and Staryu.
func _dump_egg_moves(directory: String, rows: Array) -> void:
	var moves: Array = _names_in(RomCache.moves_path(directory))
	var total: int = 0
	var species: int = 0

	print("\negg moves")
	for row: Dictionary in rows:
		var inherited: Array = row.get("egg_moves", [])
		if inherited.is_empty():
			continue
		total += inherited.size()
		species += 1
		var parts: PackedStringArray = []
		for move: Variant in inherited:
			parts.append(_name_at(moves, int(move)))
		print("  %3d  %-11s %s" % [int(row["number"]), String(row["name"]), ", ".join(parts)])
	print("  %d egg moves across %d species" % [total, species])


## Growth bytes are meaningful only in their own generation's order.
func _dump_growth(rows: Array) -> void:
	print("\ngrowth (%d species)" % rows.size())
	for row: Dictionary in rows:
		var rate: int = int(row.get("growth_rate", -1))
		var names: PackedStringArray = LATER_GROWTH_NAMES if _generation >= RomRegistry.GEN3 else GROWTH_NAMES
		var rate_name: String = names[rate] if rate >= 0 and rate < names.size() else "?"
		print("  %3d  %-11s %-13s base exp %3d" % [
			int(row["number"]), String(row["name"]), rate_name, int(row.get("base_exp", 0)),
		])


## Only the species that evolve, which is under half of them. The rest would be
## 130 lines saying nothing, and what is worth reading here is the shape of an
## entry: what the parameter means changes with the method.
func _dump_evolutions(directory: String, rows: Array) -> void:
	var items: Array = _names_in(RomCache.items_path(directory))
	var species: Array = _names_in(RomCache.species_path(directory))
	var moves: Array = _names_in(RomCache.moves_path(directory))
	var total: int = 0

	print("\nevolutions")
	for row: Dictionary in rows:
		var evolutions: Array = row.get("evolutions", [])
		if evolutions.is_empty():
			continue
		total += evolutions.size()
		var parts: PackedStringArray = []
		for evolution: Dictionary in evolutions:
			parts.append(_describe_evolution(evolution, items, species, moves))
		print("  %3d  %-11s %s" % [int(row["number"]), String(row["name"]), "; ".join(parts)])
	print("  %d evolutions" % total)


## Class parties on Generations 1 and 2; individual IDs from Generation 3 on.
func _dump_trainers(directory: String, rows: Array) -> void:
	if _generation >= RomRegistry.GEN3:
		_dump_later_trainers(directory, rows)
		return
	var species: Array = _names_in(RomCache.species_path(directory))
	var moves: Array = _names_in(RomCache.moves_path(directory))
	var items: Array = _names_in(RomCache.items_path(directory))
	var total: int = 0

	print("\ntrainers (%d classes)" % rows.size())
	for row: Dictionary in rows:
		print("  %s" % _describe("trainers", row))
		print("    %s" % _describe_ai(row.get("attributes", {}), items))
		print("    DVs: %s" % _describe_dvs(int(row.get("dvs", 0))))
		var trainers: Array = row.get("trainers", [])
		total += trainers.size()
		for trainer: Dictionary in trainers:
			var parts: PackedStringArray = []
			for mon: Dictionary in (trainer.get("party", []) as Array):
				parts.append(_describe_trainer_mon(mon, species, moves, items))
			print("    %-13s %s" % [String(trainer["name"]), "; ".join(parts)])

	print("  %d trainers" % total)


func _dump_later_trainers(directory: String, rows: Array) -> void:
	var species: Array = _names_in(RomCache.species_path(directory))
	var moves: Array = _names_in(RomCache.moves_path(directory))
	var items: Array = _names_in(RomCache.items_path(directory))
	print("\ntrainers (%d individuals)" % rows.size())
	for row: Dictionary in rows:
		var parts: PackedStringArray = []
		for mon: Dictionary in row["party"]:
			parts.append("%s IV byte %d" % [_describe_trainer_mon(mon, species, moves, items), int(mon["iv"])])
		print("  %3d %s %s, picture %d, AI 0x%x, items %s, double %s" % [
			int(row["number"]), row["class_name"], row["name"], int(row["picture"]),
			int(row["ai_flags"]), str(row["items"]), str(row["double_battle"]),
		])
		print("    %s" % "; ".join(parts))


## A class's AI: which scoring routines run, how it treats a held item and when it
## switches, and the reward it pays out. Reading this against
## `data/trainers/attributes.asm` is the check the runtime one cannot be: the flag
## words are in range whatever a wrong offset does, but a line that reads Falkner
## as basic, setup, smart, aggressive, cautious, status, risky is right.
func _describe_ai(attributes: Dictionary, items: Array) -> String:
	if attributes.is_empty():
		return "AI: none"

	var move_flags: String = _describe_flags(
		int(attributes.get("ai_move_weights", 0)), AI_MOVE_FLAG_NAMES
	)
	var switch_flags: String = _describe_flags(
		int(attributes.get("ai_item_switch", 0)), AI_SWITCH_FLAG_NAMES
	)
	var held: PackedStringArray = []
	for key: String in ["item1", "item2"]:
		var item: int = int(attributes.get(key, 0))
		if item != 0:
			held.append(_name_at(items, item))

	var line: String = "AI: %s | %s | reward %d" % [
		move_flags, switch_flags, int(attributes.get("base_reward", 0)),
	]
	if not held.is_empty():
		line += " | may use %s" % ", ".join(held)
	return line


## A class's own DVs, unpacked back into the four numbers pret's
## `TrainerClassDVs` lists them as, for reading against that table directly.
func _describe_dvs(dv_word: int) -> String:
	return "%d atk, %d def, %d spd, %d spc" % [
		Gen2Stats.attack_dv(dv_word), Gen2Stats.defense_dv(dv_word),
		Gen2Stats.speed_dv(dv_word), Gen2Stats.special_dv(dv_word),
	]


func _describe_flags(value: int, names: Dictionary) -> String:
	var parts: PackedStringArray = []
	for flag: int in names:
		if value & flag:
			parts.append(String(names[flag]))
	return ", ".join(parts) if not parts.is_empty() else "none"


func _describe_trainer_mon(mon: Dictionary, species: Array, moves: Array, items: Array) -> String:
	var out: String = "%d %s" % [int(mon["level"]), _name_at(species, int(mon["species"]))]

	var item: int = int(mon.get("item", 0))
	if item != 0:
		out += " @ %s" % _name_at(items, item)

	var move_names: PackedStringArray = []
	for move: Variant in (mon.get("moves", []) as Array):
		if int(move) != 0:
			move_names.append(_name_at(moves, int(move)))
	if not move_names.is_empty():
		out += " (%s)" % ", ".join(move_names)

	return out


func _describe_evolution(evolution: Dictionary, items: Array, species: Array, moves: Array) -> String:
	var method: int = int(evolution["method"])
	var parameter: int = int(evolution["parameter"])
	var target: String = _name_at(species, int(evolution["target"]))
	if _generation >= RomRegistry.GEN3:
		var label: String = String(LATER_EVOLVE_NAMES.get(method, "method %d" % method))
		var argument: String = str(parameter)
		if method in EVOLVES_BY_ITEM:
			argument = _name_at(items, parameter)
		elif method == EVOLVES_BY_MOVE:
			argument = _name_at(moves, parameter)
		elif method == EVOLVES_BY_FRIEND:
			argument = _name_at(species, parameter)
		return "%s %s -> %s" % [label, argument, target]
	var how: String = String(EVOLVE_NAMES.get(method, "method %d" % method))

	match method:
		Gen2Layout.EVOLVE_ITEM:
			how += " %s" % _name_at(items, parameter)
		Gen2Layout.EVOLVE_TRADE:
			# $FF is the trades that need nothing held, which is most of them.
			how += " holding %s" % _name_at(items, parameter) if parameter != 0xFF else ""
		Gen2Layout.EVOLVE_HAPPINESS:
			how += " %s" % String(TRIGGER_NAMES.get(parameter, "trigger %d" % parameter))
		Gen2Layout.EVOLVE_STAT:
			how += " %d, %s" % [
				parameter,
				String(CONDITION_NAMES.get(
					int(evolution["condition"]), "condition %d" % int(evolution["condition"])
				)),
			]
		_:
			how += " %d" % parameter

	return "%s -> %s" % [how, target]


## The name column of a cached table, indexed by the number that names a row, so
## that a lookup is arithmetic rather than a search.
func _names_in(path: String) -> Array:
	var rows: Variant = RomCache.read_json(path)
	if not rows is Array:
		return []

	var out: Array = []
	for row: Dictionary in rows as Array:
		var number: int = int(row["number"])
		while out.size() <= number:
			out.append("")
		out[number] = String(row["name"])
	return out


func _name_at(names: Array, number: int) -> String:
	if number < 0 or number >= names.size() or String(names[number]).is_empty():
		return "#%d" % number
	return String(names[number])


## The chart as a grid, attacker down the side and defender across the top.
## Nobody checks a list of 110 rows; a grid gets checked, because the published
## table has the same shape and a wrong cell stands out. Only real types appear.
func _dump_matchups(directory: String, rows: Array) -> void:
	var names: Array = _names_in(RomCache.types_path(directory))
	var chart: Dictionary = {}
	for row: Dictionary in rows:
		# Every row is in the grid, the flagged ones included: they are matchups
		# that hold until Foresight cancels them, not extras it adds. Which two
		# they are is printed under the grid.
		chart[Gen2ContentOverlay.matchup_number(int(row["attacker"]), int(row["defender"]))] = \
			int(row["multiplier"])

	var types: Array = []
	for number: int in names.size():
		var real_type: bool = number != Gen3Layout.TYPE_MYSTERY if _generation >= RomRegistry.GEN3 else Gen2Layout.is_matchup_type(number)
		if real_type and not String(names[number]).is_empty():
			types.append(number)

	var header: String = " ".repeat(10)
	for number: int in types:
		header += "%-4s" % String(names[number]).substr(0, 3)
	print("  %s" % header)

	for attacker: int in types:
		var line: String = "%-10s" % String(names[attacker]).substr(0, 9)
		for defender: int in types:
			var multiplier: int = int(chart.get(
				Gen2ContentOverlay.matchup_number(attacker, defender), Gen2Layout.MATCHUP_EFFECTIVE
			))
			line += "%-4s" % String(MATCHUP_SYMBOLS.get(multiplier, "?"))
		print("  %s" % line)

	print("  0 immune, - resisted, . neutral, + super effective")
	for row: Dictionary in rows:
		if bool(row.get("negated_by_foresight", false)):
			print("  cancelled by Foresight: %s against %s" % [
				String(names[int(row["attacker"])]), String(names[int(row["defender"])]),
			])


func _describe(table: String, row: Dictionary) -> String:
	var number: int = int(row["number"])
	var name: String = String(row["name"])
	match table:
		"moves":
			return "%3d  %-13s pow %3d  type %2d  acc %3d  pp %2d  effect %3d/%3d" % [
				number, name, int(row["power"]), int(row["type"]), int(row["accuracy"]),
				int(row["pp"]), int(row["effect"]), int(row["effect_chance"]),
			]
		"trainers":
			var palette: Array = row.get("palette", [])
			if palette.size() < 2:
				return "%3d  %-13s monochrome" % [number, name]
			return "%3d  %-13s $%04X $%04X" % [
				number, name, int(palette[0]), int(palette[1]),
			]
		"species":
			var stats: Dictionary = row["stats"]
			return "%3d  %-11s %3d/%3d/%3d/%3d/%3d/%3d  types %2d %2d" % [
				number, name, int(stats["hp"]), int(stats["attack"]), int(stats["defense"]),
				int(stats["speed"]), int(stats["sp_attack"]), int(stats["sp_defense"]),
				int(row["types"][0]), int(row["types"][1]),
			]
	return "%3d  %s" % [number, name]
