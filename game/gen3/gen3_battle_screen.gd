class_name Gen3BattleScreen
extends Gen3Screen # The battle as the player sees it: plays [member engine]'s events in order as steps over a [Gen3BattleScene], and answers its requests.

const ENGINE_PATH: String = "res://game/gen3/gen3_battle.gd"
const EVENTS: Dictionary = {
	"intro": "_intro", "message": "_message", "trainer_slide": "_trainer_slide", "party_summary": "_party_summary", "send_out": "_send_out", "recall": "_recall", "faint": "_faint",
	"wild_appear": "_wild_appear", "move_animation": "_move_animation", "animation": "_animation", "status_animation": "_status_animation", "hit": "_hit", "sound": "_sound", "cry": "_cry",
	"fanfare": "_fanfare", "music": "_music", "hp": "_hp", "status": "_status", "substitute": "_substitute", "transform": "_transform", "form": "_form", "invisible": "_invisible",
	"exp": "_exp", "level_up": "_level_up", "healthbox": "_healthbox", "ball_throw": "_ball_throw", "caught": "_caught", "dex_page": "_dex_page", "end": "_end", "pause": "_rest", "demonstrate": "_demonstrate",
	"referee_box": "_referee_box", "referee": "_referee_line", "judgment": "_judgment", "volume": "_volume",
}
const GROUPED: Array[String] = ["send_out", "wild_appear", "party_summary", "trainer_slide"] # Consecutive ones of a kind run side by side.
const PATIENCE: int = 1800 # Frames a step may take before it is given up.
const TURNOVER: int = 512 # Steps one frame may finish.
const IDLE_LIMIT: int = 60 # Advances without an event or a request before the battle is taken as over.
const FAINT_PAUSE: int = 64 # What stands for the length of a cry, which nothing here knows.
const SUMMARY_FRAMES: int = 93
const EXP_DELAY: int = 13
const LOW_HP_SOUND: int = 90
const EXP_SOUND: int = 33
const FAINT_SOUND: int = 16
const HIT_SOUNDS: Dictionary = {"normal": 13, "super": 14, "weak": 12}
const HIT_FRAMES: int = 32
const BOX_FRAMES: int = 21
const CRY_MODES: Dictionary = {"normal": 0, "doubles": 1, "faint": 5, "weak": 11, "weak_doubles": 12} # `CRY_MODE_*`; a faint's also waits.
const DARK: int = 0x2108 # `RGB(8, 8, 8)`.
const SHOWS: Array[String] = ["", "status", "switch", "catching"] # [Gen3PokedudeShow]'s, by lesson.

var data: GameData
var setup: Dictionary
var engine: Object
var scene: Gen3BattleScene
var open_screen := Callable(): # `func(name: StringName, options: Dictionary) -> Gen3Screen`: party, bag, summary, naming and dex pages.
	set(value):
		open_screen = value
		if input != null:
			input.open_screen = value
var input: Gen3BattleInput
var opening: Gen3BattleIntro
var show: Gen3BattleShow
var tutor: Gen3BattleTutor
var referee: Gen3BattleReferee
var mods: Gen3BattleMods
var _events: Array = []
var _steps: Array[Callable] = []
var _age: int = 0
var _idle: int = 0
var _asking: bool = false
var _held: Array[int] = []
var _pressed: Array[int] = []
var _speed: int = 4
var _dark: int = 0 # Sixteenths of black over the finished picture.
var _shade: Image
var _leaving: bool = false # B is out of a lesson of the Poké Dude's at any time.


