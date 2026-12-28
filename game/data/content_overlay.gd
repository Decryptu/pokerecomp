class_name Gen2ContentOverlay
extends RefCounted

## Content a mod adds or changes, consulted ahead of the cartridge's own tables.
## [GameData] funnels every species, move, item and trainer read through one
## place, so this is the one place that has to answer and nothing downstream knows
## a mod exists. [method define] adds content at a number the cartridge does not
## use; [method patch] changes fields of a row it does. Definitions are normalized
## against [constant DEFAULTS] on the way in, because readers index these rows
## directly and an omitted field would crash the reader rather than draw wrong.

## The kinds a mod may reach. Types are zero-based while the other numbered
## content is one-based; [method define] and [method patch] keep that distinction
## at this boundary so every reader can use the same overlay.
const KIND_SPECIES: StringName = &"species"
const KIND_MOVE: StringName = &"move"
const KIND_ITEM: StringName = &"item"
const KIND_TRAINER: StringName = &"trainer"
const KIND_TYPE: StringName = &"type"
## One attacking/defending type pair, packed by [method matchup_number]. The
## cartridge chart is a sparse table of exceptions, so this is patch-only: an
## absent pair already means neutral and there is no separate row to define.
const KIND_MATCHUP: StringName = &"matchup"
## [method GameData.world_encounter]'s row, numbered by [method encounter_number].
const KIND_ENCOUNTER: StringName = &"encounter"
## [method GameData.world_fishing_group]'s row, numbered as a map header does.
const KIND_FISHING: StringName = &"fishing"
## The four wild sources beside the map tables, each numbered by its own index
## in the cartridge's table: [method GameData.treemon_set]'s set, one
## `ContestMons` row, one roaming mon, and one day/night fishing substitution.
##
## A row is PATCHED, never replaced: `percent` is the contest's own roll and its
## scoring weight, a rod entry's `threshold` is the bite, and a roaming mon's map
## is live state. Naming only `species` and `level` leaves every one of them.
const KIND_TREEMON: StringName = &"treemon"
const KIND_BUG_CONTEST: StringName = &"bug_contest"
const KIND_ROAMING: StringName = &"roaming"
const KIND_FISHING_TIME: StringName = &"fishing_time"
## One [Gen2WorldCatalog] site, numbered by its own stable id: a starter, a gift,
## a static battle, a trade, a prize, an item, a badge or a shop. Patch-only for
## the same reason the tables are, and a patch changes a FIELD of the site rather
## than the script that runs it.
const KIND_CHECK: StringName = &"check"
const KINDS: Array[StringName] = [
	KIND_SPECIES, KIND_MOVE, KIND_ITEM, KIND_TRAINER, KIND_TYPE, KIND_MATCHUP,
	KIND_ENCOUNTER, KIND_FISHING,
	KIND_TREEMON, KIND_BUG_CONTEST, KIND_ROAMING, KIND_FISHING_TIME, KIND_CHECK,
]

## A cartridge table rather than numbered content, so [method patch]-only: a mod
## cannot add a map for a definition to sit at. Their numbers are table
## coordinates and do not obey [constant FIRST_MOD_NUMBER].
const TABLE_KINDS: Array[StringName] = [
	KIND_MATCHUP, KIND_ENCOUNTER, KIND_FISHING, KIND_TREEMON, KIND_BUG_CONTEST, KIND_ROAMING,
	KIND_FISHING_TIME, KIND_CHECK,
]

## [method encounter_number]'s methods in the order it encodes them. `surf` is
## the runtime's name for the water table, which is what the reader takes.
const ENCOUNTER_METHODS: Array[StringName] = [
	&"grass", &"surf", &"swarm_grass", &"swarm_water",
	&"land", &"rock_smash", &"old_rod", &"good_rod", &"super_rod", # Generation 3's, beside `surf`.
	&"dark_grass", &"rustling_grass", &"rippling_water", &"rippling_rod", # Generation 5's, whose variants are the seasons.
]

## Every cartridge content number is one byte in all three games, so anything
## past a byte is unambiguously not the cartridge's, and a mod's numbers mean the
## same thing on each. A boundary taken from a per-game count (251 species, 66 or
## 67 trainer classes) would not. The cost: [Gen2SramAdapter] exports party
## species to a real `.sav` and cannot carry one. The project save is JSON.
const FIRST_MOD_NUMBER: int = 256
const FIRST_GEN3_MOD_NUMBER: int = 1024 # From Generation 3 the cartridges' own numbers are halfwords, and end below 1024.
const WORDED_KINDS: Array[StringName] = [KIND_SPECIES, KIND_MOVE, KIND_TYPE] # Whose rows [PokeContentWords] reads.
const POCKETS: Dictionary = {&"items": 1, &"key": 2, &"balls": 3, &"machines": 4} # What an item's `pocket` is defined by on every generation: a name, or [Gen2WorldPack]'s number.

