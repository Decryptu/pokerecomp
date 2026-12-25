class_name Gen4BattlePage
extends Gen4Page

## A battle on the screen: runs [Gen4Battle] to its next question, plays the rows it answers with
## and hands the question to the touch panel. Rows start together until one of kind `sync`, which
## waits for all that runs, and one of kind `wait` holds back what follows it, as the cartridge's
## battle scripts do.

const LEVEL_UP: int = 8
const FLICKERS: int = 6
const FLICKER_WAIT: int = 3
const EXP_LEAST: int = 8 ## Steps its sound is heard.
const FALL: int = 8
const FADE: int = 16
const ALERT: int = 40 ## `Task_WaitForAlertMessagePrint`: steps it stays to be read.
const HIT_SOUNDS: Array[StringName] = [&"SEQ_SE_DP_KOUKA_M", &"SEQ_SE_DP_KOUKA_L", &"SEQ_SE_DP_KOUKA_H"]

var state: Gen4State
var battle: Gen4Battle
var view: Gen4BattleView
var panel: Gen4BattlePanel
var mods: Gen4BattleMods
var _rows: Array[Dictionary] = []
var _running: int = 0
var _held: bool = false ## By a row of kind `wait`.
var _asked: bool = false
var _over: bool = false
var _pad := Gen4Pad.new()


func _init(game_data: GameData, with: Gen4State, setup: Dictionary) -> void:
	super(game_data)
	state = with
	battle = Gen4Battle.new(data, setup)
	view = Gen4BattleView.new(self, setup, state.options)
	panel = Gen4BattlePanel.new(self, battle, view)
	mods = Gen4BattleMods.new(self)


func step(pad: Gen4Pad) -> void:
	_pad = pad
	if not _over and _rows.is_empty() and _running == 0:
		_go_on(pad)
	while not _rows.is_empty() and not _held and not (_rows[0]["kind"] == "sync" and _running > 0):
		var row: Dictionary = _rows.pop_front()
		_start(row)
		_rows = mods.hear(row) + _rows
	view.step(pad)
	if not _asked:
		panel.idle_step(pad)
	mods.draw(battle.request)


func _go_on(pad: Gen4Pad) -> void:
	if not battle.request.is_empty():
		if not _asked:
			panel.ask(battle.request)
			_asked = true
		var given: Dictionary = panel.step(pad)
		if given.is_empty():
			return
		_asked = false
		battle.answer(given)
	_rows = battle.run()
	if _rows.is_empty() and battle.finished:
		_end()


func _start(row: Dictionary) -> void:
	var method := StringName("_play_" + String(row["kind"]))
	if not has_method(method):
		return
	_running += 1
	await call(method, row)
	_running -= 1


func _wait(steps: int) -> void:
	for count: int in steps:
		await view.stepped


func _play_sync(_row: Dictionary) -> void:
	pass


func _play_intro(_row: Dictionary) -> void:
	await Gen4BattleIntro.play(view)


func _play_encounter(row: Dictionary) -> void:
	await Gen4BattleEntrance.encounter(view, row)


func _play_appear(row: Dictionary) -> void:
	await Gen4BattleEntrance.appear(view, row)


func _play_send_out(row: Dictionary) -> void:
	await Gen4BattleEntrance.send_out(view, row)


func _play_recall(row: Dictionary) -> void:
	await Gen4BattleEntrance.recall(view, row)


func _play_delete(row: Dictionary) -> void:
	view.drop_mon(row["battler"])


func _play_faint(row: Dictionary) -> void: ## `Task_PlayFaintingSequence`.
	var battler: int = row["battler"]
	var mon: Gen4BattleMon = view.mons[battler]
	if mon == null:
		return
	if bool(row["mon"].get("substitute", false)):
		await Gen4MoveAnimation.dress(view, battler, false)
	view.cry(battler, row["mon"], Gen4AudioCries.Way.FAINT)
	await view.stepped
	while playing(&"cry"):
		await view.stepped
	view.sound(&"SEQ_SE_DP_POKE_DEAD3", Gen4BattleView.pan_of(battler))
	while mon.lift > 0:
		mon.lift = maxi(mon.lift - FALL, 0)
		await view.stepped
	var height: int = Gen4Pics.HEIGHT - mon.picture_y
	while height > 0:
		mon.actor.part = Rect2i(0, 0, Gen4Pics.WIDTH, height)
		await view.stepped
		mon.centre.y += FALL
		height -= FALL
	view.drop_mon(battler)


