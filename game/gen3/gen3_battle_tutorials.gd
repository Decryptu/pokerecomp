class_name Gen3BattleTutorials
extends Gen3BattleActions # The battles somebody else plays or talks over: Wally's, the old man's, Oak's in FireRed's first battle and the Poké Dude's.

const WALLY_TURNS: Array[int] = [B_ACTION_USE_MOVE, B_ACTION_USE_MOVE, B_ACTION_WALLY_THROW, B_ACTION_USE_ITEM]
const SAID_DAMAGE: int = 1 # `FIRST_BATTLE_MSG_FLAG_*`.
const SAID_LOWERING: int = 2
const SAID_HP: int = 4
const OAK_REMARKS: Dictionary = {STRINGID_PLAYERGOTMONEY: "oak_won", STRINGID_TRAINER1WINTEXT: "oak_lost", STRINGID_DONTLEAVEBIRCH: "oak_no_running"}
const DUDE_ACTIONS: Array = [ # `sInputScripts_ChooseAction`, by script and turn: his action; the opponent always fights.
	[B_ACTION_USE_MOVE], [B_ACTION_USE_MOVE, B_ACTION_USE_ITEM, B_ACTION_USE_MOVE], [B_ACTION_USE_MOVE, B_ACTION_SWITCH, B_ACTION_USE_MOVE], [B_ACTION_USE_MOVE, B_ACTION_USE_MOVE, B_ACTION_USE_ITEM],
]
const DUDE_MOVES: Array = [[[2, 2]], [[2, 2], [2, 0], [2, 0]], [[2, 0], [0, 0], [0, 0]], [[0, 2], [2, 2]]] # `sInputScripts_ChooseMove`: his slot and the opponent's, for each move either picks.
const DUDE_STATUS: int = 1 # `TTVSCR_STATUS`, where his item is medicine.
const DUDE_REMARKS: Array = [ # `sPokedudeTextScripts`: what is about to happen, to whom, and what he says first.
	[["action", PLAYER, "dude_speedier"], [STRINGID_USEDMOVE, OPPONENT, "dude_faster"], ["action", PLAYER, "dude_turns"], [STRINGID_PKMNGAINEDEXP, PLAYER, "dude_won"]],
	[["action", PLAYER, ""], ["action", PLAYER, "dude_poisoned"], ["bag", PLAYER, "dude_heal"], [STRINGID_USEDMOVE, OPPONENT, "dude_item"], [STRINGID_PKMNGAINEDEXP, PLAYER, "dude_managed"]],
	[[STRINGID_USEDMOVE, OPPONENT, "dude_water"], ["action", PLAYER, "dude_grass"], ["pokemon", PLAYER, "dude_shift"], [STRINGID_USEDMOVE, OPPONENT, "dude_shifting"],
		["action", PLAYER, "dude_resists"], ["move", PLAYER, "dude_good"], [STRINGID_PKMNGAINEDEXP, PLAYER, "dude_yeah"]],
	[["action", PLAYER, "dude_weaken"], ["action", PLAYER, ""], ["action", PLAYER, "dude_statused"], [STRINGID_PKMNFASTASLEEP, OPPONENT, "dude_double"], ["bag", PLAYER, "dude_throw"],
		["end", PLAYER, "dude_ball"]],
]

var _tutored: Array[int] = [0, 0] # How many actions each side of a tutorial has picked.
var _moves_picked: Array[int] = [0, 0]
var _remarks: int = 0


func _dude_script() -> int:
	return clampi(int(setup.get("pokedude", 0)), 0, DUDE_REMARKS.size() - 1)


func _tutored_side() -> bool: # Whether what `active` does is written down rather than thought out.
	return _is(Type.POKEDUDE) or _side(active) == PLAYER and _is(Type.WALLY_TUTORIAL)


func _tutor(text: String, focus: int = -1) -> void: # The narrow voiceover box over a darkened field; [param focus] is the battler whose healthbox stays lit.
	last_message = _text(text)
	_emit("message", {"text": last_message, "tutor": true, "focus": focus})


func _remark(cue: Variant, battler: int) -> void: # `HandlePokedudeVoiceoverEtc`: before the cue is acted on, which once he has spoken is looked at afresh.
	if not _is(Type.POKEDUDE):
		return
	var lines: Array = DUDE_REMARKS[_dude_script()]
	if _remarks >= lines.size() or typeof(lines[_remarks][0]) != typeof(cue) or lines[_remarks][0] != cue or lines[_remarks][1] != battler:
		return
	_remarks += 1
	var said: String = lines[_remarks - 1][2]
	if said == "":
		return
	_tutor(said, PLAYER if said == "dude_poisoned" else -1)
	if cue is int and cue == STRINGID_PKMNGAINEDEXP:
		_play_music("wild")
	_remark(cue, battler)