## What an omitted field gets, per kind. The field lists are the importer's own
## rows (`_import_species`, `_import_moves`, `_import_items`, `_import_trainers`).
const DEFAULTS: Dictionary = {
	KIND_SPECIES: {
		"name": "?",
		"stats": {
			"hp": 1, "attack": 1, "defense": 1,
			"speed": 1, "sp_attack": 1, "sp_defense": 1,
		},
		"types": [0, 0],
		"catch_rate": 255,
		"base_exp": 0,
		"held_items": [0, 0],
		# 127 is the cartridge's own even split; 255 would be genderless.
		"gender_ratio": 127,
		"hatch_cycles": 20,
		"growth_rate": 0,
		# 15 is EGG_NONE, so a defined species does not breed until it says so.
		"egg_groups": [15, 15],
		"tmhm": [0, 0, 0, 0, 0, 0, 0, 0],
		"teachable": [],
		"evolutions": [],
		"egg_moves": [],
		"learnset": [],
		"front_tiles": [7, 7],
		# Optional decoded, indexed art. A custom pic is
		# `{tiles, indices}` and an icon is either a cartridge icon number or
		# `{indices}`. Empty means the mod intentionally supplied no art.
		"pics": {"front": {}, "back": {}},
		"icon": 0,
		# White and black, which draws something legible and obviously not
		# coloured, the same answer bar_palette() gives an unknown name.
		"palette": {"normal": [0x7FFF, 0x0000], "shiny": [0x7FFF, 0x0000]},
		"like": 0, # The cartridge species whose cry it has.
	},
	KIND_MOVE: {
		"name": "?",
		"description": "",
		"effect": 0,
		"power": 0,
		"type": 0,
		# $FF skips the accuracy roll, so an unspecified move always connects
		# rather than never doing.
		"accuracy": 255,
		"pp": 5,
		"effect_chance": 0,
	},
	KIND_ITEM: {
		"name": "?",
		# The pack's own description box, which reads this directly for anything
		# that is not a TM or HM.
		"description": "",
		"price": 0,
		"effect": 0,
		"parameter": -1,
		"permissions": 0,
		"pocket": 1,
		"field_menu": 0,
		"battle_menu": 0,
		# What using the item on a party member evolves it by, as a fact the host
		# acts on rather than a callback: `{"method": Gen2Layout.EVOLVE_*}`, with
		# an optional `"parameter"`. Empty is every cartridge item.
		"evolution": {},
		# The `Gen2WorldFieldMove.HM_FIELD_MOVES` move USE runs, or 0.
		"field_move": 0,
	},
	KIND_TRAINER: {
		"name": "?",
		"palette": [0x7FFF, 0x0000],
		"pic": {},
		"trainers": [],
		"attributes": {
			"item1": 0, "item2": 0, "base_reward": 0,
			"ai_move_weights": 0, "ai_item_switch": 0,
		},
		"dvs": Gen2BattleMon.PERFECT_DVS,
		# `GameData.trainer_encounter_music`'s track; -1 plays none.
		"encounter_music": -1,
	},
	KIND_TYPE: {
		"name": "?",
		# Generation II has no per-move category. A newly defined type has to
		# choose which stat pair it uses, and special is the safer default.
		"physical": false,
		"like": 0, # The cartridge type whose colours it has where types have some.
	},
}

const GEN3_ITEM: Dictionary = { # What an item defined on Generation 3 has besides: `gItems`' columns, and `field_use`, a [constant Gen3BagAssets.FIELD_USES] name.
	"hold_effect": 0, "hold_effect_parameter": 0, "importance": 0, "registrability": 0, "type": 4, "battle_usage": 0, "secondary_id": 0, "field_use": &"none",
	"icon": 0, # The cartridge item whose picture stands for it.
}
const GEN4_ITEM: Dictionary = { # The same for Generation 4: `ItemData`'s columns, but that a mod's price and pocket are its own.
	"unused": false, "hold_effect": 0, "hold_effect_parameter": 0, "pluck_effect": 0, "fling_effect": 0, "fling_power": 0, "natural_gift_power": 0, "natural_gift_type": 31,
	"importance": 0, "registrability": 0, "battle_pocket": 0, "type": 0, "battle_usage": 0, "party_use": 0, "use": "", "icon": 0,
}
const GEN4_STONE: Dictionary = {"type": 20, "party_use": 1, "use": "0008000000000000000000000000000000000000"} # What an `evolution` makes of it: `ITEM_USE_FUNC_EVO_STONE`, and the bit that evolves.
const GEN5_ITEM: Dictionary = {"field_use": 0, "consumable": 0, "sort": 0} # What Generation 5's have besides.
const GEN5_STONE: Dictionary = {"type": 2, "party_use": 1, "field_use": 20, "use": "0008000000000000000000000000000000000000"}
const DS_POCKETS: Dictionary = {
	RomRegistry.GEN4: {&"items": 0, &"key": 7, &"balls": 2, &"machines": 3},
	RomRegistry.GEN5: {&"items": 0, &"key": 4, &"balls": 0, &"machines": 2},
}
const UNKNOWN_GEN3_ITEM: Dictionary = { # `SanitizeItemId`'s item 0, which a mod's item is once its mod is gone.
	"name": "????????", "description": "????????", "price": 0, "pocket": 0, "hold_effect": 0, "hold_effect_parameter": 0, "importance": 0, "registrability": 0, "type": 4,
	"battle_usage": 0, "secondary_id": 0, "field_use": &"none", "evolution": {}, "field_move": 0, "icon": 0,
}

