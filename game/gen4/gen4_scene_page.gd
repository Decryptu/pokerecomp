class_name Gen4ScenePage
extends Gen4Page

## A scene of Pokémon and particles in front of a painted background, with the message box under them:
## evolving, hatching and trading. Each is told in [method _play], which waits on [signal stepped].

signal stepped ## Another 30 Hz step has begun.

const BACKGROUND: StringName = &"egg_data"
enum Painted { TILES = 0, MAP = 1, COLOURS = 8 }
const UNAVAILABLE: StringName = &"poketch" ## Sinnoh's bottom screen, whenever the Pokétch cannot be there.
enum Unavailable { TILES = 10, MAP = 11, COLOURS = 12 }
const TEXT_LAYER: int = 1
const PAINTED_LAYER: int = 3
const DARKEN_STEPS: int = 8 ## Two sixteenths each, as `PaletteData_StartFade` goes.
const DARKEN_EVERY: int = 2
const FRONT: int = 1 ## The battler type whose Pokémon show their faces.

var state: Gen4State
var stage: Gen4Stage
var talk: Gen4Talk
var pad := Gen4Pad.new() ## This step's.
var particles: NdsParticles
var mons: Array[Gen4BattleMon] = []
var _sparks: NdsParticleView
var _tints: Array[Array] = [] ## `[palette, first colour, how many, their untouched bytes]`.
var _tint: Dictionary = {}
var _started: bool = false


func _init(game_data: GameData, game_state: Gen4State) -> void:
	super(game_data)
	state = game_state
	stage = Gen4Stage.on(top, 1)
	talk = Gen4Talk.new(self, state.options)
	talk.layer = TEXT_LAYER
	talk.colours = Gen4Font.battle_colours(data)
	top.set_priority(TEXT_LAYER, 0)
	top.brightness = DARK
	bottom.brightness = DARK


func family() -> StringName:
	return Gen4Layout.family(data.id)


func _play() -> void: ## The scene, from its first step to [method Gen4Page.finish].
	pass


func step(now: Gen4Pad) -> void:
	pad = now
	if _started:
		stepped.emit()
	else:
		_started = true
		_play()
	_step_talk()
	_step_tint()
	for mon: Gen4BattleMon in mons:
		mon.step()
	stage.step()
	top.step_sprites()
	bottom.step_sprites()


func _step_talk() -> void:
	talk.step(pad)


func wait(steps: int) -> void:
	for index: int in steps:
		await stepped


func dark(on: bool) -> void: ## Both screens to black, or back; [method lit] waits for either.
	fade(0 if on else DARK, DARK if on else 0, DARKEN_STEPS, DARKEN_EVERY)


func lit() -> void: ## Until no fade runs.
	while fading() or tinting():
		await stepped


func say(text: String) -> void: ## Until all of it is there, and what it stops for was pressed.
	talk.say(text)
	while talk.printing():
		await stepped


func ask_yes_no(words: Array[String], layer: int, area: Rect2i, loops: bool = false) -> bool: ## In a window of its own, [param area] in tiles.
	var menu: Gen4Menu = Gen4Menu.open(top, data, layer, [[words[0], 1], [words[1], 0]], area.position, area.size.x)
	menu.text_x = 8
	menu.loop = loops
	menu.draw()
	var answer: int = Gen4Menu.NOTHING
	while answer == Gen4Menu.NOTHING:
		await stepped
		answer = menu.step(pad)
		if menu.heard:
			sound(&"SEQ_SE_DP_SELECT")
	menu.close()
	return answer == 1


func visit(page: Gen4Page) -> Dictionary: ## Another page over this one, and what it answers.
	var answers: Array[Dictionary] = []
	open(page, func(answer: Dictionary) -> void: answers.append(answer))
	while answers.is_empty():
		await stepped
	return answers[0]


# --- What stands there --------------------------------------------------------------------------------------------

