class_name Gen4PoffinFeedingPage
extends Gen4ScenePage

## `poffin_case/cutscene.c`: a Pokémon runs up to a Poffin, eats it, and shows what it thinks of it.

const ARCHIVE: StringName = &"porudemo"
enum Member { TOP_COLOURS, BOTTOM_COLOURS, TOP_TILES, BOTTOM_TILES, TOP_MAP, BOTTOM_MAP }
const BANKS: Dictionary = {&"diamond": 411, &"platinum": 462}
const ENTRIES: Dictionary[int, int] = {1: 0, -1: 1, 0: 2} ## By [method Gen4Poffins.liking].
const FAR := Vector2i(128, 96)
const NEAR := Vector2i(0, 16) ## From there.
const THROWN_FROM := Vector2(128, 224)
const RUN: int = 24
const RETREAT: int = 8
const REST: int = 5
const HOP: int = 9
const HOPS: int = 3
const SHAKES: Array[int] = [0, 2, 0, -2, 0]
const SHAKING: int = 32
const READ: int = 90 ## Steps until the message goes by itself.

var liking: int
var _mon: Dictionary
var _poffin: Gen4Sprite


func _init(game_data: GameData, game_state: Gen4State, mon: Dictionary, poffin: Dictionary) -> void:
	super(game_data, game_state)
	_mon = mon
	liking = Gen4Poffins.liking(poffin, int(mon["personality"]))
	_paint(top, 2, Member.TOP_COLOURS, Member.TOP_TILES, Member.TOP_MAP)
	_paint(bottom, 0, Member.BOTTOM_COLOURS, Member.BOTTOM_TILES, Member.BOTTOM_MAP)
	add_mon(mon, FAR).actor.flip_x = not bool(data.species(int(mon["species"])).get("no_flip", false))
	top.sprite_colours.load(files, Gen4PoffinCaseView.POFFIN_ARCHIVE, Gen4PoffinCaseView.FIRST_POFFIN_COLOURS + int(poffin["type"]), 0, 1)
	_poffin = top.sprite(Gen4Cells.open(files, Gen4PoffinCaseView.POFFIN_ARCHIVE, 0, 1, 2).one_row(), 0, THROWN_FROM, 1)
	_poffin.visible = false


func _paint(screen: Gen4Surface, layer: int, colours: Member, tiles: Member, map: Member) -> void:
	screen.colours.load(files, ARCHIVE, colours)
	screen.layer(layer).load_tiles(files, ARCHIVE, tiles)
	screen.layer(layer).load_map(files, ARCHIVE, map)


func _play() -> void:
	await wait(REST)
	fade(DARK, 0)
	await lit()
	await _eat()
	sounds.append({
		"kind": "cry", "species": int(_mon["species"]), "form": int(_mon.get("form", 0)), "variation": Gen4AudioCries.Way.PINCH if liking < 0 else Gen4AudioCries.Way.NORMAL,
	})
	await stepped
	while playing(&"cry"):
		await stepped
	await _step_back()
	await _react()
	await say(Gen4Text.filled(data.gen4_text(BANKS[family()])[ENTRIES[liking]], {0: _mon["nickname"]}))
	for index: int in READ:
		await stepped
		if pad.hit(PokeButton.A) or pad.hit(PokeButton.B):
			break
	talk.close_box()
	leave()


func _eat() -> void:
	_poffin.visible = true
	for index: int in RUN:
		var part: float = index / float(RUN)
		mons[0].stretch = Vector2i.ONE * (Gen4BattleMon.WHOLE + int(part * Gen4BattleMon.WHOLE / 2))
		mons[0].centre = FAR + Vector2i(Vector2(NEAR) * part)
		mons[0].offset.y = _hop(index)
		_poffin.scale = Vector2.ONE * (1.0 - part / 2.0)
		_poffin.position = THROWN_FROM.lerp(FAR, part) + Vector2(0, -64.0 * sin(deg_to_rad(int(180 * part))))
		_poffin.visible = index < RUN - 1
		await stepped
	mons[0].stretch = Vector2i.ONE * (Gen4BattleMon.WHOLE * 3 / 2)
	mons[0].centre = FAR + NEAR
	mons[0].offset.y = 0
	await wait(REST)


static func _hop(index: int) -> int:
	var from_top: int = index % HOP - 4
	return floori(-1.4 * (16 - from_top * from_top))


func _step_back() -> void:
	for index: int in RETREAT:
		mons[0].stretch = Vector2i.ONE * (Gen4BattleMon.WHOLE if index == RETREAT - 1 else Gen4BattleMon.WHOLE * 3 / 2 - 16 * index)
		mons[0].centre.y = FAR.y + NEAR.y - 2 * index
		mons[0].offset.y = 0 if index == RETREAT - 1 else floori(-6.0 * sin(deg_to_rad(int(22.5 * index))))
		await stepped
	await wait(REST)


func _react() -> void:
	if liking > 0:
		for index: int in HOP * HOPS:
			await stepped
			mons[0].offset.y = _hop(index)
	elif liking < 0:
		for index: int in SHAKING:
			await stepped
			mons[0].offset.x = SHAKES[index % SHAKES.size()]
	mons[0].offset = Vector2i.ZERO