const GEN3_MOVE: Dictionary = { # The same for a move: `gBattleMoves`' columns, whose accuracy is of 100 and whose flags are `FLAG_*` bits.
	"accuracy": 100, "target": 0, "priority": 0, "flags": 0x32,
	"animation": 1, # The cartridge move it looks like, in battle and in a contest.
}
const UNKNOWN_GEN3_MOVE: Dictionary = { # What a Pokémon still knows of a mod's move once its mod is gone.
	"name": "????????", "description": "????????", "effect": 0, "power": 0, "type": 0, "accuracy": 0, "pp": 0, "effect_chance": 0, "target": 0, "priority": 0,
	"flags": 0, "animation": 1,
}

const GEN4_MOVE: Dictionary = { # `MoveTable`'s columns; what [constant GEN3_MOVE] says of a move holds here too.
	"class": 0, "flags": 0x72, "contest_effect": 5, "contest_type": 0,
}
const GEN5_MOVE: Dictionary = { # `waza_tbl`'s columns: contact, Protect, Mirror Move and the rest are bits of its own.
	"class": 0, "flags": 0x48, "quality": 0, "hits": [0, 0], "condition": 0, "duration": 0, "turns": [0, 0], "critical": 0, "flinch": 0, "drain": 0, "heal": 0, "stat_changes": [],
}
const UNKNOWN_GEN4_MOVE: Dictionary = {"class": 0, "flags": 0x40, "contest_effect": 5, "contest_type": 0}
const DITTO: int = 132
const LATE_SPECIES: Dictionary = { # `SpeciesData`'s columns.
	"items": [0, 0], "egg_cycles": 20, "friendship": 70, "ev_yield": {}, "abilities": [0, 0], "safari_flee_rate": 0, "body_color": 0, "no_flip": false, "tmhm": [],
	"teachable": [], # The moves machines and tutors teach it.
	"like": DITTO, # The cartridge species whose cry, footprint, bearing and size it has where the row brings none.
	"dex": {"category": "", "height": 0, "weight": 0, "pages": []},
}
const GEN5_SPECIES: Dictionary = { # `personal`'s columns.
	"items": [0, 0, 0], "hidden_ability": 0, "flee_rate": 0, "stage": 1, "first_form": 0, "form_pictures": 0, "forms": 1, "palette_forms": false, "no_bounce": false, "tutors": [],
}
const UNKNOWN_LATE_SPECIES: Dictionary = { # What a mod's Pokémon still is once its mod is gone.
	"name": "????????", "unknown": true, "stats": {"hp": 1, "attack": 1, "defense": 1, "speed": 1, "sp_attack": 1, "sp_defense": 1}, "types": [9, 9], "catch_rate": 255, "base_exp": 0,
	"items": [0, 0], "gender_ratio": 255, "egg_cycles": 20, "friendship": 70, "growth_rate": 0, "egg_groups": [15, 15], "ev_yield": {}, "abilities": [0, 0], "safari_flee_rate": 0,
	"body_color": 0, "no_flip": false, "tmhm": [], "teachable": [], "learnset": [], "evolutions": [], "egg_moves": [], "like": 0,
	"dex": {"category": "????????", "height": "", "weight": "", "pages": [""]},
}
const LATE_TRAINER: Dictionary = { # `TrainerHeader`'s columns: here a row is one person, whose class is its own.
	"like": 2, # The cartridge class whose picture it has when it brings none.
	"type": 0, "female": false, "items": [], "ai_flags": 1, "battle_type": 0, "double_battle": false, "battle_music": -1,
}
const LATE_TRAINER_MON: Dictionary = {"iv": 0, "ability_slot": 0, "level": 1, "species": 1, "form": 0, "item": 0, "moves": [], "seal": 0}
const LATE_THOUGHTFUL: int = 7 # `AI_FLAG_BASIC`, `AI_FLAG_EVAL_ATTACK` and `AI_FLAG_EXPERT`, for a class of Generation 2 that weighs its moves.
const PIC_TILES: int = 7
const SHADES: int = 4
const LATE_PIC_TILES: Dictionary = {RomRegistry.GEN3: 8, RomRegistry.GEN4: 10, RomRegistry.GEN5: 12}
const LATE_SHADES: int = 16
const CENTIMETRES_AN_INCH: float = 2.54
const HECTOGRAMS_A_POUND: float = 4.5359237

