class_name Gen5Shoot
extends RefCounted
## One film of Pokéstar Studios while it is shot or shown (`pokewood_movie`, `Studio_*`): scenes, lines, choices, its end and the score.

enum Ending { FLOP, HIT, STRANGE }
enum Rule { ONE_A_TURN, ALL, TARGET_WITH_MOVE, TARGET, TARGET_ONLY, ALL_BUT_TARGET, LAST, LAST_WHOLE, BE_BEATEN }
enum Reply { NONE, GOOD, NEUTRAL, BAD }
enum Lost { TIME = -2, OWN = -3, ANY = -4, ALL = -5, OTHER = -6, TARGET = -7, SLOW = -8, MOVE = -9 }

const NOTHING: int = -1
const WON: int = 100 ## Turns that the scenes of the end have.
const LOST: int = 101
const TURN_LINES: int = 0xA8
const TURNS: int = 20
const SCENES: int = 0xF8
const SCENE: int = 120
const MOST_SCENES: int = 12
const LINES: int = 12
const STEPS: int = 10
const STAGES: int = 52
const CHOICES: int = 72
const CHOICE: int = 12
const FIELDS: int = 0x30
const STRANGE_POINTS: int = 60
const REACTIONS: Array[Vector2i] = [Vector2i(2, 5), Vector2i(3, 6), Vector2i(4, 6), Vector2i(4, 5),
	Vector2i(3, 6)] ## Of [Gen5Audience] to a choice that earns or costs points.
const FAME_LEVELS: Array[int] = [100, 150, 200, 250]
const FAME_POINTS: Array[int] = [0, 1, 5, 10, 15]
const BEST: int = 9999
const WORST: int = -9998
const FIRST_SCRIPT: int = 181 ## Text banks of the sequels: each film's for a girl, then for a boy.
const DIRECTORS: Array[int] = [311, 312, 310, 309, 308]
const GROUPS: Array[int] = [0, 0, 0, 1, 2] ## A director's lines, by how famous the player is.
const GROUP: int = 15
const LATE: int = 9

var number: int
var audience: int
var turn: int = 0 ## Of the player: counted once they may choose.
var ending: Ending = Ending.FLOP
var score: int = 0
var picks: Dictionary = {} ## The choice made in each scene.
var first_move: int = 0 ## The last one that the player chose.
var fainted: int = 0 ## The last species that did.

var _files: Gen4Files
var _data: PackedByteArray
var _picked: int = 0 ## One more than the last choice.
var _played: Dictionary[int, bool] = {}
var _points: int = 0
var _reply: Reply = Reply.NONE


func _init(files: Gen4Files, film: int, people: int) -> void:
	number = film
	audience = people
	_files = files
	_data = files.member(&"pokewood_movie", film)


func _at(offset: int) -> int:
	return _data.decode_s16(offset)


func multiplier() -> int:
	return _at(4)


func cast_size() -> int:
	return _at(6)


func director() -> int:
	return _at(8)


func turn_limit() -> int:
	return _at(0xA)


func good_turns() -> int:
	return _at(0xC)


func trainer_class(girl: bool, shown: bool) -> int: ## Of whoever plays against the player.
	return _at(0x18 + int(girl) * 4 + int(shown) * 2)


func own_class(girl: bool) -> int: ## In the finished film.
	return _at(0x22) + int(girl)


func star_level() -> int: ## Up to this level the credits have the other actor first.
	return _at(0x2E)


func field() -> int: ## The battle's place in the finished film.
	return _at(0x24)


func song(of_ending: int = NOTHING) -> int: ## The film's, or an ending's.
	return _at(0x26 if of_ending < 0 else [0x2A, 0x28, 0x2C][of_ending])


func field_at(of_turn: int) -> int: ## Where the finished film goes on from a turn, or nothing.
	for row: int in 3:
		if _at(FIELDS + row * 4) == of_turn:
			return _at(FIELDS + row * 4 + 2)
	return NOTHING


func script(girl: bool) -> int:
	return FIRST_SCRIPT + number * 2 + int(not girl)


func enters(fame: int) -> bool: ## The player's Pokémon, at the start and for each that follows; whether it is known.
	var known: int = FAME_LEVELS.filter(func(least: int) -> bool: return fame >= least).size()
	_points += FAME_POINTS[known]
	return known > 0


