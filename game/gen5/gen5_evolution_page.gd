class_name Gen5EvolutionPage
extends Gen5StoryPage

## `evolution_demo.c`: a Pokémon becomes another, unless B stops it, and learns what its new kind knows at its level. Its record is changed here.

const BANK: Dictionary[StringName, int] = {Gen5Layout.FIRST: 172, Gen5Layout.SECOND: 364}
enum Text { WHAT, STOPPED, CONGRATULATIONS }
enum Learning { LEARNED = 3, WANTS, FORGOT, LEARNED_INSTEAD, GIVE_UP, DID_NOT }
enum Choice { FORGET = 2, KEEP, GIVE_UP, KEEP_ON }
const DARK_FOR: int = 6 ## Sixtieths, before the screens are lit.
const SOUNDS: Dictionary[int, StringName] = { ## By sixtieth of a second, which are not counted while the light comes.
	530: &"SEQ_SE_SHDEMO_03", 585: &"SEQ_SE_SHDEMO_03", 640: &"SEQ_SE_SHDEMO_03", 695: &"SEQ_SE_SHDEMO_03", 740: &"SEQ_SE_SHDEMO_05",
}
const TURNING: int = 90 ## When the second of them may come.
const EVOLVED: int = 10 ## Records.
const EVOLVED_TOO: int = 88
const SONG_ENDS: int = 60
const SHADE_ENDS: int = 2
const NO_SLOT: int = -1

var mon: Dictionary
var into: int
var from_field: bool ## Its song and the summary come back after it; after a battle the party of the battle shows the moves.
var can_stop: bool
var state: Gen4State
var _view: Gen5EvolutionView
var _talk: Gen5Talk
var _choices: Gen5TwoChoices
var _party: Gen5BattlePartyScreen
var _still_pad := Gen4Pad.new() ## For a second tick of the step: nothing has just been pressed.
var _texts: PackedStringArray
var _learning: PackedStringArray
var _answers: PackedStringArray
var _by_pen: bool = false
var _moving: bool = false ## The pieces do, to a song of their own, and B is heard.
var _count: int = 0 ## Of [constant SOUNDS],
var _counts: bool = false ## while they are due.
var _turned: bool = false


## [param how]: `reason` is `&"level"` after a battle, `&"item"` or `&"trade"`; `can_stop` when B may not do what it does by default; `from_field` too.
func _init(game_data: GameData, game_state: Gen4State, who: Dictionary, into_species: int, how: Dictionary = {}) -> void:
	super(game_data)
	state = game_state
	mon = who
	into = into_species
	var reason: StringName = how.get("reason", &"level")
	can_stop = bool(how.get("can_stop", reason != &"item"))
	from_field = bool(how.get("from_field", reason != &"level"))
	_texts = data.gen4_text(BANK[Gen5Layout.family(data.id)])
	_learning = data.gen4_names(&"battle_learning")
	_answers = data.gen4_names(&"battle_choices")
	_view = Gen5EvolutionView.new(self, mon, into)
	_view.enter()
	_view.ticked.connect(_on_tick)
	_view.came_apart.connect(_on_apart)
	_view.came_together.connect(_on_together)
	_view.darkens.connect(func() -> void: _counts = not _view.stopped)
	_talk = Gen5Talk.new(self, state.options)
	_talk.ticks = Gen5View.FRAMES
	_talk.text_x = 0
	top.set_priority(Gen5Talk.TALK_LAYER, 0)


## The `evolutions` of a battle's results, one after another over a page that is dark by now, and then [param then].
static func after_battle(over: Gen4Page, game_state: Gen4State, rows: Array, then: Callable) -> void:
	for index: int in rows.size():
		var row: Dictionary = rows[index]
		var one: Dictionary = game_state.party[int(row["slot"])]
		var next: int = Gen5Mon.level_evolution(over.data, one, row["day"], game_state.party, row["place"])
		if next != 0:
			over.open(Gen5EvolutionPage.new(over.data, game_state, one, next), func(_result: Dictionary) -> void:
				after_battle(over, game_state, rows.slice(index + 1), then))
			return
	then.call()


