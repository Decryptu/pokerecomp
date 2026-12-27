class_name Gen5BattleEntrance
extends RefCounted

## How a battle opens (`btlv_scu.c`): whoever is met slides in as the screens light up, words run while balls fly, and the
## boxes come last. It takes the rows of the battle's beginning together, for the games do much of it at once.

enum { MET_ONE = 0x231, I_COME, WE_COME, I_SEND, TRAINER_COMES = 0x237, TRAINER_STANDS, FOE_SENDS }
const I_SHOW: int = 0x23C ## Whoever demonstrates a capture.
const ALONE: int = 9 ## A foe's trainer's position; those of two come after.
const LIGHT_STEPS: int = 24
const OPENS: Array[String] = ["encounter", "trainers"]
const GOES_ON: Array[String] = ["message", "party_gauge", "send_out"]
const HALF: int = 3 ## Balls of each when two come together.

var _page: Gen5BattlePage
var _view: Gen5BattleView
var _met: Array = []
var _classes: Array = []
var _words: String = ""
var _said: Dictionary[int, String] = {} ## By client: what is said as its Pokémon come,
var _sent: Dictionary[int, Array] = {} ## who they are,
var _balls: Dictionary[int, Array] = {} ## and the balls of its party.


func _init(page: Gen5BattlePage) -> void:
	_page = page
	_view = page.view


static func opens(rows: Array[Dictionary]) -> bool:
	return not rows.is_empty() and rows[0]["kind"] in OPENS


func play(rows: Array[Dictionary]) -> void: ## What it has shown is gone from [param rows].
	_take(rows)
	if _classes.is_empty():
		await _meet()
	else:
		await _meet_trainers()
		await _foes_out()
	await _mine_out()


func _take(rows: Array[Dictionary]) -> void:
	var first: Dictionary = rows.pop_front()
	_met = first.get("mons", [])
	_classes = first.get("classes", [])
	var text: String = ""
	while not rows.is_empty() and rows[0]["kind"] in GOES_ON and not (_sent.has(0) and rows[0]["kind"] != "party_gauge"):
		var row: Dictionary = rows.pop_front()
		match String(row["kind"]):
			"message":
				if _words.is_empty():
					_words = row["text"]
				else:
					text = row["text"]
			"party_gauge":
				if row["shown"]:
					_balls[row["client"]] = row["balls"]
			"send_out":
				_said[row["client"]] = text
				_sent[row["client"]] = row["mons"]


func _light_up() -> void:
	_page.fade(_page.top.brightness, 0, LIGHT_STEPS)


func _enter(mons: Array) -> void:
	for mon: Dictionary in mons:
		_view.add(_page.place(mon["battler"]), mon["mon"])


func _put_boxes(mons: Array) -> void:
	for mon: Dictionary in mons:
		_view.show_box(_page.place(mon["battler"]), mon["panel"])


func _meet() -> void:
	_view.wild = true
	_enter(_met)
	_view.play(MET_ONE, _page.place(_met.back()["battler"]))
	_light_up()
	await _page.still()
	await _page.tell(_words)
	_put_boxes(_met)
	await _page.hide_words()


func _meet_trainers() -> void:
	var first: int = ALONE if _classes.size() == 1 else ALONE + 2
	for index: int in _classes.size():
		_view.put_trainer(first + index * 2, _classes[index])
	_view.play(TRAINER_COMES, first)
	_light_up()
	await _page.still()
	_view.boxes.show_balls(1, _balls_of(1))
	await _page.tell(_words)
	_view.play(TRAINER_STANDS)
	await _page.hide_words()
	await _page.still()


func _balls_of(side: int) -> Array: ## A pair shows half of its parties each.
	var one: Array = _balls.get(side, [])
	var other: Array = _balls.get(side + 2, [])
	return one if other.is_empty() else one.slice(0, HALF) + other.slice(0, HALF)


func _foes_out() -> void:
	var clients: Array[int] = [1, 3]
	var mons: Array = []
	for client: int in clients:
		if _sent.has(client):
			await _page.tell(_said[client])
			mons.append_array(_sent[client])
	_view.talk.hide()
	await _view.stepped
	_enter(mons)
	_view.play(FOE_SENDS, _page.place(mons[0]["battler"]))
	_view.boxes.hide_balls(1)
	await _page.hide_words()
	await _page.still()
	_put_boxes(mons)


func _mine_out() -> void:
	var paired: bool = _sent.has(2)
	if _balls.has(0):
		_view.boxes.show_balls(0, _balls[0])
		await _view.stepped
	_view.play(WE_COME if paired else I_SHOW if _page.battle.setup.get("demo", false) else I_COME)
	await _page.still()
	var mons: Array = _sent.get(0, [])
	if paired:
		await _page.tell(_said[2])
		_view.boxes.hide_balls(0)
		await _page.hide_words()
		mons = _sent[2] + mons
	_enter(mons)
	_view.play(I_SEND)
	await _page.tell(_said.get(0, ""))
	_view.boxes.hide_balls(0)
	await _page.hide_words()
	await _page.still()
	_put_boxes(mons)
