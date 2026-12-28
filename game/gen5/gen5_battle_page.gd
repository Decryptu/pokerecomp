class_name Gen5BattlePage
extends Gen4Page

## A battle of Generation 5 on both screens (`client.c`): plays each row of a [Gen5Battle], and has the touch panel answer its questions.

const TICKS: int = 2 ## In a step.
const HITS: Array[StringName] = [&"SEQ_SE_KOUKA_M", &"SEQ_SE_KOUKA_M", &"SEQ_SE_KOUKA_H", &"SEQ_SE_KOUKA_L"] ## By how strong it was: a weak point is 2.
const JINGLES := Vector2i(0x514, 0x543)
const CONFUSED_MOVE: int = 1
const PATIENCE: int = 80
const NOWHERE: int = -1
const WEAK := Vector2i(9, 48) ## Up to how much of the bar is red.
const FAINT: int = 0x23B
const BALL_THROW: int = 0x23A
const BALL_REFUSED: int = 0x23D
const HELD_ITEM: int = 0x25F
const RISE: int = 0x261
const FALL: int = 0x262
const RECALL: int = 0x26C
const COMES_IN: int = 0x26D
const DOLL_MADE: int = 0x26E
const DOLL_LOST: int = 0x26F
const HITS_BEGIN: int = 0x27E
const HITS_END: int = 0x291
const TO_CENTRE: int = 0x281
const HIDE: int = 0x285
const SHOW: int = 0x286
const TRAINER_IN: int = 0x270
const TRAINER_OUT: int = 0x271
const SWAPPED_AFTER: int = 8 ## Ticks between the two banners of abilities that change hands.
const DARK_STEPS: int = 8
const QUIET_TICKS: int = 30
const DIRECTED: int = 30 ## Ticks between the director's words and the player's turn.

var state: Gen4State
var battle: Gen5Battle
var view: Gen5BattleView
var staging: Gen5BattleStaging
var panel: Gen5BattlePanel
var audience: Gen5Audience ## In its place, for a finished film.
var mods: Gen5BattleMods
var _entrance: Gen5BattleEntrance
var _rows: Array[Dictionary] = []
var _ticked: int = 0
var _begun: bool = false
var _may_stop: bool = false
var _pad := Gen4Pad.new()
var _still_pad := Gen4Pad.new() ## The same buttons, with none that has just been pressed.


func _init(game_data: GameData, with: Gen4State, setup: Dictionary) -> void:
	super(game_data)
	state = with
	battle = Gen5Battle.new(data, setup)
	view = Gen5BattleView.new(self, battle.style, setup)
	view.trainer_classes[0] = int(setup.get("player_class", setup.get("gender", 0)))
	for client: int in range(1, view.trainer_classes.size()):
		if battle.clients[client] != null:
			view.trainer_classes[client] = int(battle.clients[client].trainer.get("class", 0))
	view.multi = battle.clients[2] != null
	view.talk.speed = int(setup.get("options", {}).get("text_speed", 1))
	staging = Gen5BattleStaging.new(view)
	if view.bare:
		audience = Gen5Audience.new(self, int(setup["film"].get("audience", 0)), int(setup["film"].get("seats", 0)))
	else:
		panel = Gen5BattlePanel.new(self)
	_entrance = Gen5BattleEntrance.new(self)
	mods = Gen5BattleMods.new(self)
	for surface: Gen4Surface in [top, bottom]:
		surface.brightness = WHITE if setup.get("white", false) else DARK


func step(pad: Gen4Pad) -> void:
	_pad = pad
	_still_pad.held = pad.held
	_still_pad.touch = pad.touch
	while _ticked < TICKS:
		_tick(pad)
		pad = _still_pad
	_ticked = 0
	mods.draw(battle.request)
	view.draw()


func halfway() -> bool:
	if _ticked == 0:
		_tick(_still_pad)
		view.draw()
	return true


func _tick(pad: Gen4Pad) -> void:
	_ticked += 1
	if not _begun:
		_begun = true
		_play()
	if audience != null:
		audience.tick()
		if _may_stop and not fading() and pad.hit(PokeButton.B):
			_stop()
	else:
		panel.tick(pad)
	_pad = pad
	view.tick(pad)


func _play() -> void:
	while not battle.over:
		_rows = battle.run()
		if audience == null and (battle.over or not _rows.is_empty() and not panel.stays(battle.request)):
			await panel.rest()
		while not _rows.is_empty():
			await _show(_next())
		if not battle.request.is_empty():
			battle.answer(await panel.ask(battle.request))
	_leave()


func _next() -> Dictionary:
	var row: Dictionary = _rows.pop_front()
	_rows = mods.hear(row) + _rows
	return row