func step(now: Gen4Pad) -> void:
	if now.touch != Gen4Pad.NO_TOUCH:
		_by_pen = true
	elif not now.pressed.is_empty():
		_by_pen = false
	_talk.step(now)
	if _choices != null:
		_choices.step(now)
	if _party != null:
		_step_party(now)
	if can_stop and _moving and not _view.stopped and now.hit(PokeButton.B):
		_view.stop()
	_view.step()
	super(now)


func _step_party(now: Gen4Pad) -> void:
	_party.step(now)
	_still_pad.held = now.held
	_still_pad.touch = now.touch
	if _party != null:
		_party.step(_still_pad)


func _tell() -> void:
	if from_field:
		sounds.append({"kind": "push_music", "id": 0, "frames": 30})
	await wait(DARK_FOR)
	for surface: Gen4Surface in [top, bottom]:
		surface.brightness = 0
	await _enter()
	await _say(_line(_texts[Text.WHAT], [mon["nickname"]]))
	await _pressed()
	_talk.close_box()
	await _view.cry(0)
	music(&"SEQ_BGM_SHINKA")
	while playing(&"music"):
		await stepped
	sound(&"SEQ_SE_SHDEMO_01")
	_counts = true
	await _view.evolve()
	if _view.stopped:
		await _say(_line(_texts[Text.STOPPED], [mon["nickname"]]))
		await _pressed()
	else:
		await _become()
		for move: int in Gen4Mon.moves_at_level(data, into, int(mon["level"]), int(mon.get("form", 0))):
			await _teach(move)
		sounds.append({"kind": "fade_out_music", "frames": SONG_ENDS})
	shade(0, DARK, SHADE_ENDS)
	await shaded()
	if from_field:
		sounds.append({"kind": "pop_music", "out": 0, "in": SONG_ENDS})
	finish({"evolved": not _view.stopped})


func _enter() -> void:
	for actor: Gen4Sprite in _view.actors:
		actor.speed = Gen4Sprite.SPEED
	while _view.actors.any(func(actor: Gen4Sprite) -> bool: return not actor.finished()):
		await stepped
	for actor: Gen4Sprite in _view.actors:
		actor.queue_free()
	_view.actors.clear()


# --- The sounds of it -------------------------------------------------------------------------------------------------

func _on_apart() -> void:
	music(&"SEQ_BGM_KOUKAN")
	_moving = true


func _on_together() -> void:
	_moving = false
	sounds.append({"kind": "stop_music"} if _view.stopped else {"kind": "push_music", "id": 0, "frames": 0})
	sound(&"SEQ_SE_SHDEMO_04")
	_counts = false


func _on_tick() -> void:
	if not _counts:
		return
	if not _turned and _moving and _count >= TURNING:
		_turned = true
		sound(&"SEQ_SE_SHDEMO_02")
	elif SOUNDS.has(_count):
		sound(SOUNDS[_count])
	_count += 1


# --- What is said -----------------------------------------------------------------------------------------------------

static func _line(text: String, words: Array) -> String:
	var values: Dictionary = {}
	for index: int in words.size():
		values[index] = words[index]
	return Gen4Text.filled(text, values)


func _say(text: String) -> void:
	_talk.tell(text, true, Gen5Window.Edge.SYSTEM)
	while _talk.printing():
		await stepped


func _pressed() -> void:
	await stepped
	while not (pad.hit(PokeButton.A) or pad.hit(PokeButton.B) or pad.touched):
		await stepped


func _ask(entries: Array[Choice], move: String) -> bool: ## The first one.
	_choices = Gen5TwoChoices.new(self, _by_pen)
	_choices.ask(Array(entries.map(func(entry: Choice) -> String: return _line(_answers[entry], [move])), TYPE_STRING, &"", null) as Array[String])
	while _choices.answer == Gen5TwoChoices.NONE:
		await stepped
	var first: bool = _choices.answer == 0
	_choices.close()
	_choices = null
	return first