func _scene_at(scene: int, offset: int) -> int:
	return _at(SCENES + scene * SCENE + offset)


func find(of_turn: int, outcome: int = 0) -> int: ## Of a turn or, with [param outcome], of an end; or nothing.
	var found: int = _last_of(func(scene: int) -> bool: return of_turn == _scene_at(scene, 0) and _follows(scene))
	if of_turn == LOST:
		var told: int = _last_of(func(scene: int) -> bool: return outcome == _scene_at(scene, 4))
		found = told if told >= 0 else found
	for cause: int in [0, 1]:
		var told: int = [fainted, first_move][cause]
		var one: int = _last_of(func(scene: int) -> bool: return _scene_at(scene, 4) == cause and _scene_at(scene, 6) == told and not _played.has(scene))
		found = one if found < 0 else found
	return found


func _last_of(fits: Callable) -> int:
	return range(MOST_SCENES).reduce(func(found: int, scene: int) -> int: return scene if fits.call(scene) else found, NOTHING)


func _follows(scene: int) -> bool: ## The choice made before, when it needs one.
	var needs: int = _scene_at(scene, 2)
	return needs == _picked or needs == NOTHING and _scene_at(scene, 4) == NOTHING


func has_choice(scene: int) -> bool: ## Only such a scene stops a battle that is being shot.
	return scene >= 0 and _scene_at(scene, CHOICES) != NOTHING


func steps(scene: int) -> Array[Vector3i]: ## `[line of the foe's, line of the player's, how they stand]` for each step, any of them nothing.
	var out: Array[Vector3i] = []
	for step: int in STEPS:
		var said := Vector3i(_scene_at(scene, LINES + step * 2), _scene_at(scene, LINES + (STEPS + step) * 2), _scene_at(scene, STAGES + step * 2))
		if said.x == NOTHING and said.y == NOTHING:
			break
		out.append(said)
	return out


func choices(scene: int) -> Array[int]: ## Lines.
	var out: Array[int] = []
	for which: int in 4:
		if _scene_at(scene, CHOICES + which * CHOICE) != NOTHING:
			out.append(_scene_at(scene, CHOICES + which * CHOICE))
	return out


func choose(scene: int, which: int) -> Dictionary: ## `{lines: [the player's, the answer], move: the foe's next or nothing, field}`
	var row: int = CHOICES + which * CHOICE
	picks[str(scene)] = which
	if _scene_at(scene, 0) != NOTHING or _scene_at(scene, 2) != NOTHING or _scene_at(scene, 4) & 0xFFFF > 1:
		_picked = which + 1
	var earned: int = _scene_at(scene, row + 8)
	_points += earned
	_reply = Reply.NEUTRAL if earned == 0 else Reply.GOOD if earned > 0 else Reply.BAD
	return {"lines": [_scene_at(scene, row), _scene_at(scene, row + 2)], "move": _scene_at(scene, row + 4), "field": _scene_at(scene, row + 6)}


func reaction(scene: int, which: int) -> int: ## Of the audience, as [enum Gen5Audience.Act] goes on.
	var earned: int = _scene_at(scene, CHOICES + which * CHOICE + 8)
	var both: Vector2i = REACTIONS[_scene_at(scene, 8)]
	return both.x if earned > 0 else both.y if earned < 0 else 0


func earns(scene: int) -> int: ## By itself, at the end.
	return _scene_at(scene, 10)


func cut_in(scene: int, how: Ending) -> int: ## What a finished film shows instead of it: a member of `pokewood_cutin_script`, or nothing.
	var rows: PackedInt32Array = Gen5Tables.of(_files, &"film_cut_ins").to_int32_array()
	for index: int in rows.size():
		if rows[index] & 0xFFF == _at(0) and rows[index] >> 12 & 0x3FF == scene and [how == Ending.HIT, true, how != Ending.HIT][rows[index] >> 22]:
			return index
	return NOTHING


func said(scene: int, by: int) -> Array: ## The lines of the foe's or the player's, all of them.
	return range(STEPS).map(func(step: int) -> int: return _scene_at(scene, LINES + (by * STEPS + step) * 2))


func leave(scene: int) -> void: ## Once it was played, or with nothing on a turn that has none.
	if scene >= 0:
		_played[scene] = true
	first_move = 0
	fainted = 0