func _play_trainer(row: Dictionary) -> void:
	await Gen4BattleTrainer.encounter(view, row)


func _play_trainer_throw(row: Dictionary) -> void:
	await Gen4BattleTrainer.throw_ball(view, row)


func _play_trainer_slide(row: Dictionary) -> void:
	await Gen4BattleTrainer.slide(view, row)


func _play_healthbox(row: Dictionary) -> void:
	var box: Gen4HealthBox = view.boxes[row["battler"]]
	await _wait(int(row["delay"]))
	if bool(row["shown"]):
		box = view.put_box(row["battler"], row["panel"])
	if box == null or box.away() != bool(row["shown"]):
		return
	box.scroll(row["shown"])
	while box.moving():
		await view.stepped


func _play_healthbox_refresh(row: Dictionary) -> void:
	if view.boxes[row["battler"]] != null:
		view.boxes[row["battler"]].show_panel(row["panel"])


func _play_hp(row: Dictionary) -> void: ## `UpdateGauge`: a pixel a step, or a point where there are more of those.
	var box: Gen4HealthBox = view.boxes[row["battler"]]
	if box == null:
		return
	var goal: int = int(row["to"])
	var pace: float = minf(float(row["max"]) / (Gen4HealthBox.HP_CELLS * Gen4HealthBox.FULL), 1.0)
	var now: float = float(row["from"])
	while now != goal:
		now = move_toward(now, goal, pace)
		box.show_hp(floori(now) if goal > now else ceili(now), now)
		await view.stepped
	box.show_hp(goal)


func _play_exp(row: Dictionary) -> void: ## `Task_UpdateExpGauge`.
	var box: Gen4HealthBox = view.boxes[row["battler"]]
	if box == null:
		return
	var next: int = row["next"]
	var goal: int = mini(int(row["to"]), next)
	var now: int = row["from"]
	var pace: int = maxi(absi(goal - now) / maxi(absi(Gen4HealthBox.exp_pixels(goal, next) - Gen4HealthBox.exp_pixels(now, next)), 1), 1)
	sound(&"SEQ_SE_DP_EXP")
	var steps: int = 0
	while now != goal or steps < EXP_LEAST:
		now = int(move_toward(now, goal, pace))
		box.show_exp(now, next)
		steps += 1
		await view.stepped
	sounds.append({"kind": "stop_sound", "id": &"SEQ_SE_DP_EXP"})


func _play_level_up_flash(row: Dictionary) -> void:
	var box: Gen4HealthBox = view.boxes[row["battler"]]
	sound(&"SEQ_SE_DP_EXPMAX")
	if box != null:
		box.flash()
		while box.flashing():
			await view.stepped


func _play_level_up(row: Dictionary) -> void:
	view.make_way(true)
	var window := Gen4BattleLevelUp.new(self, row["old"], row["new"], battle.parties[0][row["slot"]] if int(row["battler"]) < 0 else {})
	await view.stepped
	while not window.done:
		window.step(_pad)
		await view.stepped
	view.make_way(false)


func _play_status(row: Dictionary) -> void:
	if view.boxes[row["battler"]] != null:
		view.boxes[row["battler"]].show_condition(row["condition"])


func _play_message(row: Dictionary) -> void:
	view.talk.say(row["text"], {"auto": true})
	await view.stepped
	while view.talk.busy():
		await view.stepped
	if bool(row.get("alert", false)):
		await _wait(ALERT)


func _play_clear_message(_row: Dictionary) -> void:
	view.talk.say("", {"instant": true})


func _play_wait(row: Dictionary) -> void:
	_held = true
	for count: int in int(row["frames"]):
		await view.stepped
		if bool(row["skippable"]) and _pad.confirmed():
			break
	_held = false


func _play_animation(row: Dictionary) -> void:
	var hushed: bool = view.hushed
	view.hushed = true
	await Gen4MoveAnimation.play(view, row)
	view.hushed = hushed


