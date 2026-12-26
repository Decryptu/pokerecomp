class_name Gen4Battler
extends RefCounted

## One of the four places on the field: `BattleMon`, its `MoveEffectsData`, `TurnFlags` and
## `SelfTurnFlags`, and this place's entry of every per-battler array of `BattleContext`.
## Six-entry arrays run HP, Attack, Defense, Speed, Sp. Atk, Sp. Def as in a party record.

const STAGES: int = 8
const DEFAULT_STAGE: int = 6
const MAX_STAGE: int = 12
const NONE: int = 0xFF ## `BATTLER_NONE`.
const NO_SLOT: int = 6
const EFFECT_PARAMS: Array[StringName] = [ ## `BATTLEMON_DISABLED_TURNS` onwards.
	&"disabled_turns", &"encored_turns", &"charged_turns", &"taunted_turns", &"protect_turns", &"perish_song_turns", &"rollout_count", &"fury_cutter_count",
	&"stockpile_count", &"stockpile_defense", &"stockpile_sp_defense", &"truant", &"flash_fire", &"lock_on_target", &"mimicked_slots", &"bind_target",
	&"mean_look_target", &"last_resort_count", &"magnet_rise_turns", &"heal_block_turns", &"embargo_turns", &"can_unburden", &"metronome_turns",
	&"micle_berry", &"custap_berry", &"quick_claw", &"recharge_turn", &"fake_out_turn", &"slow_start_turn", &"substitute_hp", &"transformed_personality",
	&"disabled_move", &"encored_move", &"binding_move", &"item_recovery",
]
const FIRST_EFFECT_PARAM: int = 61
const PARAMS: Dictionary = { ## The other single values, by `BATTLEMON_*`.
	0: &"species", 16: &"egg", 17: &"has_nickname", 26: &"ability", 29: &"gender", 30: &"shiny", 43: &"level", 44: &"friendship", 45: &"nickname", 46: &"nickname",
	47: &"hp", 49: &"ot_name", 50: &"exp", 51: &"personality", 52: &"status", 53: &"volatile", 54: &"ot_id", 55: &"item", 56: &"times_damaged", 57: &"message_flags",
	58: &"ot_gender", 59: &"effects", 60: &"effects_before", 96: &"slow_start_announced", 97: &"slow_start_finished", 98: &"form",
}
const LISTS: Array = [ ## `[first param, last param, array, first entry]`.
	[1, 5, &"stats", 1], [6, 9, &"moves", 0], [10, 15, &"ivs", 0], [18, 25, &"stages", 0], [27, 28, &"types", 0], [31, 34, &"pp", 0], [35, 38, &"pp_ups", 0], [48, 48, &"stats", 0],
]


class Effects: ## `MoveEffectsData`: cleared as one when a battler enters or faints.
	extends RefCounted
	var disabled_turns: int = 0
	var encored_turns: int = 0
	var charged_turns: int = 0
	var taunted_turns: int = 0
	var protect_turns: int = 0
	var perish_song_turns: int = 0
	var rollout_count: int = 0
	var fury_cutter_count: int = 0
	var stockpile_count: int = 0
	var stockpile_defense: int = 0
	var stockpile_sp_defense: int = 0
	var truant: int = 0
	var flash_fire: bool = false
	var lock_on_target: int = 0
	var mimicked_slots: int = 0
	var bind_target: int = 0
	var mean_look_target: int = 0
	var last_resort_count: int = 0
	var magnet_rise_turns: int = 0
	var heal_block_turns: int = 0
	var embargo_turns: int = 0
	var can_unburden: bool = false
	var metronome_turns: int = 0
	var micle_berry: bool = false
	var custap_berry: bool = false
	var quick_claw: bool = false
	var me_first: bool = false
	var recharge_turn: int = 0
	var fake_out_turn: int = 0
	var slow_start_turn: int = 0
	var me_first_turn: int = 0
	var substitute_hp: int = 0
	var transformed_personality: int = 0
	var transformed_gender: int = 0
	var disabled_move: int = 0
	var binding_move: int = 0
	var encored_move: int = 0
	var encored_slot: int = 0
	var last_resort_moves: Array[int] = [0, 0, 0, 0]
	var choice_move: int = 0
	var item_recovery: int = 0