func _init(game_data: GameData, battle_setup: Dictionary, battle: Object = null) -> void:
	data = game_data
	setup = battle_setup
	engine = battle
	if engine == null and ResourceLoader.exists(ENGINE_PATH):
		engine = (load(ENGINE_PATH) as GDScript).new(data, setup)
	scene = Gen3BattleScene.new(data, setup)
	opening = Gen3BattleIntro.new(scene)
	show = Gen3BattleShow.new(scene, opening)
	tutor = Gen3BattleTutor.new(scene)
	referee = Gen3BattleReferee.new(scene)
	input = Gen3BattleInput.new(scene, engine)
	mods = Gen3BattleMods.new(scene, engine)
	var options: Dictionary = setup.get("options", {})
	open_screen = setup.get("open_screen", Callable())
	show.animations = bool(options.get("scene", true))
	_speed = int(Gen3Printer.SPEEDS[scene.engine][clampi(int(options.get("text_speed", 1)), 0, 2)])
	opening.prepare()
	scene.box.blank()
	scene.box.printer.auto = setup.has("pokedude")


func frame(held: Array[int], pressed: Array[int]) -> void:
	if finished:
		return
	if _leaving:
		if _darken(1):
			_quit()
		return
	_held = held
	_pressed = pressed
	if input.nested == null:
		_advance()
	if finished:
		return
	if _asking or input.nested != null:
		input.frame(held, pressed)
		if input.nested != null or finished:
			return
		if _asking and input.answer() != null:
			_asking = false
			engine.call("answer", input.answer())
	scene.frame()
	var printer: Object = tutor if tutor.shown else referee.printer if referee.shown else scene.box
	if printer.frame(PokeButton.A in held or PokeButton.B in held, PokeButton.A in pressed or PokeButton.B in pressed):
		scene.sound(Gen3BattleInput.SELECT_SOUND)
	_low_hp()
	_leaving = setup.has("pokedude") and PokeButton.B in held


func picture() -> Image:
	if input != null and input.nested != null:
		return input.nested.picture()
	if finished:
		return Gen3Canvas.solid(Gen3Canvas.SIZE, Gen3FieldVram.rgba(0))
	return _finish(scene.picture())


func covered() -> bool: # By a page of its own, or done.
	return finished or input.nested != null


func overlay_picture() -> Image: # [method picture] over a place someone else draws.
	return _finish(scene.overlay_picture())


func _finish(out: Image) -> Image:
	mods.draw(out, input)
	if _dark > 0:
		out.blend_rect(Gen3Canvas.solid(Gen3Canvas.SIZE, mini(_dark * 16, 255) << 24), Rect2i(Vector2i.ZERO, Gen3Canvas.SIZE), Vector2i.ZERO)
	return out


func help_context() -> int: # A battle's bag, party and summary leave it alone.
	if input.nested is Gen3NamingScreen:
		return input.nested.help_context()
	var flags: int = int(setup.get("flags", 0))
	if flags & Gen3BattleSetup.TRAINER != 0:
		return Gen3HelpTopics.Context.DOUBLE_BATTLE if flags & Gen3BattleSetup.DOUBLE != 0 else Gen3HelpTopics.Context.TRAINER_BATTLE
	return Gen3HelpTopics.Context.SAFARI_BATTLE if flags & Gen3BattleSetup.SAFARI != 0 else Gen3HelpTopics.Context.WILD_BATTLE


func take_sounds() -> Array[Dictionary]:
	var out: Array[Dictionary] = super()
	if scene != null:
		out.append_array(scene.sounds)
		scene.sounds = []
	return out


func finish(answer: Dictionary = {}) -> void:
	super(answer)
	sounds.append_array(scene.sounds)
	scene.sounds = []
	_steps.clear()
	input.close()
	scene.close()


func _advance() -> void:
	for turn: int in TURNOVER:
		if finished or _asking or input.nested != null:
			return
		if _steps.is_empty():
			if not _next():
				return
		elif bool(_steps[0].call()):
			_steps.pop_front()
			_age = 0
		else:
			_age += int(not _prompting())
			if _age > PATIENCE:
				_give_up()
			return


func _prompting() -> bool: # On the player to press a button, however long that takes.
	return tutor.waiting() if tutor.shown else (referee.printer if referee.shown else scene.box.printer).waiting()


func _give_up() -> void: # No step may hold the battle for ever.
	push_warning("Battle step %s never ended." % _steps[0].get_method())
	_steps.pop_front()
	_age = 0