func _play_flicker(row: Dictionary) -> void:
	var mon: Gen4BattleMon = view.mons[row["battler"]]
	if mon == null:
		return
	for time: int in FLICKERS:
		mon.hidden = not mon.hidden
		await _wait(FLICKER_WAIT)
	mon.hidden = false


func _play_vanish(row: Dictionary) -> void:
	var mon: Gen4BattleMon = view.mons[row["battler"]]
	if mon == null:
		return
	mon.hidden = row["on"]
	if not mon.hidden and bool(row["mon"].get("substitute", false)):
		await Gen4MoveAnimation.dress(view, row["battler"], true)


func _play_mosaic(row: Dictionary) -> void:
	var mon: Gen4BattleMon = view.mons[row["battler"]]
	while mon != null and mon.actor.grain != int(row["size"]):
		await _wait(int(row["wait"]) + 1)
		mon.actor.grain += signi(int(row["size"]) - mon.actor.grain)


func _play_form(row: Dictionary) -> void:
	if view.mons[row["battler"]] != null:
		view.mons[row["battler"]].wear(row["mon"])


func _play_background(row: Dictionary) -> void:
	view.ground.change(row["terrain"])


func _play_party_gauge(row: Dictionary) -> void:
	var side: int = int(row["battler"]) & 1
	if bool(row["shown"]):
		view.gauges[side] = Gen4PartyGauge.new(self, side, row["balls"], row["starting"], view.pairs and not bool(row["starting"]), Gen4BattleView.Row.OUR_GAUGE + side)
	elif view.gauges[side] != null:
		view.gauges[side].hide(row["starting"])
	while view.gauges[side] != null and view.gauges[side].moving():
		await view.stepped


func _play_ball_throw(row: Dictionary) -> void:
	await Gen4BallThrow.capture(view, row)


func _play_ball_vanish(row: Dictionary) -> void:
	if view.balls[row["battler"]] != null:
		await view.balls[row["battler"]].vanish()
		view.drop_ball(row["battler"])


func _play_caught_page(row: Dictionary) -> void: ## `SEQ_CATCH_MON_SKIP_POKEDEX`.
	await _fade_top(0, DARK)
	view.show_caught(row["battler"], row["mon"])
	await _fade_top(DARK, 0)


func _play_dex_page(row: Dictionary) -> void: ## `SEQ_CATCH_MON_FADE_FOR_POKEDEX`: the first of its species, in the Pokédex.
	await _fade_top(0, DARK)
	view.show_caught(row["battler"], row["mon"])
	var read: Array[bool] = []
	open(Gen4PokedexCaughtPage.for_game(data, state, row, bottom), func(_answer: Dictionary) -> void: read.append(true))
	while read.is_empty():
		await view.stepped
	await _fade_top(DARK, 0)


func _fade_top(from: int, to: int) -> void:
	fade(from, to, FADE, 1, Callable(), [top])
	while fading():
		await view.stepped


func _play_sound(row: Dictionary) -> void:
	sounds.append({"kind": "sound", "id": row["id"], "pan": Gen4BattleView.pan_of(row["battler"])})


func _play_hit_sound(row: Dictionary) -> void:
	view.sound(HIT_SOUNDS[row["strength"]], Gen4BattleView.pan_of(row["battler"]))


func _play_music(row: Dictionary) -> void:
	music(row["id"])


func _play_bag(row: Dictionary) -> void:
	Gen4Bag.remove(data, state, row["item"], -int(row["change"]))


func _play_victory_music(row: Dictionary) -> void:
	music(Gen4BattleSongs.victory(Gen4Layout.family(data.id), row["trainer_class"]))
	view.hushed = true


func _play_fade_out(_row: Dictionary) -> void: ## `Task_FadeOut`.
	sounds.append({"kind": "fade_out", "frames": FADE})
	fade(0, DARK, FADE, 2)
	while fading():
		await view.stepped


func _end() -> void:
	_over = true
	if top.brightness == DARK:
		finish(battle.results)
	else:
		leave(battle.results)


func close() -> void:
	view.close()
	panel.close()
	super()