class Turn: ## `TurnFlags`: cleared at the end of every turn.
	extends RefCounted
	var struggling: bool = false
	var pp_decremented: bool = false
	var protecting: bool = false
	var helping_hand: bool = false
	var magic_coat: bool = false
	var snatching: bool = false
	var roosting: bool = false
	var fleeing: int = 0
	var enduring: bool = false
	var physical_from: Array[int] = [0, 0, 0, 0]
	var physical_attacker: int = 0
	var physical_mask: int = 0
	var special_from: Array[int] = [0, 0, 0, 0]
	var special_attacker: int = 0
	var special_mask: int = 0
	var last_damage: int = 0
	var last_attacker: int = 0
	var assurance_mask: int = 0


class SelfTurn: ## `SelfTurnFlags`: cleared after every battler's action.
	extends RefCounted
	var skip_pressure: bool = false
	var lightning_rod: bool = false
	var storm_drain: bool = false
	var mold_breaker: bool = false
	var trick_room: bool = false
	var focus_item: bool = false
	var repeated_count: int = 0
	var physical_taken: int = 0
	var physical_attacker: int = 0
	var special_taken: int = 0
	var special_attacker: int = 0
	var flags: int = 0 ## `SELF_TURN_FLAG_*`.
	var shell_bell_damage: int = 0


class Side: ## `SideConditions` of one side of the field.
	extends RefCounted
	var mask: int = 0 ## `sideConditionsMask`, `SIDE_CONDITION_*`.
	var reflect_user: int = 0
	var reflect_turns: int = 0
	var light_screen_user: int = 0
	var light_screen_turns: int = 0
	var mist_user: int = 0
	var mist_turns: int = 0
	var safeguard_user: int = 0
	var safeguard_turns: int = 0
	var follow_me: bool = false
	var follow_me_user: int = 0
	var knocked_off: int = 0 ## A bit for each party slot.
	var spikes: int = 0
	var toxic_spikes: int = 0


var index: int = 0
var party_slot: int = 0 ## `selectedPartySlot`.
var switched_slot: int = NO_SLOT
var ai_slot: int = NO_SLOT

var species: int = 0
var form: int = 0
var stats: Array[int] = [0, 0, 0, 0, 0, 0]
var moves: Array[int] = [0, 0, 0, 0]
var pp: Array[int] = [0, 0, 0, 0]
var pp_ups: Array[int] = [0, 0, 0, 0]
var ivs: Array[int] = [0, 0, 0, 0, 0, 0]
var stages: Array[int] = [6, 6, 6, 6, 6, 6, 6, 6] ## `BATTLE_STAT_*`, 6 being neutral.
var types: Array[int] = [0, 0]
var egg: bool = false
var has_nickname: bool = false
var shiny: bool = false
var ability: int = 0
var weight: int = 0 ## In tenths of a kilogram.
var level: int = 0
var friendship: int = 0
var nickname: String = ""
var hp: int = 0
var shown_hp: int = 0 ## What the health box has been told last.
var ot_name: String = ""
var ot_id: int = 0
var ot_gender: int = 0
var exp: int = 0
var personality: int = 0
var status: int = 0
var volatile: int = 0
var item: int = 0
var times_damaged: int = 0
var message_flags: int = 0
var gender: int = 0
var ball: int = 0
var effects: int = 0 ## `moveEffectsMask`.
var effects_before: int = 0 ## `moveEffectsTemp`.
var fx := Effects.new()