func _next() -> bool: # Turns the next events into steps, or a request into its menu; false ends the frame's work.
	if not _events.is_empty():
		var batch: Array = [_events.pop_front()]
		var kind: String = String(batch[0].get("kind", ""))
		while kind in GROUPED and not _events.is_empty() and String(_events[0].get("kind", "")) == kind:
			batch.append(_events.pop_front())
		for index: int in batch.size():
			_events = mods.hear(batch[index]) + _events
		if EVENTS.has(kind):
			_start(batch, kind)
		return true
	var request: Dictionary = engine.get("request") if engine != null and engine.get("request") is Dictionary else {}
	if not request.is_empty():
		_asking = true
		_idle = 0
		input.begin(request)
		return false
	if engine == null or bool(engine.get("finished")) or _idle > IDLE_LIMIT:
		finish({"outcome": int(engine.get("outcome")) if engine != null else 0, "results": engine.get("results") if engine != null else {}})
		return false
	_events = (engine.call("advance") as Array).duplicate()
	_idle = _idle + 1 if _events.is_empty() else 0
	return not _events.is_empty()


func _start(batch: Array, kind: String) -> void:
	var lists: Array = []
	for event: Dictionary in batch:
		lists.append(call(EVENTS[kind], event))
	if lists.size() == 1:
		_steps.append_array(lists[0])
	else:
		_steps.append(_together(lists))


static func _together(lists: Array) -> Callable: # Runs lists of steps side by side until all are through.
	return func() -> bool:
		for list: Array in lists:
			while not list.is_empty() and bool(list[0].call()):
				list.pop_front()
		return lists.all(func(list: Array) -> bool: return list.is_empty())


static func _wait(frames: int) -> Callable:
	var clock: Array[int] = [frames]
	return func() -> bool:
		clock[0] -= 1
		return clock[0] < 0


static func _once(act: Callable) -> Callable:
	return func() -> bool:
		act.call()
		return true


func _view(battler: int) -> Gen3BattlerView:
	return scene.mons.views[clampi(battler, 0, 3)]


func _is_out(battler: int) -> bool:
	return battler >= 0 and battler < scene.mons.count() and _view(battler).present


func _intro(event: Dictionary) -> Array[Callable]: # `BattleIntroPrepareBackgroundSlide` to `BattleIntroDrawTrainersOrMonsSprites`.
	var wild: bool = bool(event.get("wild", String(setup.get("kind", "wild")) == "wild"))
	return [_once(func() -> void:
		opening.enter_trainer(0, 0, true)
		if scene.flags & Gen3BattleScene.INGAME_PARTNER != 0:
			opening.enter_trainer(0, 1, true)
		for battler: int in range(1, scene.mons.count(), 2) if wild else []:
			_slide_wild(battler, (event.get("mons", {}) as Dictionary).get(battler, engine.call("mon", battler)))
		if not wild:
			opening.enter_trainer(1, 0, true)
			if scene.flags & Gen3BattleScene.TWO_OPPONENTS != 0:
				opening.enter_trainer(1, 1, true)
		opening.slide()), func() -> bool: return not opening.sliding() and not _anything_arriving()]


func _anything_arriving() -> bool:
	for key: Vector2i in scene.trainers:
		if opening.trainer_moving(key.x, key.y):
			return true
	return scene.mons.views.any(func(view: Gen3BattlerView) -> bool: return view.present and scene.mons.sprite(view.battler).x2 != 0)


func _slide_wild(battler: int, mon: Dictionary) -> void: # `SpriteCB_WildMon`.
	var sprite: Gen3BattleSprite = scene.mons.enter(battler, mon)
	sprite.invisible = false
	sprite.x2 = -Gen3BattleIntro.OFFSCREEN
	scene.stage.palette.blend(Gen3Palette.OBJ_OFFSET + battler * 16, 16, 10, DARK)
	sprite.callback = func(moved: Gen3BattleSprite) -> void:
		if not scene.sliding:
			moved.x2 += 2
			if moved.x2 == 0:
				moved.callback = Callable()