static var _shared: Gen2ContentOverlay = null

var game: StringName = &"" # The cartridge content is registered for, by [method Gen2ModHost.set_target_game].

## kind to number to the whole normalized row.
var _defined: Dictionary = {}
## kind to number to the fields that replace the cartridge's.
var _patched: Dictionary = {}
## kind to number to the mod id that claimed it, so a conflict can name both.
var _owners: Dictionary = {}
## Moves on every define, patch and clear, for a reader caching a resolved row.
var revision: int = 0


## Shared rather than per-cache: mods load before any cache is opened and apply
## to whichever game the player then picks.
static func shared() -> Gen2ContentOverlay:
	if _shared == null:
		_shared = Gen2ContentOverlay.new()
	return _shared


## [method Gen2ModHost.reset]'s, emptied in place so a [GameData] opened before
## a reload reads the new mods.
static func reset() -> void:
	if _shared == null:
		return
	_shared._defined = {}
	_shared._patched = {}
	_shared._owners = {}
	_shared.game = &""
	_shared.revision += 1


## Asked first by every content read, so an unmodded game pays one check.
func is_empty() -> bool:
	return _defined.is_empty() and _patched.is_empty()


static func first_mod_number(generation: int) -> int:
	return FIRST_GEN3_MOD_NUMBER if generation >= RomRegistry.GEN3 else FIRST_MOD_NUMBER


func _generation() -> int:
	return RomRegistry.generation_for(game)


## Adds content at a number the cartridge does not use. [param row] is partial
## and the rest comes from [constant DEFAULTS]. Refused for a cartridge number,
## a kind outside [constant KINDS], or a number another mod claimed.
func define(kind: StringName, id: StringName, number: int, row: Dictionary) -> Dictionary:
	if not KINDS.has(kind):
		return {"ok": false, "reason": &"unknown_content_kind", "detail": String(kind)}
	if TABLE_KINDS.has(kind):
		return {"ok": false, "reason": &"content_kind_is_patch_only", "detail": String(kind)}
	if number < first_mod_number(_generation()):
		return {
			"ok": false, "reason": &"reserved_content_number",
			"detail": "%s %d" % [kind, number],
		}
	var validation: Dictionary = _validate_fields(kind, row, true)
	if not bool(validation.get("ok", false)):
		return validation
	row = validation.get("row", row)
	var conflict: Dictionary = _claim(kind, id, number)
	if not bool(conflict.get("ok", false)):
		return conflict
	var defined: Dictionary = _defined.get(kind, {})
	defined[number] = _normalized(kind, number, row)
	_defined[kind] = defined
	revision += 1
	return {"ok": true, "kind": kind, "number": number}


## Replaces named fields of a cartridge row. A Dictionary field merges, so
## [code]{"stats": {"speed": 120}}[/code] leaves the other five alone, and an
## Array replaces whole. Refused for a number [method define] would take.
func patch(kind: StringName, id: StringName, number: int, fields: Dictionary) -> Dictionary:
	if not KINDS.has(kind):
		return {"ok": false, "reason": &"unknown_content_kind", "detail": String(kind)}
	if TABLE_KINDS.has(kind):
		if number < 0:
			return {
				"ok": false, "reason": &"not_a_table_row",
				"detail": "%s %d" % [kind, number],
			}
	elif number < (0 if kind == KIND_TYPE else 1) or number >= first_mod_number(_generation()):
		return {
			"ok": false, "reason": &"not_a_cartridge_number",
			"detail": "%s %d" % [kind, number],
		}
	if fields.is_empty():
		return {"ok": false, "reason": &"empty_content_patch", "detail": String(kind)}
	var validation: Dictionary = _validate_fields(kind, fields)
	if not bool(validation.get("ok", false)):
		return validation
	fields = validation.get("row", fields)
	var conflict: Dictionary = _claim(kind, id, number)
	if not bool(conflict.get("ok", false)):
		return conflict
	var patched: Dictionary = _patched.get(kind, {})
	patched[number] = fields.duplicate(true)
	_patched[kind] = patched
	revision += 1
	return {"ok": true, "kind": kind, "number": number}


