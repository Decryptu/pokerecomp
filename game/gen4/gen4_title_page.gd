class_name Gen4TitlePage
extends Gen4Page

## A cartridge's title screen (`title_screen.c`): the game's name above, and its legendary Pokemon
## below. The result's `action` is `start`, or `restart` when nobody has pressed anything for so
## long that the games show their opening again.

enum State { ENTER, SOUND, RUN, LEAVE }

const ARCHIVE: StringName = &"titledemo"
const HOLD: int = 30 ## Steps before a button is heard.
const FADE_OUT: int = 60 ## Of the music.
const PROMPT_ROW: int = 2
const LETTER_SPACE: int = 1

var song: StringName = &"SEQ_TITLE01" ## For the caller of [method backdrop] to play.
var view: Gen4TitleView
var _state: State = State.SOUND
var _backdrop: bool = false
var _begun: bool = false
var _held: int = 0
var _waited: int = 0 ## Steps a button has been waited for.
var _count: int = 0 ## The prompt's.
var _left: int = 0 ## Steps since it was left.
var _action: StringName
var _asked := Callable() ## A fade to begin on the next step: on the one it is asked for, the games show where it starts from.


static func of(game_data: GameData) -> Gen4TitlePage:
	match Gen4Layout.family(game_data.id):
		&"heartgold": return Gen4TitleJohto.new(game_data)
		&"platinum": return Gen4TitlePlatinum.new(game_data)
	return Gen4TitleDiamond.new(game_data)


static func backdrop(game_data: GameData) -> Gen4TitlePage: ## The launcher's: settled, never over, and without its lettering.
	var out: Gen4TitlePage = of(game_data)
	out._backdrop = true
	out._state = State.RUN
	out._strip()
	for _shown: int in 2:
		out.step(Gen4Pad.new())
	return out


func _init(game_data: GameData) -> void:
	super(game_data)
	for surface: Gen4Surface in [top, bottom]:
		surface.brightness = _ground()


func _ground() -> int: ## What the screens are before it, black or white.
	return DARK


func step(pad: Gen4Pad) -> void:
	if _asked.is_valid():
		_asked.call()
		_asked = Callable()
	match _state:
		State.ENTER:
			_enter()
		State.SOUND:
			title_music(song)
			_state = State.RUN
		State.RUN:
			_run()
			if not _backdrop:
				_listen(pad)
		State.LEAVE:
			_left += 1
			_leave()


func enter() -> void: ## Has it come in as it does after the movie, where the cartridge has a way to.
	pass


func _enter() -> void:
	pass


func _listen(pad: Gen4Pad) -> void: ## Not at once, and on the step the first button is heard the prompt is not yet blinking.
	if _held < HOLD:
		_held += 1
		return
	_waited += 1
	if _chosen(pad):
		_action = &"start"
	elif _waited > _patience():
		_action = &"restart"
	else:
		_idle()
		return
	sounds.append({"kind": "fade_out_music", "frames": FADE_OUT})
	_state = State.LEAVE
	_answer()


func _run() -> void: ## `TitleScreen_RenderMain`
	if _begun:
		if not _backdrop:
			_blink(_state == State.RUN and _held == HOLD)
	else:
		_begun = true
		for surface: Gen4Surface in [top, bottom]:
			surface.brightness = 0
	view.step()


func _chosen(pad: Gen4Pad) -> bool:
	return pad.hit(PokeButton.A) or pad.hit(PokeButton.START)


func _patience() -> int:
	return 900


func _idle() -> void:
	pass


func _blink(_on: bool) -> void:
	pass


func _strip() -> void: ## All its lettering goes, for good.
	pass


func _answer() -> void: ## What is done on the step it is left.
	pass


func _leave() -> void: ## The music out first, then the picture.
	if _left > FADE_OUT:
		return
	_run()
	if _left == FADE_OUT:
		sounds.append({"kind": "stop_music"})
		_close()


func _close(white: bool = false) -> void:
	_asked = wipe.bind(true, 0, 6, 1, white, finish.bind({"action": _action}))


func _write_prompt(surface: Gen4Surface, layer: int, area: Rect2i, bank: int, ink: int) -> void:
	var window: Gen4Window = surface.window(layer, area, PROMPT_ROW)
	var font: Gen4Font = Gen4Font.of(data)
	var text: String = Gen4Text.plain(data.gen4_text(bank)[0])
	window.colours(ink, ink, 0)
	window.fill(0)
	window.write(font, text, (area.size.x * Nds2d.TILE - font.text_width(text, LETTER_SPACE)) / 2, 0, LETTER_SPACE)
