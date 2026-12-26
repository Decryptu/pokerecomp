class_name Gen4BugCatchPage
extends Gen4Page

## The Bug-Catching Contest's screen after a catch (`overlay_111`): the new one beside the one kept so far, and
## which of them stays. [member result] is `{"new": bool}`.

const ARCHIVE: StringName = &"a/1/7/3"
const BANK: int = 29
enum Member { COLOURS, TILES, LOWER_MAP, UPPER_MAP, BARS, SPRITE_COLOURS, SPRITES, CELLS, MOTIONS }
enum Entry { CAUGHT, SWAP, TOOK, KEPT, NAME, MALE }
enum { NEW, OLD }
const BACK: int = 0
const TALK: int = 1
const PANELS: Array[int] = [2, 3] ## The layer of each panel's writing.
const MIDDLE: int = 128
const ALONE: int = 72
const ROWS: Array[int] = [32, 112] ## Of both panels, the new one's first.
const GONE: Array[int] = [-50, 242] ## Where the one let go is heading.
const BELOW: int = 232 ## Past it nothing is moved any more.
const ICON := Vector2i(-44, -8)
const ICON_ROW: int = 2 ## The Pokémon's colours follow the panels'.
const NAME := Rect2i(-2, -2, 8, 2) ## In tiles from the panel's middle, as the ones after it.
const GENDER := Rect2i(6, -2, 1, 2)
const LEVEL := Rect2i(-8, 1, 5, 1)
const HEALTH := Rect2i(-2, 1, 3, 1)
const MOST := Rect2i(1, 1, 5, 1)
const BAR := Vector2i.ZERO
const BAR_TILES: int = 6
const BAR_FIRST: Dictionary[int, int] = {Gen4PartyPanels.Icon.RED: 19, Gen4PartyPanels.Icon.YELLOW: 10}
const BAR_GREEN: int = 1
const GENDERS: Array[Vector2i] = [Vector2i(7, 8), Vector2i(3, 4)] ## Ink and shadow.
const QUESTION := Vector2i(25, 10)
const QUESTION_TILE: int = 0xC8
const QUESTION_ROW: int = 6
const FADE: int = 6

var _speed: int = 1
var _mons: Array[Dictionary] = []
var _places: Array[int] = [ALONE, ALONE]
var _targets: Array[int] = [ALONE, ALONE]
var _sprites: Array[Array] = [[], []]
var _arrow: Gen4Sprite
var _box: Gen4Window
var _printer: Gen4Printer
var _prompt: Gen4YesNoPrompt
var _next: Callable
var _keeps_new: bool = true


func _init(game_data: GameData, game_state: Gen4State, caught: Dictionary, kept: Dictionary) -> void:
	super(game_data)
	_mons = [caught, kept]
	for side: int in 2:
		var screen: Gen4Surface = [bottom, top][side]
		screen.colours.load(files, ARCHIVE, Member.COLOURS)
		screen.layer(BACK).load_tiles(files, ARCHIVE, Member.TILES)
		screen.layer(BACK).load_map(files, ARCHIVE, [Member.LOWER_MAP, Member.UPPER_MAP][side])
	for row: Vector2i in [Vector2i(BACK, 3), Vector2i(PANELS[NEW], 1), Vector2i(PANELS[OLD], 1), Vector2i(TALK, 0)]:
		bottom.set_priority(row.x, row.y)
	bottom.sprite_colours.load(files, ARCHIVE, Member.SPRITE_COLOURS, 0, ICON_ROW)
	bottom.sprite_colours.put(Gen4Pics.icon_colours(data), ICON_ROW * Gen4Palette.ROW, 3 * Gen4Palette.ROW)
	_box = text_window(bottom, TALK, Gen4Talk.BOX)
	_box.frame(data, Gen4Window.Frame.MESSAGE, int(game_state.options.get("frame", 0)))
	_speed = Gen4Printer.SPEEDS[clampi(int(game_state.options.get("text_speed", 1)), 0, 2)]
	if kept.is_empty():
		_panel(NEW, ALONE)
		_say(Entry.CAUGHT, _wait_to_leave)
	else:
		_panel(NEW, ROWS[NEW])
		_panel(OLD, ROWS[OLD])
		_arrow = bottom.sprite(_cells(), 1, Vector2i(MIDDLE, ALONE), 2, 0)
		_arrow.row = 1
		_say(Entry.SWAP, _ask)
	fade(DARK, 0, FADE)


func _cells() -> Gen4Cells:
	return Gen4Cells.open(files, ARCHIVE, Member.SPRITES, Member.CELLS, Member.MOTIONS)


func _say(entry: Entry, next: Callable) -> void: ## [param next] is called every step once it was read.
	var names: Dictionary = {}
	for which: int in 2:
		if not _mons[which].is_empty():
			names[which] = _species(which)
	_box.fill(Gen4Font.PAPER)
	_printer = Gen4Printer.new(_box, Gen4Font.of(data, Gen4Font.MESSAGE), Gen4Text.filled(data.gen4_text(BANK)[entry], names))
	_printer.speed = _speed
	_next = next


