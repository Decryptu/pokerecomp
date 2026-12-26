class_name Gen4SuperContest
extends RefCounted
## A Super Contest from the registration to the prize (`src/contest/manager.c`, `logic.c`): who takes part, what each
## round was worth, who won and what they get. Contestant 0 is the player; the hall counts the four from the other end.

enum Kind { COOL, BEAUTY, CUTE, SMART, TOUGH }
enum Rank { NORMAL, GREAT, ULTRA, MASTER }
enum Mode { OFFICIAL, LINK, PRACTICE }
enum Competition { FULL = 2, PRACTICE_VISUAL, VISUAL, PRACTICE_DANCE, DANCE, PRACTICE_ACTING, ACTING }

const PRACTICES: Array[int] = [Competition.PRACTICE_VISUAL, Competition.PRACTICE_DANCE, Competition.PRACTICE_ACTING]
const ENTRANTS: int = 4
const PLAYER: int = 0
const HEAD_JUDGE: int = 1
const NO_PRIZE: int = 0xFFFF
const LEAST_MOVES: int = 2 ## To be let in.
const ATTIRES: Array[int] = [186, 187] ## `OBJ_EVENT_GFX_PLAYER_M_CONTEST`, the girl's after it.
const PLAIN_LOOKS: Array[int] = [0, 97] ## `OBJ_EVENT_GFX_PLAYER_M`, the girl's after it.
const TEXTS: Dictionary[StringName, int] = {&"diamond": 191, &"platinum": 204}
const COMMON_TEXTS: Dictionary[StringName, int] = {&"diamond": 203, &"platinum": 217}
const JUDGE_NAMES: Dictionary[StringName, int] = {&"diamond": 194, &"platinum": 207}
const TYPE_TEXT: int = 41
const RANK_TEXT: int = 46
const PRACTICE_TEXT: int = 50
const CONTEST_TEXT: int = 52
const EXIT_TEXT: int = 53

const RIBBON_DATA: int = 123 ## `MON_DATA_SUPER_COOL_RIBBON`; four for each kind.
const RIBBON: int = 33 ## `RIBBON_COOL`
const RIBBONS_PER_KIND: int = 4
const MASTER_FLAG: int = 0x968 ## `FLAG_CONTEST_MASTER_COOL`
const FIRST_PRIZE: int = 72 ## `ACCESSORY_PINK_BARRETTE`; the four rows of five are in the order of [constant PRIZE_PLACES].
const PRIZE_PLACES: Array[int] = [1, 2, 0, 4, 3]
const TAKEN_PART: Dictionary[StringName, int] = {&"diamond": 0x3F, &"platinum": 90} ## `RECORD_SUPER_CONTEST_PARTICIPATIONS`; then link ones.
const WINS: int = 2 ## From there on.
const RIBBONS_WON: int = 4
const WIN_SCORE: int = 13 ## `TRAINER_SCORE_EVENT_WIN_OFFICIAL_CONTEST`

const RELATED: Array = [[Kind.TOUGH, Kind.BEAUTY], [Kind.COOL, Kind.CUTE], [Kind.BEAUTY, Kind.SMART], [Kind.CUTE, Kind.TOUGH], [Kind.SMART, Kind.COOL]]
const SHEEN: int = 5
const FIRST_SCARF: int = 260 ## `ITEM_RED_SCARF`; one for each kind, in their order.
const THEME_MEMBER: int = 3 ## In `contest_data`, what each accessory is worth for the first theme.
const CONDITION_HEARTS: Array = [ ## By rank, the score each of the eight needs.
	[10, 20, 30, 40, 50, 60, 70, 80], [90, 110, 130, 150, 170, 190, 210, 230], [170, 200, 230, 260, 290, 320, 350, 380], [320, 360, 400, 440, 480, 520, 560, 600],
]
const DRESS_HEARTS: Array = [[3, 5, 8], [5, 10, 15], [7, 15, 23], [10, 20, 30]] ## The most that one, two and three hearts are given for.
const FLASHES: Array = [ ## How long until each flash of the cameras, one row for the even and one for the odd skills.
	[[20, 20], [15, 25]], [[10, 10, 30], [15, 15, 15]], [[10, 8, 20, 28], [15, 15, 8, 8]], [[8, 8, 8, 8, 30], [15, 15, 8, 8, 20]],
]

var data: GameData
var files: Gen4Files
var state: Gen4State
var family: StringName
var lines: PackedStringArray ## `TEXT_BANK_CONTEST_TEXT`
var random := Gen3Random.new() ## The contest draws from a seed of its own and gives the game's back.
var kind: Kind
var rank: Rank
var competition: Competition
var slot: int = 0
var theme: int = 0
var judges: Array[Dictionary] = []
var entrants: Array[Dictionary] = [] ## `{mon, trainer, gender, skill, fame, people, sprite, dress}`
var photos: Array[Gen4ContestPhoto] = []
var condition := PackedInt32Array([0, 0, 0, 0]) ## Each round's scores, by contestant.
var dress := PackedInt32Array([0, 0, 0, 0])
var dance := PackedInt32Array([0, 0, 0, 0])
var acting := PackedInt32Array([0, 0, 0, 0])
var places := PackedInt32Array([0, 0, 0, 0]) ## From 0, the winner's.


