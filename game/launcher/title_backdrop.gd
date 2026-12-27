class_name Gen2LauncherTitleBackdrop
extends Node

## A non-interactive title-screen loop for the launcher backdrop: never the boot
## cinema, plus the cartridge sound driver playing its title music at
## [constant VOLUME_SCALE] of the player's settings. [Gen2TitleScene] over
## [Gen2TitlePage], a `DisplayTitleScreen`-only [Gen1Opening] over
## [Gen1OpeningPage], [method Gen3TitleScreen.backdrop], or the legendary on the
## lower screen of [method Gen4TitlePage.backdrop], drawn by the renderer.

signal arrived ## [method show_game] can show now what it could not.

const FRAME_TIME: float = 1.0 / 60.0
const MAX_STEPS_PER_TICK: int = 4
## The backdrop plays under an interface rather than as the game, so it takes
## half of whatever the app block's music volume is.
const VOLUME_SCALE: float = 0.5
const RECORDING: Dictionary = {"kind": "recording", "id": 0}


## The copyright is the final tile row on every one of them.
const COPYRIGHT_TOP: int = 136

## `DisplayTitleScreen`'s entrance ends on `PlayMusic MUSIC_TITLE_SCREEN`, the
## frame the title has settled on, and the backdrop opens there. A bound.
const MAX_SETTLE_FRAMES: int = 600

var _data: GameData = null
var _page: Gen2TitlePage = null
var _scene: Gen2TitleScene = null
var _gen1_page: Gen1OpeningPage = null
var _gen1: Gen1Opening = null
var _sine: Gen2BattleAnimData = null
var _texture: Texture2D = null
var _elapsed: float = 0.0
var _audio: Gen2AudioPlayer = null
var _gen3: Gen3TitleScreen = null
var _gen3_audio: Gen3AudioPlayer = null
var _gen4: Gen4Page = null # A `Gen4TitlePage` or a `Gen5TitlePage`.
var _gen4_screen: Gen4Display = null
var _gen4_audio: Gen4Audio = null
var _awaits_gen4: bool = false
var _awaited: StringName = &""
var _idle_frame: bool = false ## A DS page steps on every other hardware frame.


func _ready() -> void:
	set_process(false)


## Starts or resumes [param data]'s title. Answers the live texture the shell
## should display, or null when this cache does not carry title-screen art, or
## until [signal arrived].
func show_game(data: GameData) -> Texture2D:
	_awaited = Gen4Code.PARTS[&"title"][data.generation] if data != null and RomRegistry.is_ds(data.generation) else &""
	_awaits_gen4 = _awaited != &"" and not Gen4Code.is_ready(_awaited)
	if data == null or _awaits_gen4:
		hide_backdrop()
		set_process(_awaits_gen4)
		return null
	if _data != data:
		_data = data
		_stop_music()
		var tiled: bool = data.generation < RomRegistry.GEN3
		_page = Gen2TitlePage.from_data(data) if tiled else null
		_gen1_page = Gen1OpeningPage.from_data(data) if tiled else null
		_sine = Gen2BattleAnimData.from_game_data(data) if tiled else null
		# A game change gets a new resource so the shell can crossfade to it. A
		# loop restart keeps the existing resource because the shell holds it.
		_texture = null
		_restart()
	if not _playing():
		set_process(false)
		_stop_music()
		return null
	set_process(true)
	_start_music()
	return _texture


func hide_backdrop() -> void:
	set_process(false)
	_elapsed = 0.0
	_stop_music()


func _process(delta: float) -> void:
	if _awaits_gen4:
		if Gen4Code.is_ready(_awaited):
			_awaits_gen4 = false
			arrived.emit()
		return
	if not _playing() or _texture == null:
		return
	_elapsed += delta
	var steps: int = mini(int(_elapsed / FRAME_TIME), MAX_STEPS_PER_TICK)
	if steps <= 0:
		return
	_elapsed -= float(steps) * FRAME_TIME
	for _step: int in steps:
		_advance()
	if _gen4 != null:
		_gen4_screen.refresh()
		_hold_music()
		return
	var frame: Image = _frame()
	if frame != null:
		(_texture as ImageTexture).update(frame)
	_hold_music()


func _playing() -> bool:
	return _gen3 != null or _gen4 != null or (_page != null and _scene != null) or (_gen1_page != null and _gen1 != null)


func _advance() -> void:
	if _gen3 != null:
		_gen3.frame([] as Array[int], [] as Array[int])
		return
	if _gen4 != null:
		_idle_frame = not _idle_frame
		if not _idle_frame:
			_gen4.advance(Gen4Pad.new())
		return
	if _gen1 != null:
		# The events are dropped: the piece playing is this node's own.
		_gen1.advance_frame()
		if _gen1.finished():
			_restart()
		return
	_scene.advance_frame()
	if _scene.finished():
		_restart()


func _frame() -> Image:
	if _gen3 != null:
		return _gen3.picture()
	if _gen1 != null:
		return _clean_frame(_gen1_page.draw(_gen1))
	return _clean_frame(_page.draw(_scene)) if _scene != null else null