## The row a reader gets: a definition answers alone, a patch is folded onto
## [param base], anything else is the base untouched. A patch of a number this
## cartridge does not carry answers empty rather than conjuring a row, since
## Crystal's MYSTICALMAN is not a trainer class Gold has.
func resolve(kind: StringName, number: int, base: Dictionary) -> Dictionary:
	var defined: Dictionary = _defined.get(kind, {})
	if defined.has(number):
		return defined[number]
	if base.is_empty():
		return base
	var patched: Dictionary = _patched.get(kind, {})
	if not patched.has(number):
		return base
	return _merged(base, patched[number])


## Ascending, for a menu or dex listing showing mod content beside the
## cartridge's, since [method GameData.species_count] stays the cartridge's.
func defined_numbers(kind: StringName) -> Array[int]:
	var out: Array[int] = []
	for number: int in (_defined.get(kind, {}) as Dictionary).keys():
		out.append(number)
	out.sort()
	return out


func patched_numbers(kind: StringName) -> Array: # In the order mods named them.
	return (_patched.get(kind, {}) as Dictionary).keys()


func patches(kind: StringName) -> bool:
	return not (_patched.get(kind, {}) as Dictionary).is_empty()


func adds(kind: StringName) -> bool:
	return not (_defined.get(kind, {}) as Dictionary).is_empty()


func defines(kind: StringName, number: int) -> bool:
	return (_defined.get(kind, {}) as Dictionary).has(number)


## One map's table under one method, or -1 for a coordinate that cannot exist.
## Group and number are a byte each and pack without colliding; a DS game's maps have no group and [param wide] numbers.
static func encounter_number(method: StringName, group: int, number: int, variant: int = 0, wide: bool = has_wide_maps()) -> int:
	var at: int = ENCOUNTER_METHODS.find(method)
	if at < 0 or group < 0 or group > 0xFF or number < 0 or number > (0xFFFF if wide and group == 0 else 0xFF) or variant < 0 or variant > 0xFF:
		return -1
	return variant << 24 | at * 0x10000 + group * 0x100 + number


static func has_wide_maps() -> bool: ## Whether the game that mods are for does.
	return RomRegistry.generation_for(shared().game) >= RomRegistry.GEN4


static func encounter_method(encounter: int) -> StringName:
	var at: int = encounter >> 16 & 0xFF
	return ENCOUNTER_METHODS[at] if encounter >= 0 and at < ENCOUNTER_METHODS.size() else &""


## One collision-free key for a type matchup. Both ids remain whole rather than
## being multiplied by the cartridge's type count, so a mod type cannot alias a
## cartridge pair. Negative or wider-than-31-bit ids cannot be content numbers.
static func matchup_number(attacking: int, defending: int) -> int:
	if attacking < 0 or attacking > 0x7FFFFFFF \
		or defending < 0 or defending > 0x7FFFFFFF:
		return -1
	return (attacking << 32) | defending


## Which stat pair a type uses. Only a mod type reaches this: the cartridge's own
## split is a number comparison ([method Gen2Damage.is_physical]) and needs no
## lookup, so an unmodded battle pays nothing for the question.
func type_is_physical(number: int) -> bool:
	var defined: Dictionary = _defined.get(KIND_TYPE, {})
	if defined.has(number):
		return bool((defined[number] as Dictionary).get("physical", false))
	var patched: Dictionary = _patched.get(KIND_TYPE, {})
	if patched.has(number):
		return bool((patched[number] as Dictionary).get("physical", false))
	return number < Gen2Layout.SPECIAL_TYPES_START


func owner_of(kind: StringName, number: int) -> StringName:
	return StringName((_owners.get(kind, {}) as Dictionary).get(number, &""))


## Frees everything [param id] claimed for any mod to claim again, which is what
## a save switch spends; see [method Gen2ModHost.activate_save].
func clear_owner(id: StringName) -> void:
	for kind: Variant in _owners:
		_release(id, kind, false)
	revision += 1


## Keeps what [param id] defined, since a party may still carry a defined species.
func clear_patches(id: StringName, kind: StringName = &"") -> void:
	for owned: Variant in _owners:
		if kind == &"" or owned == kind:
			_release(id, owned, true)
	revision += 1


func _release(id: StringName, kind: Variant, patches_only: bool) -> void:
	var owners: Dictionary = _owners[kind]
	var patched: Dictionary = _patched.get(kind, {})
	for number: Variant in owners.keys():
		if StringName(owners[number]) != id or (patches_only and not patched.has(number)):
			continue
		owners.erase(number)
		(_defined.get(kind, {}) as Dictionary).erase(number)
		patched.erase(number)