func _wild_appear(event: Dictionary) -> Array[Callable]: # `SpriteCB_WildMonShowHealthbox`.
	var battler: int = int(event["battler"])
	return [_once(func() -> void:
		if not _is_out(battler):
			_slide_wild(battler, event["mon"])
			scene.mons.sprite(battler).x2 = 0
		_view(battler).mon = event.get("mon", _view(battler).mon)
		_show_healthbox(battler)
		_undarken(battler)), func() -> bool: return not scene.healthboxes_sliding() and scene.mons.sprite(battler).anim.ended] + show.shiny(battler)


func _undarken(battler: int) -> void:
	var at: int = Gen3Palette.OBJ_OFFSET + battler * 16
	var left: Array[int] = [10]
	scene.stage.create_task(func(id: int) -> void:
		left[0] -= 1
		scene.stage.palette.blend(at, 16, maxi(left[0], 0), DARK)
		if left[0] <= 0:
			scene.stage.destroy_task(id)
			_arrive(battler), 3)


func _arrive(battler: int) -> void: # `BattleAnimateFrontSprite`.
	var sprite: Gen3BattleSprite = scene.mons.sprite(battler)
	if scene.mons.enters_moving(battler):
		sprite.start_anim(1)
	scene.cry(scene.mons.species(battler), 0, -64 if battler & 1 == 0 else 63)


func _show_healthbox(battler: int) -> void:
	scene.add_healthbox(battler)
	_redraw(battler)
	scene.slide_healthbox(battler)


func _redraw(battler: int) -> void:
	var view: Gen3BattlerView = _view(battler)
	if view.healthbox == null:
		return
	if scene.flags & Gen3BattleScene.SAFARI != 0 and battler == 0:
		view.healthbox.draw_safari(int(view.mon.get("safari_balls", 0)))
	else:
		view.healthbox.draw(view.mon)


func _message(event: Dictionary) -> Array[Callable]:
	var text: PackedByteArray = Gen3Text.encode(String(event.get("text", "")))
	if bool(event.get("tutor", false)):
		return tutor.say(text, _speed, int(event.get("focus", -1)), _events.is_empty() or not bool(_events[0].get("tutor", false)))
	return [_once(func() -> void: scene.box.print_message(text, _speed, false, StringName(event.get("font", Gen3Font.NORMAL)))), func() -> bool: return scene.box.printer.done(), _wait(int(event.get("wait", 0)))]


func _referee_box(event: Dictionary) -> Array[Callable]:
	return referee.box(bool(event["shown"]))


func _referee_line(event: Dictionary) -> Array[Callable]:
	return referee.say(Gen3Text.encode(String(event["text"])), _speed)


func _judgment(event: Dictionary) -> Array[Callable]:
	return referee.judge(event)


func _volume(event: Dictionary) -> Array[Callable]:
	return [_once(func() -> void: scene.sounds.append({"kind": "music_volume", "volume": int(event["level"])}))]


func _trainer_slide(event: Dictionary) -> Array[Callable]:
	var side: int = int(event.get("side", 1))
	var index: int = int(event.get("trainer", 0))
	var enters: bool = bool(event.get("in", true))
	return [_once(func() -> void:
		if enters:
			opening.enter_trainer(side, index, false)
		else:
			opening.leave_trainer(side, index)), func() -> bool: return not opening.trainer_moving(side, index)]


func _party_summary(event: Dictionary) -> Array[Callable]:
	var side: int = int(event.get("side", 0))
	if not bool(event.get("shown", true)):
		return [_once(func() -> void: opening.hide_summary(side))]
	var first: bool = not scene.mons.views.any(func(view: Gen3BattlerView) -> bool: return view.present and view.healthbox != null)
	return [_once(func() -> void: opening.show_summary(side, event.get("states", []), first)), _wait(SUMMARY_FRAMES)]