func _restart() -> void:
	_elapsed = 0.0
	_scene = null
	_gen1 = null
	_gen3 = null
	_close_gen4()
	if _data != null and RomRegistry.is_ds(_data.generation):
		_open_gen4()
		return
	if _data != null and _data.generation == RomRegistry.GEN3:
		_gen3 = Gen3TitleScreen.backdrop(_data)
	elif _data != null and _gen1_page != null:
		_gen1 = Gen1Opening.create(_data, null, true)
		_settle_gen1()
	elif _data != null and _page != null:
		_scene = Gen2TitleScene.create(_data.id, _sine)
	var frame: Image = _frame()
	if frame == null:
		_texture = null
	elif _texture == null:
		_texture = ImageTexture.create_from_image(frame)
	else:
		(_texture as ImageTexture).update(frame)


## Its picture is the renderer's own texture, so nothing is copied from one frame
## to the next.
func _open_gen4() -> void:
	_gen4 = Gen4Code.part(&"title", _data.generation).backdrop(_data)
	_gen4_screen = Gen4Display.new()
	_gen4_screen.visible = false
	add_child(_gen4_screen)
	_gen4_screen.show_page(_gen4)
	_gen4_screen.refresh()
	_texture = _gen4_screen.screen(1).get_texture()


func _close_gen4() -> void:
	if _gen4 == null:
		return
	_gen4_screen.show_page(null)
	_gen4_screen.queue_free()
	_gen4.close()
	_gen4_screen = null
	_gen4 = null


func _settle_gen1() -> void:
	for _step: int in MAX_SETTLE_FRAMES:
		for event: Dictionary in _gen1.advance_frame():
			if StringName(event.get("type", &"")) == &"play_music":
				return
		if _gen1.finished():
			return


## The player is built on the first backdrop rather than in `_ready`, so a
## headless run, a test or a screenshot tool never wakes the driver.
func _start_music() -> void:
	if _data == null:
		return
	if _gen3 != null:
		_start_gen3_music()
		return
	if _gen4 != null:
		_start_gen4_music()
		return
	var record: Dictionary = _title_music()
	if record.is_empty():
		return
	if _audio == null:
		_audio = Gen2AudioPlayer.new()
		_audio.volume_scale = VOLUME_SCALE
		add_child(_audio)
	# A second request for the piece already playing is continued rather than
	# restarted, so returning to the shelf does not start the tune over.
	_audio.play_record(record, &"music", _audio_assets())


## This driver renders on a thread of its own, so it lives as long as the picture.
func _start_gen3_music() -> void:
	if _gen3_audio == null:
		_gen3_audio = Gen3AudioPlayer.new()
		_gen3_audio.volume_scale = VOLUME_SCALE
		_gen3_audio.open(_data)
		add_child(_gen3_audio)
	if _gen3_audio.music_silent():
		_gen3_audio.restart_music(_gen3.song)


func _start_gen4_music() -> void: ## These songs loop on their own, but for a recorded one, the only one a page has no number for.
	var song: Variant = _gen4.get(&"song")
	if _gen4_audio != null:
		if song == null and not _gen4_audio.playing(&"recording"):
			_gen4_audio.take(RECORDING)
		return
	_gen4_audio = Gen4Code.part(&"audio", _data.generation).new()
	_gen4_audio.volume_scale = VOLUME_SCALE
	add_child(_gen4_audio)
	_gen4_audio.open(_data)
	if song != null:
		_gen4_audio.enter_scene(Gen4AudioEngine.Scene.TITLE, song)


## `MUSIC_TITLE` on Crystal, `MUSIC_TITLE_SCREEN` in `Init`'s own bank below.
func _title_music() -> Dictionary:
	if _data.generation == RomRegistry.GEN1:
		return _data.gen1_sound(Gen1Movie.AUDIO_BANK, Gen1Opening.MUSIC_TITLE_SCREEN)
	return _data.world_audio(&"music", Gen2BootCinema.MUSIC_TITLE)


func _stop_music() -> void:
	if _gen3_audio != null:
		_gen3_audio.queue_free()
		_gen3_audio = null
	if _gen4_audio != null:
		_gen4_audio.queue_free()
		_gen4_audio = null
	if _audio == null:
		return
	_audio.stop_all()


## The music is a property of the backdrop being up, checked on the frames it
## draws rather than started by whichever event brought it back: while there is
## a picture there is a piece playing, and one that ends starts again.
func _hold_music() -> void:
	if _audio != null and _audio.music_playing():
		return
	_start_music()


## The two blobs [Gen2SoundEngine] reads outside a record.
func _audio_assets() -> Dictionary:
	return _data.audio_assets()


func _lettering() -> Array[Rect2i]:
	if _gen1 != null:
		return Gen1Opening.title_lettering(_data.id)
	return Gen2TitlePage.lettering(_data.id)


## Removes the title lettering from the launcher copy alone; every gameplay
## caller still receives the cartridge-accurate frame.
func _clean_frame(frame: Image) -> Image:
	if frame == null:
		return null
	var field: Color = frame.get_pixel(0, 0)
	for cells: Rect2i in _lettering():
		frame.fill_rect(cells, field)
	# Preserve each profile's lower-band colour instead of imposing a colour of
	# the launcher's own.
	for y: int in range(COPYRIGHT_TOP, frame.get_height()):
		frame.fill_rect(Rect2i(0, y, frame.get_width(), 1), frame.get_pixel(0, y))
	return frame
