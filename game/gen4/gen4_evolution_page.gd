class_name Gen4EvolutionPage
extends Gen4ScenePage

## `evolution.c`: a Pokémon becomes another, or is stopped with B, and learns what its new kind knows at
## its level. The record is changed here, with the Pokédex and the records of the game.

const BANK: StringName = &"battle_strings"
enum Entry {
	LEARNED = 4, WHAT_EVOLVING = 915, WHAT = 916, EVOLVING = 917, CONGRATULATIONS = 918, STOPPED = 919, DELETE_YES = 1181, DELETE_NO = 1182, GIVE_UP = 1186, KEEP_ON = 1187,
	WANTS = 1193, KNOWS_FOUR = 1194, DELETE_ONE = 1195, STOP_TRYING = 1197, DID_NOT_LEARN = 1198, POOF = 1199, FORGOT = 1200, AND = 1201, LEARNED_INSTEAD = 1202,
}
const JOY: int = 3 ## What a text's `{WAIT n}` plays (`Evolution_TextPrinterCallback`).
const POOF: int = 4
const LEARNT: int = 5
const SONGS: Dictionary = {
	&"heartgold": {&"song": &"SEQ_GS_SHINKA", JOY: &"SEQ_ME_SHINKAOME", LEARNT: &"SEQ_ME_LVUP"},
	&"": {&"song": &"SEQ_SHINKA", JOY: &"SEQ_FANFA5", LEARNT: &"SEQ_FANFA1"},
}
const PARTICLES: StringName = &"shinka_demo_particle"
const MIDDLE := Vector2i(128, 80)
const LIFT := Vector3(0, 8 * 172 / 4096.0, 0)
const FLOOR: int = 160 ## The background ends above the message box.
const NARROW: int = 40 ## Rows of it that close from either side.
const NARROW_PACE: int = 2
const SLOWEST: int = 8 ## 256ths of its size a step.
const FASTEST: int = 64
const QUESTION := Rect2i(23, 13, 7, 4) ## In tiles.
const PAUSE: int = 30
const RECORD: Dictionary[StringName, int] = {&"diamond": 12, &"platinum": 12, &"heartgold": 13} ## `RECORD_POKEMON_EVOLVED`

var mon: Dictionary
var into: int
var reason: StringName ## `&"level"` after a battle, `&"item"` or `&"trade"`.
var can_stop: bool
var _texts: PackedStringArray
var _shell: bool = false ## It was a Nincada.
var _narrow: int = 0
var _narrowing: bool = false
var _edges := Node2D.new() ## Colour 0, where the window lets nothing of the scene through.
var _choice: Gen4SceneChoice ## HeartGold asks on the bottom screen.


## [param how]: `reason`, and `can_stop` when B may not do what it does by default, stopping a new level alone.
func _init(game_data: GameData, game_state: Gen4State, who: Dictionary, into_species: int, how: Dictionary = {}) -> void:
	super(game_data, game_state)
	talk.call_sounds = {POOF: {"kind": "sound", "id": &"SEQ_SE_DP_KON"}}
	for number: int in [JOY, LEARNT]:
		talk.call_sounds[number] = {"kind": "fanfare", "id": _song(number)}
	mon = who
	into = into_species
	reason = how.get("reason", &"level")
	can_stop = bool(how.get("can_stop", reason == &"level"))
	_texts = data.gen4_names(BANK)
	paint_background(3)
	if family() == &"heartgold":
		_choice = Gen4SceneChoice.new(self)
	else:
		paint_unavailable()
	keep_colours(top.colours)
	keep_colours(bottom.colours)
	_edges.z_index = Gen4Surface.plane(1, Gen4Surface.LAYERS) + Gen4Surface.SPRITES
	_edges.draw.connect(_draw_edges)
	top.add_child(_edges)
	add_mon(mon, MIDDLE)
	add_mon(mon.merged({"species": into}, true), MIDDLE).stretch = Vector2i.ZERO
	talk.corners = Gen4BattleView.BLACK
	talk.open_box()


