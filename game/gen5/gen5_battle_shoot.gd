class_name Gen5BattleShoot
extends Gen5BattleDemonstration

## A battle that Pokéstar Studios shoot, or show once it is a film: its scenes between the turns, and when it ends (`Studio_*` of `client.c`).

enum {
	PLAYER_ENTERS = 0x294, PLAYER_LEAVES, FOE_ENTERS = 0x298, FOE_LEAVES, FOE_FADES, PLAYER_FADES, FOE_RETURNS, PLAYER_RETURNS,
	FOE_HIDES, PLAYER_HIDES, FOE_SHOWS, PLAYER_SHOWS, CUT,
}

const FOE_THERE: int = 0x10
const FOE_AWAY: int = 0x20
const BOTH_THERE: int = 0x11
const ANSWERS: Dictionary = {"action": "action", "move": "slot", "switch": "party", "target": "target", "item": "item",
	"yes_no": "yes"} ## What must be in one to each question.

var shoot: Gen5Shoot
var takes: Array = [] ## What the player answered so far, or what is left of it in a film that is shown.

var _film: Dictionary = {}
var _seed: int = 0
var _sayings := Gen5Random.new() ## The director's, so that a film that is shown draws the same as it did.
var _stand: int = 0 ## Who is in the picture, as [method Gen5Shoot.steps] has it.
var _told_slot: int = -1
var _next_place: int = -1


func _init(source: GameData, given: Dictionary) -> void:
	_film = given.get("film", {})
	var kept: Dictionary = _film.get("recording", {})
	if not kept.is_empty():
		var again := Gen5Random.new()
		again.value = String(kept["seed"]).hex_to_int()
		given["random"] = again
		takes = (kept["answers"] as Array).map(_whole)
	if is_shown():
		given["enemy"] = (given["enemy"] as Array).map(as_shown)
	if not _film.is_empty():
		_seed = (given["random"] as Gen5Random).value
		_sayings.value = _seed
	super(source, given)
	if not _film.is_empty():
		shoot = Gen5Shoot.new(data.gen4_files(), int(_film["film"]), int(_film["audience"]))


static func _whole(answer: Dictionary) -> Dictionary: ## A save makes every number a fraction.
	var out: Dictionary = {}
	for key: String in answer:
		out[key] = int(answer[key]) if answer[key] is float else answer[key]
	return out


static func as_shown(actor: Dictionary) -> Dictionary: ## `EventPokestar_ShowCastNames`
	return actor.merged({"species": actor["shown_species"], "nickname": actor.get("shown_name", actor["nickname"])},
		true) if actor.has("shown_species") else actor


func is_shown() -> bool:
	return bool(_film.get("shown", false))


func worded(bank: StringName, entry: int, with: Array, true_names: bool = false) -> Dictionary:
	return super(&"battle_shoot" if bank == &"battle_plain" and not _film.is_empty() and not is_shown() else bank, entry, with, true_names)


func put_question(row: Dictionary, then: Callable) -> void:
	if shoot == null or not is_shown():
		super(row, then)
	else:
		var fits: bool = not takes.is_empty() and (takes[0] as Dictionary).has(ANSWERS.get(row["kind"], ""))
		next_steps([then.bind(takes.pop_front() if fits else _any_answer(row))])


func _any_answer(row: Dictionary) -> Dictionary: ## To go on where a film does not say how, as its battle went another way.
	match String(row["kind"]):
		"move":
			var usable: Array = range((row["moves"] as Array).size()).filter(func(slot: int) -> bool: return row["moves"][slot]["usable"])
			return {"slot": usable[0] if not usable.is_empty() else 0}
		"switch":
			return {"party": (row["order"] as Array).filter(func(slot: int) -> bool: return slot not in row["blocked"])[0]}
		"target":
			return {"target": row["choices"][0]}
	return {"action": "fight", "yes": true, "item": 0}


func is_over() -> bool:
	return super() or shoot != null and _verdict() != 0