func _send_out(event: Dictionary) -> Array[Callable]:
	input.forget(int(event["battler"]))
	return show.send_out(event, _show_healthbox)


func _recall(event: Dictionary) -> Array[Callable]:
	var out: Array[Callable] = show.recall(int(event["battler"]))
	out.append(_once(_leave.bind(int(event["battler"]))))
	return out


func _leave(battler: int) -> void:
	var view: Gen3BattlerView = _view(battler)
	if view.healthbox != null:
		view.healthbox.destroy()
		view.healthbox = null
	scene.end_bounce(battler, &"mon")
	view.leave()
	scene.mons.leave(battler)


func _faint(event: Dictionary) -> Array[Callable]: # `PlayerHandleFaintAnimation` and `SpriteCB_FaintOpponentMon`.
	var battler: int = int(event["battler"])
	if not _is_out(battler):
		return []
	var sprite: Gen3BattleSprite = scene.mons.sprite(battler)
	var clock: Array[int] = [0]
	var out: Array[Callable] = show.step_out(battler)
	out.append_array([_once(func() -> void: scene.sound(FAINT_SOUND)), _sink.bind(sprite, battler, clock), _once(_leave.bind(battler))])
	return out


func _sink(sprite: Gen3BattleSprite, battler: int, clock: Array[int]) -> bool:
	if battler & 1 == 0:
		sprite.y2 += 5
		return sprite.y + sprite.y2 > 160
	clock[0] += 1
	var rows: int = 8 - scene.mons.y_delta(battler) / 8 - (clock[0] >> 1)
	if clock[0] & 1 == 0:
		sprite.y2 += 8
		sprite.cut = maxi(rows, 0) * 8
	return rows <= 0


func _move_animation(event: Dictionary) -> Array[Callable]:
	return show.move(event)


func _animation(event: Dictionary) -> Array[Callable]:
	return show.general(event)


func _status_animation(event: Dictionary) -> Array[Callable]:
	return show.status(event)


func _ball_throw(event: Dictionary) -> Array[Callable]:
	return show.throw_ball(event)


func _hit(event: Dictionary) -> Array[Callable]: # `DoHitAnimBlinkSpriteEffect`, the healthbox shaking beside it.
	var battler: int = int(event["battler"])
	if not _is_out(battler):
		return []
	var sprite: Gen3BattleSprite = scene.mons.sprite(battler)
	var clock: Array[int] = [0]
	var effect: String = String(event.get("effect", ""))
	return [_once(func() -> void:
		if HIT_SOUNDS.has(effect):
			scene.sound(HIT_SOUNDS[effect])
		_shake_box(battler)), func() -> bool:
			clock[0] += 1
			if clock[0] > HIT_FRAMES or _view(battler).invisible:
				sprite.invisible = _view(battler).invisible
				return true
			if clock[0] % 4 == 1:
				sprite.invisible = not sprite.invisible
			return false]


func _shake_box(battler: int) -> void: # `DoHitAnimHealthboxEffect`.
	var healthbox: Gen3Healthbox = _view(battler).healthbox
	if healthbox == null:
		return
	var clock: Array[int] = [0]
	scene.stage.create_task(func(id: int) -> void:
		clock[0] += 1
		healthbox.main.y2 = 0 if clock[0] >= BOX_FRAMES else (1 if clock[0] & 1 == 1 else -1)
		healthbox.place()
		if clock[0] >= BOX_FRAMES:
			scene.stage.destroy_task(id), 10)


func _sound(event: Dictionary) -> Array[Callable]:
	return [_once(func() -> void: scene.raw_sound(int(event.get("id", 0))))]


func _cry(event: Dictionary) -> Array[Callable]:
	var mode: Variant = event.get("mode", 0)
	var number: int = int(CRY_MODES.get(mode, 0)) if mode is String or mode is StringName else int(mode)
	return [_once(func() -> void: scene.sounds.append({"kind": "cry", "species": int(event.get("species", 0)), "mode": number})), _wait(FAINT_PAUSE if number == CRY_MODES["faint"] else 0)]


