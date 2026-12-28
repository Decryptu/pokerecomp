class_name Gen5MusicalPage
extends Gen5StoryPage

## A show of the Pokémon Musical from curtain to curtain (`sta_acting.c`). Answers `liked`: for each performer, the places of the props that the audience liked.

const ARCHIVE: StringName = Gen5MusicalCast.ARCHIVE
const CURTAIN: int = 2 ## A background; its colours, characters and map:
const CURTAIN_ART := Vector3i(3, 9, 15)
const SCENERY: Array[int] = [30, 36, 46, 41] ## The first show's model and its three motions.
const SCENERY_AT := Vector3(16.0, 3.0, -6.0)
const SCENERY_SIZE: float = 0.2
const SCRIPT: int = 2 ## Of a show's archive.
const FADE: int = 3
const REST: int = 60
const ENDS: Array[StringName] = [&"SEQ_SE_MSCL_09", &"SEQ_SE_MSCL_10", &"SEQ_SE_MSCL_11"]

var stage: Gen5MusicalStage
var _director: Gen5MusicalDirector
var _cast: Gen5MusicalCast
var _lights: Gen5MusicalLights
var _seats: Gen5MusicalSeats
var _buttons: Gen5MusicalButtons
var _scenery: Gen5View
var _script: PackedByteArray


func _init(game_data: GameData, row: Dictionary) -> void: ## [param row] is `Gen5ScriptMusical`'s.
	super(game_data)
	var program: int = int(row["program"])
	var show: StringName = &"musical_program" if program == 0 else StringName("musical_program_%d" % program)
	_script = files.unpacked(show, SCRIPT)
	top.backdrop = false
	_scenery = scenery(top, files, files.unpacked(show, 0)[0])
	_cast = Gen5MusicalCast.new(top, data, row["performers"])
	stage = Gen5MusicalStage.new(_cast.performers, int(row["own"]), row["each"])
	_director = Gen5MusicalDirector.new(stage, files)
	_lights = Gen5MusicalLights.new(files)
	top.add_child(_lights)
	hang_curtain(self)
	_seats = Gen5MusicalSeats.new(self, stage, row["points"])
	_buttons = Gen5MusicalButtons.new(self, _cast.performers[stage.own], Gen5Wardrobe.new(files))
	_listen()


static func scenery(surface: Gen4Surface, from: Gen4Files, number: int) -> Gen5View: ## Behind a stage.
	var out: Gen5View = Gen5MusicalCast.view_of(surface)
	var motions: Array[int] = []
	motions.assign(SCENERY.slice(1).map(func(first: int) -> int: return first + number))
	var body: Gen4ModelBody = out.add(from, ARCHIVE, SCENERY[0] + number, motions, SCENERY_AT)
	body.place.scale = Vector3.ONE * SCENERY_SIZE
	return out


static func hang_curtain(page: Gen5StoryPage) -> Gen4Layer:
	page.top.colours.load(page.files, ARCHIVE, CURTAIN_ART.x, 0, 1)
	page.top.layer(CURTAIN).resize(64, 64)
	return page.paint(page.top, CURTAIN, ARCHIVE, CURTAIN_ART.y, CURTAIN_ART.z, 1)


func _listen() -> void:
	stage.heard.connect(sound)
	stage.sang.connect(music)
	stage.appealed.connect(_cast.appeal)
	stage.props_offered.connect(_buttons.offer)
	_buttons.chosen.connect(func(hand: int) -> void: stage.use(stage.own, hand))
	for who: Gen5MusicalPerformer in _cast.performers:
		who.heard.connect(sound)
		who.hushed.connect(_hush)


func _hush(id: StringName) -> void: ## They share a player, which goes on as long as one of them uses a prop.
	if _cast.performers.all(func(who: Gen5MusicalPerformer) -> bool: return who.used == null):
		sounds.append({"kind": "stop_sound", "id": id})


func step(now: Gen4Pad) -> void:
	super(now)
	_buttons.step(now, stage.is_using(stage.own))
	var way: int = int(now.down(PokeButton.RIGHT)) - int(now.down(PokeButton.LEFT))
	for frame: int in FRAMES:
		stage.tick(way)
		_director.tick()
		_cast.tick()
		stage.settle()
		_seats.tick()
	_show()


func _show() -> void:
	_cast.show(stage.scroll)
	_lights.show_stage(stage)
	_seats.show()
	top.layer(CURTAIN).scroll = Vector2i(stage.scroll, stage.curtain)
	_scenery.see_from(Gen5MusicalCast.eye(stage.scroll))
	_scenery.step()
	_scenery.camera.transform = Gen5MusicalCast.eye(stage.scroll)


func _tell() -> void:
	fade(DARK, 0, FADE)
	await shaded()
	await wait(REST)
	_director.begin(_script)
	while not _director.done() or playing(&"effect"):
		await stepped
	fade(0, DARK, FADE)
	await shaded()
	finish({"liked": stage.performers.map(func(who: Gen5MusicalPerformer) -> Array: return who.liked)})