func decide() -> String:
	if shoot == null or not ran.is_empty():
		return super()
	return VICTORY if _verdict() > 0 else DEFEAT


func check_fainted(mon: Gen5Battler) -> bool:
	var out: bool = super(mon)
	if out and shoot != null:
		shoot.fainted = mon.species
	return out


func come_out(client: int, at: int, slot: int) -> void:
	super(client, at, slot)
	if client == 0:
		enter_star()


func enter_star() -> void:
	if shoot != null and shoot.enters(int(clients[0].party[0].record.get("fame", 0))):
		_move_audience(Gen5Audience.Act.FAME)


func _move_audience(how: int) -> void: ## Of [Gen5Audience].
	if is_shown():
		put("audience", {"act": how})


func _verdict() -> int:
	var foes: Array[Vector2i] = []
	for foe: Gen5Battler in clients[1].party:
		foes.append(Vector2i(foe.species, int(foe.is_fainted())))
	return shoot.verdict(turn, foes, clients[0].party.all(func(mon: Gen5Battler) -> bool: return mon.is_fainted()), is_shown())


func before_take() -> void: ## What comes before the player's choice.
	var scene: int = shoot.find(shoot.turn)
	if scene >= 0 and (is_shown() or shoot.has_choice(scene)):
		next_steps([_play_scene.bind(scene), _begin_take])
	else:
		shoot.leave(Gen5Shoot.NOTHING)
		_begin_take()


func _begin_take() -> void:
	if is_shown():
		_change_place()
		shoot.turn += 1
		_talk(shoot.turn_lines())
		return
	put("take", {"turn": shoot.turn, "limit": shoot.turn_limit()})
	_line(Gen5Shoot.DIRECTORS[shoot.director()], shoot.direction(int(_film["level"]), _sayings.below))
	shoot.turn += 1


func _change_place() -> void:
	var place: int = _next_place if _next_place >= 0 else shoot.field_at(shoot.turn)
	_next_place = -1
	if place > 0:
		put("place", {"background": place})


func _talk(lines: Vector2i) -> void:
	if lines == Vector2i(Gen5Shoot.NOTHING, Gen5Shoot.NOTHING):
		return
	_stand_as(BOTH_THERE)
	_script_line(lines.x)
	_script_line(lines.y)
	_stand_as(0)


func _play_scene(scene: int) -> void:
	var cut_in: int = shoot.cut_in(scene, int(_film.get("ending", Gen5Shoot.Ending.HIT)) as Gen5Shoot.Ending) if is_shown() else Gen5Shoot.NOTHING
	if cut_in >= 0:
		_play_cut_in(scene, cut_in)
		return
	for step: Vector3i in shoot.steps(scene):
		if step.z != Gen5Shoot.NOTHING:
			_stand_as(step.z)
		_script_line(step.x)
		_script_line(step.y)
	if not shoot.has_choice(scene):
		_leave_scene(scene)
	elif is_shown():
		_move_audience(shoot.reaction(scene, _picked(scene)))
		_choose_line(scene, _picked(scene))
	else:
		var lines: PackedStringArray = _script()
		put_question({"kind": "line", "choices": shoot.choices(scene).map(func(at: int) -> String: return _filled(lines[at]))},
			func(given: Dictionary) -> void: _choose_line(scene, int(given["choice"])))


func _picked(scene: int) -> int: ## What was chosen when it was shot.
	return int((_film.get("picks", {}) as Dictionary).get(str(scene), 0))


func _play_cut_in(scene: int, member: int) -> void:
	show_effect(FOE_HIDES)
	show_effect(PLAYER_HIDES)
	var said: Array = [shoot.said(scene, 0), shoot.said(scene, 1), _take_choice(scene, _picked(scene)) if shoot.has_choice(scene) else []]
	var texts: Array = said.map(func(lines: Array) -> Array: return lines.map(_script_text))
	put("cut_in", {"member": member, "lines": texts.slice(0, 2), "answer": texts[2]})
	_move_audience(shoot.reaction(scene, _picked(scene)))
	show_effect(FOE_SHOWS)
	show_effect(PLAYER_SHOWS)
	shoot.leave(scene)


