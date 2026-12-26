class_name Gen4PokedexCaughtPage
extends Gen4Page

## The entry shown in battle once a species is caught for the first time (`ov21_021E8D48.c`, `BattleScript_CatchMonTask`).
## The battle has faded its upper screen to black before it and goes on from there after it, the lower one staying.

const FADE: int = 16
const TILE_COLOUR: int = 1
const SLIDE: int = 4 ## Pixels a step, while the screen fades.
const LEFT_AT: int = 128 ## Where the picture ends up, and where the battle goes on showing it.
const BANNER_COLOURS: Array[int] = [23, 26]
const NATIONAL_COLOURS: int = 24
const TEXT_ROW: int = 12
const TITLE := Vector2i(32, 0)
enum Until { SHOWN, CRIED, READ, GONE }

var state: Gen4State
var mon: Dictionary
var blinks: Array[int] = [16, 32] ## Steps the banner keeps each of its colours.
var _art: Gen4PokedexArt
var _picture: Gen4Sprite
var _veil: Gen4Window
var _until: Until = Until.SHOWN
var _lower: Gen4Surface
var _count: int = 0
var _banner: int = 0


## [param row] is the battle's `dex_page` row; [param lower] its lower screen, which stays as it is.
static func for_game(game_data: GameData, game_state: Gen4State, row: Dictionary, lower: Gen4Surface = null) -> Gen4Page:
	if Gen4Layout.family(game_data.id) == &"heartgold":
		return Gen4HeartGoldPokedexCaughtPage.new(game_data, game_state, row["mon"], lower)
	return Gen4PokedexCaughtPage.new(game_data, game_state, row["mon"], lower)


func _init(game_data: GameData, game_state: Gen4State, caught: Dictionary, lower: Gen4Surface = null) -> void:
	super(game_data)
	_prepare()
	state = game_state
	mon = caught
	_lower = lower
	if _lower != null:
		bottom.free()
		bottom = _lower
	_draw()
	fade(DARK, 0, FADE, 1, _shown, [top])


func _prepare() -> void: ## What another family has otherwise.
	_art = Gen4PokedexArt.new(data, top)


func _shown_as() -> Dictionary: ## The Pokémon itself, not the first of its species.
	return {"gender": Gen4Mon.gender(data, mon), "form": int(mon.get("form", 0)), "personality": int(mon["personality"]), "shiny": Gen4Mon.is_shiny(mon)}


func _draw() -> void:
	var national: bool = Gen4PokedexRecords.is_national(state)
	var species: int = int(mon["species"])
	var shown: Dictionary = _shown_as()
	var text: Gen4Window = Gen4PokedexView.open_page(_art, national, "", TEXT_ROW)
	top.set_priority(2, 2)
	top.set_priority(1, 1)
	Gen4PokedexInfo.draw(_art, text, species, true, shown)
	text.colours(3, 4, 0)
	text.write(Gen4Font.of(data), Gen4PokedexText.say(data, Gen4PokedexText.Entry.REGISTERED), TITLE.x, TITLE.y)
	_art.label(species, national, true)
	_picture = _art.picture(species, Gen4PokedexInfo.PICTURE, shown)
	_blink()


func _blink() -> void: ## `ov21_021E9A9C`
	var member: int = NATIONAL_COLOURS if _banner == 0 and Gen4PokedexRecords.is_national(state) else BANNER_COLOURS[_banner]
	top.colours.load(files, Gen4PokedexArt.ARCHIVE, member, 0, 1)


func _shown() -> void:
	sounds.append({"kind": "cry", "species": int(mon["species"]), "form": int(mon.get("form", 0)), "delay": 0})
	_until = Until.CRIED


func step(pad: Gen4Pad) -> void:
	if _until != Until.GONE:
		_count += 1
		if _count > blinks[_banner]:
			_count = 0
			_banner = 1 - _banner
			_blink()
	match _until:
		Until.CRIED:
			if not playing(&"cry"):
				_until = Until.READ
		Until.READ:
			if pad.hit(PokeButton.A) or pad.touched:
				sound(&"SEQ_SE_DP_SELECT")
				_until = Until.GONE
				_cover_up()
		Until.GONE:
			_picture.position.x = minf(_picture.position.x + SLIDE, LEFT_AT)
			_veil.modulate.a = minf(_veil.modulate.a + 1.0 / FADE, 1.0)
			if _picture.position.x == LEFT_AT:
				finish()


func _cover_up() -> void: ## All but the picture goes black.
	_veil = Gen4Window.new(Vector2i(32, 24))
	_veil.palette = Gen4Palette.new(Gen4Palette.ROW)
	_veil.palette.put(PackedByteArray([0, 0, 0, 255, 0, 0, 0, 255]))
	_veil.fill(TILE_COLOUR)
	_veil.modulate.a = 0.0
	_veil.z_index = Gen4Surface.depth(0, 0)
	top.add_child(_veil)
	_picture.z_index = _veil.z_index + 1


func close() -> void:
	if _lower != null:
		bottom = null
	super()