func _rest(event: Dictionary) -> Array[Callable]:
	return [_wait(int(event.get("frames", 0)))]


func _fanfare(event: Dictionary) -> Array[Callable]:
	return [_once(func() -> void: scene.sounds.append({"kind": "fanfare", "id": int(event.get("id", 0))}))]


func _music(event: Dictionary) -> Array[Callable]:
	return [_once(func() -> void: scene.sounds.append({"kind": "music", "id": int(event.get("id", 0))}))]


func _hp(event: Dictionary) -> Array[Callable]:
	var battler: int = int(event["battler"])
	var healthbox: Gen3Healthbox = _view(battler).healthbox
	if healthbox == null:
		return []
	return [_once(func() -> void: healthbox.start_hp(int(event["from"]), int(event["to"]))), func() -> bool: return not healthbox.step_hp(), _once(func() -> void:
		_view(battler).mon["hp"] = int(event["to"])
		healthbox.set_hp_text(int(event["to"])))]


func _status(event: Dictionary) -> Array[Callable]:
	return [_once(func() -> void:
		_view(int(event["battler"])).mon["status"] = int(event.get("status", 0))
		if _view(int(event["battler"])).healthbox != null:
			_view(int(event["battler"])).healthbox.set_status(int(event.get("status", 0))))]


func _healthbox(event: Dictionary) -> Array[Callable]:
	return [_once(func() -> void:
		var battler: int = int(event["battler"])
		_view(battler).mon = event["mon"]
		if _view(battler).healthbox == null:
			_show_healthbox(battler)
		else:
			_redraw(battler))]


func _substitute(event: Dictionary) -> Array[Callable]:
	return show.substitute(event)


func _transform(event: Dictionary) -> Array[Callable]:
	var battler: int = int(event["battler"])
	return [_once(func() -> void: scene.mons.change_species(battler, battler, data.gen3_species_id(int(event["species"])), int(event.get("personality", 0))))] if _is_out(battler) else []


func _form(event: Dictionary) -> Array[Callable]:
	var battler: int = int(event["battler"])
	return [_once(func() -> void: scene.mons.change_form(battler, int(event.get("form", 0))))] if _is_out(battler) else []


func _invisible(event: Dictionary) -> Array[Callable]:
	var battler: int = int(event["battler"])
	return [_once(func() -> void:
		_view(battler).invisible = bool(event.get("hidden", true))
		scene.mons.sprite(battler).invisible = _view(battler).invisible)] if _is_out(battler) else []


func _exp(event: Dictionary) -> Array[Callable]: # `Task_GiveExpWithExpBar`, within one level.
	var battler: int = int(event.get("battler", -1))
	var healthbox: Gen3Healthbox = _view(battler).healthbox if _is_out(battler) else null
	var floor_exp: int = int(event.get("floor", 0))
	var span: int = maxi(int(event.get("next", 1)) - floor_exp, 1)
	var rises: bool = int(event["to"]) >= int(event.get("next", 1))
	var out: Array[Callable] = []
	if healthbox != null and not scene.is_double():
		out.append(_once(func() -> void:
			healthbox.start_exp(int(event["from"]) - floor_exp, int(event["to"]) - floor_exp, span)
			scene.sound(EXP_SOUND)))
		out.append(_wait(EXP_DELAY))
		out.append(func() -> bool: return not healthbox.step_exp())
		out.append(_once(func() -> void: scene.sounds.append({"kind": "stop", "id": EXP_SOUND if scene.engine != &"firered" else EXP_SOUND - 6})))
	if healthbox != null:
		out.append(_once(func() -> void: _view(battler).mon.merge({"exp": int(event["to"]), "exp_floor": floor_exp, "exp_next": int(event.get("next", 1))}, true)))
	if healthbox != null and rises:
		out.append_array(_rise(battler, int(event.get("level", 1)) + 1))
	return out