func _species(which: int) -> String:
	return data.species(int(_mons[which]["species"]))["name"]


# --- A panel ---------------------------------------------------------------------------------------------------

func _panel(which: int, y: int) -> void:
	var mon: Dictionary = _mons[which]
	var species: int = int(mon["species"])
	var form: int = int(mon.get("form", 0))
	_places[which] = y
	_targets[which] = y
	var icon: Gen4Sprite = bottom.sprite(Gen4Pics.icon(data, species, form), 1, Vector2i(MIDDLE, y) + ICON, 2, 0)
	icon.row = ICON_ROW + Gen4Pics.icon_row(data, species, form)
	_sprites[which] = [bottom.sprite(_cells(), 0, Vector2i(MIDDLE, y), 2, 1), icon]
	_window(which, NAME).write(Gen4Font.of(data), _species(which), 4, 1)
	var gender: int = Gen4Mon.gender(data, mon)
	if gender < GENDERS.size():
		var mark: Gen4Window = _window(which, GENDER)
		mark.colours(GENDERS[gender].x, GENDERS[gender].y, 0)
		mark.write(Gen4Font.of(data), data.gen4_text(BANK)[Entry.MALE + gender], 0, 1)
	var most: int = Gen4Mon.max_hp(mon)
	var level: Gen4Window = _window(which, LEVEL)
	Gen4Digits.mark(level, data, Gen4Digits.Mark.LEVEL, Vector2i.ZERO)
	Gen4Digits.number(level, data, int(mon["level"]), Vector2i(2 * Nds2d.TILE, 0), 3)
	Gen4Digits.number(_window(which, HEALTH), data, int(mon["hp"]), Vector2i.ZERO, 3)
	var whole: Gen4Window = _window(which, MOST)
	Gen4Digits.mark(whole, data, Gen4Digits.Mark.SLASH, Vector2i.ZERO)
	Gen4Digits.number(whole, data, most, Vector2i(Nds2d.TILE, 0), 3)
	_bar(which, int(mon["hp"]), most)


func _corner(which: int) -> Vector2i:
	return Vector2i(MIDDLE, _places[which]) / Nds2d.TILE


func _window(which: int, area: Rect2i) -> Gen4Window:
	var out: Gen4Window = text_window(bottom, PANELS[which], Rect2i(_corner(which) + area.position, area.size))
	out.colours(Gen4Font.INK, Gen4Font.SHADOW, 0)
	out.fill(0)
	return out


func _bar(which: int, now: int, most: int) -> void: ## `ov111_021E5D2C`
	var layer: Gen4Layer = bottom.layer(PANELS[which])
	layer.load_tiles(files, ARCHIVE, Member.BARS, BAR_GREEN)
	var first: int = BAR_FIRST.get(Gen4PartyPanels.health(now, most), BAR_GREEN)
	var left: int = maxi(now * BAR_TILES * Nds2d.TILE / most, int(now > 0))
	for tile: int in BAR_TILES:
		layer.put_entry(_corner(which).x + BAR.x + tile, _corner(which).y + BAR.y, first + clampi(left - tile * Nds2d.TILE, 0, Nds2d.TILE))


# --- What happens ----------------------------------------------------------------------------------------------

func step(pad: Gen4Pad) -> void:
	bottom.step_sprites()
	if fading():
		return
	if _printer.done:
		_next.call(pad)
	else:
		_printer.step(pad)


func _ask(pad: Gen4Pad) -> void:
	if _prompt == null:
		_prompt = Gen4YesNoPrompt.new(bottom, data, TALK, QUESTION, QUESTION_TILE, QUESTION_ROW)
		return
	var said: int = _prompt.step(pad)
	if _prompt.heard != &"":
		sound(_prompt.heard)
	if said == Gen4List.NOTHING:
		return
	_prompt.close()
	_arrow.visible = false
	_keeps_new = said == Gen4YesNoPrompt.YES
	var stays: int = NEW if _keeps_new else OLD
	_targets[stays] = ALONE
	_targets[1 - stays] = GONE[1 - stays]
	_next = _slide


func _slide(_pad: Gen4Pad) -> void:
	var over: bool = true
	for which: int in 2:
		over = _move(which) and over
	if over:
		_say(Entry.TOOK if _keeps_new else Entry.KEPT, _wait_to_leave)


func _move(which: int) -> bool: ## `ov111_021E65D4`: a quarter of what is left each step. Whether it is there, or as near as it comes.
	var by: int = (_targets[which] - _places[which]) / 4
	if by == 0:
		return true
	_places[which] += by
	if _places[which] < BELOW:
		bottom.layer(PANELS[which]).position.y += by
		for sprite: Gen4Sprite in _sprites[which]:
			sprite.position.y += by
	return false


func _wait_to_leave(pad: Gen4Pad) -> void:
	if pad.touched or pad.hit(PokeButton.A):
		sound(&"SEQ_SE_DP_SELECT")
		leave({"new": _keeps_new}, DARK, FADE)