func _script_text(entry: int) -> String:
	return _filled(_script()[entry]) if entry != Gen5Shoot.NOTHING else ""


func _take_choice(scene: int, which: int) -> Array: ## The lines that follow.
	var told: Dictionary = shoot.choose(scene, which)
	_told_slot = int(told["move"])
	_next_place = int(told["field"])
	return told["lines"]


func _choose_line(scene: int, which: int) -> void:
	for line: int in _take_choice(scene, which):
		_script_line(line)
	_leave_scene(scene)


func _leave_scene(scene: int) -> void:
	if shoot.turn < Gen5Shoot.WON:
		_stand_as(0)
	_stand = 0
	shoot.leave(scene)


func _stand_as(wanted: int) -> void: ## `Studio_UpdateStaging`
	var foe: int = wanted & 0xF0
	if foe != _stand & 0xF0:
		if foe == FOE_THERE:
			put("trainer", {"client": 1, "act": "stand", "class": int(clients[1].trainer.get("class", 0))})
		show_effect(FOE_LEAVES if foe == 0 else FOE_FADES if foe == FOE_AWAY else FOE_ENTERS)
		if foe == FOE_THERE and _stand & 0xF0 == FOE_AWAY:
			show_effect(FOE_RETURNS)
	var own: int = wanted & 0xF
	if own != _stand & 0xF:
		show_effect(PLAYER_LEAVES if own == 0 else PLAYER_FADES if own == 2 else PLAYER_RETURNS if _stand & 0xF == 2 else PLAYER_ENTERS)
	_stand = wanted


func _script() -> PackedStringArray:
	return data.gen4_text(shoot.script(int(setup.get("player_gender", 0)) == 1))


func _script_line(entry: int) -> void:
	if entry != Gen5Shoot.NOTHING:
		_line(shoot.script(int(setup.get("player_gender", 0)) == 1), entry)


func _line(bank: int, entry: int) -> void:
	put("message", {"text": _filled(data.gen4_text(bank)[entry]), "bank": bank, "entry": entry})


func _filled(text: String) -> String: ## `BattleString_SetStudioWords`
	return Gen4Text.filled(text, {0: Gen4Records.species_name(data, mons[0].species), 1: str(setup.get("player_name", ""))})


func _move_for(client: Client, mon: Gen5Battler) -> Action:
	var out: Action = super(client, mon)
	if _told_slot < 0 or out.kind != ACT_FIGHT or mon.has(MOVE_LOCK) or _told_slot >= mon.move_count:
		return out
	return fight(mon, mon.slots[_told_slot].id, out.place)


func _leave_facility() -> void:
	if shoot == null:
		super()
	elif ran.is_empty():
		_wrap_up()


func _wrap_up() -> void:
	var scene: int = shoot.finish(_verdict())
	if is_shown():
		put("music", {"id": shoot.song(shoot.ending)})
		shoot.turn = Gen5Shoot.WON
		if scene >= 0:
			_judge(shoot.earns(scene))
			_play_scene(scene)
	else:
		show_effect(CUT)
		_stand_as(BOTH_THERE)
		_line(Gen5Shoot.DIRECTORS[shoot.director()], shoot.last_direction(int(_film["level"]), scene))
	results["film"] = shoot.told().merged({"recording": {"seed": "%x" % _seed, "answers": takes}})


func _judge(earned: int) -> void: ## `Studio_ReactToScenePoints`
	if earned < 0:
		put("audience", {"leaves": true})
		_move_audience(Gen5Audience.Act.SHOCKED)
	elif earned > Gen5Shoot.STRANGE_POINTS:
		_move_audience(Gen5Audience.Act.CLAP)