func _init(game_data: GameData, game_state: Gen4State) -> void:
	data = game_data
	files = game_data.gen4_files()
	state = game_state
	family = Gen4Layout.family(game_data.id)
	lines = data.gen4_text(TEXTS[family])


## `Contest_Init`. [param seconds] since midnight, [param how] `{rank, kind, competition, slot, postgame}`.
func open(how: Dictionary, seconds: int) -> void:
	random.value = seconds * (state.random.value + 10) & 0xFFFF
	kind = how["kind"]
	rank = how["rank"]
	competition = how["competition"]
	slot = how["slot"]
	theme = Gen4ContestRoster.draw_theme(rank, random)
	var roster := Gen4ContestRoster.new(data, random)
	judges = roster.judges(rank, kind)
	var mon: Dictionary = state.party[slot]
	entrants = [{
		"mon": mon.duplicate(true), "trainer": state.player_name, "gender": state.gender, "skill": 0, "fame": fame(mon, kind),
		"people": (PLAIN_LOOKS if practice() else ATTIRES)[clampi(state.gender, 0, 1)], "sprite": -1, "dress": PackedByteArray(),
	}]
	entrants.append_array(roster.opponents(rank, kind, competition, how["postgame"]))
	photos.clear()
	for index: int in ENTRANTS:
		var photo := Gen4ContestPhoto.new()
		photo.stand(data, entrants[index]["mon"], rank)
		photo.trainer = entrants[index]["trainer"]
		photo.gender = entrants[index]["gender"]
		if index != PLAYER and competition != Competition.PRACTICE_DANCE:
			photo.wear(roster.outfit(entrants[index]["dress"][theme]))
		photos.append(photo)


func practice() -> bool: ## `Contest_IsPracticeCompetition`
	return competition in PRACTICES


func single() -> bool:
	return competition != Competition.FULL


func mode() -> Mode:
	return Mode.PRACTICE if practice() else Mode.OFFICIAL


func order() -> Array[int]: ## Who performs first, second and so on in the first turn (`performanceOrder`).
	var out: Array[int] = [0, 1, 2, 3]
	if practice():
		out.reverse()
	elif not single():
		var looked: PackedInt32Array = Gen4ContestResults.points_of(looks())
		var danced: PackedInt32Array = Gen4ContestResults.points_of(dance)
		out.sort_custom(func(one: int, other: int) -> bool: return Vector2i(looked[one] + danced[one], -one) > Vector2i(looked[other] + danced[other], -other))
	return out


func nickname(entrant: int) -> String:
	return entrants[entrant]["mon"]["nickname"]


func judge_name(judge: int) -> String:
	return data.gen4_text(JUDGE_NAMES[family])[judges[judge]["name"]]


func rank_title() -> String: ## `Contest_GetContestRankTitleMessageID`
	return lines[PRACTICE_TEXT if practice() else RANK_TEXT + rank]


func kind_title() -> String: ## `Contest_GetFullContestTypeMessageID`
	return lines[CONTEST_TEXT if competition == Competition.PRACTICE_DANCE else TYPE_TEXT + kind]


static func fame(mon: Dictionary, of_kind: int) -> int: ## `CalcMonContestFame`: the ribbons of the kind held from the lowest rank up, and 1.
	var out: int = 1
	for step: int in RIBBONS_PER_KIND:
		if not Gen4SummaryRules.has_ribbon(mon, ribbon_data(step, of_kind)):
			break
		out += 1
	return out


static func ribbon_data(of_rank: int, of_kind: int) -> int: ## `CalcMonDataRibbon`
	return RIBBON_DATA + of_kind * RIBBONS_PER_KIND + of_rank


static func may_enter(mon: Dictionary, of_rank: int, of_kind: int) -> bool: ## `CheckContestEligibility`
	if bool(mon["egg"]) or int(mon["hp"]) == 0 or (mon["moves"] as Array).size() < LEAST_MOVES:
		return false
	return range(RIBBONS_PER_KIND).filter(func(won: int) -> bool: return Gen4SummaryRules.has_ribbon(mon, ribbon_data(won, of_kind))).size() >= of_rank


# --- Scores ----------------------------------------------------------------------------------------------------

