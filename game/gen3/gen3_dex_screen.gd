class_name Gen3DexScreen
extends Gen3StepScreen # pokedex.c and pokedex_screen.c: what was seen and caught. Its pages are [Gen3DexPage]s.

const QUIET: int = 0x80
const LOUD: int = 0x100

var dex: Gen3Dex
var page: Gen3DexPage
var list: Gen3DexPage # The page the others go back to.
var places: Dictionary = {} # Where FireRed's numbered lists were left, by whether they are national.
var _art: Dictionary = {}


func _init(data: GameData, events: Gen3EventData, options: Dictionary = {}) -> void: # `new_species` shows only the page a first catch registers; `map` [group, number] places the player on the area page.
	super(data, events, options)
	help_for = Gen3HelpTopics.Context.POKEDEX
	_set_music(QUIET)
	dex = Gen3Dex.new(data, events)
	var registered: int = int(options.get("new_species", 0))
	if engine == &"firered":
		_open_kanto(registered)
		return
	fade = FADE_FULL
	if registered > 0:
		page = Gen3DexEntry.new(self, registered, options.get("mon", {"species": registered}))
	else:
		list = Gen3DexList.new(self)
		page = list
		run([fade_in])


func _open_kanto(registered: int) -> void: # `DexScreen_RegisterMonToPokedex` shows nothing of a species the Pokédex does not hold yet.
	fade_color = Gen3DexKantoPage.WHITE
	page = Gen3DexContents.new(self)
	list = page
	if registered == 0:
		return
	_events.set_caught(registered, int((_options.get("mon", {}) as Dictionary).get("personality", -1)))
	if registered >= Gen2ContentOverlay.FIRST_GEN3_MOD_NUMBER: # No habitat has it.
		fade = FADE_FULL
		page = Gen3DexData.new(self, registered, page, true)
		run([fade_in, call_once((page as Gen3DexData).cry.bind(registered))])
		return
	var habitats := Gen3DexHabitats.holding(self, registered, null)
	if habitats == null or not (dex.national_enabled() or dex.regional_numbers.has(registered)):
		run([call_once(finish.bind({"action": "close"}))])
		return
	page = habitats
	habitats.register()


func _set_music(volume: int) -> void: # Under the cries; a first catch's page has it lowered on FireRed alone.
	if engine == &"firered" or int(_options.get("new_species", 0)) == 0:
		sounds.append({"kind": "music_volume", "volume": volume})


func finish(answer: Dictionary = {}) -> void:
	_set_music(LOUD)
	super(answer)


func compose() -> Image:
	return page.compose()


func picture() -> Image:
	var out: Image = super()
	if _child == null:
		var canvas := Gen3Canvas.new(Gen3Canvas.CLEAR, Vector2i.ONE)
		canvas.image = out
		page.over(canvas)
	return out


func animate() -> void:
	page.animate()


func idle() -> void:
	page.idle()


func turn(next: Gen3DexPage, after: Array = []) -> void: # Fades to [param next].
	run([fade_out, call_once(show_page.bind(next)), fade_in] + after)


func show_page(next: Gen3DexPage) -> void:
	page = next


func close() -> void:
	run([fade_out, call_once(finish.bind({"action": "close"}))])


func art(name: String, make: Callable) -> Image:
	if not _art.has(name):
		_art[name] = make.call()
	return _art[name]


func palette() -> String: # `LoadPokedexBgPalette`.
	if list is Gen3DexList and (list as Gen3DexList).results:
		return "results_palette"
	return "national_palette" if dex.national_enabled() else "palette"


func ink() -> PackedInt32Array:
	if engine == &"ruby":
		return box.ink
	var colors: PackedInt32Array = Gen3Canvas.colors(dex.assets.bytes(palette()))
	return PackedInt32Array([colors[15], colors[3]])