func _show(row: Dictionary) -> void:
	var how: String = "play_" + String(row["kind"])
	if has_method("_" + how):
		_may_stop = audience != null and bool(battle.setup["film"].get("may_skip", false))
		await call("_" + how, row)
	elif _entrance.has_method(how):
		await _entrance.call(how, row)
	else:
		push_warning("Nothing shows a %s." % row["kind"])


func _leave() -> void:
	sounds.append({"kind": "fade_out_music", "frames": QUIET_TICKS})
	if top.brightness == DARK:
		finish(battle.results)
	else:
		leave(battle.results, DARK, DARK_STEPS)


func _stop() -> void: ## A finished film can be left, once it was seen.
	sounds.append({"kind": "fade_out_music", "frames": QUIET_TICKS})
	sounds.append({"kind": "stop_sounds"})
	leave({"left": true}, DARK, -DARK / TICKS)


func place(battler: int) -> int: ## Its position in the view.
	return battler if battler < 0 or battle.style == Gen5Arena.Style.SINGLE else battler + Gen5BattleStaging.FIRST


func wait(ticks: int) -> void:
	for tick: int in ticks:
		await view.stepped


func still() -> void: ## Until nothing is played, and no bar moves.
	await view.stepped
	while view.busy() or view.boxes.busy():
		await view.stepped


func tell(text: String, patience: int = PATIENCE, heard: int = 0) -> void:
	view.talk.say(text, patience)
	await view.stepped
	while view.talk.printing():
		await view.stepped
	if heard in range(JINGLES.x, JINGLES.y + 1):
		sounds.append({"kind": "fanfare", "id": heard})
	elif heard != 0:
		sound(heard)
	while view.talk.busy():
		await view.stepped


func hide_words() -> void:
	view.talk.hide()
	await view.stepped
	while view.talk.busy():
		await view.stepped


func effect(number: int, from: int = Gen5BattleView.NOBODY, to: int = Gen5BattleView.NOBODY, with: Dictionary[Gen5EffectMachine.Has, int] = {}) -> void:
	view.play(number, from, to, with)
	await still()


func answered() -> void: ## By a button or the pen.
	await view.stepped
	while not (_pad.confirmed() or _pad.touched):
		await view.stepped


func _with_scenes() -> bool: ## The option: only what cannot be told without one is shown otherwise.
	return int(battle.setup.get("options", {}).get("battle_scene", 0)) == 0


func _play_message(row: Dictionary) -> void:
	await tell(row["text"], int(row.get("frames", PATIENCE)), int(row.get("sound", 0)))
	while playing(&"fanfare"):
		await view.stepped
	if row.get("alert", false):
		await answered()


func _play_animation(row: Dictionary) -> void:
	if not _with_scenes():
		return
	var from: int = place(row["attacker"])
	var to: int = place(row["defender"])
	if row.has("hits") and int(row.get("hit", 0)) == 0:
		await effect(HITS_BEGIN, from, to)
	await hide_words()
	await effect(int(data.move(row["move"]).get("animation", row["move"])), from, to, {Gen5EffectMachine.Has.VARIANT: int(row["index"])})


func _play_hits_over(row: Dictionary) -> void:
	if _with_scenes():
		await effect(HITS_END, place(row["battler"]))


func _play_effect(row: Dictionary) -> void:
	await effect(row["effect"], place(row["from"]), place(row["to"]))


func _play_hit(row: Dictionary) -> void:
	var physical: bool = _is_physical(row["move"])
	for target: Dictionary in row["targets"]:
		_move_hp(target)
		view.blow(place(target["battler"]), physical)
	sound(HITS[row["strength"]])
	await still()


func _is_physical(move: int) -> bool:
	return int(data.move(move).get("class", 0)) == 1


func _move_hp(row: Dictionary) -> void:
	var box: Gen5BattleBox = view.boxes.of(place(row["battler"]))
	if box != null and box.shown:
		box.change_hp(row["to"])
	if view.standing(place(row["battler"])) != null:
		view.facts[place(row["battler"])]["weak"] = int(row["to"]) * WEAK.y / int(row["max"]) in range(1, WEAK.x + 1)


func _play_hp(row: Dictionary) -> void:
	_move_hp(row)
	await still()


func _play_substitute_hit(row: Dictionary) -> void:
	view.blow(place(row["battler"]), _is_physical(row["move"]))
	sound(HITS[row["strength"]])
	await still()


func _play_confusion_hit(row: Dictionary) -> void: ## Its HP come right after.
	var position: int = place(row["battler"])
	await hide_words()
	await effect(CONFUSED_MOVE, position, position)
	view.blow(position, true)
	sound(HITS[0])
	if not _rows.is_empty() and _rows[0]["kind"] == "hp":
		_move_hp(_next())
	await still()


