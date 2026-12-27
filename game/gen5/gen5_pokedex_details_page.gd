class_name Gen5PokedexDetailsPage
extends Gen5PokedexScreen

## The pages about one Pokémon of the Pokédex (`zukan_detail.c`): its entry, where it lives, its cry and
## its forms. It answers `{"to": &"back" | &"closed" | &"place", "species": number, "page": the last one}`.

const TITLE_MAP := Vector3i(4, 14, 38) ## Colours, tiles and map.
const TITLE_ROWS: Array[int] = [0, 2, 1, 3]
const TITLE_ROW: int = 13
const TITLE_LINE: int = 178
const TITLE_INK := Vector2i(15, 14)
const TITLE_AREA := Rect2i(0, 0, 16, 3)
const HIDDEN: int = 24
const BY: int = 6
const LIGHTER: int = 4 ## Sixteenths, as the bars move by [constant BY].
const MOVES: int = 5
const SHORTCUTS: Array[Gen5Shortcuts.Kind] = [
	Gen5Shortcuts.Kind.POKEDEX_ENTRY, Gen5Shortcuts.Kind.POKEDEX_AREA, Gen5Shortcuts.Kind.POKEDEX_VOICE, Gen5Shortcuts.Kind.POKEDEX_FORMS,
]

var found: Array[int]
var index: int
var at: Gen5PokedexTabs.Page
var tabs: Gen5PokedexTabs
var part: Gen5PokedexPart
var place: int = -1 ## The zone that the page of places was asked about.
var season: int = Gen5FieldClock.Season.SPRING ## As the map shows it.
var _title: Gen4Window
var _nothing := Gen4Pad.new()
var _lit: Array[PackedByteArray] = [] ## Colours as they are in full light.


## [param species] is what the arrows go through, beginning with number [param first] of it.
func _init(game_data: GameData, game_state: Gen4State, species: Array[int], first: int, opened: Gen5PokedexTabs.Page = Gen5PokedexTabs.Page.INFO, of_habitat: bool = false) -> void:
	super(game_data, game_state)
	texts = data.gen4_text(DETAIL_BANK[int(later)])
	found = species
	index = first
	at = opened
	tabs = Gen5PokedexTabs.new(self, Gen5PokedexTabs.Case.HABITAT if of_habitat else Gen5PokedexTabs.Case.ALL, found.size() > 1)
	Gen5Common.load_bar(bottom, data, BAR, TITLE_ROW)
	bottom.set_priority(BAR, 0)


func species_shown() -> int:
	return found[index]


func close() -> void:
	part = null
	super()


func _live() -> void:
	tabs.show_pages(at)
	var leaving: Gen5TouchBar.Round = Gen5TouchBar.Round.NONE
	while leaving == Gen5TouchBar.Round.NONE:
		part = _part_of(at)
		_open_title()
		await _turn(1, tabs.bar.low > 0)
		part.arrive()
		var to: Gen5TouchBar.Round = await _listen()
		await part.settle()
		if to < Gen5PokedexTabs.TAB or to >= Gen5PokedexTabs.PLACE:
			leaving = to
		await _turn(-1, leaving != Gen5TouchBar.Round.NONE)
		part.close()
		part = null
		if leaving == Gen5TouchBar.Round.NONE:
			at = (to - Gen5PokedexTabs.TAB) as Gen5PokedexTabs.Page
	top.brightness = DARK
	bottom.brightness = DARK
	var way: StringName = {Gen5TouchBar.Round.CLOSE: &"closed", Gen5TouchBar.Round.RETURN: &"back"}.get(leaving, &"place")
	finish({"to": way, "species": species_shown(), "page": at})


func _part_of(which: Gen5PokedexTabs.Page) -> Gen5PokedexPart:
	match which:
		Gen5PokedexTabs.Page.AREA:
			return Gen5PokedexAreaPart.new(self)
		Gen5PokedexTabs.Page.CRY:
			return Gen5PokedexCryPart.new(self)
		Gen5PokedexTabs.Page.FORMS:
			return Gen5PokedexFormsPart.new(self)
	return Gen5PokedexInfoPart.new(self)


