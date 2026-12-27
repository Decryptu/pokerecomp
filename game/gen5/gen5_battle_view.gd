class_name Gen5BattleView
extends RefCounted

## What a battle of Generation 5 shows on its upper screen: the arena and who fights there, whatever
## [Gen5EffectMachine] plays, the blinks of whoever is hit, an idle camera and the song of a battle that
## goes badly (`btlv_effect.c`).

signal stepped

enum Idle { NEVER, COMMAND, MESSAGE, PLAYBACK } ## Who the camera moves by itself for.
const NOBODY: int = Gen5EffectTargets.NONE
const TRAINERS: int = 8
const CAMERA_RESET: int = 0x236
const IDLES: Array[int] = [0x235, 0x24C, 0x24D, 0x24E, 0x24F, 0x250]
const IDLE_OVER: int = 0x252
const IDLE_TICKS: int = 900
const BLOW_BLINKS: int = 3
const BLOW_TICKS: int = 3
const BLOWN: Dictionary[bool, Vector3i] = {true: Vector3i(2, 2, 2), false: Vector3i(24, 24, 24)} ## By whether the move was physical.
const PALE := Vector3i(31, 31, 31)
const DANGER: StringName = &"SEQ_BGM_BATTLEPINCH"
const DANGER_COMES: int = 8 ## Ticks the song takes to give way,
const DANGER_ENDS: int = 24 ## and to come back.
const CONDITIONS: Array[StringName] = [&"", &"paralysis", &"sleep", &"freeze", &"burn", &"poison", &"poison"]

var page: Gen4Page
var data: GameData
var files: Gen4Files
var arena: Gen5Arena
var backcloth: Gen5Backcloth
var machine: Gen5EffectMachine
var boxes: Gen5BattleBoxes
var talk: Gen5BattleTalk
var growth: Gen5GrowthWindow
var banners: Array[Gen5AbilityBanner] = []
var facts: Array[Dictionary] = [] ## By position: species, form, weight, shiny, floats, of_n, famous, ball, substitute, status, weak, physical.
var trainer_classes: Array[int] = [0, 0, 0, 0]
var multi: bool = false
var wild: bool = false
var idle: Idle = Idle.NEVER
var tasks: int = 0 ## What [Gen5BattleStaging] is about.
var calm: bool = false ## The song is no longer the battle's.
var _queue: Array[Callable] = [] ## Effects asked for while another was shown.
var _blows: Dictionary[int, int] = {} ## By position, ticks since.
var _endangered: bool = false
var _idle_ticks: int = 0
var _idle_last: int = -1
var _acting: Dictionary[int, bool] = {} ## The trainers whose motion has not come to its end.


func _init(shown_on: Gen4Page, style: int, place: Dictionary) -> void:
	page = shown_on
	data = page.data
	files = page.files
	arena = Gen5Arena.new(data, style, place)
	backcloth = Gen5Backcloth.new(files)
	arena.add_child(backcloth)
	page.scenes[0] = arena
	page.top.backdrop = false
	facts.resize(arena.fighters.size())
	for index: int in facts.size():
		facts[index] = {}
	machine = Gen5EffectMachine.new(self)
	boxes = Gen5BattleBoxes.new(page, style)
	talk = Gen5BattleTalk.new(page)
	growth = Gen5GrowthWindow.new(page)
	for side: int in 2:
		banners.append(Gen5AbilityBanner.new(page, side))


# --- Who is there ---------------------------------------------------------------------------------------------------

func standing(position: int) -> Gen5Fighter:
	return arena.fighters[position] if position >= 0 and position < arena.fighters.size() else null


func hidden(position: int) -> bool:
	var fighter: Gen5Fighter = standing(position)
	return fighter != null and not fighter.visible


func fact(position: int, name: StringName) -> int:
	var fighter: Gen5Fighter = standing(position)
	if fighter == null:
		return 0
	return fighter.puppet.rig.stops if name == &"stops" else int(facts[position].get(name, 0))


func add(position: int, looks: Dictionary) -> void: ## [param looks]: species, form, gender, shiny, personality, ball and what else [member facts] has.
	know(position, looks)
	var fighter: Gen5Fighter = arena.put(position, rig(position), looks["species"])
	fighter.flat = true
	if looks.get("substitute", false):
		set_doll(position, true, true)
	if looks.get("hidden", false):
		fighter.visible = false


func know(position: int, looks: Dictionary) -> void:
	var record: Dictionary = data.species(looks["species"])
	facts[position] = looks.merged({"weight": record.get("weight", 0), "floats": record.get("no_bounce", false)}, true)