## One number, one mod: a collision is named rather than settled by load order.
func _claim(kind: StringName, id: StringName, number: int) -> Dictionary:
	var owners: Dictionary = _owners.get(kind, {})
	var owner: StringName = StringName(owners.get(number, &""))
	if owner != &"" and owner != id:
		return {
			"ok": false, "reason": &"duplicate_content",
			"detail": "%s %d: %s and %s" % [kind, number, owner, id],
		}
	owners[number] = id
	_owners[kind] = owners
	return {"ok": true}


## A partial definition filled out against [constant DEFAULTS]. The number is
## written last so a row cannot disagree with the key it is stored under.
func _normalized(kind: StringName, number: int, row: Dictionary) -> Dictionary:
	var out: Dictionary = _merged(DEFAULTS[kind], row)
	if _generation() >= RomRegistry.GEN3 and kind == KIND_SPECIES:
		out = _late_species(row)
	elif _generation() >= RomRegistry.GEN3 and kind == KIND_TRAINER:
		out = _late_trainer(number, row)
	if kind == KIND_MOVE and _generation() >= RomRegistry.GEN3:
		out = _merged(_merged(DEFAULTS[kind], late_move(_generation(), row)), row)
	if kind == KIND_ITEM:
		out["pocket"] = _pocket(out["pocket"])
		if _generation() == RomRegistry.GEN3:
			out = _merged(_merged(GEN3_ITEM, {"importance": int(out["pocket"] == &"key")}), out)
		elif RomRegistry.is_ds(_generation()):
			var stone: Dictionary = {} if (out["evolution"] as Dictionary).is_empty() else GEN5_STONE if _generation() == RomRegistry.GEN5 else GEN4_STONE
			out = _merged(_merged(_merged(late_item(_generation()), stone), {"importance": int(int(out["pocket"]) == DS_POCKETS[_generation()][&"key"])}), out)
	out["number"] = number
	return out


static func late_move(generation: int, row: Dictionary = {}) -> Dictionary: # The columns a move has besides [constant DEFAULTS]'; Generation 5's are physical where they have power.
	var own: Dictionary = {RomRegistry.GEN4: GEN4_MOVE, RomRegistry.GEN5: GEN5_MOVE.merged({"class": int(int(row.get("power", 0)) > 0)}, true)}
	return GEN3_MOVE.merged(own.get(generation, {}), true)


static func late_item(generation: int) -> Dictionary:
	return GEN4_ITEM.merged(GEN5_ITEM if generation == RomRegistry.GEN5 else {})


static func late_species(generation: int) -> Dictionary:
	return LATE_SPECIES.merged(GEN5_SPECIES if generation == RomRegistry.GEN5 else {}, true)


func _late_species(row: Dictionary) -> Dictionary:
	var out: Dictionary = _merged(_merged(DEFAULTS[KIND_SPECIES], late_species(_generation())), row)
	for older: Array in [["held_items", "items"], ["hatch_cycles", "egg_cycles"]]:
		if not row.has(older[1]):
			out[older[1]] = out[older[0]]
	for pair: String in ["types", "abilities"]:
		if (out[pair] as Array).size() == 1:
			out[pair] = [out[pair][0], out[pair][0] if pair == "types" else 0]
	var dex: Dictionary = out["dex"]
	if dex["height"] is int or dex["height"] is float:
		var inches: int = int(dex["height"]) / 100 * 12 + int(dex["height"]) % 100
		dex.merge({"height": "%d’%02d”" % [int(dex["height"]) / 100, int(dex["height"]) % 100], "decimetres": roundi(inches * CENTIMETRES_AN_INCH / 10)}, true)
	if dex["weight"] is int or dex["weight"] is float:
		dex.merge({"weight": "%.1f lbs." % (dex["weight"] / 10.0), "hectograms": roundi(dex["weight"] / 10.0 * HECTOGRAMS_A_POUND)}, true)
	if _generation() == RomRegistry.GEN3:
		dex.merge({"height": dex.get("decimetres", 0), "weight": dex.get("hectograms", 0), "category": String(dex["category"]).to_upper().trim_suffix(" POKÉMON")}, true)
	elif "POK" not in String(dex["category"]).to_upper():
		dex["category"] = "%s Pokémon" % String(dex["category"]).capitalize()
	if _generation() == RomRegistry.GEN5:
		out.merge({"height": dex.get("decimetres", 10), "weight": dex.get("hectograms", 100)})
	return out