func _open_title() -> void:
	top.drop(BAR)
	put(top, BAR, TITLE_MAP.y, TITLE_MAP.z)
	top.set_priority(BAR, 0)
	top.colours.load(files, ARCHIVE, member(TITLE_MAP.x), TITLE_ROW, 1, TITLE_ROWS[at])
	top.layer(BAR).repaint(Rect2i(Vector2i.ZERO, top.layer(BAR).size), TITLE_ROW)
	_title = window(top, BAR, TITLE_AREA, TITLE_INK, TITLE_ROW)
	show_title(at)


func show_title(number: int) -> void:
	_title.fill(0)
	_title.write(font, texts[TITLE_LINE + int(later) + number], 24, 5)
	if tabs.of_pages:
		tabs.bar.checked = Gen5Shortcuts.has(state, SHORTCUTS[at])


func _move() -> void:
	tabs.glow()
	if part != null:
		part.step()


# --- Coming and going ---------------------------------------------------------------------------------------

func _palettes() -> Array[Gen4Palette]:
	return [top.colours, top.sprite_colours, bottom.colours, bottom.sprite_colours]


func _shade(sixteenths: int) -> void: ## All but the bars.
	part.shade(Gen4Layer.WHOLE - sixteenths)
	var palettes: Array[Gen4Palette] = _palettes()
	for number: int in palettes.size():
		var kept: Vector2i = [Vector2i(TITLE_ROW, 14), Vector2i(16, 16), Vector2i(TITLE_ROW, 14), Vector2i(Gen5PokedexTabs.ROW, 14)][number]
		palettes[number].dim(0, kept.x * Gen4Palette.ROW, Gen4Layer.WHOLE - sixteenths, _lit[number])
		palettes[number].dim(kept.y * Gen4Palette.ROW, (16 - kept.y) * Gen4Palette.ROW, Gen4Layer.WHOLE - sixteenths, _lit[number])


func _turn(way: int, with_bar: bool) -> void: ## The title comes or goes with the light, and the lower bar with them.
	_lit.clear()
	for palette: Gen4Palette in _palettes():
		_lit.append(palette.bytes.duplicate())
	for move: int in MOVES:
		var there: int = move if way > 0 else MOVES - 2 - move
		_shade(clampi(there * LIGHTER, 0, Gen4Layer.WHOLE))
		var away: int = clampi(HIDDEN - there * BY, 0, HIDDEN)
		top.layer(BAR).position.y = -away
		if with_bar:
			bottom.layer(BAR).position.y = away
			tabs.bar.low = away
		top.brightness = 0
		bottom.brightness = 0
		await clock.steps(1)


# --- What it is told ----------------------------------------------------------------------------------------

func _listen() -> Gen5TouchBar.Round: ## The button that leaves the page.
	while true:
		await clock.steps(1)
		if not tabs.bar.pushing():
			part.heed(pad)
		var before: Gen5TouchBar.Round = tabs.bar.pushed
		var done: Gen5TouchBar.Round = tabs.step(_nothing if part.busy() else pad)
		if tabs.bar.heard != &"":
			sound(tabs.bar.heard)
			by_pen = tabs.bar.by_pen
		if tabs.bar.pushed != before and tabs.bar.pushing():
			_go(tabs.bar.pushed)
			part.press(tabs.bar.pushed)
		if done == Gen5TouchBar.Round.CHECK:
			Gen5Shortcuts.put(state, SHORTCUTS[at], tabs.bar.checked)
		elif done != Gen5TouchBar.Round.NONE and not part.take(done) and done not in [Gen5TouchBar.Round.UP, Gen5TouchBar.Round.DOWN]:
			if done >= Gen5PokedexTabs.TAB and done < Gen5PokedexTabs.PLACE:
				tabs.select((done - Gen5PokedexTabs.TAB) as Gen5PokedexTabs.Page)
			return done
	return Gen5TouchBar.Round.NONE


func _go(button: Gen5TouchBar.Round) -> void: ## To the next that was seen.
	if button not in [Gen5TouchBar.Round.UP, Gen5TouchBar.Round.DOWN]:
		return
	var from: int = index
	index = posmod(index + (1 if button == Gen5TouchBar.Round.DOWN else -1), found.size())
	while index != from and not (dex.has(species_shown(), false) and part.suits(species_shown())):
		index = posmod(index + (1 if button == Gen5TouchBar.Round.DOWN else -1), found.size())
	if index != from:
		part.change()