func set_condition(position: int, condition: int) -> void: ## As [method Gen5BattleBox.set_condition].
	if standing(position) != null:
		facts[position]["status"] = CONDITIONS[condition]


func rig(position: int) -> Gen5Rig:
	var looks: Dictionary = facts[position]
	return Gen5Pics.rig_of(data, looks["species"], looks.get("gender", 0), position & 1 == 0, looks.get("shiny", false), looks.get("form", 0), looks.get("personality", 0))


func remove(position: int) -> void:
	arena.remove(position)
	facts[position] = {}
	_acting.erase(position)


func set_doll(position: int, on: bool, remember: bool) -> void:
	standing(position).show_rig(Gen5Pics.doll(data, position & 1 == 0) if on else rig(position))
	if remember:
		facts[position]["substitute"] = on


func transform(position: int, into: int) -> void:
	if standing(position) == null or standing(into) == null:
		return
	for name: String in ["species", "form", "gender", "shiny", "personality", "weight", "floats"]:
		facts[position][name] = facts[into].get(name, 0)
	standing(position).show_rig(rig(position))


func put_trainer(position: int, trainer_class: int, at: Vector3i = Vector3i.ZERO) -> void:
	var fighter: Gen5Fighter = arena.put(position, Gen5Pics.trainer(data, trainer_class, position & 1 == 0))
	fighter.puppet.speed = 0
	if at != Vector3i.ZERO:
		fighter.at = at


func play_trainer(position: int, act: int) -> void:
	var fighter: Gen5Fighter = standing(position)
	if fighter == null or act >= fighter.puppet.acts():
		return
	fighter.puppet.play(act)
	fighter.puppet.speed = NdsTrack.ONE
	_acting[position] = true
	fighter.puppet.ended = func() -> void: _acting.erase(position)


func trainers_play() -> bool:
	return not _acting.is_empty()


func ball_of(item: int) -> int:
	return data.item(item).get("ball", 0) if item > 0 else 0


func seen_at(position: int, by: Vector3i = Vector3i.ZERO) -> Vector2i: ## On the screen, where [param position] is at home.
	var at: Vector3 = Gen5Fighter.on_screen(arena.camera.sight(), arena.camera.transform.affine_inverse(), Vector3(arena.home_of(position) + by) / NdsFixed.ONE)
	return Vector2i(int(at.x), int(at.y))


func flatten(on: bool) -> void:
	for position: int in arena.fighters.size():
		arena.flatten(position, on)


func unscale(ticks: int, wait: int) -> void:
	for position: int in TRAINERS:
		if standing(position) != null:
			var wide: int = arena.size_of(position, true)
			standing(position).resize(Gen5Drift.Way.STEP, Vector3i(wide, wide, NdsFixed.ONE), ticks, wait, 0)


func reset_fighters() -> void: ## Whoever a script has left out of its place is put back, and not to be seen.
	for position: int in TRAINERS:
		var fighter: Gen5Fighter = standing(position)
		if fighter == null:
			continue
		if fighter.at != fighter.home or fighter.offset != Vector3i.ZERO:
			fighter.at = fighter.home
			fighter.offset = Vector3i.ZERO
			fighter.visible = false
		fighter.shaded = true


func keep_veils() -> void:
	for position: int in TRAINERS:
		facts[position]["vanished"] = hidden(position)


func veil_all() -> void:
	for position: int in TRAINERS:
		if standing(position) != null:
			standing(position).visible = not facts[position].get("vanished", false)
			facts[position]["veiled"] = false


func show_box(position: int, panel: Dictionary) -> void: ## Without one, it goes.
	var box: Gen5BattleBox = boxes.of(position)
	if box == null:
		return
	if panel.is_empty():
		box.hide()
	else:
		box.show_panel(panel, wild)
	set_condition(position, panel.get("condition", 0))


# --- What it plays --------------------------------------------------------------------------------------------------

func play(number: int, from: int = NOBODY, to: int = NOBODY, with: Dictionary[Gen5EffectMachine.Has, int] = {}) -> void:
	_when_free(machine.play.bind(number, from, to, with))


func _when_free(what: Callable) -> void:
	if busy():
		_queue.append(what)
	else:
		what.call()


func busy() -> bool:
	return machine.running() and not machine.waits_outside() or not _queue.is_empty() or not _blows.is_empty() or tasks > 0


func blow(position: int, physical: bool) -> void: ## `BattleViewEffect_StartDamage`
	facts[position]["physical"] = physical
	facts[position]["unseen"] = hidden(position)
	_blows[position] = 0