func turn_lines() -> Vector2i: ## What both say at the end of a turn of the finished film.
	if turn < 1 or turn > TURNS:
		return Vector2i(NOTHING, NOTHING)
	return Vector2i(_at(TURN_LINES + (turn - 1) * 2), _at(TURN_LINES + (TURNS + turn - 1) * 2))


func direction(fame: int, random: Callable) -> int: ## Which line of the bank [constant DIRECTORS] has for this film the director says before a turn.
	var group: int = GROUPS[fame] * GROUP
	if _reply != Reply.NONE:
		var said: int = group + 5 + _reply
		_reply = Reply.NONE
		return said
	if turn > good_turns():
		return group + LATE
	return group + (13 + int(random.call(2)) if turn == 0 else int(random.call(6)))


func last_direction(fame: int, scene: int) -> int:
	var earned: int = earns(scene)
	return GROUPS[fame] * GROUP + (12 if earned > STRANGE_POINTS else 10 if earned >= 0 else 11)


## After a turn: 1 at the end of the script, one of [enum Lost] when it cannot be followed any more, else 0. [param foes]: species and whether it fainted.
func verdict(turns: int, foes: Array[Vector2i], own_down: bool, shown: bool = false) -> int:
	var target: int = _at(0x14 if shown else 0x12)
	var down: Array[Vector2i] = foes.filter(func(foe: Vector2i) -> bool: return foe.y != 0)
	var fell: Dictionary = {"count": down.size(), "up": foes.size() - down.size(), "own": own_down, "turns": turns}
	fell["target"] = down.any(func(foe: Vector2i) -> bool: return foe.x == target)
	fell["other"] = down.any(func(foe: Vector2i) -> bool: return foe.x != target)
	var won: bool = _has_won(fell)
	var lost: Array[int] = _losses(fell, won)
	if turns >= turn_limit() and not won:
		lost.append(Lost.TIME)
	return lost.reduce(func(last: int, one: int) -> int: return one if one != 0 else last, int(won))


func _has_won(fell: Dictionary) -> bool:
	match _at(0x10):
		Rule.TARGET_WITH_MOVE:
			return fell.target and first_move == _at(0x16)
		Rule.TARGET_ONLY, Rule.TARGET:
			return fell.target
		Rule.ONE_A_TURN:
			return fell.up == 0 and fell.count >= turn_limit()
		Rule.ALL:
			return fell.up == 0
		Rule.ALL_BUT_TARGET:
			return not fell.target and fell.up == 1
		Rule.LAST, Rule.LAST_WHOLE:
			return fell.turns >= turn_limit()
		Rule.BE_BEATEN:
			return fell.own
	return false


func _losses(fell: Dictionary, won: bool) -> Array[int]: ## 0 for what did not happen; the last one counts.
	var own: int = Lost.OWN if fell.own else 0
	var all: int = Lost.ALL if fell.up == 0 else 0
	match _at(0x10):
		Rule.TARGET_WITH_MOVE:
			return [0 if won else Lost.MOVE if fell.target else Lost.OTHER if fell.other else own]
		Rule.TARGET_ONLY:
			return [Lost.OTHER if fell.other else 0, own]
		Rule.ONE_A_TURN:
			return [Lost.SLOW if fell.turns > fell.count or fell.own or fell.up == 0 and not won else 0, own]
		Rule.ALL_BUT_TARGET:
			return [Lost.TARGET if fell.target else 0, own]
		Rule.LAST:
			return [own, all]
		Rule.LAST_WHOLE:
			return [own, Lost.ANY if fell.count > 0 else 0]
		Rule.BE_BEATEN:
			return [all]
	return [own]


func finish(outcome: int) -> int: ## Counts everything, with the last [method verdict]; the scene of the end.
	var scene: int = find(WON if outcome > 0 else LOST, absi(mini(outcome, 0)))
	var earned: int = earns(scene) if scene >= 0 else 0
	ending = Ending.HIT if scene == _at(0xE) else Ending.STRANGE if earned >= STRANGE_POINTS else Ending.FLOP
	var total: int = _points + earned + maxi(5 - absi(good_turns() - turn), 0)
	score = clampi((total if total != 0 else 1) * multiplier() * audience, WORST, BEST)
	return scene


func told() -> Dictionary: ## What the battle answers as `film`.
	return {"ending": ending, "score": score, "picks": picks}
