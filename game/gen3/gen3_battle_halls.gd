class_name Gen3BattleHalls
extends Gen3BattleItems # The rules of two halls of the Battle Frontier, and of the tents after them: a Pokémon that picks its own moves by its nature, and a referee who ends what three turns do not.

enum Style { ATTACK, DEFENSE, SUPPORT } # `PALACE_MOVE_GROUP_*`.
enum Prey { STRONGER, WEAKER, ANY } # `PALACE_TARGET_*`.
enum Judgment { OPEN, MIND, SKILL, BODY, VERDICT, CLOSE }

const PALACE_REFUSALS: Dictionary = {"SelectingDisabledMove": "SelectingDisabledMoveInPalace", "SelectingTormentedMove": "SelectingTormentedMoveInPalace",
	"SelectingNotAllowedMoveTaunt": "SelectingNotAllowedMoveTauntInPalace", "SelectingImprisonedMove": "SelectingImprisonedMoveInPalace"}
const QUIET: int = 0x55 # `VARIOUS_VOLUME_DOWN`, of 0x100.
const LOUD: int = 0x100

var _judged: Array[int] = [0, 0]


func _nature_of(who: Gen3Battler) -> int:
	return who.personality % Gen3Mon.NATURES


func _style_of(move: int) -> int: # `GetBattlePalaceMoveGroup`.
	match int(_move(move)["target"]):
		MOVE_TARGET_USER:
			return Style.DEFENSE
		MOVE_TARGET_DEPENDS, MOVE_TARGET_OPPONENTS_FIELD:
			return Style.SUPPORT
		MOVE_TARGET_SELECTED, MOVE_TARGET_USER_OR_SELECTED, MOVE_TARGET_RANDOM, MOVE_TARGET_BOTH, MOVE_TARGET_FOES_AND_ALLY:
			return Style.SUPPORT if int(_move(move)["power"]) == 0 else Style.ATTACK
	return Style.ATTACK


func _drawn_style(who: Gen3Battler) -> int: # By nature, and otherwise once it has lost half its HP.
	var roll: int = _next() % 100
	var at: int = _nature_of(who) * 4 + (2 if who.roused else 0)
	for style: int in [Style.ATTACK, Style.DEFENSE]:
		if _table("palace_styles", at + style) > roll:
			return style
	return Style.SUPPORT


func _own_choice(who: Gen3Battler) -> Array[int]: # `ChooseMoveAndTargetInBattlePalace`: `[action, slot, target]`.
	var unusable: int = _unusable_moves(who.index)
	var style: int = _drawn_style(who)
	ai_moves = 0
	for slot: int in who.moves.find(0) if 0 in who.moves else 4:
		if _style_of(who.moves[slot]) == style and who.pp[slot] != 0:
			ai_moves |= 1 << slot
	var chosen: int = _ai_picks_move()[1] if ai_moves != 0 else _other_style(who, unusable)
	ai_moves = 0xF
	if chosen < 0:
		who.protect.incapable = true
		return [B_ACTION_USE_MOVE, 0, 0]
	return [B_ACTION_USE_MOVE, chosen, _own_target(who, who.moves[chosen])]


func _other_style(who: Gen3Battler, unusable: int) -> int: # Nothing in the style it felt like: any other move, which fails half of the time, and then -1.
	if unusable == 0xF:
		return -1
	var usable: Array = range(4).filter(func(slot: int) -> bool: return unusable >> slot & 1 == 0)
	var several: Array = [Style.ATTACK, Style.DEFENSE].filter(func(style: int) -> bool: # The cartridge never finds several of the third.
		return usable.filter(func(slot: int) -> bool: return _style_of(who.moves[slot]) == style).size() >= 2)
	if several.size() == 1:
		usable = usable.filter(func(slot: int) -> bool: return _style_of(who.moves[slot]) == several[0])
	var slot: int = _next() & 3
	while slot not in usable:
		slot = _next() & 3
	return slot if _next() % 100 < 50 else -1


func _own_target(who: Gen3Battler, move: int) -> int:
	var kind: int = int(_move(move)["target"])
	if move == MOVE_CURSE:
		kind = MOVE_TARGET_SELECTED if who.has_type(TYPE_GHOST) else MOVE_TARGET_USER
	if kind & MOVE_TARGET_USER != 0:
		return who.index
	return _own_prey(who) if kind == MOVE_TARGET_SELECTED else who.side() ^ 1