func paint_background(priority: int) -> void: ## The one evolving and hatching share.
	top.colours.load(files, BACKGROUND, Painted.COLOURS)
	top.layer(PAINTED_LAYER).load_tiles(files, BACKGROUND, Painted.TILES)
	top.layer(PAINTED_LAYER).load_map(files, BACKGROUND, Painted.MAP)
	top.set_priority(PAINTED_LAYER, priority)


func paint_unavailable() -> void:
	bottom.colours.load(files, UNAVAILABLE, Unavailable.COLOURS)
	bottom.layer(0).load_tiles(files, UNAVAILABLE, Unavailable.TILES)
	bottom.layer(0).load_map(files, UNAVAILABLE, Unavailable.MAP)


func add_mon(record: Dictionary, centre: Vector2i) -> Gen4BattleMon: ## Its face, without a shadow; [member Gen4BattleMon.picture_y] is not counted.
	var look: Dictionary = record.merged({"gender": Gen4Mon.gender(data, record), "shiny": Gen4Mon.is_shiny(record)})
	var out := Gen4BattleMon.new(data, stage, FRONT, look)
	out.centre = centre
	out.lift = 0
	out.shadow_size = 0
	out.settle()
	mons.append(out)
	return out


func greet(mon: Gen4BattleMon, delayed: bool = true) -> void: ## It moves, and cries, as when it comes out of its ball.
	mon.animate()
	sounds.append({"kind": "cry", "species": int(mon.mon["species"]), "form": int(mon.mon.get("form", 0)), "delay": mon.motion.cry_delay if delayed else 0})


func greeting(mon: Gen4BattleMon) -> bool:
	return mon.animating() or playing(&"cry")


func load_sparks(archive: StringName, member: int) -> void:
	drop_sparks()
	particles = NdsParticles.new(NdsParticleFile.open(files.unpacked(archive, member)))
	_sparks = stage.add_particles(particles)


func emit_sparks(kinds: Array[int], at: Vector3 = Vector3.ZERO) -> void:
	for kind: int in kinds:
		particles.emit(kind, at)


func sparkling() -> bool:
	return particles != null and not particles.emitters.is_empty()


func drop_sparks() -> void:
	if _sparks != null:
		stage.remove_particles(_sparks)
	_sparks = null
	particles = null


# --- White ----------------------------------------------------------------------------------------------------------

func keep_colours(palette: Gen4Palette, row: int = 0, rows: int = 16) -> void: ## As they are now, for [method tint] to mix.
	_tints.append([palette, row * Gen4Palette.ROW, rows * Gen4Palette.ROW, palette.bytes.duplicate()])


func keep_box_colours() -> void: ## For a scene that whitens the message box as well.
	for window: Gen4Window in top.layer(TEXT_LAYER).get_children():
		keep_colours(window.palette, 0, 1)
		for part: Node in window.get_children():
			if part is Gen4Picture:
				keep_colours((part as Gen4Picture).palette, 0, 1)


func tint(from: int, to: int, every: int, colour: Color = Color.WHITE) -> void: ## `PaletteData_StartFade`: the kept colours, by two sixteenths [param every] steps and one.
	_tint = {"now": from, "goal": to, "every": every, "wait": 0, "colour": colour}
	_mix()


func tinting() -> bool:
	return not _tint.is_empty()


func _step_tint() -> void:
	if not tinting():
		return
	if int(_tint["wait"]) > 0:
		_tint["wait"] -= 1
		return
	_tint["wait"] = _tint["every"]
	_tint["now"] = move_toward(_tint["now"], _tint["goal"], 2)
	_mix()
	if int(_tint["now"]) == int(_tint["goal"]):
		_tint = {}


func _mix() -> void:
	for row: Array in _tints:
		(row[0] as Gen4Palette).blend(row[1], row[2], _tint["colour"], int(_tint["now"]), row[3])


func close() -> void:
	talk.close()
	super()
