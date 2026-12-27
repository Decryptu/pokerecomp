class_name Gen4HallOfFameRecordsPage
extends Gen4Page

## The teams of the last victories, on Sinnoh's PCs (`applications/pc_hall_of_fame`): left and right go from
## one to another, up and down through their Pokémon.

const ARCHIVE: StringName = &"dendou_pc"
enum Member { MAP, TILES, COLOURS }
const BANK: Dictionary = {&"diamond": 313, &"platinum": 352}
enum Entry { TITLE, LEVEL, TRAINER, MALE, FEMALE, SLASH }
const TEXT_LAYER: int = 1
const WALL_LAYER: int = 2
const TITLE_AREA := Rect2i(1, 1, 30, 2)
const WORDS_AREA := Rect2i(1, 19, 30, 4)
const PAPER: int = 15
const PLACES: Array[Vector2i] = [Vector2i(120, 56), Vector2i(40, 56), Vector2i(200, 56), Vector2i(136, 112), Vector2i(216, 112), Vector2i(56, 112)]
const FAINT := Vector2i(8, 8) ## Of those that are not looked at.
const SPECIES_X: int = 94
const SLASH_X: int = 72
const GENDER_X: int = 174
const LEVEL_X: int = 194
const LINE: int = 16
const MOVE_COLUMN: int = 96
enum Change { NONE, CLEAR, HIDE, DRAW, WRITE }

var victories: Array ## Rows of `{number, date, team}`, the oldest first.
var at: int = 0 ## Counted from the newest.
var mon: int = 0
var _tells_moves: bool = false
var _change := Change.NONE
var _sprites: Array[Gen4Sprite] = []
var _title: Gen4Window
var _words: Gen4Window
var _texts: PackedStringArray
var _font: Gen4Font


func _init(game_data: GameData, state: Gen4State) -> void:
	super(game_data)
	victories = state.extra.get("hall_of_fame", [])
	_texts = data.gen4_text(BANK[Gen4Layout.family(data.id)])
	_font = Gen4Font.of(data)
	top.colours.load(files, ARCHIVE, Member.COLOURS)
	top.layer(WALL_LAYER).load_tiles(files, ARCHIVE, Member.TILES)
	top.layer(WALL_LAYER).load_map(files, ARCHIVE, Member.MAP)
	top.set_priority(TEXT_LAYER, 0)
	_title = _window(TITLE_AREA)
	_words = _window(WORDS_AREA)
	bottom.brightness = DARK
	if victories.is_empty():
		finish()
		return
	_draw_team()
	_write_all()
	fade(DARK, 0, 6, 1, Callable(), [top])


func _window(area: Rect2i) -> Gen4Window:
	var out: Gen4Window = top.window(TEXT_LAYER, area, 0)
	out.fill(PAPER)
	out.frame(data, Gen4Window.Frame.SYSTEM)
	return out


func team() -> Array:
	return victories[victories.size() - 1 - at]["team"]


func step(pad: Gen4Pad) -> void:
	if finished or fading():
		return
	if _change != Change.NONE:
		_go_on()
	elif pad.hit(PokeButton.B):
		sound(&"SEQ_SE_DP_PC_LOGOFF")
		fade(0, DARK, 6, 1, finish, [top])
	elif pad.hit(PokeButton.A):
		_tells_moves = not _tells_moves
		sound(&"SEQ_SE_DP_SELECT")
		_write_words()
	elif pad.hit(PokeButton.LEFT):
		_turn_to(at + 1)
	elif pad.hit(PokeButton.RIGHT):
		_turn_to(at - 1)
	elif pad.hit(PokeButton.UP):
		if mon > 0:
			_look_at(mon - 1)
		else:
			_turn_to(at + 1)
			mon = team().size() - 1
	elif pad.hit(PokeButton.DOWN):
		if mon < team().size() - 1:
			_look_at(mon + 1)
		else:
			_turn_to(at - 1)


func _turn_to(entry: int) -> void:
	at = posmod(entry, victories.size())
	mon = 0
	_change = Change.CLEAR
	_go_on()


func _go_on() -> void: ## `PCHallOfFame_DrawNewEntry`, one thing a step.
	match _change:
		Change.CLEAR:
			_title.fill(PAPER)
			_words.fill(PAPER)
		Change.HIDE:
			for sprite: Gen4Sprite in _sprites:
				sprite.visible = false
		Change.DRAW:
			_draw_team()
		Change.WRITE:
			_write_all()
	_change = (_change + 1) % Change.size() as Change


func _look_at(which: int) -> void: ## `PCHallOfFame_HighlightCurrentPokemon`
	mon = which
	for index: int in team().size():
		_sprites[index].parts = Gen4Palette.SOLID if index == mon else FAINT
		_sprites[index].z_index = Gen4Surface.depth(0, 0 if index == mon else index + 1)
	_cry()
	_write_words()


func _cry() -> void:
	sounds.append({"kind": "cry", "species": int(team()[mon]["species"]), "form": int(team()[mon]["form"]), "own": false})


func _draw_team() -> void: ## Which of them was in front stays so for the next team.
	for index: int in team().size():
		var picture: Array = Gen4SummaryRules.picture(data, team()[index])
		if index == _sprites.size():
			_sprites.append(top.sprite(picture[0], 0, PLACES[index], 0, index + 1))
			_sprites[index].palette = Gen4Palette.new(Gen4Palette.ROW)
		_sprites[index].show_cells(picture[0])
		_sprites[index].palette.put(picture[1])
		_sprites[index].parts = Gen4Palette.SOLID if index == mon else FAINT
		_sprites[index].visible = true
	_cry()


func _write_all() -> void:
	var victory: Dictionary = victories[victories.size() - 1 - at]
	var date: Array = victory["date"]
	_title.fill(PAPER)
	_title.write(_font, Gen4Text.filled(_texts[Entry.TITLE], {
		0: str(int(victory["number"])), 1: str(2000 + int(date[0])), 2: data.gen4_names(&"month_names")[int(date[1]) - 1], 3: str(int(date[2])),
	}))
	_write_words()


func _write_words() -> void:
	var shown: Dictionary = team()[mon]
	_words.fill(PAPER)
	if _tells_moves:
		_write_moves(shown["moves"])
		return
	_words.write(_font, String(shown["nickname"]))
	_words.write(_font, _texts[Entry.SLASH], SLASH_X)
	_words.write(_font, String(data.species(int(shown["species"]))["name"]), SPECIES_X)
	match Gen4Mon.gender(data, shown):
		Gen4Mon.GENDER_MALE:
			_words.write(_font, _texts[Entry.MALE], GENDER_X)
		Gen4Mon.GENDER_FEMALE:
			_words.write(_font, _texts[Entry.FEMALE], GENDER_X)
	_words.write(_font, Gen4Text.filled(_texts[Entry.LEVEL], {0: Gen4SummaryText.padded(int(shown["level"]), 4)}), LEVEL_X)
	_words.write(_font, _texts[Entry.TRAINER], 0, LINE)
	_words.write(_font, String(shown["ot_name"]), _font.text_width(_texts[Entry.TRAINER]), LINE)


func _write_moves(moves: Array) -> void:
	for index: int in moves.size():
		if int(moves[index]) == 0:
			return
		_words.write(_font, String(data.move(int(moves[index]))["name"]), (index & 1) * MOVE_COLUMN, index / 2 * LINE)