func _play_knock_out(_row: Dictionary) -> void: ## The hit before it has shown all there is.
	pass


func _play_exp(row: Dictionary) -> void: ## A level's new values follow, once the bar is full.
	var box: Gen5BattleBox = view.boxes.of(place(row["battler"]))
	if box == null:
		return
	if int(row["to"]) == int(row["next"]) and not _rows.is_empty() and _rows[0]["kind"] == "panel":
		box.grow(_rows.pop_front()["panel"])
	else:
		box.change_exp(row["to"])
	await still()


func _play_exp_gained(_row: Dictionary) -> void: ## For whoever listens to the battle.
	pass


func _play_level_up(row: Dictionary) -> void:
	for tick: int in PATIENCE:
		if _pad.confirmed() or _pad.touched:
			break
		await view.stepped
	var gains: Array = []
	for index: int in (row["new"] as Array).size():
		gains.append(int(row["new"][index]) - int(row["old"][index]))
	view.growth.show(Gen5GrowthWindow.GAINS, gains)
	await answered()
	view.growth.show(Gen5GrowthWindow.VALUES, row["new"])
	await answered()
	view.growth.close()


func _play_panel(row: Dictionary) -> void:
	view.show_box(place(row["battler"]), row["panel"])


func _play_status(row: Dictionary) -> void:
	view.set_condition(place(row["battler"]), row["condition"])
	var box: Gen5BattleBox = view.boxes.of(place(row["battler"]))
	if box != null:
		box.set_condition(row["condition"])


func _play_stat(row: Dictionary) -> void:
	if _with_scenes():
		await effect(RISE if int(row["stages"]) > 0 else FALL, place(row["battler"]))


func _play_item_used(row: Dictionary) -> void:
	if _with_scenes():
		await effect(HELD_ITEM, place(row["battler"]))


func _play_ability(row: Dictionary) -> void:
	var banner: Gen5AbilityBanner = view.banners[int(row["battler"]) & 1]
	if row["on"]:
		banner.tell(row["number"], row["ability"], _ability_words(row["number"], row["ability"]), true)
	else:
		banner.hide_banner()
	await _shown(banner)


func _ability_words(number: int, ability: int) -> Array:
	return [battle.mons[number].shown()["nickname"], data.gen4_names(&"ability_names")[ability]]


func _shown(banner: Gen5AbilityBanner) -> void:
	await view.stepped
	while banner.busy():
		await view.stepped


func _play_ability_changed(row: Dictionary) -> void:
	var banner: Gen5AbilityBanner = view.banners[int(row["battler"]) & 1]
	var now: int = battle.mons[row["number"]].ability
	if not banner.tells(row["number"]):
		banner.tell(row["number"], int(row.get("from", now)), _ability_words(row["number"], int(row.get("from", now))), false)
		await _shown(banner)
	banner.change(row["number"], row["ability"], _ability_words(row["number"], row["ability"]))
	await _shown(banner)


func _play_abilities_swapped(row: Dictionary) -> void: ## Only foes show it to each other.
	var numbers: Array[int] = [row["number"], row["target_number"]]
	var after: Array[int] = [row["ability"], row["target_ability"]]
	var sides: Array[int] = [int(row["battler"]) & 1, int(row["target"]) & 1]
	if sides[0] == sides[1]:
		return
	for index: int in 2:
		view.banners[sides[index]].tell(numbers[index], after[1 - index], _ability_words(numbers[index], after[1 - index]), false)
		await wait(SWAPPED_AFTER)
	for index: int in 2:
		await _shown(view.banners[sides[index]])
	await wait(SWAPPED_AFTER)
	for index: int in 2:
		view.banners[sides[index]].change(numbers[index], after[index], _ability_words(numbers[index], after[index]))
		await _shown(view.banners[sides[index]])


func _play_faint(row: Dictionary) -> void:
	var position: int = place(row["battler"])
	view.show_box(position, {})
	await effect(FAINT, position)
	view.remove(position)


func _play_recall(row: Dictionary) -> void:
	var position: int = place(row["battler"])
	var how: int = int(row["effect"])
	if how != NOWHERE and view.standing(position) != null:
		await effect(how if how != 0 else RECALL, position)
	view.show_box(position, {})
	view.remove(position)


func _play_send_out(row: Dictionary) -> void:
	var position: int = place(row["battler"])
	view.add(position, row["mon"])
	await effect(COMES_IN, position)
	view.show_box(position, row["panel"])


