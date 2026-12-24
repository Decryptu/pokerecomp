class_name Gen3Battler
extends RefCounted # One battler: `struct BattlePokemon`, its `DisableStruct`, `ProtectStruct` and `SpecialStatus`, and its slot of every per-battler array.

const STAT_COUNT: int = 8
const DEFAULT_STAGE: int = 6
const NO_BATTLER: int = 0xFF
const NO_PARTY_SLOT: int = 6
const NO_ACTION: int = 0xFF


class Disable: # `struct DisableStruct`: cleared as one when a battler enters or faints.
	extends RefCounted
	var transformed_personality: int = 0
	var disabled_move: int = 0
	var encored_move: int = 0
	var encored_slot: int = 0
	var protect_uses: int = 0
	var stockpile: int = 0
	var substitute_hp: int = 0
	var disable_timer: int = 0
	var encore_timer: int = 0
	var perish_timer: int = 0
	var fury_cutter: int = 0
	var rollout_timer: int = 0
	var rollout_start: int = 0
	var charge_timer: int = 0
	var taunt_timer: int = 0
	var preventing_escape: int = 0
	var sure_hit: int = 0
	var first_turn: int = 0
	var truant: int = 0
	var truant_switch_in: int = 0
	var recharge_timer: int = 0
	var mimicked: int = 0


class Protect: # `struct ProtectStruct`: cleared at the end of every turn.
	extends RefCounted
	var protected: bool = false
	var endured: bool = false
	var no_valid_moves: bool = false
	var incapable: bool = false # `palaceUnableToUseMove`, and the script that says why.
	var refusal: String = ""
	var helping_hand: bool = false
	var bounce_move: bool = false
	var steal_move: bool = false
	var paralysed: bool = false
	var confusion_damage: bool = false
	var target_not_affected: bool = false
	var charging_turn: bool = false
	var flee_type: int = 0
	var used_imprisoned: bool = false
	var love_immobile: bool = false
	var used_disabled: bool = false
	var used_taunted: bool = false
	var flinched: bool = false
	var not_first_strike: bool = false
	var physical_damage: int = 0
	var special_damage: int = 0
	var physical_battler: int = 0
	var special_battler: int = 0


class Special: # `struct SpecialStatus`: cleared at the end of every action.
	extends RefCounted
	var stat_lowered: bool = false
	var lightning_rod: bool = false
	var restored_sprite: bool = false
	var intimidate: bool = false
	var trace: bool = false
	var no_pressure: bool = false
	var has_replacement: bool = false
	var focus_banded: bool = false
	var shell_bell_damage: int = 0
	var physical_damage: int = 0
	var special_damage: int = 0
	var physical_battler: int = 0
	var special_battler: int = 0


var index: int = 0
var party_index: int = 0

var species: int = 0
var level: int = 0
var hp: int = 0
var stats: Array[int] = [0, 0, 0, 0, 0, 0] # In Gen3Mon's order, so 0 is the maximum HP.
var stages: Array[int] = [6, 6, 6, 6, 6, 6, 6, 6]
var moves: Array[int] = [0, 0, 0, 0]
var pp: Array[int] = [0, 0, 0, 0]
var pp_ups: Array[int] = [0, 0, 0, 0]
var ivs: Array[int] = [0, 0, 0, 0, 0, 0]
var types: Array[int] = [0, 0]
var ability: int = 0
var item: int = 0
var status1: int = 0
var status2: int = 0
var status3: int = 0
var friendship: int = 0
var experience: int = 0
var personality: int = 0
var ot_id: int = 0
var ot_name: String = ""
var nickname: String = ""

var disable := Disable.new()
var protect := Protect.new()
var special := Special.new()

var last_move: int = 0
var last_landed_move: int = 0
var last_hit_type: int = 0
var last_resulting_move: int = 0
var last_printed_move: int = 0
var last_hit_by: int = NO_BATTLER
var locked_move: int = 0
var last_taken_move: int = 0
var last_taken_from: Array[int] = [0, 0, 0, 0]
var bide_damage: int = 0
var bide_target: int = 0
var flash_fire: bool = false
var roused: bool = false # Its bit of `palaceFlags`: half its HP is gone.

var chosen_action: int = NO_ACTION
var chosen_move: int = 0
var chosen_slot: int = 0
var move_target: int = 0
var action_state: int = 0
var selection_script: int = -1
var selection_done: bool = false
var state_after_script: int = 0
var switch_into: int = NO_PARTY_SLOT
var switch_answer: int = NO_PARTY_SLOT # `gBattleBufferB[battler][1]`: what the last party screen returned.
var ai_switch_into: int = NO_PARTY_SLOT
var chosen_item: int = 0
var ai_item_type: int = 0
var ai_item_flags: int = 0
var preventing_switch: int = 0

var choice_move: int = 0
var changed_item: int = 0
var used_item: int = 0
var wrapped_move: int = 0
var wrapped_by: int = 0
var future_counter: int = 0
var future_attacker: int = 0
var future_damage: int = 0
var future_move: int = 0
var wish_counter: int = 0
var wish_party_index: int = 0

var transformed_species: int = 0
var known_moves: Array[int] = [0, 0, 0, 0, 0, 0, 0, 0]
var known_ability: int = 0
var known_item: int = 0


static func create(at: int) -> Gen3Battler:
	var out := Gen3Battler.new()
	out.index = at
	return out


func reset_stages() -> void:
	for stat: int in STAT_COUNT:
		stages[stat] = DEFAULT_STAGE


func forget_history() -> void:
	last_move = 0
	last_landed_move = 0
	last_hit_type = 0
	last_resulting_move = 0
	last_printed_move = 0
	last_hit_by = NO_BATTLER


func has_type(type: int) -> bool:
	return types[0] == type or types[1] == type


func can_battle() -> bool:
	return hp != 0


func side() -> int:
	return index & 1


func partner() -> int:
	return index ^ 2


func opposite() -> int:
	return index ^ 1


func max_hp() -> int:
	return stats[0]


func set_type(type: int) -> void:
	types[0] = type
	types[1] = type


func slot_of(move: int) -> int:
	for slot: int in 4:
		if moves[slot] == move:
			return slot
	return 4
