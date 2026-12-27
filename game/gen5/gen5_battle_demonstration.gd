class_name Gen5BattleDemonstration
extends Gen5BattleStage

## How a capture is demonstrated (`BattleViewCore_CommandCaptureDemo`): a Tackle, a Growl and a Poké Ball that
## never fails, with no rule at work. A row `shown_choice` holds a question as [member request] would have it
## and the answer that the screen is to pick by itself.

const TACKLE: int = 33
const GROWL: int = 45
const PART_LOST: int = 6 ## Of the foe's HP.
const POKE_BALL: int = 4
const CAUGHT_SONG: int = 0x518
const HINT_FRAMES: int = 60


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
