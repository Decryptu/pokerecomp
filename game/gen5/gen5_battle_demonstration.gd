class_name Gen5BattleDemonstration
extends Gen5BattleStage

## The captures that are no battle: the demonstration (`BattleViewCore_CommandCaptureDemo`), whose rows `shown_choice` hold a question and the answer the
## screen picks, and those of the Entree Forest (`entree_forest_capture_main.c`), where no ball fails.

const TACKLE: int = 33
const GROWL: int = 45
const PART_LOST: int = 6 ## Of the foe's HP.
const POKE_BALL: int = 4
const CAUGHT_SONG: int = 0x518
const HINT_FRAMES: int = 60
const PLAYER_COMES: int = 0x23E

enum Dream { APPEARED, COME_HERE, JOINED, WHAT_WILL, LEFT }


func demonstrate() -> void:
	open_battle()
	var mon: Gen5Battler = clients[0].party[0]
	var foe: Gen5Battler = clients[1].party[0]
	_show_choice(_ask_action.bind(mon), {"action": "fight"})
	_show_choice(_ask_move.bind(mon), {"slot": 0})
	_show_move(mon, foe, TACKLE)
	foe.lose_hp(foe.max_hp / PART_LOST)
	show_hit([foe], 1, TACKLE)
	_show_move(foe, mon, GROWL)
	put("stat", {"battler": 0, "number": mon.id, "stat": ATTACK_STAGE, "stages": -1})
	say([SET, 0x5A, mon.id, ATTACK_STAGE, 1])
	put("message", {"text": data.gen4_names(&"battle_demonstration")[0], "frames": HINT_FRAMES})
	_show_choice(_ask_action.bind(mon), {"action": "bag"})
	_show_choice(_ask_item.bind(mon), {"item": POKE_BALL})
	put("message", {"text": data.gen4_names(&"battle_demonstration")[1]})
	put("ball_throw", {"battler": 1, "item": POKE_BALL, "shakes": SHAKES, "caught": true, "critical": false, "blocked": false, "new": false})
	say([STD, 0x41, foe.id])
	put("music", {"id": CAUGHT_SONG})
	result = CAUGHT


func _show_choice(ask: Callable, with: Dictionary) -> void:
	ask.call()
	put("shown_choice", {"request": request, "answer": with})
	request = {}


func _show_move(user: Gen5Battler, target: Gen5Battler, number: int) -> void:
	say_move(user.id, number)
	put("animation", {"move": number, "attacker": place_held(user.id), "defender": place_held(target.id), "index": 0})


func meet_dreamt() -> void:
	note_items()
	var foe: Gen5Battler = clients[1].party[0]
	put("wild_appears", {"mons": [shown_at(foe)], "text": worded(&"dream_capture", Dream.APPEARED, [foe.id])["text"]})
	show_effect(PLAYER_COMES)
	_ask_dreamer()


func _ask_dreamer() -> void:
	var row: Dictionary = worded(&"dream_capture", Dream.WHAT_WILL, [0])
	row.merge({"kind": "action", "battler": 0, "slot": 0, "can_cancel": false, "run": "run", "bag": true, "dream": true}, true)
	put_question(row, _on_dreamer)


func _on_dreamer(given: Dictionary) -> void:
	match str(given.get("action", "")):
		"bag":
			put_question({"kind": "item", "battler": 0, "can_cancel": true, "reserved": _reserved(), "first": true, "foe_hidden": false,
				"order": party_order(), "only_balls": true}, _on_dream_ball)
		"run":
			put("message", worded(&"dream_capture", Dream.LEFT, [0]))
			ran.append(0)
		_:
			_ask_dreamer()


func _on_dream_ball(given: Dictionary) -> void:
	var ball: int = int(given.get("item", 0))
	if ball == 0 or int(data.item(ball)["type"]) != BALL:
		_ask_dreamer()
		return
	var foe: Gen5Battler = clients[1].party[0]
	_spend(clients[0], ball)
	put("message", worded(&"dream_capture", Dream.COME_HERE, [foe.id]))
	put("ball_throw", {"battler": 1, "item": ball, "shakes": SHAKES, "caught": true, "critical": false, "blocked": false, "new": not has_caught(foe.species)})
	put("message", worded(&"dream_capture", Dream.JOINED, [foe.id]).merged({"sound": CAUGHT_TUNE}))
	put("music", {"id": WILD_VICTORY})
	result = CAUGHT
	results.merge({"caught": foe.record, "caught_slot": 0, "caught_ball": ball}, true)