static func after_battle(over: Gen4Page, game_state: Gen4State, rows: Array, then: Callable) -> void: ## The `evolutions` of [member Gen4BattleState.results], one after another over a page that is dark by now, and then [param then].
	if rows.is_empty():
		then.call()
		return
	var page := Gen4EvolutionPage.new(over.data, game_state, game_state.party[int(rows[0]["slot"])], int(rows[0]["species"]))
	over.open(page, func(_result: Dictionary) -> void: after_battle(over, game_state, rows.slice(1), then))


func _song(which: Variant) -> StringName:
	return SONGS[family() if SONGS.has(family()) else &""][which]


func _line(entry: Entry, words: Array = []) -> String:
	var values: Dictionary = {}
	for index: int in words.size():
		values[index] = words[index]
	return Gen4Text.filled(_texts[entry], values)


func step(now: Gen4Pad) -> void:
	super(now)
	_narrow = clampi(_narrow + (NARROW_PACE if _narrowing else -NARROW_PACE), 0, NARROW)
	_edges.queue_redraw()


func _draw_edges() -> void:
	_edges.draw_rect(Rect2(0, 0, Gen4Surface.SIZE.x, _narrow), top.colours.colour(0))
	_edges.draw_rect(Rect2(Gen4Surface.SIZE.x - 1, 0, 1, FLOOR), top.colours.colour(0)) # The window ends at 255, which is outside it.
	_edges.draw_rect(Rect2(0, FLOOR - _narrow, Gen4Surface.SIZE.x, Gen4Surface.SIZE.y - FLOOR + _narrow), top.colours.colour(0))


func _play() -> void:
	dark(false)
	await wait(2)
	await _announce()
	var evolved: bool = await _transform()
	if evolved:
		await _appear()
		await _become()
		for move: int in Gen4Mon.moves_at_level(data, into, int(mon["level"]), int(mon.get("form", 0))):
			await _teach(move)
	else:
		await _go_back()
	dark(true)
	await lit()
	if _shell:
		_leave_shell()
	finish({"evolved": evolved})


func _announce() -> void:
	if reason == &"level":
		await lit()
		await say(_line(Entry.WHAT))
	await lit()
	greet(mons[0], family() != &"heartgold")
	await say(_line(Entry.EVOLVING if reason == &"level" else Entry.WHAT_EVOLVING, [mon["nickname"]]))
	while greeting(mons[0]):
		await stepped
	music(_song(&"song"))
	await wait(20)


func _transform() -> bool: ## The two take turns, faster and faster. False when B stops them.
	load_sparks(PARTICLES, 0)
	emit_sparks([0], LIFT)
	for one: Gen4BattleMon in mons:
		one.fade(0, 16, 4, Color.WHITE)
	sound(&"SEQ_SE_DP_W025")
	_narrowing = true
	await wait(40)
	emit_sparks([1, 2, 7, 8, 9, 11], LIFT)
	sound(&"SEQ_SE_DP_W060C")
	var pace: int = SLOWEST
	var leaving: int = 0
	while sparkling():
		await stepped
		var small: int = maxi(mons[leaving].stretch.x - pace, 0)
		var large: int = mini(mons[1 - leaving].stretch.x + pace, Gen4BattleMon.WHOLE)
		mons[leaving].stretch = Vector2i(small, small)
		mons[1 - leaving].stretch = Vector2i(large, large)
		if small == 0:
			pace = mini(pace * (1 + leaving), FASTEST)
			leaving = 1 - leaving
		if can_stop and pad.hit(PokeButton.B):
			return false
	return true


func _show_only(which: int) -> void:
	mons[which].stretch = Vector2i(Gen4BattleMon.WHOLE, Gen4BattleMon.WHOLE)
	mons[1 - which].stretch = Vector2i.ZERO


func _appear() -> void: ## What it has become, out of the light.
	emit_sparks([3, 4, 5, 6, 10], LIFT)
	tint(0, 16, 2)
	_show_only(1)
	sound(&"SEQ_SE_DP_W062")
	await wait(8)
	_narrowing = false
	await lit()
	emit_sparks([12], LIFT)
	tint(16, 0, 4)
	mons[1].fade(16, 0, 3, Color.WHITE)
	sound(&"SEQ_SE_DP_W080")
	while tinting() or sparkling():
		await stepped
	greet(mons[1], family() != &"heartgold")
	while greeting(mons[1]):
		await stepped