func judge_looks() -> void: ## `ov17_0223F334`, `ov17_0223F374`
	var worth: PackedByteArray = files.member(&"contest_data", THEME_MEMBER + theme)
	for index: int in ENTRANTS:
		var mon: Dictionary = entrants[index]["mon"]
		condition[index] = condition_score(mon["contest"], kind, int(mon["item"]))
		dress[index] = 0
		for accessory: Dictionary in photos[index].worn:
			dress[index] += worth[int(accessory["id"])]


func looks() -> PackedInt32Array: ## The hearts of the visual round.
	var out := PackedInt32Array()
	for index: int in ENTRANTS:
		out.append(condition_hearts(condition[index], rank) + dress_hearts(dress[index], rank))
	return out


## The condition asked for, half of its two neighbours and of the sheen, and what a scarf adds.
static func condition_score(values: Array, of_kind: int, item: int) -> int:
	var near: Array = RELATED[of_kind]
	var out: int = int(values[of_kind]) + (int(values[near[0]]) + int(values[near[1]]) + int(values[SHEEN])) / 2
	var worn: int = item - FIRST_SCARF
	return out * (110 if worn == of_kind else 105 if worn in near else 100) / 100


static func condition_hearts(score: int, of_rank: int) -> int: ## `Contest_CalcConditionRating`
	return (CONDITION_HEARTS[of_rank] as Array).filter(func(least: int) -> bool: return score >= least).size()


static func dress_hearts(score: int, of_rank: int) -> int: ## `Contest_CalcDressUpRating`
	return 0 if score == 0 else 1 + (DRESS_HEARTS[of_rank] as Array).filter(func(most: int) -> bool: return score > most).size()


func close_single() -> void: ## `FieldTask_RunPracticeCompetition`: only the player's place counts.
	var scores: PackedInt32Array = acting
	if competition in [Competition.PRACTICE_VISUAL, Competition.VISUAL]:
		scores = looks()
	elif competition in [Competition.PRACTICE_DANCE, Competition.DANCE]:
		scores = dance
	places[PLAYER] = 0
	for index: int in range(1, ENTRANTS):
		places[PLAYER] += int(scores[PLAYER] < scores[index])


func close_full() -> Gen4ContestResults:
	var out := Gen4ContestResults.new([looks(), dance, acting], random)
	for place: int in ENTRANTS:
		places[out.order[place]] = place
	return out


func winner() -> int:
	return maxi(places.find(0), 0)


# --- What it brings --------------------------------------------------------------------------------------------

func ribbon_name() -> String: ## `Contest_SetRibbonName`
	return data.gen4_names(&"ribbon_names")[Gen4SummaryRules.ribbon(files, RIBBON + kind * RIBBONS_PER_KIND + rank)["name"]]


func has_ribbon() -> bool:
	return Gen4SummaryRules.has_ribbon(state.party[slot], ribbon_data(rank, kind))


func prize(fits: Callable) -> int: ## `Contest_CalcFirstTimeVictoryAccessoryReward`; [param fits] tells whether the Fashion Case takes an accessory.
	var accessory: int = FIRST_PRIZE + rank * PRIZE_PLACES.size() + PRIZE_PLACES[kind]
	return accessory if places[PLAYER] == 0 and fits.call(accessory) else NO_PRIZE


func skips_ceremony() -> bool: ## `Contest_GetAwardCeremonyConditions`
	return single() or winner() != PLAYER


func flashes(entrant: int) -> Array:
	return FLASHES[rank][int(entrants[entrant]["skill"]) & 1]


func close(location: int) -> void: ## `Contest_EndContest`
	if single():
		return
	var won: bool = places[PLAYER] == 0
	var first: int = TAKEN_PART[family]
	Gen4FieldRecords.add(state, first)
	if won:
		if rank == Rank.MASTER:
			state.set_flag(MASTER_FLAG + kind)
		if not has_ribbon():
			Gen4FieldRecords.add(state, first + RIBBONS_WON)
		_give_ribbon()
		Gen4TelevisionNews.decorated(state, data, state.party[slot], ribbon_data(rank, kind))
		Gen4FieldRecords.add(state, first + WINS)
		Gen4FieldRecords.score(state, family, WIN_SCORE)
	Gen4TelevisionNews.contest_over(state, data, state.party[slot], kind, rank, places[PLAYER] + 1)
	for index: int in range(1, ENTRANTS):
		Gen4PokedexRecords.meet(data, state, entrants[index]["mon"])
	if won:
		var kept: Array = state.extra.get_or_add("contest_photos", [])
		while kept.size() < Kind.size():
			kept.append({})
		kept[kind] = photos[PLAYER].to_dict()
		Gen4Mon.adjust_friendship(data, state.party[slot], Gen4Mon.Friendship.CONTEST_WIN, location, state.random)


func _give_ribbon() -> void:
	var worn: Dictionary = state.party[slot].get_or_add("ribbons", {})
	worn["contest"] = int(worn.get("contest", 0)) | 1 << (ribbon_data(rank, kind) - RIBBON_DATA)
