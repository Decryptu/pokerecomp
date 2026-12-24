extends Gen3BattleTest

const PROTECT: int = 5
const GROWL: int = 6
const HARDY: int = 0 # A personality is its nature below 25.
const BOLD: int = 5


class Rolls:
	extends Dice

	var next_ones: Array[int] = []

	func next() -> int:
		return next_ones.pop_front() if not next_ones.is_empty() else super()


class HallCartridge:
	extends Cartridge

	func move(number: int) -> Dictionary:
		return super(number).merged({PROTECT: {"power": 0, "target": Gen3BattleIds.MOVE_TARGET_USER}, GROWL: {"power": 0, "target": Gen3BattleIds.MOVE_TARGET_BOTH}}.get(number, {}), true)


func _hall_cartridge(more: Array) -> Cartridge:
	var out: Cartridge = _cartridge(more)
	var hall := HallCartridge.new()
	hall.id = out.id
	hall.generation = out.generation
	hall.runs = out.runs
	var styles := PackedByteArray()
	var ratings := PackedByteArray()
	ratings.resize(355)
	ratings[TACKLE] = 1
	ratings.encode_s8(PROTECT, -1)
	for nature: int in 25:
		styles.append_array([0, 100, 100, 0] if nature == BOLD else [100, 0, 0, 0])
	var moods := PackedByteArray()
	moods.resize(25)
	moods[BOLD] = 2
	hall.runs.merge({"palace_styles": styles, "palace_prey": moods, "palace_moods": moods, "mind_ratings": ratings, "text_cannot_switch_out": Gen3Text.encode("NO")})
	return hall


func _hall(flags: int, player: Array, enemy: Array, scripts: Dictionary = {}) -> Gen3Battle:
	var data: Cartridge = _hall_cartridge([])
	for name: String in scripts:
		_place(data.runs["scripts"], _named(name), scripts[name])
	return Gen3Battle.new(data, {"kind": "trainer", "flags": Gen3BattleState.Type.TRAINER | flags, "player": player, "enemy": enemy, "random": Rolls.new(), "player_name": "ASH", "ot_id": 0, "badges": 0})


func _open(battle: Gen3Battle) -> Gen3Battle:
	battle.advance()
	return battle


func _spent(battle: Gen3Battle) -> Array: # The PP the player's Pokémon has used, by move.
	return battle.mons[0].pp.slice(0, 2).map(func(left: int) -> int: return 10 - left)


func _turn(battle: Gen3Battle) -> Array[Dictionary]:
	battle.answer({"action": "fight"})
	return battle.advance()


func test_in_the_palace_a_pokemon_picks_its_own_move_by_its_nature() -> void:
	var attacker: Gen3Battle = _open(_hall(Gen3BattleState.Type.PALACE, [_mon({"personality": HARDY, "moves": [PROTECT, TACKLE, 0, 0], "pp": [10, 10, 0, 0]})], [_foe()]))
	_turn(attacker)
	assert_eq(_spent(attacker), [0, 1])
	assert_eq(attacker.request["kind"], "action", "it was never asked for a move")
	var defender: Gen3Battle = _open(_hall(Gen3BattleState.Type.PALACE, [_mon({"personality": BOLD, "moves": [PROTECT, TACKLE, 0, 0], "pp": [10, 10, 0, 0]})], [_foe()]))
	_turn(defender)
	assert_eq(_spent(defender), [1, 0])


func test_in_the_palace_half_the_hp_gone_changes_its_ways() -> void:
	var player: Array = [_mon({"personality": BOLD, "hp": 60, "moves": [PROTECT, TACKLE, 0, 0], "pp": [10, 10, 0, 0]})]
	var battle: Gen3Battle = _open(_hall(Gen3BattleState.Type.PALACE, player, [_foe()], {"PalacePrintFlavorText": [["various", 0, 8], ["end2"]]}))
	_turn(battle)
	assert_eq([_spent(battle), battle.mons[0].hp < 50, battle.mons[0].roused], [[1, 0], true, true])
	assert_eq(battle.communication[Gen3BattleState.CHOOSER], 2, "its nature says how it shows")
	_turn(battle)
	assert_eq(_spent(battle), [1, 1])


func test_in_the_palace_a_pokemon_without_the_move_it_wants_does_nothing_half_the_time() -> void:
	for roll: int in [49, 50]:
		var battle: Gen3Battle = _open(_hall(Gen3BattleState.Type.PALACE, [_mon({"personality": HARDY, "moves": [PROTECT, 0, 0, 0], "pp": [10, 0, 0, 0]})], [_foe()]))
		(battle.random as Rolls).next_ones = [1, 0, roll]
		_turn(battle)
		assert_eq(_spent(battle)[0], 1 if roll < 50 else 0, "a roll of %d" % roll)


func test_the_arena_judges_the_third_turn_by_mind_skill_and_body() -> void:
	var judge := Gen3ArenaJudge.new()
	judge.open(100, 200)
	judge.count_try(0, 1)
	judge.count_move(0, Gen3BattleIds.MOVE_RESULT_SUPER_EFFECTIVE, false, false)
	judge.count_move(1, Gen3BattleIds.MOVE_RESULT_NOT_VERY_EFFECTIVE, false, false)
	assert_eq(judge.scores(50, 100), [[2, 0], [2, 0], [1, 1]])
	assert_eq(Gen3ArenaJudge.verdict(5, 1), Gen3ArenaJudge.Verdict.WON)
	judge.count_words(0, Gen3ArenaJudge.SPARED[0])
	assert_eq(judge.scores(50, 100)[1], [1, 1], "an ability that saved the foe costs 3")
	judge.count_move(0, Gen3BattleIds.MOVE_RESULT_MISSED, true, false)
	assert_eq(judge.scores(50, 100)[1], [1, 1], "a foe's Protect costs nothing")
	judge.count_move(0, Gen3BattleIds.MOVE_RESULT_MISSED, false, false)
	assert_eq(judge.scores(50, 100)[1], [0, 2])


func test_a_pokemon_judged_beaten_keeps_its_hp_and_the_next_in_order_comes() -> void:
	var foes: Array = [_foe({"hp": 1000, "stats": [1000, 100, 100, 100, 100, 100]}), _foe({"nickname": "B"}), _foe({"nickname": "C"})]
	var battle: Gen3Battle = _hall(Gen3BattleState.Type.ARENA, [_mon({"hp": 1000, "stats": [1000, 100, 100, 100, 100, 100]}), _mon()], foes, {"ArenaDoJudgment": [["various", 1, 10], ["end2"]],
		"HandleFaintedMon": [["checkteamslost", 0], ["openpartyscreen", Gen3BattleIds.BS_FAINTED, 0], ["switchhandleorder", Gen3BattleIds.BS_FAINTED, 2], ["getswitchedmondata", Gen3BattleIds.BS_FAINTED], ["switchindataupdate", Gen3BattleIds.BS_FAINTED],
		["switchinanim", Gen3BattleIds.BS_FAINTED, 0], ["switchineffects", Gen3BattleIds.BS_FAINTED], ["end2"]]})
	battle.advance()
	for turn: int in 3:
		assert_eq(battle.mons[1].party_index, 0, "turn %d" % turn)
		_fight(battle, 0)
	assert_eq(battle.mons[1].party_index, 1)
	assert_gt(int(battle.parties[1][0]["hp"]), 0)
	assert_eq(battle.arena.turn, 0, "three turns begin again")
	battle.answer({"action": "pokemon"})
	battle.advance()
	assert_true(battle.request.get("blocked", {}).has(1), "nobody leaves the ring")
