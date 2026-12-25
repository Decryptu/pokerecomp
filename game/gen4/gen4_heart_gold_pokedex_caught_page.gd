class_name Gen4HeartGoldPokedexCaughtPage
extends Gen4PokedexCaughtPage

## The entry shown in Johto's battles once a species is caught for the first time (`ov18_021F8974`).

const BANNER := Rect2i(0, 0, 32, 2)
const BRIGHT: int = 7 ## The banner's other row of colours.


func _prepare() -> void:
	_art = Gen4HeartGoldPokedexArt.new(data, top)
	blinks = [16, 16]


func _draw() -> void:
	var art := _art as Gen4HeartGoldPokedexArt
	top.colours.load(files, art.archive, Gen4HeartGoldPokedexArt.Colours.UPPER)
	top.set_priority(1, 1)
	_picture = Gen4HeartGoldPokedexEntry.draw(art, int(mon["species"]), true, Gen4PokedexRecords.is_national(state), _shown_as())
	Gen4HeartGoldPokedexEntry.title(art, Gen4HeartGoldPokedexEntry.Line.REGISTERED, true)


func _blink() -> void: ## `ov18_021F8C68`
	top.layer(3).repaint(BANNER, BRIGHT if _banner == 1 else 0)
