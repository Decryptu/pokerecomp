class_name Gen4HatchPage
extends Gen4ScenePage

## `egg_hatch/main.c`: an egg shakes, breaks and lets out [param who], already hatched in the record, who
## may then be named. [member result] is `{"name": String}`, empty where no name was given.

const BANK: Dictionary = {&"diamond": 319, &"platinum": 357, &"heartgold": 187}
enum Entry { HATCHED, NICKNAME, YES, NO }
const SONGS: Dictionary = {&"heartgold": [&"SEQ_GS_SHINKA", &"SEQ_ME_SHINKAOME"]} ## The music and the fanfare.
const SONGS_ELSEWHERE: Array[StringName] = [&"SEQ_SHINKA", &"SEQ_FANFA5"]
const SCENE: int = 13
const PARTICLES: StringName = &"egg_demo_particle"
enum Member { EGG_ANIMATION = 2, EGG_CELLS, EGG, BAR_ANIMATION, BAR_CELLS, BAR, EGG_COLOURS = 9, BAR_COLOURS }
const EGG_AT := Vector2i(128, 120)
const MIDDLE := Vector2i(128, 96)
const BARS: Array[Vector2i] = [Vector2i(0, -16), Vector2i(0, 144)]
const BARS_GONE: Array[int] = [-48, 192]
const BAR_PACE: int = 4
const BAR_ROW: int = 1
const SCREEN: int = 6 ## Steps to or from black.
const STILL: int = 25
const HALF: int = 5 ## The step of a shake on which something breaks.
enum Shake { MINOR, BIG, BIGGER }
const SHAKES: Array[Dictionary] = [ ## `sXOffsets` and the three tables after it: what each step moves the egg by, and its size on it.
	{"steps": 10, "x": [-1, 1, 1, -1, -1, 1, 1, -1], "y": [], "wide": [], "tall": []},
	{"steps": 9, "x": [-2, 2, 2, -2, -2, 2, 2, -2], "y": [0, 0, 1, 1, 0, -1, -1], "wide": [1.0, 1.0, 1.1, 1.1, 1.1, 1.1, 1.1], "tall": [1.0, 1.0, 0.9, 0.9, 0.9, 0.9, 0.9]},
	{"steps": 10, "x": [-3, 3, 3, -3, -3, 3], "y": [0, 0, 1, 1, 1, -1, -1, -1], "wide": [1.0, 1.1, 1.1, 1.2, 1.2, 1.2, 1.1, 1.1], "tall": [1.0, 1.0, 0.9, 0.8, 0.7, 0.7, 0.8, 0.9]},
]
const MANAPHY_SOUNDS: Dictionary = {25: &"SEQ_SE_DP_W278", 80: &"SEQ_SE_DP_W080C", 142: &"SEQ_SE_DP_W361"}
const MANAPHY_GLOWS: int = 160
const NICKNAMED: int = 49 ## `RECORD_POKEMON_NICKNAMED`, which only Platinum counts here.

var mon: Dictionary
var _egg: Gen4Sprite
var _bars: Array[Gen4Sprite] = []
var _choice: Gen4SceneChoice ## HeartGold asks on the bottom screen.


func _init(game_data: GameData, game_state: Gen4State, who: Dictionary) -> void:
	super(game_data, game_state)
	mon = who
	paint_background(2)
	if family() == &"heartgold":
		_choice = Gen4SceneChoice.new(self, true)
	else:
		paint_unavailable()
	top.sprite_colours.load(files, BACKGROUND, Member.EGG_COLOURS, 0, 1)
	top.sprite_colours.load(files, BACKGROUND, Member.BAR_COLOURS, BAR_ROW, 1)
	_egg = top.sprite(Gen4Cells.open(files, BACKGROUND, Member.EGG, Member.EGG_CELLS, Member.EGG_ANIMATION), 0, EGG_AT, 2)
	_egg.visible = not _is_manaphy()
	for at: Vector2i in BARS:
		_bars.append(top.sprite(Gen4Cells.open(files, BACKGROUND, Member.BAR, Member.BAR_CELLS, Member.BAR_ANIMATION), 0, at))
		_bars.back().row = BAR_ROW
	add_mon(mon, MIDDLE).hidden = true
	mons[0].centre.y += mons[0].picture_y
	talk.open_box()
	keep_colours(top.colours)
	keep_colours(top.sprite_colours, 0, 1)
	keep_box_colours()


func _is_manaphy() -> bool:
	return int(mon["species"]) == Gen4Pics.MANAPHY


func _line(entry: Entry) -> String:
	return Gen4Text.filled(data.gen4_text(BANK[family()])[entry], {0: data.species(int(mon["species"]))["name"]})