var weather_announced: bool = false ## What this Pokémon's ability has already said.
var intimidate_announced: bool = false
var trace_announced: bool = false
var download_announced: bool = false
var anticipation_announced: bool = false
var forewarn_announced: bool = false
var slow_start_announced: bool = false
var slow_start_finished: bool = false
var frisk_announced: bool = false
var mold_breaker_announced: bool = false
var pressure_announced: bool = false

var switching: bool = false ## `BATTLER_STATUS_SWITCHING`.
var total_fainted: int = 0
var total_damage: int = 0
var turn := Turn.new()
var self_turn := SelfTurn.new()
var failed: bool = false ## `BattleContext_MoveFailed`.
var clear_volatile: int = 0
var actions: Array[int] = [0, 0, 0, 0] ## `ACTION_*`.
var select_state: int = 0
var speed_value: int = 0
var speed_rand: int = 0
var locked_move: int = 0
var move_protect: int = 0
var move_hit: int = 0
var move_hit_by: int = NONE
var move_hit_type: int = 0
var last_move: int = 0 ## `movePrevByBattler`.
var copied_move: int = 0
var copied_from: Array[int] = [0, 0, 0, 0]
var sketched_move: int = 0
var selected_move: int = 0
var move_slot: int = 0
var conversion2_move: int = 0
var conversion2_battler: int = 0
var conversion2_type: int = 0
var metronome_move: int = 0
var stored_damage: int = 0
var last_hit_by: int = 0
var recycle_item: int = 0
var party_order: Array[int] = [0, 1, 2, 3, 4, 5]

var known_moves: Array[int] = [0, 0, 0, 0] ## What this Pokémon has shown the trainer AI.
var known_ability: int = 0
var known_item: int = 0

var wish_turns: int = 0
var wish_target: int = 0
var future_turns: int = 0
var future_move: int = 0
var future_attacker: int = 0
var future_damage: int = 0


func _init(place: int = 0) -> void:
	index = place


func max_hp() -> int:
	return stats[0]


func bit() -> int:
	return 1 << index


func become(model: Gen4Battler) -> void: ## Transform: everything `BattleMon` lists before the ability, and the ability.
	species = model.species
	form = model.form
	shiny = model.shiny
	ability = model.ability
	weight = model.weight
	egg = model.egg
	has_nickname = model.has_nickname
	stats = [stats[0], model.stats[1], model.stats[2], model.stats[3], model.stats[4], model.stats[5]]
	moves = model.moves.duplicate()
	ivs = model.ivs.duplicate()
	stages = model.stages.duplicate()
	types = model.types.duplicate()
	forget_announcements()


func forget_announcements() -> void:
	weather_announced = false
	intimidate_announced = false
	trace_announced = false
	download_announced = false
	anticipation_announced = false
	forewarn_announced = false
	slow_start_announced = false
	slow_start_finished = false
	frisk_announced = false
	mold_breaker_announced = false
	pressure_announced = false


## `BattleMon_Get`. Types, which the field changes, and full PP are the battle's to answer.
func read(param: int) -> Variant:
	if param >= FIRST_EFFECT_PARAM and param < FIRST_EFFECT_PARAM + EFFECT_PARAMS.size():
		return fx.get(EFFECT_PARAMS[param - FIRST_EFFECT_PARAM])
	if PARAMS.has(param):
		return get(PARAMS[param])
	for list: Array in LISTS:
		if param >= int(list[0]) and param <= int(list[1]):
			return (get(list[2]) as Array)[param - int(list[0]) + int(list[3])]
	return 0


func write(param: int, value: int) -> void: ## `BattleMon_Set`.
	if param >= FIRST_EFFECT_PARAM and param < FIRST_EFFECT_PARAM + EFFECT_PARAMS.size():
		fx.set(EFFECT_PARAMS[param - FIRST_EFFECT_PARAM], value)
		return
	if PARAMS.has(param):
		set(PARAMS[param], value)
		return
	for list: Array in LISTS:
		if param >= int(list[0]) and param <= int(list[1]):
			(get(list[2]) as Array)[param - int(list[0]) + int(list[3])] = value
