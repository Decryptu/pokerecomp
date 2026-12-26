class_name Gen4HeartGoldCreditsPage
extends Gen4Page

## HeartGold and SoulSilver's credits (`credits.c`): pages of names on one screen and a play on the other, the two changing
## places with each scene, and "THE END" after them.

const ARCHIVE: StringName = &"ending"
const BANK: int = 440
const TITLES: Dictionary = {RomRegistry.HEARTGOLD: 0, RomRegistry.SOULSILVER: 1}
const LASTS: int = 4976
const FADE: int = 30
const PAGES: int = 43
const PAGE_ROW: int = 4 ## Bytes: from when, and how long.
const LINE_ROW: int = 8 ## Bytes: page, across, down, and the text.
const TITLE_Y: int = 70
const WORDS := Rect2i(3, 0, 24, 24)
const WORDS_LAYER: int = 1
const WORDS_PRIORITY: int = 2
const INK := Vector3i(1, 2, 0)
const SKIP_FADE: int = 26
const END_LAYER: int = 1
const END_TILES: int = 6
const END_MAP: int = 19
const END_FADE: int = 60
const BEFORE_MUSIC: int = 380
enum Page { SHOWN, GONE, COMING, GOING }

var state: Gen4State
var words: Gen4Surface ## The screen with the names, the second engine's.
var stage: Gen4Surface ## The one with the play.
var _again: bool
var _playing: bool = false
var _ended: bool = false
var _timer: int = 0
var _waited: int = 0
var _dancers: Gen4HeartGoldCreditsDancers
var _actors: Gen4HeartGoldCreditsActors
var _window: Gen4Window
var _texts: PackedStringArray
var _pages: PackedByteArray
var _lines: PackedByteArray
var _line: int = 1 ## The next to write; the first is the title's.
var _page: int = 0
var _page_state: Page = Page.SHOWN
var _page_time: int = 0


func _init(game_data: GameData, game_state: Gen4State, again: bool) -> void:
	super(game_data)
	state = game_state
	_again = again
	words = top
	stage = bottom
	_texts = data.gen4_text(BANK)
	_pages = files.member(&"table/credits_pages")
	_lines = files.member(&"table/credits_lines")
	_dancers = Gen4HeartGoldCreditsDancers.new(files, [words, stage])
	_actors = Gen4HeartGoldCreditsActors.new(files, stage, state.gender)
	_window = text_window(words, WORDS_LAYER, WORDS)
	_window.colours(INK.x, INK.y, INK.z)
	_window.fill(INK.z)
	_window.write(Gen4Font.of(data), _texts[TITLES[data.id]], 0, TITLE_Y)
	words.set_priority(WORDS_LAYER, WORDS_PRIORITY)
	sounds.append({"kind": "scene", "scene": Gen4AudioEngine.Scene.ENDING, "id": &"SEQ_GS_ENDING"})
	fade(DARK, 0, FADE, 1, set.bind(&"_playing", true))


func step(pad: Gen4Pad) -> void:
	if _ended:
		if not fading():
			_wait_at_end(pad)
		return
	if _playing:
		_play(pad)
	_dancers.step()
	_actors.step()


func _play(pad: Gen4Pad) -> void:
	if _again and (pad.hit(PokeButton.START) or pad.touched):
		sounds.append({"kind": "fade_out_music", "frames": SKIP_FADE})
		_close()
		return
	_timer += 1
	_turn_pages()
	if _dancers.change(_timer):
		_change_places()
	_actors.play(_timer)
	if _timer >= LASTS:
		_close()


func _close() -> void:
	_playing = false
	fade(0, DARK, FADE, 1, _show_end)


func _change_places() -> void: ## `GfGfx_SwapDisplay`
	var above: Node = top.get_parent()
	var below: Node = bottom.get_parent()
	if above != null and below != null:
		above.remove_child(top)
		below.remove_child(bottom)
		above.add_child(bottom)
		below.add_child(top)
	var kept: Gen4Surface = top
	top = bottom
	bottom = kept


func _turn_pages() -> void: ## `HandlePageDisplay`
	if _page >= PAGES:
		return
	match _page_state:
		Page.SHOWN:
			_page_time += 1
			if _page_time >= _pages.decode_u16(_page * PAGE_ROW + 2):
				_show_words(false)
				_page_state = Page.GOING
		Page.GOING:
			_page += 1
			_write_page()
			_page_state = Page.GONE
		Page.GONE:
			if _timer == _pages.decode_u16(_page * PAGE_ROW):
				_show_words(true)
				_page_state = Page.COMING
		Page.COMING:
			_page_time = 0
			_page_state = Page.SHOWN


func _show_words(shown: bool) -> void: ## `TogglePageDisplayCB`, which leaves the background a dot to the right from its first time on.
	words.layer(WORDS_LAYER).visible = shown
	_window.position.x = WORDS.position.x * Nds2d.TILE + 1


func _write_page() -> void: ## `LoadPage`
	if _page >= PAGES:
		return
	_window.fill(INK.z)
	while _line * LINE_ROW < _lines.size() and _lines.decode_u16(_line * LINE_ROW) == _page:
		var row: int = _line * LINE_ROW
		_window.write(Gen4Font.of(data), _texts[_lines.decode_u32(row + 4)], _lines[row + 2], _lines[row + 3])
		_line += 1


func _show_end() -> void:
	_ended = true
	_dancers.close()
	_actors.close()
	stage.layer(END_LAYER).load_tiles(files, ARCHIVE, END_TILES)
	stage.layer(END_LAYER).load_map(files, ARCHIVE, END_MAP)
	if stage != top:
		_change_places()
	fade(DARK, 0, 1, 1, Callable(), [top] as Array[Gen4Surface])


func _wait_at_end(pad: Gen4Pad) -> void:
	if pad.hit(PokeButton.START) or pad.hit(PokeButton.A) or pad.touched:
		fade(0, DARK, END_FADE, 1, finish, [top] as Array[Gen4Surface])
		return
	_waited += 1
	if _waited == BEFORE_MUSIC:
		music(&"SEQ_GS_ENDING2")