func _play() -> void:
	var songs: Array = SONGS.get(family(), SONGS_ELSEWHERE)
	load_sparks(PARTICLES, int(_is_manaphy()))
	fade(DARK, 0, SCREEN)
	await lit()
	if not _is_manaphy():
		sounds.append({"kind": "silence"})
	sounds.append({"kind": "scene", "scene": SCENE, "id": songs[0]})
	if _is_manaphy():
		await _glow()
	else:
		await _crack()
	await _come_out()
	greet(mons[0], false)
	talk.say(_line(Entry.HATCHED))
	while playing(&"cry"):
		await stepped
	sounds.append({"kind": "fanfare", "id": songs[1]})
	while playing(&"fanfare") or talk.printing():
		await stepped
	await say(_line(Entry.NICKNAME))
	while mons[0].animating():
		await stepped
	var named: bool = await _ask()
	fade(0, DARK, SCREEN)
	await lit()
	finish({"name": await _name() if named else ""})


func _ask() -> bool:
	if _choice != null:
		return await _choice.ask(_line(Entry.YES), _line(Entry.NO))
	return await ask_yes_no([_line(Entry.YES), _line(Entry.NO)], TEXT_LAYER, Rect2i(25, 13, 6, 4), true)


func _name() -> String:
	var name: String = (await visit(Gen4NamingPage.new(data, state, Gen4NamingPage.Kind.MON, {"mon": mon}))).get("name", "")
	if name != "" and family() == &"platinum":
		Gen4FieldRecords.add(state, NICKNAMED)
	return name


# --- The egg ------------------------------------------------------------------------------------------------------

func _shake(how: Shake, breaks: Callable = Callable()) -> void: ## `EggHatch_ShakeEgg`
	var shake: Dictionary = SHAKES[how]
	for index: int in int(shake["steps"]):
		await stepped
		_egg.position += Vector2(_at(shake["x"], index, 0), _at(shake["y"], index, 0))
		_egg.scale = Vector2(_at(shake["wide"], index, 1), _at(shake["tall"], index, 1))
		if index == HALF and breaks.is_valid():
			breaks.call()
	await stepped


static func _at(list: Array, index: int, after: float) -> float:
	return list[index] if index < list.size() else after


func _break(frame: int, noise: StringName, shards: Array[int]) -> void:
	_egg.set_frame(frame)
	sound(noise)
	emit_sparks(shards)


func _sparks_out() -> void:
	while sparkling():
		await stepped


func _crack() -> void:
	await wait(STILL)
	sound(&"SEQ_SE_DP_EGG01")
	await wait(2)
	_egg.set_frame(1)
	await _shake(Shake.MINOR)
	_break(2, &"SEQ_SE_DP_EGG01", [])
	await _shake(Shake.MINOR)
	await _shake(Shake.BIG, _break.bind(3, &"SEQ_SE_DP_EGG01", [0] as Array[int]))
	await _sparks_out()
	await _shake(Shake.BIGGER, _break.bind(4, &"SEQ_SE_DP_EGG01", [1] as Array[int]))
	await _sparks_out()
	top.layer(TEXT_LAYER).visible = false
	await _shake(Shake.BIGGER, _break.bind(5, &"SEQ_SE_DP_BOWA3", [2, 3] as Array[int]))
	_egg.visible = false
	await wait(10)


func _glow() -> void: ## Manaphy's does not break.
	emit_sparks([0, 1, 2, 3])
	top.layer(TEXT_LAYER).visible = false
	for index: int in MANAPHY_GLOWS:
		await stepped
		if MANAPHY_SOUNDS.has(index):
			sound(MANAPHY_SOUNDS[index])


func _come_out() -> void: ## All white behind the bars, which draw apart.
	tint(0, 16, 0)
	mons[0].fade(0, 16, 0, Color.WHITE)
	var apart: bool = false
	while not apart or tinting() or mons[0].fading():
		await stepped
		apart = _open_bars()
	for bar: Gen4Sprite in _bars:
		bar.visible = false
	mons[0].hidden = false
	top.layer(TEXT_LAYER).visible = true
	await wait(STILL)
	mons[0].fade(16, 0, 0, Color.WHITE)
	tint(16, 0, 0)
	while tinting() or mons[0].fading():
		await stepped
	if not _is_manaphy():
		await _sparks_out()


func _open_bars() -> bool: ## Whether both have left the screen.
	_bars[0].position.y = maxi(int(_bars[0].position.y) - BAR_PACE, BARS_GONE[0])
	_bars[1].position.y = mini(int(_bars[1].position.y) + BAR_PACE, BARS_GONE[1])
	return int(_bars[0].position.y) == BARS_GONE[0] and int(_bars[1].position.y) == BARS_GONE[1]