func _step_blow(position: int) -> void:
	var ticks: int = _blows[position]
	var fighter: Gen5Fighter = standing(position)
	_blows[position] = ticks + 1
	if fighter == null or ticks >= BLOW_BLINKS * 3 * (BLOW_TICKS + 1):
		_blows.erase(position)
		return
	if ticks % (BLOW_TICKS + 1) != 0 or facts[position]["unseen"]:
		return
	match ticks / (BLOW_TICKS + 1) % 3:
		0:
			fighter.fade(Gen5Fade.WHOLE, Gen5Fade.WHOLE, 0, BLOWN[facts[position]["physical"]])
		1:
			fighter.visible = false
		2:
			fighter.visible = true
			fighter.fade(0, 0, 0, PALE)


func set_idle(how: Idle) -> void:
	idle = how
	if how != Idle.COMMAND:
		_idle_ticks = 0
	if how == Idle.MESSAGE:
		keep_veils()


func watch(how: Idle) -> void: ## `BattleViewEffect_RestartIdleEffect`: it moves only after another while.
	stop()
	idle = how
	_idle_ticks = 0


func stop_idle() -> void: ## The camera goes home.
	if idle == Idle.NEVER:
		return
	stop()
	machine.play(CAMERA_RESET, NOBODY, NOBODY)
	idle = Idle.NEVER


func stop() -> void:
	_queue.clear()
	machine.abandon()


func _step_idle() -> void:
	if idle == Idle.NEVER:
		return
	if _idle_ticks < IDLE_TICKS:
		_idle_ticks += 1
		return
	if busy():
		return
	var pick: int = _idle_last
	while pick == _idle_last:
		pick = randi_range(0, IDLES.size() - 1)
	_idle_last = pick
	machine.play(IDLES[pick], NOBODY, NOBODY)


# --- Boxes, message and sounds, for the scripts ----------------------------------------------------------------------

func show_boxes(on: bool) -> void:
	boxes.set_visible(on)


func move_boxes(how: Gen5BattleBoxes.Move, whose: int) -> void:
	boxes.move(how, machine.targets.several(Gen5BattleBoxes.WHOSE[whose]))


func show_layers(on: bool) -> void: ## The backgrounds before the scene.
	for number: int in range(1, 4):
		page.top.layer(number).visible = on


func clear_faded_message() -> void:
	talk.clear_if_hidden()


func hush(from: int, to: int, ticks: int) -> void:
	page.sounds.append({"kind": "music_volume", "volume": from, "frames": 0})
	page.sounds.append({"kind": "music_volume", "volume": to, "frames": ticks})


func sing(id: Variant) -> void: ## From the top, and whatever the danger.
	_leave_danger(0)
	calm = true
	page.sounds.append({"kind": "music", "id": id})


func _step_danger() -> void:
	if _endangered == boxes.in_danger() or calm or boxes.busy():
		return
	if _endangered:
		_leave_danger(DANGER_ENDS)
	else:
		_endangered = true
		page.sounds.append({"kind": "push_music", "id": DANGER, "frames": DANGER_COMES})


func _leave_danger(ticks: int) -> void:
	if _endangered:
		_endangered = false
		page.sounds.append({"kind": "pop_music", "out": mini(ticks, DANGER_COMES), "in": ticks})


func sounding(id: int) -> bool:
	return id >= 0 and page.speaker != null and page.speaker.is_effect_playing(id)


# --- Time -----------------------------------------------------------------------------------------------------------

func tick(pad: Gen4Pad) -> void: ## A sixtieth of a second, in the order the games go by.
	talk.tick(pad)
	for banner: Gen5AbilityBanner in banners:
		banner.tick()
	machine.emitters.tick()
	machine.tick()
	_step_idle()
	if not _queue.is_empty() and not machine.running() and _blows.is_empty():
		(_queue.pop_front() as Callable).call()
	for position: int in _blows.keys():
		_step_blow(position)
	machine.tick_effects()
	var acting: bool = machine.running() and machine.is_move
	for position: int in arena.fighters.size():
		var fighter: Gen5Fighter = arena.fighters[position]
		if fighter != null:
			if position < TRAINERS:
				fighter.live(facts[position].get("status", &""), facts[position].get("weak", false), acting)
			fighter.tick()
	arena.tick()
	boxes.tick()
	_step_danger()
	stepped.emit()


func draw() -> void:
	arena.flush()
	machine.emitters.draw(arena.camera.sight(), arena.camera.transform)


func close() -> void:
	Parts.release(self)
