class_name Gen3ArenaJudge
extends RefCounted # battle_arena.c during a battle: what the Battle Arena's referee counts over three turns, and whom they find the better.

enum Verdict { WON = 2, LOST, TIE } # `ARENA_RESULT_*`, by the player's side.

const LAST_TURN: int = 2
const SPARED: Array[int] = [119, 195, 196, 197, 199, 200, 201, 202, 203, 204, 206, 305, 306, 309, 311, 327, 346, 347, 350] # `BattleArena_DeductSkillPoints`: the messages of an ability or an item that undid a move.

var turn: int = 0
var mind: Array[int] = [0, 0]
var skill: Array[int] = [0, 0]
var start_hp: Array[int] = [1, 1]
var lost: Array[Dictionary] = [] # The party rows judged beaten, which keep their HP.
var already_ailing: Array[bool] = [false, false] # `alreadyStatusedMoveAttempt`.


func open(first_hp: int, second_hp: int) -> void: # `BattleArena_InitPoints`.
	mind = [0, 0]
	skill = [0, 0]
	start_hp = [maxi(first_hp, 1), maxi(second_hp, 1)]


func has_lost(row: Dictionary) -> bool:
	return lost.any(func(beaten: Dictionary) -> bool: return is_same(beaten, row))


func count_try(battler: int, rating: int) -> void:
	mind[battler] += rating


func count_words(battler: int, message: int) -> void:
	if message in SPARED:
		skill[battler] -= 3


func count_move(battler: int, move_result: int, met_protection: bool, protected: bool) -> void: # `BattleArena_AddSkillPoints`.
	if already_ailing[battler]:
		already_ailing[battler] = false
		skill[battler] -= 2
	elif move_result & Gen3BattleIds.MOVE_RESULT_NO_EFFECT != 0:
		skill[battler] -= 0 if move_result & Gen3BattleIds.MOVE_RESULT_MISSED != 0 and met_protection else 2
	elif move_result & Gen3BattleIds.MOVE_RESULT_SUPER_EFFECTIVE != 0:
		skill[battler] += 1 if move_result & Gen3BattleIds.MOVE_RESULT_NOT_VERY_EFFECTIVE != 0 else 2
	elif move_result & Gen3BattleIds.MOVE_RESULT_NOT_VERY_EFFECTIVE != 0:
		skill[battler] -= 1
	elif not protected:
		skill[battler] += 1


func scores(first_hp: int, second_hp: int) -> Array[Array]: # What each side scores for mind, skill and body: 2 for the better, 1 each for equals.
	var body: Array[int] = [first_hp * 100 / start_hp[0], second_hp * 100 / start_hp[1]]
	var out: Array[Array] = []
	for points: Array[int] in [mind, skill, body]:
		var better: int = signi(points[0] - points[1])
		out.append([1 + better, 1 - better])
	return out


static func verdict(first: int, second: int) -> int:
	return Verdict.TIE if first == second else Verdict.WON if first > second else Verdict.LOST