func _rise(battler: int, level: int) -> Array[Callable]: # `Task_LaunchLvlUpAnim` and `Task_UpdateLvlInHealthbox`.
	var out: Array[Callable] = show.level_up(battler)
	out.append(_once(func() -> void:
		var mon: Dictionary = _view(battler).mon
		mon["level"] = level
		mon["exp_floor"] = int(mon["exp"])
		mon["exp_next"] = int(mon["exp"]) + 1
		_redraw(battler)))
	return out


func _level_up(event: Dictionary) -> Array[Callable]: # `Cmd_drawlvlupbox`.
	var battler: int = int(event.get("battler", -1))
	var old: Array = event.get("old", [])
	var new: Array = event.get("new", [])
	var out: Array[Callable] = []
	if old.size() < 6 or new.size() < 6:
		return out
	if _is_out(battler):
		out.append(_once(func() -> void:
			var mon: Dictionary = _view(battler).mon
			mon["level"] = int(event.get("level", mon.get("level", 1)))
			mon["hp"] = int(mon["hp"]) + int(new[0]) - int(mon["max_hp"])
			mon["max_hp"] = int(new[0])
			_redraw(battler)))
	for gains: bool in [true, false]:
		out.append(_once(func() -> void: scene.box.level_up(old, new, gains)))
		out.append(_wait(1))
		out.append(_pressed_any)
	out.append(_once(func() -> void: scene.box.clear_popups()))
	return out


func _pressed_any() -> bool:
	_age = 0
	if _pressed.is_empty():
		return false
	scene.sound(Gen3BattleInput.SELECT_SOUND)
	return true


func _caught(_event: Dictionary) -> Array[Callable]:
	return [show.settled]


func _dex_page(event: Dictionary) -> Array[Callable]: # `Cmd_displaydexinfo`: a species caught for the first time.
	return [show.settled, _once(func() -> void: input.show_page(&"pokedex", {"new_species": int(event["species"]), "mon": event["mon"]},
		func(_answer: Dictionary) -> void: scene.show_caught(event["mon"])))]


func _end(_event: Dictionary) -> Array[Callable]: # `HandleEndTurn_FinishBattle`'s fade.
	return [show.settled, _darken.bind(1)]


func _darken(step: int) -> bool: # True once the picture is all black, or lit again.
	_dark = clampi(_dark + step, 0, 16)
	return _dark == (16 if step > 0 else 0)


func _quit() -> void:
	finish({"outcome": Gen3TrainerBattle.Outcome.DREW, "results": {}})


func _demonstrate(event: Dictionary) -> Array[Callable]: # The Poké Dude's choice, made before the player's eyes.
	if event["menu"] in ["action", "move"]:
		return [_once(input.demonstrate.bind(event)), func() -> bool:
			input.frame([], [])
			return input.answer() != null]
	var watched: Callable = func(answer: Dictionary) -> void:
		if answer.get("action", "") == "quit":
			_quit()
	return [_darken.bind(1), _once(input.show_page.bind(&"pokedude_show", {"show": SHOWS[event["lesson"]], "party": event["party"], "active": [int(_view(0).mon.get("party_index", 0))]}, watched)), _darken.bind(-1)]


func _low_hp() -> void: # `HandleLowHpMusicChange`: one alarm for as long as any of the player's bars is red.
	var low: bool = false
	for battler: int in [0, 2]:
		var view: Gen3BattlerView = _view(battler)
		var most: int = maxi(int(view.mon.get("max_hp", 1)), 1)
		var filled: int = int(view.mon.get("hp", 0)) * Gen3Healthbox.HP_PIXELS / most
		low = low or view.present and view.healthbox != null and int(view.mon.get("hp", 0)) > 0 and filled <= Gen3Healthbox.HP_PIXELS / 5
	if low != _view(0).low_hp:
		_view(0).low_hp = low
		var id: int = LOW_HP_SOUND if scene.engine != &"firered" else LOW_HP_SOUND - 7
		scene.sounds.append({"kind": "sound" if low else "stop", "id": id})