func _play_party_gauge(row: Dictionary) -> void: ## Outside of a battle's beginning.
	if row["shown"]:
		view.boxes.show_balls(int(row["client"]) & 1, row["balls"])
		await still()
	else:
		view.boxes.hide_balls(int(row["client"]) & 1)


func _play_swap(row: Dictionary) -> void:
	await still()
	await staging.swap(place(row["battler"]), place(row["target"]))


func _play_rotation(row: Dictionary) -> void:
	await still()
	await staging.turn(int(row["client"]) & 1, Gen5BattleStaging.Way.SECOND if int(row["turned"]) == 2 else Gen5BattleStaging.Way.THIRD)


func _play_to_centre(row: Dictionary) -> void:
	await effect(TO_CENTRE)
	for battler: int in row["battlers"]:
		await staging.swap(place(battler), place(2 + (battler & 1)))


func _play_form(row: Dictionary) -> void:
	await staging.change(place(row["battler"]), row["mon"])


func _play_transform(row: Dictionary) -> void:
	await staging.change(place(row["battler"]), row["mon"])


func _play_illusion_broken(row: Dictionary) -> void:
	var position: int = place(row["battler"])
	view.show_box(position, {})
	await staging.change(position, row["mon"])
	view.show_box(position, row["panel"])


func _play_substitute(row: Dictionary) -> void:
	await effect(DOLL_MADE if row["on"] else DOLL_LOST, place(row["battler"]))


func _play_visible(row: Dictionary) -> void:
	var position: int = place(row["battler"])
	if view.standing(position) != null and view.hidden(position) == bool(row["on"]):
		await effect(SHOW if row["on"] else HIDE, position)


func _play_weather(row: Dictionary) -> void:
	if int(row["effect"]) != 0:
		await effect(row["effect"])


func _play_ball_throw(row: Dictionary) -> void:
	var position: int = place(row["battler"])
	if row.get("blocked", false):
		await effect(BALL_REFUSED, position, Gen5BattleView.NOBODY, {Gen5EffectMachine.Has.ITEM: row["item"]})
		return
	await effect(BALL_THROW, 0, position, {
		Gen5EffectMachine.Has.ITEM: row["item"], Gen5EffectMachine.Has.SHAKES: row["shakes"], Gen5EffectMachine.Has.CAUGHT: int(row["caught"]),
		Gen5EffectMachine.Has.CRITICAL: int(row["critical"])})


func _play_trainer(row: Dictionary) -> void: ## One speaks as they come.
	if row["act"] == "slide_out":
		await still()
		await effect(TRAINER_OUT)
		return
	view.put_trainer(Gen5BattleEntrance.ALONE, row["class"])
	if row["act"] == "slide_in":
		view.play(TRAINER_IN)
	else:
		view.play_trainer(Gen5BattleEntrance.ALONE, 1)


func _play_shown_choice(row: Dictionary) -> void:
	await panel.show_how(row["request"])
	if _rows[0]["kind"] != "shown_choice":
		await panel.rest()


func _play_music(row: Dictionary) -> void: ## The ball of one just caught has waited for its tune to end.
	view.machine.go_on()
	view.sing(row["id"])
	while battle.type == Gen5BattleIds.TUTORIAL and playing(&"music"):
		await view.stepped


func _play_bag(row: Dictionary) -> void:
	Gen4Bag.remove(data, state, row["item"], -int(row["change"]))


func _play_take(row: Dictionary) -> void: ## The director speaks right after.
	view.takes.clap(row["turn"])
	while view.takes.busy():
		await view.stepped
	await _show(_rows.pop_front())
	await wait(DIRECTED)
	view.takes.count(row["limit"], row["turn"])


func _play_place(row: Dictionary) -> void:
	var fade: Gen5Fade = view.arena.fades[1]
	await _fade_through(fade, 0, Gen5Fade.WHOLE)
	view.arena.change_scenery(row["background"])
	await _fade_through(fade, Gen5Fade.WHOLE, 0)


func _fade_through(fade: Gen5Fade, from: int, to: int) -> void:
	fade.start(from, to, 0, Vector3i.ZERO)
	while fade.running:
		await view.stepped


func _play_audience(row: Dictionary) -> void:
	if row.has("leaves"):
		audience.lose()
		battle.setup["film"]["seats"] = audience.seats
	else:
		audience.react(row["act"])


func _play_cut_in(row: Dictionary) -> void:
	await Gen5FilmCutIn.new(self, row).play()


func _play_blackout(_row: Dictionary) -> void:
	await hide_words()


func _play_end(_row: Dictionary) -> void:
	pass


func close() -> void:
	view.close()
	if panel != null:
		panel.close()
	super()
