class_name Gen3Contestant
extends RefCounted # `struct ContestPokemon` and `struct ContestantStatus`: one of a contest's four, what it came with and how it is doing.

enum Mood { SAME, GAINED, LOST } # `CONDITION_*`.

const NOBODY: int = 0xFF
const SILENT: int = 0xFF # `CONTEST_STRING_NONE`.
const SHEEN: int = 5

var species: int = 0 # A national number.
var form: int = 0
var nickname: String = ""
var trainer: String = ""
var graphics: int = 0 # The object event that stands in for it in the hall.
var scripts: int = 0 # `aiFlags`.
var moves: Array[int] = [0, 0, 0, 0]
var traits: Array[int] = [0, 0, 0, 0, 0, 0] # Cool, beauty, cute, smart, tough and sheen.
var personality: int = 0
var ot_id: int = 0

var first_points: int = 0
var second_points: int = 0
var points: int = 0
var place: int = 0 # `gContestFinalStandings`.

var turn: int = 0
var total: int = 0
var ranking: int = 0
var move: int = 0
var last_move: int = 0
var used: Array[int] = [] # Its move in each round so far.
var repeats: int = 0
var repeated: bool = false
var repeated_last: bool = false
var repeat_jam: int = 0
var base_appeal: int = 0
var appeal: int = 0
var jam: int = 0
var condition: int = 0
var mood: Mood = Mood.SAME
var tripled: bool = false # `appealTripleCondition`.
var jam_safety: int = 0
var jam_reduction: int = 0
var immune: bool = false
var resistant: bool = false
var wary: bool = false # `moreEasilyStartled`.
var nervous: bool = false
var unnerved: bool = false
var watched: bool = false # `hasJudgesAttention`.
var unwatched: bool = false # `judgesAttentionWasRemoved`.
var combo_move: bool = false
var combo_done: bool = false
var combo_ever: bool = false
var combo_bonus: int = 0
var excites: bool = false # `overrideCategoryExcitementMod`.
var skipping: bool = false # `turnSkipped`, which sits the next round out.
var skipped: int = 0
var exploded: bool = false
var finished: bool = false # `noMoreTurns`.
var next_turn: int = NOBODY
var turn_sign: int = 0 # `turnOrderMod`: 1 for a place it won, 2 for one it was dealt.
var turn_judged: int = 0 # `turnOrderModAction`.
var says: int = SILENT
var adds: int = SILENT
var attention: int = 0 # `attentionLevel`.
var target: int = 0 # Whom Transform and Role Play look at.


func row() -> Dictionary: # As the pictures take a Pokémon.
	return {"species": species, "personality": personality, "ot_id": ot_id, "hp": 1, "nickname": nickname}


func out() -> bool: # `Contest_IsMonsTurnDisabled`.
	return skipped != 0 or finished


func combines() -> bool: # `IsContestantAllowedToCombo`.
	return not repeated and not nervous


func unnerve() -> void: # `MakeContestantNervous`.
	nervous = true
	move = 0


func rest() -> void: # `SetContestantStatusesForNextRound`.
	appeal = 0
	base_appeal = 0
	jam = 0
	jam_safety = 0
	jam_reduction = 0
	immune = false
	resistant = false
	wary = false
	nervous = false
	says = SILENT
	adds = SILENT
	mood = Mood.SAME
	tripled = false
	excites = false
	repeated_last = repeated
	repeated = false
	turn_judged = 0
	skipped = 1 if skipping else maxi(skipped - 1, 0)
	skipping = false
	finished = finished or exploded
	exploded = false
	last_move = move
	used.append(move)
	move = 0
