class_name Gen4FieldShowsSights
extends RefCounted

## A look at another place, the player staying where they are: the Great Marsh's lookout (`great_marsh_lookout.c`) and
## the binoculars of Vista Lighthouse (`binoculars_vista_lighthouse.c`).

const IRIS_OUT: int = 16 ## `FADE_TYPE_*`
const IRIS_IN: int = 17
const CLICK := &"SEQ_SE_DP_KASYA"
const SHOWN: int = 60 ## Frames a Pokémon of the marsh is seen for.
const LEAGUE: Array[int] = [172, 847, 561] ## Map, x and z.
const LEAGUE_AT := Vector3(13573.1399, 350.8571, 9178.2534)
const LEAGUE_ANGLES := Vector2(0.5086, 0.3203125) * 4096.0
const LEAGUE_VIEW: float = 0.547 * 4096.0
const LEAGUE_DISTANCE: float = 248.1074
const LEAGUE_CLIP := Vector2(12.0, 1564.0)

var _shows: Gen4FieldShows
var _page: Gen4FieldPage
var _field: Gen4Field


func _init(shows: Gen4FieldShows) -> void:
	_shows = shows
	_page = shows.page
	_field = _page.field


func lookout(stops: Array) -> void:
	var home: Dictionary = await _set_out()
	for stop: Dictionary in stops:
		await _go(Gen4FieldPlaces.place(stop["map"], Gen4FieldPlaces.NO_WARP, stop["x"], stop["z"], Gen4Object.Way.NORTH))
		var species: int = stop["species"]
		var gender: int = Gen4Mon.gender_of(_page.data, species, 0xFF if _page.state.random.next() % 2 == 1 else 0)
		var drawn: Array = Gen4Pics.of(_page.data, species, gender)
		var mon: Gen4Sprite = _page.top.sprite(drawn[0], 0, Gen4Surface.SIZE / 2)
		mon.palette = Gen4Palette.new()
		mon.palette.put(drawn[1])
		await _iris(false)
		for frame: int in SHOWN:
			await _shows.ticked
			if _field.pad.hit(PokeButton.A):
				break
		await _iris(true)
		mon.queue_free()
	await _come_back(home)


func binoculars() -> void:
	var home: Dictionary = await _set_out()
	await _go(Gen4FieldPlaces.place(LEAGUE[0], Gen4FieldPlaces.NO_WARP, LEAGUE[1], LEAGUE[2], Gen4Object.Way.SOUTH))
	_shows.aim(LEAGUE_AT, LEAGUE_ANGLES, LEAGUE_VIEW, LEAGUE_DISTANCE, LEAGUE_CLIP) ## `VistaLighthouseBinoculars_SetCamera`
	await _iris(false)
	while not (_field.pad.hit(PokeButton.A) or _field.pad.hit(PokeButton.B)):
		await _shows.ticked
	await _iris(true)
	home["way"] = Gen4Object.Way.NORTH
	await _come_back(home)


func _set_out() -> Dictionary: ## Where to come back to.
	var home: Dictionary = _field.here()
	_field.loader.passing = true
	await _field.warps.fade(true)
	return home


func _go(to: Dictionary) -> void:
	await _field.change_map(to)
	_field.player.body.hidden = true
	await _shows.ticked


func _come_back(home: Dictionary) -> void:
	await _field.change_map(home)
	_field.player.body.hidden = false
	await _field.warps.fade(false)
	_field.loader.passing = false


func _iris(out: bool) -> void: ## On the top screen; the bottom one stays dark.
	var upper: Array[Gen4Surface] = [_page.top]
	_page.sound(CLICK)
	_page.wipe(out, IRIS_OUT if out else IRIS_IN, Gen4FieldShows.FADE_STEPS, 1, false, Callable(), upper)
	await _shows.wait_fade()