func _late_trainer(number: int, row: Dictionary) -> Dictionary: # Generation 2's class of persons, the first of whom is the trainer itself.
	var out: Dictionary = _merged(_merged(DEFAULTS[KIND_TRAINER], LATE_TRAINER), row)
	var told: Dictionary = out["attributes"]
	if not row.has("items"):
		out["items"] = [told["item1"], told["item2"]]
	if not row.has("ai_flags") and int(told["ai_move_weights"]) != 0:
		out["ai_flags"] = LATE_THOUGHTFUL
	(out["items"] as Array).resize(4)
	out["items"] = (out["items"] as Array).map(func(item: Variant) -> int: return int(item) if item != null else 0)
	out.merge({"class": number, "class_name": out["name"], "picture": number}, true)
	for person: Dictionary in out["trainers"]:
		person.merge({"lost": "", "won": ""})
		person["party"] = (person["party"] as Array).map(func(mon: Dictionary) -> Dictionary: return _merged(LATE_TRAINER_MON, mon))
	out.merge(out["trainers"][0], true)
	out["type"] = 0
	out["money"] = int(told["base_reward"])
	out["battle_type"] = int(out["battle_type"]) | int(bool(out["double_battle"])) << 1
	if _generation() == RomRegistry.GEN3:
		var art: Variant = Gen4Code.of(&"data/content_art")
		out.merge({"base_money": int(told["base_reward"]), "pic_size": 0, "pic_coordinates": {"size": PIC_TILES + 1, "y_offset": 0}, "encounter_music": maxi(int(out["encounter_music"]), 0),
			"four_shades": art.has_shades(out), "palette": Array(art.colours(out["palette"]))}, true)
	return out


func _pocket(value: Variant) -> Variant: # Generation 3's pockets have other numbers from game to game, so its rows keep the name.
	var name: Variant = POCKETS.find_key(int(value)) if value is int or value is float else StringName(value)
	if _generation() == RomRegistry.GEN3:
		return name if name != null else &"items"
	if RomRegistry.is_ds(_generation()):
		return DS_POCKETS[_generation()].get(name, 0)
	return POCKETS[name] if name != null else int(value)


## Validates the fields readers index directly before a mod claims their number.
## Rows otherwise stay open-ended so future readers can add optional fields
## without making an older host erase them.
func _validate_fields(kind: StringName, fields: Dictionary, whole: bool = false) -> Dictionary: # [param whole] for a row with nothing of the cartridge under it.
	var validators: Dictionary = {
		KIND_SPECIES: _validate_species,
		KIND_ITEM: _validate_item,
		KIND_MOVE: _validate_move,
		KIND_TRAINER: _validate_trainer,
		KIND_TYPE: _validate_type,
		KIND_MATCHUP: _validate_matchup,
	}
	if not validators.has(kind):
		return {"ok": true}
	var worded: Dictionary = PokeContentWords.numbered(fields, _generation()) if WORDED_KINDS.has(kind) else {"row": fields}
	if worded.has("unknown"):
		return _invalid(&"unknown_content_word", worded["unknown"])
	var told: Dictionary = (validators[kind] as Callable).call(worded["row"]) if kind != KIND_TRAINER else _validate_trainer(worded["row"], whole)
	return told.merged({"row": worded["row"]}) if bool(told["ok"]) else told


func _validate_species(fields: Dictionary) -> Dictionary:
	if fields.has("pics"):
		var pics: Variant = fields["pics"]
		if not pics is Dictionary:
			return _invalid(&"invalid_content_pic", "species pics")
		for facing: String in ["front", "back"]:
			if (pics as Dictionary).has(facing):
				var valid_pic: Dictionary = _validate_pic((pics as Dictionary)[facing])
				if not bool(valid_pic.get("ok", false)):
					return valid_pic
	if not fields.has("icon"):
		return {"ok": true}
	var icon: Variant = fields["icon"]
	if icon is int or icon is float:
		if int(icon) < 0 or int(icon) > Gen2Layout.MON_ICON_COUNT:
			return _invalid(&"invalid_content_icon", "icon %d" % int(icon))
		return {"ok": true}
	if not icon is Dictionary:
		return _invalid(&"invalid_content_icon", "species icon")
	var indices: Variant = (icon as Dictionary).get("indices", null)
	if not _valid_indices(indices, 8 * PokeTiles.TILE_PIXELS) and not (_generation() >= RomRegistry.GEN3 and _valid_indices(indices, 32 * PokeTiles.TILE_PIXELS, LATE_SHADES)):
		return _invalid(&"invalid_content_icon", "custom icon")
	return {"ok": true}


func _validate_move(fields: Dictionary) -> Dictionary:
	if _generation() == RomRegistry.GEN3 and not int(fields.get("animation", 1)) in range(1, Gen3Layout.MOVES_COUNT):
		return _invalid(&"invalid_content_animation", "move %s" % fields["animation"])
	return {"ok": true}


