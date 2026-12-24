class_name PokeWorldAPI
extends RefCounted # The world as mods read it, whichever cartridge drew it: [Gen2WorldAPI] before Generation 3 and [Gen3WorldAPI] on it. A cell is a 16-pixel walk cell, counted from the map's own corner.

const CELL_PIXELS: int = 16
const MOVEMENT_WALK: StringName = &"walk"
const MOVEMENT_SURF: StringName = &"surf"
const MOVEMENT_BIKE: StringName = &"bike"
const MOVEMENT_DIVE: StringName = &"dive" # Generation 3's own.
const STEP_KIND_WALK: StringName = &"step"
const STEP_KIND_HOP: StringName = &"jump_step"
const JUMP_STEP_KINDS: Array[StringName] = [&"slow_jump_step", &"jump_step", &"fast_jump_step"]
const JUMP_OFFSETS: Array[int] = [-4, -6, -8, -10, -11, -12, -12, -12, -11, -10, -9, -8, -6, -4, 0, 0] # `UpdateJumpPosition`'s table.
const NO_MAP := Vector2i(-1, -1)
const NO_SHIFT := Vector2i.MAX # [method map_shift]'s for a map that no connection reaches.

var data: GameData = null
var player_cell: Vector2i = Vector2i.ZERO
var player_facing: int = Gen2WorldSprite.FACING_DOWN
var movement_mode: StringName = MOVEMENT_WALK
var pass_fraction: float = 0.0 # How far into the pass above the drawn frame stands. Presentation only, and zero is what the cartridge drew.
var random_seed: int = 0 # What a run can be reproduced with, zero for one that cannot.
var block_revision: int = 0 # Moves whenever the map is written on.
var _actor_cells: Dictionary = {}


func map_id() -> Vector2i: # Group and number.
	return NO_MAP


func map_size_cells() -> Vector2i:
	return Vector2i.ZERO


func map_shift(_from: Vector2i) -> Vector2i: # Where the map [param _from] has its corner, in this one's cells.
	return NO_SHIFT


func player_step_span() -> Dictionary: # The two cells the step in flight runs between, `{from, to, progress, kind}`; empty while nothing steps.
	return {}


func player_walk_cells() -> Array[Vector2i]: # The cells a step in flight has still to cross.
	return []


func party_with_player() -> bool:
	return true


func party_summary() -> Dictionary: # `species`, `names`, `levels`, `fainted` and `eggs`, a list each in slot order.
	return {}


func party_icon(slot: int) -> int: # For the sprite that stands for whoever is there, 0 for nobody.
	var species: Array = party_summary().get("species", [])
	return data.mon_menu_icon(int(species[slot])) if slot < species.size() else 0


func cartridge_follower_out() -> bool:
	return false


func hidden_items() -> Array:
	return []


func can_walk_to(_cell: Vector2i, _direction: Vector2i = Vector2i.ZERO) -> bool: # The player, from the cell before it.
	return false


func can_object_walk_to(_cell: Vector2i, _moving: Gen2WorldObject, _direction: Vector2i = Vector2i.ZERO) -> bool:
	return false


func set_actor_cells(cells: Array[Vector2i]) -> void: # What mods' solid sprites stand on.
	_actor_cells.clear()
	for cell: Vector2i in cells:
		_actor_cells[cell] = true


func object_cells() -> Array[Vector2i]: # Every cell the map's own people hold or are leaving.
	return []


func has_emote(emote: int) -> bool: # Whether this cartridge has a bubble for one of [Gen2WorldActors]' `EMOTE_*`.
	return emote >= 0 and emote < Gen2Layout.EMOTE_NAMES.size() and not data.overworld_effect(Gen2Layout.EMOTE_NAMES[emote]).is_empty()


func repel_steps() -> int:
	return 0


func wild_encounters_off() -> bool:
	return false


func visible_encounter_cells() -> Dictionary: # By method, the cells a wild Pokémon may stand on.
	return {}


func active_encounter_tables() -> Dictionary: # By method, `source` and `slots`.
	return {}


func encounter_tables_key() -> Array: # Moves with [method active_encounter_tables].
	return []


func encounter_reach_revision() -> int:
	return 0


func wild_species_available(species: int) -> bool:
	return not data.species(species).is_empty()


func wild_icon(entry: Dictionary) -> int: # A visible wild Pokémon's.
	return data.mon_menu_icon(int(entry["species"]))


func wild_colors(species: int, shiny: bool) -> PackedColorArray: # A visible wild Pokémon's, on the icon that stands for it.
	return data.palette(species, shiny)


func trainer_id() -> int: # What a Generation 3 Pokémon is shiny against, 0 where that is in its DVs.
	return 0


static func jump_offset_for(progress: float) -> int: # A hop's height in pixels [param progress] of the way through it, downward positive.
	return JUMP_OFFSETS[clampi(floori(clampf(progress, 0.0, 1.0) * JUMP_OFFSETS.size()), 0, JUMP_OFFSETS.size() - 1)]


static func facing_of(direction: Vector2i, otherwise: int = Gen2WorldSprite.FACING_DOWN) -> int:
	var facing: int = [Vector2i.DOWN, Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT].find(direction)
	return facing if facing >= 0 else otherwise