func _demonstrate(menu: String, more: Dictionary = {}) -> void: # What the Poké Dude is seen pressing: `cursor` in the `action` or `move` menu, or the `bag` or `party` page over his party as it stands.
	if _is(Type.POKEDUDE) and _side(active) == PLAYER:
		_emit("demonstrate", {"menu": menu, "battler": active}.merged(more if menu in ["action", "move"] else {"lesson": _dude_script(), "party": (parties[PLAYER] as Array).duplicate(true)}))


func _message(id: int, battler: int) -> void:
	_remark(id, battler)
	super(id, battler)
	if not _is(Type.FIRST_BATTLE) or engine != &"firered":
		return
	if OAK_REMARKS.has(id):
		_tutor(OAK_REMARKS[id])
	elif id == STRINGID_DEFENDERSSTATFELL and _side(battler) == PLAYER and tutorial_flags & SAID_LOWERING == 0:
		tutorial_flags |= SAID_LOWERING
		_tutor("oak_lowering")


func _begin_lesson() -> void: # `PrintOakText_ForPetesSake`.
	_tutor("oak_petes_sake")
	_tutor("oak_trainer_that", OPPONENT)
	_tutor("oak_try_battling")


func _c_healthbarupdate(args: Array[int]) -> bool:
	var done: bool = super(args)
	if engine == &"firered" and _is(Type.FIRST_BATTLE) and _side(active) == OPPONENT and tutorial_flags & SAID_DAMAGE == 0:
		tutorial_flags |= SAID_DAMAGE
		_tutor("oak_damage")
	return done


func _c_endlinkbattle(args: Array[int]) -> bool:
	_remark("end", PLAYER)
	return super(args)


func _choose_action_alone() -> int:
	if not _tutored_side():
		return super()
	var side: int = _side(active)
	var turn: int = _tutored[side]
	_tutored[side] += 1
	_remark("action", active)
	mons[active].chosen_item = ITEM_POKE_BALL
	if _is(Type.POKEDUDE):
		var script: Array = DUDE_ACTIONS[_dude_script()]
		_demonstrate("action", {"cursor": script[turn % script.size()]})
		return script[turn % script.size()] if side == PLAYER else B_ACTION_USE_MOVE
	if setup.has("lent"): # A mod's lesson: what it has caught may be too weak for the attacks before the ball.
		turn += WALLY_TURNS.find(B_ACTION_WALLY_THROW)
	return B_ACTION_USE_ITEM if engine == &"firered" else WALLY_TURNS[mini(turn, WALLY_TURNS.size() - 1)]


func _choose_move_alone() -> Array[int]:
	if not _tutored_side():
		return super()
	var slot: int = 0
	if _is(Type.POKEDUDE):
		_remark("move", active)
		var script: Array = DUDE_MOVES[_dude_script()]
		slot = script[_moves_picked[_side(active)] % script.size()][_side(active)]
		_moves_picked[_side(active)] += 1
		_demonstrate("move", {"cursor": slot, "moves": _menu_rows(mons[active])})
	return [B_ACTION_USE_MOVE, slot, active ^ 1]


func _ai_replacement(battler: int) -> int:
	if not _tutored_side():
		return super(battler)
	_remark("pokemon", battler)
	_demonstrate("party")
	return 1


func _take_item(who: Gen3Battler) -> bool:
	if _tutored_side():
		_remark("bag", who.index)
		_demonstrate("bag")
		if _is(Type.POKEDUDE) and _dude_script() == DUDE_STATUS:
			who.chosen_item = ITEM_ANTIDOTE
			_give_medicine(who.index, ITEM_ANTIDOTE, Gen3ItemEffect.row(data, ITEM_ANTIDOTE), who.party_index, 0)
	var settled: bool = super(who)
	if engine == &"firered" and _is(Type.FIRST_BATTLE) and who.action_state == CONFIRMED_ACTION and who.chosen_item == ITEM_POTION and tutorial_flags & SAID_HP == 0:
		tutorial_flags |= SAID_HP
		_tutor("oak_hp")
	return settled
