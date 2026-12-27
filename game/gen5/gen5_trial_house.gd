class_name Gen5TrialHouse
extends Gen5Hall
## The Battle Test of the Battle Institute (`trial_house.c`): five battles in a row, judged by how they were fought, which
## makes points and a rank. The last test stays in `state.extra.trial_house`; the records keep the best.

const BATTLES: int = 5
const TIERS: Array[Array] = [[50, 20], [110, 50], [160, 20], [240, 30], [270, 30]] ## The first trainer of each battle and how many may come.
const WEIGHTS: Dictionary[String, int] = {
	"won": 1000, "foes_fainted": 80, "switches": 5, "super_effective": 1, "foe_no_effect": 5, "foe_not_very_effective": 2, "moves_used": 15, "health": 1,
	"turns": -10, "no_effect": -10, "not_very_effective": -2, "own_fainted": -80,
}
const START: int = -BATTLES * 100 ## What five battles without a scratch make up for.
const MOST: int = 9999
const RANK_STEP: int = 1000
const BEST_RANK: int = 6
const RANK_RECORD: int = 123
const POINTS_RECORD: int = 124

var doubles: bool = false
var own: Array = [] ## Who takes the test.
var trainer: Dictionary = {}
var tally: Dictionary = {}


func _init(data: GameData, state: Gen4State) -> void:
	super(data, state, "trial_house")


static func score(counted: Dictionary) -> int:
	var out: int = START
	for key: String in WEIGHTS:
		out += WEIGHTS[key] * int(counted.get(key, 0))
	return clampi(out, 0, MOST)


static func rank_of(points: int) -> int:
	return mini(points / RANK_STEP, BEST_RANK)


func size() -> int:
	return 4 if doubles else 3


func begin(two: bool) -> void:
	doubles = two
	tally = {}
	own = []


func call_in(round_number: int) -> Dictionary: ## The opponent of that battle, from 0.
	var tier: Array = TIERS[round_number] if round_number < TIERS.size() else TIERS[0]
	trainer = foe(int(tier[0]) + (_state as Gen5State).random.below(int(tier[1])), size())
	return trainer


func setup() -> Dictionary:
	var team: Array = own.map(func(mon: Dictionary) -> Dictionary: return leveled(mon))
	return battle(team, [trainer], int(doubles)).merged({"tally": true})


func count(results: Dictionary) -> void: ## What the battle's answer says about how it was fought.
	var seen: Dictionary = results.get("tally", {})
	for key: String in WEIGHTS:
		tally[key] = int(tally.get(key, 0)) + int(seen.get(key, 0))
	tally["won"] = int(tally["won"]) + int(int(results.get("result", 0)) == Gen5FieldBattles.Result.VICTORY)


func judge() -> Dictionary: ## `{points, rank}`, kept.
	var points: int = score(tally)
	memory["last"] = {"doubles": doubles, "points": points, "team": own.map(func(mon: Dictionary) -> Dictionary:
		return {"species": mon["species"], "form": mon["form"], "personality": mon["personality"]})}
	Gen5Counts.raise(family, _state, RANK_RECORD, rank_of(points))
	Gen5Counts.raise(family, _state, POINTS_RECORD, points)
	return {"points": points, "rank": rank_of(points)}


func best_rank() -> int:
	return Gen5Counts.of(_state, RANK_RECORD)