# --- What it becomes --------------------------------------------------------------------------------------------------

func _become() -> void:
	var before: String = mon["nickname"]
	var shell: bool = data.evolutions(int(mon["species"])).any(func(row: Dictionary) -> bool:
		return Gen4Mon.evolution_method(data, row) == Gen4Mon.Evolve.SHEDINJA)
	Gen4Mon.spend_evolution_item(data, mon, into)
	Gen4Mon.evolve(data, mon, into)
	register(data, state, mon)
	sounds.append({"kind": "fanfare", "id": &"SEQ_ME_SHINKAOME"})
	await _say(_line(_texts[Text.CONGRATULATIONS], [before, data.species(into)["name"]]))
	while playing(&"fanfare"):
		await stepped
	sounds.append({"kind": "pop_music", "out": 0, "in": 6})
	await _pressed()
	if shell and state.party.size() < Gen4Mon.PARTY_SIZE and Gen4Bag.remove(data, state, Gen4Mon.POKE_BALL):
		state.party.append(Gen4Mon.shell_of(data, mon))
		register(data, state, state.party.back())


static func register(from: GameData, saved: Gen4State, one: Dictionary) -> void: ## In the Pokédex and among the records.
	Gen5Dex.new(from.gen4_files(), saved).take(one)
	for record: int in [EVOLVED, EVOLVED_TOO]:
		Gen5Counts.add(Gen5Layout.family(from.id), saved, record)


# --- Moves ------------------------------------------------------------------------------------------------------------

func _teach(move: int) -> void:
	if (mon["moves"] as Array).any(func(known: Variant) -> bool: return int(known) == move):
		return
	var name: String = data.move(move)["name"]
	if Gen4Mon.add_move(data, mon, move):
		await _say_learned(Learning.LEARNED, name)
		await _pressed()
		return
	while true:
		await _say(_line(_learning[Learning.WANTS], [mon["nickname"], name]))
		if await _ask([Choice.FORGET, Choice.KEEP], name) and await _replace(move, name):
			return
		await _say(_line(_learning[Learning.GIVE_UP], [mon["nickname"], name]))
		if await _ask([Choice.GIVE_UP, Choice.KEEP_ON], name):
			await _say(_line(_learning[Learning.DID_NOT], [mon["nickname"], name]))
			return


func _say_learned(entry: Learning, name: String) -> void:
	sounds.append({"kind": "fanfare", "id": &"SEQ_ME_LVUP"})
	await _say(_line(_learning[entry], [mon["nickname"], name]))


func _replace(move: int, name: String) -> bool: ## False when none is to be forgotten after all.
	var slot: int = await _forget_in_summary(move) if from_field else await _forget_in_party(move)
	if slot < 0 or slot >= Gen4Mon.MOVES:
		return false
	var forgotten: String = data.move(int(mon["moves"][slot]))["name"]
	await _say(_line(_learning[Learning.FORGOT], [mon["nickname"], forgotten]))
	Gen4Mon.replace_move(data, mon, slot, move)
	await _say_learned(Learning.LEARNED_INSTEAD, name)
	return true


func _forget_in_summary(move: int) -> int:
	shade(0, DARK, 0)
	await shaded()
	var answers: Array[Dictionary] = []
	var how: Dictionary = {"list": [mon], "at": 0, "page": 1, "locked": true, "move": move}
	open(Gen5SummaryPage.new(data, state, how), func(answer: Dictionary) -> void: answers.append(answer))
	while answers.is_empty():
		await stepped
	shade(DARK, 0, 0)
	await shaded()
	return int(answers[0].get("slot", NO_SLOT))


func _forget_in_party(move: int) -> int:
	shade(0, DARK, 0, [bottom])
	await shaded()
	_party = Gen5BattlePartyScreen.new(self, state, 0, range(state.party.size()), not _by_pen)
	var slot: int = await _party.forget(state.party.find(mon), move)
	_by_pen = not _party.cursor.shown
	_party = null
	bottom.clear()
	bottom.brightness = 0
	return slot


func close() -> void:
	_talk.close()
	super()