func _validate_item(fields: Dictionary) -> Dictionary:
	var pocket: Variant = fields.get("pocket", 1)
	if not (pocket is int or pocket is float) and not POCKETS.has(StringName(pocket)):
		return _invalid(&"invalid_content_pocket", str(pocket))
	var move: int = int(fields.get("field_move", 0))
	var known: Array = Gen3FieldMoves.HMS if _generation() == RomRegistry.GEN3 else Gen2WorldFieldMove.HM_FIELD_MOVES
	if RomRegistry.is_ds(_generation()):
		known = Gen4Code.part(&"field_moves", _generation()).OFFERED
	if move != 0 and move not in known:
		return _invalid(&"invalid_content_field_move", "move %d" % move)
	if not fields.has("evolution"):
		return {"ok": true}
	var evolution: Variant = fields["evolution"]
	if not evolution is Dictionary:
		return _invalid(&"invalid_content_evolution", "evolution is not a dictionary")
	if (evolution as Dictionary).is_empty():
		return {"ok": true}
	var method: int = int((evolution as Dictionary).get("method", 0))
	if method not in [Gen2Layout.EVOLVE_ITEM, Gen2Layout.EVOLVE_TRADE]:
		return _invalid(&"invalid_content_evolution", "method %d" % method)
	return {"ok": true}


func _validate_trainer(fields: Dictionary, whole: bool) -> Dictionary:
	for person: Variant in fields.get("trainers", [null] if whole else []) if _generation() >= RomRegistry.GEN3 else []:
		if not person is Dictionary or not (person as Dictionary).get("party") is Array or (person["party"] as Array).is_empty():
			return _invalid(&"invalid_content_trainer", "a trainer without a party")
	return _validate_pic(fields.get("pic", {}))


func _validate_type(fields: Dictionary) -> Dictionary:
	if fields.has("name") and String(fields["name"]).is_empty():
		return _invalid(&"invalid_content_type", "type name")
	if fields.has("physical") and not fields["physical"] is bool:
		return _invalid(&"invalid_content_type", "physical must be true or false")
	return {"ok": true}


func _validate_matchup(fields: Dictionary) -> Dictionary:
	if not fields.has("multiplier"):
		return _invalid(&"invalid_type_matchup", "multiplier is missing")
	var multiplier: int = int(fields["multiplier"])
	if multiplier < 0 or multiplier > 0xFF:
		return _invalid(&"invalid_type_matchup", "multiplier %d" % multiplier)
	if fields.has("negated_by_foresight") and not fields["negated_by_foresight"] is bool:
		return _invalid(&"invalid_type_matchup", "negated_by_foresight")
	return {"ok": true}


func _validate_pic(value: Variant) -> Dictionary:
	var late: bool = _generation() >= RomRegistry.GEN3
	if value is Dictionary and (value as Dictionary).is_empty():
		return {"ok": true}
	if not value is Dictionary:
		return _invalid(&"invalid_content_pic", "pic is not a dictionary")
	var tiles: int = int((value as Dictionary).get("tiles", 0))
	if tiles < 1 or tiles > int(LATE_PIC_TILES.get(_generation(), PIC_TILES)):
		return _invalid(&"invalid_content_pic", "pic tiles %d" % tiles)
	if not _valid_indices(
		(value as Dictionary).get("indices", null), tiles * tiles * PokeTiles.TILE_PIXELS, LATE_SHADES if late else SHADES
	):
		return _invalid(&"invalid_content_pic", "pic indices")
	return {"ok": true}


func _valid_indices(value: Variant, expected: int, shades: int = SHADES) -> bool:
	if not value is PackedByteArray and not value is Array:
		return false
	if value.size() != expected:
		return false
	for pixel: Variant in value:
		var index: int = int(pixel)
		if index < 0 or index >= shades:
			return false
	return true


func _invalid(reason: StringName, detail: String) -> Dictionary:
	return {"ok": false, "reason": reason, "detail": detail}


## [param over] laid on [param base], recursing into Dictionary values so a
## partial [code]stats[/code] keeps what it did not name. Arrays replace whole: a
## merged [code]types[/code] would read [code][15][/code] as "Ice and whatever
## was there".
func _merged(base: Dictionary, over: Dictionary) -> Dictionary:
	var out: Dictionary = base.duplicate(true)
	for key: Variant in over:
		var value: Variant = over[key]
		if value is Dictionary and out.get(key, null) is Dictionary:
			out[key] = _merged(out[key], value)
		elif value is Dictionary or value is Array:
			out[key] = value.duplicate(true)
		else:
			out[key] = value
	return out