func _own_prey(who: Gen3Battler) -> int: # `GetBattlePalaceTarget`.
	var foe: int = who.side() ^ 1
	if not _is_double():
		return foe
	var prey: int = _table("palace_prey", _nature_of(who))
	if mons[foe].hp == mons[foe ^ 2].hp or prey == Prey.ANY:
		return foe + (_next() & 2)
	return foe if (mons[foe].hp > mons[foe ^ 2].hp) == (prey == Prey.STRONGER) else foe ^ 2


func _note_refusal(who: Gen3Battler, slot: int) -> void: # What stops a player from picking a move only makes it fail here.
	var refusals: Array[String] = _selection_refusals(who.index, slot)
	who.protect.incapable = who.protect.incapable or not refusals.is_empty()
	var told: Array = refusals.filter(func(refusal: String) -> bool: return PALACE_REFUSALS.has(refusal))
	who.protect.refusal = PALACE_REFUSALS[told.back()] if not told.is_empty() else ""


func _fails_to_act(who: Gen3Battler) -> void:
	if who.hp == 0:
		action = B_ACTION_FINISHED
		return
	communication[CHOOSER] = B_MSG_INCAPABLE_OF_POWER
	script_at = _script(who.protect.refusal if who.protect.refusal != "" else "MoveUsedLoafingAround")


func _show_mood(_battler: int) -> bool: # `VARIOUS_PALACE_FLAVOR_TEXT`, which counts the battlers itself.
	active = communication[1]
	script_battler = active
	communication[0] = int(_rouses(mons[active]))
	if communication[0] != 0:
		communication[CHOOSER] = _table("palace_moods", _nature_of(mons[active]))
	return true


func _shake_off_status(battler: int) -> bool: # `BattlePalace_TryEscapeStatus`: a Pokémon that cannot act sleeps or thaws on all the same.
	attacker = battler
	while communication[0] < 2:
		communication[0] += 1
		var before: int = script_at
		var marks: int = hit_marker
		var moved: int = _asleep() if communication[0] == 1 else _frozen()
		if moved != FINE:
			hit_marker = marks
			return script_at == before
	return true


func _judge(_battler: int) -> bool: # `BattleArena_ShowJudgmentWindow`, one of its halts at a time.
	var step: int = communication[0]
	communication[0] += 1
	var shown: Dictionary = {"step": step}
	match step:
		Judgment.OPEN:
			_judged = [0, 0]
			shown.merge({"names": [_nickname(PLAYER), _nickname(OPPONENT)], "versus": _text("versus"), "mind": _text("mind"), "skill": _text("skill"), "body": _text("body")})
		Judgment.MIND, Judgment.SKILL, Judgment.BODY:
			shown["marks"] = arena.scores(mons[PLAYER].hp, mons[OPPONENT].hp)[step - Judgment.MIND]
			for side: int in 2:
				_judged[side] += int(shown["marks"][side])
		Judgment.VERDICT:
			communication[1] = Gen3ArenaJudge.verdict(_judged[PLAYER], _judged[OPPONENT])
	_buff_words(text_buffer_1, str(_judged[PLAYER]))
	_buff_words(text_buffer_2, str(_judged[OPPONENT]))
	shown["title"] = _text("judgment")
	_emit("judgment", shown)
	return true


func _lose_by_judgment(side: int) -> void:
	mons[side].hp = 0
	mons[side].disable.truant_switch_in = 1
	hit_marker |= _faint_marker(side) | (HITMARKER_PLAYER_FAINTED if side == PLAYER else 0)
	arena.lost.append(parties[side][mons[side].party_index])


func _judged_against_foe(_battler: int) -> void:
	_lose_by_judgment(OPPONENT)


func _judged_against_player(_battler: int) -> void:
	_lose_by_judgment(PLAYER)


func _judged_against_both(_battler: int) -> void:
	_lose_by_judgment(PLAYER)
	_lose_by_judgment(OPPONENT)


func _open_referee_box(_battler: int) -> void:
	_emit("referee_box", {"shown": true})


func _close_referee_box(_battler: int) -> void:
	_emit("referee_box", {"shown": false})


func _referee_says(line: int) -> void: # `VARIOUS_ARENA_JUDGMENT_STRING`.
	last_message = _expand(_entry("referee", line))
	_emit("referee", {"text": last_message})


func _turn_music_down(_battler: int) -> void:
	_emit("volume", {"level": QUIET})


func _turn_music_up(_battler: int) -> void:
	_emit("volume", {"level": LOUD})


func _note_ailing(battler: int) -> void: # `VARIOUS_SET_ALREADY_STATUS_MOVE_ATTEMPT`.
	if arena != null:
		arena.already_ailing[battler] = true