func _go_back() -> void:
	tint(0, 16, 0)
	await lit()
	_show_only(0)
	tint(16, 0, 0)
	mons[0].fade(16, 0, 0, Color.WHITE)
	_narrow = 0
	_narrowing = false
	sounds.append({"kind": "stop_music"})
	drop_sparks()
	while tinting() or mons[0].fading():
		await stepped
	greet(mons[0], family() != &"heartgold")
	while greeting(mons[0]):
		await stepped
	await say(_line(Entry.STOPPED, [mon["nickname"]]))
	await wait(20)


func _become() -> void:
	var before: String = mon["nickname"]
	_shell = data.evolutions(int(mon["species"])).any(func(row: Dictionary) -> bool: return int(row["method"]) == Gen4Mon.Evolve.SHEDINJA)
	Gen4Mon.spend_evolution_item(data, mon, into)
	Gen4Mon.evolve(data, mon, into)
	register(data, state, mon)
	await say(_line(Entry.CONGRATULATIONS, [before, data.species(into)["name"]]))
	await wait(40)


static func register(data: GameData, state: Gen4State, one: Dictionary) -> void: ## The points are for a species known before too.
	var family: StringName = Gen4Layout.family(data.id)
	if state.dex_caught.has(int(one["species"])):
		Gen4FieldRecords.score(state, family, Gen4PokedexRecords.CAUGHT_SPECIES[family])
	Gen4PokedexRecords.own(data, state, one)
	Gen4FieldRecords.add(state, RECORD[family])


func _leave_shell() -> void: ## Nincada's, with a place in the party and a Poké Ball for it.
	if state.party.size() < Gen4Mon.PARTY_SIZE and Gen4Bag.remove(data, state, Gen4Mon.POKE_BALL):
		state.party.append(Gen4Mon.shell_of(data, mon))
		register(data, state, state.party.back())


# --- Moves ----------------------------------------------------------------------------------------------------------

func _teach(move: int) -> void:
	if (mon["moves"] as Array).any(func(known: Variant) -> bool: return int(known) == move):
		return
	var name: String = data.move(move)["name"]
	if Gen4Mon.add_move(data, mon, move):
		await say(_line(Entry.LEARNED, [mon["nickname"], name]))
		await wait(PAUSE)
		return
	while true:
		await say(_line(Entry.WANTS, [mon["nickname"], name]))
		await wait(PAUSE)
		await say(_line(Entry.KNOWS_FOUR, [mon["nickname"]]))
		await wait(PAUSE)
		await say(_line(Entry.DELETE_ONE))
		if await _ask([Entry.DELETE_YES, Entry.DELETE_NO], name) and await _replace(move):
			return
		await say(_line(Entry.STOP_TRYING, [name]))
		if await _ask([Entry.GIVE_UP, Entry.KEEP_ON], name):
			await say(_line(Entry.DID_NOT_LEARN, [mon["nickname"], name]))
			await wait(PAUSE)
			return


func _ask(entries: Array[Entry], name: String) -> bool:
	await stepped
	if _choice != null:
		return await _choice.ask(_line(entries[0], [name]), _line(entries[1], [name]))
	var words: Array = Gen4Records.YES_NO[family()]
	var bank: PackedStringArray = data.gen4_text(words[0])
	return await ask_yes_no([bank[words[1]], bank[words[1] + 1]], 2, QUESTION)


func _replace(move: int) -> bool: ## False when none is to be forgotten after all.
	dark(true)
	await lit()
	var answer: Dictionary = await visit(Gen4SummaryPage.open_for(data, state, {"list": [mon], "at": 0, "locked": true, "move": move}))
	dark(false)
	await lit()
	var slot: int = int(answer.get("slot", -1))
	if slot < 0 or slot >= Gen4Mon.MOVES:
		return false
	var forgotten: String = data.move(int(mon["moves"][slot]))["name"]
	await say(_line(Entry.POOF))
	await wait(PAUSE)
	await say(_line(Entry.FORGOT, [mon["nickname"], forgotten]))
	await wait(PAUSE)
	await say(_line(Entry.AND))
	await wait(PAUSE)
	Gen4Mon.replace_move(data, mon, slot, move)
	await say(_line(Entry.LEARNED_INSTEAD, [mon["nickname"], data.move(move)["name"]]))
	await wait(PAUSE)
	return true
