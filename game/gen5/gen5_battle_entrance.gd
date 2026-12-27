class_name Gen5BattleEntrance
extends RefCounted

## How a battle opens (`btlv_scu.c`): whoever is met slides in as the screens light up, words run while balls fly, and the
## boxes come last.

enum { MET_ONE = 0x231, I_COME, WE_COME, I_SEND, TRAINER_COMES = 0x237, TRAINER_STANDS, FOE_SENDS }
const I_SHOW: int = 0x23C ## Whoever demonstrates a capture.
const ALONE: int = 9 ## A foe's trainer's position; those of two come after.
const LIGHT_STEPS: int = 24

var _page: Gen5BattlePage
var _view: Gen5BattleView


func _init(page: Gen5BattlePage) -> void:
	_page = page
	_view = page.view


func _light_up() -> void:
	_page.fade(_page.top.brightness, 0, LIGHT_STEPS)


func _enter(mons: Array) -> void:
	for mon: Dictionary in mons:
		_view.add(_page.place(mon["battler"]), mon["mon"])


func _put_boxes(mons: Array) -> void:
	for mon: Dictionary in mons:
		_view.show_box(_page.place(mon["battler"]), mon["panel"])


func play_wild_appears(row: Dictionary) -> void:
	_view.wild = true
	_enter(row["mons"])
	_view.play(MET_ONE, _page.place(row["mons"].back()["battler"]))
	_light_up()
	await _page.still()
	await _page.tell(row["text"])
	_put_boxes(row["mons"])
	await _page.hide_words()


func play_trainers_appear(row: Dictionary) -> void:
	var clients: Array = row["clients"]
	var first: int = ALONE if clients.size() == 1 else ALONE + 2
	for index: int in clients.size():
		_view.put_trainer(first + index * 2, clients[index]["class"])
	_view.play(TRAINER_COMES, first)
	_light_up()
	await _page.still()
	_view.boxes.show_balls(1, row["balls"])
	await _page.tell(row["text"])
	_view.play(TRAINER_STANDS)
	await _page.hide_words()
	await _page.still()


func play_foes_sent(row: Dictionary) -> void:
	for text: String in row["texts"]:
		await _page.tell(text)
	_view.talk.hide()
	await _view.stepped
	_enter(row["mons"])
	_view.play(FOE_SENDS, _page.place(row["mons"][0]["battler"]))
	_view.boxes.hide_balls(1)
	await _page.hide_words()
	await _page.still()
	_put_boxes(row["mons"])


func play_mine_sent(row: Dictionary) -> void:
	var paired: bool = row.has("partner")
	if row.has("balls"):
		_view.boxes.show_balls(0, row["balls"])
		await _view.stepped
	_view.play(WE_COME if paired else I_SHOW if int(_page.battle.type) == Gen5BattleIds.TUTORIAL else I_COME)
	await _page.still()
	if paired:
		await _page.tell(row["partner"]["text"])
		_view.boxes.hide_balls(0)
		await _page.hide_words()
	_enter(row["mons"])
	_view.play(I_SEND)
	await _page.tell(row["text"])
	_view.boxes.hide_balls(0)
	await _page.hide_words()
	await _page.still()
	_put_boxes(row["mons"])
